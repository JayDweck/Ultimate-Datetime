@echo off
rem Start the R demonstration.  Double-click this file.
setlocal
set "RSCRIPT=Rscript.exe"
rem R does not add itself to the PATH, so look where it is installed
for /d %%d in ("%ProgramFiles%\R\R-*") do if exist "%%d\bin\Rscript.exe" set "RSCRIPT=%%d\bin\Rscript.exe"
"%RSCRIPT%" "%~dp0r_demo.R" %* || pause
