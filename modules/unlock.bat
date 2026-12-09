@echo off
setlocal enabledelayedexpansion
chcp 936 >nul
    mode con cols=40   lines=10
    color 0c
    echo(  ---------工具箱已锁定--------
    echo.
    echo(  不能同时进行多个工作.....
    echo.
    echo(  有正在进行中的任务.....
    echo.
    echo(  或脚本上次异常退出.....
    echo(  ------------------------------
    set "unlock_c=qq11066851"
    set /p "unlock_c=输入字母C回车解除:"
    if /i "!unlock_c!"=="c" del "%pd0Dir%toolbox_busy.lock" 
    exit 