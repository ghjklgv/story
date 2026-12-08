@echo off
setlocal
set "STORY_GODOT=%LOCALAPPDATA%\story-godot\Godot_v4.7.2-stable_win64.exe"
if defined GODOT_BIN set "STORY_GODOT=%GODOT_BIN%"
if exist "%STORY_GODOT%" (
  start "" "%STORY_GODOT%" --path "%~dp0."
  exit /b 0
)
echo Godot was not found. Set GODOT_BIN to your Godot 4 executable,
echo or import project.godot in the Godot editor and press F6/F5.
pause
exit /b 1
