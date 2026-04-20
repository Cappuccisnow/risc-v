`timescale 1ns/1ps

module riscv_core_top (
    input logic clk,
    input logic reset_n,

    output logic [31:0] pc_out,
    input logic [31:0] inst_in,

    output logic mem_read,
    output logic mem_write,
    output logic [31:0] data_addr,
    output logic [31:0] data_wdata,
    input logic [31:0] data_rdata
);

    //control signals
    logic branch;
    logic mem_to_reg;
    logic [1:0] alu_op;
    logic alu_src;
    logic reg_write;
    logic [3:0] alu_ctrl;
    logic zero_flag;
    logic pc_src;

    //datapath 
    logic [31:0] pc_reg;
    logic [31:0] pc_plus_4;
    logic [31:0] pc_target;
    logic [31:0] next_pc;

    logic [31:0] imm_ext;
    logic [31:0] rs1_data;
    logic [31:0] rs2_data;
    logic [31:0] alu_in_b;
    logic [31:0] alu_result;
    logic [31:0] reg_wdata;

    //INSTRUCTION FETCH
    always_ff @(posedge clk or negedge reset_n) begin
        if (!reset_n)   pc_reg <= 32'd0;
        else            pc_reg <= next_pc; 
    end 
    assign pc_out = pc_reg;

    assign pc_plus_4 = pc_reg + 32'd4;
    assign pc_target = pc_reg + imm_ext;

    //branch logic (the and gate to mux)
    assign pc_src = branch & zero_flag;
    assign next_pc = (pc_src) ? pc_target : pc_plus_4;

    //INSTRUCTION DECODE
    riscv_control_unit u_control (
        .opcode       (inst_in[6:0]),
        .branch       (branch),
        .mem_read     (mem_read),
        .mem_write    (mem_write),
        .mem_to_reg   (mem_to_reg),
        .alu_op       (alu_op),
        .alu_src      (alu_src),
        .reg_write    (reg_write),
        .illegal_instr()
    );

    riscv_alu_decoder u_alu_decoder (
        .alu_op  (alu_op),
        .funct3  (inst_in[14:12]),
        .funct7_5(inst_in[30]),
        .alu_ctrl(alu_ctrl)
    );

    riscv_imm_gen riscv_imm_gen (
        .inst(inst_in),
        .imm (imm_ext)
    );

    riscv_regfile u_regfile (
        .clk      (clk),
        .reg_write(reg_write),
        .rd_addr  (inst_in[11:7]),
        .wr_data  (reg_wdata),
        .rs1_addr (inst_in[19:15]),
        .rs1_data (rs1_data),
        .rs2_addr (inst_in[24:20]),
        .rs2_data (rs2_data)
    );

    //EXECUTE
    assign alu_in_b = (alu_src) ? imm_ext : rs2_data;
    riscv_alu u_alu (
        .a       (rs1_data),
        .b       (alu_in_b),
        .alu_ctrl(alu_ctrl),
        .result  (alu_result),
        .zero    (zero_flag)
    );

    //MEMORY ACCESS
    assign data_addr = alu_result;
    assign data_wdata = rs2_data;

    //WRITEBACK
    assign reg_wdata = (mem_to_reg) ? data_rdata : alu_result;

endmodule