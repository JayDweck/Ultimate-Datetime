@echo off
rem Install the extension from the download for Windows.  In the project folder, use build.bat instead.
rem
rem   install.bat                                      Every version in the usual place, C:\Program Files\PostgreSQL
rem   install.bat "D:\PostgreSQL\18"                   The PostgreSQL in this folder
setlocal
set FAILED=0
set FOUND=0
if not "%~1"=="" (
	call :install "%~1"
	goto finish
)
for %%v in (16 17 18) do if exist "%ProgramFiles%\PostgreSQL\%%v\bin\postgres.exe" call :install "%ProgramFiles%\PostgreSQL\%%v"
if %FOUND%==0 (
	echo PostgreSQL 16, 17 or 18 was not found in "%ProgramFiles%\PostgreSQL".
	echo Give its folder, such as: install.bat "D:\PostgreSQL\18"
	set FAILED=1
)

:finish
echo.
if %FAILED%==0 echo In each database that needs it, run: CREATE EXTENSION ultimate_datetime;
rem Keep the window open after a double-click
if "%~1"=="" pause
exit /b %FAILED%

:install
set FOUND=1
set "PG=%~1"
set VERSION=
if not exist "%PG%\bin\postgres.exe" (
	echo "%PG%" does not have bin\postgres.exe
	set FAILED=1
	exit /b
)
for /f "tokens=3" %%v in ('^""%PG%\bin\postgres.exe" --version^"') do for /f "delims=." %%m in ("%%v") do set VERSION=%%m
if not exist "%~dp0%VERSION%\ultimate_datetime.dll" (
	echo "%PG%" is PostgreSQL %VERSION%, and this download is for 16, 17 and 18
	set FAILED=1
	exit /b
)
copy /y "%~dp0%VERSION%\ultimate_datetime.dll" "%PG%\lib" >nul 2>&1 || goto failed
copy /y "%~dp0extension\*" "%PG%\share\extension" >nul 2>&1 || goto failed
echo Installed for PostgreSQL %VERSION%, in "%PG%"
exit /b

:failed
set FAILED=1
echo Could not write to "%PG%".  Right-click install.bat, and select "Run as administrator".
echo If an earlier version is installed and in use, stop the PostgreSQL service first.
exit /b
