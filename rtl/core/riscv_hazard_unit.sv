`timescale 1ns/1ps

module riscv_hazard_unit (
    input logic pc_src, //the jump decision from mem stage

    input logic ex_mem_read,
    input logic [4:0] ex_rd_addr,
    input logic [4:0] id_rs1_addr,
    input logic [4:0] id_rs2_addr,

    //axi memory stall
    input logic mem_stall, 

    output logic stall_pc,
    output logic stall_if_id,
    output logic stall_id_ex,
    output logic stall_ex_mem,
    output logic stall_mem_wb, 

    output logic flush_if_id,
    output logic flush_id_ex,
    output logic flush_ex_mem
);

    logic load_use_hazard;

    //detect if inst in EX is a 'load'
    //or if its dest reg matches either src regs in ID 
    always_comb begin
        if (ex_mem_read && (ex_rd_addr != 5'd0) && ((ex_rd_addr == id_rs1_addr) || (ex_rd_addr == id_rs2_addr))) begin
            load_use_hazard = 1'b1;
        end
        else begin
            load_use_hazard = 1'b0;
        end
    end

    always_comb begin        
        stall_pc = 1'b0;
        stall_if_id = 1'b0;
        stall_id_ex = 1'b0;
        stall_ex_mem = 1'b0;
        stall_mem_wb = 1'b0;
        flush_if_id = 1'b0;
        flush_id_ex = 1'b0;
        flush_ex_mem = 1'b0;
    
        if (mem_stall) begin
            //priority 1: global axi freeze
            //stall all
            stall_pc = 1'b1;
            stall_if_id = 1'b1;
            stall_id_ex = 1'b1;
            stall_ex_mem = 1'b1;
            stall_mem_wb = 1'b1;         
        end 
        else if (pc_src) begin
            //priority 2: branch taken
            //flush wrong inst out
            flush_if_id = 1'b1;
            flush_id_ex = 1'b1;
            flush_ex_mem = 1'b1;
        end
        else if (load_use_hazard) begin
            //priority 3: load use hazard
            //freeze PC and ID stage, inject bubble into EX
            stall_pc = 1'b1;
            stall_if_id = 1'b1;
            flush_id_ex = 1'b1;
        end
    end

endmodule