@echo off
setlocal enabledelayedexpansion
chcp 936 >nul
title xiaomeiFlash
cd /d "%~dp0"
color 02
set "pd0Dir=%~dp0"
set "configDir=%pd0Dir%config\"
set "gptDir=%pd0Dir%gpt_both0\"
set "imagesDir=%pd0Dir%images\"
set "logsDir=%pd0Dir%logs\"
set "modulesDir=%pd0Dir%modules\"
set "tempDir=%pd0Dir%temp\"
set "toolsDir=%pd0Dir%tools\"
set "readbackDir=%pd0Dir%readback\"
set "workDir=%pd0Dir%work\"
mkdir "%pd0Dir%logs" 2>nul
mkdir "%pd0Dir%readback" 2>nul
mkdir "%pd0Dir%temp" 2>nul

for /d %%d in ("%toolsDir%*") do set "PATH=%%d;!PATH!"
set "adbp=adb"
set "ksudp=ksud"
set "fastbootp=fastboot"
set "lpmakep=lpmake"
set "payloadp=payload-dumper-go"
set "payloadrustp=payload_dumper"
set "simg2imgp=simg2img"
set "scutip=imgkit_scuti-windows-x64"
set "exerofsp=extract.erofs"
set "mkext4p=make_ext4fs"
set "mke2fsp=mke2fs"
set "e2fsdroidp=e2fsdroid"

