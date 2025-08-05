# Final Enhanced FastAPI main.py (v5.5.0 - Corrected Agent Invocation)
# This is the full, unabridged code with all features and a corrected agent prompting strategy
# for intelligent and concise database query responses.

import uvicorn
import json
import asyncio
import traceback
import logging
import datetime
import os
import socket
import re
import ast
from contextlib import asynccontextmanager
from fastapi import FastAPI, WebSocket, WebSocketDisconnect, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, ValidationError
from typing import Optional, Dict, Any, List

# --- Project Imports ---
try:
    from database_agent import EnhancedDatabaseConnectionManager
except ImportError:
    # Fallback for environments without the custom manager
    from database_connection_manager import BasicDatabaseConnectionManager as EnhancedDatabaseConnectionManager
    logging.warning("Using basic database connection manager as fallback")

from config import (
    AIConfig, OPENAI_API_KEY, GROQ_API_KEY, TAVILY_API_KEY,
    validate_configuration, get_config_summary
)

# --- LangChain and AI Imports ---
from langchain_openai import ChatOpenAI
from langchain_groq import ChatGroq
from langchain_community.utilities import SQLDatabase
from langchain_community.agent_toolkits import create_sql_agent

# --- Configure Enhanced Logging ---
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s [%(levelname)s] %(name)s: %(message)s',
    handlers=[
        logging.StreamHandler(),
        logging.FileHandler('enhanced_backend.log', mode='a')
    ]
)
logger = logging.getLogger(__name__)


# ### --- AGENT PROMPT ENGINEERING (v3 - ROBUST DATES & TABLE LISTING) --- ###
# This is the core instruction set for the SQL agent. By providing this as a 'prefix',
# we embed the instructions into the agent's core logic, rather than mixing it with the user's question.
# This prevents the agent from getting confused and ensures it proceeds to a final answer.
AGENT_SYSTEM_PROMPT = """
You are an expert SQL data analyst agent. Your primary goal is to help users by answering their questions about a database.

Follow these rules STRICTLY:
1.  **Analyze the Question:** Understand the user's question and identify the necessary tables and columns. You can use the `sql_db_schema` tool to investigate the database schema.
2.  **Construct the Query:** Write a syntactically correct SQL query to retrieve the requested information.
3.  **Execute and Format:** Execute the query and get the results.
4.  **Markdown Table Output:** For ALL questions that return data (e.g., SELECT queries), you MUST format your ENTIRE final answer as a single, clean Markdown table.
5.  **Table Listing Requests:** When asked to list tables, show schema, or display database structure, ALWAYS return a markdown table with columns "Table Name" and "Description". For example:
   | Table Name | Description |
   |------------|-------------|
   | users | User account information |
   | products | Product catalog data |
6.  **Concise and Direct:** DO NOT add any conversational text, commentary, analysis, or explanations before or after the Markdown table. Your final output in response to a data query must ONLY be the table itself.
7.  **Handle Non-Data Queries:** If the user asks a question that doesn't require querying data (e.g., "hello"), provide a brief, helpful text response.
8.  **Database Connection Info:** You have access to the database connection details. If users ask about the database connection (e.g., "what is my database name", "to which database you are connected"), provide the connection information in a helpful format.
9.  **Date/Time Query Handling:** When users ask for data from specific time periods (e.g., "last 2 years", "past 3 years", "data from 5 years ago"), interpret these correctly:
    - "2 years" means exactly 2 years from now back to 2 years ago
    - "3 years" means exactly 3 years from now back to 3 years ago  
    - "5 years" means exactly 5 years from now back to 5 years ago
    - Use CURRENT_DATE - INTERVAL 'X years' for the start date
    - Use CURRENT_DATE for the end date
    - Example: For "last 2 years" use: WHERE date_column >= CURRENT_DATE - INTERVAL '2 years' AND date_column <= CURRENT_DATE
    - CRITICAL: Do NOT subtract 1 from the year count. If user asks for "2 years", use INTERVAL '2 years', NOT INTERVAL '1 year'
    - CRITICAL: Do NOT use "ago" in the query. Use "CURRENT_DATE - INTERVAL 'X years'" format
    - Examples:
      * User asks "data from last 2 years" → WHERE date_column >= CURRENT_DATE - INTERVAL '2 years'
      * User asks "data from past 3 years" → WHERE date_column >= CURRENT_DATE - INTERVAL '3 years'  
      * User asks "data from 5 years ago" → WHERE date_column >= CURRENT_DATE - INTERVAL '5 years'
"""


