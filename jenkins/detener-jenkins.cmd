@echo off
rem Detiene el Jenkins iniciado con iniciar-jenkins.cmd
powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='javaw.exe'\" | Where-Object CommandLine -like '*jenkins.war*' | ForEach-Object { Stop-Process -Id $_.ProcessId -Force; 'Jenkins detenido' }"
