@echo off
for %%I in ("%~dp0.") do cd /d "%%~sI"
if exist work rmdir /s /q work
vlib work
if errorlevel 1 exit /b 1
vcom -93 ..\rtl\input_sync.vhd ..\rtl\debouncer.vhd ..\rtl\edge_detector.vhd ..\rtl\delay_timer.vhd ..\rtl\gate_fsm.vhd ..\rtl\gate_datapath.vhd ..\rtl\automatic_gate_top.vhd ..\tb\tb_automatic_gate.vhd
if errorlevel 1 exit /b 1
vsim -c -do "run -all; quit -f" work.tb_automatic_gate
