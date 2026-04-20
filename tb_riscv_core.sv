`timescale 1ns/1ps

module tb_riscv_core;
    logic clk;
    logic reset_n;

    //instruction memory ROM
    logic [31:0] imem [0:63];
    logic [31:0] pc_out;
    logic [31:0] inst_in;

    //data memory RAM
    logic [31:0] dmem [0:63];
    logic mem_read;
    logic mem_write;
    logic [31:0] data_addr;
    logic [31:0] data_wdata;
    logic [31:0] data_rdata;

    riscv_core_top u_cpu (
        .clk       (clk),
        .reset_n   (reset_n),
        .pc_out    (pc_out),
        .inst_in   (inst_in),
        .mem_read  (mem_read),
        .mem_write (mem_write),
        .data_addr (data_addr),
        .data_wdata(data_wdata),
        .data_rdata(data_rdata)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    assign inst_in = imem[pc_out[31:2]];

    assign data_rdata = (mem_read) ? dmem[data_addr[31:2]] : 32'd0;

    always @(posedge clk) begin
        if (mem_write) begin
            dmem[data_addr[31:2]] <= data_wdata;

            $display("CPU wrote data: %0d to address: 0x%08h", data_wdata, data_addr);

            //for this specific test case
            if (data_addr == 32'h0000_0004 && data_wdata == 32'd12) begin
                $display("---------------------------------------");
                $display("SUCCESS: RISC-V CORE EXECUTED CORRECTLY");
                $display("---------------------------------------");
                #20 
                $finish;
            end
        end
    end

    initial begin
        $display("--- Loading instruction memory ---");
        $readmemh("C:/Users/ADMIN/Documents/projects/risc-v/prog.hex", imem);

        for (int i = 0; i < 64; i++) begin
            dmem[i] = 32'd0;
        end

        reset_n = 0;

        repeat(5) @(posedge clk);
        $display("--- Booting RISC-V core ---");
        reset_n = 1;
    
        repeat(100) @(posedge clk);
        $display("FAILED: Timeout"); //terminate if stuck after 100 cycles
        $stop;
    end

endmodule