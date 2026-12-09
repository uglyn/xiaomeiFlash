@echo off
setlocal enabledelayedexpansion
chcp 936 >nul
echo([%time%] [%~nx0]脚本启动
call "%modulesDir%logger.bat" "%~nx0" "脚本启动"

set "failure%~n0=%tempDir%failure%~n0.txt"
del "!failure%~n0!" 2>nul

set "skip%~n0=%tempDir%skip%~n0.txt"
del "!skip%~n0!" 2>nul

set "excludeList=%tempDir%exclude_all.txt"
type nul > "%excludeList%" 2>nul

set "vbdisable=%configDir%vbdisable.txt"
set "specialList=%configDir%special.txt"

for %%F in ("%vbdisable%" "%specialList%") do (
    if not exist "%%~F" (
        echo([错误] 缺失配置文件: %%F
        call "%modulesDir%logger.bat" "%~nx0"  "缺失配置文件: %%F"
        goto exitb1
    )
)

call "%modulesDir%choose_source.bat" "imgDir" "imgList" "线刷包 或 卡刷包.img"  || exit /b 1
set "imgDir=!imgDir:"=!"
call "%modulesDir%logger.bat" "%~nx0"  "获取img来源"


call "%modulesDir%logger.bat" "%~nx0"  "等待设备进fastboot"
call "%modulesDir%wait_fastboot_device.bat" fastboot || exit /b 1

call "%modulesDir%logger.bat" "%~nx0"  "获取设备卡槽"
call "%modulesDir%get_slot.bat"   || exit /b 1
set "inSlot=%activeSlot%"
echo.
echo(               活动卡槽: %activeSlot%     闲置卡槽:%inActiveSlot% 刷机设备重启多次 莫慌
echo.
echo(               镜像目录: "!imgDir!"                选1 2都行 都是正常刷机   
echo(    --------------------------------------------------------------------------------------------
echo.
echo(    [1]单  刷  只刷活动卡槽:%activeSlot%    可以保留闲置卡槽物理分区
echo.
echo(    [2]AB通刷  同时刷写:%activeSlot% %inActiveSlot%两个卡槽    保证闲置卡槽物理有数据  
echo.
echo(    --------------------------------------------------------------------------------------------

choice /c 12 /n /m "请选择 [1/2]: "
set "mode=!errorlevel!"
echo.
echo(取消快照...
%fastbootp% snapshot-update cancel
call "%modulesDir%get_dynamic_partitions.bat" "superParts" "%imgDir%" || exit /b 1
call "%modulesDir%logger.bat" "%~nx0"  "获取动态分区"
copy "%superParts%" "%excludeList%" >nul
type "%specialList%" >> "%excludeList%"

:start
call "%modulesDir%logger.bat" "%~nx0"  "第一阶段：刷写super动态分区" 
call "%modulesDir%flash_images.bat" "%imgDir%" "%superParts%" "" 1 || exit /b 1
cls
echo.
echo(    -----------------------------------------------------------------------------------------------
echo(     第一阶段结束 [1/2]   共二阶段  设备重启多次 莫慌
echo.
echo(     [AB包 卡刷包] super逻辑分区 刷完
echo(    -----------------------------------------------------------------------------------------------
echo(     第一阶段如果全部失败请停止刷机  不影响fastboot
echo.
echo(     失败选择停止刷机 重刷原系统的super分区 用功能8补刷 或者完整刷机

timeout /t 5

call "%modulesDir%wait_fastboot_device.bat" bootloader || exit /b 1
call "%modulesDir%logger.bat" "%~nx0"  "等待设备进bootloader"

call "%modulesDir%flash_images.bat" "%imgDir%" "%specialList%" "" 3  || exit /b 1
call "%modulesDir%logger.bat" "%~nx0"  "第二阶段：刷写特殊分区到卡槽:%activeSlot%"

if "%mode%"=="1" goto onlya1
if not "%inActiveSlot%"=="" if /i not "%inActiveSlot%"=="%activeSlot%" (
set "activeSlot=%inActiveSlot%"
call "%modulesDir%flash_images.bat" "%imgDir%" "%specialList%" "" 3  || exit /b 1
call "%modulesDir%logger.bat" "%~nx0"  "第二阶段：刷写特殊分区到卡槽:%inActiveSlot%"
)

:onlya1
call "%modulesDir%logger.bat" "%~nx0"  "等待设备进fastboot"
call "%modulesDir%wait_fastboot_device.bat" "fastboot" || exit /b 1

set "activeSlot=%inSlot%"
call "%modulesDir%logger.bat" "%~nx0"  "第二阶段：刷写物理分区到 %activeSlot% 卡槽"
call "%modulesDir%flash_images.bat" "%imgDir%" "%imgList%" "%excludeList%" 0  || exit /b 1
call "%modulesDir%logger.bat" "%~nx0"  "禁用卡槽:%activeSlot% VB验证"
call "%modulesDir%flash_images.bat" "%imgDir%" "%vbdisable%" "" 2  || exit /b 1

if "%mode%"=="1" goto onlya2
if not "%inActiveSlot%"=="" if /i not "%inActiveSlot%"=="%activeSlot%" (
set "activeSlot=%inActiveSlot%"
call "%modulesDir%flash_images.bat" "%imgDir%" "%imgList%" "%excludeList%" 0  || exit /b 1
call "%modulesDir%logger.bat" "%~nx0"  "第二阶段：刷写物理分区到%inActiveSlot%卡槽"
call "%modulesDir%flash_images.bat" "%imgDir%" "%vbdisable%" "" 2  || exit /b 1
call "%modulesDir%logger.bat" "%~nx0"  "禁用卡槽:%inActiveSlot% VB验证"
)

:onlya2
%fastbootp% erase frp
set "activeSlot=%inSlot%"
echo.
echo(    --------------------------------------------------------------------------------------------
echo(     第二阶段结束.[2/2]  共二阶段 
echo.
echo(     刷机结束！当前槽位:%activeSlot%    如果降级请手动 格式化 手机
echo.
echo(     已经禁用 vbmeta vbmeta_system vbmeta_vendor 开机VB校验
call "%modulesDir%end.bat" 11 "%~n0"

:exitb1
call "%modulesDir%logger.bat" "%~nx0"  "异常退出"
echo( %~nx0异常退出 
call "%modulesDir%end.bat" 1
