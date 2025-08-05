# AI Chatbot with LLM Integration

This Flutter app features a true AI chatbot powered by OpenAI's GPT-4, capable of both general conversation and database queries.

## Features

- 🤖 **True AI Chatbot**: Powered by OpenAI GPT-4 for intelligent, dynamic responses
- 💬 **General Chat Mode**: Works like ChatGPT for any conversation
- 🗄️ **Database Mode**: AI-powered database queries and analysis
- 🌐 **Multi-Platform**: Works on web, mobile, and desktop
- 🔄 **Real-time Communication**: WebSocket and HTTP endpoints
- 🎨 **Dark Mode**: Full theme support

## 🚀 Quick Start Guide

### 1. Install Dependencies

```bash
# Install Python dependencies
cd backend_agent
pip install -r requirements.txt

# Install Flutter dependencies
flutter pub get
```

### 2. Configure API Keys (Optional)

The backend is pre-configured with API keys, but you can override them:

```bash
export OPENAI_API_KEY="your-openai-api-key"
export GROQ_API_KEY="your-groq-api-key"
export TAVILY_API_KEY="your-tavily-api-key"
```

### 3. Start the Application

**Option A: Quick Start (Recommended)**
```bash
# Start backend and frontend together
./quick_start.bat
```

**Option B: Manual Start**
```bash
# Start backend
cd backend_agent
python main.py

# In another terminal, start Flutter app
flutter run -d chrome
```

### 4. Test the Application

**For Tables:**
```
Show me all employees
Display all departments
List all users
```

**For Charts:**
```
Give me a chart of tesla 5 years revenue
Show me a bar chart of employee salaries
Create a pie chart of department distribution
```

## 📱 Multi-Platform Support

```bash
# Web
flutter run -d chrome

# Android
flutter run -d android

# iOS
flutter run -d ios

# Desktop
flutter run -d windows
```

## How It Works

### General Chat Mode
- Uses OpenAI GPT-4 for intelligent responses
- Handles any type of conversation
- Provides contextual and helpful answers
- No predefined responses - truly dynamic

### Database Mode
- Connects to your database (PostgreSQL, MySQL, SQLite)
- Uses AI to understand natural language queries
- Generates SQL queries automatically
- Provides insights and analysis

### Architecture
```
Flutter App (Frontend)
    ↓
Python Backend (Backend)
    ↓
OpenAI GPT-4 (LLM)
```

## API Endpoints

- `GET /health` - Health check
- `POST /chat` - HTTP chat endpoint
- `WS /ws` - WebSocket chat endpoint
- `POST /query-database` - Database queries
- `POST /test-db-connection` - Test database connections

## Configuration

### Backend Configuration
- **Model**: GPT-4 Turbo
- **Temperature**: 0.7 (general chat), 0 (database queries)
- **Timeout**: 60 seconds
- **Port**: 8000

### Supported Databases
- PostgreSQL
- MySQL
- SQLite

## Troubleshooting

### Common Issues

1. **"Unable to connect to AI backend"**
   - Ensure the Python backend is running on port 8000
   - Check if the API keys are configured correctly

2. **"Database connection failed"**
   - Verify your database credentials
   - Check if the database server is running
   - Ensure the database exists and is accessible

3. **"WebSocket connection failed"**
   - The app will automatically fall back to HTTP
   - Check your network connection
   - Ensure CORS is properly configured

### Debug Mode

To see detailed logs:

```bash
# Backend logs
cd backend_agent
python -m uvicorn main:app --host 0.0.0.0 --port 8000 --reload --log-level debug

# Flutter logs
flutter run --verbose
```

## Development

### Adding New Features

1. **New Chat Modes**: Add new modes in `backend_agent/main.py`
2. **UI Components**: Modify Flutter widgets in `lib/screens/`
3. **Database Support**: Add new database types in `backend_agent/main.py`

### Testing

```bash
# Test backend
curl -X POST http://localhost:8000/chat \
  -H "Content-Type: application/json" \
  -d '{"message": "Hello", "mode": "general"}'

# Test database connection
curl -X POST http://localhost:8000/test-db-connection \
  -H "Content-Type: application/json" \
  -d '{"host": "localhost", "port": 5432, "dbname": "test", "user": "user", "password": "pass", "db_type": "postgresql"}'
```

## 🚀 Production Deployment

### Build for Production

```bash
# Build all platforms
./deploy_production.bat

# Or build individually
flutter build web --release
flutter build apk --release
flutter build ios --release
```

### Docker Deployment

```bash
# Build and run with Docker
docker-compose up -d
```

### Environment Variables

For production, set these environment variables:

```bash
export OPENAI_API_KEY="your-production-key"
export GROQ_API_KEY="your-production-key"
export DATABASE_URL="your-production-database"
```

## 🔧 Troubleshooting

### Common Issues

1. **Backend Connection Failed**
   - Ensure backend is running on port 8000
   - Check firewall settings
   - Verify API keys are configured

2. **Flutter Build Errors**
   - Run `flutter clean && flutter pub get`
   - Check Flutter version: `flutter --version`
   - Update dependencies: `flutter pub upgrade`

3. **Database Connection Issues**
   - Verify database credentials
   - Check if database server is running
   - Ensure database exists and is accessible

### Debug Commands

```bash
# Check backend health
curl http://localhost:8000/health

# Test database connection
curl -X POST http://localhost:8000/test-db-connection \
  -H "Content-Type: application/json" \
  -d '{"host": "localhost", "port": 5432, "dbname": "test", "user": "user", "password": "pass", "db_type": "postgresql"}'

# Flutter doctor
flutter doctor
```

## 📊 Features Overview

### ✅ Implemented Features
- 🤖 **True AI Chatbot**: Powered by OpenAI GPT-4
- 💬 **General Chat Mode**: Works like ChatGPT
- 🗄️ **Database Mode**: AI-powered database queries
- 📊 **Beautiful Tables**: Responsive with alternating colors
- 📈 **Interactive Charts**: Bar, pie, line, and area charts
- 🌐 **Multi-Platform**: Web, mobile, and desktop
- 🔄 **Real-time Communication**: WebSocket and HTTP
- 🎨 **Dark Mode**: Full theme support
- 📱 **Mobile Optimized**: Responsive design

### 🎯 Chart Keywords Supported
- `chart`, `graph`, `plot`, `visualization`
- `bar chart`, `line chart`, `pie chart`, `area chart`
- `give me chart`, `show chart`, `create chart`
- `trend`, `analysis`, `graphical`

## License

This project is open source and available under the MIT License.
# erina-chatbot
