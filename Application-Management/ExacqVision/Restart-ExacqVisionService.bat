@echo off
:: Restart-ExacqVisionService.bat

:: Author: Tristan Hanks
:: Created: 2025-10-15
:: Modified: 2025-10-17
:: Version: 1.0

:: Description:
::   Restarts the ExacqVision video surveillance service (exacqd.exe) with a
::   configurable 30-second wait between stopping and starting to ensure
::   proper service shutdown and resource cleanup.

:: Requirements:
::   - Administrator privileges (to stop/start services)
::   - ExacqVision Server installed at default path

:: Usage:
::   Restart-ExacqVisionService.bat

:: Exit Codes:
::   0 - Service restarted successfully
::   1 - Failed to stop or start the service

set "EXACQDNAME=exacqd.exe"
set "EXACQDPATH=C:\Program Files\exacqVision\Server\exacqd.exe"

:StopExacqVision
    :: Attempt to stop the ExacqVision service
    echo [INFO] Attempting to stop %EXACQDNAME% service...
    taskkill /im %EXACQDNAME% /f >nul 2>&1
    if %errorlevel% neq 0 (
        echo [ERROR] Failed to stop %EXACQDNAME% service or service not running.
        exit /b 1
    ) else (
        echo [SUCCESS] %EXACQDNAME% service stopped successfully.
        goto WaitBeforeRestart
    )

:WaitBeforeRestart
    :: Wait for service to fully terminate before restarting
    echo [INFO] Waiting 30 seconds before attempting to restart %EXACQDNAME%...
    timeout 30
    goto StartExacqVision

:StartExacqVision
    :: Start the ExacqVision service
    echo [INFO] Attempting to restart %EXACQDNAME%...
    start "" "%EXACQDPATH%"
    if %errorlevel% neq 0 (
        echo [ERROR] Failed to start %EXACQDNAME%.
        exit /b 1
    ) else (
        echo [SUCCESS] %EXACQDNAME% started successfully.
        exit /b 0
    )