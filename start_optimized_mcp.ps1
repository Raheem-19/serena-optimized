#!/usr/bin/env powershell
<#
.SYNOPSIS
    Optimized Serena MCP Server Startup Script

.DESCRIPTION
    This PowerShell script starts the Serena MCP server with performance optimizations including:
    - Memory pre-allocation and garbage collection tuning
    - Agent pooling for faster response times
    - Intelligent caching with LRU eviction
    - Resource monitoring and auto-scaling
    - Production-ready configuration

.PARAMETER Port
    Port number for the MCP server (default: 24282)

.PARAMETER ServerHost
    Host address for the MCP server (default: 127.0.0.1)

.PARAMETER EnableMetrics
    Enable Prometheus metrics (default: true)

.PARAMETER MetricsPort
    Port for metrics server (default: 9090)

.PARAMETER AgentPoolSize
    Number of pre-initialized agents (default: 5)

.PARAMETER MemoryLimitMB
    Memory limit in MB (default: 1024)

.EXAMPLE
    .\start_optimized_mcp.ps1
    .\start_optimized_mcp.ps1 -Port 24283 -ServerHost 0.0.0.0 -AgentPoolSize 10
#>

param(
    [int]$Port = 24282,
    [string]$ServerHost = "127.0.0.1",
    [bool]$EnableMetrics = $true,
    [int]$MetricsPort = 9090,
    [int]$AgentPoolSize = 5,
    [int]$MemoryLimitMB = 1024,
    [bool]$EnableDashboard = $true,
    [string]$LogLevel = "INFO"
)

# Set error handling
$ErrorActionPreference = "Stop"

# Function to write colored output
function Write-ColorOutput {
    param(
        [string]$Message,
        [string]$Color = "White"
    )
    Write-Host $Message -ForegroundColor $Color
}

# Function to check if port is available
function Test-PortAvailable {
    param([int]$Port)
    try {
        $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Any, $Port)
        $listener.Start()
        $listener.Stop()
        return $true
    }
    catch {
        return $false
    }
}

