<#
.SYNOPSIS
    Registers a Windows device in Windows Autopilot from OOBE, then reboots once the
    Autopilot profile is assigned.

.DESCRIPTION
    Run at the "Is this the right country or region?" screen: Shift+F10, PowerShell, then
        Invoke-RestMethod -Uri "https://raw.githubusercontent.com/etg365/etg-public/main/intune.ps1" | Invoke-Expression

    Installs the NuGet provider, the Microsoft Graph module and Microsoft's
    Get-WindowsAutopilotInfo script from the PowerShell Gallery, uploads the device hardware
    hash to the tenant of the account you sign in with, then waits for Y before rebooting.

    Tenant: NOT pinned. The account you sign in with decides which tenant the device is
    registered in. Check you are signing in to the right customer's tenant.

    Contains no secrets, tenant IDs or customer data - it is published in a public repo.
    Reviewed copy: etg365/etg-scripts endpoint/install/autopilot/intune.ps1.

.NOTES
    Version:  1.1 - 10/12/2026 - EquiTech Group
              1.1 moved from chamberslad/etg to etg365/etg-public; fixed typos and menu paths.
    Requires: Internet from OOBE. An Intune Administrator or Global Admin account in the
              target tenant (consent to Microsoft Graph PowerShell on first use).
#>

Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope Process -Force
Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force
Install-Module Microsoft.Graph -Force
Connect-MgGraph -Scopes "DeviceManagementServiceConfig.ReadWrite.All"
## Log in with Intune Administrator account when prompted
Install-Script Get-WindowsAutopilotInfo -Force
Get-WindowsAutopilotInfo -Online

Write-Host "`nDevice hash uploaded." -ForegroundColor Green
Write-Host "Before pressing Y, confirm the following in the customer's Intune tenant:`n" -ForegroundColor Green

Write-Host "  STEP 1 - Confirm device has registered:" -ForegroundColor Cyan
Write-Host "    > Intune > Devices > Enrollment > Windows Autopilot > Devices" -ForegroundColor Green
Write-Host "    > Find this device by serial number and confirm it appears in the list`n" -ForegroundColor Green

Write-Host "  STEP 2 - Check profile assignment status:" -ForegroundColor Cyan
Write-Host "    > In the same view, check the 'Profile status' column" -ForegroundColor Green
Write-Host "    > If it shows 'Assigned' go to Step 4" -ForegroundColor Green
Write-Host "    > If it shows 'Pending' wait 5 mins and refresh - go to Step 3 if still Pending`n" -ForegroundColor Green

Write-Host "  STEP 3 - If still Pending, check the Autopilot group in Entra:" -ForegroundColor Cyan
Write-Host "    > Entra ID > Groups > find your Autopilot group" -ForegroundColor Green
Write-Host "    > Click Members - confirm this device appears in the group" -ForegroundColor Green
Write-Host "    > If not present, click Membership rules and check the rule is correct" -ForegroundColor Green
Write-Host "    > If the device is in the group, go to Intune > Devices > Enrollment > Windows Autopilot > Deployment profiles" -ForegroundColor Green
Write-Host "    > Open the profile > Assignments > confirm the Autopilot group is listed`n" -ForegroundColor Green

Write-Host "  STEP 4 - Ready to proceed:" -ForegroundColor Cyan
Write-Host "    > Profile status must show 'Assigned' before continuing" -ForegroundColor Green
Write-Host "    > Do NOT proceed if status is still Pending - the device will not enrol correctly`n" -ForegroundColor Green

Write-Host "When Profile status = Assigned, type Y and press Enter to reboot.`n" -ForegroundColor Yellow

do {
    $key = Read-Host
} while ($key -ne 'y')

Restart-Computer -Force
