#!/bin/bash

# Render startup script for Erina AI Backend
echo "🚀 Starting Erina AI Backend on Render..."

# Set environment variables for production
export ENVIRONMENT=production
export SERVER_HOST=0.0.0.0
export SERVER_PORT=${PORT:-8000}

# Start the FastAPI server
echo "🔧 Starting FastAPI server on port $PORT..."
uvicorn main:app --host 0.0.0.0 --port $PORT --workers 1
