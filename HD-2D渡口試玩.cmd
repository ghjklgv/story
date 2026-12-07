@echo off
setlocal
if exist "%~dp0prototype\build\HuaiLi\HuaiLi.exe" (
  start "" "%~dp0prototype\build\HuaiLi\HuaiLi.exe" res://hd2d_demo.tscn
  exit /b 0
)
call "%~dp0prototype\launch-hd2d.cmd"
