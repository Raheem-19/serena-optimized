#!/usr/bin/env python3
"""
Optimized MCP Server Startup Script

This script starts the optimized MCP server with proper configuration
and Python path setup.
"""

import sys
import os
from pathlib import Path

# Add src directory to Python path
project_root = Path(__file__).parent
src_path = project_root / "src"
sys.path.insert(0, str(src_path))

# Import and start the optimized server
from optimized_mcp_server import OptimizedMCPServer, OptimizedServerConfig

async def main():
    """Start the optimized MCP server."""
    print("Starting Optimized MCP Server...")
    
    # Create server configuration
    config = OptimizedServerConfig(
        host="127.0.0.1",
        port=24282,
        enable_web_dashboard=True,
        agent_pool_size=10,
        context_cache_size=1000,
        tool_cache_size=500,
        memory_limit_mb=2048,
        enable_metrics=True,
        log_performance=True
    )
    
    # Create and start server
    server = OptimizedMCPServer(config)
    
    try:
        print(f"Server starting on {config.host}:{config.port}")
        if config.enable_web_dashboard:
            print(f"Web dashboard available at http://{config.host}:{config.port}/dashboard")
        if config.enable_metrics:
            print(f"Metrics available at http://{config.host}:{config.metrics_port}/metrics")
        
        # Start the server (this will block)
        await server.start()
        
    except KeyboardInterrupt:
        print("\nShutting down server...")
        await server.stop()
    except Exception as e:
        print(f"Error starting server: {e}")
        sys.exit(1)

if __name__ == "__main__":
    import asyncio
    asyncio.run(main())