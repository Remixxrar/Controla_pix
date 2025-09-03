@echo off
echo Limpando build anterior...
flutter clean

echo Pegando dependencias...
flutter pub get

echo Construindo APK release...
flutter build apk --release

if %ERRORLEVEL% neq 0 (
  echo Erro na compilacao.
  pause
  exit /b %ERRORLEVEL%
)

echo APK gerado em: build\app\outputs\flutter-apk\app-release.apk
pause
