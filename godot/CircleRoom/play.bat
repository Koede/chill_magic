@echo off
set G=%~dp0..\..\..\godot-4.7.2\Godot_v4.7.2-stable_win64.exe
if not exist "%G%" (echo Godot not found at %G% & pause & exit /b 1)
if not exist "%~dp0.godot" "%G%" --headless --path "%~dp0." --import
start "" "%G%" --path "%~dp0."
