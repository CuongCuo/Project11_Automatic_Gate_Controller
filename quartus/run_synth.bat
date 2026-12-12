@echo off
for %%I in ("%~dp0.") do cd /d "%%~sI"
"D:\Quadrus\quartus\bin64\quartus_map.exe" automatic_gate_controller --read_settings_files=on --write_settings_files=off
