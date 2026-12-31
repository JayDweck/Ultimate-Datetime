@echo off
rem Build the C and C++ demonstrations with Visual Studio.  c_demo.bat and cpp_demo.bat use this.
setlocal
set "WHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
if not exist "%WHERE%" goto missing
for /f "usebackq delims=" %%i in (`"%WHERE%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VS=%%i"
if not defined VS goto missing
set "PATH=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer;%PATH%"
call "%VS%\Common7\Tools\VsDevCmd.bat" -arch=x64 -host_arch=x64 -no_logo || goto failed
rem Use the cmake of Visual Studio, since another one, such as that of Rtools, may choose another compiler
set "CMAKE=%VS%\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe"
if not exist "%CMAKE%" set "CMAKE=cmake"
"%CMAKE%" -S "%~dp0." -B "%~dp0..\build\demos" > nul || goto failed
"%CMAKE%" --build "%~dp0..\build\demos" --config Release -- -nologo -v:q || goto failed
exit /b 0
:missing
echo This needs Visual Studio with "Desktop development with C++".
:failed
exit /b 1
