@echo off
rem Build the C++ demonstration with Visual Studio, then start it.  Double-click this file.
setlocal
set "WHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
if not exist "%WHERE%" goto missing
for /f "usebackq delims=" %%i in (`"%WHERE%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VS=%%i"
if not defined VS goto missing
set "PATH=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer;%PATH%"
call "%VS%\Common7\Tools\VsDevCmd.bat" -arch=x64 -host_arch=x64 -no_logo || goto failed
cmake -S "%~dp0." -B "%~dp0..\build\demos" > nul || goto failed
cmake --build "%~dp0..\build\demos" --config Release --target cpp_demo -- -nologo -v:q || goto failed
if "%~1"=="--build-only" exit /b 0
"%~dp0..\build\demos\Release\cpp_demo.exe" %*
exit /b %errorlevel%
:missing
echo This needs Visual Studio with "Desktop development with C++".
:failed
pause
exit /b 1
