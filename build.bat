@echo off
rem Build Ultimate Datetime on Windows.  On Linux or macOS, use build.sh.
rem
rem   build.bat         Build the libraries and the test program in x64\Release
rem   build.bat test    Build, then run the C tests
rem
rem It needs Visual Studio 2022 or later, with "Desktop development with C++".  Close any Julia session that is using
rem the library first, since it locks the DLLs.
setlocal
cd /d "%~dp0"
set "vswhere=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
set "vs="
if exist "%vswhere%" for /f "usebackq delims=" %%i in (`"%vswhere%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "vs=%%i"
if not defined vs echo Visual Studio with "Desktop development with C++" was not found& exit /b 1
call "%vs%\VC\Auxiliary\Build\vcvars64.bat" >nul || exit /b 1
msbuild "Ultimate Datetime.sln" -p:Configuration=Release -p:Platform=x64 -m -v:minimal -nologo || exit /b 1
echo Built in %cd%\x64\Release
if /i not "%~1"=="test" exit /b 0

rem Run in a separate directory, since the test program writes its results to the current directory
if exist build\test rmdir /s /q build\test
mkdir build\test || exit /b 1
copy "Ultimate Datetime\*.input" build\test >nul || exit /b 1
cd build\test
"..\..\x64\Release\Ultimate Datetime Test.exe" <nul >log.txt || (echo The test program stopped with an error& exit /b 1)
findstr /b FAILED datetimetest.output && exit /b 1
rem Comparing with the stored results also finds tests that did not run
for %%f in (datetimetest.output timezoneperiods.output) do (
	fc "..\..\Ultimate Datetime\%%f" %%f >nul || (echo %%f differs from the stored copy in the Ultimate Datetime folder.  If you added or changed tests, update that copy.& exit /b 1)
)
echo The C tests passed
