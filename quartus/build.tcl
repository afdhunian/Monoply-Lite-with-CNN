package require ::quartus::project

set project_name MonopolyLite
set qsf_dir [file dirname [info script]]

project_new $project_name -overwrite
set_global_assignment -name FAMILY "Cyclone V"
set_global_assignment -name DEVICE 5CSXFC6D6F31C6
set_global_assignment -name TOP_LEVEL_ENTITY cnn_top
set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output

set_global_assignment -name VERILOG_FILE [file normalize [file join $qsf_dir ../verilog/rtl/cnn_top.v]]
set_global_assignment -name VERILOG_FILE [file normalize [file join $qsf_dir ../verilog/rtl/weight_rom.v]]
set_global_assignment -name VERILOG_FILE [file normalize [file join $qsf_dir ../verilog/rtl/bias_rom.v]]
set_global_assignment -name VERILOG_FILE [file normalize [file join $qsf_dir ../verilog/rtl/maxpool.v]]
set_global_assignment -name VERILOG_FILE [file normalize [file join $qsf_dir ../verilog/rtl/relu_quant.v]]
set_global_assignment -name VERILOG_FILE [file normalize [file join $qsf_dir ../verilog/rtl/argmax.v]]
set_global_assignment -name SDC_FILE [file normalize [file join $qsf_dir MonopolyLite.sdc]]

set_global_assignment -name NUM_PARALLEL_PROCESSORS 2

project_close
