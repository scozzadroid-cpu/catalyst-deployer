# Real-World Examples

Practical examples of Catalyst Deployer configurations for different scenarios.

## Example 1: Google Chrome Installation

```powershell
param(
    [switch]$Uninstall,
    [switch]$Silent
)

$Config = @{
    AppName                    = "Google Chrome"
    AppVersion                 = "125.0.0"
    AppVendor                  = "Google LLC"
    WindowTitle                = "Google Chrome Enterprise Installer"
    ActionButtonText           = if ($Uninstall) { "Uninstall Chrome" } else { "Install Chrome" }
    
    SetupFileName              = "ChromeEnterpriseBundle64.exe"
    SetupParameters            = "/s /i"
    
    UninstallMethod            = "GUID"
    UninstallGUID              = "{4DC1C0AF-3C4F-45C5-9B66-4FB14461692A}"
    
    EstimatedInstallMinutes    = 5
    RequiresReboot             = $false
    EnableGUI                  = $true
    AlwaysOnTop                = $true
}

# ... rest of script
```

**Usage:**
```powershell
# Interactive installation
.\install.ps1

# Silent installation (for Intune)
.\install.ps1 -Silent

# Uninstall
.\install.ps1 -Uninstall -Silent
```

---

## Example 2: Microsoft 365 Apps Installation

```powershell
param(
    [switch]$Uninstall,
    [switch]$Silent
)

$Config = @{
    AppName                    = "Microsoft 365 Apps"
    AppVersion                 = "2404"
    AppVendor                  = "Microsoft Corporation"
    WindowTitle                = "Microsoft 365 Apps for Enterprise"
    
    SetupFileName              = "setup.exe"
    SetupParameters            = "/configure deploy.xml"
    
    UninstallMethod            = "GUID"
    UninstallGUID              = "{90170407-6000-11D3-8CFE-0050048383C9}"
    
    EstimatedInstallMinutes    = 30
    RequiresReboot             = $false
    EnableGUI                  = $true
    CloseAppsCountdown         = 120
    BlockedProcesses           = @("excel", "winword", "powerpnt", "outlook")
    
    EnableCompletionMessage    = $true
    CompletionMessage          = "Microsoft 365 Apps installed successfully. Some applications may need to be restarted."
}

# ... rest of script
```

**Configuration file `deploy.xml`:**
```xml
<Configuration>
  <Add OfficeClientEdition="64">
    <Product ID="O365ProPlusRetail">
      <Language ID="en-us" />
    </Product>
  </Add>
  <Property Name="AUTOACTIVATE" Value="1" />
  <Property Name="FORCEAPPSHUTDOWN" Value="TRUE" />
</Configuration>
```

---

## Example 3: Graphics Driver Installation

```powershell
param(
    [switch]$Uninstall,
    [switch]$Silent
)

$Config = @{
    AppName                    = "NVIDIA Display Driver"
    AppVersion                 = "551.86"
    AppVendor                  = "NVIDIA Corporation"
    WindowTitle                = "NVIDIA Display Driver Installer"
    
    EnableDriverInstallation   = $true
    DriverFileName             = "nv_driver.inf"
    SetupFileName              = "setup.exe"
    SetupParameters            = "-s -n"
    
    UninstallMethod            = "GUID"
    UninstallGUID              = "{B2FE1952-0186-46C3-BAEC-A80737F75B14}"
    
    RequiresReboot             = $true
    EstimatedInstallMinutes    = 15
    CompletionMessage          = "NVIDIA Driver installed. Your computer will restart in 1 minute."
    
    AlwaysOnTop                = $true
    EnableBalloonNotifications = $true
}

# ... rest of script
```

---

## Example 4: Adobe Reader Installation

