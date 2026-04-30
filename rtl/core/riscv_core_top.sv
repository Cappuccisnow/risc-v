`timescale 1ns/1ps

module riscv_core_top (
    input logic clk,
    input logic reset_n,

    input logic mem_stall,

    output logic [31:0] pc_out,
    input logic [31:0] inst_in,

    output logic mem_read,
    output logic mem_write,
    output logic [31:0] data_addr,
    output logic [31:0] data_wdata,
    input logic [31:0] data_rdata
);

    //pipeline wires
    //IF
    logic [31:0] if_pc;
    logic [31:0] if_pc_plus_4;
    logic [31:0] if_next_pc;

    //ID
    logic [31:0] id_pc;
    logic [31:0] id_inst;
    logic id_branch, id_mem_read, id_mem_write, id_mem_to_reg, id_alu_src, id_reg_write;
    logic [1:0] id_alu_op;
    logic [3:0] id_alu_ctrl;
    logic [31:0] id_imm;
    logic [31:0] id_rs1_data, id_rs2_data;
    logic [4:0] id_rs1_addr, id_rs2_addr;
    logic [4:0] id_rd_addr;

    //EX
    logic ex_reg_write, ex_mem_to_reg, ex_branch, ex_mem_read, ex_mem_write, ex_alu_src;
    logic [3:0] ex_alu_ctrl;
    logic [31:0] ex_pc, ex_rs1_data, ex_rs2_data, ex_imm;
    logic [4:0] ex_rs1_addr, ex_rs2_addr, ex_rd_addr;
    logic [31:0] ex_alu_in_b;
    logic [31:0] ex_alu_result;
    logic [31:0] ex_pc_target;
    logic ex_zero_flag;

    //MEM
    logic mem_reg_write, mem_mem_to_reg, mem_branch;
    logic [31:0] mem_alu_result, mem_rs2_data, mem_pc_target;
    logic [4:0] mem_rd_addr;
    logic mem_zero_flag;
    logic pc_src; //jump decision

    //hazard
    logic stall_pc;
    logic stall_if_id;
    logic stall_id_ex;
    logic stall_ex_mem;
    logic stall_mem_wb;
    logic flush_if_id;
    logic flush_id_ex;
    logic flush_ex_mem;

    //WB
    logic wb_reg_write, wb_mem_to_reg;
    logic [31:0] wb_alu_result, wb_data_rdata;
    logic [4:0] wb_rd_addr;
    logic [31:0] wb_reg_wdata;


    //INSTRUCTION FETCH
    always_ff @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            if_pc <= 32'd0;
        end 
        else if (!stall_pc) begin
            if_pc <= if_next_pc; 
        end
    end 

    assign pc_out = if_pc;
    assign if_pc_plus_4 = if_pc + 32'd4;
    assign if_next_pc = (pc_src) ? mem_pc_target : if_pc_plus_4;

    // IF/ID
    riscv_pipe_if_id riscv_pipe_if_id (
        .clk     (clk),
        .reset_n (reset_n),
        .flush   (flush_if_id),
        .stall   (stall_if_id),
        .if_pc   (if_pc),
        .if_instr(inst_in),
        .id_pc   (id_pc),
        .id_instr(id_inst)
    );


    //INSTRUCTION DECODE
    assign id_rs1_addr = (id_inst[6:0] == 7'b0110111) ? 5'd0 : id_inst[19:15];
    assign id_rs2_addr = id_inst[24:20];
    assign id_rd_addr = id_inst[11:7];

    riscv_control_unit u_control (
        .opcode       (id_inst[6:0]),
        .branch       (id_branch),
        .mem_read     (id_mem_read),
        .mem_write    (id_mem_write),
        .mem_to_reg   (id_mem_to_reg),
        .alu_op       (id_alu_op),
        .alu_src      (id_alu_src),
        .reg_write    (id_reg_write),
        .illegal_instr()
    );

    riscv_alu_decoder u_alu_decoder (
        .alu_op  (id_alu_op),
        .funct3  (id_inst[14:12]),
        .funct7_5(id_inst[30]),
        .alu_ctrl(id_alu_ctrl)
    );

    riscv_imm_gen riscv_imm_gen (
        .inst(id_inst),
        .imm (id_imm)
    );

    riscv_regfile u_regfile (
        .clk      (clk),
        .reg_write(wb_reg_write),
        .rd_addr  (wb_rd_addr),
        .wr_data  (wb_reg_wdata),
        .rs1_addr (id_rs1_addr),
        .rs1_data (id_rs1_data),
        .rs2_addr (id_rs2_addr),
        .rs2_data (id_rs2_data)
    );

    // ID/EX
    riscv_pipe_id_ex riscv_pipe_id_ex (
        .clk          (clk),
        .reset_n      (reset_n),
        .stall         (stall_id_ex),
        .flush        (flush_id_ex),
        .id_reg_write (id_reg_write),
        .id_mem_to_reg(id_mem_to_reg),
        .id_branch    (id_branch),
        .id_mem_read  (id_mem_read),
        .id_mem_write (id_mem_write),
        .id_alu_src   (id_alu_src),
        .id_alu_ctrl  (id_alu_ctrl),
        .id_pc        (id_pc),
        .id_rs1_data  (id_rs1_data),
        .id_rs2_data  (id_rs2_data),
        .id_imm       (id_imm),
        .id_rs1_addr  (id_rs1_addr),
        .id_rs2_addr  (id_rs2_addr),
        .id_rd_addr   (id_rd_addr),
        .ex_reg_write (ex_reg_write),
        .ex_mem_to_reg(ex_mem_to_reg),
        .ex_branch    (ex_branch),
        .ex_mem_read  (ex_mem_read),
        .ex_mem_write (ex_mem_write),
        .ex_alu_src   (ex_alu_src),
        .ex_alu_ctrl  (ex_alu_ctrl),
        .ex_pc        (ex_pc),
        .ex_rs1_data  (ex_rs1_data),
        .ex_rs2_data  (ex_rs2_data),
        .ex_imm       (ex_imm),
        .ex_rs1_addr  (ex_rs1_addr),
        .ex_rs2_addr  (ex_rs2_addr),
        .ex_rd_addr   (ex_rd_addr)
    );


    //EXECUTE
    logic [1:0] forward_a;
    logic [1:0] forward_b;
    logic [31:0] forwarded_a;
    logic [31:0] forwarded_b;

    riscv_forwarding_unit riscv_forwarding_unit (
        .ex_rs1_addr  (ex_rs1_addr),
        .ex_rs2_addr  (ex_rs2_addr),
        .mem_reg_write(mem_reg_write),
        .mem_rd_addr  (mem_rd_addr),
        .wb_reg_write (wb_reg_write),
        .wb_rd_addr   (wb_rd_addr),
        .forward_a    (forward_a),
        .forward_b    (forward_b)
    );

    always_comb begin
        case (forward_a) 
            2'b10: forwarded_a = mem_alu_result;
            2'b01: forwarded_a = wb_reg_wdata;
            default: forwarded_a = ex_rs1_data;
        endcase
    end
    always_comb begin
        case (forward_b) 
            2'b10: forwarded_b = mem_alu_result;
            2'b01: forwarded_b = wb_reg_wdata;
            default: forwarded_b = ex_rs2_data;
        endcase
    end

    assign ex_alu_in_b = (ex_alu_src) ? ex_imm : forwarded_b;
    assign ex_pc_target = ex_pc + ex_imm;
    riscv_alu u_alu (
        .a       (forwarded_a),
        .b       (ex_alu_in_b),
        .alu_ctrl(ex_alu_ctrl),
        .result  (ex_alu_result),
        .zero    (ex_zero_flag)
    );

    riscv_hazard_unit riscv_hazard_unit (
        .pc_src      (pc_src),
        .ex_mem_read (ex_mem_read),
        .ex_rd_addr  (ex_rd_addr),
        .id_rs1_addr (id_rs1_addr),
        .id_rs2_addr (id_rs2_addr),
        .mem_stall   (mem_stall),
        .stall_pc    (stall_pc),
        .stall_if_id (stall_if_id),
        .stall_id_ex (stall_id_ex),
        .stall_ex_mem(stall_ex_mem),
        .stall_mem_wb(stall_mem_wb),
        .flush_if_id (flush_if_id),
        .flush_id_ex (flush_id_ex),
        .flush_ex_mem(flush_ex_mem)
    );

    // EX/MEM
    riscv_pipe_ex_mem riscv_pipe_ex_mem (
        .clk           (clk),
        .reset_n       (reset_n),
        .flush         (flush_ex_mem),
        .stall         (stall_ex_mem),
        .ex_reg_write  (ex_reg_write),
        .ex_mem_to_reg (ex_mem_to_reg),
        .ex_branch     (ex_branch),
        .ex_mem_read   (ex_mem_read),
        .ex_mem_write  (ex_mem_write),
        .ex_alu_result (ex_alu_result),
        .ex_rs2_data   (forwarded_b),
        .ex_rd_addr    (ex_rd_addr),
        .ex_pc_target  (ex_pc_target),
        .ex_zero_flag  (ex_zero_flag),
        .mem_reg_write (mem_reg_write),
        .mem_mem_to_reg(mem_mem_to_reg),
        .mem_branch    (mem_branch),
        .mem_mem_read  (mem_read),
        .mem_mem_write (mem_write),
        .mem_alu_result(mem_alu_result),
        .mem_rs2_data  (mem_rs2_data),
        .mem_rd_addr   (mem_rd_addr),
        .mem_pc_target (mem_pc_target),
        .mem_zero_flag (mem_zero_flag)
    );


    //MEMORY 
    assign data_addr = mem_alu_result;
    assign data_wdata = mem_rs2_data;
    assign pc_src = mem_branch & mem_zero_flag;

    // MEM/WB
    riscv_pipe_mem_wb riscv_pipe_mem_wb (
        .clk           (clk),
        .reset_n       (reset_n),
        .stall         (stall_mem_wb),
        .mem_reg_write (mem_reg_write),
        .mem_mem_to_reg(mem_mem_to_reg),
        .mem_alu_result(mem_alu_result),
        .mem_data_rdata(data_rdata),
        .mem_rd_addr   (mem_rd_addr),
        .wb_reg_write  (wb_reg_write),
        .wb_mem_to_reg (wb_mem_to_reg),
        .wb_alu_result (wb_alu_result),
        .wb_data_rdata (wb_data_rdata),
        .wb_rd_addr    (wb_rd_addr)
    );

    //WRITEBACK
    assign wb_reg_wdata = (wb_mem_to_reg) ? wb_data_rdata : wb_alu_result;

endmodule