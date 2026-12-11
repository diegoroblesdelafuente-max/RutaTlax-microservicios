@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"
if exist build rmdir /s /q build
if exist dist rmdir /s /q dist
mkdir build\driver dist
pushd build\driver
jar xf ..\..\lib\mariadb-java-client-2.7.6.jar
del /q META-INF\*.SF META-INF\*.RSA META-INF\*.DSA META-INF\MANIFEST.MF 2>nul
popd

call :compilar auth-service   mx.rutatlax.auth.AuthService     si
call :compilar ventas-service mx.rutatlax.ventas.VentasService si
call :compilar gateway        mx.rutatlax.gateway.Gateway      no
echo Listo: jars en java\dist
pause
exit /b 0

:compilar
set NOMBRE=%1
set OUT=build\%NOMBRE%
mkdir %OUT%
dir /s /b comun\src\*.java %NOMBRE%\src\*.java > build\fuentes_%NOMBRE%.txt
javac --release 21 -encoding UTF-8 -cp lib\mariadb-java-client-2.7.6.jar -d %OUT% @build\fuentes_%NOMBRE%.txt || exit /b 1
if "%3"=="si" xcopy /e /q /y build\driver\* %OUT%\ >nul
jar --create --file dist\%NOMBRE%.jar --main-class %2 -C %OUT% .
echo dist\%NOMBRE%.jar
exit /b 0
