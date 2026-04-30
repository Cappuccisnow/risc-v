`timescale 1ns/1ps

module fast_sram #(
    parameter RAM_WORDS = 1024,
    parameter INIT_FILE = "../software/prog.hex"
)(
    input logic clk,

    //port A: instruction fetch read only
    input logic [31:0] inst_addr,
    output logic [31:0] inst_data,

    //port B: data memory read/write
    input logic [31:0] data_addr,
    input logic [31:0] data_wdata,
    input logic data_write,
    input logic data_read,
    output logic [31:0] data_rdata
);
    localparam ADDR_W = $clog2(RAM_WORDS);
    logic [31:0] memory_array [0:RAM_WORDS - 1]; 

    initial begin
        if (INIT_FILE != "") begin
            $readmemh(INIT_FILE, memory_array);
            $display("\n===========================");
            $display("[SRAM boot] Target file: %s", INIT_FILE);
            $display("[SRAM boot] Word 0: 0x%08h", memory_array[0]);
            $display("[SRAM boot] Word 1: 0x%08h", memory_array[1]);
            $display("===========================\n");

        end
    end

    logic [ADDR_W - 1:0] inst_index;
    logic [ADDR_W - 1:0] data_index;
    assign inst_index = inst_addr[ADDR_W + 1:2];
    assign data_index = data_addr[ADDR_W + 1:2];

    //async read
    assign inst_data = memory_array[inst_index];
    assign data_rdata = (data_read) ? memory_array[data_index] : 32'd0;

    //sync write
    always @(posedge clk) begin
        if (data_write) begin
            memory_array[data_index] <= data_wdata;
        end
    end
endmodule