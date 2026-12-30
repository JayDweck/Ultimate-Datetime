@echo off
rem Run the JuliaCon 2019 demonstration.  Press Enter to move through each step.
rem Requires Julia on the path and the Nullables and UnicodePlots packages.
where julia >nul 2>nul
if errorlevel 1 (
    echo Julia was not found.  Install it from https://julialang.org/downloads
    pause
    exit /b 1
)
julia --color=yes "%~dp0JuliaCon 2019 Demonstration.jl"
pause
