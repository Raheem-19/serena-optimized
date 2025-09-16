@echo off
REM Optimized MCP Server Startup Script for Windows
REM This script activates the virtual environment and starts the optimized server

echo Starting Optimized MCP Server...
echo.

REM Check if virtual environment exists
if not exist "venv-new\Scripts\activate.bat" (
    echo Error: Virtual environment not found at venv-new
    echo Please run install_serena.bat first to set up the environment
    pause
    exit /b 1
)

REM Activate virtual environment
echo Activating virtual environment...
call venv-new\Scripts\activate.bat

REM Check if activation was successful
if errorlevel 1 (
    echo Error: Failed to activate virtual environment
    pause
    exit /b 1
)

REM Start the optimized server
echo Starting optimized MCP server...
python start_optimized_server.py

REM Deactivate virtual environment when done
deactivate

echo.
echo Server stopped.
pause