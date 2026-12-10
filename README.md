# ETG public scripts

Version 1.0 - 10/12/2026 - EquiTech Group

Scripts EquiTech Group needs to fetch anonymously, for example from Windows setup (OOBE) before a device has any credentials. Everything here is public.

Rules for this repo:

- No secrets, keys, tenant IDs, site IDs, customer names or customer data. Ever.
- Every script here has a reviewed copy in the private `etg365/etg-scripts` repo. Change it there first, then publish here.
- Changes by pull request, reviewed by a second person where possible: anything here can be run as SYSTEM or admin on customer devices.

## Scripts

| Script | Use | Run |
|---|---|---|
| `intune.ps1` (v1.2) | Register a device in Windows Autopilot from OOBE, then reboot once the profile is assigned. First use in a tenant needs Global Admin organisation consent for Microsoft Graph Command Line Tools | Shift+F10 at the region screen, `PowerShell`, then `Invoke-RestMethod -Uri "https://tinyurl.com/etg-autopilot" \| Invoke-Expression` (short link to the raw file) |
