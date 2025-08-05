# Enhanced backend_agent/config.py with better API key handling

import os
import logging
from typing import Optional, Dict, Any
from dotenv import load_dotenv

# Load environment variables from .env file
load_dotenv()

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s [%(levelname)s] %(name)s: %(message)s'
)
logger = logging.getLogger(__name__)

# --- Enhanced API Keys Configuration ---
def get_api_key(key_name: str, default: str = "") -> str:
    """Safely get API key from environment variables"""
    key = os.getenv(key_name, default)
    # Check for placeholder values
    placeholder_patterns = [
        "your-",
        "sk-proj-example",
        "gsk_example",
        "tvly-example",
        "change-me",
        "placeholder"
    ]

    if any(pattern in key.lower() for pattern in placeholder_patterns):
        return ""

    return key

# Get API keys with validation
OPENAI_API_KEY = get_api_key("OPENAI_API_KEY")
GROQ_API_KEY = get_api_key("GROQ_API_KEY")
TAVILY_API_KEY = get_api_key("TAVILY_API_KEY")

# --- Database Configuration ---
class DatabaseConfig:
    """Enhanced database configuration with validation"""

    # Default connection timeouts (in seconds)
    DEFAULT_CONNECTION_TIMEOUT = 30
    DEFAULT_QUERY_TIMEOUT = 300  # 5 minutes

    # Maximum retry attempts
    MAX_RETRY_ATTEMPTS = 3

    # Connection pool settings
    CONNECTION_POOL_SIZE = 5
    CONNECTION_POOL_MAX_OVERFLOW = 10

    # Supported database types
    SUPPORTED_DB_TYPES = ['postgresql', 'mysql', 'sqlite', 'mariadb']

    # Default ports for different database types
    DEFAULT_PORTS = {
        'postgresql': 5432,
        'postgres': 5432,
        'mysql': 3306,
        'mariadb': 3306,
        'sqlite': None  # File-based, no port needed
    }

    # SSL modes for PostgreSQL
    SSL_MODES = ['disable', 'allow', 'prefer', 'require', 'verify-ca', 'verify-full']

    @staticmethod
    def get_default_port(db_type: str) -> int:
        """Get default port for database type"""
        return DatabaseConfig.DEFAULT_PORTS.get(db_type.lower(), 5432)

# --- Server Configuration ---
class ServerConfig:
    """Server configuration settings"""

    # Server settings
    HOST = os.getenv("SERVER_HOST", "0.0.0.0")
    PORT = int(os.getenv("SERVER_PORT", "8000"))

    # CORS settings
    CORS_ORIGINS = os.getenv("CORS_ORIGINS", "*").split(",")

    # Security settings
    SECRET_KEY = os.getenv("SECRET_KEY", "your-secret-key-change-in-production")

    # Rate limiting
    RATE_LIMIT_REQUESTS = int(os.getenv("RATE_LIMIT_REQUESTS", "100"))
    RATE_LIMIT_WINDOW = int(os.getenv("RATE_LIMIT_WINDOW", "3600"))  # 1 hour

# --- AI Model Configuration ---
class AIConfig:
    """Enhanced AI model configuration with fallback handling"""

    # Groq settings (primary - faster and often more reliable)
    GROQ_MODEL = os.getenv("GROQ_MODEL", "llama3-70b-8192")
    GROQ_TEMPERATURE = float(os.getenv("GROQ_TEMPERATURE", "0.1"))
    GROQ_MAX_TOKENS = int(os.getenv("GROQ_MAX_TOKENS", "4000"))
    GROQ_TIMEOUT = int(os.getenv("GROQ_TIMEOUT", "120"))

    # OpenAI settings (fallback)
    OPENAI_MODEL = os.getenv("OPENAI_MODEL", "gpt-4o-mini")
    OPENAI_TEMPERATURE = float(os.getenv("OPENAI_TEMPERATURE", "0.1"))
    OPENAI_MAX_TOKENS = int(os.getenv("OPENAI_MAX_TOKENS", "4000"))
    OPENAI_TIMEOUT = int(os.getenv("OPENAI_TIMEOUT", "120"))

    # Agent settings
    AGENT_MAX_ITERATIONS = int(os.getenv("AGENT_MAX_ITERATIONS", "15"))
    AGENT_MAX_EXECUTION_TIME = int(os.getenv("AGENT_MAX_EXECUTION_TIME", "300"))

    # Model priorities and alternatives
    GROQ_MODELS = [
        "llama3-70b-8192",
        "llama3-8b-8192",
        "mixtral-8x7b-32768",
        "gemma-7b-it"
    ]

    OPENAI_MODELS = [
        "gpt-4o-mini",
        "gpt-3.5-turbo",
        "gpt-4o"
    ]

