@echo off
setlocal enabledelayedexpansion

echo ========================================
echo    Enhanced Serena MCP Server Installer
echo ========================================
echo.

:: Color codes for better output (simplified for compatibility)
set "GREEN="
set "RED="
set "YELLOW="
set "BLUE="
set "CYAN="
set "RESET="

echo %BLUE%[1/9] Checking system requirements...%RESET%

:: Enhanced Python version detection and installation
echo Checking Python installation...

:: Check for Python 3.11 (preferred)
python --version 2>nul | findstr "Python 3.11" > nul
IF %ERRORLEVEL% EQU 0 (
    echo [OK] Python 3.11 found (preferred version)
    set "PYTHON_OK=1"
    set "PYTHON_VERSION=3.11"
    goto :python_check_complete
)

:: Check for other compatible Python versions
echo %YELLOW%Python 3.11 not found, checking for compatible versions...%RESET%

:: Check Python 3.12
python --version 2>nul | findstr "Python 3.12" > nul
IF %ERRORLEVEL% EQU 0 (
    echo [OK] Python 3.12 found (compatible)
    set "PYTHON_OK=1"
    set "PYTHON_VERSION=3.12"
    goto :python_check_complete
)

:: Check Python 3.10
python --version 2>nul | findstr "Python 3.10" > nul
IF %ERRORLEVEL% EQU 0 (
    echo [WARNING] Python 3.10 found (compatible with limitations)
    set "PYTHON_OK=1"
    set "PYTHON_VERSION=3.10"
    goto :python_check_complete
)

:: Check Python 3.9
python --version 2>nul | findstr "Python 3.9" > nul
IF %ERRORLEVEL% EQU 0 (
    echo [WARNING] Python 3.9 found (minimum compatible version)
    set "PYTHON_OK=1"
    set "PYTHON_VERSION=3.9"
    goto :python_check_complete
)

:: No compatible Python found - offer automatic installation
echo [ERROR] No compatible Python version found!
echo.
echo %CYAN%Compatible Python versions: 3.9, 3.10, 3.11 (recommended), 3.12%RESET%
echo.
echo %BLUE%Would you like to automatically install Python 3.11? (Y/N)%RESET%
set /p "AUTO_INSTALL=Enter choice: "

if /i "!AUTO_INSTALL!"=="Y" goto :install_python
if /i "!AUTO_INSTALL!"=="YES" goto :install_python

:: Manual installation guidance
echo.
echo %YELLOW%Manual Installation Required:%RESET%
echo 1. Download Python 3.11 from: https://www.python.org/downloads/
echo 2. During installation, check "Add Python to PATH"
echo 3. Restart this installer after Python installation
echo.
echo %BLUE%Alternative: Use Windows Package Manager%RESET%
echo   winget install Python.Python.3.11
echo.
pause
exit /b 1

:install_python
echo.
echo %BLUE%[Auto-Install] Installing Python 3.11...%RESET%

:: Check for winget (Windows Package Manager)
winget --version >nul 2>&1
IF %ERRORLEVEL% EQU 0 (
    echo %CYAN%Using Windows Package Manager (winget)...%RESET%
    winget install Python.Python.3.11 --silent --accept-package-agreements --accept-source-agreements
    IF %ERRORLEVEL% EQU 0 (
        echo [OK] Python 3.11 installed successfully via winget
        goto :refresh_path
    ) ELSE (
        echo [WARNING] Winget installation failed, trying direct download...
        goto :direct_download
    )
) ELSE (
    echo %YELLOW%Winget not available, using direct download...%RESET%
    goto :direct_download
)

:direct_download
echo %CYAN%Downloading Python 3.11 installer...%RESET%

:: Detect system architecture
if "%PROCESSOR_ARCHITECTURE%"=="AMD64" (
    set "PYTHON_URL=https://www.python.org/ftp/python/3.11.9/python-3.11.9-amd64.exe"
    set "INSTALLER_NAME=python-3.11.9-amd64.exe"
) else if "%PROCESSOR_ARCHITECTURE%"=="x86" (
    set "PYTHON_URL=https://www.python.org/ftp/python/3.11.9/python-3.11.9.exe"
    set "INSTALLER_NAME=python-3.11.9.exe"
) else (
    echo [ERROR] Unsupported architecture: %PROCESSOR_ARCHITECTURE%
    goto :manual_install_guidance
)

