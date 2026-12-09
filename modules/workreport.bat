@echo off
setlocal enabledelayedexpansion
chcp 936 >nul

echo([%time%] [%~nx0]脚本启动
call "%modulesDir%logger.bat" "%~nx0" "脚本启动"

mode con cols=50   lines=10
color 0c
echo.
echo(----------------------刷写报告------------------
if exist "!failure%~1!" (
  echo(刷写失败的分区:
  type "!failure%~1!"
)
echo(----------------------刷写报告------------------
echo(按任意键 或 手动关闭窗口...
pause >nul
exit 