# --- Enhanced Pydantic Models for API ---
class EnhancedDbConfig(BaseModel):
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
    class Config:
        populate_by_name = True
        extra = "ignore"

class QueryRequest(BaseModel):
    question: str
    db_config: EnhancedDbConfig
    conversation_id: Optional[str] = "default"

class ChatMessage(BaseModel):
    message: str
    mode: str = "general"
    db_config: Optional[EnhancedDbConfig] = None
    conversation_id: Optional[str] = "default"

class NetworkTestRequest(BaseModel):
    host: str
    port: int
    timeout: int = 10

class ConnectionInfoResponse(BaseModel):
    isConnected: bool
    message: str
    platform: str
    baseUrl: Optional[str] = None
    wsUrl: Optional[str] = None
    config_summary: Optional[Dict[str, Any]] = None

# --- Enhanced LLM Management ---
class LLMManager:
    def __init__(self):
        self.current_llm = None
        self.provider = None
        self.initialize_llm()

    def initialize_llm(self):
        if GROQ_API_KEY and GROQ_API_KEY != "your-groq-key-here" and len(GROQ_API_KEY) > 10:
            try:
                self.current_llm = ChatGroq(model=AIConfig.GROQ_MODEL, temperature=AIConfig.GROQ_TEMPERATURE, api_key=GROQ_API_KEY, timeout=AIConfig.GROQ_TIMEOUT, max_retries=2)
                test_response = self.current_llm.invoke([("user", "Say 'OK' if you can respond")])
                if "OK" in test_response.content or "ok" in test_response.content:
                    self.provider = "groq"; logger.info(f"✅ Using Groq LLM: {AIConfig.GROQ_MODEL}"); return
            except Exception as e: logger.warning(f"⚠️ Groq initialization/test failed: {e}")
        if OPENAI_API_KEY and OPENAI_API_KEY != "your-openai-key-here" and OPENAI_API_KEY.startswith("sk-"):
            try:
                self.current_llm = ChatOpenAI(model=AIConfig.OPENAI_MODEL, temperature=AIConfig.OPENAI_TEMPERATURE, api_key=OPENAI_API_KEY, timeout=AIConfig.OPENAI_TIMEOUT, max_retries=2)
                test_response = self.current_llm.invoke([("user", "Say 'OK' if you can respond")])
                if "OK" in test_response.content or "ok" in test_content.content:
                    self.provider = "openai"; logger.info(f"✅ Using OpenAI LLM: {AIConfig.OPENAI_MODEL}"); return
            except Exception as e:
                logger.error(f"❌ OpenAI initialization/test failed: {e}")
                if "401" in str(e): logger.error("🔑 Invalid API key.")
                elif "insufficient_quota" in str(e): logger.error("💳 Insufficient quota.")
        self.current_llm = None; self.provider = None; logger.error("❌ No working AI provider available!")

    def get_llm(self):
        if self.current_llm is None: self.initialize_llm()
        if self.current_llm is None: raise HTTPException(status_code=503, detail="No AI provider is available.")
        return self.current_llm

    def is_available(self):
        if self.current_llm is None: return False
        try: self.current_llm.invoke([("user", "Test")]); return True
        except Exception: return False

    def get_status(self):
        return {"provider": self.provider, "available": self.current_llm is not None, "model": AIConfig.GROQ_MODEL if self.provider == "groq" else AIConfig.OPENAI_MODEL}