# --- Enhanced Validation Functions ---
def validate_openai_key(api_key: str) -> Dict[str, Any]:
    """Validate OpenAI API key format and provide helpful feedback"""
    if not api_key:
        return {
            "valid": False,
            "message": "OpenAI API key not provided",
            "suggestions": ["Set OPENAI_API_KEY in your .env file"]
        }

    if not api_key.startswith("sk-"):
        return {
            "valid": False,
            "message": "Invalid OpenAI API key format",
            "suggestions": ["OpenAI API keys should start with 'sk-'"]
        }

    if len(api_key) < 20:
        return {
            "valid": False,
            "message": "OpenAI API key appears to be incomplete",
            "suggestions": ["Check that the full API key was copied"]
        }

    # Check for project keys
    if api_key.startswith("sk-proj-"):
        return {
            "valid": True,
            "message": "OpenAI Project API key detected",
            "suggestions": [
                "Ensure your project has billing enabled",
                "Check that your project has access to the required models",
                "Verify your usage limits in the OpenAI dashboard"
            ],
            "key_type": "project"
        }

    return {
        "valid": True,
        "message": "OpenAI API key format appears valid",
        "key_type": "user"
    }

def validate_groq_key(api_key: str) -> Dict[str, Any]:
    """Validate Groq API key format"""
    if not api_key:
        return {
            "valid": False,
            "message": "Groq API key not provided",
            "suggestions": ["Set GROQ_API_KEY in your .env file", "Get a free API key from console.groq.com"]
        }

    if not api_key.startswith("gsk_"):
        return {
            "valid": False,
            "message": "Invalid Groq API key format",
            "suggestions": ["Groq API keys should start with 'gsk_'"]
        }

    if len(api_key) < 20:
        return {
            "valid": False,
            "message": "Groq API key appears to be incomplete",
            "suggestions": ["Check that the full API key was copied"]
        }

    return {
        "valid": True,
        "message": "Groq API key format appears valid"
    }

def validate_api_keys() -> Dict[str, Any]:
    """Enhanced API key validation with detailed feedback"""

    # Validate individual keys
    groq_validation = validate_groq_key(GROQ_API_KEY)
    openai_validation = validate_openai_key(OPENAI_API_KEY)
    tavily_validation = {
        "valid": bool(TAVILY_API_KEY and len(TAVILY_API_KEY) > 10),
        "message": "Tavily API key configured" if TAVILY_API_KEY else "Tavily API key not provided"
    }

    # Log validation results
    if groq_validation["valid"]:
        logger.info("✅ Groq API key validated successfully")
    else:
        logger.warning(f"⚠️ Groq API key issue: {groq_validation['message']}")

    if openai_validation["valid"]:
        logger.info(f"✅ OpenAI API key validated successfully ({openai_validation.get('key_type', 'unknown')} key)")
        if openai_validation.get('key_type') == 'project':
            for suggestion in openai_validation.get('suggestions', []):
                logger.info(f"💡 {suggestion}")
    else:
        logger.warning(f"⚠️ OpenAI API key issue: {openai_validation['message']}")

    if tavily_validation["valid"]:
        logger.info("✅ Tavily API key configured")
    else:
        logger.warning("⚠️ Tavily API key not configured (optional)")

    # Determine primary provider
    primary_provider = None
    if groq_validation["valid"]:
        primary_provider = "groq"
    elif openai_validation["valid"]:
        primary_provider = "openai"

    if not primary_provider:
        logger.error("❌ No valid AI provider configured!")
    else:
        logger.info(f"🎯 Primary AI provider: {primary_provider.upper()}")

    return {
        "groq": groq_validation,
        "openai": openai_validation,
        "tavily": tavily_validation,
        "primary_provider": primary_provider,
        "has_valid_provider": primary_provider is not None
    }

