# Enhanced Database Connection Manager with improved connectivity

import logging
import urllib.parse
import ssl
import socket
import time
from typing import Dict, Any, Optional, List
from contextlib import contextmanager
import psycopg2
import pymysql
import sqlite3
import os
from pydantic import BaseModel, validator

logger = logging.getLogger(__name__)

class EnhancedDbConfig(BaseModel):
    host: str
    port: int
    dbname: str
    user: str
    password: str
    db_type: str = "postgresql"
    use_ssl: bool = False
    ssl_mode: str = "prefer"  # disable, allow, prefer, require, verify-ca, verify-full
    timeout_seconds: int = 30
    connection_pool_size: int = 5
    max_retries: int = 3
    retry_delay: int = 2
    application_name: str = "AI_Database_Agent"
    charset: str = "utf8mb4"

    # Cloud database specific settings
    cloud_provider: Optional[str] = None  # aws, gcp, azure, planetscale, etc.
    ssl_ca_path: Optional[str] = None
    ssl_cert_path: Optional[str] = None
    ssl_key_path: Optional[str] = None

    # Connection string support
    connection_string: Optional[str] = None

    @validator('db_type')
    def validate_db_type(cls, v):
        allowed_types = ['postgresql', 'mysql', 'sqlite', 'mariadb']
        if v.lower() not in allowed_types:
            raise ValueError(f'db_type must be one of: {allowed_types}')
        return v.lower()

    @validator('ssl_mode')
    def validate_ssl_mode(cls, v):
        allowed_modes = ['disable', 'allow', 'prefer', 'require', 'verify-ca', 'verify-full']
        if v.lower() not in allowed_modes:
            raise ValueError(f'ssl_mode must be one of: {allowed_modes}')
        return v.lower()

