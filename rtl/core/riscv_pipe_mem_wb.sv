`timescale 1ns/1ps

module riscv_pipe_mem_wb (
    input logic clk,
    input logic reset_n,
    input logic stall,

    //in from MEM
    input logic mem_reg_write,
    input logic mem_mem_to_reg,

    input logic [31:0] mem_alu_result,
    input logic [31:0] mem_data_rdata,
    input logic [4:0] mem_rd_addr,

    //out to WB
    output logic wb_reg_write,
    output logic wb_mem_to_reg,

    output logic [31:0] wb_alu_result,
    output logic [31:0] wb_data_rdata,
    output logic [4:0] wb_rd_addr
);

    always_ff @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            wb_reg_write <= 1'b0;
            wb_mem_to_reg <= 1'b0;
            wb_alu_result <= 32'b0;
            wb_data_rdata <= 32'b0;
            wb_rd_addr <= 5'b0;
        end
        else if (!stall) begin
            wb_reg_write <= mem_reg_write;
            wb_mem_to_reg <= mem_mem_to_reg;
            wb_alu_result <= mem_alu_result;
            wb_data_rdata <= mem_data_rdata;
            wb_rd_addr <= mem_rd_addr;
        end
    end
endmodule