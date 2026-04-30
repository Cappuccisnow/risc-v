`timescale 1ns/1ps  

module riscv_soc_top (
    input logic clk,
    input logic reset_n,

    inout wire logic i2c_sda,
    inout wire logic i2c_scl,
    output logic [3:0] spi_cs_n,
    output logic spi_clk,
    output logic spi_mosi,
    input logic spi_miso
);

    //cpu <-> instruction memory 
    logic [31:0] inst_addr;
    logic [31:0] inst_data;

    //cpu <-> axi wrapper
    logic [31:0] cpu_mem_addr;
    logic [31:0] cpu_mem_wdata;
    logic cpu_mem_read;
    logic cpu_mem_write;
    logic [31:0] cpu_mem_rdata;
    logic stall_cpu;

    //wrapper <-> fast sram
    logic [31:0] sram_addr;
    logic [31:0] sram_wdata;
    logic sram_read;
    logic sram_write;
    logic [31:0] sram_rdata;

    //axi 
    logic [31:0] awaddr, wdata, araddr, rdata;
    logic awvalid, awready, wvalid, wready, bvalid, bready;
    logic arvalid, arready, rvalid, rready;
    logic [1:0] bresp, rresp;

    //apb
    logic [31:0] PADDR, PWDATA;
    logic PWRITE, PENABLE;
    logic [31:0] PRDATA_MASTER;
    logic PREADY_MASTER;    
    logic PSEL_SPI;
    logic PSEL_I2C;
    //peripheral outputs before mux
    logic [31:0] spi_prdata;
    logic spi_pready;
    logic spi_interrupt;
    logic [31:0] i2c_prdata;
    logic i2c_pready;
    logic i2c_interrupt;

    //return bus mux
    assign PRDATA_MASTER = PSEL_SPI ? spi_prdata : (PSEL_I2C ? i2c_prdata : 32'd0);
    assign PREADY_MASTER = PSEL_SPI ? spi_pready : (PSEL_I2C ? i2c_pready : 1'b1);


    riscv_core_top u_cpu (
        .clk       (clk),
        .reset_n   (reset_n),
        .mem_stall (stall_cpu),
        .pc_out    (inst_addr),
        .inst_in   (inst_data),
        .mem_read  (cpu_mem_read),
        .mem_write (cpu_mem_write),
        .data_addr (cpu_mem_addr),
        .data_wdata(cpu_mem_wdata),
        .data_rdata(cpu_mem_rdata)
    );

    fast_sram #(
        .RAM_WORDS(1024),
        .INIT_FILE("C:/Users/ADMIN/Documents/projects/riscv_soc/software/prog.hex")
    ) u_sram (
        .clk       (clk),
        .inst_addr (inst_addr),
        .inst_data (inst_data),
        .data_addr (sram_addr),
        .data_wdata(sram_wdata),
        .data_write(sram_write),
        .data_read (sram_read),
        .data_rdata(sram_rdata)
    );

    riscv_axi_wrapper u_router (
        .clk          (clk),
        .reset_n      (reset_n),
        .cpu_mem_addr (cpu_mem_addr),
        .cpu_mem_wdata(cpu_mem_wdata),
        .cpu_mem_read (cpu_mem_read),
        .cpu_mem_write(cpu_mem_write),
        .cpu_mem_rdata(cpu_mem_rdata),
        .stall_cpu    (stall_cpu),
        .sram_addr    (sram_addr),
        .sram_wdata   (sram_wdata),
        .sram_read    (sram_read),
        .sram_write   (sram_write),
        .sram_rdata   (sram_rdata),
        .awaddr       (awaddr),
        .awvalid      (awvalid),
        .awready      (awready),
        .wdata        (wdata),
        .wvalid       (wvalid),
        .wready       (wready),
        .bresp        (bresp),
        .bvalid       (bvalid),
        .bready       (bready),
        .araddr       (araddr),
        .arvalid      (arvalid),
        .arready      (arready),
        .rdata        (rdata),
        .rresp        (rresp),
        .rvalid       (rvalid),
        .rready       (rready)
    );

    axi_apb_bridge u_bridge (
        .clk     (clk),
        .res_n   (reset_n),
        .awaddr  (awaddr),
        .awvalid (awvalid),
        .awready (awready),
        .wdata   (wdata),
        .wvalid  (wvalid),
        .wready  (wready),
        .bresp   (bresp),
        .bvalid  (bvalid),
        .bready  (bready),
        .araddr  (araddr),
        .arvalid (arvalid),
        .arready (arready),
        .rdata   (rdata),
        .rresp   (rresp),
        .rvalid  (rvalid),
        .rready  (rready),
        .PADDR   (PADDR),
        .PWRITE  (PWRITE),
        .PENABLE (PENABLE),
        .PWDATA  (PWDATA),
        .PRDATA  (PRDATA_MASTER),
        .PREADY  (PREADY_MASTER),
        .PSEL_SPI(PSEL_SPI),
        .PSEL_I2C(PSEL_I2C)
    );

    apb_spi_bridge apb_spi_bridge (
        .PCLK         (clk),
        .PRESETn      (reset_n),
        .PADDR        (PADDR),
        .PWRITE       (PWRITE),
        .PSEL         (PSEL_SPI),
        .PENABLE      (PENABLE),
        .PWDATA       (PWDATA),
        .PRDATA       (spi_prdata),
        .PREADY       (spi_pready),
        .spi_interrupt(spi_interrupt),
        .dma_tx_req   (),
        .dma_rx_req   (),
        .SPI_CLK_EXT  (clk),
        .cs_n         (spi_cs_n),
        .sclk         (spi_clk),
        .mosi         (spi_mosi),
        .miso         (spi_miso)
    );

    apb_i2c_bridge apb_i2c_bridge (
        .PCLK         (clk),
        .PRESETn      (reset_n),
        .PADDR        (PADDR),
        .PWRITE       (PWRITE),
        .PSEL         (PSEL_I2C),
        .PENABLE      (PENABLE),
        .PWDATA       (PWDATA),
        .PRDATA       (i2c_prdata),
        .PREADY       (i2c_pready),
        .sda          (i2c_sda),
        .scl          (i2c_scl),
        .i2c_interrupt(i2c_interrupt)
    );

// ==========================================
    // AXI DEADLOCK DETECTOR
    // ==========================================
    int hang_counter = 0;
    
    always @(posedge clk) begin
        if (stall_cpu && cpu_mem_write) begin
            hang_counter <= hang_counter + 1;
            
            // If the CPU is stalled for more than 50 cycles, the bus is dead.
            if (hang_counter > 50) begin
                $display("\n==================================================");
                $display("FATAL: AXI BUS DEADLOCK DETECTED");
                $display("--------------------------------------------------");
                $display("Wrapper is sending: AWVALID=%b | Bridge replies: AWREADY=%b", awvalid, awready);
                $display("Wrapper is sending: WVALID =%b | Bridge replies: WREADY =%b", wvalid, wready);
                $display("Wrapper is sending: BREADY =%b | Bridge replies: BVALID =%b", bready, bvalid);
                $display("==================================================\n");
                $stop; // Gracefully halt simulation to prevent log spam
            end
        end else begin
            hang_counter <= 0;
        end
    end
endmodule