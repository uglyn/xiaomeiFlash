@echo off
setlocal enabledelayedexpansion
chcp 936 >nul
echo([%time%] [%~nx0]脚本启动
call "%modulesDir%logger.bat" "%~nx0" "脚本启动"

set "rc=%~1"
set "bname=%~2"
if exist "%pd0Dir%toolbox_busy.lock" del "%pd0Dir%toolbox_busy.lock" 2>nul
echo.
echo(工具箱已经解除锁定....
echo.
if not "%bname%"=="" (
        if exist "!failure%bname%!" (
            start "工作报告" cmd /c ""%modulesDir%workreport.bat" "%bname%""
            echo(failure%bname%=!failure%bname%!
            set "rc=0"
        )
)

if "!rc!"=="11" (
         echo(--------------------------------------------------------------------------------------------
         echo(     按任意键重启手机，10秒后自动重启...         
         timeout /t 10 >nul
         call "%modulesDir%wait_fastboot_device.bat" "reboot"
)

if "!rc!"=="1" (
    echo(工作异常退出。请查看上方信息或者日志文件。
)
call "%modulesDir%logger.bat" "%~nx0" "脚本退出.退出码:!rc!"
echo(退出码:!rc!
echo(按任意键 或 手动关闭窗口...
pause >nul
exit