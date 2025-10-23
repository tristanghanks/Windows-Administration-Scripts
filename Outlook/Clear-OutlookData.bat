@echo off
:: Clear-OutlookData.bat

:: Author: Tristan Hanks
:: Created: 2025-09-21
:: Modified: 2025-10-22
:: Version: 1.2

:: Description:
::   Comprehensive Outlook cleanup utility that removes Outlook profiles,
::   identity caches, credential tokens, and user data files. This resolves
::   common Outlook connectivity, authentication, and profile corruption
::   issues. Compatible with Outlook 2016, 2019, and Microsoft 365 Apps.

:: Requirements:
::   - MUST be run as Current User (NOT Administrator)
::   - Works with HKEY_CURRENT_USER registry hive
::   - Outlook 2016 or later

:: Usage:
::   Clear-OutlookData.bat
::   (Right-click > Run as current user, NOT Run as administrator)

:: Exit Codes:
::   0 - Cleanup completed successfully
::   1 - Script was run with Administrator privileges (incorrect context)


:: Credits:
::   - Privelege Escalation Checking method adapted from: https://github.com/TheBeardofKnowledge/Scripts-from-my-videos/tree/main/Script%20Elevation

:CheckPrivileges
    :: Check if the script is running with Administrator privileges
    net session >nul 2>&1
    if '%errorlevel%' neq '0' ( goto Start ) else ( goto HasAdminRights )

:HasAdminRights
    :: Script must NOT be run as Administrator - exit with error
    echo [ERROR] This script must be run as the Current User, not as Administrator.
    echo [INFO] Running as Administrator will target the wrong user profile and registry hive.
    echo [INFO] This script modifies HKEY_CURRENT_USER and user-specific folders.
    echo [INFO] Please re-run this script without Administrator privileges.
    pause
    exit /b 1

:Start
    :: Display welcome banner
    echo [WARNING] This script will delete all Outlook profiles and cached credentials.
    echo [WARNING] You will need to reconfigure Outlook after running this script.
    pause

:CloseOutlook
    :: Close Outlook if it is running
    echo [INFO] Closing Outlook (if running)...
    taskkill /f /im outlook.exe >nul 2>&1
    timeout /t 1 >nul

:CleanRegistry
    :: Delete Identity and Cache registry keys
    echo [INFO] Deleting Outlook registry keys...
    setlocal EnableExtensions

    :: Iterate through critical registry keys and delete them
    for %%K in (
        "HKCU\Software\Microsoft\Office\16.0\Common\Identity\Identities"
        "HKCU\Software\Microsoft\Office\16.0\Common\Identity\Profiles"
        "HKCU\Software\Microsoft\Office\16.0\Common\LanguageResources\LocalCache"
        "HKCU\Software\Microsoft\Office\16.0\Common\ServicesManagerCache\Identities"
        "HKCU\Software\Microsoft\Office\16.0\Outlook\Profiles"
    ) do (
        reg query "%%~K" >nul 2>&1
        if errorlevel 1 (
            echo [INFO] Registry key not found (already deleted or doesn't exist): %%~K
        ) else (
            reg delete "%%~K" /f >nul 2>&1
            echo [SUCCESS] Deleted registry key: %%~K
        )
    )

    :: Delete the DefaultProfile registry value
    reg query "HKCU\Software\Microsoft\Office\16.0\Outlook" /v DefaultProfile >nul 2>&1
    if errorlevel 1 (
        echo [INFO] DefaultProfile value not found (already deleted or doesn't exist)
    ) else (
        reg delete "HKCU\Software\Microsoft\Office\16.0\Outlook" /v DefaultProfile /f >nul 2>&1
        echo [SUCCESS] Deleted DefaultProfile registry value
    )

    endlocal
:CleanFolders
    :: Delete user files and folders containing identity data
    echo [INFO] Deleting Outlook data folders...
    setlocal EnableExtensions

    :: Iterate through critical folders and delete them
    for %%D in (
        "%APPDATA%\Microsoft\Outlook"
        "%LOCALAPPDATA%\Microsoft\Outlook"
        "%LOCALAPPDATA%\Packages\Microsoft.AAD.BrokerPlugin_cw5n1h2txyewy\AC\TokenBroker\Accounts"
        "%LOCALAPPDATA%\Temp\Outlook Logging"
    ) do (
        if exist "%%~D" (
            echo [INFO] Deleting folder: "%%~D"
            attrib -r -s -h "%%~D" /s /d >nul 2>&1
            rd /s /q "%%~D" >nul 2>&1
            echo [SUCCESS] Folder deleted: "%%~D"
        ) else (
            echo [INFO] Folder not found (already deleted or doesn't exist): "%%~D"
        )
    )

    endlocal

    :: Display completion message
    echo [INFO] Outlook cleanup completed successfully.
    pause
    exit /b 0