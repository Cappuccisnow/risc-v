`timescale 1ns/1ps

module riscv_control_unit (
    input logic [6:0] opcode,

    output logic branch,
    output logic mem_read,
    output logic mem_write,
    output logic mem_to_reg,
    output logic [1:0] alu_op,
    output logic alu_src,
    output logic reg_write,
    output logic illegal_instr
);
    localparam R_TYPE = 7'b0110011; //add, sub, sll, ...
    localparam I_TYPE = 7'b0010011; //addi, slti, xori, ...
    localparam LOAD = 7'b0000011; //lw, lh, lb
    localparam STORE = 7'b0100011; //sw, sh, sb
    localparam BRANCH = 7'b1100011; //beq, bne, blt, bge
    localparam LUI = 7'b0110111; //

    always_comb begin
        branch = 1'b0;
        mem_read = 1'b0;
        mem_write = 1'b0;
        mem_to_reg = 1'b0;
        alu_op = 2'b00;
        alu_src = 1'b0;
        reg_write = 1'b0;

        case (opcode) 
            R_TYPE: begin
                //ex: add x10, x11, x12
                reg_write = 1'b1;
                alu_op = 2'b10; //look at funct3/7
            end

            I_TYPE: begin
                //ex: addi x10, x11, 5
                alu_src = 1'b1;
                reg_write = 1'b1;
                alu_op = 2'b11; //look at funct3
            end

            LOAD: begin
                //lw x10, 4(x11)
                alu_src = 1'b1;
                mem_read = 1'b1;
                mem_to_reg = 1'b1;
                reg_write = 1'b1;
                alu_op = 2'b00;
            end

            STORE: begin
                //sw x10, 4(x11)
                alu_src = 1'b1;
                mem_write = 1'b1;
                alu_op = 2'b00;
            end

            BRANCH: begin
                //beq x11, x12, label
                branch = 1'b1;
                alu_op = 2'b01;
            end

            LUI: begin
                //lui x1, 0x40010
                alu_src = 1'b1;
                reg_write = 1'b1;
                alu_op = 2'b00;
            end
            
            default: begin
                illegal_instr = 1'b1;
            end
        endcase
    end

endmodule