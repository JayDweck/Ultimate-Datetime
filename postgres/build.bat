@echo off
rem Build the PostgreSQL extension on Windows with Visual Studio 2022.
rem
rem   build.bat "C:\Program Files\PostgreSQL\18"            Build in the build folder of the project
rem   build.bat "C:\Program Files\PostgreSQL\18" install    Build, then copy the files to PostgreSQL
rem   build.bat "C:\Program Files\PostgreSQL\18" test       Do both, then run the tests in a new database, ultimate_datetime_test
rem
rem For the tests, PGUSER, PGPASSWORD and PGPORT say how to connect.
setlocal
set "PG=%~1"
if "%PG%"=="" (echo Give the folder of PostgreSQL, such as "C:\Program Files\PostgreSQL\18" & exit /b 1)
if not exist "%PG%\include\server\postgres.h" (echo "%PG%" does not have include\server\postgres.h & exit /b 1)
where cl >nul 2>&1 || call :findcl || exit /b 1
cd /d "%~dp0"
set OUT=..\build\postgres
if not exist %OUT% mkdir %OUT%
cl /nologo /O2 /MD /LD /W3 /external:W0 /wd4005 /D_CRT_SECURE_NO_WARNINGS /DWIN32 /I .. /external:I "%PG%\include\server\port\win32_msvc" /external:I "%PG%\include\server\port\win32" ^
	/external:I "%PG%\include\server" /external:I "%PG%\include" /Fo%OUT%\ /Fe%OUT%\ultimate_datetime.dll ^
	ultimate_datetime_pg.c ultimate_datetime_uncertain.c ..\UltimateDatetimeDLL\UltimateDatetime.c ..\LocalDatetimeDLL\LocalDatetime.c /link "%PG%\lib\postgres.lib" || exit /b 1
echo Built %OUT%\ultimate_datetime.dll
if /i not "%~2"=="install" if /i not "%~2"=="test" exit /b 0
copy /y %OUT%\ultimate_datetime.dll "%PG%\lib" >nul || exit /b 1
copy /y ultimate_datetime.control "%PG%\share\extension" >nul || exit /b 1
copy /y ultimate_datetime--1.0.sql "%PG%\share\extension" >nul || exit /b 1
echo Installed in "%PG%".  In each database, run: CREATE EXTENSION ultimate_datetime;
if /i not "%~2"=="test" exit /b 0

for %%t in (ultimate_datetime uncertain) do call :test %%t || exit /b 1
"%PG%\bin\psql" -X -q -d postgres -c "DROP DATABASE ultimate_datetime_test"
echo The tests passed
exit /b 0

:test
"%PG%\bin\psql" -X -q -d postgres -c "DROP DATABASE IF EXISTS ultimate_datetime_test" -c "CREATE DATABASE ultimate_datetime_test ENCODING 'UTF8' TEMPLATE template0" || exit /b 1
"%PG%\bin\psql" -X -a -q -d ultimate_datetime_test < sql\%1.sql > %OUT%\%1.out 2>&1
fc /w expected\%1.out %OUT%\%1.out || (echo The tests failed & exit /b 1)
exit /b 0

:findcl
for /f "usebackq delims=" %%i in (`"%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -property installationPath`) do set "VS=%%i"
if not exist "%VS%\VC\Auxiliary\Build\vcvars64.bat" (echo Visual Studio with C++ was not found & exit /b 1)
call "%VS%\VC\Auxiliary\Build\vcvars64.bat" >nul 2>&1
exit /b 0