```powershell
param(
    [switch]$Uninstall,
    [switch]$Silent
)

$Config = @{
    AppName                    = "Adobe Acrobat Reader"
    AppVersion                 = "24.001.20629"
    AppVendor                  = "Adobe Inc."
    WindowTitle                = "Adobe Acrobat Reader Installation"
    
    SetupFileName              = "AdobeReader.exe"
    SetupParameters            = "/sAll /rs"
    GuideFileName              = "ReadmeFile.txt"
    EnableGuideButton          = $false
    
    UninstallMethod            = "GUID"
    UninstallGUID              = "{AC76BA86-7AD7-FFFF-7B44-AC0F074E4100}"
    
    EstimatedInstallMinutes    = 8
    RequiresReboot             = $false
    
    IconFileName               = "img\adobe.ico"
    BackgroundImageFileName    = "img\adobe_bg.png"
}

# ... rest of script
```

---

## Example 5: Custom Application (MSI-based)

```powershell
param(
    [switch]$Uninstall,
    [switch]$Silent
)

$Config = @{
    AppName                    = "Internal Business Tool"
    AppVersion                 = "3.2.1"
    AppVendor                  = "Internal IT Department"
    WindowTitle                = "Internal Business Tool - Installation"
    
    SetupFileName              = "BusinessTool.msi"
    SetupParameters            = "/quiet /norestart"
    
    UninstallMethod            = "MSI"
    UninstallMSIFile           = "C:\Program Files\BusinessTool\BusinessTool.msi"
    
    EstimatedInstallMinutes    = 12
    RequiresReboot             = $false
    EnableGUI                  = $true
    AlwaysOnTop                = $false
    
    ActionButtonText           = "Deploy Business Tool"
    CompletionMessage          = "Business Tool v3.2.1 has been deployed successfully."
}

# ... rest of script
```

---

## Example 6: Open Source Application (Uninstall by Name)

```powershell
param(
    [switch]$Uninstall,
    [switch]$Silent
)

$Config = @{
    AppName                    = "Visual Studio Code"
    AppVersion                 = "1.88.0"
    AppVendor                  = "Microsoft"
    WindowTitle                = "Visual Studio Code Setup"
    
    SetupFileName              = "VSCodeSetup-x64-1.88.0.exe"
    SetupParameters            = "/VERYSILENT /NORESTART"
    
    UninstallMethod            = "ProgramName"
    UninstallProgramName       = "Visual Studio Code"
    
    EstimatedInstallMinutes    = 5
    RequiresReboot             = $false
    
    IconFileName               = "img\vscode.ico"
}

# ... rest of script
```

---

## Example 7: Custom Uninstall String

```powershell
param(
    [switch]$Uninstall,
    [switch]$Silent
)

$Config = @{
    AppName                    = "Special Application"
    AppVersion                 = "1.0.0"
    WindowTitle                = "Special Application Installer"
    
    SetupFileName              = "setup.exe"
    SetupParameters            = "/install /silent"
    
    UninstallMethod            = "Custom"
    CustomUninstallString      = "C:\Program Files\SpecialApp\uninstall.exe /silent /cleanup"
    
    EstimatedInstallMinutes    = 10
}

# ... rest of script
```

---

## Example 8: Silent Intune Deployment

```powershell
param(
    [switch]$Uninstall,
    [switch]$Silent
)

$Config = @{
    AppName                    = "Enterprise Application"
    AppVersion                 = "2.5.0"
    AppVendor                  = "IT Department"
    WindowTitle                = "Enterprise Application"
    
    # Optimized for silent Intune deployment
    SetupFileName              = "setup.exe"
    SetupParameters            = "/s /norestart"
    
    UninstallMethod            = "GUID"
    UninstallGUID              = "{XXXXX-XXXXX-XXXXX-XXXXX-XXXXX}"
    
    # Logging is critical for Intune troubleshooting
    EnableAdvancedLogging      = $true
    LogMaxSize                 = 50MB
    
    # Silent mode settings
    RequiresReboot             = $false
    EstimatedInstallMinutes    = 5
    EnableGUI                  = $false
    
    # No notifications in Intune context
    EnableBalloonNotifications = $false
}

# Main Execution
try {
    Initialize-Environment
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    
    Write-Log "Intune deployment started"
    
    if ($Uninstall) { 
        Uninstall-Software 
    } else { 
        Install-Software 
    }
}
catch {
    Write-Log "CRITICAL ERROR: $_"
    exit 1
}
finally {
    Write-Log "Intune deployment completed"
    exit 0
}
```

