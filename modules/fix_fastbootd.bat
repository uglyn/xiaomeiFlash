@echo off
setlocal enabledelayedexpansion
chcp 936 >nul
call "%modulesDir%logger.bat" "%~nx0" "脚本启动"
set "failure%~n0=%tempDir%failure%~n0.txt"
del "!failure%~n0!" 2>nul

set "skip%~n0=%tempDir%skip%~n0.txt"
del "!skip%~n0!" 2>nul

call "%modulesDir%logger.bat" "%~nx0脚本启动"
call "%modulesDir%choose_source.bat" "imgDir" "imglist" "线刷包或者卡刷包.img" || exit /b 1
set "imgDir=!imgDir:"=!"
set "fbfixList=%configDir%fastbootd.txt"
call "%modulesDir%wait_fastboot_device.bat" bootloader || exit /b 1
call "%modulesDir%logger.bat" "%~nx0"  "重启到bootloader"  "刷写列表%fbfixList%"
call "%modulesDir%flash_images.bat" "%imgDir%" "%fbfixList%" "" 0 || exit /b 1
call "%modulesDir%wait_fastboot_device.bat" "fastboot"  || exit /b 1
call "%modulesDir%logger.bat" "%~nx0"  "手机重启到fastboot"
echo(修复结束.
call "%modulesDir%end.bat" 0 "%~n0"