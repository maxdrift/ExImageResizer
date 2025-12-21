@echo off
REM Generic command wrapper for ExImageResizer release (Windows)
REM This script handles all CLI commands (resize, info, thumbnail, etc.)
REM Usage: This script is called from the main release binary, which sets up ERTS paths
REM The main release binary routes commands to scripts in priv/commands/

REM Get the directory where this script is located
set "SCRIPT_DIR=%~dp0"
set "SCRIPT_DIR=%SCRIPT_DIR:~0,-1%"

REM Navigate up until we find bin\ex_image_resizer.bat
set "RELEASE_ROOT=%SCRIPT_DIR%"
:find_bin
if exist "%RELEASE_ROOT%\bin\ex_image_resizer.bat" goto found_bin
set "RELEASE_ROOT=%RELEASE_ROOT%\.."
if "%RELEASE_ROOT%"=="%RELEASE_ROOT:\..%" goto not_found
goto find_bin

:not_found
echo Error: Could not find release binary >&2
exit /b 1

:found_bin
REM Get the command name from the script name (without .bat extension)
set "COMMAND_NAME=%~n0"

REM Build Elixir list format from arguments
setlocal enabledelayedexpansion
set "ARGS=["
set "FIRST=1"
for %%a in (%*) do (
    if !FIRST!==1 (
        set "FIRST=0"
    ) else (
        set "ARGS=!ARGS!, "
    )
    REM Escape quotes and backslashes for Elixir string
    set "ARG=%%a"
    set "ARG=!ARG:\=\\!"
    set "ARG=!ARG:"=\"!"
    set "ARGS=!ARGS!\"!ARG!\""
)
set "ARGS=!ARGS!]"

REM Prepend command name
if "%*"=="" (
    set "FULL_ARGS=[\"%COMMAND_NAME%\"]"
) else (
    set "FULL_ARGS=[\"%COMMAND_NAME%\", "
    set "FULL_ARGS=!FULL_ARGS!!ARGS:~1!
)

REM Execute the CLI using eval
REM The main release binary will set up ERTS paths automatically
REM We use call to ensure proper batch file execution
call "%RELEASE_ROOT%\bin\ex_image_resizer.bat" eval "ExImageResizer.CLI.main(!FULL_ARGS!)"
exit /b %ERRORLEVEL%
