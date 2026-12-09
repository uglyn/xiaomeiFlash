@echo off
setlocal enabledelayedexpansion
chcp 936 >nul
echo([%time%] [%~nx0]脚本启动
call "%modulesDir%logger.bat" "%~nx0" "脚本启动"

set "imgDir=%~1"
set "flashListFile=%~2"
set "excludeFile=%~3"
set "isDynamic=%~4"
set "extraParam="
set "Slot="
if not "%activeSlot%"=="" set "Slot=_%activeSlot%"
if "!isDynamic!"=="2" set "extraParam=--disable-verity --disable-verification"

set "filed=%tempDir%filed.txt"
type nul > "!filed!" 2>nul

set "failureList=%tempDir%failure_list.txt"
del "!failureList!" 2>nul

set "skippedList=%tempDir%skipped_list.txt"
del "!skippedList!" 2>nul

set "flashListFile2=%tempDir%flashListFile2.txt"
type nul > "!flashListFile2!" 2>nul

set "excludeFile2=%tempDir%excludeFile2.txt"
type nul > "!excludeFile2!" 2>nul

for /f "usebackq delims=" %%A in ("!flashListFile!") do (
    set "line=%%A"
    set "line=!line: =!"
    set "line=!line:	=!"
    if not "!line!"=="" echo(!line!>> "!flashListFile2!"
)

copy "!flashListFile2!" "!filed!" >nul

if exist "!excludeFile!" (
  call "%modulesDir%logger.bat" "%~nx0"  "排除列表为空跳转start"
  for %%A in ("!excludeFile!") do if %%~zA equ 0 goto start
  for /f "usebackq delims=" %%A in ("!excludeFile!") do (
    set "line=%%A"
    set "line=!line: =!"
    set "line=!line:	=!"
    if not "!line!"=="" echo(!line!>> "!excludeFile2!"
  )

 call "%modulesDir%logger.bat" "%~nx0"  "过滤的分区："
 type "!excludeFile2!" >> "%logFile%"
 findstr /v /i /x /g:"!excludeFile2!" "!flashListFile2!">"!filed!"
 call "%modulesDir%logger.bat" "%~nx0"  "过滤后的分区:"
 type "!filed!" >> "%logFile%"
)

:start
call "%modulesDir%logger.bat" "%~nx0"  "调用 build_img_index 建立索引，根目录: %imgDir%"
call "%modulesDir%build_img_index.bat" "%imgDir%" "imgIndex" "!filed!"

rem ===== 一次性读取索引，生成变量 =====
for /f "usebackq tokens=1,* delims=|" %%A in ("!imgIndex!") do (
    set "idx_%%A=%%B"
)

set "total=0"
for /f "usebackq delims=" %%i in ("!filed!") do set /a total+=1

if "!total!"=="0" (
  call "%modulesDir%logger.bat" "%~nx0"  "警告：没有需要刷写的分区"
  echo( 警告：没有需要刷写的分区
  goto exitb1
)

echo.
if "!isDynamic!"=="0" echo(正在刷写物理分区
if "!isDynamic!"=="1" echo(正在刷写super分区
if "!isDynamic!"=="2" echo(正在禁用开机校验
if "!isDynamic!"=="3" echo(正在刷写特殊分区

call "%modulesDir%usertimeout.bat"  "%~nx0"  "共计需要刷写 !total! 个分区到卡槽:%activeSlot%" 
call "%modulesDir%logger.bat" "%~nx0"  "需要刷写 !total! 个分区到槽位 %activeSlot%"

set "cur=0"
set "failure=0"
set "success=0"
set "skipped=0"

for /f "usebackq delims=" %%i in ("%filed%") do (
  set /a cur+=1
  set "part=%%i"
  set "imgPath="
  set "skip=0"
  if defined idx_%%i set "imgPath=!idx_%%i!"
  echo.
  echo -------------------------------------------------------------------------------------------------------------
  echo([!cur!/!total!]: 刷写!part!分区 文件:!imgPath!
  call "%modulesDir%logger.bat" "%~nx0"  "[!cur!/!total!]: 刷写!part!分区" "文件:!imgPath!"
  if "!isDynamic!"=="1" (
    "%fastbootp%" delete-logical-partition "!part!_a-cow" 2>nul
    if errorlevel 1  call "%modulesDir%logger.bat" "%~nx0"  "删除 !part!_a-cow失败（可能不存在），继续..."
    "%fastbootp%" delete-logical-partition  "!part!_b-cow"  2>nul
    if errorlevel 1  call "%modulesDir%logger.bat" "%~nx0"  "删除 !part!_b-cow失败（可能不存在），继续..."
    if not "%activeSlot%"=="" (
    "%fastbootp%" create-logical-partition "!part!!Slot!" 0 2>nul
    if errorlevel 1 call "%modulesDir%logger.bat" "%~nx0"  "修复创建分区:!part!!Slot!失败（可能已存在），继续..."
    )
  )


  if not defined imgPath (
    echo(缺失文件: !part!.img
    call "%modulesDir%logger.bat" "%~nx0"  "!part!.img 文件缺失，跳过刷写"
    set /a skipped+=1
    echo(!part! >> "%skippedList%"
    echo(!part! >> "!skip%~5!"   
    set "skip=1"
  )

  if !skip! equ 0 (
    call "%modulesDir%logger.bat" "%~nx0"  "执行刷写:  %fastbootp% !extraParam! flash !part!!Slot! !imgPath!"
    echo(%fastbootp% !extraParam! flash !part!!Slot! "!imgPath!"
    "%fastbootp%" !extraParam! flash "!part!!Slot!" "!imgPath!"
    if errorlevel 1 (
      set /a failure+=1
      echo(分区 !part! 刷写失败 
      call "%modulesDir%logger.bat" "%~nx0"  "刷写 !part!!Slot! 失败."
      echo(!part! >> "%failureList%"
      echo(!part! >> "!failure%~5!"
    ) else (
      set /a success+=1
      set /a ing=!cur!*100/!total!
      echo(!part! 刷写成功[ !ing!%%]
      call "%modulesDir%logger.bat" "%~nx0"  "刷写 !part!!Slot! 成功."
    )
  )
)

echo.
echo(总计处理: !cur!个分区
echo(刷写成功: !success!个
echo(刷写失败: !failure!个
echo(更多请查看日志文件"[%logFile%]"
call "%modulesDir%logger.bat" "%~nx0"  "总计处理: !cur!个分区 刷写成功: !success!个 刷写失败: !failure!个"
if exist "%skippedList%" (
  echo(跳过[镜像不存在]: !skipped! 个
  type "%skippedList%"
  call "%modulesDir%logger.bat" "%~nx0"  "跳过（镜像不存在）: !skipped! 个"
  type "%skippedList%" >> "%logFile%"
  
)
if exist "%failureList%" (
  echo(失败的分区：!failure!个
  type "%failureList%"
  call "%modulesDir%logger.bat" "%~nx0"  " 失败分区:!failure!个"
  type "%failureList%" >> "%logFile%"
  timeout /t 5  >nul
)
timeout /t 1 >nul
exit /b 0

:exitb1
call "%modulesDir%logger.bat" "%~nx0"  "参数异常"
echo( %~nx0异常退出 
exit /b 1