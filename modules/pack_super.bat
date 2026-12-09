@echo off
setlocal enabledelayedexpansion
chcp 936 >nul
echo([%time%] [%~nx0]脚本启动
call "%modulesDir%logger.bat" "%~nx0" "脚本启动"
set "missingList="
set "hasMissing=0"
set "superSize=15569256448"
set "groupSize=15565062144"
set "superImg=%pd0Dir%super.img"
set "partInfoFile=%tempDir%part_sizes.txt"
type nul > "%partInfoFile%" 2>nul  
if exist "!superImg!" (
    echo(检测到已存在 super.img，跳过打包。
    call "%modulesDir%logger.bat" "%~nx0"  "检测到已存在 super.img，跳过打包"
    echo(只允许手机活动卡槽 A 刷写super.img
    goto exitb1
)
call "%modulesDir%choose_source.bat" "imgDir" "imglist" "卡刷包.img" || exit /b 1
set "imgDir=!imgDir:"=!"
call "%modulesDir%logger.bat" "%~nx0"  "卡刷包img目录:%imgDir%" 
call "%modulesDir%get_dynamic_partitions.bat" "superParts" "%imgDir%"  || exit /b 1
call "%modulesDir%logger.bat" "%~nx0"  "获取动态分区"
call "%modulesDir%build_img_index.bat" "%imgDir%" "imgIndex" "!superParts!" || exit /b 1
call "%modulesDir%logger.bat" "%~nx0"  " 建立索引，根目录: %imgDir% 配置:!superParts!"
for /f "usebackq tokens=1,* delims=|" %%A in ("!imgIndex!") do (
    set "idx_%%A=%%B"
)

rem --sparse
set "lpmakeCmd="!lpmakep!" --device-size %superSize% --metadata-size 65536 --metadata-slots 3 --virtual-ab --super-name super --group qti_dynamic_partitions_a:%groupSize% --group qti_dynamic_partitions_b:%groupSize%"

for /f "usebackq delims=" %%p in ("!superParts!") do (
    set "pName=%%p"
    set "pName=!pName: =!"
    set "pName=!pName:	=!"
    
    if not "!pName!"=="" (
        set "fileExists=0"
        set "imgFile="
 
        rem =====直接通过变量取值，不再遍历 imgIndex 和调 fallback =====
        for %%V in (!pName!) do set "imgFile=!idx_%%V!"

        if defined imgFile (
           echo( "!imgFile!" 
           if exist "!imgFile!"  set "fileExists=1
        )

        if !fileExists!==1 (
            for %%a in ("!imgFile!") do set "imgSize=%%~za"
            if "!imgSize!"=="" set "imgSize=0"
            set "size_a=0"
            set "size_b=0"
            >> "%partInfoFile%" echo(!pName!_a !imgSize!		!pName!_b !size_b!
            set "lpmakeCmd=!lpmakeCmd! --partition !pName!_a:readonly:!size_a!:qti_dynamic_partitions_a --partition !pName!_b:readonly:!size_b!:qti_dynamic_partitions_b"
            set "lpmakeCmd=!lpmakeCmd! --image=!pName!_a="!imgFile!""
        )

        if !fileExists!==0 (
            set "hasMissing=1"
            echo(!pName!
            pause 
            set "missingList=!missingList! !pName!.img"
        )
    )
)

if !hasMissing!==1 (
    echo(-----------------------------------------------------------------------------
    echo(错误：以下分区镜像文件不存在：
    echo("!missingList!"
    echo.
    echo(请将对应的 .img 文件放入以下目录:
    echo(  主目录: "%imgDir%"
    echo(-----------------------------------------------------------------------------
    call "%modulesDir%logger.bat" "%~nx0"  "缺失镜像文件: !missingList!"
    goto exitb1
)

set "lpmakeCmd=!lpmakeCmd! --output "!superImg!""
echo(super    各分区      大小：
type "%partInfoFile%"
echo(---------------------------------------------------------------------------------
echo.
echo(        super.img 总大小为 %superSize% 字节 
echo.
echo(        %pd0Dir% 至少保留 25GB 以上
echo(      -----------------------------------------------------------------------------
echo.
choice /c YN /t 10 /d N /m "按 Y 开始打包super，按 N 立即取消（10秒无操作自动取消）: "
if errorlevel 2 (
    echo(用户取消
    call "%modulesDir%logger.bat" "%~nx0"  "用户取消"
    call "%modulesDir%end.bat" 0
)

echo.
!lpmakeCmd!
if errorlevel 1 (
    echo(打包失败！
    call "%modulesDir%logger.bat" "%~nx0"  "打包失败"
    goto exitb1
) 
echo(    -----------------------------------------------------------------------------
echo.
echo(    打包成功！已生成 %pd0Dir%super.img
echo.
echo(    只允许手机活动卡槽为:A   刷写 super.img
echo.
echo(    -----------------------------------------------------------------------------
del "!imgIndex!" 2>nul
del "%partInfoFile%" 2>nul
call "%modulesDir%logger.bat" "%~nx0"  "打包成功，输出 %pd0Dir%super.img"
call "%modulesDir%end.bat" 0

:exitb1
call "%modulesDir%logger.bat" "%~nx0"  "异常退出"
echo( %~nx0异常退出 
call "%modulesDir%end.bat" 1
