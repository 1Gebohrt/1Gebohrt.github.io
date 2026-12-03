@echo off
rem 双击这个文件就能本地预览博客（等价于 powershell -File preview.ps1）
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0preview.ps1" %*
if errorlevel 1 pause
