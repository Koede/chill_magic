@echo off
set G=%~dp0..\..\..\godot-4.7.2\Godot_v4.7.2-stable_win64.exe
if not exist "%G%" (echo Godot not found at %G% & pause & exit /b 1)
echo Getting the game ready. New files are imported first; this is quick when nothing changed.
"%G%" --headless --path "%~dp0." --import
rem Godot's import sometimes crashes on a stale editor cache: clear it and try once more.
rem A crash gives a negative code, which "if errorlevel 1" misses.
if not "%errorlevel%"=="0" (
  if exist "%~dp0.godot\editor" rmdir /s /q "%~dp0.godot\editor"
  "%G%" --headless --path "%~dp0." --import
)
start "" "%G%" --path "%~dp0."
