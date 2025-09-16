# Optimized Serena MCP Server

This document describes the optimized MCP server implementation that provides enhanced performance, memory management, and scalability for the Serena project.

## Overview

The optimized MCP server includes:
- **Memory-efficient agent pool management**
- **Intelligent caching mechanisms**
- **Asynchronous request handling**
- **Resource optimization**
- **Enhanced error handling and recovery**
- **Performance monitoring and metrics**

## Quick Start

### 1. Installation

Run the enhanced installation script:
```bash
.\install_serena.bat
```

This will:
- Install Python 3.11.9 (if needed)
- Set up virtual environment
- Install core dependencies
- Install additional dependencies from `requirements.txt`
- Configure the optimized server

### 2. Starting the Optimized Server

**Option A: Using the startup script (Recommended)**
```bash
.\start_optimized_server.bat
```

**Option B: Manual startup**
```bash
python start_optimized_server.py
```

**Option C: Direct Python execution**
```python
import sys
sys.path.insert(0, 'src')
from optimized_mcp_server import OptimizedMCPServer, OptimizedServerConfig

config = OptimizedServerConfig(
    max_agents=10,
    memory_cache_size=1000,
    disk_cache_size=1000000,
    enable_metrics=True
)

server = OptimizedMCPServer(config)
server.run()
```

## Architecture

### Core Components

1. **OptimizedMCPServer**: Main server class with enhanced performance features
2. **AgentPool**: Manages agent instances with intelligent pooling
3. **CacheManager**: Handles memory and disk caching
4. **MetricsCollector**: Collects performance metrics
5. **ResourceMonitor**: Monitors system resources

### Key Optimizations

#### Memory Management
- **Agent Pooling**: Reuses agent instances to reduce memory allocation overhead
- **Smart Caching**: Multi-level caching (memory + disk) with TTL management
- **Resource Monitoring**: Automatic cleanup when memory usage is high
- **Lazy Loading**: Components are loaded only when needed

#### Performance Enhancements
- **Asynchronous Processing**: Non-blocking request handling
- **Connection Pooling**: Efficient database and HTTP connection management
- **Batch Operations**: Groups similar operations for better throughput
- **Intelligent Prefetching**: Anticipates and caches likely-needed resources

#### Scalability Features
- **Horizontal Scaling**: Support for multiple server instances
- **Load Balancing**: Distributes requests across available agents
- **Auto-scaling**: Dynamically adjusts pool size based on load
- **Circuit Breaker**: Prevents cascade failures

## Configuration

### Environment Variables

Create or update your `.env` file:

```env
# Optimized Server Configuration
OPTIMIZED_SERVER_ENABLED=true
MAX_AGENTS=10
MEMORY_CACHE_SIZE=1000
DISK_CACHE_SIZE=1000000
CACHE_TTL=300

# Performance Settings
ENABLE_METRICS=true
METRICS_PORT=9090
ENABLE_ASYNC_PROCESSING=true
MAX_CONCURRENT_REQUESTS=50

# Resource Limits
MAX_MEMORY_USAGE_MB=2048
MAX_CPU_USAGE_PERCENT=80
CLEANUP_INTERVAL_SECONDS=60

# Logging
LOG_LEVEL=INFO
ENABLE_PERFORMANCE_LOGGING=true
```

### Server Configuration

```python
from optimized_mcp_server import OptimizedServerConfig

config = OptimizedServerConfig(
    # Agent Pool Settings
    max_agents=10,
    min_agents=2,
    agent_timeout=300,
    
    # Cache Settings
    memory_cache_size=1000,
    disk_cache_size=1000000,
    cache_ttl=300,
    
    # Performance Settings
    enable_metrics=True,
    enable_async_processing=True,
    max_concurrent_requests=50,
    
    # Resource Limits
    max_memory_usage_mb=2048,
    max_cpu_usage_percent=80,
    cleanup_interval=60
)
```

## Dependencies

The optimized server requires additional dependencies that are automatically installed via `requirements.txt`:

### Core Dependencies
- `mcp>=1.0.0` - MCP protocol implementation
- `asyncio-mqtt>=0.16.0` - Async MQTT support
- `aiofiles>=24.1.0` - Async file operations
- `psutil>=6.1.0` - System monitoring

