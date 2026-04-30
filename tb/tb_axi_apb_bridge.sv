`timescale 1ns/1ps

module tb_axi_apb_bridge;
    logic clk;
    logic res_n;

    //axi
    logic [31:0] awaddr, wdata, araddr;
    logic awvalid, wvalid, bready, arvalid, rready;
    logic awready, wready, bvalid, arready, rvalid;
    logic [1:0] bresp, rresp;
    logic [31:0] rdata;

    //apb 
    logic [31:0] PADDR, PWDATA;
    logic PWRITE, PENABLE;
    logic [31:0] PRDATA;
    logic PREADY;
    logic PSEL_SPI, PSEL_I2C;

    axi_apb_bridge u_dut (
        .clk     (clk),
        .res_n   (res_n),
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
        .PRDATA  (PRDATA),
        .PREADY  (PREADY),
        .PSEL_SPI(PSEL_SPI),
        .PSEL_I2C(PSEL_I2C)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    always_ff @(posedge clk or negedge res_n) begin
        if (!res_n) begin
            PREADY <= 1'b0;
            PRDATA <= 32'd0;
        end
        else begin
            PREADY <= 1'b0; 
            if ((PSEL_SPI || PSEL_I2C) && PENABLE && !PREADY) begin
                PREADY <= 1'b1;          
                if (!PWRITE) begin
                    if (PSEL_SPI) PRDATA <= 32'hDEADBEEF;
                    if (PSEL_I2C) PRDATA <= 32'hCAFEBABE;
                end
            end
        end
    end

    task axi_write(input [31:0] addr, input [31:0] data);
        begin
            @(posedge clk);
            awaddr <= addr;
            wdata <= data;
            awvalid <= 1'b1;
            wvalid <= 1'b1;
            bready <= 1'b1;

            wait(awready && wready);
            @(posedge clk);
            awvalid <= 1'b0;
            wvalid <= 1'b0;

            if (addr[31:16] == 16'h4000 && PSEL_SPI) 
                $display("PASS. PSEL_SPI triggered correctly");
            if (addr[31:16] == 16'h4001 && PSEL_I2C) 
                $display("PASS. PSEL_I2C triggered correctly");

            wait(bvalid);
            @(posedge clk);
            bready <= 1'b0;
        end
    endtask

    task axi_read(input [31:0] addr);
        begin
            @(posedge clk);
            araddr <= addr; 
            arvalid <= 1'b1;
            rready <= 1'b1;

            wait(arready);
            @(posedge clk);
            arvalid <= 1'b0;

            wait(rvalid);
            $display("AXI read respond: 0x%h", rdata);
            @(posedge clk);
            rready <= 1'b0;
        end
    endtask

    initial begin
        res_n = 0;
        awaddr = 0; wdata = 0; awvalid = 0; wvalid = 0; bready = 0;
        araddr = 0; arvalid = 0; rready = 0;

        repeat(5) @(posedge clk);
        res_n = 1;
        repeat(5) @(posedge clk);

        $display("\n--- Test 1: AXI write to SPI (0x4000_0004) ---");
        axi_write(32'h4000_0004, 32'h11223344);       

        $display("\n--- Test 2: AXI write to I2C (0x4001_0008) ---");
        axi_write(32'h4001_0008, 32'h55667788);         

        $display("\n--- Test 3: AXI read from SPI (expect DEADBEEF) ---");
        axi_read(32'h4000_000C);

        $display("\n--- Test 4: AXI read from I2C (expect CAFEBABE) ---");
        axi_read(32'h4001_0010);

        repeat(10) @(posedge clk);
        $display("--- Simulation finished ---");
        $finish;     
    end
endmodule