catch {quit -sim} 

set PROJECT_DIR "C:/Users/ADMIN/Documents/projects/riscv_soc"
cd $PROJECT_DIR/sim

if {[file exists work]} {
	vdel -lib work -all
}

vlib work
vmap work work

# peripherals
vlog -sv ../rtl/peripherals/async_fifo.sv
vlog -sv ../rtl/peripherals/dual_port_ram.sv
vlog -sv ../rtl/peripherals/fifo_rptr.sv
vlog -sv ../rtl/peripherals/fifo_wptr.sv
vlog -sv ../rtl/peripherals/sync_ptr.sv

vlog -sv ../rtl/peripherals/spi_core.sv
vlog -sv ../rtl/peripherals/i2c_master.sv
vlog -sv ../rtl/peripherals/apb_spi_bridge.sv
vlog -sv ../rtl/peripherals/apb_i2c_bridge.sv

# interconnect
vlog -sv ../rtl/interconnect/axi_apb_bridge.sv

#if {0} 
# risc-v core
vlog -sv ../rtl/core/riscv_alu.sv
vlog -sv ../rtl/core/riscv_alu_decoder.sv

vlog -sv ../rtl/core/riscv_control_unit.sv
vlog -sv ../rtl/core/riscv_core_top.sv
vlog -sv ../rtl/core/riscv_soc_top.sv

vlog -sv ../rtl/core/riscv_imm_gen.sv
vlog -sv ../rtl/core/riscv_regfile.sv
vlog -sv ../rtl/core/riscv_forwarding_unit.sv
vlog -sv ../rtl/core/fast_sram.sv
vlog -sv ../rtl/core/riscv_hazard_unit.sv

vlog -sv ../rtl/core/riscv_pipe_if_id.sv
vlog -sv ../rtl/core/riscv_pipe_id_ex.sv
vlog -sv ../rtl/core/riscv_pipe_ex_mem.sv
vlog -sv ../rtl/core/riscv_pipe_mem_wb.sv
vlog -sv ../rtl/core/riscv_axi_wrapper.sv


# testbench

vlog -sv ../tb/tb_riscv_soc.sv


vsim -voptargs="+acc" work.tb_riscv_soc

run -all

wave zoomfull
