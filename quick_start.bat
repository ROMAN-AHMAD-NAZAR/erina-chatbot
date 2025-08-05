@echo off
echo 🚀 Quick Start for Real Devices
echo ================================

echo.
echo 📋 Checking Prerequisites...
echo.

REM Check if Python is installed
python --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Python not found. Please install Python 3.9+
    pause
    exit /b 1
)

REM Check if Flutter is installed
flutter --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Flutter not found. Please install Flutter SDK
    pause
    exit /b 1
)

echo ✅ Prerequisites check passed
echo.

echo 🏥 Starting Backend...
echo.
start "Backend Server" cmd /k "cd backend_agent && python main.py"

echo ⏳ Waiting for backend to start...
timeout /t 5 /nobreak >nul

echo.
echo 🌐 Starting Flutter App...
echo.
start "Flutter App" cmd /k "flutter run -d chrome"

echo.
echo 🎯 Running Production Tests...
echo.
python test_production.py

echo.
echo 📱 For Mobile Devices:
echo    Android: flutter run -d android
echo    iOS: flutter run -d ios
echo.
echo 🚀 For Production Build:
echo    Run: deploy_production.bat
echo.
echo ✅ Quick start completed!
echo.
pause 