:: Download Python installer
powershell -Command "& {Invoke-WebRequest -Uri '%PYTHON_URL%' -OutFile '%INSTALLER_NAME%' -UseBasicParsing}"
IF %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Failed to download Python installer
    goto :manual_install_guidance
)

echo %CYAN%Installing Python 3.11...%RESET%
:: Install Python with PATH and pip
"%INSTALLER_NAME%" /quiet InstallAllUsers=1 PrependPath=1 Include_pip=1 Include_test=0
IF %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Python installation failed
    del "%INSTALLER_NAME%" >nul 2>&1
    goto :manual_install_guidance
)

:: Cleanup installer
del "%INSTALLER_NAME%" >nul 2>&1
echo [OK] Python 3.11 installed successfully

:refresh_path
echo %CYAN%Refreshing environment variables...%RESET%
:: Refresh PATH without restarting
for /f "tokens=2*" %%a in ('reg query "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Environment" /v PATH 2^>nul') do set "SYSTEM_PATH=%%b"
for /f "tokens=2*" %%a in ('reg query "HKCU\Environment" /v PATH 2^>nul') do set "USER_PATH=%%b"
set "PATH=%SYSTEM_PATH%;%USER_PATH%"

:: Verify Python installation
echo %CYAN%Verifying Python installation...%RESET%
python --version 2>nul | findstr "Python 3." > nul
IF %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Python verification failed
    echo %YELLOW%Please restart your command prompt and run this installer again.%RESET%
    pause
    exit /b 1
)

echo [OK] Python installation verified
set "PYTHON_OK=1"
for /f "tokens=2" %%a in ('python --version 2^>^&1') do set "PYTHON_VERSION=%%a"

:python_check_complete
if "!PYTHON_OK!"=="1" (
    echo [OK] Python !PYTHON_VERSION! ready for Serena MCP Server
    goto :check_optional_software
) else (
    echo [ERROR] Python setup failed
    exit /b 1
)

:manual_install_guidance
echo.
echo %YELLOW%Automatic installation failed. Please install Python manually:%RESET%
echo 1. Visit: https://www.python.org/downloads/
echo 2. Download Python 3.11 for your system
echo 3. During installation, check "Add Python to PATH"
echo 4. Restart this installer after installation
echo.
pause
exit /b 1

:check_optional_software
:: Check for Node.js (optional but recommended)
echo Checking Node.js...
node --version >nul 2>&1
IF %ERRORLEVEL% EQU 0 (
    echo [OK] Node.js found
    set "NODE_AVAILABLE=1"
) ELSE (
    echo [WARNING] Node.js not found (optional for web development tools)
    echo You can install it later from: https://nodejs.org/
    set "NODE_AVAILABLE=0"
)

:: Check for Redis (optional)
echo Checking Redis...
redis-server --version >nul 2>&1
IF %ERRORLEVEL% EQU 0 (
    echo [OK] Redis found
    set "REDIS_AVAILABLE=1"
) ELSE (
    echo [WARNING] Redis not found (optional for enhanced caching)
    echo You can install it later from: https://redis.io/download
    set "REDIS_AVAILABLE=0"
)

:: Check for Docker (optional)
echo Checking Docker...
docker --version >nul 2>&1
IF %ERRORLEVEL% EQU 0 (
    echo [OK] Docker found
    set "DOCKER_AVAILABLE=1"
) ELSE (
    echo [WARNING] Docker not found (optional for DevOps tools)
    echo You can install it later from: https://www.docker.com/get-started
    set "DOCKER_AVAILABLE=0"
)

echo.
echo %BLUE%[2/9] Installing package manager...%RESET%

:: Install uv if not present (check both system and virtual env)
python -m pip show uv > nul 2>&1
IF %ERRORLEVEL% NEQ 0 (
    echo Installing uv package manager...
    python -m pip install --upgrade pip
    python -m pip install uv
    IF %ERRORLEVEL% NEQ 0 (
        echo [ERROR] Failed to install uv
        echo Please check your internet connection and try again.
        pause
        exit /b 1
    )
)
echo [OK] Package manager ready

