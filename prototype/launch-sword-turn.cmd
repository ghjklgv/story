@echo off
setlocal
set "STORY_GODOT=%LOCALAPPDATA%\story-godot\Godot_v4.7.2-stable_win64.exe"
if defined GODOT_BIN set "STORY_GODOT=%GODOT_BIN%"
if exist "%STORY_GODOT%" (
  start "" "%STORY_GODOT%" --path "%~dp0." res://sword_turn_demo.tscn
  exit /b 0
)
echo Godot was not found. Set GODOT_BIN to your Godot 4 executable.
pause
exit /b 1