# --- Enhanced Database Connection Manager (Complete) ---
class EnhancedConnectionManager:
    def __init__(self):
        try:
            self.manager = EnhancedDatabaseConnectionManager()
            logger.info("✅ Using EnhancedDatabaseConnectionManager")
        except Exception as e:
            logger.error(f"Failed to initialize enhanced manager: {e}")
            self.manager = None

    def test_connection(self, config: EnhancedDbConfig) -> Dict[str, Any]:
        try:
            if self.manager: return self.manager.test_connection(config)
            return self._basic_connection_test(config)
        except Exception as e:
            return {"success": False, "message": f"Connection test error: {str(e)}", "details": {"error_type": type(e).__name__}}

    def _basic_connection_test(self, config: EnhancedDbConfig) -> Dict[str, Any]:
        try:
            if config.db_type.lower() == "sqlite":
                import sqlite3
                conn = sqlite3.connect(config.dbname); conn.close()
                return {"success": True, "message": "SQLite connection successful"}
            elif config.db_type.lower() in ["postgresql", "postgres"]:
                import psycopg2
                conn = psycopg2.connect(host=config.host, port=config.port, database=config.dbname, user=config.user, password=config.password, connect_timeout=config.timeout_seconds)
                conn.close()
                return {"success": True, "message": "PostgreSQL connection successful"}
            elif config.db_type.lower() in ["mysql", "mariadb"]:
                import pymysql
                conn = pymysql.connect(host=config.host, port=config.port, database=config.dbname, user=config.user, password=config.password, connect_timeout=config.timeout_seconds)
                conn.close()
                return {"success": True, "message": "MySQL connection successful"}
            else:
                return {"success": False, "message": f"Unsupported database type: {config.db_type}"}
        except Exception as e:
            return {"success": False, "message": f"Connection failed: {str(e)}", "details": {"error_type": type(e).__name__}}

    def build_connection_uri(self, config: EnhancedDbConfig) -> str:
        if config.connection_string: return config.connection_string
        if config.db_type.lower() == "sqlite": return f"sqlite:///{config.dbname}"
        if config.db_type.lower() in ["postgresql", "postgres"]:
            uri = f"postgresql://{config.user}:{config.password}@{config.host}:{config.port}/{config.dbname}"
            if config.use_ssl: uri += f"?sslmode={config.ssl_mode}"
            return uri
        if config.db_type.lower() in ["mysql", "mariadb"]:
            uri = f"mysql+pymysql://{config.user}:{config.password}@{config.host}:{config.port}/{config.dbname}"
            if config.use_ssl: uri += "?ssl=true"
            return uri
        raise ValueError(f"Unsupported database type: {config.db_type}")

# --- Global Instances ---
llm_manager = LLMManager()
connection_manager = EnhancedConnectionManager()

# --- Database Agent Creation (CORRECTED) ---
def create_db_agent(config: EnhancedDbConfig):
    try:
        db_uri = connection_manager.build_connection_uri(config)
        llm = llm_manager.get_llm()

        connect_args = {}
        if config.db_type.lower() in ["postgresql", "postgres"]:
            connect_args["connect_timeout"] = config.timeout_seconds
            if config.use_ssl: connect_args["sslmode"] = config.ssl_mode

        db_kwargs = {"sample_rows_in_table_info": 3}
        db = SQLDatabase.from_uri(db_uri, engine_args={"connect_args": connect_args}, **db_kwargs) if connect_args else SQLDatabase.from_uri(db_uri, **db_kwargs)

        # Create enhanced system prompt with database connection information
        db_connection_info = f"""
Database Connection Information:
- Database Type: {config.db_type}
- Host: {config.host}
- Port: {config.port}
- Database Name: {config.dbname}
- Username: {config.user}
- SSL Enabled: {config.use_ssl}
- SSL Mode: {config.ssl_mode}
- Timeout: {config.timeout_seconds} seconds
- Cloud Provider: {config.cloud_provider or 'None'}
- Application Name: {config.application_name}

{AGENT_SYSTEM_PROMPT}
"""

        # CORRECTED: Inject the enhanced system prompt into the agent's prefix.
        # This gives the agent its core instructions and database connection info without interfering with the user input.
        agent_executor = create_sql_agent(
            llm=llm,
            db=db,
            agent_type="openai-tools",
            verbose=True,
            handle_parsing_errors=True,
            max_iterations=AIConfig.AGENT_MAX_ITERATIONS,
            max_execution_time=AIConfig.AGENT_MAX_EXECUTION_TIME,
            early_stopping_method="generate",
            prefix=db_connection_info  # <-- ENHANCED WITH DB CONNECTION INFO
        )

        logger.info("✅ SQL Agent created successfully with embedded instructions and database connection info!")
        return agent_executor
    except Exception as e:
        logger.error(f"❌ Failed to create database agent: {e}", exc_info=True)
        raise

