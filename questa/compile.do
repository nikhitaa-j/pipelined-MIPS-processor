if {![file exists work]} {vlib work}
vmap work work
vlog -work work rtl/*.v tb/testbench.sv
vsim -voptargs=+acc work.testbench
run -all
