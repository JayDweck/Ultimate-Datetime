@echo off
rem Start the C++ demonstration, after building it with Visual Studio if its source is here.  Double-click this file.
if exist "%~dp0cpp_demo.cpp" call "%~dp0build.bat" || (pause & exit /b 1)
"%~dp0..\build\demos\Release\cpp_demo.exe" %* || pause