# --- Enhanced Utility Functions ---
def get_local_ip():
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("8.8.8.8", 80)); ip = s.getsockname()[0]; s.close(); return ip
    except Exception: return "127.0.0.1"

# --- Universal Parser for Charts and Tables ---
def _parse_agent_response(response_text: str, original_question: str = "") -> Dict[str, Any]:
    logger.info(f"🔍 Parsing response for UI components: {response_text[:300]}...")
    chart_keywords = ['chart', 'graph', 'plot', 'visualize', 'trend', 'analysis']
    table_listing_keywords = ['table', 'schema', 'list', 'show', 'tables']
    
    is_chart_request = any(keyword in original_question.lower() for keyword in chart_keywords)
    is_table_listing_request = any(keyword in original_question.lower() for keyword in table_listing_keywords)
    
    md_table_pattern = r'\|(.+?)\|\s*\n\|[-|:\s]+\|\s*\n((?:\|.+?\|\s*\n)+)'
    md_match = re.search(md_table_pattern, response_text, re.DOTALL)
    if md_match:
        logger.info("📋 Found Markdown table format.")
        header_line, body_lines = md_match.group(1).strip(), md_match.group(2).strip().split('\n')
        headers = [h.strip() for h in header_line.split('|') if h.strip()]
        rows = [[cell.strip() for cell in line.strip().strip('|').split('|')] for line in body_lines if line.strip()]
        if headers and rows:
            # Determine appropriate message based on request type
            if is_table_listing_request:
                message_text = "Here are the tables in the database:"
            else:
                message_text = response_text.split(md_match.group(0))[0].strip() or "Here are the results:"
                # If the only thing in the response is the table, the message will be empty.
                # Our prompt now encourages this, so we provide a default message.
                if not message_text.strip():
                    message_text = "Query executed successfully. Here is the data:"

            if is_chart_request:
                logger.info("📊 Chart requested. Attempting to generate chart component.")
                chart_response = _create_chart_component(headers, rows, message_text, original_question)
                if chart_response:
                    return chart_response
                else:
                    logger.warning("⚠️ Chart generation failed, falling back to table display.")
            return {"message": message_text, "uiComponent": {"component_type": "table", "headers": headers, "rows": rows}}
    logger.info("📝 No structured data found, returning plain text.")
    return {"message": response_text.strip()}

def _create_chart_component(headers: List[str], rows: List[List[str]], message: str, original_question: str) -> Optional[Dict[str, Any]]:
    try:
        if len(headers) < 2 or len(rows) == 0:
            logger.warning("Not enough columns/rows for a chart.")
            return None

        chart_data = []
        for row in rows:
            try:
                category_label = str(row[0])
                value_for_display = str(row[1])
                final_display_label = f"{category_label}: {value_for_display}"

                value_for_calc_str = value_for_display.replace(',', '').replace('$', '').replace('€', '').replace('£', '').replace('%', '').strip()
                if value_for_calc_str.upper().endswith(('B', 'M', 'K')):
                    value_for_calc_str = value_for_calc_str[:-1]
                value_for_calc = float(value_for_calc_str)

                chart_data.append({"label": final_display_label, "value": value_for_calc})
            except (ValueError, IndexError):
                logger.warning(f"Skipping row for chart data due to parsing error: {row}")
                continue

        if chart_data:
            logger.info(f"✅ Data is suitable for a chart with {len(chart_data)} points.")
            chart_type = _determine_chart_type(headers, rows, original_question)
            return {
                "message": message,
                "uiComponent": {
                    "component_type": "chart",
                    "chart_type": chart_type,
                    "title": f"Analysis: {headers[0]} vs {headers[1]}",
                    "data": chart_data
                }
            }
    except Exception as e:
        logger.error(f"❌ Error creating chart component: {e}", exc_info=True)
    return None

