#!/usr/bin/env python3
"""
Validation script for the Optimized Serena MCP Server installation.
This script tests all components and dependencies to ensure proper setup.
"""

import sys
import os
import subprocess
import importlib
import json
import time
from pathlib import Path
from typing import Dict, List, Tuple, Any

# Add src to path for imports
sys.path.insert(0, os.path.join(os.path.dirname(__file__), 'src'))

class ValidationResult:
    def __init__(self):
        self.passed = 0
        self.failed = 0
        self.warnings = 0
        self.results = []
        
    def add_result(self, test_name: str, status: str, message: str, details: Any = None):
        result = {
            'test': test_name,
            'status': status,
            'message': message,
            'details': details,
            'timestamp': time.time()
        }
        self.results.append(result)
        
        if status == 'PASS':
            self.passed += 1
        elif status == 'FAIL':
            self.failed += 1
        elif status == 'WARN':
            self.warnings += 1
            
    def print_summary(self):
        print("\n" + "="*60)
        print("VALIDATION SUMMARY")
        print("="*60)
        print(f"✅ Passed: {self.passed}")
        print(f"❌ Failed: {self.failed}")
        print(f"⚠️  Warnings: {self.warnings}")
        print(f"📊 Total Tests: {len(self.results)}")
        
        if self.failed == 0:
            print("\n🎉 All critical tests passed! The optimized server is ready to use.")
        else:
            print("\n🚨 Some tests failed. Please review the issues above.")
            
    def save_report(self, filename: str = "validation_report.json"):
        report = {
            'summary': {
                'passed': self.passed,
                'failed': self.failed,
                'warnings': self.warnings,
                'total': len(self.results)
            },
            'results': self.results,
            'generated_at': time.time()
        }
        
        with open(filename, 'w') as f:
            json.dump(report, f, indent=2)
        print(f"\n📄 Detailed report saved to: {filename}")

def test_python_version(validator: ValidationResult):
    """Test Python version compatibility."""
    version = sys.version_info
    version_str = f"{version.major}.{version.minor}.{version.micro}"
    
    if version.major == 3 and version.minor >= 9:
        if version.minor >= 11:
            validator.add_result(
                "Python Version", "PASS", 
                f"Python {version_str} - Excellent compatibility",
                {'version': version_str, 'recommended': True}
            )
        elif version.minor >= 10:
            validator.add_result(
                "Python Version", "PASS", 
                f"Python {version_str} - Good compatibility",
                {'version': version_str, 'recommended': True}
            )
        else:
            validator.add_result(
                "Python Version", "WARN", 
                f"Python {version_str} - Minimum compatibility (consider upgrading)",
                {'version': version_str, 'recommended': False}
            )
    else:
        validator.add_result(
            "Python Version", "FAIL", 
            f"Python {version_str} - Unsupported version (requires 3.9+)",
            {'version': version_str, 'supported': False}
        )

def test_core_dependencies(validator: ValidationResult):
    """Test core MCP dependencies."""
    core_deps = [
        ('mcp', 'MCP Protocol'),
        ('asyncio', 'Async I/O'),
        ('json', 'JSON Support'),
        ('logging', 'Logging'),
        ('pathlib', 'Path Utilities'),
        ('typing', 'Type Hints')
    ]
    
    for module_name, description in core_deps:
        try:
            importlib.import_module(module_name)
            validator.add_result(
                f"Core Dependency: {description}", "PASS", 
                f"{module_name} imported successfully"
            )
        except ImportError as e:
            validator.add_result(
                f"Core Dependency: {description}", "FAIL", 
                f"Failed to import {module_name}: {e}"
            )

def test_enhanced_dependencies(validator: ValidationResult):
    """Test enhanced feature dependencies."""
    enhanced_deps = [
        ('psutil', 'System Monitoring'),
        ('aiofiles', 'Async File Operations'),
        ('jinja2_time', 'Template Timing'),
        ('cookiecutter', 'Project Templating')
    ]
    
    for module_name, description in enhanced_deps:
        try:
            importlib.import_module(module_name)
            validator.add_result(
                f"Enhanced Dependency: {description}", "PASS", 
                f"{module_name} imported successfully"
            )
        except ImportError as e:
            validator.add_result(
                f"Enhanced Dependency: {description}", "WARN", 
                f"Optional dependency {module_name} not available: {e}"
            )

