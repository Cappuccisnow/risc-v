`timescale 1ns/1ps

module apb_i2c_bridge (
    input logic PCLK,
    input logic PRESETn,

    //abp
    input logic [31:0] PADDR,
    input logic PWRITE,
    input logic PSEL,
    input logic PENABLE,
    input logic [31:0] PWDATA,
    output logic [31:0] PRDATA,
    output logic PREADY,

    //i2c 
    inout wire logic sda,
    inout wire logic scl,
    
    output logic i2c_interrupt
);

    logic [7:0] i2c_target_addr;
    logic i2c_start_trigger;
    logic i2c_hold_bus;

    logic i2c_busy_status;
    logic i2c_ack_err_status;
    logic busy_q;
    logic ack_error_q;

    //fifo
    logic tx_wr_en, tx_rd_en;
    logic tx_full, tx_empty;
    logic [7:0] tx_data_out;

    logic rx_wr_en, rx_rd_en;
    logic rx_full, rx_empty;
    logic [7:0] rx_data_in, rx_data_out;

    assign PREADY = 1'b1;

    //apb write
    //0x00: i2c target addr, 0x04: tx fifo push, 0x08: control 
    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            i2c_target_addr <= 8'b0;
            i2c_start_trigger <= 1'b0;
            i2c_hold_bus <= 1'b0;
        end
        else begin
            i2c_start_trigger <= 1'b0;

            if (PSEL && PENABLE && PWRITE && PREADY) begin
                case (PADDR[7:0])
                    8'h00: begin
                        i2c_target_addr <= PWDATA[7:0];
                    end
                    8'h08: begin
                        if (PWDATA[0]) i2c_start_trigger <= 1'b1;
                        i2c_hold_bus <= PWDATA[1];
                    end
                    //0x04 handled by tx fifo wr_en
                    default: ;
                endcase
            end
        end
    end

    //apb read
    //0x0c: status reg, 0x10: rx fifo pop
    always_comb begin
        PRDATA = 32'd0;
        if (PSEL && !PWRITE) begin
            case (PADDR[7:0]) 
                8'h00: PRDATA = {24'd0, i2c_target_addr};
                8'h0C: PRDATA = {26'd0, rx_empty, rx_full, tx_empty, tx_full, i2c_ack_err_status, i2c_busy_status};
                8'h10: PRDATA = {24'd0, rx_data_out};
                default: PRDATA = '0;
            endcase
        end
    end

    //fifo control
    //push to tx fifo on a write to 0x04
    assign tx_wr_en = (PSEL && PENABLE && PWRITE && (PADDR[7:0] == 8'h04));

    //pop from rx fifo on a read from 0x10
    assign rx_rd_en = (PSEL && PENABLE && !PWRITE && (PADDR[7:0] == 8'h10));

    //tx fifo: cpu writes i2c reads
    async_fifo #(
        .DATA_WIDTH(8),
        .ADDR_WIDTH(4)
     ) u_tx_fifo (
        .wr_clk  (PCLK),
        .wr_rst_n(PRESETn),
        .wr_inc  (tx_wr_en),
        .wr_data (PWDATA[7:0]),
        .wr_full (tx_full),
        .rd_clk  (PCLK),
        .rd_rst_n(PRESETn),
        .rd_inc  (tx_rd_en),
        .rd_data (tx_data_out),
        .rd_empty(tx_empty)
    );

    //rx fifo: i2c writes cpu reads
    async_fifo #(
        .DATA_WIDTH(8),
        .ADDR_WIDTH(4)
    ) u_rx_fifo (
        .wr_clk  (PCLK),
        .wr_rst_n(PRESETn),
        .wr_inc  (rx_wr_en),
        .wr_data (rx_data_in),
        .wr_full (rx_full),
        .rd_clk  (PCLK),
        .rd_rst_n(PRESETn),
        .rd_inc  (rx_rd_en),
        .rd_data (rx_data_out),
        .rd_empty(rx_empty)
    );

    i2c_master #(
        .CLOCK_FREQ(100_000_000),
        .I2C_FREQ  (100_000)
     ) u_i2c (
        .clk100mhz    (PCLK),
        .reset        (~PRESETn),
        .sda          (sda),
        .scl          (scl),
        .data_to_send (tx_data_out),
        .addr_to_send (i2c_target_addr),
        .new_cmd      (i2c_start_trigger),
        .hold_bus     (i2c_hold_bus),
        .tx_empty     (tx_empty),
        .tx_rd_en     (tx_rd_en),
        .rx_wr_en     (rx_wr_en),
        .busy         (i2c_busy_status),
        .ack_error    (i2c_ack_err_status),
        .read_data_out(rx_data_in)
    );

    //interrupt generation
    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            busy_q <= 1'b0;
            ack_error_q <= 1'b0;
        end
        else begin
            busy_q <= i2c_busy_status;
            ack_error_q <= i2c_ack_err_status;
        end
    end

    assign i2c_interrupt = (busy_q && !i2c_busy_status) || (!ack_error_q && i2c_ack_err_status);
endmodule