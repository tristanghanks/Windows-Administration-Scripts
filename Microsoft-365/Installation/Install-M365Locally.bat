@echo off
:: Install-M365Locally.bat

:: Author: Tristan Hanks
:: Created: 2025-10-16
:: Modified: 2025-10-22
:: Version: 1.0

:: Description:
::   Installs Microsoft 365 Apps for enterprise and Microsoft Teams from
::   local Dependencies folder using Office Deployment Tool and Configuration.xml.
::   Automatically creates desktop shortcuts for all installed Office apps.

:: Requirements:
::   - Administrator privileges (auto-elevates if not running as admin)
::   - Dependencies folder containing:
::     - setup.exe (Office Deployment Tool from https://aka.ms/odt)
::     - Configuration.xml (Create via https://config.office.com)
::     - teamsbootstrapper.exe (from https://aka.ms/newTeamsBulkInstall)

:: Usage:
::   Install-M365Locally.bat
::   (Dependencies must be in .\Dependencies\ subfolder)

:: Exit Codes:
::   0 - Installation completed successfully
::   1 - Missing dependencies or installation failure

:: Credits:
::   - Privelege Escalation method adapted from: https://github.com/TheBeardofKnowledge/Scripts-from-my-videos/tree/main/Script%20Elevation

:: Set the locations for setup.exe, Configuration.xml, and teamsbootstrapper.exe
set "SETUP=%~dp0\Dependencies\setup.exe"
set "CONFIG=%~dp0\Dependencies\*.xml"
set "TEAMS=%~dp0\Dependencies\teamsbootstrapper.exe"
set "STARTMENU=C:\ProgramData\Microsoft\Windows\Start Menu\Programs"
set "PUBLICDESKTOP=C:\Users\Public\Desktop\"
set "DEFAULTDESKTOP=C:\Users\Default\Desktop\"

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
    echo  Microsoft 365 Local Installation Script
    echo [INFO] Checking for required dependencies...
    goto CheckForSetupExe

:CheckForSetupExe
    :: Verify setup.exe exists
    if not exist "%SETUP%" (
        echo [ERROR] setup.exe missing from Dependencies folder.
        echo [INFO] Download from: https://aka.ms/odt
        pause
        exit /b 1
    ) else (
        echo [SUCCESS] setup.exe dependency found.
        goto CheckForConfigurationXml
    )

:CheckForConfigurationXml
    :: Verify Configuration.xml exists
    if not exist "%CONFIG%" (
        echo [ERROR] Configuration.xml missing from Dependencies folder.
        echo [INFO] Create via: https://config.office.com
        pause
        exit /b 1
    ) else (
        echo [SUCCESS] Configuration.xml found.
        goto CheckForTeamsBootstrapperExe
    )

:CheckForTeamsBootstrapperExe
    :: Verify teamsbootstrapper.exe exists
    if not exist "%TEAMS%" (
        echo [ERROR] teamsbootstrapper.exe missing from Dependencies folder.
        echo [INFO] Download from: https://aka.ms/newTeamsBulkInstall
        pause
        exit /b 1
    ) else (
        echo [SUCCESS] teamsbootstrapper.exe dependency found.
        goto GetTime
    )

:GetTime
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
    goto StartInstallation

:StartInstallation
    :: Display installation start message
    echo   Starting Microsoft 365 installation...
    echo   This may take a while if there is an existing Microsoft Office or
    echo   Microsoft 365 installation.
    echo   Time Started: %HH%:%MM%:%SS% %AMPM%
    echo   Estimated Time: ~10-90 minutes
    endlocal
    pause
    goto StartM365Installation

:StartM365Installation
    :: Execute Office Deployment Tool with Configuration.xml
    echo [INFO] Running Office Deployment Tool...
    for %%f in ("%CONFIG%") do (
        "%SETUP%" /configure "%%f" 1>nul 2>nul
        if %errorlevel% neq 0 (
            echo [ERROR] Microsoft 365 installation failed.
            pause
            exit /b 1
        ) else (
            echo [SUCCESS] Microsoft 365 installation succeeded.
            goto StartTeamsInstallation
        )
    )

:StartTeamsInstallation
    :: Install Microsoft Teams
    echo [INFO] Starting Microsoft Teams installation...
    "%TEAMS%" -p 1>nul 2>nul
    if %errorlevel% neq 0 (
        echo [ERROR] Microsoft Teams installation failed.
        pause
        exit /b 1
    ) else (
        echo [SUCCESS] Microsoft Teams installation succeeded.
        goto SetUpShortcuts
    )

:SetUpShortcuts
    :: Create desktop shortcuts for Office applications
    echo [INFO] Setting up desktop shortcuts...
    for %%A in ("Access" "Excel" "Outlook (classic)" "PowerPoint" "Publisher" "Word") do (
        if exist "%STARTMENU%\%%~A.lnk" (
            echo [INFO] Copying %%~A shortcut...
            xcopy "%STARTMENU%\%%~A.lnk" "%PUBLICDESKTOP%" /Y /Q >nul 2>&1
            xcopy "%STARTMENU%\%%~A.lnk" "%DEFAULTDESKTOP%" /Y /Q >nul 2>&1
        )
    )

    :: Create Teams URL shortcut
    echo [InternetShortcut] >> "%PUBLICDESKTOP%\Teams.url"
    echo URL="msteams://" >> "%PUBLICDESKTOP%\Teams.url"
    echo [InternetShortcut] >> "%DEFAULTDESKTOP%\Teams.url"
    echo URL="msteams://" >> "%DEFAULTDESKTOP%\Teams.url"
    echo [SUCCESS] Desktop shortcuts created.
    goto FinishInstallation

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