quit -sim
vlib work
vmap work work

vlog -sv riscv_alu.sv
vlog -sv riscv_alu_decoder.sv
vlog -sv riscv_control_unit.sv
vlog -sv riscv_core_top.sv
vlog -sv riscv_imm_gen.sv
vlog -sv riscv_regfile.sv
vlog -sv riscv_forwarding_unit.sv

vlog -sv riscv_pipe_if_id.sv
vlog -sv riscv_pipe_id_ex.sv
vlog -sv riscv_pipe_ex_mem.sv
vlog -sv riscv_pipe_mem_wb.sv

vlog -sv tb_riscv_core.sv

vsim -voptargs="+acc" work.tb_riscv_core

add wave -divider "System"
add wave -color "white" /tb_riscv_core/clk
add wave -color "white" /tb_riscv_core/reset_n

add wave -divider "IF stage"
add wave -color "yellow" -radix hex /tb_riscv_core/u_cpu/if_pc
add wave -color "yellow" -radix hex /tb_riscv_core/inst_in

add wave -divider "ID stage"
add wave -color "orange" -radix hex /tb_riscv_core/u_cpu/id_inst
add wave -color "orange" -radix unsigned /tb_riscv_core/u_cpu/id_rs1_addr
add wave -color "orange" -radix unsigned /tb_riscv_core/u_cpu/id_rs2_addr

add wave -divider "EX stage and forwarding"
add wave -color "red" -radix unsigned /tb_riscv_core/u_cpu/ex_rs1_addr
add wave -color "red" -radix unsigned /tb_riscv_core/u_cpu/ex_rs2_addr
add wave -color "red" -radix binary /tb_riscv_core/u_cpu/forward_a
add wave -color "red" -radix binary /tb_riscv_core/u_cpu/forward_b
add wave -color "red" -radix dec /tb_riscv_core/u_cpu/forwarded_a
add wave -color "red" -radix dec /tb_riscv_core/u_cpu/forwarded_b
add wave -color "red" -radix dec /tb_riscv_core/u_cpu/ex_alu_result

add wave -divider "Memory stage" 
add wave -color "magenta" /tb_riscv_core/mem_write
add wave -color "magenta" -radix hex /tb_riscv_core/data_addr
add wave -color "magenta" -radix hex /tb_riscv_core/data_wdata

add wave -divider "Register file" 
add wave -color "cyan" -radix dec /tb_riscv_core/u_cpu/u_regfile/registers[10]
add wave -color "cyan" -radix dec /tb_riscv_core/u_cpu/u_regfile/registers[11]
add wave -color "cyan" -radix dec /tb_riscv_core/u_cpu/u_regfile/registers[12]


run -all

wave zoomfull