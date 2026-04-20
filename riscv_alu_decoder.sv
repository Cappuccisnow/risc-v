`timescale 1ns/1ps

module riscv_alu_decoder (
    input logic [1:0] alu_op,
    input logic [2:0] funct3,
    input logic funct7_5,

    output logic [3:0] alu_ctrl
);

    always_comb begin
        case (alu_op) 
            2'b00: alu_ctrl = 4'b0000; //load/store
            2'b01: alu_ctrl = 4'b1000; //branch
            default: begin
                case (funct3) 
                    3'b000: begin
                        if (alu_op == 2'b10 && funct7_5 == 1'b1) begin
                            alu_ctrl = 4'b1000; //sub
                        end
                        else begin
                            alu_ctrl = 4'b0000; //add
                        end
                    end

                    3'b001: alu_ctrl = 4'b0001; //sll
                    3'b010: alu_ctrl = 4'b0010; //slt
                    3'b011: alu_ctrl = 4'b0011; //sltu
                    3'b100: alu_ctrl = 4'b0100; //xor

                    3'b101: begin //srl or sra
                        if (funct7_5 == 1'b1) begin
                            alu_ctrl = 4'b1101;
                        end
                        else begin
                            alu_ctrl = 4'b0101;
                        end
                    end

                    3'b110: alu_ctrl = 4'b0110; //or
                    3'b111: alu_ctrl = 4'b0111; //and
                endcase
            end
        endcase
    end

endmodule