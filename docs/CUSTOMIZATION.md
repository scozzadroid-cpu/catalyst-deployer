# Customization Guide

Advanced customization techniques for Catalyst Deployer.

## Overview

Catalyst Deployer is highly customizable. You can adapt it to virtually any deployment scenario by modifying the configuration and extending the script with custom functions.

## Configuration Customization

### Basic Customization

The simplest way to customize is through the `$Config` hashtable:

```powershell
$Config = @{
    AppName           = "Your Application"
    AppVersion        = "1.0.0"
    SetupFileName     = "your_setup.exe"
    SetupParameters   = "/s /norestart"
    # ... more settings
}
```

See [CONFIGURATION.md](CONFIGURATION.md) for all available options.

---

## UI Customization

### Custom Images

#### Application Icon

Replace or add a custom icon:

```powershell
$Config = @{
    IconFileName = "img\custom_icon.ico"
}
```

**Requirements:**
- Format: ICO, EXE, or DLL file
- Recommended size: 256x256 pixels
- Must be in the specified path relative to script

#### Background Image

Add a professional background:

```powershell
$Config = @{
    BackgroundImageFileName = "img\custom_background.png"
}
```

**Requirements:**
- Formats: PNG, JPG, BMP
- Recommended size: 760x760 pixels
- Image will be stretched to fill window

#### Logo Image

Include a company logo:

```powershell
$Config = @{
    LogoFileName = "img\company_logo.png"
}
```

**Tips:**
- Keep aspect ratio 2:1 (e.g., 400x200)
- Use transparent background (PNG)
- High DPI recommended (144+ DPI)

### Custom Text & Messages

```powershell
$Config = @{
    WindowTitle        = "Custom Installer Title"
    ActionButtonText   = "Start Installation"
    GuideButtonText    = "View Documentation"
    WaitText           = "Processing..."
    CompletionMessage  = "Installation complete! Your system is ready."
}
```

### Custom Color Scheme

Modify the `New-StyledButton` function:

```powershell
function New-StyledButton {
    param(
        [string]$Text,
        [System.Drawing.Point]$Location,
        [System.Drawing.Size]$Size,
        [scriptblock]$ClickAction
    )
    $button = New-Object System.Windows.Forms.Button
    $button.Text = $Text
    $button.Location = $Location
    $button.Size = $Size
    $button.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $button.FlatAppearance.BorderSize = 1
    
    # Customize these colors:
    $button.BackColor = [System.Drawing.Color]::FromArgb(0, 120, 215)      # Blue
    $button.ForeColor = [System.Drawing.Color]::White
    $button.FlatAppearance.MouseOverBackColor = [System.Drawing.Color]::FromArgb(0, 100, 195)
    $button.FlatAppearance.MouseDownBackColor = [System.Drawing.Color]::FromArgb(0, 80, 175)
    
    $button.Add_Click($ClickAction)
    return $button
}
```

**Color Examples:**

| Color | RGB Values |
|-------|-----------|
| Blue | `FromArgb(0, 120, 215)` |
| Green | `FromArgb(0, 150, 0)` |
| Red | `FromArgb(200, 0, 0)` |
| Orange | `FromArgb(255, 140, 0)` |
| Purple | `FromArgb(128, 0, 128)` |
| Dark Theme | `FromArgb(45, 45, 45)` |

---

## Function Customization

### Custom Pre-Installation Tasks

Add custom logic before installation:

```powershell
function Install-Software {
    Write-Log "Starting custom pre-installation tasks..."
    
    # Your custom pre-install tasks here
    if (Test-Path "C:\Config\settings.ini") {
        Write-Log "Found configuration file"
        # Process configuration
    }
    
    # Check for required dependencies
    $requiredApp = Get-WmiObject -Class Win32_Product | Where-Object { $_.Name -like "*Dependency*" }
    if (-not $requiredApp) {
        Show-ErrorMessage "Required software not found. Please install prerequisites."
        return
    }
    
    # Original installation code continues...
    Write-Log "Pre-installation tasks completed"
    
    $Script:ActionButton.Enabled = $false
    $Script:ActionButton.Text = $Config.WaitText
    
    # ... rest of installation code
}
```

### Custom Post-Installation Tasks

Add custom logic after installation:

