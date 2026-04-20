`timescale 1ns/1ps

module riscv_alu (
    input logic [31:0] a,
    input logic [31:0] b,
    input logic [3:0] alu_ctrl,
    output logic [31:0] result,
    output logic zero
);

    localparam ALU_ADD = 4'b0000;
    localparam ALU_SUB = 4'b1000;
    localparam ALU_SLL = 4'b0001; // shift left logical
    localparam ALU_SLT = 4'b0010; //set less than (signed)
    localparam ALU_SLTU = 4'b0011; //set less than unsigned
    localparam ALU_XOR = 4'b0100;
    localparam ALU_SRL = 4'b0101; //shift right logical
    localparam ALU_SRA = 4'b1101; //sfhit right arithmetic
    localparam ALU_OR = 4'b0110;
    localparam ALU_AND = 4'b0111;

    always_comb begin
        case (alu_ctrl)
            ALU_ADD: result = a + b;
            ALU_SUB: result = a - b;
            ALU_SLL: result = a << b[4:0]; //only shift bottom 5 bits
            ALU_XOR: result = a ^ b;
            ALU_SRL: result = a >> b[4:0];
            ALU_OR: result = a | b;
            ALU_AND: result = a & b;

            ALU_SLT: result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
            ALU_SLTU: result = (a < b) ? 32'd1 : 32'd0;
            ALU_SRA: result = $unsigned($signed(a) >>> b[4:0]);

            default: result = 32'd0;
        endcase 
    end

    assign zero = (result == 32'd0);

endmodule