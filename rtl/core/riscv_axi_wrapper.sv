// ===============================================================================
// memory mapped i/o (mmio) 
// take the cpu's 32 bit address space and draw a hard boundary line in silicon
// if address is < 0x4000_0000, the memory is considered fast, this is the internal sram
//      the router connects the cpu directly to sram (no stall)
// if address is > 0x4000_0000, memory is considered slow, these are physical peripherals on apb bus
//      the router sends stall signal into hazard unit, freezes the PC and pipeline
// while the cpu is frozen, the router translates cpu's request into an axi transaction, talks to Interconnect, 
// waits for response, hands the peripheral data back to cpu and releases the brake

// ===============================================================================

`timescale 1ns/1ps  

module riscv_axi_wrapper (
    input logic clk,
    input logic reset_n,

    //cpu interface
    input logic [31:0] cpu_mem_addr,
    input logic [31:0] cpu_mem_wdata,
    input logic cpu_mem_read,
    input logic cpu_mem_write,

    output logic [31:0] cpu_mem_rdata,
    output logic stall_cpu,

    //fast sram interface
    output logic [31:0] sram_addr,
    output logic [31:0] sram_wdata,
    output logic sram_read,
    output logic sram_write,
    input logic [31:0] sram_rdata,

    //axi lite master
    //write 
    output logic [31:0] awaddr,
    output logic awvalid,
    input logic awready,
    output logic [31:0] wdata,
    output logic wvalid,
    input logic wready,
    input logic [1:0] bresp,    //hardcoded 00
    input logic bvalid,
    output logic bready,
    //read
    output logic [31:0] araddr,
    output logic arvalid,
    input logic arready,
    input logic [31:0] rdata,
    input logic [1:0] rresp,    //hardcoded 00
    input logic rvalid,
    output logic rready
);
    //memory mapped io, draw boundary at 0x4000_0000
    logic is_mmio;
    assign is_mmio = (cpu_mem_addr >= 32'h4000_0000);

    //fast sram routing
    assign sram_addr = cpu_mem_addr;
    assign sram_wdata = cpu_mem_wdata;
    assign sram_read = (!is_mmio) ? cpu_mem_read : 1'b0;
    assign sram_write = (!is_mmio) ? cpu_mem_write : 1'b0;

    typedef enum logic [2:0] { 
        IDLE,
        AXI_WRITE_REQ,
        AXI_WRITE_RESP,
        AXI_READ_REQ,
        AXI_READ_RESP, 
        DONE
    } state_t;
    state_t state, next_state;

    //stall if targeting slow peripherals, or in a bus transaction
    assign stall_cpu = (is_mmio && (cpu_mem_read || cpu_mem_write) && (state != DONE));

    assign cpu_mem_rdata = is_mmio ? rdata : sram_rdata;

    always_ff @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            state <= IDLE;
        end
        else begin
            state <= next_state;
        end
    end

    always_comb begin
        next_state = state;
        awvalid = 1'b0;
        wvalid = 1'b0;
        bready = 1'b0;
        arvalid = 1'b0;
        rready = 1'b0;
        awaddr = cpu_mem_addr;
        wdata = cpu_mem_wdata;
        araddr = cpu_mem_addr;

        case (state) 
            IDLE: begin

                if (is_mmio) begin                
                    if (cpu_mem_write) begin
                        next_state = AXI_WRITE_REQ;
                    end
                    else if (cpu_mem_read) begin
                        next_state = AXI_READ_REQ;
                    end
                end
            end

            AXI_WRITE_REQ: begin
                awvalid = 1'b1;
                wvalid = 1'b1;
                if (awready && wready) begin
                    next_state = AXI_WRITE_RESP;
                end
            end

            AXI_WRITE_RESP: begin
                bready = 1'b1;
                if (bvalid) begin
                    next_state = DONE;
                end
            end

            AXI_READ_REQ: begin
                arvalid = 1'b1;
                if (arready) begin
                    next_state = AXI_READ_RESP;
                end
            end

            AXI_READ_RESP: begin
                rready = 1'b1;
                if (rvalid) begin
                    next_state = DONE;
                end
            end

            DONE: begin
                next_state = IDLE;
            end
            default: next_state = IDLE;
        endcase
    end

    
endmodule