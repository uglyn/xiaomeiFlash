@echo off
setlocal enabledelayedexpansion
chcp 936 >nul
call "%modulesDir%logger.bat" "%~nx0" "脚本启动"
call "%modulesDir%choose_file.bat" "imgFile" ".img文件" || exit /b 1
set "imgFile=!imgFile:"=!"
call "%modulesDir%logger.bat" "%~nx0"  "选择文件!imgFile!"
for %%f in ("%imgFile%") do set "baseName=%%~nf"
echo(     -------------------------------------------------------------------------------------------
echo(     [0]当前选择的文件：%baseName% 刷写模式fastbootD  
echo.
echo(     [1]请输入要刷入的分区:（如 boot、 init_boot、system 等）
echo.
echo(     [2]twrp(recovery.img) 不同手机可能刷入的分区不同
echo.
echo(     [3]注：想指定卡槽请加 _a/_b 后缀（如 boot_a、 init_boot_a、system_a等）
echo(     -------------------------------------------------------------------------------------------
set  "userPart=qq11066851"
echo(     [4]直接回车刷入%baseName%分区 
set /p "userPart=.    请输入要刷入的分区:" 
if "%userPart%"=="qq11066851"  set "userPart=%baseName%"
if /i not "%userPart%"=="%baseName%" (

echo(    --------------------------------------安全警告-------------------------------------------
echo(     [0]刷入的文件：%baseName%.img 
echo.
echo(     [1]刷入的分区：%userPart% 
echo.
echo(     [2] 文件名:%baseName%.img  和 %userPart%  不一致 
echo(    --------------------------------------安全警告-------------------------------------------
    set /p "confirm=.    输入 YES（全部大写继续,其他输入取消):"
    if /i not "!confirm!"=="YES" (
        echo(     操作已取消。
        call "%modulesDir%logger.bat" "%~nx0"  "用户取消刷写"
        call "%modulesDir%end.bat" 0
    )
)

call "%modulesDir%wait_fastboot_device.bat" fastboot || exit /b 1
call "%modulesDir%logger.bat" "%~nx0"  "重启到fastboot"

echo(%fastbootp% flash "%userPart% %imgFile%"
"%fastbootp%" flash "%userPart%" "%imgFile%"
if errorlevel 1 (
    call "%modulesDir%logger.bat" "%~nx0"  "刷写失败：%userPart%"
    echo(刷写失败
    goto exitb1
)
echo.
echo(%baseName% 刷写成功
call "%modulesDir%logger.bat" "%~nx0"  "刷写成功：%userPart%"
call "%modulesDir%end.bat" 0

:exitb1
call "%modulesDir%logger.bat" "%~nx0"  "异常退出"
echo( %~nx0异常退出 
call "%modulesDir%end.bat" 1