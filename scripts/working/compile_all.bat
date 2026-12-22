@echo off
setlocal EnableDelayedExpansion

:: ============================================================
::  XScript Batch Compiler
::  Compiles all .xs files in a directory to .xml
::
::  Usage:
::    compile_all.bat
::    compile_all.bat "C:\Scripts"
::    compile_all.bat "C:\Scripts" "C:\Output"
:: ============================================================

:: ── Configuration (optional - leave blank to auto-detect) ────
set "COMPILER="
set "DATA_FILE="
set "OUTPUT_DIR="

:: ── Source directory ──────────────────────────────────────────
set "SCRIPT_DIR=%~dp0\src"
if not "%~1"=="" set "SCRIPT_DIR=%~1"
if not "%~2"=="" set "OUTPUT_DIR=%~2"

:: Remove trailing backslash
if "%SCRIPT_DIR:~-1%"=="\" set "SCRIPT_DIR=%SCRIPT_DIR:~0,-1%"

:: ── Auto-detect compiler ──────────────────────────────────────
if not "%COMPILER%"=="" goto compiler_found

if exist "%~dp0XScriptCompiler.exe" (
    set "COMPILER=%~dp0XScriptCompiler.exe"
    goto compiler_found
)
if exist "%SCRIPT_DIR%\XScriptCompiler.exe" (
    set "COMPILER=%SCRIPT_DIR%\XScriptCompiler.exe"
    goto compiler_found
)
where XScriptCompiler.exe >nul 2>&1
if %errorlevel%==0 (
    set "COMPILER=XScriptCompiler.exe"
    goto compiler_found
)
echo ERROR: XScriptCompiler.exe not found.
echo Place it in the same folder as this batch file, or set COMPILER at the top.
exit /b 1

:compiler_found

:: ── Auto-detect data file ─────────────────────────────────────
if not "%DATA_FILE%"=="" goto data_found

if exist "%~dp0XScript_X3FL_Guilds.dat" (
    set "DATA_FILE=%~dp0XScript_X3FL_Guilds.dat"
    goto data_found
)
if exist "%~dp0x3fl.dat" (
    set "DATA_FILE=%~dp0x3fl.dat"
    goto data_found
)
if exist "%~dp0default_data.dat" (
    set "DATA_FILE=%~dp0default_data.dat"
    goto data_found
)
if exist "%SCRIPT_DIR%\x3fl.dat" (
    set "DATA_FILE=%SCRIPT_DIR%\x3fl.dat"
    goto data_found
)
if exist "%SCRIPT_DIR%\default_data.dat" (
    set "DATA_FILE=%SCRIPT_DIR%\default_data.dat"
    goto data_found
)
echo ERROR: No data file found.
echo Place x3fl.dat or default_data.dat next to this batch file.
exit /b 1

:data_found

:: ── Validate source directory ─────────────────────────────────
if not exist "%SCRIPT_DIR%" (
    echo ERROR: Directory not found: %SCRIPT_DIR%
    exit /b 1
)

:: ── Create output directory if specified ──────────────────────
if not "%OUTPUT_DIR%"=="" (
    if not exist "%OUTPUT_DIR%" mkdir "%OUTPUT_DIR%"
)

:: ── Print header ──────────────────────────────────────────────
echo.
echo ============================================================
echo  XScript Batch Compiler
echo ============================================================
echo  Source  : %SCRIPT_DIR%
if "%OUTPUT_DIR%"=="" (
    echo  Output  : alongside source files
) else (
    echo  Output  : %OUTPUT_DIR%
)
echo  Compiler: %COMPILER%
echo  Data    : %DATA_FILE%
echo ============================================================
echo.

:: ── Compile loop ─────────────────────────────────────────────
set /a TOTAL=0
set /a SUCCESS=0
set /a FAILED=0

for %%F in ("%SCRIPT_DIR%\*.xs") do (
    set /a TOTAL+=1

    if "%OUTPUT_DIR%"=="" (
        set "OUTPUT=%%~dpnF.xml"
    ) else (
        set "OUTPUT=%OUTPUT_DIR%\%%~nF.xml"
    )

    echo Compiling: %%~nxF
    "%COMPILER%" --load_data "%DATA_FILE%" --compile "%%F" --out "!OUTPUT!" --scan_scripts

    if !errorlevel!==0 (
        set /a SUCCESS+=1
        echo   OK
    ) else (
        set /a FAILED+=1
        echo   FAILED
    )
    echo.
)

:: ── Summary ───────────────────────────────────────────────────
echo ============================================================
if %TOTAL%==0 (
    echo  No .xs files found in: %SCRIPT_DIR%
    echo ============================================================
    exit /b 0
)

echo  Total   : %TOTAL%
echo  Success : %SUCCESS%
echo  Failed  : %FAILED%
echo ============================================================
echo.

if %FAILED% GTR 0 exit /b 1
exit /b 0
