@echo off
chcp 65001 >nul
setlocal
cd /d "%~dp0"
title RutaTlax - Instalacion

echo ================================================
echo   RutaTlax - instalacion de microservicios
echo ================================================
echo.

call :refrescar_path

java -version >nul 2>&1
if errorlevel 1 (
  echo [1/3] Instalando Java 21 ^(Eclipse Temurin^)...
  winget install -e --id EclipseAdoptium.Temurin.21.JDK --accept-source-agreements --accept-package-agreements
  call :refrescar_path
) else (
  echo [1/3] Java ya esta instalado.
)
java -version >nul 2>&1
if errorlevel 1 (
  echo.
  echo No se encontro Java despues de instalarlo. Cierra esta ventana y vuelve a abrir instalar.bat
  pause
  exit /b 1
)

python -c "import sys" >nul 2>&1
if errorlevel 1 (
  echo [2/3] Instalando Python 3.12...
  winget install -e --id Python.Python.3.12 --accept-source-agreements --accept-package-agreements
  call :refrescar_path
) else (
  echo [2/3] Python ya esta instalado.
)
python -c "import sys" >nul 2>&1
if errorlevel 1 (
  echo.
  echo No se encontro Python despues de instalarlo. Cierra esta ventana y vuelve a abrir instalar.bat
  pause
  exit /b 1
)

echo [3/3] Instalando librerias de Python ^(FastAPI, Uvicorn, PyMySQL, PyJWT^)...
if not exist ".venv\Scripts\python.exe" python -m venv .venv
".venv\Scripts\python.exe" -m pip install --upgrade pip --quiet
".venv\Scripts\python.exe" -m pip install -r python\requirements.txt --quiet
if errorlevel 1 (
  echo Fallo la instalacion de librerias. Revisa tu conexion a internet.
  pause
  exit /b 1
)

echo.
java -version
".venv\Scripts\python.exe" --version
echo.
echo Listo. Ahora abre iniciar.bat
echo.
pause
exit /b 0

:refrescar_path
for /f "tokens=2,*" %%a in ('reg query "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Environment" /v Path 2^>nul ^| find "Path"') do set "RUTA_SISTEMA=%%b"
for /f "tokens=2,*" %%a in ('reg query "HKCU\Environment" /v Path 2^>nul ^| find "Path"') do set "RUTA_USUARIO=%%b"
call set "PATH=%RUTA_SISTEMA%;%RUTA_USUARIO%"
exit /b 0
