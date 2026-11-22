@echo off
rem Inicia Jenkins LTS con Java 21 en http://localhost:8080 con la cuenta actual (miembro de docker-users).
set "JENKINS_BASE=%~dp0."
set "JENKINS_HOME=%~dp0home"
start "Jenkins" "%~dp0jdk21\bin\javaw.exe" -Djenkins.install.runSetupWizard=false -Dfile.encoding=UTF-8 -jar "%~dp0dl\jenkins.war" --httpPort=8080 --httpListenAddress=127.0.0.1 --logfile="%~dp0jenkins.log"
echo Jenkins arrancando en http://localhost:8080 (registro en jenkins.log)
