`timescale 1ns/1ps

module riscv_forwarding_unit (
    input logic [4:0] ex_rs1_addr,
    input logic [4:0] ex_rs2_addr,

    //feedback from mem (cycle 4)
    input logic mem_reg_write,
    input logic [4:0] mem_rd_addr,

    //feedback from wb (cycle 5)
    input logic wb_reg_write,
    input logic [4:0] wb_rd_addr,

    //output mux 00=normal, 10=steal from mem, 01=steal from wb
    output logic [1:0] forward_a,
    output logic [1:0] forward_b
);

    always_comb begin
        //forward A logic
        //priority 1 - the most recent math result (mem stage)
        if (mem_reg_write && (mem_rd_addr != 5'd0) && (mem_rd_addr == ex_rs1_addr)) begin
            forward_a = 2'b10;
        end
        //priority 2 - the older result (wb stage)
        else if (wb_reg_write && (wb_rd_addr != 5'd0) && (wb_rd_addr == ex_rs1_addr)) begin
            forward_a = 2'b01;
        end
        else begin
            forward_a = 2'b00;
        end

        //forward B logic
        if (mem_reg_write && (mem_rd_addr != 5'd0) && (mem_rd_addr == ex_rs2_addr)) begin
            forward_b = 2'b10;
        end
        else if (wb_reg_write && (wb_rd_addr != 5'd0) && (wb_rd_addr == ex_rs2_addr)) begin
            forward_b = 2'b01;
        end
        else begin
            forward_b = 2'b00;
        end
    end

endmodule