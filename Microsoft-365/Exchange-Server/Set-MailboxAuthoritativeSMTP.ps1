# Set-DDGAuthoritativeSMTP.ps1

# Author: Tristan Hanks
# Created: 2025-10-21
# Modified: 2025-10-22
# Version: 1.0

# Description:
#   Adds a secondary SMTP address (email alias) to a Mailbox

# Requirements:
#   - Run from an Exchange Server

# Usage:
#   1. Run the script: .\Set-MailboxAuthoritativeSMTP.ps1
#   2. Follow prompts to enter email address and new primary domain

# Parameters:
#   None (edit script directly to configure domain and exclusions)


$ProxyAddress = Read-Host "Enter the current email address (e.g., john@example.com)"
$NewPrimaryDomain = Read-Host "Enter the new primary SMTP domain (e.g., contoso.com)"

# Resolve mailbox identity to ensure it exists
$mb = Get-Mailbox -Identity $ProxyAddress

if ($null -eq $mb) {
    Write-Host "[ERROR] No mailbox found for $ProxyAddress. Exiting." -ForegroundColor Red
    exit
}

$PrimaryDomain = ($ProxyAddress -replace '@.*$', "@$NewPrimaryDomain")

# Disable EAP if it's enabled
if ($mb.EmailAddressPolicyEnabled) {
    Write-Host "[INFO] Disabling Email Address Policy for $ProxyAddress" -ForegroundColor Cyan
    try {
        Set-Mailbox -Identity $ProxyAddress -EmailAddressPolicyEnabled $false
    }
    catch {
        Write-Host "[ERROR] Failed to disable email address policy for $ProxyAddress. Exiting." -ForegroundColor Red
        exit
    }
}

Write-Host "`n[INFO] Updating mailbox for user with email: $ProxyAddress" -ForegroundColor Cyan

# Change primary SMTP address if it's different
if ($mb.PrimarySmtpAddress -ne $PrimaryDomain) {
    try {
        Write-Host "[INFO] Changing primary SMTP address to: $PrimaryDomain" -ForegroundColor Cyan
        Set-Mailbox -Identity $mb.Identity -PrimarySmtpAddress $PrimaryDomain
    }
    catch {
        Write-Host "[ERROR] Failed to set new primary SMTP address for $ProxyAddress. Exiting." -ForegroundColor Red
        exit
    }
} else {
    Write-Host "[INFO] Primary SMTP address is already set to: $PrimaryDomain" -ForegroundColor Yellow
}

# Add old email address as secondary SMTP address if it's not already present
$aliases = (Get-Mailbox -Identity $mb.Identity).EmailAddresses
if ($aliases -notcontains "smtp:$ProxyAddress" -and $aliases -notcontains "SMTP:$ProxyAddress") {
    Write-Host "[INFO] Adding old email address as secondary SMTP address: $ProxyAddress" -ForegroundColor Cyan
    try {
        Set-Mailbox -Identity $mb.Identity -EmailAddresses @{ Add = "smtp:$ProxyAddress" }
        Write-Host "[SUCCESS] Added old email address as secondary SMTP address: $ProxyAddress" -ForegroundColor Green 
    }
    catch {
        Write-Host "[ERROR] Failed to add old email address as secondary SMTP address for $ProxyAddress." -ForegroundColor Red
        exit
    }
} else {
    Write-Host "[INFO] Old email address $ProxyAddress is already present as a secondary SMTP address" -ForegroundColor Yellow
}

Write-Host "`n[SUCCESS] Mailbox update completed for user with email: $ProxyAddress" -ForegroundColor Green

# Verify changes
Get-Mailbox -Identity $ProxyAddress |
  Format-List PrimarySmtpAddress,WindowsEmailAddress,EmailAddressPolicyEnabled
Get-Mailbox -Identity $ProxyAddress | Select-Object -Expand EmailAddresses