@echo off
:: Install-M365FromUNCPath.bat

:: Author: Tristan Hanks
:: Created: 2025-10-16
:: Modified: 2025-10-22
:: Version: 1.0

:: Description:
::   Installs Microsoft 365 Apps for enterprise and Microsoft Teams from a
::   network UNC share using Office Deployment Tool and Configuration.xml.
::   Designed for deployment across multiple workstations from central file
::   server.

:: Requirements:
::   - Administrator privileges (auto-elevates if not running as admin)
::   - Network access to \\server\share$ share
::   - Files on network share:
::     - setup.exe (Office Deployment Tool from https://aka.ms/odt)
::     - Configuration.xml (Create via https://config.office.com)
::     - teamsbootstrapper.exe (from https://aka.ms/newTeamsBulkInstall)

:: Usage:
::   Install-M365FromUNCPath.bat

:: Exit Codes:
::   0 - Installation completed successfully
::   1 - Missing dependencies or installation failure

:: Credits:
::   - Privelege Escalation method adapted from: https://github.com/TheBeardofKnowledge/Scripts-from-my-videos/tree/main/Script%20Elevation

:: Set the locations for setup.exe, Configuration.xml, and teamsbootstrapper.exe
set "SETUP=\\server\share$\Dependencies\setup.exe"
set "CONFIG=\\server\share$\Dependencies\*.xml"
set "TEAMS=\\server\share$\Dependencies\teamsbootstrapper.exe"

:CheckForElevation
    :: Check for Administrator privileges
    net file 1>nul 2>nul
    if %errorlevel% neq 0 ( goto ElevateSession ) else ( goto SessionElevated )

:ElevateSession
    :: Not elevated, so re-run with elevation
    echo [INFO] Requesting administrator privileges...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b

:SessionElevated
    goto DisplayWelcomeMessage

:DisplayWelcomeMessage
    :: Display script information and verify dependencies
    echo Microsoft 365 Network Installation Script
    echo [INFO] Checking for required dependencies on network share...
    goto CheckForSetupExe

:CheckForSetupExe
    :: Verify setup.exe exists on network share
    if not exist "%SETUP%" (
        echo [ERROR] setup.exe missing from network share.
        echo [INFO] Expected path: %SETUP%
        pause
        exit /b 1
    ) else (
        echo [SUCCESS] setup.exe dependency found.
        goto CheckForConfigurationXml
    )

:CheckForConfigurationXml
    :: Verify Configuration.xml exists on network share
    if not exist "%CONFIG%" (
        echo [ERROR] Configuration.xml missing from network share.
        echo [INFO] Expected path: %CONFIG%
        pause
        exit /b 1
    ) else (
        echo [SUCCESS] Configuration.xml found.
        goto CheckForTeamsBootstrapperExe
    )

:CheckForTeamsBootstrapperExe
    :: Verify teamsbootstrapper.exe exists on network share
    if not exist "%TEAMS%" (
        echo [ERROR] teamsbootstrapper.exe missing from network share.
        echo [INFO] Expected path: %TEAMS%
        pause
        exit /b 1
    ) else (
        echo [SUCCESS] teamsbootstrapper.exe dependency found.
        goto StartInstallation
    )

:StartInstallation
    :: Calculate current time for display
    setlocal EnableDelayedExpansion
    for /f "tokens=1-3 delims=:." %%A in ("%time: =%") do (
        set "HH=%%A"
        set "MM=%%B"
        set "SS=%%C"
    )

    :: Determine AM/PM and adjust hour for 12-hour format
    if %HH% geq 12 (
        set "AMPM=PM"
        if %HH% gtr 12 set /A "HH-=12"
    ) else (
        set "AMPM=AM"
        if %HH% equ 0 set "HH=12"
    )
    :: Handle single-digit hours for consistent formatting
    if %HH% lss 10 set "HH=0%HH%"

    :: Display installation start message
    echo   Starting Microsoft 365 installation...                                      
    echo   This may take a while if there is an existing Microsoft Office or           
    echo   Microsoft 365 installation.                                                 
    echo   Time Started: %HH%:%MM%:%SS% %AMPM%                                                   
    echo   Estimated Time: ~10-90 minutes                                              
    endlocal
    goto StartM365Installation

:StartM365Installation
    :: Execute Office Deployment Tool with Configuration.xml from network share
    echo [INFO] Running Office Deployment Tool from network share...
    for %%f in ("%CONFIG%") do (
        "%SETUP%" /configure "%%f" 1>nul 2>nul
        if %errorlevel% neq 0 (
            color cf
            echo [ERROR] Microsoft 365 installation failed.
            pause
            exit /b 1
        ) else (
            echo [SUCCESS] Microsoft 365 installation succeeded.
            goto StartTeamsInstallation
        )
    )

:StartTeamsInstallation
    :: Install Microsoft Teams from network share
    echo [INFO] Starting Microsoft Teams installation...
    "%TEAMS%" -p 1>nul 2>nul
    if %errorlevel% neq 0 (
        color cf
        echo [ERROR] Microsoft Teams installation failed.
        pause
        exit /b 1
    ) else (
        echo [SUCCESS] Microsoft Teams installation succeeded.
        goto FinishInstallation
    )

:FinishInstallation
    :: Display completion message                                                           
    echo   Microsoft 365 and Microsoft Teams installations finished successfully!      
    echo   This window will close automatically in 5 minutes. Feel free to press       
    echo   any key to close this window, or click the 'X' in the top right of the      
    echo   window to close.                                                                                                                                  
    echo   Next Steps:                                                                 
    echo       - Open any Microsoft 365 app ^(e.g. Microsoft Word^).                     
    echo       - Sign in with your Microsoft 365 account.                              
    echo       - Click the button to sign into 'All Apps' when prompted to do so.      
    timeout 300
    exit /b 0