class EnhancedDatabaseConnectionManager:
    """Enhanced database connection manager with robust connectivity for all database types"""

    def __init__(self):
        self.logger = logging.getLogger(self.__class__.__name__)

    def parse_connection_string(self, connection_string: str) -> EnhancedDbConfig:
        """Parse connection string and return database config"""
        try:
            parsed = urllib.parse.urlparse(connection_string)

            # Determine database type from scheme
            scheme = parsed.scheme.lower()
            if 'postgresql' in scheme or 'postgres' in scheme:
                db_type = 'postgresql'
                default_port = 5432
            elif 'mysql' in scheme or 'mariadb' in scheme:
                db_type = 'mysql'
                default_port = 3306
            elif 'sqlite' in scheme:
                db_type = 'sqlite'
                default_port = 0
            else:
                raise ValueError(f"Unsupported database scheme: {scheme}")

            # Extract components
            host = parsed.hostname or 'localhost'
            port = parsed.port or default_port
            dbname = parsed.path.lstrip('/') if parsed.path else ''
            user = parsed.username or ''
            password = parsed.password or ''

            # Parse query parameters for SSL and other options
            query_params = urllib.parse.parse_qs(parsed.query)
            use_ssl = query_params.get('ssl', ['false'])[0].lower() in ['true', '1', 'yes']
            ssl_mode = query_params.get('sslmode', ['prefer'])[0]

            return EnhancedDbConfig(
                host=host,
                port=port,
                dbname=dbname,
                user=user,
                password=password,
                db_type=db_type,
                use_ssl=use_ssl,
                ssl_mode=ssl_mode
            )
        except Exception as e:
            raise ValueError(f"Invalid connection string: {str(e)}")

    def test_network_connectivity(self, host: str, port: int, timeout: int = 10) -> Dict[str, Any]:
        """Test basic network connectivity to host:port"""
        try:
            self.logger.info(f"Testing network connectivity to {host}:{port}")

            start_time = time.time()
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.settimeout(timeout)

            result = sock.connect_ex((host, port))
            sock.close()

            end_time = time.time()
            latency = (end_time - start_time) * 1000  # Convert to milliseconds

            if result == 0:
                return {
                    "success": True,
                    "message": f"Network connectivity successful to {host}:{port}",
                    "latency_ms": round(latency, 2)
                }
            else:
                return {
                    "success": False,
                    "message": f"Cannot reach {host}:{port} - Connection refused or host unreachable",
                    "error_code": result
                }
        except socket.gaierror as e:
            return {
                "success": False,
                "message": f"DNS resolution failed for {host}: {str(e)}"
            }
        except Exception as e:
            return {
                "success": False,
                "message": f"Network test failed: {str(e)}"
            }

    def detect_cloud_provider(self, host: str) -> Optional[str]:
        """Detect cloud provider based on hostname patterns"""
        host_lower = host.lower()

        if any(pattern in host_lower for pattern in ['.rds.amazonaws.com', '.redshift.amazonaws.com']):
            return 'aws'
        elif any(pattern in host_lower for pattern in ['.cloudsql.', 'googleapis.com']):
            return 'gcp'
        elif any(pattern in host_lower for pattern in ['.database.windows.net', '.database.azure.com']):
            return 'azure'
        elif 'planetscale' in host_lower:
            return 'planetscale'
        elif any(pattern in host_lower for pattern in ['.digitalocean.com', '.do.db']):
            return 'digitalocean'
        elif 'railway' in host_lower:
            return 'railway'
        elif 'heroku' in host_lower:
            return 'heroku'
        elif 'supabase' in host_lower:
            return 'supabase'

        return None

    def get_optimized_ssl_config(self, config: EnhancedDbConfig) -> Dict[str, Any]:
        """Get optimized SSL configuration based on cloud provider"""
        ssl_config = {}

        cloud_provider = self.detect_cloud_provider(config.host)

        if cloud_provider == 'aws':
            # AWS RDS typically requires SSL
            ssl_config = {
                'sslmode': 'require',
                'sslrootcert': 'rds-ca-2019-root.pem'  # AWS RDS root certificate
            }
        elif cloud_provider == 'gcp':
            # Google Cloud SQL
            ssl_config = {
                'sslmode': 'require'
            }
        elif cloud_provider == 'azure':
            # Azure Database
            ssl_config = {
                'sslmode': 'require'
            }
        elif cloud_provider == 'planetscale':
            # PlanetScale requires SSL
            ssl_config = {
                'sslmode': 'require'
            }
        else:
            # Default configuration
            ssl_config = {
                'sslmode': config.ssl_mode if config.use_ssl else 'prefer'
            }

        return ssl_config

    def test_postgresql_connection(self, config: EnhancedDbConfig) -> Dict[str, Any]:
        """Enhanced PostgreSQL connection test with cloud provider support"""
        try:
            self.logger.info(f"Testing PostgreSQL connection to {config.host}:{config.port}")

            # First test network connectivity
            network_test = self.test_network_connectivity(config.host, config.port, config.timeout_seconds)
            if not network_test["success"]:
                return {
                    "success": False,
                    "message": f"❌ Network connectivity failed: {network_test['message']}",
                    "error_type": "network_error"
                }

            # Build connection parameters with enhanced SSL support
            conn_params = {
                'host': config.host,
                'port': config.port,
                'database': config.dbname,
                'user': config.user,
                'password': config.password,
                'connect_timeout': config.timeout_seconds,
                'application_name': config.application_name
            }

            # Add SSL configuration
            ssl_config = self.get_optimized_ssl_config(config)
            conn_params.update(ssl_config)

            # Add custom SSL certificate paths if provided
            if config.ssl_ca_path:
                conn_params['sslrootcert'] = config.ssl_ca_path
            if config.ssl_cert_path:
                conn_params['sslcert'] = config.ssl_cert_path
            if config.ssl_key_path:
                conn_params['sslkey'] = config.ssl_key_path

            self.logger.info(f"Connecting with SSL mode: {conn_params.get('sslmode', 'default')}")

            # Attempt connection with retries
            last_error = None
            for attempt in range(config.max_retries):
                try:
                    self.logger.info(f"Connection attempt {attempt + 1}/{config.max_retries}")

                    conn = psycopg2.connect(**conn_params)
                    cursor = conn.cursor()

                    # Test queries to verify connection
                    cursor.execute("""
                        SELECT 
                            version() as version,
                            current_database() as database,
                            current_user as user,
                            now() as timestamp,
                            inet_server_addr() as server_ip,
                            inet_server_port() as server_port,
                            ssl_is_used() as ssl_used
                    """)

                    result = cursor.fetchone()
                    version, database, user, timestamp, server_ip, server_port, ssl_used = result

                    # Get additional database information
                    cursor.execute("SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public';")
                    table_count = cursor.fetchone()[0]

                    cursor.execute("""
                        SELECT schemaname 
                        FROM pg_tables 
                        WHERE schemaname NOT IN ('information_schema', 'pg_catalog') 
                        GROUP BY schemaname;
                    """)
                    schemas = [row[0] for row in cursor.fetchall()]

                    # Get database size
                    cursor.execute("SELECT pg_size_pretty(pg_database_size(current_database()));")
                    db_size = cursor.fetchone()[0]

                    cursor.close()
                    conn.close()

                    cloud_provider = self.detect_cloud_provider(config.host)

                    success_message = f"""✅ PostgreSQL Connection Successful!

📊 Database: {database}
👤 Connected as: {user}
🌐 Server: {server_ip or config.host}:{server_port or config.port}
🔒 SSL Active: {ssl_used}
📅 Server Time: {timestamp.strftime('%Y-%m-%d %H:%M:%S')}
💾 Database Size: {db_size}
📋 Public Tables: {table_count}
🗂️ Schemas: {', '.join(schemas) if schemas else 'public only'}
🔧 Version: {version.split(' on ')[0]}"""

                    if cloud_provider:
                        success_message += f"\n☁️ Cloud Provider: {cloud_provider.upper()}"

                    return {
                        "success": True,
                        "message": success_message,
                        "details": {
                            "database": database,
                            "user": user,
                            "server_ip": server_ip,
                            "server_port": server_port,
                            "ssl_used": ssl_used,
                            "table_count": table_count,
                            "schemas": schemas,
                            "version": version,
                            "database_size": db_size,
                            "cloud_provider": cloud_provider,
                            "network_latency_ms": network_test.get("latency_ms"),
                            "connection_test": "PASSED"
                        }
                    }

                except psycopg2.OperationalError as e:
                    last_error = e
                    error_msg = str(e).lower()

                    if attempt < config.max_retries - 1:
                        self.logger.warning(f"Attempt {attempt + 1} failed, retrying in {config.retry_delay}s: {e}")
                        time.sleep(config.retry_delay)
                        continue

                    # Handle specific errors
                    if "authentication failed" in error_msg:
                        return {
                            "success": False,
                            "message": f"❌ Authentication Failed\n\n🔐 Invalid credentials for user '{config.user}'\n💡 Please verify your username and password",
                            "error_type": "authentication_error"
                        }
                    elif "database" in error_msg and "does not exist" in error_msg:
                        return {
                            "success": False,
                            "message": f"❌ Database Not Found\n\n🗄️ Database '{config.dbname}' does not exist\n💡 Please check the database name",
                            "error_type": "database_not_found"
                        }
                    elif "connection refused" in error_msg:
                        return {
                            "success": False,
                            "message": f"❌ Connection Refused\n\n🚫 Cannot connect to PostgreSQL server\n💡 Server may be down or firewall blocking connection",
                            "error_type": "connection_refused"
                        }
                    elif "ssl" in error_msg and "required" in error_msg:
                        return {
                            "success": False,
                            "message": f"❌ SSL Required\n\n🔒 Server requires SSL connection\n💡 Enable SSL in connection settings",
                            "error_type": "ssl_required"
                        }
                    else:
                        return {
                            "success": False,
                            "message": f"❌ PostgreSQL Connection Failed\n\n🔍 Error: {str(e)}",
                            "error_type": "postgresql_error"
                        }

            return {
                "success": False,
                "message": f"❌ Connection failed after {config.max_retries} attempts: {str(last_error)}",
                "error_type": "max_retries_exceeded"
            }

        except Exception as e:
            self.logger.error(f"Unexpected PostgreSQL error: {e}", exc_info=True)
            return {
                "success": False,
                "message": f"❌ Unexpected Error: {str(e)}",
                "error_type": "unexpected_error"
            }

    def test_mysql_connection(self, config: EnhancedDbConfig) -> Dict[str, Any]:
        """Enhanced MySQL connection test with cloud provider support"""
        try:
            self.logger.info(f"Testing MySQL connection to {config.host}:{config.port}")

            # Network connectivity test
            network_test = self.test_network_connectivity(config.host, config.port, config.timeout_seconds)
            if not network_test["success"]:
                return {
                    "success": False,
                    "message": f"❌ Network connectivity failed: {network_test['message']}",
                    "error_type": "network_error"
                }

            # Build connection parameters
            conn_params = {
                'host': config.host,
                'port': config.port,
                'user': config.user,
                'password': config.password,
                'database': config.dbname,
                'connect_timeout': config.timeout_seconds,
                'charset': config.charset,
                'autocommit': True,
                'sql_mode': 'TRADITIONAL'
            }

            # SSL configuration for MySQL
            cloud_provider = self.detect_cloud_provider(config.host)
            if config.use_ssl or cloud_provider in ['aws', 'gcp', 'azure', 'planetscale']:
                ssl_context = ssl.create_default_context()
                if not config.ssl_mode or config.ssl_mode in ['prefer', 'require']:
                    ssl_context.check_hostname = False
                    ssl_context.verify_mode = ssl.CERT_NONE

                conn_params['ssl'] = ssl_context

                # Add SSL certificate paths if provided
                if config.ssl_ca_path:
                    ssl_context.load_verify_locations(config.ssl_ca_path)
                    ssl_context.verify_mode = ssl.CERT_REQUIRED

            # Attempt connection with retries
            last_error = None
            for attempt in range(config.max_retries):
                try:
                    self.logger.info(f"MySQL connection attempt {attempt + 1}/{config.max_retries}")

                    conn = pymysql.connect(**conn_params)
                    cursor = conn.cursor()

                    # Test queries
                    cursor.execute("""
                        SELECT 
                            VERSION() as version,
                            DATABASE() as database,
                            USER() as user,
                            NOW() as timestamp,
                            @@hostname as hostname,
                            @@port as port
                    """)

                    result = cursor.fetchone()
                    version, database, user, timestamp, hostname, port = result

                    # Get table count
                    cursor.execute("SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = %s;",
                                   (config.dbname,))
                    table_count = cursor.fetchone()[0]

                    # Get database size
                    cursor.execute("""
                        SELECT ROUND(SUM(data_length + index_length) / 1024 / 1024, 1) AS 'DB Size in MB'
                        FROM information_schema.tables 
                        WHERE table_schema = %s;
                    """, (config.dbname,))
                    db_size_mb = cursor.fetchone()[0] or 0

                    # Check SSL status
                    cursor.execute("SHOW STATUS LIKE 'Ssl_cipher';")
                    ssl_result = cursor.fetchone()
                    ssl_active = ssl_result and ssl_result[1] != ''

                    cursor.close()
                    conn.close()

                    success_message = f"""✅ MySQL Connection Successful!

📊 Database: {database}
👤 Connected as: {user}
🌐 Server: {hostname}:{port}
🔒 SSL Active: {ssl_active}
📅 Server Time: {timestamp.strftime('%Y-%m-%d %H:%M:%S')}
💾 Database Size: {db_size_mb} MB
📋 Tables: {table_count}
🔧 Version: {version}"""

                    if cloud_provider:
                        success_message += f"\n☁️ Cloud Provider: {cloud_provider.upper()}"

                    return {
                        "success": True,
                        "message": success_message,
                        "details": {
                            "database": database,
                            "user": user,
                            "hostname": hostname,
                            "port": port,
                            "ssl_active": ssl_active,
                            "table_count": table_count,
                            "version": version,
                            "database_size_mb": db_size_mb,
                            "cloud_provider": cloud_provider,
                            "network_latency_ms": network_test.get("latency_ms"),
                            "connection_test": "PASSED"
                        }
                    }

                except pymysql.Error as e:
                    last_error = e
                    error_code = e.args[0] if e.args else 0

                    if attempt < config.max_retries - 1:
                        self.logger.warning(f"MySQL attempt {attempt + 1} failed, retrying: {e}")
                        time.sleep(config.retry_delay)
                        continue

                    # Handle specific MySQL errors
                    if error_code == 1045:  # Access denied
                        return {
                            "success": False,
                            "message": f"❌ Access Denied\n\n🔐 Invalid credentials for user '{config.user}'\n💡 Check username and password",
                            "error_type": "access_denied"
                        }
                    elif error_code == 1049:  # Unknown database
                        return {
                            "success": False,
                            "message": f"❌ Database Not Found\n\n🗄️ Database '{config.dbname}' does not exist",
                            "error_type": "database_not_found"
                        }
                    elif error_code == 2003:  # Can't connect
                        return {
                            "success": False,
                            "message": f"❌ Connection Refused\n\n🚫 Cannot connect to MySQL server at {config.host}:{config.port}",
                            "error_type": "connection_refused"
                        }
                    else:
                        return {
                            "success": False,
                            "message": f"❌ MySQL Error [{error_code}]: {str(e)}",
                            "error_type": "mysql_error"
                        }

            return {
                "success": False,
                "message": f"❌ MySQL connection failed after {config.max_retries} attempts: {str(last_error)}",
                "error_type": "max_retries_exceeded"
            }

        except Exception as e:
            self.logger.error(f"Unexpected MySQL error: {e}", exc_info=True)
            return {
                "success": False,
                "message": f"❌ Unexpected Error: {str(e)}",
                "error_type": "unexpected_error"
            }

    def test_sqlite_connection(self, config: EnhancedDbConfig) -> Dict[str, Any]:
        """Enhanced SQLite connection test"""
        try:
            self.logger.info(f"Testing SQLite connection to '{config.dbname}'")

            db_path = config.dbname.strip()

            if not db_path:
                return {
                    "success": False,
                    "message": "❌ Database file path is required for SQLite",
                    "error_type": "validation_error"
                }

            # Handle different SQLite path formats
            if db_path == ":memory:":
                # In-memory database
                pass
            elif not os.path.isabs(db_path):
                # Relative path - make it absolute
                db_path = os.path.abspath(db_path)
                config.dbname = db_path

            # Check if file exists (not for :memory:)
            if db_path != ":memory:":
                if not os.path.exists(db_path):
                    db_dir = os.path.dirname(db_path)
                    if db_dir and not os.path.exists(db_dir):
                        return {
                            "success": False,
                            "message": f"❌ Directory Not Found\n\n📁 Directory '{db_dir}' does not exist",
                            "error_type": "directory_not_found"
                        }
                    else:
                        return {
                            "success": False,
                            "message": f"❌ Database File Not Found\n\n📄 SQLite file '{db_path}' does not exist",
                            "error_type": "file_not_found"
                        }

                # Check file permissions
                if not os.access(db_path, os.R_OK):
                    return {
                        "success": False,
                        "message": f"❌ Permission Denied\n\n🔒 No read permission for '{db_path}'",
                        "error_type": "permission_denied"
                    }

            # Test connection
            conn = sqlite3.connect(db_path, timeout=config.timeout_seconds)
            cursor = conn.cursor()

            # Test queries
            cursor.execute("SELECT sqlite_version();")
            version = cursor.fetchone()[0]

            cursor.execute("SELECT COUNT(*) FROM sqlite_master WHERE type='table';")
            table_count = cursor.fetchone()[0]

            cursor.execute("SELECT name FROM sqlite_master WHERE type='table' ORDER BY name LIMIT 10;")
            sample_tables = [row[0] for row in cursor.fetchall()]

            # Get database information
            file_size = "N/A"
            if db_path != ":memory:":
                file_size_bytes = os.path.getsize(db_path)
                if file_size_bytes < 1024:
                    file_size = f"{file_size_bytes} bytes"
                elif file_size_bytes < 1024 * 1024:
                    file_size = f"{file_size_bytes / 1024:.1f} KB"
                else:
                    file_size = f"{file_size_bytes / (1024 * 1024):.1f} MB"

            cursor.close()
            conn.close()

            success_message = f"""✅ SQLite Connection Successful!

📄 Database: {db_path}
📊 Tables: {table_count}
💾 File Size: {file_size}
📋 Sample Tables: {', '.join(sample_tables[:5]) if sample_tables else 'none'}
🔧 SQLite Version: {version}"""

            return {
                "success": True,
                "message": success_message,
                "details": {
                    "database_path": db_path,
                    "table_count": table_count,
                    "sample_tables": sample_tables,
                    "version": version,
                    "file_size": file_size,
                    "connection_test": "PASSED"
                }
            }

        except sqlite3.Error as e:
            error_msg = str(e).lower()

            if "database is locked" in error_msg:
                return {
                    "success": False,
                    "message": f"❌ Database Locked\n\n🔒 SQLite database is currently locked",
                    "error_type": "database_locked"
                }
            elif "permission denied" in error_msg:
                return {
                    "success": False,
                    "message": f"❌ Permission Denied\n\n🚫 No permission to access '{config.dbname}'",
                    "error_type": "permission_denied"
                }
            else:
                return {
                    "success": False,
                    "message": f"❌ SQLite Error: {str(e)}",
                    "error_type": "sqlite_error"
                }

        except Exception as e:
            self.logger.error(f"Unexpected SQLite error: {e}", exc_info=True)
            return {
                "success": False,
                "message": f"❌ Unexpected Error: {str(e)}",
                "error_type": "unexpected_error"
            }

    def test_connection(self, config: EnhancedDbConfig) -> Dict[str, Any]:
        """Test database connection with enhanced error handling and cloud support"""
        try:
            # Parse connection string if provided
            if config.connection_string:
                config = self.parse_connection_string(config.connection_string)

            db_type = config.db_type.lower()

            self.logger.info(f"Testing {db_type} connection to {config.host}:{config.port}")

            if db_type == "postgresql":
                return self.test_postgresql_connection(config)
            elif db_type in ["mysql", "mariadb"]:
                return self.test_mysql_connection(config)
            elif db_type == "sqlite":
                return self.test_sqlite_connection(config)
            else:
                return {
                    "success": False,
                    "message": f"❌ Unsupported database type: {db_type}",
                    "error_type": "unsupported_db_type"
                }

        except Exception as e:
            self.logger.error(f"Connection test error: {e}", exc_info=True)
            return {
                "success": False,
                "message": f"❌ Connection test failed: {str(e)}",
                "error_type": "test_error"
            }

    def build_connection_uri(self, config: EnhancedDbConfig) -> str:
        """Build enhanced SQLAlchemy connection URI with cloud provider optimizations"""
        try:
            # Parse connection string if provided
            if config.connection_string:
                return config.connection_string

            db_type = config.db_type.lower()

            # URL encode credentials
            encoded_user = urllib.parse.quote_plus(config.user) if config.user else ""
            encoded_password = urllib.parse.quote_plus(config.password) if config.password else ""
            encoded_dbname = urllib.parse.quote_plus(config.dbname)

            if db_type == "postgresql":
                uri = f"postgresql+psycopg2://{encoded_user}:{encoded_password}@{config.host}:{config.port}/{encoded_dbname}"

                # Add parameters
                params = []

                # SSL configuration
                ssl_config = self.get_optimized_ssl_config(config)
                if ssl_config.get('sslmode'):
                    params.append(f"sslmode={ssl_config['sslmode']}")

                # Additional parameters
                params.append(f"connect_timeout={config.timeout_seconds}")
                params.append(f"application_name={config.application_name}")

                if params:
                    uri += "?" + "&".join(params)

            elif db_type in ["mysql", "mariadb"]:
                uri = f"mysql+pymysql://{encoded_user}:{encoded_password}@{config.host}:{config.port}/{encoded_dbname}"

                # Add parameters
                params = [
                    f"charset={config.charset}",
                    f"connect_timeout={config.timeout_seconds}"
                ]

                # SSL for cloud providers
                cloud_provider = self.detect_cloud_provider(config.host)
                if config.use_ssl or cloud_provider:
                    params.append("ssl_disabled=false")

                uri += "?" + "&".join(params)

            elif db_type == "sqlite":
                if config.dbname == ":memory:":
                    uri = "sqlite:///:memory:"
                else:
                    # Ensure absolute path for SQLite
                    db_path = os.path.abspath(config.dbname) if not os.path.isabs(config.dbname) else config.dbname
                    uri = f"sqlite:///{db_path}"

            else:
                raise ValueError(f"Unsupported database type: {db_type}")

            return uri

        except Exception as e:
            self.logger.error(f"Failed to build connection URI: {e}")
            raise ValueError(f"Failed to build connection URI: {str(e)}")

