# Run every unit testbench in QuestaSim:  do questa/unit_tests.do
if {![file exists work]} {vlib work}
vmap work work
vlog -work work rtl/*.v tb/unit/*
foreach t {tb_alu tb_data_memory tb_pipeline_registers tb_execution_datapath \
           tb_forwarding_unit tb_hazard_detection_unit tb_pipeline_control \
           tb_dependency_paths tb_pranaya_modules} {
    vsim -c work.$t
    run -all
    quit -sim
}
