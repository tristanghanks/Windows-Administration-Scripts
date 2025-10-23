# Set-RemoteMailboxSingleUser.ps1

# Author: Tristan Hanks
# Created: 2025-10-17
# Modified: 2025-10-22
# Version: 1.0

# Description:
#   Prepares a single on-premises Active Directory user for a new remote
#   mailbox in Exchange Online. Clears local mailbox attributes, configures
#   email addresses and proxy addresses, and sets Exchange remote recipient
#   attributes for hybrid environments.

# Requirements:
#   - Active Directory PowerShell module
#   - Domain Administrator or Exchange Organization Management permissions
#   - Hybrid Exchange environment (on-prem AD + Exchange Online)

# Usage:
#   .\Set-RemoteMailboxSingleUser.ps1
#   (Script will prompt for required information)

# Parameters:
#   None (interactive prompts for all required information)

# Note:
#   For bulk processing of multiple users, see Set-RemoteMailboxBulkOU.ps1


Import-Module ActiveDirectory

Write-Host "[INFO] Remote Mailbox Provisioning - Single User" -ForegroundColor Cyan
Write-Host "[INFO] This script prepares an AD user for Exchange Online remote mailbox" -ForegroundColor Cyan
Write-Host ""

# Gather user information interactively
$sam = Read-Host -Prompt "Please enter the user's username (sAMAccountName only, no UPN or domain)"
$newdomain = Read-Host -Prompt "Please enter the new primary SMTP domain (e.g., contoso.com)"
$olddomain = Read-Host -Prompt "Please enter the old SMTP domain to keep as an alias (e.g., contoso.net)"
$tenant = Read-Host -Prompt "Please enter your tenant's primary domain (e.g., contoso)"

Write-Host "`n[INFO] Processing user: $sam" -ForegroundColor Cyan

# Clear local Exchange mailbox attributes
Write-Host "[INFO] Clearing local mailbox attributes..." -ForegroundColor Cyan
Set-ADUser $sam -Clear msExchHomeServerName,homeMDB,msExchMailboxGuid

# Set primary email address
Write-Host "[INFO] Setting primary email address to: $sam@$newdomain" -ForegroundColor Cyan
Set-ADUser $sam -EmailAddress "$sam@$newdomain"

# Configure proxy addresses (primary and secondary SMTP addresses)
Write-Host "[INFO] Configuring proxy addresses and target address..." -ForegroundColor Cyan
Set-ADUser $sam -Replace @{
    proxyAddresses = @(
        "SMTP:$sam@$newdomain",       # Primary address (uppercase SMTP)
        "smtp:$sam@$olddomain"         # Secondary alias (lowercase smtp)
    );
    targetAddress = "SMTP:$sam@$tenant.mail.onmicrosoft.com"
}

# Set Exchange Online remote recipient attributes
# These attributes tell Exchange Online to PROVISION a new mailbox (not migrate)
Write-Host "[INFO] Setting Exchange remote recipient attributes..." -ForegroundColor Cyan
Set-ADUser $sam -Replace @{
    msExchRemoteRecipientType = 1           # ProvisionMailbox
    msExchRecipientTypeDetails = 2147483648 # RemoteUserMailbox
}

# Verify configuration and display results
Write-Host "`n[SUCCESS] User configuration completed" -ForegroundColor Green
Write-Host "`n[INFO] Verification - Current user attributes:" -ForegroundColor Cyan

Get-ADUser $sam -Properties mail,proxyAddresses,targetAddress,msExchRemoteRecipientType,msExchRecipientTypeDetails |
    Select-Object mail,proxyAddresses,targetAddress,msExchRemoteRecipientType,msExchRecipientTypeDetails |
    Format-List

Write-Host "[WARNING] Please verify the above attributes are correct before proceeding" -ForegroundColor Yellow
Write-Host "[INFO] Next steps:" -ForegroundColor Cyan
Write-Host "  1. Run a full Azure AD Connect sync (Start-ADSyncSyncCycle -PolicyType Delta)" -ForegroundColor White
Write-Host "  2. Wait 15-30 minutes for sync to complete" -ForegroundColor White
Write-Host "  3. Verify mailbox appears in Exchange Online admin center" -ForegroundColor White
Write-Host "  4. Assign Microsoft 365 license to the user" -ForegroundColor White