@echo off
setlocal
if exist "%~dp0prototype\build\HuaiLi\HuaiLi.exe" (
  start "" "%~dp0prototype\build\HuaiLi\HuaiLi.exe"
  exit /b 0
)
call "%~dp0prototype\launch.cmd"
