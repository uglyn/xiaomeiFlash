@echo off
setlocal enabledelayedexpansion
chcp 936 >nul
call "%modulesDir%logger.bat" "%~nx0" "脚本启动"
set "filep=filepath"
set "filefo=fileinfo"
if not "%~1"=="" set "filep=%~1"
if not "%~2"=="" set "filefo=%~2"
:loop
cls
echo.
echo.
echo(     ---------------------------- 拖入 [%filefo%]  文件-------------------------------------
echo.       
echo(      [0] win11 如果无法拖入 请先复制%filefo%文件，按shift 然后在cmd窗口右键粘贴
echo.
echo(      [1]请将%filefo%文件拖入此处下方（或手动输入完整路径）
echo.
echo(      [2]只能拖入 %filefo% 文件 不要拖入奇奇怪怪的文件
echo.
echo(      [3]这个工具箱  一般只用到.bin  .zip  .img 文件
echo.
echo(      [4]输入%filefo%文件的路径:
echo(     ----------------------------------------------------------------------------------------------
set "chooseFile=qq11066851"
set /p "chooseFile=.     [5]拖入之后按回车:"
set "chooseFile=!chooseFile:"=!"
setlocal DisableDelayedExpansion
if not "%chooseFile%"=="%chooseFile:!=%" (
    echo(   *******路径包含感叹号  ，无法安全处理，文件重命名或者换个目录
    call "%modulesDir%logger.bat" "%~nx0" "路径含感叹号，已拒绝"
    endlocal
    goto timeout
)
endlocal

if "!chooseFile!"=="" goto timeout
if not "!chooseFile:~1,1!"==":" goto timeout
if not exist "!chooseFile!"  goto timeout

if /i "!chooseFile:~-4!"==".lnk" (
    echo(   *******不支持快捷方式呀******** 
    call "%modulesDir%logger.bat" "%~nx0"  "不支持快捷方式:!chooseFile!"
    goto timeout
)

rem 3. 提取属性，判断是否为文件 
set "attr="
for %%I in ("!chooseFile!") do set "attr=%%~aI"
if /I "%attr:~0,1%"=="d" (
    call "%modulesDir%logger.bat" "%~nx0"  "拦截文件夹:[!chooseFile!]"
    echo(   *******请不要拖入文件夹********
    goto timeout
)
call "%modulesDir%usertimeout.bat" "你选择的文件 !chooseFile!"
call "%modulesDir%logger.bat" "%~nx0"  "使用!chooseFile!"
endlocal & set "%filep%=%chooseFile%"
exit /b 0

:timeout
echo(   *******请拖入正确的文件******** 
call "%modulesDir%logger.bat" "%~nx0"  "请输入拖入正确的文件路径:!chooseFile!"
call "%modulesDir%usertimeout.bat" "!chooseFile!"
goto loop

:exitb1
call "%modulesDir%logger.bat" "%~nx0"  "异常退出"
echo( %~nx0异常退出 
pause
exit /b 1