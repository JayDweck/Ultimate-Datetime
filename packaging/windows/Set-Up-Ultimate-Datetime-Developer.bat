@echo off
rem For people who will change Ultimate Datetime: copy the project from GitHub, install what it needs, build it, and test it.
rem To only use it, run Install-Ultimate-Datetime.bat instead.  Double-click this file.
rem Install-Ultimate-Datetime.ps1 does the work.  If it is not in this folder, this downloads it from the latest release.
setlocal
set "SCRIPT=%~dp0Install-Ultimate-Datetime.ps1"
if exist "%SCRIPT%" goto run
set "SCRIPT=%TEMP%\Install-Ultimate-Datetime.ps1"
echo Getting the installer from GitHub...
"%SystemRoot%\System32\curl.exe" -fsSL -o "%SCRIPT%" https://github.com/JayDweck/Ultimate-Datetime/releases/latest/download/Install-Ultimate-Datetime.ps1
if errorlevel 1 (
	echo Could not download it.  Check the connection to the internet.
	pause
	exit /b 1
)
:run
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -Developer
set RESULT=%ERRORLEVEL%
echo.
pause
exit /b %RESULT%
