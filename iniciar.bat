@echo off
chcp 65001 >nul
setlocal
cd /d "%~dp0"
title RutaTlax - Arranque

for /f "tokens=2,*" %%a in ('reg query "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Environment" /v Path 2^>nul ^| find "Path"') do set "RUTA_SISTEMA=%%b"
for /f "tokens=2,*" %%a in ('reg query "HKCU\Environment" /v Path 2^>nul ^| find "Path"') do set "RUTA_USUARIO=%%b"
call set "PATH=%RUTA_SISTEMA%;%RUTA_USUARIO%"

java -version >nul 2>&1
if errorlevel 1 (
  echo No encuentro Java. Primero abre instalar.bat
  pause
  exit /b 1
)
if not exist ".venv\Scripts\python.exe" (
  echo No encuentro las librerias de Python. Primero abre instalar.bat
  pause
  exit /b 1
)

echo Levantando microservicios...
start "RutaTlax auth-service (Java 8081)"       /D "%~dp0" cmd /k java -Dfile.encoding=UTF-8 -jar java\dist\auth-service.jar
start "RutaTlax ventas-service (Java 8082)"     /D "%~dp0" cmd /k java -Dfile.encoding=UTF-8 -jar java\dist\ventas-service.jar
start "RutaTlax catalogo-service (Python 8001)" /D "%~dp0" cmd /k .venv\Scripts\python.exe python\catalogo_service.py
start "RutaTlax pagos-service (Python 8002)"    /D "%~dp0" cmd /k .venv\Scripts\python.exe python\pagos_service.py
start "RutaTlax reportes-service (Python 8003)" /D "%~dp0" cmd /k .venv\Scripts\python.exe python\reportes_service.py
timeout /t 3 /nobreak >nul
start "RutaTlax api-gateway (Java 8080)"        /D "%~dp0" cmd /k java -Dfile.encoding=UTF-8 -jar java\dist\gateway.jar
timeout /t 4 /nobreak >nul

start "" http://localhost:8080
echo.
echo Abierto en http://localhost:8080
echo Para apagar todo usa detener.bat
timeout /t 5 >nul
