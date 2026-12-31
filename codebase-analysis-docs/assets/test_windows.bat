@echo off
rem Build the Release x64 configuration, then run the C tests and the checks in run_checks.sh.
rem Needs Visual Studio with C++, and Git for Windows.
rem
rem   codebase-analysis-docs\assets\test_windows.bat RESULTS_FILE
rem
rem Close any Julia session that is using the library first, since it locks the DLLs.
setlocal
if "%~1"=="" echo Usage: test_windows.bat RESULTS_FILE& exit /b 2
cd /d "%~dp0..\.."
call build.bat test || exit /b 1
set "vswhere=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
for /f "usebackq delims=" %%i in (`"%vswhere%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "vs=%%i"
call "%vs%\VC\Auxiliary\Build\vcvars64.bat" >nul || exit /b 1

"%ProgramFiles%\Git\bin\bash.exe" codebase-analysis-docs/assets/run_checks.sh "%~1" || exit /b 1
