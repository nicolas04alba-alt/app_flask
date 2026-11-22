@echo off
rem ============================================================================
rem Instala Jenkins LTS portable con Java 21 para el proyecto app_docker.
rem Uso:  jenkins\instalar-jenkins.cmd [carpeta_destino]   (por defecto %USERPROFILE%\jenkins)
rem No requiere administrador. Requiere: Windows 10 1803+ (curl y tar incluidos),
rem Git y Docker Desktop instalados, y el usuario en el grupo docker-users.
rem ============================================================================
setlocal
set "JENKINS_VERSION=2.580.2"
set "JENKINS_SHA256=d98032d2401c540a35613a82ed358921fcf3166d5e6eaaaf60a7941845be3251"
set "PIM_VERSION=2.16.0"
set "DEST=%~1"
if "%DEST%"=="" set "DEST=%USERPROFILE%\jenkins"
set "SRC=%~dp0"

echo [1/6] Carpetas en %DEST%
mkdir "%DEST%\dl" "%DEST%\home\init.groovy.d" 2>nul

echo [2/6] Java 21 (Eclipse Temurin, ultima 21 GA)
if not exist "%DEST%\jdk21\bin\java.exe" (
  curl -fsSL -o "%DEST%\dl\jdk21.zip" "https://api.adoptium.net/v3/binary/latest/21/ga/windows/x64/jdk/hotspot/normal/eclipse" || goto :error
  tar -xf "%DEST%\dl\jdk21.zip" -C "%DEST%" || goto :error
  for /d %%D in ("%DEST%\jdk-21*") do move "%%D" "%DEST%\jdk21" >nul
)
"%DEST%\jdk21\bin\java.exe" -version || goto :error

echo [3/6] Jenkins %JENKINS_VERSION% (war) y verificacion SHA-256
if not exist "%DEST%\dl\jenkins.war" (
  curl -fsSL -o "%DEST%\dl\jenkins.war" "https://get.jenkins.io/war-stable/%JENKINS_VERSION%/jenkins.war" || goto :error
)
certutil -hashfile "%DEST%\dl\jenkins.war" SHA256 | findstr /i "%JENKINS_SHA256%" >nul || (echo SHA-256 de jenkins.war NO coincide & goto :error)

echo [4/6] Plugins (plugins.txt)
if not exist "%DEST%\dl\pim.jar" (
  curl -fsSL -o "%DEST%\dl\pim.jar" "https://github.com/jenkinsci/plugin-installation-manager-tool/releases/download/%PIM_VERSION%/jenkins-plugin-manager-%PIM_VERSION%.jar" || goto :error
)
"%DEST%\jdk21\bin\java.exe" -jar "%DEST%\dl\pim.jar" --war "%DEST%\dl\jenkins.war" --plugin-download-directory "%DEST%\home\plugins" --plugin-file "%SRC%plugins.txt" || goto :error

echo [5/6] Configuracion inicial (administrador, credencial, tarea) y scripts
copy /Y "%SRC%init.groovy.d\*.groovy" "%DEST%\home\init.groovy.d\" >nul
copy /Y "%SRC%iniciar-jenkins.cmd" "%DEST%\" >nul
copy /Y "%SRC%detener-jenkins.cmd" "%DEST%\" >nul
if not exist "%DEST%\admin-password.txt" (
  powershell -NoProfile -Command "$c=[char[]]'abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789'; -join (1..20 | ForEach-Object { $c | Get-Random }) | Set-Content -NoNewline -Encoding ascii '%DEST%\admin-password.txt'"
)

echo [6/6] Archivo .env para la credencial app-docker-env
if not exist "%DEST%\app-docker.env" (
  echo   Falta %DEST%\app-docker.env : copia .env.example ahi, cambia POSTGRES_PASSWORD y vuelve a ejecutar.
  goto :fin
)

echo.
echo Listo. Inicia Jenkins con "%DEST%\iniciar-jenkins.cmd" y entra a http://localhost:8080
echo Usuario: admin   Clave: en %DEST%\admin-password.txt
:fin
endlocal
exit /b 0
:error
echo ERROR en la instalacion (ver mensaje anterior).
endlocal
exit /b 1
