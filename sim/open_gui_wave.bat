@echo off
for %%I in ("%~dp0.") do cd /d "%%~sI"
if exist work rmdir /s /q work
start "" vsim -do run_sim.do
