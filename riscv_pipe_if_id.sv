`timescale 1ns/1ps

module riscv_pipe_if_id (
    input logic clk,
    input logic reset_n,
    input logic flush,
    input logic stall,
    input logic [31:0] if_pc,
    input logic [31:0] if_instr,
    output logic [31:0] id_pc,
    output logic [31:0] id_instr
);

    always_ff @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            id_pc <= 32'd0;
            //if instruction is set to 0 on reset, cpu will try to decode 
            //0x000000... and might trigger an illegal instruction exception
            //so set this to 0x00000013, for ADDI x0, x0, 0
            id_instr <= 32'h00000013;
        end 
        else if (flush) begin
            id_pc <= 32'd0;
            id_instr <= 32'h00000013;
        end
        else if (!stall) begin
            id_pc <= if_pc;
            id_instr <= if_instr;
        end
    end
endmodule