def get_database_driver_info() -> Dict[str, Dict[str, Any]]:
    """Get comprehensive information about available database drivers"""
    drivers = {}

    # Check PostgreSQL driver
    try:
        import psycopg2
        drivers["postgresql"] = {
            "available": True,
            "driver": "psycopg2",
            "version": psycopg2.__version__,
            "description": "PostgreSQL adapter for Python"
        }
        logger.info("✅ PostgreSQL driver (psycopg2) available")
    except ImportError:
        drivers["postgresql"] = {
            "available": False,
            "driver": "psycopg2",
            "error": "psycopg2 not installed",
            "install_command": "pip install psycopg2-binary"
        }
        logger.warning("⚠️ PostgreSQL driver (psycopg2) not available")

    # Check MySQL driver
    try:
        import pymysql
        drivers["mysql"] = {
            "available": True,
            "driver": "pymysql",
            "version": pymysql.__version__,
            "description": "Pure Python MySQL client"
        }
        logger.info("✅ MySQL driver (pymysql) available")
    except ImportError:
        drivers["mysql"] = {
            "available": False,
            "driver": "pymysql",
            "error": "pymysql not installed",
            "install_command": "pip install pymysql"
        }
        logger.warning("⚠️ MySQL driver (pymysql) not available")

    # SQLite is built into Python
    import sqlite3
    drivers["sqlite"] = {
        "available": True,
        "driver": "sqlite3",
        "version": sqlite3.sqlite_version,
        "description": "Built-in SQLite support"
    }
    logger.info("✅ SQLite driver available")

    return drivers

# --- Environment and Configuration Management ---
def get_environment() -> str:
    """Get current environment (development, production, testing)"""
    return os.getenv("ENVIRONMENT", "development").lower()

def is_development() -> bool:
    """Check if running in development mode"""
    return get_environment() == "development"

def is_production() -> bool:
    """Check if running in production mode"""
    return get_environment() == "production"

def get_config_summary() -> Dict[str, Any]:
    """Get comprehensive configuration summary"""
    api_validation = validate_api_keys()
    database_drivers = get_database_driver_info()

    # Count available drivers
    available_drivers = [name for name, info in database_drivers.items() if info["available"]]

    return {
        "environment": get_environment(),
        "server": {
            "host": ServerConfig.HOST,
            "port": ServerConfig.PORT,
            "cors_origins": ServerConfig.CORS_ORIGINS
        },
        "api_keys": api_validation,
        "database_drivers": database_drivers,
        "available_drivers": available_drivers,
        "primary_ai_provider": api_validation.get("primary_provider"),
        "ai_models": {
            "groq": AIConfig.GROQ_MODEL,
            "openai": AIConfig.OPENAI_MODEL
        },
        "agent_config": {
            "max_iterations": AIConfig.AGENT_MAX_ITERATIONS,
            "max_execution_time": AIConfig.AGENT_MAX_EXECUTION_TIME
        }
    }

# --- Startup Validation ---
def validate_configuration() -> Dict[str, Any]:
    """Comprehensive configuration validation on startup"""
    logger.info("🔧 Validating enhanced configuration...")

    config_summary = get_config_summary()
    api_validation = config_summary["api_keys"]

    # Log environment info
    logger.info(f"Environment: {config_summary['environment']}")
    logger.info(f"Server: {config_summary['server']['host']}:{config_summary['server']['port']}")

    # Check AI providers
    if api_validation["has_valid_provider"]:
        provider = api_validation["primary_provider"]
        model = config_summary["ai_models"][provider]
        logger.info(f"Primary AI Provider: {provider.upper()} - {model}")

        # Add fallback info
        if provider == "groq" and config_summary["api_keys"]["openai"]["valid"]:
            logger.info(f"Fallback Provider: OPENAI - {config_summary['ai_models']['openai']}")
    else:
        logger.error("❌ No valid AI providers configured!")

    # Check database drivers
    available_drivers = config_summary["available_drivers"]
    if available_drivers:
        logger.info(f"Available database drivers: {', '.join(available_drivers)}")
    else:
        logger.error("❌ No database drivers available!")

    # Log agent configuration
    agent_config = config_summary["agent_config"]
    logger.info(f"Agent config - Max iterations: {agent_config['max_iterations']}, Timeout: {agent_config['max_execution_time']}s")

    return config_summary