# Enhanced configuration examples for different cloud providers
CLOUD_CONFIG_EXAMPLES = {
    "aws_rds_postgresql": {
        "host": "mydb.123456789012.us-east-1.rds.amazonaws.com",
        "port": 5432,
        "dbname": "postgres",
        "user": "admin",
        "password": "your_password",
        "db_type": "postgresql",
        "use_ssl": True,
        "ssl_mode": "require"
    },
    "aws_rds_mysql": {
        "host": "mydb.123456789012.us-east-1.rds.amazonaws.com",
        "port": 3306,
        "dbname": "mydatabase",
        "user": "admin",
        "password": "your_password",
        "db_type": "mysql",
        "use_ssl": True
    },
    "gcp_cloud_sql": {
        "host": "1.2.3.4",  # Cloud SQL public IP
        "port": 5432,
        "dbname": "postgres",
        "user": "postgres",
        "password": "your_password",
        "db_type": "postgresql",
        "use_ssl": True,
        "ssl_mode": "require"
    },
    "azure_database": {
        "host": "myserver.postgres.database.azure.com",
        "port": 5432,
        "dbname": "postgres",
        "user": "myadmin@myserver",
        "password": "your_password",
        "db_type": "postgresql",
        "use_ssl": True,
        "ssl_mode": "require"
    },
    "planetscale": {
        "host": "aws.connect.psdb.cloud",
        "port": 3306,
        "dbname": "your_database",
        "user": "your_username",
        "password": "your_password",
        "db_type": "mysql",
        "use_ssl": True
    },
    "supabase": {
        "host": "db.your-project.supabase.co",
        "port": 5432,
        "dbname": "postgres",
        "user": "postgres",
        "password": "your_password",
        "db_type": "postgresql",
        "use_ssl": True,
        "ssl_mode": "require"
    },
    "railway": {
        "host": "containers-us-west-1.railway.app",
        "port": 5432,
        "dbname": "railway",
        "user": "postgres",
        "password": "your_password",
        "db_type": "postgresql",
        "use_ssl": True
    },
    "digitalocean": {
        "host": "db-postgresql-nyc1-12345-do-user-123456-0.b.db.ondigitalocean.com",
        "port": 25060,
        "dbname": "defaultdb",
        "user": "doadmin",
        "password": "your_password",
        "db_type": "postgresql",
        "use_ssl": True,
        "ssl_mode": "require"
    }
}

