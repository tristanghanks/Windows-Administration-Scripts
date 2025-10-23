@echo off
:: Deploy-FoxitPDFEditor.bat

:: Author: Tristan Hanks
:: Created: 2025-10-15
:: Modified: 2025-10-22
:: Version: 1.0

:: Description:
::   Silently installs Foxit PDF Editor from a network share with a
::   predefined license key. Configures Foxit as the default PDF viewer
::   and disables automatic updates.

:: Requirements:
::   - Access to \\server\share$\ network share
::   - Administrator privileges for system-wide installation

:: Usage:
::   Deploy-FoxitPDFEditor.bat

:: Exit Codes:
::   0 - Installation successful
::   Non-zero - Installation failed (returned by msiexec)

echo [INFO] Starting silent installation of Foxit PDF Editor...

:: Execute silent MSI installation with license key and configuration
msiexec /i "\\server\share$\FoxitPDFEditor.msi" KEYCODE="KEY-HERE" MAKEDEFAULT="1" REMOVENEWVERSION="1" AUTO_UPDATE="2" ADDLOCAL=ALL /qn

:: Check installation result
if %errorlevel% equ 0 (
    echo [SUCCESS] Foxit PDF Editor installed successfully.
) else (
    echo [ERROR] Installation failed with code %errorlevel%.
)

exit /b %errorlevel%