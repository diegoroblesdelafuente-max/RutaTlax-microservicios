@echo off
chcp 65001 >nul
echo Apagando microservicios de RutaTlax...
for %%p in (8080 8081 8082 8001 8002 8003) do (
  for /f "tokens=5" %%i in ('netstat -ano ^| findstr /r /c:"127.0.0.1:%%p .*LISTENING" /c:"0.0.0.0:%%p .*LISTENING"') do taskkill /PID %%i /F >nul 2>&1
)
taskkill /FI "WINDOWTITLE eq RutaTlax*" /T /F >nul 2>&1
echo Listo.
timeout /t 2 >nul
