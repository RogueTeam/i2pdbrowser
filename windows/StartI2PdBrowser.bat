@ECHO OFF
REM Copyright (c) 2013-2026, The PurpleI2P Project
REM This file is part of Purple i2pd project and licensed under BSD3
REM See full license text in LICENSE file at top of project tree

cd /d "%~dp0"
if not exist Firefox (
	echo Firefox not found... Start building...
	cmd /c build\build.cmd --skipwait
	if errorlevel 1 ( pause & exit /b 1 )
)

start "I2Pd Browser" /min powershell -NoProfile -ExecutionPolicy Bypass -File start.ps1 %*
