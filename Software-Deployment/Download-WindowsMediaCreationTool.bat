@echo off
:: Download-WindowsMediaCreationTool.bat

:: Author: Tristan Hanks
:: Created: 2025-10-15
:: Modified: 2025-10-22
:: Version: 1.0

:: Description:
::   Downloads the Windows 10/11 Media Creation Tool from Microsoft and
::   launches it with preset parameters for creating Windows Pro x64
::   installation media. Automatically accepts EULA.

:: Requirements:
::   - Administrator privileges (auto-elevates if not running as admin)
::   - Internet connectivity to download from Microsoft servers
::   - curl.exe (included in Windows 10/11 by default)

:: Usage:
::   Download-WindowsMediaCreationTool.bat


:: Credits:
::   - Privelege Escalation method adapted from: https://github.com/TheBeardofKnowledge/Scripts-from-my-videos/tree/main/Script%20Elevation

:CheckPrivileges
    :: Check if the script is running with Administrator privileges
    net file 1>nul 2>nul
    if '%errorlevel%' == '0' ( goto Start ) else ( goto ElevateSession )

:ElevateSession
    :: Not elevated, so re-run with elevation
    echo [INFO] Requesting administrator privileges...
    powershell -Command "Start-Process cmd -ArgumentList '/c %~s0 %*' -Verb RunAs"
    exit /b

:Start
    :: Download Windows Media Creation Tool from Microsoft
    echo [INFO] Downloading Windows Media Creation Tool from Microsoft...
    curl -L https://go.microsoft.com/fwlink/?linkid=2156295 -o "mediacreationtool.exe"

    if %errorlevel% neq 0 (
        echo [ERROR] Failed to download Media Creation Tool.
        pause
        exit /b 1
    )

    echo [SUCCESS] Download completed.
    :: Launch Media Creation Tool with preset parameters
    echo [INFO] Launching Media Creation Tool...
    echo [INFO] Configuration: Windows Pro x64 installation media
    "mediacreationtool.exe" /Eula Accept /MediaArch x64 /MediaEdition Pro
    exit /b %errorlevel%