```powershell
function Install-Software {
    # ... existing installation code ...
    
    Write-Log "Running post-installation tasks..."
    
    # Task 1: Copy additional files
    if (Test-Path ".\data\") {
        Copy-Item ".\data\*" "C:\Program Files\YourApp\" -Recurse -Force
        Write-Log "Data files copied"
    }
    
    # Task 2: Create shortcuts
    $desktop = [Environment]::GetFolderPath("Desktop")
    $shell = New-Object -ComObject WScript.Shell
    $link = $shell.CreateShortcut("$desktop\YourApp.lnk")
    $link.TargetPath = "C:\Program Files\YourApp\app.exe"
    $link.WorkingDirectory = "C:\Program Files\YourApp\"
    $link.Save()
    Write-Log "Desktop shortcut created"
    
    # Task 3: Configure application settings
    $regPath = "HKCU:\Software\YourApp"
    if (-not (Test-Path $regPath)) {
        New-Item -Path $regPath -Force | Out-Null
    }
    Set-ItemProperty -Path $regPath -Name "Version" -Value $Config.AppVersion
    Write-Log "Application settings configured"
    
    # ... rest of code
}
```

### Custom Uninstall Logic

Create custom uninstall procedures:

```powershell
function Uninstall-Software {
    Write-Log "Starting custom uninstallation..."
    
    # Pre-uninstall cleanup
    $appPath = "C:\Program Files\YourApp"
    if (Test-Path $appPath) {
        # Remove custom files
        Remove-Item "$appPath\custom_data\" -Recurse -Force -ErrorAction SilentlyContinue
        Write-Log "Custom data removed"
    }
    
    # Stop running processes
    Stop-Process -Name "YourApp" -Force -ErrorAction SilentlyContinue
    Write-Log "Application process stopped"
    
    # Standard uninstall method
    switch ($Config.UninstallMethod) {
        "GUID" { 
            $uninstallString = Get-UninstallString $Config.UninstallGUID
            if ($uninstallString) {
                $uninstallResult = Start-Process "cmd.exe" -ArgumentList "/c $uninstallString /quiet" -Wait -PassThru
                # ... handle result
            }
        }
        # ... other methods
    }
    
    # Post-uninstall cleanup
    Remove-Item "$env:APPDATA\YourApp" -Recurse -Force -ErrorAction SilentlyContinue
    Remove-ItemProperty "HKCU:\Software" -Name "YourApp" -ErrorAction SilentlyContinue
    Write-Log "Post-uninstall cleanup completed"
}
```

---

## Advanced Customization

### Conditional Installation Logic

```powershell
function Install-Software {
    # ... existing code ...
    
    # Check system requirements
    $osVersion = [System.Environment]::OSVersion.Version
    if ($osVersion.Major -lt 10) {
        Show-ErrorMessage "Windows 10 or later is required"
        return
    }
    
    # Check available disk space
    $drive = Get-PSDrive C
    if ($drive.Free -lt 5GB) {
        Show-ErrorMessage "At least 5GB of free disk space is required"
        return
    }
    
    # Check for conflicting applications
    $conflict = Get-WmiObject -Class Win32_Product | Where-Object { $_.Name -like "*Conflicting*" }
    if ($conflict) {
        $result = [System.Windows.Forms.MessageBox]::Show(
            "Conflicting software detected. Uninstall first?",
            "Confirmation",
            [System.Windows.Forms.MessageBoxButtons]::YesNo,
            [System.Windows.Forms.MessageBoxIcon]::Question
        )
        if ($result -eq "Yes") {
            # Uninstall conflicting app
        }
    }
    
    # Proceed with installation
    # ... rest of code
}
```

### Custom Logging

Extend logging functionality:

