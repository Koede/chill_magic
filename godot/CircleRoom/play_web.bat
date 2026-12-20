@echo off
rem Exports the game for the web (about 930 MB) and serves it, so a browser or a phone on the same wifi can play it.
rem Needs the Godot 4.7.2 web export templates (in Godot: Editor > Manage Export Templates > Download) and Python.
set G=%~dp0..\..\..\godot-4.7.2\Godot_v4.7.2-stable_win64.exe
if not exist "%G%" (echo Godot not found at %G% & pause & exit /b 1)
echo Getting the game ready.
"%G%" --headless --path "%~dp0." --import
if not "%errorlevel%"=="0" (
  if exist "%~dp0.godot\editor" rmdir /s /q "%~dp0.godot\editor"
  "%G%" --headless --path "%~dp0." --import
)
if not exist "%~dp0..\..\_web_out" mkdir "%~dp0..\..\_web_out"
echo Exporting for the web. This takes a minute.
"%G%" --headless --path "%~dp0." --export-release Web "%~dp0..\..\_web_out\index.html"
if not exist "%~dp0..\..\_web_out\index.pck" (echo Export failed. Are the 4.7.2 export templates installed? & pause & exit /b 1)
python "%~dp0serve_web.py"
