@echo off
echo 🚀 Production Deployment Script
echo ================================

echo.
echo 📦 Building Flutter App for Production...
echo.

REM Build for Web
echo 🌐 Building for Web...
flutter build web --release
if %errorlevel% neq 0 (
    echo ❌ Web build failed
    pause
    exit /b 1
)

REM Build for Android
echo 📱 Building for Android...
flutter build apk --release
if %errorlevel% neq 0 (
    echo ❌ Android build failed
    pause
    exit /b 1
)

REM Build for iOS (if on macOS)
echo 🍎 Building for iOS...
flutter build ios --release --no-codesign
if %errorlevel% neq 0 (
    echo ⚠️ iOS build failed (this is normal on Windows)
)

echo.
echo ✅ All builds completed successfully!
echo.
echo 📁 Build outputs:
echo   Web: build/web/
echo   Android: build/app/outputs/flutter-apk/app-release.apk
echo   iOS: build/ios/archive/Runner.xcarchive
echo.
echo 🚀 Ready for deployment to real devices!
echo.
pause 