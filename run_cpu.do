quit -sim
vlib work
vmap work work

vlog -sv riscv_alu.sv
vlog -sv riscv_alu_decoder.sv
vlog -sv riscv_control_unit.sv
vlog -sv riscv_core_top.sv
vlog -sv riscv_imm_gen.sv
vlog -sv riscv_regfile.sv
vlog -sv tb_riscv_core.sv

vsim -voptargs="+acc" work.tb_riscv_core

add wave -divider "System"
add wave -color "white" /tb_riscv_core/clk
add wave -color "white" /tb_riscv_core/reset_n

add wave -divider "Fetch stage"
add wave -color "yellow" /tb_riscv_core/u_cpu/pc_reg
add wave -color "yellow" /tb_riscv_core/inst_in

add wave -divider "Register file" 
add wave -color "cyan" /tb_riscv_core/u_cpu/u_regfile/registers[10]
add wave -color "cyan" /tb_riscv_core/u_cpu/u_regfile/registers[11]
add wave -color "cyan" /tb_riscv_core/u_cpu/u_regfile/registers[12]

add wave -divider "Memory stage" 
add wave -color "magenta" /tb_riscv_core/mem_write
add wave -color "magenta" /tb_riscv_core/data_addr
add wave -color "magenta" /tb_riscv_core/data_wdata

run -all

radix hex
wave zoomfull