set "today=%date:/=%"
set "today=%today::=%"
set "today=%today:\=%"
set "today=%today: =%"
set "today=%today:	=%"
set "logFile=%logsDir%%today%.log"
>> "%logFile%" echo([%time%] [%~nx0] 脚本启动

:menu
cls
echo.
%adbp% devices 2>nul | findstr /i "device$" >nul
if not errorlevel 1 (
    for /f "delims=" %%a in ('%adbp% shell getprop ro.product.model 2^>nul') do set "model_name=%%a"
    for /f "delims=" %%a in ('%adbp% shell getprop ro.build.display.id 2^>nul') do set "dev_name=%%a"
    for /f "delims=" %%a in ('%adbp% shell getprop ro.boot.slot_suffix 2^>nul') do set "slot_name=%%a"
) 
echo     Z.小美工具箱:%pd0Dir%  版本号:20261209 球球11066851 设备:!model_name! 固件:!dev_name! 卡槽:!slot_name! 
echo     -------------------------------------------------------------------------------------------------------------
echo     1.一键ROOT_TWRP[KSU方案]            2.手动刷写单个分区[img]         3.修复fastbootD模式
echo.
echo     4.合成super:默认卡槽A               5.查看手机super分区             6.[卡刷包.zip]解压提取分区
echo.
echo     7.刷物理分区到闲置卡槽[纯FBD]       8.刷super分区[自动重建分区表]   9.初始化super分区[修复super分区表]
echo.
echo     0.[卡]线刷包刷机:降级需格式化       A.禁用开机VB校验[注意版本]      B.重启手机[手机需正确连接电脑]
echo.
echo     C.一键回读AB包[等同卡刷包]          D.onLine在线解压提取[[未开发]   E.自由回读[含基带指纹.N.打开目录]
echo. 
echo     F.扩容super教程:极危险  G.使用说明  H.查找apk[所在分区路径]         I.基础包+OTA增量包合并到全量包[别拿来刷机]
echo.
echo     J.测试脚本  K.打包super_empty.img   L.解压img[erofs:ext]            M.骁龙通用刷机[未开发占位]
echo     -------------------------------------------------------------------------------------------------------------
echo     丨ADB 命令(可 ctrl+c 复制) 开机状态     丨Fastboot 命令(可 ctrl+v 粘贴) fastboot模式  丨
echo     丨adb reboot bootloader                 丨fastboot reboot bootloader                  丨重启到 Bootloader
echo     丨adb reboot fastboot                   丨fastboot reboot fastboot                    丨重启到 Fastbootd
echo     丨adb shell getprop ro.boot.slot_suffix 丨fastboot getvar current-slot                丨查看当前活动槽位
echo     丨[1]cmd失去光标焦点可能会卡住          丨fastboot flash init_boot init_boot.img      丨刷写init_boot分区[带路径]
echo     丨                                      丨fastboot erase frp                          丨安装包异常 擦除谷歌锁
echo     丨[2]不懂为何要换卡槽,禁止切换否则黑砖  丨fastboot set_active a或者b                  丨切换卡槽  
echo     丨                                      丨fastboot create-logical-partition odm_b 0   丨创建odm_b动态分区
echo     丨[3]切记.玩机第一件事备份[基带..指纹]  丨fastboot delete-logical-partition odm_b-cow 丨删除odm_b-cow快照
echo     -------------------------------------------------------------------------------------------------------------
set "choice=qq11066851"
set /p choice=输入[0-9 A-N]后 按回车键 [可直接.写.粘贴:adb.fastboot.payload等工具命令]:

if exist "%pd0Dir%toolbox_busy.lock" (
 start "工具箱锁定中" "%modulesDir%unlock.bat" &  goto menu
)

set "chk=!choice!"
set "choice=!choice:"=!"
>> "%logFile%" echo  [%time%][%~nx0] 用户输入:"!choice!"
:trim_space
if "%choice%"=="" goto menu
if "!choice:~0,1!"=="" (
    set "choice=!choice:~1!"
    goto trim_space
)
:lock
for %%i in (0 3 7 8 C E I ) do (
    if /i "!choice!"=="%%i" (
        type nul > "%pd0Dir%toolbox_busy.lock"
        del /f /s /q "%tempDir%*.*" >nul 2>&1
        goto %%i
    )
)
:unlock
for %%i in (1 2 4 5 6 9 A B D F G H J K L M N Z) do (
    if /i "!choice!"=="%%i" goto %%i
)
call "%modulesDir%check_device.bat"  !chk!
echo(两秒钟后继续....
timeout /t 2 >nul
goto menu

:working
:0
start "刷机工作台" "%modulesDir%flash_payload.bat"
goto menu
:1
start "ROOT工作台" "%modulesDir%root_twrp.bat"
goto menu
:2
start "手动刷写" "%modulesDir%manual_flash.bat"
goto menu
:3
start "修复FBD" "%modulesDir%fix_fastbootd.bat"
goto menu
:4
start "合成super" "%modulesDir%pack_super.bat"
goto menu
:5
start "查看super" "%modulesDir%showsuper.bat"
goto menu
:6
start "解压工作台" "%modulesDir%extract_payload.bat"
goto menu
:7
start "刷物理分区" "%modulesDir%flash_payload_partition.bat"
goto menu
:8
start "刷super分区" "%modulesDir%flash_super.bat"
goto menu
:9
start "初始化super" "%modulesDir%check_super.bat"
goto menu
:A
start "禁用VB校验" "%modulesDir%disable_avb.bat"
goto menu
:B
call "%modulesDir%wait_fastboot_device.bat" "reboot"
goto menu
:C
start "回读AB包" "%modulesDir%readback_ab.bat"
goto menu
:D
echo 还没写
goto menu
:E
start "自由回读" "%modulesDir%readback.bat"
goto menu
:F
start "" "%gptDir%"
goto menu
:G
start "" "%pd0Dir%使用方法.txt" & goto menu
:H
start "查找APK" "%modulesDir%findapkpath.bat"
goto menu
:I
start "合并OTA包" "%modulesDir%patch_payload.bat"
goto menu
:J
start "测试工作台" "%modulesDir%test.bat"
goto menu
:K
start "打包super_empty" "%modulesDir%pack_super_empty.bat"
goto menu
:L
start "解压IMG" "%modulesDir%work_project.bat"
goto menu
:M
echo 还没写 
goto menu
:N
start "" "%readbackDir%" 
goto menu
:Z
start "" "%pd0Dir%"
goto menu