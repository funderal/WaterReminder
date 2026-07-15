@echo off
chcp 65001 >nul
title 饮水提示器
cd /d "%~dp0"
powershell.exe -WindowStyle Hidden -ExecutionPolicy Bypass -File "%~dp0WaterReminder.ps1"
