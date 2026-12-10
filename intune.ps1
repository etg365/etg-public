<#
.SYNOPSIS
    Registers a Windows device in Windows Autopilot from OOBE, then reboots once the
    Autopilot profile is assigned.

.DESCRIPTION
    Run at the "Is this the right country or region?" screen: Shift+F10, PowerShell, then
        Invoke-RestMethod -Uri "https://tinyurl.com/etg-autopilot" | Invoke-Expression

    Installs the NuGet provider and Microsoft's Get-WindowsAutopilotInfo script from the
    PowerShell Gallery (Get-WindowsAutopilotInfo installs the Graph modules it needs), uploads
    the device hardware hash to the tenant of the account you sign in with, then waits for Y
    before rebooting. If the upload fails it stops and says so - it never shows the checklist
    after a failed upload.

    Tenant: NOT pinned. The account you sign in with decides which tenant the device is
    registered in. Check you are signing in to the right customer's tenant.

    Contains no secrets, tenant IDs or customer data - it is published in a public repo.
    Reviewed copy: etg365/etg-scripts endpoint/install/autopilot/intune.ps1.

.NOTES
    Version:  1.2 - 10/12/2026 - EquiTech Group
              1.2 calls Get-WindowsAutopilotInfo by full path (it is not on PATH at OOBE);
                  stops if the upload fails; one sign-in only (Get-WindowsAutopilotInfo connects
                  to Graph itself); no longer installs the full Microsoft.Graph module (slow);
                  adds timings and sign-in tips to the checklist.
              1.1 moved from chamberslad/etg to etg365/etg-public; fixed typos and menu paths.
    Requires: Internet from OOBE. An account in the target tenant with an Intune role that can
              import Autopilot devices (e.g. a workshop account). The first time in a tenant, a
              Global Admin must grant organisation consent to Microsoft Graph Command Line Tools
              for the scopes Get-WindowsAutopilotInfo requests.
#>

Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

Write-Host "`nInstalling Get-WindowsAutopilotInfo (can take a few minutes)..." -ForegroundColor Cyan
Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force | Out-Null
Install-Script -Name Get-WindowsAutopilotInfo -Force

$gwai = Join-Path $env:ProgramFiles 'WindowsPowerShell\Scripts\Get-WindowsAutopilotInfo.ps1'
if (-not (Test-Path $gwai)) {
    Write-Host "`nFAILED: Get-WindowsAutopilotInfo did not install ($gwai not found)." -ForegroundColor Red
    Write-Host "Check the device has internet, then run this script again." -ForegroundColor Red
    return
}

Write-Host "`nSign in with the customer's Autopilot / workshop account when prompted." -ForegroundColor Yellow
Write-Host "If asked 'Sign in to all apps and websites on this device?' choose 'No, this app only'." -ForegroundColor Yellow
Write-Host "If you see 'Approval required', cancel - a Global Admin must grant organisation consent first.`n" -ForegroundColor Yellow

$uploaded = $false
$transcript = Join-Path $env:TEMP 'etg-autopilot-upload.log'
try {
    # Transcript keeps the live progress on screen and lets us check the result afterwards
    Start-Transcript -Path $transcript -Force | Out-Null
    & $gwai -Online -ErrorAction Stop
} catch {
    Write-Host "`nFAILED: $($_.Exception.Message)" -ForegroundColor Red
} finally {
    Stop-Transcript | Out-Null
}
if ((Test-Path $transcript) -and (Select-String -Path $transcript -Pattern 'imported successfully' -Quiet)) { $uploaded = $true }

if (-not $uploaded) {
    Write-Host "`nThe device hash was NOT confirmed as uploaded. Do not reboot." -ForegroundColor Red
    Write-Host "Check the sign-in and permissions above, then run this script again." -ForegroundColor Red
    return
}

Write-Host "`nDevice hash uploaded." -ForegroundColor Green
Write-Host "Before pressing Y, confirm the following in the customer's Intune tenant:`n" -ForegroundColor Green

Write-Host "  TIMINGS - what to expect after the upload:" -ForegroundColor Cyan
Write-Host "    > Device appears in Autopilot: 2-3 minutes (the script waits for this)" -ForegroundColor Green
Write-Host "    > Device joins the Autopilot dynamic group: 1-5 minutes after import" -ForegroundColor Green
Write-Host "    > Profile status changes to 'Assigned': usually 10-20 minutes after import, can be 30+" -ForegroundColor Green
Write-Host "    > Click Sync on the Windows Autopilot devices page and refresh every few minutes`n" -ForegroundColor Green

Write-Host "  STEP 1 - Confirm device has registered:" -ForegroundColor Cyan
Write-Host "    > Intune > Devices > Enrollment > Windows Autopilot > Devices" -ForegroundColor Green
Write-Host "    > Find this device by serial number and confirm it appears in the list`n" -ForegroundColor Green

Write-Host "  STEP 2 - Check profile assignment status:" -ForegroundColor Cyan
Write-Host "    > In the same view, check the 'Profile status' column" -ForegroundColor Green
Write-Host "    > If it shows 'Assigned' go to Step 4" -ForegroundColor Green
Write-Host "    > If it shows 'Not assigned' or 'Pending', allow up to 20 minutes - go to Step 3 if no change`n" -ForegroundColor Green

Write-Host "  STEP 3 - If still not assigned, check the Autopilot group in Entra:" -ForegroundColor Cyan
Write-Host "    > Entra ID > Groups > find your Autopilot group" -ForegroundColor Green
Write-Host "    > Click Members - confirm this device appears in the group" -ForegroundColor Green
Write-Host "    > If not present, click Membership rules and check the rule is correct" -ForegroundColor Green
Write-Host "    > If the device is in the group, go to Intune > Devices > Enrollment > Windows Autopilot > Deployment profiles" -ForegroundColor Green
Write-Host "    > Open the profile > Assignments > confirm the Autopilot group is listed`n" -ForegroundColor Green

Write-Host "  STEP 4 - Ready to proceed:" -ForegroundColor Cyan
Write-Host "    > Profile status must show 'Assigned' before continuing" -ForegroundColor Green
Write-Host "    > Do NOT proceed if status is not Assigned - the device will not enrol correctly`n" -ForegroundColor Green

Write-Host "When Profile status = Assigned, type Y and press Enter to reboot.`n" -ForegroundColor Yellow

do {
    $key = Read-Host
} while ($key -ne 'y')

Restart-Computer -Force