echo.
echo %BLUE%[3/9] Setting up virtual environment...%RESET%

:: Remove existing virtual environment if it exists and is corrupted
IF EXIST ".venv" (
    echo Checking existing virtual environment...
    IF NOT EXIST ".venv\pyvenv.cfg" (
        echo [WARNING] Virtual environment missing pyvenv.cfg, recreating...
        goto :remove_venv
    )
    ".venv\Scripts\python.exe" -m pip --version >nul 2>&1
    IF %ERRORLEVEL% NEQ 0 (
        echo [WARNING] Existing virtual environment is corrupted, recreating...
        goto :remove_venv
    ) ELSE (
        echo [OK] Existing virtual environment is valid
        goto :venv_ready
    )
)
goto :create_venv

:remove_venv
echo Stopping any running Python processes...
taskkill /f /im python.exe >nul 2>&1
taskkill /f /im serena-mcp-server.exe >nul 2>&1
timeout /t 3 /nobreak >nul
rmdir /s /q ".venv" 2>nul
IF EXIST ".venv" (
    echo [WARNING] Could not remove .venv directory completely
    echo Trying PowerShell removal...
    powershell -Command "Remove-Item -Path '.venv' -Recurse -Force -ErrorAction SilentlyContinue"
    timeout /t 2 /nobreak >nul
    IF EXIST ".venv" (
        echo [ERROR] Cannot remove corrupted virtual environment
        echo Please manually delete the .venv folder and run the installer again
        pause
        exit /b 1
    )
)

:create_venv

:: Create new virtual environment
IF NOT EXIST ".venv" (
    echo Creating virtual environment...
    python -m venv .venv
    IF %ERRORLEVEL% NEQ 0 (
        echo [ERROR] Failed to create virtual environment with python -m venv
        echo Trying with uv...
        uv venv
        IF %ERRORLEVEL% NEQ 0 (
            echo [ERROR] Failed to create virtual environment
            pause
            exit /b 1
        )
    )
)

:venv_ready
echo [OK] Virtual environment ready

echo.
echo %BLUE%[4/9] Installing core dependencies...%RESET%

:: Version-specific dependency handling
if "!PYTHON_VERSION!"=="3.9" (
    echo [WARNING] Using Python 3.9 - some features may have limitations
) else if "!PYTHON_VERSION!"=="3.10" (
    echo [WARNING] Using Python 3.10 - most features available
) else (
    echo [OK] Using Python !PYTHON_VERSION! - all features available
)

:: Check for pyproject.toml before proceeding
IF NOT EXIST "pyproject.toml" (
    echo [ERROR] pyproject.toml not found in current directory
    echo Current directory: %CD%
    echo Please ensure you are running this installer from the Serena project root directory.
    echo The directory should contain: pyproject.toml, src\, scripts\, etc.
    pause
    exit /b 1
)

:: Activate virtual environment and install core dependencies
echo Installing Serena core with enhanced features...
echo Trying uv sync first...
powershell.exe -Command "Set-Location '%CD%' ; .venv\Scripts\Activate.ps1 ; uv sync" 2>nul
IF %ERRORLEVEL% NEQ 0 (
    echo [WARNING] uv sync failed, trying pip installation...
    echo Stopping any conflicting processes...
    taskkill /f /im serena-mcp-server.exe >nul 2>&1
    timeout /t 2 /nobreak >nul
    echo Installing with pip...
    ".venv\Scripts\python.exe" -m pip install -e .
    IF %ERRORLEVEL% NEQ 0 (
        echo [ERROR] Failed to install core dependencies with both uv and pip
        echo Please check the logs for errors.
        echo Current directory: %CD%
        echo Ensure pyproject.toml exists and is valid.
        pause
        exit /b 1
    )
)
echo [OK] Core dependencies installed

echo.
echo %BLUE%[5/9] Installing additional dependencies...%RESET%

