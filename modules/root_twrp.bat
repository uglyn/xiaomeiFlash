@echo off
setlocal enabledelayedexpansion
chcp 936 >nul
mode con cols=100   lines=30
echo([%time%] [%~nx0]脚本启动
call "%modulesDir%logger.bat" "%~nx0" "脚本启动"

set "initBootImg=%imagesDir%root_twrp\init_boot.img"
set "twrpImg=%imagesDir%root_twrp\recovery.img"
set "KO_DIR=%toolsDir%kernelsu"


set "failure%~n0=%tempDir%failure%~n0.txt"
del "!failure%~n0!" 2>nul

set "skip%~n0=%tempDir%skip%~n0.txt"
del "!skip%~n0!" 2>nul

echo.
echo(    ------------------------------------请选择--------------------------------
echo.
echo(    [1] 只刷Root [需要原版init_boot.img]
echo.
echo(    [2] 刷写Root 和 TWRP    
echo.
echo(    [3] 只刷入TWRP
echo.
echo(    ------------------------------------请选择--------------------------------
choice /c 123 /n /m "请选择 [1/2/3]:"
set "sel=!errorlevel!"
if "!sel!"=="1" set "root_twrpFile=%configDir%init_boot.txt"
if "!sel!"=="2" set "root_twrpFile=%configDir%root_twrp.txt"
if "!sel!"=="3" set "root_twrpFile=%configDir%recovery.txt"
if not exist "!root_twrpFile!" (
    echo(找不到刷写配置文件: !root_twrpFile!
    call "%modulesDir%logger.bat" "%~nx0"  "缺失配置文件: !root_twrpFile!"
    goto exitb1
)
if "!sel!"=="1" goto onlyroot
if not exist "!twrpImg!" (
    echo(请将twrp更名为recovery.img并放入%imagesDir%root_twrp文件夹
    call "%modulesDir%logger.bat" "%~nx0"  "缺失文件twrp"
    goto exitb1
)
:onlyroot
if "!sel!"=="3" goto do_flash
if exist "%initBootImg%" (
    echo(检测到已有 init_boot.img，跳过修补步骤
    goto do_flash
)

call "%modulesDir%choose_file.bat" "userImg" "原版init_boot.img"
set "userImg=!userImg:"=!"

:manual_kmi
cls
echo(    ------------------------------------请选择--------------------------------
echo(    [1]请选择 KernelSU KMI 版本
echo(    [2]不同型号的内核版本可能不同，请根据实际显示选择对应的 KMI。
echo(    [3]例如：内核版本为 6.6.66-android15-8-... 则 KMI 为 android15-6.6
echo(    ------------------------------------请选择--------------------------------
set "index=0"
for %%f in ("%KO_DIR%\*.ko") do (
    set /a index+=1
    set "filename=%%~nf"
    set "kmi=!filename:_kernelsu=!"
    
    echo([!index!] !kmi!       
    set "kmi_!index!=!kmi!"
    set "ko_!index!=%%f"
)

if !index! equ 0 (
    echo([错误] 未找到任何 .ko 文件！
    goto exitb1
)
echo.
echo([*] 温馨提示：真我GT7 Pro 竞速版 请选择 [6] android15-6.6
echo([*] 请按数字键选择对应的 KMI 别选错了
echo([*] 只支持手机 不支持平板和电视

rem 动态拼接 choice 的选项（1 到 index），由于 choice 最多支持单字符，要求 ko 文件不超过 9 个
set "choice_options="
for /l %%i in (1,1,!index!) do set "choice_options=!choice_options!%%i"

choice /c !choice_options! /n /m "请按数字键选择 [1-!index!]: "

rem 直接把 errorlevel 当作用户按下的数字
set "choice=!errorlevel!"

for %%a in (!choice!) do (
    set "KMI=!kmi_%%a!"
    set "KO_FILE=!ko_%%a!"
)

:kmi_done
call "%modulesDir%usertimeout.bat" "使用 KMI：!KMI!" "内核模块: !KO_FILE!"
echo.
echo([*] 正在修补 !userImg! ...
echo.
"%ksudp%" boot-patch -b "!userImg!" --kmi !KMI! --module "!KO_FILE!" --out-name "%initBootImg%"
call "%modulesDir%logger.bat" "%~nx0"  "%ksudp% boot-patch -b !userImg! --kmi !KMI! --module !KO_FILE! --out-name %initBootImg%"
if errorlevel 1 (
    echo([错误] 修补失败！
    call "%modulesDir%logger.bat" "%~nx0"  "!userImg!修补失败"
    if exist "%initBootImg%" del "%initBootImg%" >nul   
    goto exitb1
)

call "%modulesDir%logger.bat" "%~nx0"  "修补完成，已输出到 %initBootImg%"
echo([*] 修补完成，输出文件：%initBootImg%


:do_flash
call "%modulesDir%logger.bat" "%~nx0"  "重启到bootloader  "
call "%modulesDir%wait_fastboot_device.bat" bootloader || exit /b 1

call "%modulesDir%flash_images.bat" "%imagesDir%root_twrp" "%root_twrpFile%" "" 0 "%~n0" || exit /b 1
call "%modulesDir%logger.bat" "%~nx0"  "刷写root twrp"
 
if "!sel!"=="3" (
    "%fastbootp%" reboot recovery 
     call "%modulesDir%end.bat" 0 "%~n0"
) 
move /y "!initBootImg!" "%imagesDir%root_twrp\ksu_patch_%today%.img" 
echo(已刷入 Root！ 请手动在手机上安装 Kernelsu.apk
start "已刷入Root" cmd /c "color 0c & mode con cols=40   lines=10 & echo(请手动在手机上安装 Kernelsu.apk & pause"
call "%modulesDir%end.bat" 11 "%~n0"

:exitb1
call "%modulesDir%logger.bat" "%~nx0"  "异常退出"
echo(%~nx0异常退出 
call "%modulesDir%end.bat" 1 
