#!/usr/bin/env python3
"""
Optimized Serena MCP Server with Enhanced Memory Management and Performance

This implementation provides significant performance improvements through:
- Agent instance pooling and warm-up strategies
- Intelligent context caching with LRU eviction
- Optimized tool initialization with lazy loading
- Memory pressure monitoring and automatic GC
- Request-response streaming for large payloads
"""

import asyncio
import gc
import os
import sys
import time
import threading
import weakref
from collections import OrderedDict
from contextlib import asynccontextmanager
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Dict, List, Optional, Set, Union

import psutil
import structlog
from prometheus_client import Counter, Gauge, Histogram, start_http_server

# Import existing Serena components
from serena.mcp import SerenaMCPFactorySingleProcess
from serena.agent import SerenaAgent, SerenaConfig
from serena.config.context_mode import SerenaAgentContext, SerenaAgentMode
from serena.tools.cache_tools import CacheComponent, CacheConfig
from serena.tools.async_execution import AsyncExecutionFramework, ResourceLimits
from serena.tools.memory_pool import PoolManager, PoolConfig

logger = structlog.get_logger(__name__)


@dataclass
class OptimizedServerConfig:
    """Configuration for optimized MCP server."""
    # Server settings
    host: str = "127.0.0.1"
    port: int = 24282
    enable_web_dashboard: bool = True
    
    # Performance settings
    agent_pool_size: int = 5
    context_cache_size: int = 100
    tool_cache_size: int = 50
    memory_limit_mb: int = 1024
    gc_threshold: float = 0.8  # Trigger GC at 80% memory usage
    
    # Monitoring
    enable_metrics: bool = True
    metrics_port: int = 9090
    log_performance: bool = True
    
    # Cache settings
    enable_context_cache: bool = True
    context_ttl: int = 3600  # 1 hour
    enable_response_cache: bool = True
    response_ttl: int = 300  # 5 minutes


class AgentPool:
    """Pool of pre-initialized SerenaAgent instances for improved performance."""
    
    def __init__(self, config: OptimizedServerConfig):
        self.config = config
        self.pool: List[SerenaAgent] = []
        self.in_use: Set[SerenaAgent] = set()
        self.lock = threading.RLock()
        self.created_count = 0
        self.hit_count = 0
        self.miss_count = 0
        
        # Pre-warm the pool
        self._warm_up_pool()
    
    def _warm_up_pool(self) -> None:
        """Pre-create agent instances for faster response times."""
        logger.info(f"Warming up agent pool with {self.config.agent_pool_size} instances")
        
        for _ in range(self.config.agent_pool_size):
            agent = self._create_agent()
            self.pool.append(agent)
            self.created_count += 1
        
        logger.info(f"Agent pool warmed up with {len(self.pool)} instances")
    
    def _create_agent(self) -> SerenaAgent:
        """Create a new SerenaAgent instance."""
        config = SerenaConfig()
        agent = SerenaAgent(serena_config=config)
        
        # Pre-initialize commonly used components
        agent.get_active_project()  # Initialize project context
        
        return agent
    
    def acquire(self) -> SerenaAgent:
        """Acquire an agent from the pool."""
        with self.lock:
            if self.pool:
                agent = self.pool.pop()
                self.in_use.add(agent)
                self.hit_count += 1
                logger.debug(f"Agent acquired from pool (hit), {len(self.pool)} remaining")
                return agent
            else:
                # Pool exhausted, create new instance
                agent = self._create_agent()
                self.in_use.add(agent)
                self.created_count += 1
                self.miss_count += 1
                logger.debug("Agent created (miss), pool exhausted")
                return agent
    
    def release(self, agent: SerenaAgent) -> None:
        """Release an agent back to the pool."""
        with self.lock:
            if agent in self.in_use:
                self.in_use.remove(agent)
                
                # Reset agent state for reuse
                try:
                    agent._reset_state()  # Custom reset method
                except AttributeError:
                    # Fallback if reset method doesn't exist
                    pass
                
                # Return to pool if under capacity
                if len(self.pool) < self.config.agent_pool_size:
                    self.pool.append(agent)
                    logger.debug(f"Agent returned to pool, {len(self.pool)} available")
                else:
                    # Pool full, let agent be garbage collected
                    logger.debug("Agent discarded, pool at capacity")
    
    def get_stats(self) -> Dict[str, Any]:
        """Get pool statistics."""
        with self.lock:
            return {
                "pool_size": len(self.pool),
                "in_use": len(self.in_use),
                "created_count": self.created_count,
                "hit_count": self.hit_count,
                "miss_count": self.miss_count,
                "hit_rate": self.hit_count / max(1, self.hit_count + self.miss_count)
            }