def test_database_dependencies(validator: ValidationResult):
    """Test database-related dependencies."""
    db_deps = [
        ('asyncpg', 'PostgreSQL Async Driver'),
        ('pymongo', 'MongoDB Driver'),
        ('motor', 'Async MongoDB Driver'),
        ('sqlalchemy', 'SQL Toolkit')
    ]
    
    for module_name, description in db_deps:
        try:
            importlib.import_module(module_name)
            validator.add_result(
                f"Database Dependency: {description}", "PASS", 
                f"{module_name} imported successfully"
            )
        except ImportError as e:
            validator.add_result(
                f"Database Dependency: {description}", "WARN", 
                f"Optional database dependency {module_name} not available: {e}"
            )

def test_devops_dependencies(validator: ValidationResult):
    """Test DevOps-related dependencies."""
    devops_deps = [
        ('docker', 'Docker Integration'),
        ('kubernetes', 'Kubernetes Support')
    ]
    
    for module_name, description in devops_deps:
        try:
            importlib.import_module(module_name)
            validator.add_result(
                f"DevOps Dependency: {description}", "PASS", 
                f"{module_name} imported successfully"
            )
        except ImportError as e:
            validator.add_result(
                f"DevOps Dependency: {description}", "WARN", 
                f"Optional DevOps dependency {module_name} not available: {e}"
            )

def test_serena_imports(validator: ValidationResult):
    """Test Serena-specific imports."""
    serena_modules = [
        ('serena.mcp', 'Core MCP Module'),
        ('serena.tools.cache_tools', 'Cache Tools'),
        ('serena.tools.web_dev_tools', 'Web Development Tools'),
        ('serena.enhanced_mcp_server', 'Enhanced MCP Server')
    ]
    
    for module_name, description in serena_modules:
        try:
            importlib.import_module(module_name)
            validator.add_result(
                f"Serena Module: {description}", "PASS", 
                f"{module_name} imported successfully"
            )
        except ImportError as e:
            validator.add_result(
                f"Serena Module: {description}", "FAIL", 
                f"Failed to import {module_name}: {e}"
            )

def test_optimized_server(validator: ValidationResult):
    """Test the optimized MCP server."""
    try:
        from optimized_mcp_server import OptimizedMCPServer, OptimizedServerConfig
        
        validator.add_result(
            "Optimized Server Import", "PASS", 
            "OptimizedMCPServer imported successfully"
        )
        
        # Test server configuration
        try:
            config = OptimizedServerConfig(
                agent_pool_size=5,
                context_cache_size=100,
                tool_cache_size=50,
                enable_metrics=False  # Disable for testing
            )
            validator.add_result(
                "Server Configuration", "PASS", 
                "OptimizedServerConfig created successfully"
            )
            
            # Test server instantiation
            try:
                server = OptimizedMCPServer(config)
                validator.add_result(
                    "Server Instantiation", "PASS", 
                    "OptimizedMCPServer instantiated successfully"
                )
            except Exception as e:
                validator.add_result(
                    "Server Instantiation", "FAIL", 
                    f"Failed to instantiate OptimizedMCPServer: {e}"
                )
                
        except Exception as e:
            validator.add_result(
                "Server Configuration", "FAIL", 
                f"Failed to create OptimizedServerConfig: {e}"
            )
            
    except ImportError as e:
        validator.add_result(
            "Optimized Server Import", "FAIL", 
            f"Failed to import OptimizedMCPServer: {e}"
        )

