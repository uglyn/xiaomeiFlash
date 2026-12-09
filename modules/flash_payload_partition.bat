@echo off
setlocal enabledelayedexpansion
chcp 936 >nul
echo([%time%] [%~nx0]脚本启动
call "%modulesDir%logger.bat" "%~nx0" "脚本启动"

set "failure%~n0=%tempDir%failure%~n0.txt"
del "!failure%~n0!" 2>nul

set "skip%~n0=%tempDir%skip%~n0.txt"
del "!skip%~n0!" 2>nul

call "%modulesDir%choose_source.bat" "imgDir" "imgList" "线刷包 或 卡刷包.img"  || exit /b 1
set "imgDir=!imgDir:"=!"
call "%modulesDir%logger.bat" "%~nx0"  "获取img来源"

call "%modulesDir%logger.bat" "%~nx0"  "等待设备进fastboot"
call "%modulesDir%wait_fastboot_device.bat" "fastboot" || exit /b 1

call "%modulesDir%logger.bat" "%~nx0"  "获取设备卡槽"
call "%modulesDir%get_slot.bat"  || exit /b 1
set "inSlot=%activeSlot%"
echo.    
echo(    --------------------------------------------------------------------------------------------
echo(    活动卡槽: %activeSlot%                  闲置卡槽: %inActiveSlot%  
echo.    
echo(    纯fastbootD刷写
echo.    
echo(    镜像目录: %imgDir%          正在线刷 物理分区 到  闲置卡槽:%inActiveSlot%  
echo(    --------------------------------------------------------------------------------------------
echo(    确认信息  闲置卡槽不影响你的 活动卡槽的系统  
echo.    
choice /c 1 /n /m "请选择 [1] 继续: "

call "%modulesDir%get_dynamic_partitions.bat" "superParts" "%imgDir%" || exit /b 1
call "%modulesDir%logger.bat" "%~nx0"  "获取动态分区"

set "activeSlot=%inActiveSlot%"
call "%modulesDir%logger.bat" "%~nx0"  "刷写物理分区到 %inActiveSlot% 卡槽"
call "%modulesDir%flash_images.bat" "%imgDir%" "%imgList%" "%superParts%" 0  || exit /b 1

echo.  
set "activeSlot=%inSlot%"
echo(    --------------------------------------------------------------------------------------------
echo(    刷写结束！  modem 如果失败不影响
echo.    
echo(    当前槽位:%activeSlot%     已刷物理分区到:%inActiveSlot%  
call "%modulesDir%end.bat" 11 "%~n0"