# --- Setup Helper Functions ---
def print_api_key_setup_instructions():
    """Print comprehensive API key setup instructions"""
    print("\n" + "="*70)
    print("🔑 ENHANCED API KEY SETUP INSTRUCTIONS")
    print("="*70)

    print("\n1. CREATE .env FILE:")
    print("   Create a file named '.env' in your project root directory")

    print("\n2. ADD API KEYS TO .env FILE:")
    print("   # Primary AI Provider (Recommended)")
    print("   GROQ_API_KEY=your_actual_groq_api_key_here")
    print("   ")
    print("   # Fallback AI Provider")
    print("   OPENAI_API_KEY=your_actual_openai_api_key_here")
    print("   ")
    print("   # Optional: For web search capabilities")
    print("   TAVILY_API_KEY=your_actual_tavily_api_key_here")

    print("\n3. GET YOUR API KEYS:")
    print("   🔹 Groq (FREE, Fast): https://console.groq.com/keys")
    print("     - Create account and generate API key")
    print("     - Copy the key (starts with 'gsk_')")
    print("   ")
    print("   🔹 OpenAI (Paid): https://platform.openai.com/api-keys")
    print("     - Requires billing setup")
    print("     - Copy the key (starts with 'sk-')")
    print("     - For project keys, ensure billing is enabled")
    print("   ")
    print("   🔹 Tavily (Optional): https://tavily.com/")

    print("\n4. EXAMPLE .env FILE CONTENT:")
    print("   GROQ_API_KEY=gsk_1234567890abcdef...")
    print("   OPENAI_API_KEY=sk-proj-1234567890abcdef...")
    print("   TAVILY_API_KEY=tvly-1234567890abcdef...")

    print("\n5. TROUBLESHOOTING:")
    print("   ❌ 401 Unauthorized Error:")
    print("      - Check API key is correct and complete")
    print("      - For OpenAI project keys, ensure billing is enabled")
    print("      - Verify the key has necessary permissions")
    print("   ")
    print("   ❌ No AI Provider Available:")
    print("      - Ensure at least one valid API key is configured")
    print("      - Restart the server after updating .env file")

    print("\n6. RESTART SERVER:")
    print("   After updating .env file, restart with:")
    print("   uvicorn main:app --reload")

    print("="*70 + "\n")

def create_sample_env_file():
    """Create a sample .env file if it doesn't exist"""
    env_file_path = ".env"

    if not os.path.exists(env_file_path):
        sample_content = """# Enhanced AI Database Agent Configuration
# Copy this file to .env and fill in your actual API keys

# Primary AI Provider (Recommended - Fast and Free)
GROQ_API_KEY=your_groq_api_key_here

# Fallback AI Provider (Paid but reliable)
OPENAI_API_KEY=your_openai_api_key_here

# Optional: For web search capabilities
TAVILY_API_KEY=your_tavily_api_key_here

# Server Configuration (Optional)
SERVER_HOST=0.0.0.0
SERVER_PORT=8000
ENVIRONMENT=development

# AI Model Configuration (Optional)
GROQ_MODEL=llama3-70b-8192
OPENAI_MODEL=gpt-4o-mini

# Agent Configuration (Optional)
AGENT_MAX_ITERATIONS=15
AGENT_MAX_EXECUTION_TIME=300
"""

        try:
            with open(env_file_path, 'w') as f:
                f.write(sample_content)
            logger.info(f"✅ Created sample .env file at {env_file_path}")
            print(f"📝 Created sample .env file. Please edit {env_file_path} with your actual API keys.")
        except Exception as e:
            logger.error(f"❌ Failed to create sample .env file: {e}")

# --- Diagnostic Functions ---
def run_diagnostics():
    """Run comprehensive system diagnostics"""
    print("\n" + "="*70)
    print("🔍 SYSTEM DIAGNOSTICS")
    print("="*70)

    # Check configuration
    config_summary = validate_configuration()

    # Check API keys
    api_validation = config_summary["api_keys"]
    print(f"\n🔑 API KEY STATUS:")
    print(f"   Groq: {'✅ Valid' if api_validation['groq']['valid'] else '❌ Invalid'}")
    print(f"   OpenAI: {'✅ Valid' if api_validation['openai']['valid'] else '❌ Invalid'}")
    print(f"   Tavily: {'✅ Valid' if api_validation['tavily']['valid'] else '❌ Not configured'}")

    # Check database drivers
    print(f"\n💾 DATABASE DRIVERS:")
    for name, info in config_summary["database_drivers"].items():
        status = "✅ Available" if info["available"] else "❌ Not available"
        print(f"   {name.capitalize()}: {status}")

    # Environment info
    print(f"\n🌍 ENVIRONMENT:")
    print(f"   Mode: {config_summary['environment']}")
    print(f"   Server: {config_summary['server']['host']}:{config_summary['server']['port']}")

    # Recommendations
    print(f"\n💡 RECOMMENDATIONS:")
    if not api_validation["has_valid_provider"]:
        print("   ⚠️ Configure at least one AI provider (Groq recommended)")
    if not config_summary["available_drivers"]:
        print("   ⚠️ Install database drivers: pip install psycopg2-binary pymysql")

    print("="*70 + "\n")

# --- Main Execution ---
if __name__ == "__main__":
    # Create sample .env if it doesn't exist
    create_sample_env_file()

    # Run diagnostics
    run_diagnostics()

    # Show setup instructions if needed
    config_summary = validate_configuration()
    if not config_summary["api_keys"]["has_valid_provider"]:
        print_api_key_setup_instructions()