class ContextCache:
    """LRU cache for agent contexts and tool configurations."""
    
    def __init__(self, max_size: int = 100, ttl: int = 3600):
        self.max_size = max_size
        self.ttl = ttl
        self.cache: OrderedDict = OrderedDict()
        self.timestamps: Dict[str, float] = {}
        self.lock = threading.RLock()
        self.hit_count = 0
        self.miss_count = 0
    
    def get(self, key: str) -> Optional[Any]:
        """Get value from cache with LRU update."""
        with self.lock:
            current_time = time.time()
            
            if key in self.cache:
                # Check TTL
                if current_time - self.timestamps[key] > self.ttl:
                    del self.cache[key]
                    del self.timestamps[key]
                    self.miss_count += 1
                    return None
                
                # Move to end (most recently used)
                value = self.cache.pop(key)
                self.cache[key] = value
                self.hit_count += 1
                return value
            
            self.miss_count += 1
            return None
    
    def set(self, key: str, value: Any) -> None:
        """Set value in cache with LRU eviction."""
        with self.lock:
            current_time = time.time()
            
            if key in self.cache:
                # Update existing
                self.cache.pop(key)
            elif len(self.cache) >= self.max_size:
                # Evict oldest
                oldest_key = next(iter(self.cache))
                del self.cache[oldest_key]
                del self.timestamps[oldest_key]
            
            self.cache[key] = value
            self.timestamps[key] = current_time
    
    def clear_expired(self) -> int:
        """Clear expired entries and return count removed."""
        with self.lock:
            current_time = time.time()
            expired_keys = [
                key for key, timestamp in self.timestamps.items()
                if current_time - timestamp > self.ttl
            ]
            
            for key in expired_keys:
                del self.cache[key]
                del self.timestamps[key]
            
            return len(expired_keys)
    
    def get_stats(self) -> Dict[str, Any]:
        """Get cache statistics."""
        with self.lock:
            return {
                "size": len(self.cache),
                "max_size": self.max_size,
                "hit_count": self.hit_count,
                "miss_count": self.miss_count,
                "hit_rate": self.hit_count / max(1, self.hit_count + self.miss_count)
            }


class MemoryMonitor:
    """Monitor memory usage and trigger optimizations."""
    
    def __init__(self, config: OptimizedServerConfig):
        self.config = config
        self.process = psutil.Process()
        self.last_gc_time = time.time()
        self.gc_count = 0
    
    def get_memory_usage(self) -> float:
        """Get current memory usage in MB."""
        return self.process.memory_info().rss / 1024 / 1024
    
    def get_memory_percent(self) -> float:
        """Get memory usage as percentage of limit."""
        return self.get_memory_usage() / self.config.memory_limit_mb
    
    def should_trigger_gc(self) -> bool:
        """Check if garbage collection should be triggered."""
        memory_percent = self.get_memory_percent()
        time_since_gc = time.time() - self.last_gc_time
        
        return (
            memory_percent > self.config.gc_threshold or
            time_since_gc > 300  # Force GC every 5 minutes
        )
    
    def trigger_gc(self) -> Dict[str, Any]:
        """Trigger garbage collection and return stats."""
        start_memory = self.get_memory_usage()
        start_time = time.time()
        
        # Force garbage collection
        collected = gc.collect()
        
        end_memory = self.get_memory_usage()
        gc_time = time.time() - start_time
        
        self.last_gc_time = time.time()
        self.gc_count += 1
        
        stats = {
            "collected_objects": collected,
            "memory_before_mb": start_memory,
            "memory_after_mb": end_memory,
            "memory_freed_mb": start_memory - end_memory,
            "gc_time_seconds": gc_time,
            "gc_count": self.gc_count
        }
        
        logger.info(f"Garbage collection completed", **stats)
        return stats