def test_file_structure(validator: ValidationResult):
    """Test required file structure."""
    required_files = [
        ('optimized_mcp_server.py', 'Optimized Server Implementation'),
        ('src/serena/mcp.py', 'Core MCP Module'),
        ('requirements.txt', 'Dependencies List'),
        ('start_optimized_server.py', 'Server Startup Script'),
        ('start_optimized_server.bat', 'Windows Startup Script'),
        ('.env', 'Environment Configuration')
    ]
    
    for file_path, description in required_files:
        if Path(file_path).exists():
            validator.add_result(
                f"File Structure: {description}", "PASS", 
                f"{file_path} exists"
            )
        else:
            status = "WARN" if file_path == '.env' else "FAIL"
            validator.add_result(
                f"File Structure: {description}", status, 
                f"{file_path} not found"
            )

def test_virtual_environment(validator: ValidationResult):
    """Test virtual environment setup."""
    if hasattr(sys, 'real_prefix') or (hasattr(sys, 'base_prefix') and sys.base_prefix != sys.prefix):
        validator.add_result(
            "Virtual Environment", "PASS", 
            "Running in virtual environment"
        )
    else:
        validator.add_result(
            "Virtual Environment", "WARN", 
            "Not running in virtual environment (recommended for isolation)"
        )

def test_system_resources(validator: ValidationResult):
    """Test system resources."""
    try:
        import psutil
        
        # Memory check
        memory = psutil.virtual_memory()
        memory_gb = memory.total / (1024**3)
        
        if memory_gb >= 4:
            validator.add_result(
                "System Memory", "PASS", 
                f"Sufficient memory: {memory_gb:.1f} GB available"
            )
        elif memory_gb >= 2:
            validator.add_result(
                "System Memory", "WARN", 
                f"Limited memory: {memory_gb:.1f} GB (4GB+ recommended)"
            )
        else:
            validator.add_result(
                "System Memory", "FAIL", 
                f"Insufficient memory: {memory_gb:.1f} GB (minimum 2GB required)"
            )
            
        # CPU check
        cpu_count = psutil.cpu_count()
        validator.add_result(
            "CPU Cores", "PASS", 
            f"{cpu_count} CPU cores available"
        )
        
        # Disk space check
        disk = psutil.disk_usage('.')
        disk_gb = disk.free / (1024**3)
        
        if disk_gb >= 5:
            validator.add_result(
                "Disk Space", "PASS", 
                f"Sufficient disk space: {disk_gb:.1f} GB free"
            )
        else:
            validator.add_result(
                "Disk Space", "WARN", 
                f"Limited disk space: {disk_gb:.1f} GB (5GB+ recommended)"
            )
            
    except ImportError:
        validator.add_result(
            "System Resources", "WARN", 
            "psutil not available - cannot check system resources"
        )

def main():
    """Run all validation tests."""
    print("🔍 Validating Optimized Serena MCP Server Installation...")
    print("="*60)
    
    validator = ValidationResult()
    
    # Run all tests
    test_functions = [
        test_python_version,
        test_virtual_environment,
        test_file_structure,
        test_core_dependencies,
        test_enhanced_dependencies,
        test_database_dependencies,
        test_devops_dependencies,
        test_serena_imports,
        test_optimized_server,
        test_system_resources
    ]
    
    for test_func in test_functions:
        print(f"\n🧪 Running {test_func.__name__.replace('test_', '').replace('_', ' ').title()}...")
        try:
            test_func(validator)
        except Exception as e:
            validator.add_result(
                test_func.__name__, "FAIL", 
                f"Test execution failed: {e}"
            )
    
    # Print results
    print("\n📋 DETAILED RESULTS:")
    print("-" * 60)
    
    for result in validator.results:
        status_emoji = {
            'PASS': '✅',
            'FAIL': '❌',
            'WARN': '⚠️'
        }.get(result['status'], '❓')
        
        print(f"{status_emoji} {result['test']}: {result['message']}")
    
    # Print summary
    validator.print_summary()
    
    # Save report
    validator.save_report()
    
    # Return exit code
    return 0 if validator.failed == 0 else 1

if __name__ == "__main__":
    exit_code = main()
    sys.exit(exit_code)