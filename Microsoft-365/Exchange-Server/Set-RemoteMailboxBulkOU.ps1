# Set-RemoteMailboxBulkOU.ps1

# Author: Tristan Hanks
# Created: 2025-10-17
# Modified: 2025-10-22
# Version: 1.0

# Description:
#   Prepares all users in a specified Active Directory OU for remote
#   mailboxes in Exchange Online. Bulk processes multiple users, clears
#   local mailbox attributes, configures email addresses, and sets Exchange
#   remote recipient attributes. Exports results to timestamped CSV file.

# Requirements:
#   - Active Directory PowerShell module
#   - Domain Administrator or Exchange Organization Management permissions
#   - Hybrid Exchange environment (on-prem AD + Exchange Online)

# Usage:
#   .\Set-RemoteMailboxBulkOU.ps1
#   (Script will prompt for required information)

# Parameters:
#   None (interactive prompts for all required information)

# Output:
#   - Console progress with color-coded status messages
#   - CSV export: MailboxMigration_Results_[timestamp].csv

# Note:
#   For single user processing, see Set-RemoteMailboxSingleUser.ps1


Import-Module ActiveDirectory

Write-Host "[INFO] Remote Mailbox Provisioning - Bulk OU Processing" -ForegroundColor Cyan
Write-Host "[INFO] This script prepares all users in an OU for Exchange Online remote mailboxes" -ForegroundColor Cyan
Write-Host ""

# Gather configuration information from user
$ouPath = Read-Host -Prompt "Please enter the OU Distinguished Name (e.g., OU=Users,OU=Redmond,DC=contoso,DC=com)"
$newdomain = Read-Host -Prompt "Please enter the new primary SMTP domain (e.g., contoso.com)"
$olddomain = Read-Host -Prompt "Please enter the old SMTP domain to keep as an alias (e.g., contoso.net)"
$tenant = Read-Host -Prompt "Please enter your tenant's primary domain (e.g., contoso)"

# Count users in the OU and confirm before proceeding
Write-Host "`n[INFO] Counting users in specified OU..." -ForegroundColor Cyan
$userCount = (Get-ADUser -Filter * -SearchBase $ouPath -SearchScope Subtree).Count
Write-Host "[INFO] Found $userCount user(s) in the specified OU." -ForegroundColor Yellow
Write-Host ""
$confirm = Read-Host "Do you want to proceed with bulk processing? (yes/no)"

if ($confirm -ne "yes") {
    Write-Host "[INFO] Operation cancelled by user." -ForegroundColor Red
    exit
}

# Get all users in the OU with required properties
Write-Host "`n[INFO] Retrieving user accounts..." -ForegroundColor Cyan
$users = Get-ADUser -Filter * -SearchBase $ouPath -SearchScope Subtree -Properties sAMAccountName

Write-Host "[INFO] Processing $($users.Count) users..." -ForegroundColor Green

# Initialize counters and results array
$successCount = 0
$errorCount = 0
$results = @()

# Process each user in the OU
foreach ($user in $users) {
    $sam = $user.sAMAccountName
    Write-Host "`n[INFO] Processing: $sam" -ForegroundColor Cyan

    try {
        # Clear local Exchange mailbox attributes
        Set-ADUser $sam -Clear msExchHomeServerName,homeMDB,msExchMailboxGuid -ErrorAction Stop

        # Set primary email address
        Set-ADUser $sam -EmailAddress "$sam@$newdomain" -ErrorAction Stop

        # Configure proxy addresses and target address
        Set-ADUser $sam -Replace @{
            proxyAddresses = @(
                "SMTP:$sam@$newdomain",    # Primary address (uppercase SMTP)
                "smtp:$sam@$olddomain"      # Secondary alias (lowercase smtp)
            );
            targetAddress = "SMTP:$sam@$tenant.mail.onmicrosoft.com"
        } -ErrorAction Stop

        # Set Exchange Online remote recipient attributes
        Set-ADUser $sam -Replace @{
            msExchRemoteRecipientType = 1           # ProvisionMailbox
            msExchRecipientTypeDetails = 2147483648 # RemoteUserMailbox
        } -ErrorAction Stop

        Write-Host "[SUCCESS] Successfully processed $sam" -ForegroundColor Green
        $successCount++

        # Get verification data for CSV export
        $verifyData = Get-ADUser $sam -Properties mail,proxyAddresses,targetAddress,msExchRemoteRecipientType,msExchRecipientTypeDetails
        $results += [PSCustomObject]@{
            sAMAccountName = $sam
            Mail = $verifyData.mail
            ProxyAddresses = $verifyData.proxyAddresses -join "; "
            TargetAddress = $verifyData.targetAddress
            msExchRemoteRecipientType = $verifyData.msExchRemoteRecipientType
            msExchRecipientTypeDetails = $verifyData.msExchRecipientTypeDetails
            Status = "Success"
        }

    } catch {
        Write-Host "[ERROR] Error processing $sam : $_" -ForegroundColor Red
        $errorCount++

        # Log error to results
        $results += [PSCustomObject]@{
            sAMAccountName = $sam
            Mail = "ERROR"
            ProxyAddresses = "ERROR"
            TargetAddress = "ERROR"
            msExchRemoteRecipientType = "ERROR"
            msExchRecipientTypeDetails = "ERROR"
            Status = "Failed: $_"
        }
    }
}

# Display summary statistics
Write-Host "`n========================================" -ForegroundColor Yellow
Write-Host "           PROCESSING SUMMARY" -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Yellow
Write-Host "Total users processed: $($users.Count)" -ForegroundColor White
Write-Host "Successful: $successCount" -ForegroundColor Green
Write-Host "Failed: $errorCount" -ForegroundColor Red
Write-Host "========================================" -ForegroundColor Yellow

# Export detailed results to timestamped CSV file
$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$exportPath = ".\MailboxMigration_Results_$timestamp.csv"
$results | Export-Csv -Path $exportPath -NoTypeInformation
Write-Host "`n[SUCCESS] Detailed results exported to: $exportPath" -ForegroundColor Cyan

# Display next steps
Write-Host "`n[WARNING] Please verify the results before proceeding" -ForegroundColor Yellow
Write-Host "`n[INFO] Next steps:" -ForegroundColor Cyan
Write-Host "  1. Review the exported CSV file for any errors" -ForegroundColor White
Write-Host "  2. Run a full Azure AD Connect sync (Start-ADSyncSyncCycle -PolicyType Delta)" -ForegroundColor White
Write-Host "  3. Wait 15-30 minutes for sync to complete" -ForegroundColor White
Write-Host "  4. Verify mailboxes appear in Exchange Online admin center" -ForegroundColor White
Write-Host "  5. Assign Microsoft 365 licenses to the users" -ForegroundColor White