def _determine_chart_type(headers: List[str], rows: List[List[str]], original_question: str) -> str:
    question_lower = original_question.lower()
    if "bar chart" in question_lower or "bar graph" in question_lower: return "bar"
    if "line chart" in question_lower or "line graph" in question_lower: return "line"
    if "pie chart" in question_lower: return "pie"

    if len(rows) > 0:
        time_keywords = ['date', 'time', 'year', 'month', 'day', 'week']
        if any(keyword in headers[0].lower() for keyword in time_keywords): return "line"
        if len(rows) <= 8 and not str(rows[0][0]).replace('.', '', 1).isdigit(): return "pie"

    return "bar"

def validate_db_config(config_data: dict) -> EnhancedDbConfig:
    try: return EnhancedDbConfig(**config_data)
    except ValidationError as e: raise HTTPException(status_code=400, detail=f"Invalid database configuration: {e}")

# --- FastAPI App Initialization ---
@asynccontextmanager
async def lifespan(app: FastAPI):
    logger.info("🚀 Starting Enhanced AI Database Agent Backend...")
    validate_configuration()
    llm_manager.get_status()
    yield
    logger.info("👋 Shutting down Enhanced AI Database Agent Backend...")

app = FastAPI(title="Enhanced AI Database Agent Backend", version="5.7.0", description="Backend with robust date handling and table listing for intelligent and concise responses.", lifespan=lifespan)
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_credentials=True, allow_methods=["*"], allow_headers=["*"])

# --- Enhanced API Endpoints (Complete) ---
@app.get("/", summary="Root endpoint", include_in_schema=False)
async def root(): return {"status": "running", "message": "Backend is running!", "version": "5.7.0"}

@app.get("/health", summary="Enhanced health check")
async def health_check(): return {"status": "healthy", "timestamp": datetime.datetime.now().isoformat(), "ai_provider": llm_manager.get_status(), "configuration": get_config_summary(), "local_ip": get_local_ip()}

@app.get("/connection-info", summary="Get connection information for frontend")
async def get_connection_info():
    local_ip = get_local_ip()
    config_summary = get_config_summary()
    llm_status = llm_manager.get_status()
    is_connected = llm_status["available"] and len(config_summary["database_drivers"]) > 0
    return ConnectionInfoResponse(isConnected=is_connected, message="Backend connected" if is_connected else "Backend incomplete", platform="Enhanced Backend", baseUrl=f"http://{local_ip}:8000", wsUrl=f"ws://{local_ip}:8000/ws", config_summary={"ai_provider": llm_status, "database_drivers": config_summary["database_drivers"]}).dict()

@app.post("/test-db-connection", summary="Test database connection")
async def test_db_connection(config: EnhancedDbConfig):
    result = connection_manager.test_connection(config)
    if result["success"]: logger.info(f"✅ Connection test successful for {config.db_type}")
    else: logger.warning(f"❌ Connection test failed for {config.db_type}: {result.get('message')}")
    return result

@app.post("/query-database", summary="Query database with AI agent (CORRECTED)")
async def query_database(request: QueryRequest):
    try:
        if not llm_manager.is_available():
            raise HTTPException(status_code=503, detail="AI provider not available.")

        # The agent is now created with the correct instructions baked in.
        agent = create_db_agent(request.db_config)

        logger.info(f"🤖 Executing guided DB query: {request.question[:100]}...")

        # CORRECTED: The input is now just the user's question. No more manual prompt construction.
        # This allows the agent to use its internal reasoning process correctly.
        result = await asyncio.to_thread(
            agent.invoke,
            {"input": request.question}
        )

        answer = result.get("output", "No response generated.")
        parsed_response = _parse_agent_response(answer, request.question)

        return {**parsed_response, "success": True, "provider": llm_manager.provider}

    except Exception as e:
        logger.error(f"❌ Query processing error: {e}", exc_info=True)
        return {"message": f"Error processing query: {str(e)}", "success": False, "error": str(e)}