```powershell
function Write-Log {
    param(
        [string]$Message,
        [ValidateSet("Info", "Warning", "Error", "Success", "Debug")]
        [string]$Level = "Info",
        [string]$Category = "General"
    )
    
    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $logMessage = "[$timestamp] [$Level] [$Category] $Message"
    
    Write-Host $logMessage
    
    try {
        $logFile = Join-Path $Script:LogPath $Config.LogFileName
        Add-Content -Path $logFile -Value $logMessage -ErrorAction SilentlyContinue
        
        # Send to event log for enterprise monitoring
        Write-EventLog -LogName "Application" -Source "Catalyst-Deployer" `
            -EventId 1000 -EntryType $Level -Message $Message -ErrorAction SilentlyContinue
    } catch {
        # Silent fail for logging
    }
}
```

### Multi-Step Installation

```powershell
function Install-Software {
    Write-Log "Starting multi-step installation..."
    
    $steps = @(
        @{ Name = "Prerequisites"; Action = { Install-Prerequisites } },
        @{ Name = "Main Application"; Action = { Install-MainApp } },
        @{ Name = "Plugins"; Action = { Install-Plugins } },
        @{ Name = "Configuration"; Action = { Configure-Application } }
    )
    
    $completed = 0
    foreach ($step in $steps) {
        try {
            Write-Log "Running step: $($step.Name)"
            & $step.Action
            $completed++
            $progress = [Math]::Round(($completed / $steps.Count) * 100)
            Update-Progress -Percentage $progress -Status $step.Name
            Write-Log "Completed: $($step.Name)"
        } catch {
            Write-Log "Error in step $($step.Name): $_" "Error"
            Show-ErrorMessage "Installation failed at: $($step.Name)"
            return
        }
    }
    
    Write-Log "All installation steps completed"
}

function Install-Prerequisites {
    # Install prerequisites
}

function Install-MainApp {
    # Install main application
}

function Install-Plugins {
    # Install additional plugins
}

function Configure-Application {
    # Configure settings
}
```

---

## Integration Examples

### Integration with Active Directory

```powershell
function Get-ADUserInfo {
    try {
        $user = [System.Security.Principal.WindowsIdentity]::GetCurrent().User
        $objUser = [System.Security.Principal.SecurityIdentifier]::new($user).Translate([System.Security.Principal.NTAccount])
        Write-Log "Current user: $($objUser.Value)"
        return $objUser
    } catch {
        Write-Log "Could not retrieve AD information: $_"
    }
}
```

### Integration with SCCM/Intune Logs

```powershell
function Write-IntuneLogs {
    param([string]$Message, [string]$LogLevel = "Information")
    
    $intuneLogPath = "C:\ProgramData\Microsoft\IntuneManagementExtension\Logs"
    if (Test-Path $intuneLogPath) {
        $logFile = Join-Path $intuneLogPath "IntuneDeployment.log"
        Add-Content -Path $logFile -Value "[$(Get-Date)] [$LogLevel] $Message"
    }
}
```

### Integration with Azure Log Analytics

```powershell
function Send-LogAnalytics {
    param([string]$Message, [hashtable]$CustomData)
    
    $workspaceId = "YOUR_WORKSPACE_ID"
    $sharedKey = "YOUR_SHARED_KEY"
    
    $body = @{
        timestamp = Get-Date -Format 'o'
        computer = $env:COMPUTERNAME
        user = $env:USERNAME
        message = $Message
        customData = $CustomData
    } | ConvertTo-Json
    
    # Send to Log Analytics
    # ... implementation
}
```

---

## Best Practices for Customization

1. **Always test** custom code in a non-production environment
2. **Keep backups** of the original script before major modifications
3. **Document changes** with clear comments
4. **Use error handling** in all custom functions
5. **Log all custom actions** using Write-Log
6. **Maintain backward compatibility** where possible
7. **Test all uninstall scenarios** when customizing
8. **Validate user input** in custom prompts
9. **Use relative paths** for portability
10. **Consider performance impact** of custom code

---

## Debugging Customizations

### Enable Verbose Output

```powershell
$VerbosePreference = "Continue"
$DebugPreference = "Continue"
.\install.ps1 -Quick
```

### Test Individual Functions

```powershell
# Source the script without running it
. .\install.ps1

# Test individual functions
Get-InstallerConfig
Test-Prerequisites
Write-Log "Test message" "Info"
```

### Monitor Log Files

```powershell
# Real-time log monitoring
Get-Content "C:\ProgramData\Logs\Installation.log" -Wait
```

---

## Version Control for Customizations

Keep track of your customizations:

```powershell
# Add version comments to track changes
<#
.CHANGELOG
v5.2.0 - Base template from Catalyst Deployer
v5.2.1 - Added custom pre-installation tasks (2026-04-08)
v5.2.2 - Integrated with Azure Log Analytics (2026-04-09)
#>
```

---

For configuration options, see [CONFIGURATION.md](CONFIGURATION.md).  
For examples, see [EXAMPLES.md](EXAMPLES.md).  
For troubleshooting, see [TROUBLESHOOTING.md](TROUBLESHOOTING.md).
