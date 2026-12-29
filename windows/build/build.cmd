@echo off

REM Copyright (c) 2013-2026, The PurpleI2P Project
REM This file is part of Purple i2pd project and licensed under BSD3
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

REM Windows keeps its own curl up to date, the bundled one is for systems without it
set CURL=%SystemRoot%\System32\curl.exe
if not exist "%CURL%" set CURL=%~dp0curl.exe
for /f %%v in (..\..\FIREFOX_VERSION) do set FFversion=%%v
for /f %%v in (..\..\I2PD_VERSION) do set I2Pdversion=%%v
set FFurl=https://ftp.mozilla.org/pub/firefox/releases/%FFversion%
set AMOurl=https://addons.mozilla.org/firefox/downloads
set NoScript={73a6fe31-595d-460b-a920-fcc0f8843232}.xpi
set ext=Firefox\App\Firefox\browser\extensions
set zip="%~dp07z.exe"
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
%zip% x -y -oFirefox\App firefox.exe > nul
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
	"%CURL%" -L -f -# -o "%ext%\langpack-%%l@firefox.mozilla.org.xpi" "%FFurl%/%xOS%/xpi/%%l.xpi" %$X%
	%fail%
	call :CHECK "%ext%\langpack-%%l@firefox.mozilla.org.xpi" "%xOS%/xpi/%%l.xpi"
)
"%CURL%" -L -f -# -o "%ext%\ruspell-wiktionary@addons.mozilla.org.xpi" "%AMOurl%/file/4215701/2696307-1.77.xpi" %$X%
%fail%
"%CURL%" -L -f -# -o "%ext%\en-US@dictionaries.addons.mozilla.org.xpi" "%AMOurl%/file/4175230/us_english_dictionary-115.0.xpi" %$X%
%fail%
del /Q SHA512SUMS
echo OK!

echo.
if "%locale%"=="ru" (
	echo Загрузка дополнения NoScript
) else (
	echo Downloading NoScript extension
)
"%CURL%" -L -f -# -o "%ext%\%NoScript%" "%AMOurl%/latest/noscript/latest.xpi" %$X%
%fail%
echo OK!

echo.
if "%locale%"=="ru" (
	echo Загрузка шрифтов
) else (
	echo Downloading fonts
)
REM The fonts of Tor Browser for Linux. Mullvad Browser has the same ones, and its package is on GitHub.
for /f "tokens=2" %%u in (..\..\FONTS) do set url=%%u
"%CURL%" -L -f -# -o fonts.tar.xz "%url%" %$X%
%fail%
call :CHECK fonts.tar.xz "%url%" SHA256 ..\..\FONTS
%zip% x -so fonts.tar.xz | %zip% e -si -ttar -y -oFirefox\App\Firefox\fonts mullvad-browser\Browser\fonts\* > nul
%fail%
del /Q fonts.tar.xz
echo OK!

echo.
if "%locale%"=="ru" (
	echo Копирование файлов настроек в папку Firefox
) else (
	echo Copying Firefox settings
)
mkdir Firefox\App\DefaultData\profile\ > nul
xcopy /E /Y ..\..\common\profile\* Firefox\App\DefaultData\profile\ > nul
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
echo.
if "%locale%"=="ru" (
	echo Загрузка I2Pd
) else (
	echo Downloading I2Pd
)
set file=i2pd_%I2Pdversion%_%xOS%_mingw.zip
set url=https://github.com/PurpleI2P/i2pd/releases/download/%I2Pdversion%
"%CURL%" -L -f -# -O "%url%/%file%" %$X%
%fail%
"%CURL%" -L -f -# -O "%url%/SHA512SUMS" %$X%
%fail%
call :CHECK %file% %file%
%zip% x -y -oi2pd %file% i2pd.exe > nul
%fail%
del /Q %file% SHA512SUMS
echo OK!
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
