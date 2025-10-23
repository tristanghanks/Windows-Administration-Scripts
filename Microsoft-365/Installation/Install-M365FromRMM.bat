@echo off
:: Install-M365FromRMM.bat

:: Author: Tristan Hanks
:: Created: 2025-10-16
:: Modified: 2025-10-22
:: Version: 1.0

:: Description:
::   Installs Microsoft 365 Apps for enterprise and Microsoft Teams using
::   file paths provided as command-line arguments. Designed for RMM
::   (Remote Monitoring & Management) agent integration and automated
::   deployment scenarios. Creates desktop shortcuts for all Office apps.

:: Requirements:
::   - Administrator privileges
::   - Three command-line arguments (file paths):
::     1. Path to setup.exe (Office Deployment Tool)
::     2. Path to Configuration.xml
::     3. Path to teamsbootstrapper.exe

:: Usage:
::   Install-M365FromRMM.bat "path\to\setup.exe" "path\to\config.xml" "path\to\teamsbootstrapper.exe"

:: Example:
::   Install-M365FromRMM.bat "\\server\share\setup.exe" "\\server\share\Configuration.xml" "\\server\share\teamsbootstrapper.exe"

:: Exit Codes:
::   0 - Installation completed successfully
::   1 - Missing arguments, files not found, or installation failure

:: Check if all three arguments are provided
if "%~1"=="" (
    echo [ERROR] Missing required arguments.
    echo Usage: %~nx0 [path-to-setup.exe] [path-to-config.xml] [path-to-teamsbootstrapper.exe]
    echo Example:
    echo   %~nx0 "\\server\share\setup.exe" "\\server\share\config.xml" "\\server\share\teamsbootstrapper.exe"
    exit /b 1
)
if "%~2"=="" (
    echo [ERROR] Missing required arguments.
    echo Usage: %~nx0 [path-to-setup.exe] [path-to-config.xml] [path-to-teamsbootstrapper.exe]
    exit /b 1
)
if "%~3"=="" (
    echo [ERROR] Missing required arguments.
    echo Usage: %~nx0 [path-to-setup.exe] [path-to-config.xml] [path-to-teamsbootstrapper.exe]
    exit /b 1
)

:: Assign arguments to variables
set "SETUP=%~1"
set "CONFIG=%~2"
set "TEAMS=%~3"
set "STARTMENU=C:\ProgramData\Microsoft\Windows\Start Menu\Programs"
set "PUBLICDESKTOP=C:\Users\Public\Desktop\"
set "DEFAULTDESKTOP=C:\Users\Default\Desktop\"

echo [INFO] Microsoft 365 RMM Installation Script
echo [INFO] Validating provided file paths...

:CheckForSetupExe
    :: Verify setup.exe exists at provided path
    if not exist "%SETUP%" (
        echo [ERROR] setup.exe not found at: %SETUP%
        exit /b 1
    ) else (
        echo [SUCCESS] setup.exe found at: %SETUP%
        goto CheckForConfigurationXml
    )

:CheckForConfigurationXml
    :: Verify Configuration.xml exists at provided path
    if not exist "%CONFIG%" (
        echo [ERROR] Configuration.xml not found at: %CONFIG%
        exit /b 1
    ) else (
        echo [SUCCESS] Configuration.xml found at: %CONFIG%
        goto CheckForTeamsBootstrapperExe
    )

:CheckForTeamsBootstrapperExe
    :: Verify teamsbootstrapper.exe exists at provided path
    if not exist "%TEAMS%" (
        echo [ERROR] teamsbootstrapper.exe not found at: %TEAMS%
        exit /b 1
    ) else (
        echo [SUCCESS] teamsbootstrapper.exe found at: %TEAMS%
        goto StartM365Installation
    )

:StartM365Installation
    :: Execute Office Deployment Tool with provided Configuration.xml
    echo [INFO] Starting Microsoft 365 installation...
    echo [INFO] This may take 10-90 minutes depending on system and existing installations.
    "%SETUP%" /configure "%CONFIG%" 1>nul 2>nul

    if %errorlevel% neq 0 (
        echo [ERROR] Microsoft 365 installation failed with error code %errorlevel%.
        exit /b 1
    ) else (
        echo [SUCCESS] Microsoft 365 installation completed successfully.
        goto StartTeamsInstallation
    )

:StartTeamsInstallation
    :: Install Microsoft Teams
    echo [INFO] Starting Microsoft Teams installation...
    "%TEAMS%" -p 1>nul 2>nul

    if %errorlevel% neq 0 (
        echo [ERROR] Microsoft Teams installation failed with error code %errorlevel%.
        exit /b 1
    ) else (
        echo [SUCCESS] Microsoft Teams installation completed successfully.
        goto SetUpShortcuts
    )

:SetUpShortcuts
    :: Create desktop shortcuts for Office applications
    echo [INFO] Setting up desktop shortcuts...

    for %%A in ("Access" "Excel" "OneDrive" "OneNote" "Outlook (classic)" "PowerPoint" "Publisher" "Word") do (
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
    echo [SUCCESS] All installations and configurations completed successfully.
    exit /b 0