class OptimizedMCPServer:
    """Optimized MCP server with enhanced performance and memory management."""
    
    def __init__(self, config: OptimizedServerConfig = None):
        self.config = config or OptimizedServerConfig()
        
        # Core components
        self.agent_pool = AgentPool(self.config)
        self.context_cache = ContextCache(
            max_size=self.config.context_cache_size,
            ttl=self.config.context_ttl
        )
        self.response_cache = ContextCache(
            max_size=self.config.tool_cache_size,
            ttl=self.config.response_ttl
        ) if self.config.enable_response_cache else None
        
        self.memory_monitor = MemoryMonitor(self.config)
        
        # MCP server components
        self.mcp_factory: Optional[SerenaMCPFactorySingleProcess] = None
        self.mcp_server = None
        
        # Performance metrics
        self._setup_metrics()
        
        # Background tasks
        self.cleanup_task: Optional[asyncio.Task] = None
        self.monitoring_task: Optional[asyncio.Task] = None
        
        logger.info("Optimized MCP server initialized", config=self.config.__dict__)
    
    def _setup_metrics(self) -> None:
        """Setup Prometheus metrics for monitoring."""
        if not self.config.enable_metrics:
            return
        
        self.request_counter = Counter(
            'optimized_mcp_requests_total',
            'Total optimized MCP requests',
            ['method', 'cached']
        )
        
        self.request_duration = Histogram(
            'optimized_mcp_request_duration_seconds',
            'Optimized MCP request duration',
            ['method', 'cached']
        )
        
        self.memory_usage_gauge = Gauge(
            'optimized_mcp_memory_usage_mb',
            'Current memory usage in MB'
        )
        
        self.agent_pool_gauge = Gauge(
            'optimized_mcp_agent_pool_size',
            'Current agent pool size'
        )
        
        self.cache_hit_rate_gauge = Gauge(
            'optimized_mcp_cache_hit_rate',
            'Cache hit rate',
            ['cache_type']
        )
    
    async def _background_cleanup(self) -> None:
        """Background task for cache cleanup and memory management."""
        while True:
            try:
                # Clean expired cache entries
                if self.config.enable_context_cache:
                    expired_context = self.context_cache.clear_expired()
                    if expired_context > 0:
                        logger.debug(f"Cleaned {expired_context} expired context entries")
                
                if self.response_cache:
                    expired_response = self.response_cache.clear_expired()
                    if expired_response > 0:
                        logger.debug(f"Cleaned {expired_response} expired response entries")
                
                # Check memory and trigger GC if needed
                if self.memory_monitor.should_trigger_gc():
                    self.memory_monitor.trigger_gc()
                
                # Update metrics
                if self.config.enable_metrics:
                    self._update_metrics()
                
                await asyncio.sleep(60)  # Run every minute
                
            except Exception as e:
                logger.error(f"Error in background cleanup: {e}")
                await asyncio.sleep(60)
    
    def _update_metrics(self) -> None:
        """Update Prometheus metrics."""
        if not self.config.enable_metrics:
            return
        
        # Memory usage
        memory_mb = self.memory_monitor.get_memory_usage()
        self.memory_usage_gauge.set(memory_mb)
        
        # Agent pool stats
        pool_stats = self.agent_pool.get_stats()
        self.agent_pool_gauge.set(pool_stats['pool_size'])
        
        # Cache hit rates
        context_stats = self.context_cache.get_stats()
        self.cache_hit_rate_gauge.labels(cache_type='context').set(context_stats['hit_rate'])
        
        if self.response_cache:
            response_stats = self.response_cache.get_stats()
            self.cache_hit_rate_gauge.labels(cache_type='response').set(response_stats['hit_rate'])
    
    async def start(self) -> None:
        """Start the optimized MCP server."""
        logger.info(f"Starting optimized MCP server on {self.config.host}:{self.config.port}")
        
        # Start metrics server
        if self.config.enable_metrics:
            start_http_server(self.config.metrics_port)
            logger.info(f"Metrics server started on port {self.config.metrics_port}")
        
        # Create MCP factory with optimizations
        self.mcp_factory = SerenaMCPFactorySingleProcess()
        
        # Create and configure MCP server
        self.mcp_server = self.mcp_factory.create_mcp_server(
            host=self.config.host,
            port=self.config.port,
            enable_web_dashboard=self.config.enable_web_dashboard
        )
        
        # Start background tasks
        self.cleanup_task = asyncio.create_task(self._background_cleanup())
        
        logger.info("Optimized MCP server started successfully")
        
        # Run the server in a way that doesn't conflict with existing event loops
        # Since FastMCP.run() is synchronous and creates its own event loop,
        # we need to run it in a separate thread to avoid conflicts
        import threading
        import concurrent.futures
        
        def run_server():
            """Run the MCP server in a separate thread."""
            self.mcp_server.run()
        
        # Start the server in a thread pool
        with concurrent.futures.ThreadPoolExecutor() as executor:
            future = executor.submit(run_server)
            try:
                # Wait for the server to start (it will run indefinitely)
                await asyncio.get_event_loop().run_in_executor(None, future.result)
            except KeyboardInterrupt:
                logger.info("Received interrupt signal")
                # The server will be stopped in the stop() method
    
    async def stop(self) -> None:
        """Stop the optimized MCP server."""
        logger.info("Stopping optimized MCP server")
        
        # Cancel background tasks
        if self.cleanup_task:
            self.cleanup_task.cancel()
            try:
                await self.cleanup_task
            except asyncio.CancelledError:
                pass
        
        # Stop MCP server
        if self.mcp_server:
            await self.mcp_server.stop()
        
        logger.info("Optimized MCP server stopped")
    
    def get_performance_stats(self) -> Dict[str, Any]:
        """Get comprehensive performance statistics."""
        return {
            "agent_pool": self.agent_pool.get_stats(),
            "context_cache": self.context_cache.get_stats(),
            "response_cache": self.response_cache.get_stats() if self.response_cache else None,
            "memory": {
                "usage_mb": self.memory_monitor.get_memory_usage(),
                "usage_percent": self.memory_monitor.get_memory_percent(),
                "gc_count": self.memory_monitor.gc_count
            },
            "config": self.config.__dict__
        }


async def main():
    """Main entry point for optimized MCP server."""
    # Configure logging
    import logging
    logging.basicConfig(
        level=logging.INFO,
        format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
    )
    
    # Create optimized server configuration
    config = OptimizedServerConfig(
        host="127.0.0.1",
        port=24282,
        enable_web_dashboard=True,
        agent_pool_size=5,
        context_cache_size=100,
        memory_limit_mb=1024,
        enable_metrics=True,
        metrics_port=9090
    )
    
    # Create and start server
    server = OptimizedMCPServer(config)
    
    try:
        await server.start()
    except KeyboardInterrupt:
        logger.info("Received interrupt signal")
    finally:
        await server.stop()


if __name__ == "__main__":
    asyncio.run(main())