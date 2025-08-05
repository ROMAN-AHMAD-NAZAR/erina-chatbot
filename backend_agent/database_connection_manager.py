import logging
import socket
import urllib.parse
from typing import Dict, Any, Optional
from pydantic import BaseModel

logger = logging.getLogger(__name__)

class EnhancedDbConfig(BaseModel):
    """Database configuration model compatible with frontend"""
    db_type: str
    host: str
    port: int
    dbname: str
    user: str
    password: str
    use_ssl: bool = False
    ssl_mode: str = "prefer"
    timeout_seconds: int = 30
    cloud_provider: Optional[str] = None
    connection_string: Optional[str] = None
    max_retries: int = 3
    retry_delay: int = 2
    application_name: str = "AI_Database_Agent"
    charset: str = "utf8mb4"

class BasicDatabaseConnectionManager:
    """Basic database connection manager as fallback"""
    
    def __init__(self):
        logger.info("Initializing basic database connection manager")
    
    def test_connection(self, config: EnhancedDbConfig) -> Dict[str, Any]:
        """Test database connection"""
        try:
            db_type = config.db_type.lower()
            
            if db_type == "sqlite":
                return self._test_sqlite_connection(config)
            elif db_type in ["postgresql", "postgres"]:
                return self._test_postgresql_connection(config)
            elif db_type in ["mysql", "mariadb"]:
                return self._test_mysql_connection(config)
            else:
                return {
                    "success": False,
                    "message": f"Unsupported database type: {config.db_type}"
                }
                
        except Exception as e:
            logger.error(f"Connection test failed: {e}")
            return {
                "success": False,
                "message": f"Connection test error: {str(e)}"
            }
    
    def _test_sqlite_connection(self, config: EnhancedDbConfig) -> Dict[str, Any]:
        """Test SQLite connection"""
        try:
            import sqlite3
            
            if config.dbname == ":memory:":
                # Test in-memory database
                conn = sqlite3.connect(":memory:")
                conn.execute("CREATE TABLE test (id INTEGER)")
                conn.close()
                return {
                    "success": True,
                    "message": "SQLite in-memory database connection successful"
                }
            else:
                # Test file database
                conn = sqlite3.connect(config.dbname, timeout=config.timeout_seconds)
                conn.execute("SELECT 1")
                conn.close()
                return {
                    "success": True,
                    "message": "SQLite file database connection successful"
                }
                
        except Exception as e:
            return {
                "success": False,
                "message": f"SQLite connection failed: {str(e)}"
            }
    
    def _test_postgresql_connection(self, config: EnhancedDbConfig) -> Dict[str, Any]:
        """Test PostgreSQL connection"""
        try:
            import psycopg2
            
            conn_params = {
                "host": config.host,
                "port": config.port,
                "database": config.dbname,
                "user": config.user,
                "password": config.password,
                "connect_timeout": config.timeout_seconds
            }
            
            if config.use_ssl:
                conn_params["sslmode"] = config.ssl_mode
            
            conn = psycopg2.connect(**conn_params)
            cursor = conn.cursor()
            cursor.execute("SELECT version()")
            version = cursor.fetchone()
            cursor.close()
            conn.close()
            
            return {
                "success": True,
                "message": f"PostgreSQL connection successful - {version[0] if version else 'Connected'}"
            }
            
        except ImportError:
            return {
                "success": False,
                "message": "PostgreSQL driver not installed. Run: pip install psycopg2-binary"
            }
        except Exception as e:
            return {
                "success": False,
                "message": f"PostgreSQL connection failed: {str(e)}"
            }
    
    def _test_mysql_connection(self, config: EnhancedDbConfig) -> Dict[str, Any]:
        """Test MySQL connection"""
        try:
            import pymysql
            
            conn_params = {
                "host": config.host,
                "port": config.port,
                "database": config.dbname,
                "user": config.user,
                "password": config.password,
                "connect_timeout": config.timeout_seconds
            }
            
            if config.use_ssl:
                conn_params["ssl"] = {"ssl": True}
            
            conn = pymysql.connect(**conn_params)
            cursor = conn.cursor()
            cursor.execute("SELECT VERSION()")
            version = cursor.fetchone()
            cursor.close()
            conn.close()
            
            return {
                "success": True,
                "message": f"MySQL connection successful - {version[0] if version else 'Connected'}"
            }
            
        except ImportError:
            return {
                "success": False,
                "message": "MySQL driver not installed. Run: pip install pymysql"
            }
        except Exception as e:
            return {
                "success": False,
                "message": f"MySQL connection failed: {str(e)}"
            }
    
    def build_connection_uri(self, config: EnhancedDbConfig) -> str:
        """Build database connection URI"""
        if config.connection_string:
            return config.connection_string
        
        db_type = config.db_type.lower()
        
        if db_type == "sqlite":
            return f"sqlite:///{config.dbname}"
        
        elif db_type in ["postgresql", "postgres"]:
            # URL encode password to handle special characters
            password = urllib.parse.quote_plus(config.password)
            uri = f"postgresql://{config.user}:{password}@{config.host}:{config.port}/{config.dbname}"
            
            if config.use_ssl:
                uri += f"?sslmode={config.ssl_mode}"
            
            return uri
        
        elif db_type in ["mysql", "mariadb"]:
            # URL encode password to handle special characters
            password = urllib.parse.quote_plus(config.password)
            uri = f"mysql+pymysql://{config.user}:{password}@{config.host}:{config.port}/{config.dbname}"
            
            if config.use_ssl:
                uri += "?ssl=true"
            
            return uri
        
        else:
            raise ValueError(f"Unsupported database type: {config.db_type}")
    
    def test_network_connectivity(self, host: str, port: int, timeout: int = 10) -> Dict[str, Any]:
        """Test basic network connectivity"""
        try:
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.settimeout(timeout)
            result = sock.connect_ex((host, port))
            sock.close()
            
            if result == 0:
                return {
                    "success": True,
                    "message": f"Successfully connected to {host}:{port}",
                    "host": host,
                    "port": port
                }
            else:
                return {
                    "success": False,
                    "message": f"Cannot connect to {host}:{port} (connection refused)",
                    "host": host,
                    "port": port
                }
        except socket.gaierror as e:
            return {
                "success": False,
                "message": f"DNS resolution failed for {host}: {str(e)}",
                "host": host,
                "port": port
            }
        except Exception as e:
            return {
                "success": False,
                "message": f"Network test failed: {str(e)}",
                "host": host,
                "port": port
            }
    
    def parse_connection_string(self, connection_string: str) -> EnhancedDbConfig:
        """Parse a database connection string into config"""
        try:
            parsed = urllib.parse.urlparse(connection_string)
            
            # Determine database type from scheme
            scheme = parsed.scheme.lower()
            if scheme in ["postgresql", "postgres"]:
                db_type = "postgresql"
                default_port = 5432
            elif scheme == "mysql":
                db_type = "mysql"
                default_port = 3306
            elif scheme == "sqlite":
                db_type = "sqlite"
                default_port = 0
            else:
                raise ValueError(f"Unsupported database scheme: {scheme}")
            
            # Extract components
            host = parsed.hostname or "localhost"
            port = parsed.port or default_port
            dbname = parsed.path.lstrip("/") if parsed.path else ""
            user = parsed.username or ""
            password = parsed.password or ""
            
            # Parse query parameters for SSL settings
            query_params = urllib.parse.parse_qs(parsed.query)
            use_ssl = False
            ssl_mode = "prefer"
            
            if "sslmode" in query_params:
                ssl_mode = query_params["sslmode"][0]
                use_ssl = ssl_mode != "disable"
            elif "ssl" in query_params:
                use_ssl = query_params["ssl"][0].lower() in ["true", "1", "yes"]
            
            return EnhancedDbConfig(
                db_type=db_type,
                host=host,
                port=port,
                dbname=dbname,
                user=user,
                password=password,
                use_ssl=use_ssl,
                ssl_mode=ssl_mode,
                connection_string=connection_string
            )
            
        except Exception as e:
            raise ValueError(f"Invalid connection string: {str(e)}")

# For backward compatibility
EnhancedDatabaseConnectionManager = BasicDatabaseConnectionManager 