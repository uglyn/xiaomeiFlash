@echo off
setlocal enabledelayedexpansion
chcp 936 >nul

call "%modulesDir%logger.bat" "%~nx0脚本启动"
set "failure%~n0=%tempDir%failure%~n0.txt"
del "!failure%~n0!" 2>nul

set "skip%~n0=%tempDir%skip%~n0.txt"
del "!skip%~n0!" 2>nul

call "%modulesDir%choose_source.bat" "imgDir" "imglist"  "线刷包文件夹或者卡刷包.img" || exit /b 1
set "imgDir=!imgDir:"=!"
call "%modulesDir%logger.bat" "%~nx0"  "添加img来源"

call "%modulesDir%logger.bat" "%~nx0"  "重启到fastbootd"
call "%modulesDir%wait_fastboot_device.bat" "fastboot" || exit /b 1


call "%modulesDir%get_slot.bat" "aSlot" "bSlot" || exit /b 1
call "%modulesDir%logger.bat" "%~nx0"  "获取设备卡槽活动:%aSlot%"
echo.
echo.
set "activeSlot=%aSlot%"
echo(--------------------------------刷写super分区---------------------------------------------
echo.
echo(镜像目录: %imgDir%   活动卡槽:"%activeSlot%" 闲置卡槽:"%bSlot%"   
echo.
echo(输入1:刷入当前系统                    输入2刷入闲置卡槽   不懂就选1
echo(-----------------------------------------------------------------------------
choice /c 12 /n /m "请输入[1/2]继续 看不懂选1: "
echo.
set "mode=!errorlevel!"
if "%mode%"=="2" set "activeSlot=%bSlot%"
echo(取消快照...
"%fastbootp%" snapshot-update cancel

call "%modulesDir%get_dynamic_partitions.bat" "superParts" "%imgDir%" || exit /b 1
call "%modulesDir%logger.bat" "%~nx0"  "获取动态分区"

call "%modulesDir%flash_images.bat" "%imgDir%" "%superParts%" "" 1  || exit /b 1
call "%modulesDir%logger.bat" "%~nx0"  "刷写流程结束  "

echo(    --------------------------------------------------------------------------------------------
echo.
echo(    super分区刷写完成
call "%modulesDir%end.bat" 11 "%~n0"

