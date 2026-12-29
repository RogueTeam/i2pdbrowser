@ECHO OFF
REM Copyright (c) 2013-2019, The PurpleI2P Project
REM Copyright (c) 2026, I2P Browser and RogueTeam
REM This file is part of I2P Browser and licensed under BSD3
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

if not exist start.ps1 (
	echo Please unpack the whole zip file first. Then start the browser in the new folder.
	pause
	exit /b 1
)
start "I2P Browser" /min powershell -NoProfile -ExecutionPolicy Bypass -File start.ps1 %*
