# Set-DGAuthoritativeSMTP.ps1

# Author: Tristan Hanks
# Created: 2025-10-21
# Modified: 2025-10-22
# Version: 1.0

# Description:
#   Adds a secondary SMTP address (email alias) to a Distribution Group

# Requirements:
#   - Run from an Exchange Server

# Usage:
#   1. Run the script: .\Set-DGAuthoritativeSMTP.ps1
#   2. Follow prompts to enter email address and new primary domain

# Parameters:
#   None (edit script directly to configure domain and exclusions)


$ProxyAddress = Read-Host "Enter the current email address (e.g., humanresources@example.com)"
$NewPrimaryDomain = Read-Host "Enter the new primary SMTP domain (e.g., contoso.com)"

# Resolve Distribution Group identity to ensure it exists
$dg = Get-DistributionGroup -Identity $ProxyAddress

if ($null -eq $dg) {
    Write-Host "[ERROR] No Distribution Group found for $ProxyAddress. Exiting." -ForegroundColor Red
    exit
}

$PrimaryDomain = ($ProxyAddress -replace '@.*$', "@$NewPrimaryDomain")

# Disable EAP if it's enabled
if ($dg.EmailAddressPolicyEnabled) {
    Write-Host "[INFO] Disabling Email Address Policy for $ProxyAddress" -ForegroundColor Cyan
    try {
        Set-DistributionGroup -Identity $ProxyAddress -EmailAddressPolicyEnabled $false
    }
    catch {
        Write-Host "[ERROR] Failed to disable email address policy for $ProxyAddress. Exiting." -ForegroundColor Red
        exit
    }
}

Write-Host "`n[INFO] Updating Distribution Group with email: $ProxyAddress" -ForegroundColor Cyan

# Change primary SMTP address if it's different
if ($dg.PrimarySmtpAddress -ne $PrimaryDomain) {
    try {
        Write-Host "[INFO] Changing primary SMTP address to: $PrimaryDomain" -ForegroundColor Cyan
        Set-DistributionGroup -Identity $dg.Identity -PrimarySmtpAddress $PrimaryDomain
    }
    catch {
        Write-Host "[ERROR] Failed to set new primary SMTP address for $ProxyAddress. Exiting." -ForegroundColor Red
        exit
    }
} else {
    Write-Host "[INFO] Primary SMTP address is already set to: $PrimaryDomain" -ForegroundColor Yellow
}

# Add old email address as secondary SMTP address if it's not already present
$aliases = (Get-DistributionGroup -Identity $dg.Identity).EmailAddresses
if ($aliases -notcontains "smtp:$ProxyAddress" -and $aliases -notcontains "SMTP:$ProxyAddress") {
    Write-Host "[INFO] Adding old email address as secondary SMTP address: $ProxyAddress" -ForegroundColor Cyan
    try {
        Set-DistributionGroup -Identity $dg.Identity -EmailAddresses @{ Add = "smtp:$ProxyAddress" }
        Write-Host "[SUCCESS] Added old email address as secondary SMTP address: $ProxyAddress" -ForegroundColor Green 
    }
    catch {
        Write-Host "[ERROR] Failed to add old email address as secondary SMTP address for $ProxyAddress." -ForegroundColor Red
        exit
    }
} else {
    Write-Host "[INFO] Old email address $ProxyAddress is already present as a secondary SMTP address" -ForegroundColor Yellow
}

Write-Host "`n[SUCCESS] Distribution Group update completed for email: $ProxyAddress" -ForegroundColor Green

# Verify changes
Get-DistributionGroup -Identity $ProxyAddress |
  Format-List PrimarySmtpAddress,WindowsEmailAddress,EmailAddressPolicyEnabled
Get-DistributionGroup -Identity $ProxyAddress | Select-Object -Expand EmailAddresses