# Function to get system information
function Get-SystemInfo {
    $os = Get-CimInstance -ClassName Win32_OperatingSystem
    $cpu = Get-CimInstance -ClassName Win32_Processor | Select-Object -First 1
    $memory = [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
    
    return @{
        OS = $os.Caption
        CPU = $cpu.Name
        Cores = $cpu.NumberOfCores
        Memory = "$memory GB"
        Architecture = $os.OSArchitecture
    }
}

# Function to optimize Python environment
function Optimize-PythonEnvironment {
    Write-ColorOutput "Optimizing Python environment for performance..." "Yellow"
    
    # Set Python optimization flags
    $env:PYTHONOPTIMIZE = "2"  # Enable optimizations
    $env:PYTHONDONTWRITEBYTECODE = "1"  # Don't write .pyc files
    $env:PYTHONUNBUFFERED = "1"  # Unbuffered output
    
    # Memory optimization
    $env:PYTHONMALLOC = "pymalloc"  # Use Python's memory allocator
    
    # Garbage collection tuning
    $env:PYTHONGC = "1"  # Enable garbage collection
    
    Write-ColorOutput "Python environment optimized" "Green"
}

# Function to validate environment
function Test-Environment {
    Write-ColorOutput "Validating environment..." "Yellow"
    
    # Check if Python is available
    try {
        $pythonVersion = & python --version 2>&1
        Write-ColorOutput "Python found: $pythonVersion" "Green"
    }
    catch {
        Write-ColorOutput "Python not found in PATH" "Red"
        Write-ColorOutput "Please install Python and add it to PATH" "Yellow"
        exit 1
    }
    
    # Check if serena is installed
    & python -c "import serena" 2>$null
    if ($LASTEXITCODE -ne 0) {
        Write-ColorOutput "Serena package not found" "Red"
        Write-ColorOutput "Please install serena: pip install -e ." "Yellow"
        exit 1
    }
    Write-ColorOutput "Serena package found" "Green"
    
    # Check port availability
    if (-not (Test-PortAvailable -Port $Port)) {
        Write-ColorOutput "Port $Port is already in use" "Red"
        Write-ColorOutput "Please choose a different port or stop the existing service" "Yellow"
        exit 1
    }
    
    if ($EnableMetrics -and -not (Test-PortAvailable -Port $MetricsPort)) {
        Write-ColorOutput "Metrics port $MetricsPort is already in use" "Red"
        Write-ColorOutput "Please choose a different metrics port" "Yellow"
        exit 1
    }
    
    Write-ColorOutput "Environment validation completed" "Green"
}

# Function to display configuration
function Show-Configuration {
    Write-ColorOutput "`n=== Optimized Serena MCP Server Configuration ===" "Cyan"
    Write-ColorOutput "Server Host: $ServerHost" "White"
    Write-ColorOutput "Server Port: $Port" "White"
    Write-ColorOutput "Dashboard: $(if ($EnableDashboard) { 'Enabled' } else { 'Disabled' })" "White"
    Write-ColorOutput "Metrics: $(if ($EnableMetrics) { "Enabled (Port: $MetricsPort)" } else { 'Disabled' })" "White"
    Write-ColorOutput "Agent Pool Size: $AgentPoolSize" "White"
    Write-ColorOutput "Memory Limit: $MemoryLimitMB MB" "White"
    Write-ColorOutput "Log Level: $LogLevel" "White"
    
    $sysInfo = Get-SystemInfo
    Write-ColorOutput "`n=== System Information ===" "Cyan"
    Write-ColorOutput "OS: $($sysInfo.OS)" "White"
    Write-ColorOutput "CPU: $($sysInfo.CPU)" "White"
    Write-ColorOutput "Cores: $($sysInfo.Cores)" "White"
    Write-ColorOutput "Memory: $($sysInfo.Memory)" "White"
    Write-ColorOutput "Architecture: $($sysInfo.Architecture)" "White"
    Write-ColorOutput "================================================`n" "Cyan"
}

# Function to create optimized startup command
function Get-OptimizedStartupCommand {
    $pythonScript = @"
import asyncio
import sys
import os
from pathlib import Path

# Add serena directory to Python path
serena_dir = r"$($PWD.Path)"
sys.path.insert(0, serena_dir)

# Import optimized server
from optimized_mcp_server import OptimizedMCPServer, OptimizedServerConfig

# Create configuration
config = OptimizedServerConfig(
    host="$ServerHost",
    port=$Port,
    enable_web_dashboard=$($EnableDashboard.ToString()),
    agent_pool_size=$AgentPoolSize,
    context_cache_size=100,
    tool_cache_size=50,
    memory_limit_mb=$MemoryLimitMB,
    gc_threshold=0.8,
    enable_metrics=$($EnableMetrics.ToString()),
    metrics_port=$MetricsPort,
    log_performance=True,
    enable_context_cache=True,
    context_ttl=3600,
    enable_response_cache=True,
    response_ttl=300
)

if __name__ == '__main__':
    # Create and start optimized server
    server = OptimizedMCPServer(config)

    try:
        print(f"Starting optimized Serena MCP server on {config.host}:{config.port}")
        if config.enable_web_dashboard:
            print(f"Dashboard available at: http://{config.host}:{config.port}/dashboard/")
        if config.enable_metrics:
            print(f"Metrics available at: http://{config.host}:{config.metrics_port}/metrics")
        
        asyncio.run(server.start())
    except KeyboardInterrupt:
        print("\nShutting down server...")
    except Exception as e:
        print(f"Error starting server: {e}")
        sys.exit(1)
"@
    
    return $pythonScript
}

# Main execution
try {
    Write-ColorOutput "Starting Optimized Serena MCP Server..." "Green"
    
    # Show configuration
    Show-Configuration
    
    # Validate environment
    Test-Environment
    
    # Optimize Python environment
    Optimize-PythonEnvironment
    
    # Using system Python (no virtual environment needed)
    Write-ColorOutput "Using system Python environment..." "Green"
    
    # Create and execute optimized startup command
    $startupScript = Get-OptimizedStartupCommand
    $tempFile = [System.IO.Path]::GetTempFileName() + ".py"
    
    try {
        # Write startup script to temporary file
        $startupScript | Out-File -FilePath $tempFile -Encoding UTF8
        
        Write-ColorOutput "Starting optimized MCP server with enhanced performance..." "Green"
        Write-ColorOutput "Press Ctrl+C to stop the server" "Yellow"
        
        # Start the optimized server
        & python $tempFile
    }
    finally {
        # Clean up temporary file
        if (Test-Path $tempFile) {
            Remove-Item $tempFile -Force
        }
    }
}
catch {
    Write-ColorOutput "Error: $($_.Exception.Message)" "Red"
    Write-ColorOutput "Stack trace: $($_.ScriptStackTrace)" "Red"
    exit 1
}
finally {
    Write-ColorOutput "Optimized MCP server stopped" "Yellow"
}