`timescale 1ns/1ps

module axi_apb_bridge (
    input logic clk,
    input logic res_n,

    //axi lite slave interface
    //write address
    input logic [31:0] awaddr,
    input logic awvalid,
    output logic awready,
    //write data
    input logic [31:0] wdata,
    input logic wvalid,
    output logic wready,
    //write response
    output logic [1:0] bresp,
    output logic bvalid,
    input logic bready,
    //read address
    input logic [31:0] araddr,
    input logic arvalid,
    output logic arready,
    //read data
    output logic [31:0] rdata,
    output logic [1:0] rresp,
    output logic rvalid,
    input logic rready,

    //apb master interface
    output logic [31:0] PADDR,
    output logic PWRITE,
    output logic PENABLE,
    output logic [31:0] PWDATA,
    input logic [31:0] PRDATA,
    input logic PREADY,

    output logic PSEL_SPI,
    output logic PSEL_I2C
);

    typedef enum logic [2:0] { 
        IDLE,
        APB_SETUP,
        APB_ACCESS
    } state_t;
    state_t state;

    //hardcoded axi responses to ok
    assign bresp = 2'b00;
    assign rresp = 2'b00;

    //address decoder
    //0x4000_xxxx: spi bridge, 0x4001_xxxx: i2c bridge
    always_comb begin
        PSEL_SPI = 1'b0;
        PSEL_I2C = 1'b0;

        if (state == APB_SETUP || state == APB_ACCESS) begin
            case (PADDR[31:16])
                16'h4000: PSEL_SPI = 1'b1;
                16'h4001: PSEL_I2C = 1'b1;
                default: ;
            endcase
        end
    end

    always_ff @(posedge clk or negedge res_n) begin
        if (!res_n) begin
            state <= IDLE;
            PADDR <= 32'd0;
            PWDATA <= 32'd0;
            PWRITE <= 1'b0;
            PENABLE <= 1'b0;

            bvalid <= 1'b0;
            rvalid <= 1'b0;
            rdata <= 32'd0;

            awready <= 1'b0;
            wready <= 1'b0;
            arready <= 1'b0;
        end
        else begin
            if (bvalid && bready) bvalid <= 1'b0;
            if (rvalid && rready) rvalid <= 1'b0;

            case (state)
                IDLE: begin
                    PENABLE <= 1'b0;

                    if (!bvalid && !rvalid) begin
                        awready <= 1'b1;
                        wready <= 1'b1;
                        arready <= 1'b1;
                    end

                    //priority 1: axi write request
                    if (awvalid && wvalid && awready && wready) begin
                        PADDR <= awaddr;
                        PWDATA <= wdata;
                        PWRITE <= 1'b1;
                        state <= APB_SETUP;
                        awready <= 1'b0;
                        wready <= 1'b0;
                    end
                    //priority 2: axi read request
                    else if (arvalid && arready && !awvalid) begin
                        PADDR <= araddr;
                        PWRITE <= 1'b0;
                        state <= APB_SETUP;
                        arready <= 1'b0;
                    end
                end

                APB_SETUP: begin
                    PENABLE <= 1'b1;
                    state <= APB_ACCESS;
                end

                APB_ACCESS: begin
                    if (PREADY) begin
                        PENABLE <= 1'b0;
                        if (PWRITE) begin
                            bvalid <= 1'b1;
                        end
                        else begin
                            rdata <= PRDATA;
                            rvalid <= 1'b1;
                        end 
                        state <= IDLE;
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end

    // ==========================================
    // DIAGNOSTIC PROBES
    // ==========================================
    always @(posedge clk) begin
        if (state == IDLE && awvalid && wvalid && awready && wready) begin
            $display("[BRIDGE PROBE] Captured AXI Write: Addr=%08h, Data=%08h", awaddr, wdata);
        end
        if (state == APB_ACCESS) begin
            if (PREADY) $display("[BRIDGE PROBE] APB Transaction Complete. Asserting BVALID.");
            else        $display("[BRIDGE PROBE] ⚠️ APB Bus Stalled! Waiting for PREADY to become 1.");
        end
    end
endmodule