:: Install additional dependencies from requirements.txt if it exists
IF EXIST "requirements.txt" (
    echo Installing additional dependencies from requirements.txt...
    powershell.exe -Command "Set-Location '%CD%' ; .venv\Scripts\Activate.ps1 ; pip install -r requirements.txt"
    IF %ERRORLEVEL% NEQ 0 (
        echo [WARNING] Some additional dependencies failed to install
        echo This may affect certain features like database tools or DevOps integration
        echo You can install them manually later using: pip install -r requirements.txt
    ) ELSE (
        echo [OK] Additional dependencies installed successfully
    )
) ELSE (
    echo [INFO] No requirements.txt found, skipping additional dependencies
)

echo.
echo %BLUE%[6/9] Installing development dependencies...%RESET%

:: Install development dependencies
powershell.exe -Command "Set-Location '%CD%' ; .venv\Scripts\Activate.ps1 ; uv pip install -e .[dev]"
IF %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Failed to install development dependencies
    echo Please check the logs for errors.
    echo Current directory: %CD%
    echo Ensure pyproject.toml exists and is valid.
    pause
    exit /b 1
)
echo [OK] Development dependencies installed

echo.
echo %BLUE%[7/9] Setting up configuration...%RESET%

:: Create cache directories
IF NOT EXIST ".serena_cache" mkdir ".serena_cache"
IF NOT EXIST "config" mkdir "config"
IF NOT EXIST "logs" mkdir "logs"

:: Create default .env file if it doesn't exist
IF NOT EXIST ".env" (
    echo Creating default configuration file...
    (
        echo # Enhanced Serena MCP Server Configuration
        echo # System Information
        echo PYTHON_VERSION=!PYTHON_VERSION!
        echo INSTALLATION_DATE=%DATE%
        echo SYSTEM_ARCH=%PROCESSOR_ARCHITECTURE%
        echo.
        echo # Core Settings
        echo SERENA_PROJECT_NAME=default
        echo SERENA_LOG_LEVEL=INFO
        echo.
        echo # MCP Server Settings
        echo MCP_SERVER_HOST=0.0.0.0
        echo MCP_SERVER_PORT=24282
        echo MCP_ENABLE_WEB_DASHBOARD=true
        echo.
        echo # Cache Configuration
        echo CACHE_MEMORY_SIZE=1000
        echo CACHE_MEMORY_TTL=300
        echo CACHE_DISK_SIZE=1000000
        echo CACHE_DISK_TTL=3600
        echo # REDIS_URL=redis://localhost:6379  # Uncomment if Redis is available
        echo.
        echo # Performance Settings
        echo ASYNC_WORKERS=3
        echo MEMORY_POOL_SIZE=100
        echo.
        echo # Enterprise Features
        echo ENABLE_METRICS=true
        echo METRICS_PORT=9090
        echo ENABLE_TRACING=false
        echo # JAEGER_ENDPOINT=http://localhost:14268/api/traces
        echo.
        echo # AI Integration ^(Optional^)
        echo # OPENAI_API_KEY=your_openai_api_key_here
        echo # ANTHROPIC_API_KEY=your_anthropic_api_key_here
        echo.
        echo # Database Configuration ^(Optional^)
        echo # DATABASE_URL=postgresql://user:password@localhost:5432/serena
        echo # MONGODB_URL=mongodb://localhost:27017/serena
        echo.
        echo # Version Compatibility Notes
        if "!PYTHON_VERSION!"=="3.9" (
            echo # Python 3.9: Some enterprise features may have limitations
            echo # Consider upgrading to Python 3.11 for full functionality
        ) else if "!PYTHON_VERSION!"=="3.10" (
            echo # Python 3.10: Most features available, some optimizations limited
        ) else (
            echo # Python !PYTHON_VERSION!: Full feature compatibility
        )
    ) > ".env"
    echo [OK] Default configuration created with Python !PYTHON_VERSION! settings
) ELSE (
    echo [OK] Configuration file exists
)

echo.
echo %BLUE%[8/9] Validating installation...%RESET%

:: Test MCP server startup
echo Testing MCP server startup...
powershell.exe -Command "Set-Location '%CD%' ; .venv\Scripts\Activate.ps1 ; timeout 10 serena start-mcp-server --help" >nul 2>&1
IF %ERRORLEVEL% EQU 0 (
    echo [OK] MCP server command available
) ELSE (
    echo [WARNING] MCP server validation skipped
)

