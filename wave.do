if {![file exists work]} {vlib work}
vmap work work
vlog -work work rtl/*.v tb/testbench.sv
vsim -voptargs=+acc work.testbench
add wave -divider "Clock and Fetch"
add wave sim:/testbench/clk
add wave sim:/testbench/reset
add wave sim:/testbench/dut/pc
add wave sim:/testbench/dut/if_id_instruction
add wave -divider "Hazards and Forwarding"
add wave sim:/testbench/dut/forward_a
add wave sim:/testbench/dut/forward_b
add wave sim:/testbench/dut/load_use_stall
add wave sim:/testbench/dut/pc_write
add wave sim:/testbench/dut/if_id_write
add wave sim:/testbench/dut/if_id_flush
add wave sim:/testbench/dut/id_ex_flush
add wave -divider "Execute and Writeback"
add wave sim:/testbench/dut/alu_result
add wave sim:/testbench/dut/ex_mem_write_reg
add wave sim:/testbench/dut/mem_wb_write_reg
add wave sim:/testbench/dut/mem_wb_write_data
run -all
