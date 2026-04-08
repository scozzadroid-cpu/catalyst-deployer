# Parameter Reference

Complete reference for all command-line parameters available in Catalyst Deployer.

## Overview

Catalyst Deployer supports multiple parameters to customize execution behavior:

```powershell
.\install.ps1 [-Silent] [-NoInteractive] [-Uninstall] [-Schedule] [-Quick] [-DisableCloseButton] [-LogPath <path>]
```

## Parameters

### `-Silent`

**Type:** Switch  
**Default:** Not set  
**Description:** Run installation in silent mode without GUI

Disables the graphical user interface and runs the installer silently. Useful for:
- Intune deployments
- Scripted/automated deployments
- Headless/server environments
- Command-line batch processing

**Usage:**
```powershell
.\install.ps1 -Silent
.\install.ps1 -Silent -Uninstall
```

**Behavior:**
- No GUI window displayed
- No user prompts shown
- Installation proceeds automatically
- Errors logged to file instead of message boxes
- Exit codes returned (0 = success, non-zero = error)

---

### `-NoInteractive`

**Type:** Switch  
**Default:** Not set  
**Description:** Disable all user interactions and confirmations

Prevents any user interaction beyond the initial launch. Useful for:
- Fully automated deployments
- CI/CD pipelines
- Group Policy deployments
- Batch installations

**Usage:**
```powershell
.\install.ps1 -NoInteractive -Silent
```

**Behavior:**
- No dialogs or prompts
- No close button
- No confirmation messages
- Continues regardless of errors
- Better with `-Silent` flag

**Note:** Often used together with `-Silent` for completely automated deployments.

---

### `-Uninstall`

**Type:** Switch  
**Default:** Not set (Install mode)  
**Description:** Run in uninstallation mode instead of installation

Switches the script to uninstall the application instead of installing it.

**Usage:**
```powershell
.\install.ps1 -Uninstall
.\install.ps1 -Uninstall -Silent
.\install.ps1 -Uninstall -Silent -NoInteractive
```

**Behavior:**
- Uses uninstall configuration instead of install
- Window title changes to "Software Uninstaller"
- Action button text changes to "Uninstall Software"
- Follows configured UninstallMethod
- Logs to Uninstallation.log instead of Installation.log

**Uninstall Methods Supported:**
1. **GUID** - Windows registry GUID uninstall
2. **MSI** - MSI file-based uninstall
3. **ProgramName** - Program name lookup in Control Panel
4. **Custom** - Custom uninstall command

---

### `-Schedule`

**Type:** Switch  
**Default:** Not set  
**Description:** Schedule installation for a future time

Schedules the installation instead of running immediately.

**Usage:**
```powershell
.\install.ps1 -Schedule
.\install.ps1 -Schedule -Silent
```

**Behavior:**
- Prompts user to select installation time
- Creates scheduled task in Windows Task Scheduler
- Installation runs at scheduled time with SYSTEM privileges
- Useful for non-intrusive deployments

**Typical Scenario:**
- User is working (interactive mode)
- Installation scheduled for off-hours or next boot
- Runs silently at scheduled time

---

### `-Quick`

**Type:** Switch  
**Default:** Not set  
**Description:** Fast mode with minimal GUI updates

Optimizes for performance by reducing GUI refresh frequency and debug logging.

**Usage:**
```powershell
.\install.ps1 -Quick
.\install.ps1 -Silent -Quick
```

**Behavior:**
- Reduces progress bar updates (every 10% only)
- Skips debug-level logging entries
- Faster script execution
- Less CPU/GUI overhead

**Useful For:**
- Slower systems
- Remote desktop sessions
- Virtual machines
- High-speed batch deployments

---

### `-DisableCloseButton`

**Type:** Switch  
**Default:** Not set (Close button shown)  
**Description:** Hide the close button on the installer window

Removes the close button (X) from the window title bar, forcing users to either complete or cancel the installation.

**Usage:**
```powershell
.\install.ps1 -DisableCloseButton
```

**Behavior:**
- Close button is not visible
- Users cannot close by clicking X
- Users must complete or click Cancel
- Prevents accidental window closure
- Window can still be closed via Alt+F4 or Task Manager

**Typical Scenario:**
- Critical enterprise deployments
- Enforced installations
- Preventing user interference

---

### `-LogPath <path>`

**Type:** String with value  
**Default:** `$env:TEMP\SoftwareInstaller.log`  
**Description:** Custom path for log files

Specifies a custom directory where log files will be stored.

**Usage:**
```powershell
.\install.ps1 -LogPath "C:\Logs"
.\install.ps1 -LogPath "C:\ProgramData\AppLogs" -Silent
.\install.ps1 -LogPath "\\network\share\logs" -Silent
```

**Default Behavior:**
- Logs stored in: `C:\ProgramData\Logs\`
- File named: `Installation.log` or `Uninstallation.log`
- Automatically rotated when exceeding LogMaxSize

**Custom Path Examples:**
```powershell
# Local custom directory
.\install.ps1 -LogPath "C:\Custom\Logs"

# Network share (requires permissions)
.\install.ps1 -LogPath "\\192.168.1.100\shared\logs"