### Database Support
- `asyncpg>=0.30.0` - PostgreSQL async driver
- `pymongo>=4.15.0` - MongoDB driver
- `motor>=3.7.1` - Async MongoDB driver
- `sqlalchemy>=2.0.0` - SQL toolkit

### DevOps Tools
- `docker>=7.1.0` - Docker integration
- `kubernetes>=33.1.0` - Kubernetes support

### Web Development
- `jinja2-time>=0.2.0` - Template timing
- `cookiecutter>=2.6.0` - Project templating

## Monitoring and Metrics

### Built-in Metrics

The optimized server provides comprehensive metrics:

- **Request Metrics**: Response times, throughput, error rates
- **Resource Metrics**: Memory usage, CPU usage, disk I/O
- **Agent Metrics**: Pool utilization, agent lifecycle
- **Cache Metrics**: Hit rates, eviction rates, storage usage

### Accessing Metrics

**Prometheus Endpoint** (if enabled):
```
http://localhost:9090/metrics
```

**JSON API**:
```
http://localhost:24282/api/metrics
```

**Log-based Monitoring**:
Metrics are also logged to `logs/performance.log`

## Performance Tuning

### Memory Optimization

1. **Adjust Cache Sizes**:
   ```env
   MEMORY_CACHE_SIZE=2000  # Increase for more memory caching
   DISK_CACHE_SIZE=5000000  # Increase for more disk caching
   ```

2. **Tune Agent Pool**:
   ```env
   MAX_AGENTS=20  # Increase for higher concurrency
   MIN_AGENTS=5   # Increase for better responsiveness
   ```

3. **Resource Limits**:
   ```env
   MAX_MEMORY_USAGE_MB=4096  # Adjust based on available RAM
   MAX_CPU_USAGE_PERCENT=90  # Adjust based on CPU cores
   ```

### Concurrency Tuning

1. **Request Handling**:
   ```env
   MAX_CONCURRENT_REQUESTS=100  # Increase for higher throughput
   ENABLE_ASYNC_PROCESSING=true  # Enable async processing
   ```

2. **Database Connections**:
   ```env
   DB_POOL_SIZE=20  # Adjust based on database capacity
   DB_MAX_OVERFLOW=30  # Allow temporary connection bursts
   ```

## Troubleshooting

### Common Issues

1. **High Memory Usage**:
   - Reduce `MEMORY_CACHE_SIZE`
   - Decrease `MAX_AGENTS`
   - Enable more aggressive cleanup: `CLEANUP_INTERVAL_SECONDS=30`

2. **Slow Response Times**:
   - Increase `MAX_AGENTS`
   - Increase `MEMORY_CACHE_SIZE`
   - Enable async processing: `ENABLE_ASYNC_PROCESSING=true`

3. **Connection Errors**:
   - Check database connection settings
   - Verify network connectivity
   - Review firewall settings

### Debug Mode

Enable debug logging:
```env
LOG_LEVEL=DEBUG
ENABLE_PERFORMANCE_LOGGING=true
```

### Health Checks

The server provides health check endpoints:
- `http://localhost:24282/health` - Basic health status
- `http://localhost:24282/health/detailed` - Detailed system status
- `http://localhost:24282/health/metrics` - Performance metrics

## Development

### Running Tests

```bash
# Activate virtual environment
.venv\Scripts\activate

# Run tests
python -m pytest tests/

# Run performance tests
python -m pytest tests/performance/
```

### Code Structure

```
src/
├── optimized_mcp_server.py     # Main optimized server
├── serena/
│   ├── mcp.py                  # Core MCP implementation
│   ├── tools/                  # Tool implementations
│   └── enhanced_mcp_server.py  # Enhanced server features
└── tests/
    ├── test_optimized_server.py
    └── performance/
```

### Contributing

1. Follow the existing code style
2. Add tests for new features
3. Update documentation
4. Run performance benchmarks
5. Submit pull requests

## License

This project is licensed under the MIT License. See LICENSE file for details.

## Support

For issues and questions:
1. Check the troubleshooting section
2. Review logs in `logs/` directory
3. Check system metrics
4. Create an issue with detailed information

---

**Note**: This optimized server is designed for production use and includes enterprise-grade features for performance, monitoring, and scalability.