def get_connection_examples() -> Dict[str, Any]:
    """Get examples for different types of database connections"""
    return {
        "local_postgresql": {
            "description": "Local PostgreSQL server",
            "config": {
                "host": "localhost",
                "port": 5432,
                "dbname": "mydatabase",
                "user": "postgres",
                "password": "password",
                "db_type": "postgresql",
                "use_ssl": False
            }
        },
        "local_mysql": {
            "description": "Local MySQL server",
            "config": {
                "host": "localhost",
                "port": 3306,
                "dbname": "mydatabase",
                "user": "root",
                "password": "password",
                "db_type": "mysql",
                "use_ssl": False
            }
        },
        "remote_server": {
            "description": "Remote database server (replace with actual IP)",
            "config": {
                "host": "192.168.1.100",
                "port": 5432,
                "dbname": "mydatabase",
                "user": "dbuser",
                "password": "password",
                "db_type": "postgresql",
                "use_ssl": True,
                "ssl_mode": "prefer"
            }
        },
        "cloud_providers": CLOUD_CONFIG_EXAMPLES
    }

# Connection string examples
CONNECTION_STRING_EXAMPLES = {
    "postgresql": [
        "postgresql://user:password@localhost:5432/mydatabase",
        "postgresql://user:password@192.168.1.100:5432/mydatabase?sslmode=require",
        "postgresql://user:password@mydb.aws.rds.amazonaws.com:5432/postgres?sslmode=require"
    ],
    "mysql": [
        "mysql://user:password@localhost:3306/mydatabase",
        "mysql://user:password@192.168.1.100:3306/mydatabase",
        "mysql://user:password@mydb.aws.rds.amazonaws.com:3306/mydatabase"
    ],
    "sqlite": [
        "sqlite:///path/to/database.db",
        "sqlite:///:memory:",
        "sqlite:///C:/databases/mydb.sqlite"
    ]
}