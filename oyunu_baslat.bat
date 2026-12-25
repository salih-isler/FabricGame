@echo off
rem Fabric Game'i editoru acmadan baslatir. Cift tiklamak yeterli.
set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Links\godot.exe"
if not exist "%GODOT%" (
    echo Godot 4.8 bulunamadi. Kurulum: winget install GodotEngine.GodotEngine
    pause
    exit /b 1
)
start "" "%GODOT%" --path "%~dp0."