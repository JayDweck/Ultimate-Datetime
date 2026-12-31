@echo off
rem Build the C++ demonstration with Visual Studio, then start it.  Double-click this file.
call "%~dp0build.bat" || (pause & exit /b 1)
"%~dp0..\build\demos\Release\cpp_demo.exe" %*
