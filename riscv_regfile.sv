`timescale 1ns/1ps

module riscv_regfile (
    input logic clk,

    //write ports
    input logic reg_write,
    input logic [4:0] rd_addr, 
    input logic [31:0] wr_data,

    //read port 1
    input logic [4:0] rs1_addr,
    output logic [31:0] rs1_data,

    //read port 2
    input logic [4:0] rs2_addr,
    output logic [31:0] rs2_data
);

    logic [31:0] registers [31:0];

    //write
    always_ff @(posedge clk) begin
        if (reg_write && (rd_addr != 5'd0)) begin //leave addr 0 alone
            registers[rd_addr] <= wr_data;
        end
    end

    //read
    assign rs1_data = (rs1_addr == 5'd0) ? 32'd0 : registers[rs1_addr];
    assign rs2_data = (rs2_addr == 5'd0) ? 32'd0 : registers[rs2_addr];
endmodule