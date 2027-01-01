@echo off
rem Install Ultimate Datetime on Windows, and the programs that it can be used from.  Double-click this file.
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
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%"
set RESULT=%ERRORLEVEL%
echo.
pause
exit /b %RESULT%
