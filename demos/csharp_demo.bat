@echo off
rem Start the C# demonstration that shares its pages, after building it if its source is here.  Double-click this file.
if exist "%~dp0csharp\csharp_demo.exe" ("%~dp0csharp\csharp_demo.exe" %* || pause) else (dotnet run --project "%~dp0csharp" -c Release -- %* || pause)
