@echo off
cd /d "%~dp0"
call "%~dp0rojo.cmd" build default.project.json -o StealMyCustomers.rbxl
echo.
echo Build complete. Open StealMyCustomers.rbxl in Roblox Studio.
pause
