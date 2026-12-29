@echo off

REM Copyright (c) 2013-2025, The PurpleI2P Project
REM Copyright (c) 2026, I2P Browser and RogueTeam
REM This file is part of I2P Browser and licensed under BSD3
REM See full license text in LICENSE file at top of project tree

REM Puts the finished browser into out\windows: Firefox, i2pd, what all systems have in common
REM and what is only for Windows. Downloads and Router stay there from the build before.
REM   build.cmd              get Firefox and, if it is needed, i2pd
REM   build.cmd --i2pd-only  get only i2pd
REM   --skipwait             do not wait for a key at the end

setlocal enableextensions
cd /d "%~dp0..\.."
if not exist out\windows mkdir out\windows
cd out\windows

REM All that is needed is part of Windows 10 and later
set CURL=%SystemRoot%\System32\curl.exe
set TAR=%SystemRoot%\System32\tar.exe
for /f %%v in (..\..\FIREFOX_VERSION) do set FFversion=%%v
for /f %%v in (..\..\I2PD_VERSION) do set I2Pdversion=%%v
set FFurl=https://ftp.mozilla.org/pub/firefox/releases/%FFversion%
set ext=Firefox\App\Firefox\browser\extensions
REM What to do if the last command has failed
set fail=if errorlevel 1 ( echo ERROR ^& (if not defined arg_skipwait pause) ^& exit 1 )
call :GET_ARGS %*
call :GET_LOCALE
call :GET_PROXY
call :GET_ARCH

if defined arg_i2pdonly (
	call :GET_I2PD
	exit /b
)

if "%locale%"=="ru" (
	echo Сборка I2P Browser Portable
	echo Язык браузера: %locale%, архитектура: %xOS%
	echo.
	echo Загрузка установщика Firefox ESR
) else (
	echo Building I2P Browser Portable
	echo Browser locale: %locale%, architecture: %xOS%
	echo.
	echo Downloading Firefox ESR installer
)

"%CURL%" -L -f -# -o firefox.exe "%FFurl%/%xOS%/%locale%/Firefox%%20Setup%%20%FFversion%.exe" %$X%
%fail%
"%CURL%" -L -f -# -o SHA512SUMS "%FFurl%/SHA512SUMS" %$X%
%fail%
call :CHECK firefox.exe "%xOS%/%locale%/Firefox Setup %FFversion%.exe"
echo OK!

echo.
if "%locale%"=="ru" (
	echo Распаковка установщика и удаление не нужных файлов
) else (
	echo Unpacking the installer and deleting unnecessary files
)

REM All of the old browser goes first. If this build fails later, there must be nothing left
REM that starts Firefox without its settings.
for %%f in (StartI2PBrowser.bat start.ps1 LICENSE) do if exist %%f del /Q %%f
for %%d in (Firefox i2pd) do if exist %%d rmdir /S /Q %%d
REM The installer of Mozilla can unpack itself
.\firefox.exe /ExtractDir=Firefox\App
%fail%
del /Q firefox.exe
ren Firefox\App\core Firefox
del /Q Firefox\App\setup.exe
rmdir /S /Q Firefox\App\Firefox\gmp-clearkey
rmdir /S /Q Firefox\App\Firefox\uninstall
del /Q Firefox\App\Firefox\Accessible*.*
del /Q Firefox\App\Firefox\application.ini
del /Q Firefox\App\Firefox\crash*.*
del /Q Firefox\App\Firefox\default-browser-agent.exe
del /Q Firefox\App\Firefox\*.sig
del /Q Firefox\App\Firefox\maintenanceservice*.*
del /Q Firefox\App\Firefox\pingsender.exe
del /Q Firefox\App\Firefox\precomplete
del /Q Firefox\App\Firefox\removed-files
del /Q Firefox\App\Firefox\update*.*

mkdir Firefox\App\Firefox\browser\extensions > nul
echo OK!

echo.
if "%locale%"=="ru" (
	echo Загрузка языковых пакетов
) else (
	echo Downloading language packs
)
for %%l in (ru en-US) do (
	"%CURL%" -L -f -# -o "%ext%\langpack-%%l@firefox.mozilla.org.xpi" "%FFurl%/%baseOS%/xpi/%%l.xpi" %$X%
	%fail%
	call :CHECK "%ext%\langpack-%%l@firefox.mozilla.org.xpi" "%baseOS%/xpi/%%l.xpi"
)
del /Q SHA512SUMS
echo OK!

echo.
if "%locale%"=="ru" (
	echo Загрузка NoScript и словарей
) else (
	echo Downloading NoScript and dictionaries
)
for /f "tokens=1-3" %%a in (..\..\DOWNLOADS) do (
	if "%%~xc"==".xpi" call :GET_ADDON "%%a" "%%c"
)
echo OK!

