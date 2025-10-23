# Add-M365EmailAliasBulk.ps1

# Author: Tristan Hanks
# Created: 2025-10-15
# Modified: 2025-10-22
# Version: 1.0

# Description:
#   Adds a secondary SMTP address (email alias) to all mailboxes in
#   Exchange Online. Includes an exclusion list for mailboxes that should
#   be skipped. Logs all operations to C:\temp for auditing purposes.

# Requirements:
#   - Exchange Online PowerShell module
#   - Connected Exchange Online session (Connect-ExchangeOnline)
#   - Exchange Administrator role

# Usage:
#   1. Connect to Exchange Online: Connect-ExchangeOnline
#   2. Edit the script to set your target domain (currently contoso.com)
#   3. Update the $ExcludeList array with mailboxes to skip
#   4. Run the script: .\Add-M365EmailAliasBulk.ps1
#   5. Review output log at C:\temp\Add-SMTP-Address.log

# Parameters:
#   None (edit script directly to configure domain and exclusions)


# Set the target alias domain to add
$AliasDomain = "contoso.com"  # Change this to the desired alias domain

# Start logging to transcript file
Write-Host "[INFO] Starting M365 bulk alias addition script" -ForegroundColor Cyan
Write-Host "[INFO] Log file: C:\temp\Add-SMTP-Address.log" -ForegroundColor Cyan

# Output will be saved to C:\temp
Start-Transcript -Path C:\temp\Add-SMTP-Address.log -Append

# Get all mailboxes from Exchange Online
Write-Host "[INFO] Retrieving all mailboxes from Exchange Online..." -ForegroundColor Cyan
$Mailboxes = Get-Mailbox -ResultSize Unlimited

# Define mailboxes to exclude from processing
$ExcludeList = @(
    "ExcludedMailboxes",
    "GoHereInQuotes",
    "WithCommas",
    "UntilTheLastOne"
)

# Filter out excluded mailboxes
$Mailboxes = $Mailboxes | Where-Object { $ExcludeList -notcontains $_.Alias }
Write-Host "[INFO] Found $($Mailboxes.Count) mailboxes to process (after exclusions)" -ForegroundColor Cyan

# Process each mailbox and add alias if not already present
Write-Host "`n[INFO] Processing mailboxes..." -ForegroundColor Cyan

foreach ($Mailbox in $Mailboxes) {

    # Search for the specified alias domain in the mailbox's existing addresses
    $SMTPAddress = $Mailbox.EmailAddresses | Where-Object { $_ -like "*@$AliasDomain" }

    # If the alias is not found, add it
    if (($SMTPAddress | Measure-Object).Count -eq 0) {

        # Build the new secondary SMTP address
        $Address = "$($Mailbox.Alias)@$AliasDomain"

        # Add the secondary email address to the mailbox
        # Remove the -WhatIf parameter after testing to actually make changes
        Set-Mailbox $Mailbox.DistinguishedName -EmailAddresses @{add = $Address } -WhatIf

        # Log the operation
        Write-Host "[SUCCESS] Adding $($Address) to $($Mailbox.Name) mailbox" -ForegroundColor Green
    } else {
        # Alias already exists, skip
        Write-Host "[INFO] Mailbox $($Mailbox.Name) already has alias with @$AliasDomain domain, skipping" -ForegroundColor Yellow
    }
}

Write-Host "`n[SUCCESS] Bulk alias addition completed" -ForegroundColor Green
Write-Host "[INFO] Review the transcript log for details: C:\temp\Add-SMTP-Address.log" -ForegroundColor Cyan

Stop-Transcript