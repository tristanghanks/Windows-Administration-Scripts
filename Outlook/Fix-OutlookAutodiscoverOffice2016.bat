@echo off
:: Fix-OutlookAutodiscoverOffice2016.bat

:: Author: Tristan Hanks
:: Created: 2025-10-15
:: Modified: 2025-10-22
:: Version: 1.0

:: Description:
::   Adds a registry key to exclude Office 365 autodiscover endpoint in
::   Outlook 2016. This resolves autodiscover connectivity issues where
::   Outlook attempts to connect to O365 endpoints when it shouldn't.

:: Requirements:
::   - Outlook 2016 or later installed
::   - User context (modifies HKEY_CURRENT_USER)

:: Usage:
::   Fix-OutlookAutodiscoverOffice2016.bat


echo [INFO] Configuring Outlook 2016 to exclude Office 365 autodiscover endpoint...
reg add HKEY_CURRENT_USER\Software\Microsoft\Office\16.0\Outlook\AutoDiscover /t REG_DWORD /v ExcludeExplicitO365Endpoint /d 1

if %errorlevel% equ 0 (
    echo [SUCCESS] Registry key added successfully.
) else (
    echo [ERROR] Failed to add registry key.
)

exit /b %errorlevel%