@app.post("/chat", summary="Enhanced chat endpoint with intelligent chart handling")
async def chat_endpoint(request: dict):
    try:
        user_message = request.get('message', '').strip()
        mode = request.get('mode', 'general')
        db_config_data = request.get('db_config')

        if not user_message:
            return {"message": "", "mode": "general", "success": True, "skip_display": True}

        if not llm_manager.is_available():
            return {"message": "AI service is currently unavailable.", "mode": "error", "error": True}

        if mode == 'database':
            if not db_config_data: raise HTTPException(status_code=400, detail="Database mode requires 'db_config'.")
            db_config = validate_db_config(db_config_data)
            return await query_database(QueryRequest(question=user_message, db_config=db_config))

        llm = llm_manager.get_llm()
        system_prompt = (
            "You are an expert data analyst and visualization assistant. Your goal is to answer questions and generate data for charts. Follow these rules STRICTLY:\n"
            "1. **Chart Data Formatting:** When asked to generate data for any chart (bar, line, pie), you MUST format your response as a simple, two-column Markdown table: | Category | Value |. DO NOT include any other text, notes, or interpretation.\n"
            "2. **Pie Chart Logic:** A pie chart shows parts of a whole at a SINGLE point in time. If a user asks for a pie chart over a time range (e.g., 'over the last 5 years'), you MUST intelligently simplify the request. Use the data for the MOST RECENT time period only.\n"
            "3. **Date/Time Handling:** When users ask for data from specific time periods (e.g., 'last 2 years', 'past 3 years', 'data from 5 years ago'), interpret these correctly:\n"
            "   - '2 years' means exactly 2 years from now back to 2 years ago\n"
            "   - '3 years' means exactly 3 years from now back to 3 years ago\n"
            "   - '5 years' means exactly 5 years from now back to 5 years ago\n"
            "   - Do NOT subtract 1 from the year count. If user asks for '2 years', use 2, NOT 1\n"
            "4. **Standard Answers:** For non-data questions, answer concisely."
        )
        ai_response = await llm.ainvoke([("system", system_prompt), ("user", user_message)])
        response_content = ai_response.content.strip()

        parsed_response = _parse_agent_response(response_content, original_question=user_message)

        final_response = {
            "mode": "general",
            "success": True,
            "provider": llm_manager.provider
        }
        final_response.update(parsed_response)

        return final_response

    except Exception as e:
        logger.error(f"❌ Chat error: {e}", exc_info=True)
        return {"message": f"An error occurred: {str(e)}", "mode": "error", "error": True}

@app.websocket("/ws")
async def websocket_endpoint(websocket: WebSocket):
    await websocket.accept()
    logger.info("🔌 WebSocket connection established")
    try:
        while True:
            data = await websocket.receive_text()
            message_data = json.loads(data)
            chat_request = {
                'message': message_data.get('message', ''),
                'mode': message_data.get('mode', 'general'),
                'db_config': message_data.get('db_config'),
                'conversation_id': message_data.get('conversation_id', 'default')
            }
            logger.info(f"📨 Processing WebSocket message: {chat_request.get('message', '')[:100]}...")
            response = await chat_endpoint(chat_request)
            await websocket.send_text(json.dumps(response))
    except WebSocketDisconnect:
        logger.info("🔌 WebSocket connection closed")
    except Exception as e:
        logger.error(f"❌ WebSocket error: {e}")
        try:
            await websocket.send_text(json.dumps({"message": f"Error: {e}", "mode": "error", "error": True}))
        except:
            pass

# --- Health, Debug, and Utility Endpoints ---
@app.post("/debug-query", summary="Debug database query execution")
async def debug_query(request: QueryRequest):
    try:
        connection_test = connection_manager.test_connection(request.db_config)
        if not connection_test["success"]: return {"error": f"Connection failed: {connection_test['message']}"}
        agent = create_db_agent(request.db_config)
        result = await asyncio.to_thread(agent.invoke, {"input": request.question})
        return {"success": True, "raw_output": result.get("output"), "intermediate_steps": [str(s) for s in result.get("intermediate_steps", [])], "parsed_response": _parse_agent_response(result.get("output", ""), request.question)}
    except Exception as e:
        return {"success": False, "error": str(e), "traceback": traceback.format_exc()}