# User-specific logs
.\install.ps1 -LogPath "$env:APPDATA\Logs\Installation"
```

**Behavior:**
- Directory created if it doesn't exist
- Requires write permissions
- Log files use standard naming convention
- Network paths supported if accessible

---

## Common Parameter Combinations

### Interactive Installation
```powershell
.\install.ps1
```

### Silent Installation (Intune/MDM)
```powershell
.\install.ps1 -Silent
```

### Full Automation (No Interaction)
```powershell
.\install.ps1 -Silent -NoInteractive
```

### Silent Uninstall
```powershell
.\install.ps1 -Uninstall -Silent
```

### Fast Silent Installation
```powershell
.\install.ps1 -Silent -Quick
```

### Custom Logging Location
```powershell
.\install.ps1 -Silent -LogPath "\\logserver\installer_logs"
```

### Scheduled Installation (For Later)
```powershell
.\install.ps1 -Schedule
```

### Enforce Installation (No Close Button)
```powershell
.\install.ps1 -DisableCloseButton
```

### Complete Automation with Custom Logs
```powershell
.\install.ps1 -Silent -NoInteractive -LogPath "C:\Deployments\Logs"
```

---

## Exit Codes

Catalyst Deployer returns standard exit codes:

| Code | Meaning | Description |
|------|---------|-------------|
| `0` | SUCCESS | Installation/uninstallation completed successfully |
| `1` | FAILURE | Installation/uninstallation failed |
| `2` | PARTIAL | Installation completed with warnings |
| `1602` | USER_CANCEL | User cancelled installation |
| `3010` | REBOOT_REQUIRED | Installation succeeded but reboot required |

**Usage in Scripts:**
```powershell
.\install.ps1 -Silent
if ($LASTEXITCODE -eq 0) {
    Write-Host "Installation successful"
} else {
    Write-Host "Installation failed with code: $LASTEXITCODE"
}
```

---

## Parameter Validation

### Valid Parameter Combinations

✅ **Allowed:**
```powershell
.\install.ps1                                          # Interactive install
.\install.ps1 -Silent                                 # Silent install
.\install.ps1 -Silent -Quick                          # Fast silent install
.\install.ps1 -Uninstall -Silent                      # Silent uninstall
.\install.ps1 -Silent -LogPath "C:\Logs"              # Custom log path
.\install.ps1 -Silent -NoInteractive                  # Full automation
```

❌ **Not Recommended:**
```powershell
.\install.ps1 -Schedule -NoInteractive                # Schedule needs user interaction
.\install.ps1 -Uninstall -Schedule                    # Can't schedule uninstall
.\install.ps1 -DisableCloseButton -Silent             # Close button meaningless in silent
```

---

## Using with Intune

### Win32 App Detection

When deploying via Intune, use this install command:

```
powershell.exe -ExecutionPolicy Bypass -File install.ps1 -Silent
```

**For Application Removal:**
```
powershell.exe -ExecutionPolicy Bypass -File install.ps1 -Uninstall -Silent
```

**With Custom Logging:**
```
powershell.exe -ExecutionPolicy Bypass -File install.ps1 -Silent -LogPath "C:\ProgramData\Intune\Logs"
```

---

## Using with Group Policy

### GPO Deployment Script

```powershell
# Group Policy logon script
$scriptPath = "\\domain\shares\scripts\install.ps1"
& $scriptPath -Silent -NoInteractive
```

---

## Troubleshooting Parameters

### Debug Mode

Enable verbose logging:
```powershell
$DebugPreference = "Continue"
.\install.ps1 -Silent
```

### Test Installation

Test without applying changes:
```powershell
.\install.ps1 -Quick  # Allows monitoring without full deployment
```

### Log Review

After installation, check logs:
```powershell
Get-Content "C:\ProgramData\Logs\Installation.log" -Tail 50
```

---

## Best Practices

1. **Always use `-Silent`** for unattended deployments
2. **Combine with `-NoInteractive`** for CI/CD pipelines
3. **Specify `-LogPath`** for centralized logging
4. **Use `-Quick`** on slower systems
5. **Test parameter combinations** before production
6. **Monitor exit codes** in automation scripts
7. **Verify `-LogPath` permissions** before deployment
8. **Use `-DisableCloseButton`** only for critical deployments

---

## Examples

### Batch Installation Script

```powershell
$apps = @(
    "Chrome",
    "Office365",
    "Teams"
)

foreach ($app in $apps) {
    Write-Host "Installing $app..."
    & ".\installers\$app\install.ps1" -Silent -LogPath "C:\Deployments\Logs"
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "$app installed successfully"
    } else {
        Write-Host "Failed to install $app - Exit code: $LASTEXITCODE"
    }
}
```

### Intune Detection Rule PowerShell Script

```powershell
# Detection script for Intune
$appPath = "C:\Program Files\YourApp\app.exe"
$regPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\{YOUR-GUID}"

if ((Test-Path $appPath) -or (Test-Path $regPath)) {
    Write-Host "Installed"
    exit 0
} else {
    exit 1
}
```

For detailed configuration options, see [CONFIGURATION.md](CONFIGURATION.md).
