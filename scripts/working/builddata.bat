@echo off
echo.
echo Building compiler data for Guilds...
echo ======================================
echo.
XScriptCompiler.exe --builddata x3fl_up.xml --out default_data.dat --scan_scripts --gamedir "../.." --verbose
if errorlevel 1 (
    echo Build failed.
    exit /b 1
)
echo Copying data file...
copy /Y default_data.dat XScript_X3FL_Guilds.dat