**Intune Command Line:**
```
powershell.exe -ExecutionPolicy Bypass -File install.ps1 -Silent
```

---

## Example 9: Driver with Multiple Versions

```powershell
param(
    [switch]$Uninstall,
    [switch]$Silent,
    [string]$DriverVersion = "551"
)

$Config = @{
    AppName                    = "NVIDIA Driver $DriverVersion"
    AppVersion                 = $DriverVersion
    AppVendor                  = "NVIDIA Corporation"
    
    EnableDriverInstallation   = $true
    DriverFileName             = "driver_$($DriverVersion).inf"
    SetupFileName              = "setup_$($DriverVersion).exe"
    SetupParameters            = "-s -n"
    
    UninstallMethod            = "GUID"
    UninstallGUID              = "{B2FE1952-0186-46C3-BAEC-A80737F75B14}"
    
    RequiresReboot             = $true
    EstimatedInstallMinutes    = 20
}

# Usage:
# .\install.ps1 -DriverVersion "551"
# .\install.ps1 -DriverVersion "550"
```

---

## Example 10: Post-Installation Custom Script

```powershell
param(
    [switch]$Uninstall,
    [switch]$Silent
)

$Config = @{
    AppName                    = "App with Post-Install"
    AppVersion                 = "1.0.0"
    SetupFileName              = "setup.exe"
    SetupParameters            = "/s"
    UninstallGUID              = "{XXXXX-XXXXX-XXXXX-XXXXX-XXXXX}"
}

# ... standard functions ...

function Install-Software {
    # ... existing installation code ...
    
    Write-Log "Running post-installation tasks..."
    
    # Task 1: Copy license file
    if (Test-Path ".\license.txt") {
        Copy-Item ".\license.txt" "C:\Program Files\App\" -Force
        Write-Log "License file copied"
    }
    
    # Task 2: Create desktop shortcut
    $desktop = [Environment]::GetFolderPath("Desktop")
    $shortcut = New-Object -ComObject WScript.Shell
    $link = $shortcut.CreateShortCut("$desktop\App.lnk")
    $link.TargetPath = "C:\Program Files\App\App.exe"
    $link.Save()
    Write-Log "Desktop shortcut created"
    
    # Task 3: Register file type
    reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\.appfile" /v "ProgID" /d "App.Document" /f
    Write-Log "File type registered"
    
    Write-Log "Post-installation tasks completed"
}
```

---

## Tips and Best Practices

1. **Test thoroughly** before deploying to production
2. **Use meaningful version numbers** (semantic versioning)
3. **Document custom parameters** in comments
4. **Always test silent mode** before Intune deployment
5. **Keep setup files close** to the script directory
6. **Verify GUIDs** match the actual application
7. **Test uninstall procedures** separately
8. **Monitor logs** for installation issues
9. **Use relative paths** where possible for portability
10. **Consider adding progress feedback** for long installations

---

## Common Parameter Combinations

### Standard Installation
```
SetupParameters = "/s"
```

### Installation with Logging
```
SetupParameters = "/s /l*v setup.log"
```

### Installation without Restart
```
SetupParameters = "/s /norestart"
```

### MSI Installation
```
SetupParameters = "/quiet /norestart"
```

### Complex Installation
```
SetupParameters = "/s /norestart /config deploy.xml /log install.log"
```

---

For more information, see [CONFIGURATION.md](CONFIGURATION.md) and [CUSTOMIZATION.md](CUSTOMIZATION.md).
