# ModelSim DO script for Project 11: Automatic Gate Controller
# Usage in ModelSim GUI: File -> Change Directory to sim/ -> Tools -> Tcl -> Execute Macro -> run_sim.do

vlib work
vmap work work

vcom -93 ../rtl/input_sync.vhd
vcom -93 ../rtl/debouncer.vhd
vcom -93 ../rtl/edge_detector.vhd
vcom -93 ../rtl/delay_timer.vhd
vcom -93 ../rtl/gate_fsm.vhd
vcom -93 ../rtl/gate_datapath.vhd
vcom -93 ../rtl/automatic_gate_top.vhd
vcom -93 ../tb/tb_automatic_gate.vhd

vsim -voptargs=+acc work.tb_automatic_gate

add wave -divider "1. Clock & Reset"
add wave -color Gold   /tb_automatic_gate/clk
add wave -color Red    /tb_automatic_gate/rst

add wave -divider "2. External Inputs"
add wave -color Cyan   /tb_automatic_gate/btn_in
add wave -color Cyan   /tb_automatic_gate/limit_open
add wave -color Cyan   /tb_automatic_gate/limit_close
add wave -color Orange /tb_automatic_gate/obstacle_sensor

add wave -divider "3. Internal Conditioning & Timer"
add wave /tb_automatic_gate/dut/btn_sync
add wave /tb_automatic_gate/dut/btn_clean
add wave -color Yellow /tb_automatic_gate/dut/btn_pulse
add wave /tb_automatic_gate/dut/u_gate_fsm/state_reg
add wave /tb_automatic_gate/dut/u_gate_datapath/u_delay_timer/cnt_reg
add wave /tb_automatic_gate/dut/timer_done

add wave -divider "4. Outputs"
add wave -color Green  /tb_automatic_gate/motor_open
add wave -color Magenta /tb_automatic_gate/motor_close
add wave /tb_automatic_gate/led_open
add wave /tb_automatic_gate/led_close
add wave -color Orange /tb_automatic_gate/alarm_obstacle
add wave -color Red    /tb_automatic_gate/fault_led
add wave -radix binary /tb_automatic_gate/seg7_status
add wave -radix binary /tb_automatic_gate/state_code

run -all
wave zoom full