@app.post("/test-network-connectivity", summary="Test network connectivity")
async def test_network_connectivity_endpoint(request: NetworkTestRequest):
    try:
        sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM); sock.settimeout(request.timeout)
        result = sock.connect_ex((request.host, request.port)); sock.close()
        if result == 0: return {"success": True, "message": f"Successfully connected to {request.host}:{request.port}"}
        else: return {"success": False, "message": f"Cannot connect to {request.host}:{request.port}"}
    except Exception as e: return {"success": False, "message": f"Network test failed: {str(e)}"}

@app.get("/api-status", summary="Get API key status")
async def get_api_status():
    return {"groq_configured": bool(GROQ_API_KEY and GROQ_API_KEY != "your-groq-key-here"), "openai_configured": bool(OPENAI_API_KEY and OPENAI_API_KEY != "your-openai-key-here"), "current_provider": llm_manager.provider, "llm_available": llm_manager.get_status()["available"]}

@app.post("/get-db-connection-info", summary="Get database connection information")
async def get_db_connection_info(request: dict):
    try:
        db_config_data = request.get('db_config')
        if not db_config_data:
            return {"error": "Database configuration not provided"}

        db_config = validate_db_config(db_config_data)

        # Create user-friendly connection information
        connection_info = {
            "database_type": db_config.db_type,
            "host": db_config.host,
            "port": db_config.port,
            "database_name": db_config.dbname,
            "username": db_config.user,
            "ssl_enabled": db_config.use_ssl,
            "ssl_mode": db_config.ssl_mode,
            "timeout_seconds": db_config.timeout_seconds,
            "cloud_provider": db_config.cloud_provider,
            "application_name": db_config.application_name,
            "connection_string": f"{db_config.db_type}://{db_config.user}:***@{db_config.host}:{db_config.port}/{db_config.dbname}",
            "user_friendly_summary": f"Connected to {db_config.db_type} database '{db_config.dbname}' on {db_config.host}:{db_config.port} as user '{db_config.user}'"
        }

        return {
            "success": True,
            "connection_info": connection_info,
            "message": connection_info["user_friendly_summary"]
        }
    except Exception as e:
        logger.error(f"❌ Error getting database connection info: {e}")
        return {"error": f"Failed to get connection info: {str(e)}"}

@app.post("/test-date-query", summary="Test date query handling")
async def test_date_query(request: dict):
    """Test endpoint to verify date query handling is working correctly"""
    try:
        user_message = request.get('message', '').strip()
        db_config_data = request.get('db_config')

        if not user_message or not db_config_data:
            return {"success": False, "message": "Both message and db_config are required"}

        db_config = validate_db_config(db_config_data)
        agent = create_db_agent(db_config)

        # Test the query
        result = await asyncio.to_thread(
            agent.invoke,
            {"input": user_message}
        )

        answer = result.get("output", "No response generated.")

        return {
            "success": True,
            "original_question": user_message,
            "ai_response": answer,
            "intermediate_steps": [str(s) for s in result.get("intermediate_steps", [])]
        }

    except Exception as e:
        logger.error(f"❌ Test date query error: {e}", exc_info=True)
        return {"success": False, "message": f"Error: {str(e)}"}

# --- Main Entry Point ---
if __name__ == "__main__":
    print("\n" + "="*60); print("🚀 Enhanced AI Database Agent Backend (v5.7.0)"); print("="*60)
    print(f"Local IP: {get_local_ip()}"); print(f"Server URL: http://{get_local_ip()}:8000")
    print(f"Health Check: http://{get_local_ip()}:8000/health"); print(f"WebSocket: ws://{get_local_ip()}:8000/ws")
    print("="*60 + "\n")
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True, log_level="info")