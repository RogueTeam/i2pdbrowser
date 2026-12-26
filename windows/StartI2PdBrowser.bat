@ECHO OFF
REM Copyright (c) 2013-2026, The PurpleI2P Project
REM This file is part of Purple i2pd project and licensed under BSD3
REM See full license text in LICENSE file at top of project tree

cd /d "%~dp0"
REM Only in the repository: build the browser if it is not there yet, and start it from there
if exist build\build.cmd (
	if not exist ..\out\windows\start.ps1 (
		echo The browser is not there yet... Start building...
		cmd /c build\build.cmd --skipwait
		if errorlevel 1 ( pause & exit /b 1 )
	)
	cd ..\out\windows
)

start "I2Pd Browser" /min powershell -NoProfile -ExecutionPolicy Bypass -File start.ps1 %*
