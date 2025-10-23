@echo off
:: Clear-PrintSpoolerJobs.bat

:: Author: Tristan Hanks
:: Created: 2025-10-15
:: Modified: 2025-10-22
:: Version: 1.0

:: Description:
::   Clears stuck print jobs from the Windows print spooler by stopping the
::   spooler service, deleting all queued print files, and restarting the
::   service. This resolves issues with print jobs stuck in the queue.

:: Requirements:
::   - Administrator privileges (auto-elevates if not running as admin)

:: Usage:
::   Clear-PrintSpoolerJobs.bat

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
    :: Stop spooler service and clear all print jobs
    echo [INFO] Deleting stuck print jobs from spooler...
    net stop /y Spooler >nul 2>&1

    if %errorlevel% equ 0 (
        echo [SUCCESS] Print spooler service stopped.
    ) else (
        echo [WARNING] Failed to stop print spooler service.
    )

    :: Delete all files in the spooler directory
    del /s /q /f %systemdrive%\windows\system32\spool\printers\*.* >nul 2>&1
    echo [INFO] Print job files deleted.

    :: Restart the spooler service
    net start spooler >nul 2>&1

    if %errorlevel% equ 0 (
        echo [SUCCESS] Print spooler service restarted successfully.
    ) else (
        echo [ERROR] Failed to restart print spooler service.
    )

    exit /b %errorlevel%