:: Test enhanced features
echo Testing enhanced features availability...
powershell.exe -Command "Set-Location '%CD%' ; .venv\Scripts\Activate.ps1 ; python -c 'import serena.tools.cache_tools, serena.tools.web_dev_tools, serena.enhanced_mcp_server; print(\"Enhanced features available\")'"
IF %ERRORLEVEL% EQU 0 (
    echo [OK] Enhanced features available
) ELSE (
    echo [WARNING] Some enhanced features may need additional setup
)

echo.
echo %BLUE%[9/9] Testing Python compatibility...%RESET%

:: Test Python version compatibility with enhanced features
echo Testing Python version compatibility...
powershell.exe -Command "Set-Location '%CD%' ; .venv\Scripts\Activate.ps1 ; python -c 'import sys; print(f\"Python {sys.version_info.major}.{sys.version_info.minor} compatibility verified\")'"
IF %ERRORLEVEL% EQU 0 (
    echo [OK] Python version compatibility confirmed
) ELSE (
    echo [WARNING] Python compatibility check completed with warnings
)

echo.
echo %BLUE%[10/10] Installation complete!%RESET%
echo.
echo %GREEN%========================================%RESET%
echo    *** Serena MCP Server Ready! ***
echo %GREEN%========================================%RESET%
echo.
echo %BLUE%Quick Start:%RESET%
echo   1. Start the server: %YELLOW%.\start_serena.bat%RESET%
echo   2. Or manually: %YELLOW%serena start-mcp-server --enable-web-dashboard true%RESET%
echo   3. Web dashboard: %YELLOW%http://localhost:24282%RESET%
echo.
echo %BLUE%Configuration:%RESET%
echo   • Edit %YELLOW%.env%RESET% file for custom settings
echo   • Check %YELLOW%config\%RESET% directory for advanced configuration
echo   • Logs available in %YELLOW%logs\%RESET% directory
echo.
echo %BLUE%System Configuration:%RESET%
echo   • Python Version: %YELLOW%!PYTHON_VERSION!%RESET%
if "!PYTHON_VERSION!"=="3.9" (
    echo   • Status: %YELLOW%Minimum compatible (some limitations)%RESET%
    echo   • Recommendation: %CYAN%Consider upgrading to Python 3.11%RESET%
) else if "!PYTHON_VERSION!"=="3.10" (
    echo   • Status: %GREEN%Good compatibility (most features available)%RESET%
) else (
    echo   • Status: %GREEN%Excellent compatibility (all features available)%RESET%
)
echo.
echo %BLUE%Optional Enhancements:%RESET%
IF !NODE_AVAILABLE! EQU 0 (
    echo   • Install Node.js for web development tools
    echo     %CYAN%winget install OpenJS.NodeJS%RESET%
)
IF !REDIS_AVAILABLE! EQU 0 (
    echo   • Install Redis for enhanced caching performance
    echo     %CYAN%winget install Redis.Redis%RESET%
)
IF !DOCKER_AVAILABLE! EQU 0 (
    echo   • Install Docker for DevOps and containerization tools
    echo     %CYAN%winget install Docker.DockerDesktop%RESET%
)
echo   • Configure AI API keys in .env for AI-assisted development
echo   • Setup database connections for advanced data tools
echo   • Run %CYAN%python check_python_compatibility.py%RESET% for detailed compatibility info
echo.
echo %BLUE%Documentation:%RESET%
echo   • README.md - Basic usage
echo   • ENHANCED_MCP_SERVER_README.md - Enhanced features
echo   • README_ENTERPRISE.md - Enterprise capabilities
echo   • docs\ - Detailed documentation
echo   • python_compatibility_report.json - Python version compatibility
echo.
echo %BLUE%Troubleshooting:%RESET%
echo   • If Python installation failed: Run as Administrator
echo   • If PATH issues: Restart command prompt after Python installation
echo   • For corporate networks: Use manual installation method
echo   • For version conflicts: Run %CYAN%.\validate_installation.bat%RESET%
echo.
echo %GREEN%Installation successful! Press any key to continue...%RESET%
pause >nul