`timescale 1ns/1ps

module riscv_pipe_ex_mem (
    input logic clk,
    input logic reset_n,
    input logic flush,
    input logic stall,

    //in from EX
    input logic ex_reg_write,
    input logic ex_mem_to_reg,
    input logic ex_branch,
    input logic ex_mem_read,
    input logic ex_mem_write,

    input logic [31:0] ex_alu_result,
    input logic [31:0] ex_rs2_data,
    input logic [4:0] ex_rd_addr,
    input logic [31:0] ex_pc_target,
    input logic ex_zero_flag,

    //out to MEM
    output logic mem_reg_write,
    output logic mem_mem_to_reg,
    output logic mem_branch,
    output logic mem_mem_read,
    output logic mem_mem_write,

    output logic [31:0] mem_alu_result,
    output logic [31:0] mem_rs2_data,
    output logic [4:0] mem_rd_addr,
    output logic [31:0] mem_pc_target,
    output logic mem_zero_flag
);

    always_ff @(posedge clk or negedge reset_n) begin
        if (!reset_n || flush) begin
            mem_reg_write <= 1'b0;
            mem_mem_to_reg <= 1'b0;
            mem_branch <= 1'b0;
            mem_mem_read <= 1'b0;
            mem_mem_write <= 1'b0;
            mem_alu_result <= 32'b0;
            mem_rs2_data <= 32'b0;
            mem_rd_addr <= 5'b0;
            mem_pc_target <= 32'b0;
            mem_zero_flag <= 1'b0;
        end
        else if (!stall) begin
            mem_reg_write <= ex_reg_write;
            mem_mem_to_reg <= ex_mem_to_reg;
            mem_branch <= ex_branch;
            mem_mem_read <= ex_mem_read;
            mem_mem_write <= ex_mem_write;
            mem_alu_result <= ex_alu_result;
            mem_rs2_data <= ex_rs2_data;
            mem_rd_addr <= ex_rd_addr;
            mem_pc_target <= ex_pc_target;
            mem_zero_flag <= ex_zero_flag;
        end
    end

endmodule
