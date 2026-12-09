@echo off
setlocal enabledelayedexpansion
chcp 936 >nul

echo([%time%] [%~nx0]脚本启动
call "%modulesDir%logger.bat" "%~nx0" "脚本启动"

echo 测试脚本
set "failure%~n0=%tempDir%failure%~n0.txt"
del "!failure%~n0!" 2>nul


set "skip%~n0=%tempDir%skip%~n0.txt"
del "!skip%~n0!" 2>nul


call "%modulesDir%end.bat" 1 "%~n0"

:exitb1
call "%modulesDir%logger.bat" "%~nx0"  "异常退出"
echo( %~nx0异常退出 
call "%modulesDir%end.bat" 1