echo.
if "%locale%"=="ru" (
	echo Загрузка шрифтов
) else (
	echo Downloading fonts
)
REM The fonts of Tor Browser for Linux. Mullvad Browser has the same ones, and its package is on GitHub.
for /f "tokens=1-3" %%a in (..\..\DOWNLOADS) do if "%%a"=="fonts" set url=%%c
"%CURL%" -L -f -# -o fonts.tar.xz "%url%" %$X%
%fail%
call :CHECK fonts.tar.xz "%url%" SHA256 ..\..\DOWNLOADS
"%TAR%" -xf fonts.tar.xz -C Firefox\App\Firefox --strip-components=2 mullvad-browser/Browser/fonts
%fail%
del /Q fonts.tar.xz
echo OK!

echo.
if "%locale%"=="ru" (
	echo Копирование файлов настроек в папку Firefox
) else (
	echo Copying Firefox settings
)
xcopy /E /Y ..\..\common\preferences\* Firefox\App\Firefox\ > nul
set icons=Firefox\App\Firefox\browser\chrome\icons\default
if not exist %icons% mkdir %icons%
copy /Y ..\..\windows\build\logo.ico %icons%\default128.ico > nul
echo OK!

xcopy /E /I /Y ..\..\common\i2pd i2pd > nul
copy /Y ..\..\I2PD_VERSION i2pd\ > nul

where podman > nul 2>&1
if errorlevel 1 set I2PD_NO_PODMAN=1
if defined I2PD_NO_PODMAN (
	call :GET_I2PD
) else (
	REM i2pd runs in its container, so there is nothing to download. If Podman is gone one day,
	REM the start script gets i2pd with this.
	echo @"%%~dp0..\..\..\windows\build\build.cmd" --i2pd-only --skipwait> i2pd\get-i2pd.cmd
)

for %%f in (LICENSE windows\start.ps1 windows\StartI2PBrowser.bat) do copy /Y ..\..\%%f . > nul

echo.
if "%locale%"=="ru" (
	echo I2P Browser Portable готов к запуску!
) else (
	echo I2P Browser Portable is ready to start!
)
if not defined arg_skipwait pause
exit /b

:GET_I2PD
REM There is no download for ARM64 yet, so scripts\build-i2pd can make one. Without it this takes
REM the one for AMD64, Windows can run it too.
if exist ..\i2pd-%I2Pdversion%\i2pd.exe (
	copy /Y ..\i2pd-%I2Pdversion%\i2pd.exe i2pd > nul
	goto :eof
)
echo.
if "%locale%"=="ru" (
	echo Загрузка I2Pd
) else (
	echo Downloading I2Pd
)
set file=i2pd_%I2Pdversion%_%baseOS%_mingw.zip
set url=https://github.com/PurpleI2P/i2pd/releases/download/%I2Pdversion%
"%CURL%" -L -f -# -O "%url%/%file%" %$X%
%fail%
"%CURL%" -L -f -# -O "%url%/SHA512SUMS" %$X%
%fail%
call :CHECK %file% %file%
"%TAR%" -xf %file% -C i2pd i2pd.exe
%fail%
del /Q %file% SHA512SUMS
echo OK!
goto :eof

:GET_ADDON
"%CURL%" -L -f -# -o "%ext%\%~1.xpi" "%~2" %$X%
%fail%
call :CHECK "%ext%\%~1.xpi" "%~2" SHA256 ..\..\DOWNLOADS
goto :eof

REM CHECK file name [algorithm list]: compare a file with the line for name in the list
:CHECK
set algorithm=SHA512
set list=SHA512SUMS
if not "%~3"=="" set algorithm=%~3
if not "%~4"=="" set list=%~4
set hash=
for /f "delims=" %%h in ('certutil -hashfile "%~1" %algorithm% ^| findstr /v ":"') do set hash=%%h
if not defined hash set hash=none
findstr /l /c:"%hash: =%  %~2" /c:"%hash: =% *%~2" %list% > nul
%fail%
goto :eof

:GET_LOCALE
set locale=en-US
for /f "tokens=3" %%a in ('reg query "HKEY_USERS\.DEFAULT\Keyboard Layout\Preload"^|find "REG_SZ"') do (
	if %%a==00000419 (set locale=ru) else (set locale=en-US)
	goto :eof
)
goto :eof

:GET_PROXY
set $X=&set $R=HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Internet Settings
for /F "Tokens=1,3" %%i in ('reg query "%$R%"^|find "Proxy"') do set %%i=%%j
if %ProxyEnable%==0x1 set $X=-x %ProxyServer%
goto :eof

:GET_ARCH
set xOS=win32
if defined PROCESSOR_ARCHITEW6432 (set xOS=win64) else if "%PROCESSOR_ARCHITECTURE%" neq "x86" (set xOS=win64)
if "%PROCESSOR_ARCHITECTURE%"=="ARM64" set xOS=win64-aarch64
if "%PROCESSOR_ARCHITEW6432%"=="ARM64" set xOS=win64-aarch64
REM Some downloads do not exist for ARM64, there it is win64 too
set baseOS=%xOS:-aarch64=%
goto :eof

:GET_ARGS
set arg_skipwait=
set arg_i2pdonly=
for %%a in (%*) do (
	if "%%a"=="--skipwait" set arg_skipwait=yes
	if "%%a"=="--i2pd-only" set arg_i2pdonly=yes
)
goto :eof

:eof
