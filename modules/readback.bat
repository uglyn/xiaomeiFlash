@echo off
setlocal enabledelayedexpansion
chcp 936 >nul

echo([%time%] [%~nx0]脚本启动
call "%modulesDir%logger.bat" "%~nx0" "脚本启动"

call "%modulesDir%wait_fastboot_device.bat" "adb"  || exit /b 1

"%adbp%" shell "su -c ""id""" 2>nul | findstr "uid=0" >nul
if errorlevel 1 (
    echo(正在申请Shell Root 权限 请稍后....
    "%adbp%" shell "su -c 'ksud feature set adb_root 1'" 2>nul
     "%adbp%" shell "su -c 'killall adbd'" 2>nul
     timeout /t 3 >nul
     "%adbp%" shell "su -c ""id""" 2>nul | findstr "uid=0" >nul
      if errorlevel 1 (
         echo(未获取 Root 权限。请授权Shell Root权限
         goto exitb1
       )
)
echo.
echo([OK] 已获取 Root 权限。
call "%modulesDir%logger.bat" "%~nx0"  "[OK] 已获取 Root 权限"

call "%modulesDir%logger.bat" "%~nx0"  "获取卡槽"
call "%modulesDir%get_slot.bat"  || exit /b 1

for /f "delims=" %%a in ('%adbp% shell getprop ro.build.display.id 2^>nul') do set "dev_name=%%a"

:gen_dir
set "readbackOut=%readbackDir%%dev_name%_%activeSlot%_%random%\"
if exist "%readbackOut%" goto gen_dir
mkdir "%readbackOut%"
set "rbMark=!readbackOut!回读不完整说明书.txt"
>>"%rbMark%" echo(当你看到这个说明书,说明回读没有完成.

cls
echo.
echo.
echo( 正在获取分区....请稍后...
set "devPartList=%tempDir%dev_part.txt"
type nul > "%devPartList%"

rem 全部分区及统计数量
set "totalDevPartCount=0"
set "devPartRaw=%tempDir%dev_part_raw.txt"
type nul > "!devPartRaw!" 2>nul

"%adbp%" shell "su -c ""ls /dev/block/by-name/""" > "!devPartRaw!" 2>nul
for /f "usebackq delims=" %%P in ("!devPartRaw!") do (
    set "pname=%%P"
    set "pname=!pname: =!"
    if not "!pname!"=="" (
        >> "!devPartList!" echo(!pname!
        set /a totalDevPartCount+=1
    )
)

call "%modulesDir%logger.bat" "%~nx0"  "核心：读配置 匹配设备 写入 menuFile"
set "free_parts=%configDir%free_parts.txt"
if not exist "!free_parts!" (
    echo([错误] 找不到配置文件: !free_parts!
    goto exitb1
)

set "menuFile=%tempDir%menu_display.txt"
type nul > "!menuFile!"

set /a menuCount=0
if exist "!free_parts!" (
    for /f "usebackq delims=" %%P in ("!free_parts!") do (
        set "base=%%P"
        set "base=!base: =!"
        set "base=!base:	=!"
        if not "!base!"=="" (
            for /f "usebackq delims=" %%A in ("!devPartList!") do (
                set "realPart=%%A"
                if "!realPart!"=="!base!" (
                    set /a menuCount+=1
                    >> "!menuFile!" echo(!menuCount!^|!realPart!^|!base!
                ) else if "!realPart:~0,-2!"=="!base!" (
                    set /a menuCount+=1
                    >> "!menuFile!" echo(!menuCount!^|!realPart!^|!base!
                )
            )
        )
    )
)

if !menuCount! equ 0 (
    echo([错误] 配置文件 free_parts.txt 里没有一个分区能在设备上找到。
    goto exitb1
)

call "%modulesDir%logger.bat" "%~nx0"  "动态计算专属选项的序号"
set /a opt_common = !menuCount! + 1
set /a opt_all = !menuCount! + 2

:show_menu
cls
echo.
echo(--------------------------以下为常用分区--------------------------------------
echo(分区配置文件: !free_parts!  
echo(回读保存目录: !readbackOut!
echo(----------------------------------------------------------------------------------

set "lastBase="
for /f "usebackq tokens=1,2,3 delims=|" %%A in ("!menuFile!") do (
    if not "%%C"=="!lastBase!" (
        if defined lastBase echo.
        set "lastBase=%%C"
    )
    <nul set /p "=[%%A]%%B "
)
echo.
echo([!opt_common!]回读常用分区[!menuCount!]个
echo([!opt_all!]回读设备全部分区[!totalDevPartCount!]个
echo(----------------------------------------------------------------------------------
echo([输入回读分区序号空格隔开，如 1 2 6] 当前卡槽:!activeSlot!   每个卡槽数据不同
echo(----------------------------------------------------------------------------------
set "sel="
set /p "sel=输入序号回读[H返回首页]: "
if /i "!sel!"=="H" exit /b 0
if "!sel!"=="" goto show_menu
set "sel=!sel:，= !"
set "sel=!sel:,= !"
set "processList="

rem ================= 核心分流：全部化为纯分区名放入 processList =================
if "!sel!"=="!opt_common!" (
    call "%modulesDir%logger.bat" "%~nx0"  "用户选择：全读常用分区"
    for /f "usebackq tokens=2 delims=|" %%P in ("!menuFile!") do (
        set "processList=!processList! %%P"
    )
    goto start_readback
)

if "!sel!"=="!opt_all!" (
    call "%modulesDir%logger.bat" "%~nx0"  "用户选择：全读设备全部分区"
    for /f "usebackq delims=" %%P in ("!devPartList!") do (
        set "processList=!processList! %%P"
    )
    goto start_readback
)

rem =======================================================
rem 如果上面两个都没命中，说明用户输入了具体的数字
rem =======================================================
call "%modulesDir%logger.bat" "%~nx0"  "用户选择：指定序号回读"
for %%N in (!sel!) do (
    for /f "usebackq tokens=1,2 delims=|" %%A in ("!menuFile!") do (
        if "%%A"=="%%N" set "processList=!processList! %%B"
    )
)

:start_readback
if not defined processList (
    call "%modulesDir%usertimeout.bat" "没有有效分区"
    goto show_menu
)

set /a okCount=0
set /a failCount=0

rem 直接遍历纯净的分区名列表
for %%N in (!processList!) do (
    echo(----------------------------------------------------------------------------------------------------
    echo.
    set "pname=%%N"
    echo(正在回读: !pname!
    set "pnameMark=!readbackOut!!pname!回读失败,已经损坏.txt"
    >>!pnameMark! echo(当你看到这个文件说明!pname!.img回读失败,!pname!.img已经损坏...
    echo 回读说明:"!pnameMark!" 
    set "saveFile=!readbackOut!!pname!.img"
    set "remoteImg=/data/local/tmp/readback_tmp.img"
    call "%modulesDir%logger.bat" "%~nx0"  "获取!pname!真实大小"
    set "sizeTmp=%tempDir%size_tmp.txt"
    type nul > "!sizeTmp!" 2>nul
    "%adbp%" shell "su -c ""blockdev --getsize64 /dev/block/by-name/!pname!""" > "!sizeTmp!" 2>nul
    set "targetSize="
    for /f "usebackq delims=" %%S in ("!sizeTmp!") do set "targetSize=%%S"
    set "targetSize=!targetSize: =!"
    set "targetSize=!targetSize:	=!"

    if not defined targetSize (
        echo([失败] 无法获取真实大小。
        goto :fail_cleanup
    )
    if "!targetSize!"=="0" (
        echo([失败] 无法获取真实大小。
        goto :fail_cleanup
    )

    "%adbp%" shell "su -c ""dd if=/dev/block/by-name/!pname! of=!remoteImg! bs=4096""" >nul 2>&1
    echo(%adbp% pull !remoteImg! !saveFile! 
    "%adbp%" pull "!remoteImg!" "!saveFile!"

    set "localSize=0"
    if exist "!saveFile!" (
        for %%F in ("!saveFile!") do set "localSize=%%~zF"
    )

    rem 直接对比电脑端拉回来的文件 和 真实分区大小
    if not "!localSize!"=="!targetSize!" (
        echo([失败] 传输中断或备份失败，电脑端: !localSize!，手机真实: !targetSize!
        call "%modulesDir%logger.bat" "%~nx0"  "!pname!.img电脑端: !localSize!，手机真实: !targetSize!"
        goto :fail_cleanup
    )  
    set /a okCount+=1
    echo([!okCount!] !pname!回读[成功]  手机内部大小: !targetSize!  电脑本地大小: !localSize! 字节  大小校验OK!
    call "%modulesDir%logger.bat" "%~nx0"  "!pname!回读[成功]  电脑端大小: !localSize!，手机真实大小: !targetSize!"
    "%adbp%" shell "su -c ""rm -f !remoteImg!""" >nul 2>&1
     if exist "!pnameMark!" del "!pnameMark!" >nul 2>&1

)
echo.
if exist "%rbMark%" del "%rbMark%" >nul 2>&1
echo(============================================================
echo(本次执行完毕。成功: !okCount! 个
set "rbinfo=!readbackOut!回读说明.txt"
>>%rbinfo% echo(所有分区已完整回读.
echo !processList! >>%rbinfo%
>>%rbinfo% echo(成功: "!okCount!" 个
>>%rbinfo% echo(活动卡槽和系统: 系统:"%dev_name%" 活动卡槽:"!activeSlot!"
>>%rbinfo% echo(回读目录:"!readbackOut!"
echo(============================================================

:end
if defined devPartRaw if exist "!devPartRaw!" del "!devPartRaw!" >nul 2>&1
if defined sizeTmp if exist "!sizeTmp!" del "!sizeTmp!" >nul 2>&1
del "!devPartList!" >nul 2>&1
del "!menuFile!" >nul 2>&1
echo 回读保存目录: "!readbackOut!"
call "%modulesDir%end.bat" 0

:fail_cleanup
if defined sizeTmp if exist "!sizeTmp!" del "!sizeTmp!" >nul 2>&1
echo(============================================================
echo([回读失败] 存在异常，正在清空文件夹...
"%adbp%" shell "su -c ""rm -f !remoteImg!""" >nul 2>&1
if exist "!readbackOut!" rd /s /q "!readbackOut:~0,-1!"
echo(已清空: !readbackOut!
call "%modulesDir%logger.bat" "%~nx0"  "[回读失败] 已清空文件夹"
echo(============================================================

:exitb1
call "%modulesDir%logger.bat" "%~nx0"  "异常退出"
echo( %~nx0异常退出 
call "%modulesDir%end.bat" 1