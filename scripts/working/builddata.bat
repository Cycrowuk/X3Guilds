@echo off
echo.
echo Building compiler data for Guilds...
echo ======================================
echo.
XScriptCompiler.exe --builddata x3fl_up.xml --out default_data.dat --scan_scripts --gamedir "../.." --verbose
xcopy /Y /i default_data.dat X3FL_Guilds.dat > nul
