@echo off
rem Build the C# demonstration that shares its pages, then start it.  Double-click this file.
dotnet run --project "%~dp0csharp" -c Release -- %* || pause
