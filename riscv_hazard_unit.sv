`timescale 1ns/1ps

module riscv_hazard_unit (
    input logic pc_src, //the jump decision from mem stage
    output logic flush_if_id,
    output logic flush_id_ex,
    output logic flush_ex_mem
);

    always_comb begin
        if (pc_src) begin
            flush_if_id = 1'b1;
            flush_id_ex = 1'b1;
            flush_ex_mem = 1'b1;
        end
        else begin
            flush_if_id = 1'b0;
            flush_id_ex = 1'b0;
            flush_ex_mem = 1'b0;
        end
    end

endmodule