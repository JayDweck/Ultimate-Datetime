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
set "vswhere=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
set "vs="
for /f "usebackq delims=" %%i in (`"%vswhere%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "vs=%%i"
if not defined vs echo Visual Studio with C++ was not found& exit /b 1
call "%vs%\VC\Auxiliary\Build\vcvars64.bat" >nul || exit /b 1
msbuild "Ultimate Datetime.sln" -p:Configuration=Release -p:Platform=x64 -m -v:minimal -nologo || exit /b 1

if exist build\test rmdir /s /q build\test
mkdir build\test || exit /b 1
copy "Ultimate Datetime\*.input" build\test >nul || exit /b 1
pushd build\test
"..\..\x64\Release\Ultimate Datetime Test.exe" <nul >log.txt || (echo The test program stopped with an error& exit /b 1)
findstr /b FAILED datetimetest.output && exit /b 1
rem Comparing with the stored results also finds tests that did not run
for %%f in (datetimetest.output timezoneperiods.output) do (
	fc "..\..\Ultimate Datetime\%%f" %%f || (echo %%f differs from the stored copy in the Ultimate Datetime folder. If you added or changed tests, update that copy.& exit /b 1)
)
popd
echo The C tests passed

"%ProgramFiles%\Git\bin\bash.exe" codebase-analysis-docs/assets/run_checks.sh "%~1" || exit /b 1
