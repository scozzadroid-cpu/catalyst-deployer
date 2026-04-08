# Configuration Guide

Comprehensive configuration reference for Catalyst Deployer v5.4.0

## Configuration Hashtable

All settings are managed in the `$Config` hashtable at the beginning of `install.ps1`:

```powershell
$Config = @{
    # Application Information
    AppName                    = "Your Application Name"
    AppVersion                 = "1.0.0"
    AppVendor                  = "Your Company Name"
    AppScriptVersion           = "5.2.0"
    
    # Behavioral Options
    RequiresReboot             = $false
    CloseAppsCountdown         = 60
    BlockedProcesses           = @("process1", "process2")
    EnableGUI                  = $true
    EnableBalloonNotifications = $true
    AlwaysOnTop                = $true
    ShowCloseButton            = $true
    
    # Logging Configuration
    EnableAdvancedLogging      = $true
    LogMaxSize                 = 10MB
    LogFileName                = "Installation.log"
    
    # Timeouts
    GlobalTimeoutMinutes       = 30
    ProcessTimeoutSeconds      = 900
    DownloadTimeoutSeconds     = 600
    EstimatedInstallMinutes    = 10
    
    # File Names
    SetupFileName              = "setup.exe"
    SetupParameters            = "/s"
    DriverFileName             = "driver.inf"
    GuideFileName              = "user_guide.pdf"
    IconFileName               = "img\icon.ico"
    LogoFileName               = "img\logo.png"
    BackgroundImageFileName    = "img\background.png"
    
    # UI Text
    WindowTitle                = "Software Installer"
    ActionButtonText           = "Install Software"
    GuideButtonText            = "Open User Guide"
    WaitText                   = "Please wait..."
    CompletionMessage          = "Installation completed successfully."
    
    # Feature Flags
    EnableGuideButton          = $false
    EnableCompletionMessage    = $true
    EnableDriverInstallation   = $false
    
    # Uninstall Configuration
    UninstallMethod            = "GUID"
    UninstallGUID              = "{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}"
    UninstallMSIFile           = ""
    UninstallProgramName       = ""
    CustomUninstallString      = ""
}
```

## Configuration Options Reference

### Application Information

#### `AppName`
- **Type**: String
- **Default**: "Software Installer"
- **Description**: Display name of the application shown in the window title and GUI
- **Example**: `"Google Chrome"`, `"Visual Studio Code"`

#### `AppVersion`
- **Type**: String
- **Default**: "5.2.0"
- **Description**: Application version number displayed in the window title
- **Format**: Follow semantic versioning (e.g., "1.2.3")
- **Example**: `"2026.04.08"`

#### `AppVendor`
- **Type**: String
- **Default**: "YOUR_VENDOR_NAME"
- **Description**: Vendor/company name for identification
- **Example**: `"Microsoft"`, `"Adobe"`, `"JetBrains"`

#### `AppScriptVersion`
- **Type**: String
- **Default**: "5.2.0"
- **Description**: Version of the Catalyst Deployer template itself
- **Note**: Usually matches script version, change only if you modify the template significantly

---

### Behavioral Options

#### `RequiresReboot`
- **Type**: Boolean
- **Default**: `$false`
- **Description**: Whether to prompt user for reboot after installation
- **Usage**: Set to `$true` for driver or critical system updates

#### `CloseAppsCountdown`
- **Type**: Integer (seconds)
- **Default**: `60`
- **Description**: Countdown timer before closing specified applications
- **Note**: Only effective if processes are specified in `BlockedProcesses`

#### `BlockedProcesses`
- **Type**: Array of Strings
- **Default**: `@()`
- **Description**: List of process names to close before installation
- **Example**: `@("notepad", "calc", "mspaint")`
- **Note**: Processes are closed without saving; use cautiously

#### `EnableGUI`
- **Type**: Boolean
- **Default**: `$true`
- **Description**: Show graphical user interface (requires not running with `-Silent`)
- **Note**: Set to `$false` for headless/server deployments

#### `EnableBalloonNotifications`
- **Type**: Boolean
- **Default**: `$true`
- **Description**: Show system tray balloon notifications
- **Note**: Only works in non-silent mode

#### `AlwaysOnTop`
- **Type**: Boolean
- **Default**: `$true`
- **Description**: Keep installer window on top of other windows
- **Note**: Useful for ensuring user sees installer

#### `ShowCloseButton`
- **Type**: Boolean
- **Default**: `$true`
- **Description**: Display close button on main window
- **Note**: Disable to force users to complete or cancel installation

---

### Logging Configuration

#### `EnableAdvancedLogging`
- **Type**: Boolean
- **Default**: `$true`
- **Description**: Enable detailed logging with colored console output
- **Note**: Always includes timestamp and log level

#### `LogMaxSize`
- **Type**: String (Size specification)
- **Default**: `10MB`
- **Description**: Maximum log file size before rotation
- **Formats**: `"10MB"`, `"100KB"`, `"1GB"`
- **Note**: When exceeded, creates new log file with timestamp

#### `LogFileName`
- **Type**: String
- **Default**: `"Installation.log"` or `"Uninstallation.log"`
- **Description**: Name of the log file
- **Note**: Automatically changed based on operation (install/uninstall)

---

### Timeout Configuration

#### `GlobalTimeoutMinutes`
- **Type**: Integer (minutes)
- **Default**: `30`
- **Description**: Overall script timeout before forced exit
- **Note**: Prevents hung processes

#### `ProcessTimeoutSeconds`
- **Type**: Integer (seconds)
- **Default**: `900` (15 minutes)
- **Description**: Timeout for individual installer processes
- **Note**: Each spawned process has this timeout

#### `DownloadTimeoutSeconds`
- **Type**: Integer (seconds)
- **Default**: `600` (10 minutes)
- **Description**: Timeout for download operations
- **Note**: If applicable for your installer

#### `EstimatedInstallMinutes`
- **Type**: Integer (minutes)
- **Default**: `10`
- **Description**: Estimated installation time shown to user
- **Note**: Purely informational; doesn't affect actual timeout

---

### File Configuration

#### `SetupFileName`
- **Type**: String
- **Default**: `"setup.exe"`
- **Description**: Name of the setup executable
- **Note**: Must be in the same directory as the script

#### `SetupParameters`
- **Type**: String
- **Default**: `"/s"`
- **Description**: Command-line arguments passed to setup executable
- **Common Parameters**:
  - `/s` or `/S` - Silent mode (most installers)
  - `/quiet` - Quiet mode
  - `/norestart` - Don't restart
  - `/l*v "log.txt"` - Custom logging
- **Example**: `"/s /norestart /l*v"`

#### `DriverFileName`
- **Type**: String
- **Default**: `"driver.inf"`
- **Description**: Driver INF file for installation
- **Note**: Only used if `EnableDriverInstallation` is `$true`

#### `GuideFileName`
- **Type**: String
- **Default**: `"user_guide.pdf"`
- **Description**: User documentation file to open with guide button
- **Note**: Only used if `EnableGuideButton` is `$true`

#### `IconFileName`
- **Type**: String
- **Default**: `"img\icon.ico"`
- **Description**: Application icon for window and taskbar
- **Formats**: ICO, EXE, DLL
- **Recommended Size**: 256x256 or higher

#### `LogoFileName`
- **Type**: String
- **Default**: `"img\logo.png"`
- **Description**: Logo image for GUI
- **Formats**: PNG, JPG, BMP
- **Recommended Size**: 400x200 pixels

#### `BackgroundImageFileName`
- **Type**: String
- **Default**: `"img\background.png"`
- **Description**: Background image for installer window
- **Formats**: PNG, JPG, BMP
- **Recommended Size**: 760x760 pixels (stretches to fit)

---

### UI Text Configuration

#### `WindowTitle`
- **Type**: String
- **Default**: `"Software Installer"` or `"Software Uninstaller"`
- **Description**: Main window title
- **Example**: `"Google Chrome Installer"`, `"System Update"`

#### `ActionButtonText`
- **Type**: String
- **Default**: `"Install Software"` or `"Uninstall Software"`
- **Description**: Text on main action button
- **Example**: `"Start Installation"`, `"Remove Application"`

#### `GuideButtonText`
- **Type**: String
- **Default**: `"Open User Guide"`
- **Description**: Text on guide/help button
- **Note**: Only shown if `EnableGuideButton` is `$true`

#### `WaitText`
- **Type**: String
- **Default**: `"Please wait..."`
- **Description**: Text shown on button during operation
- **Example**: `"Installing..."`, `"Processing..."`

#### `CompletionMessage`
- **Type**: String
- **Default**: `"Installation completed successfully."`
- **Description**: Message shown after successful completion
- **Note**: Only shown if `EnableCompletionMessage` is `$true`

---

### Feature Flags

#### `EnableGuideButton`
- **Type**: Boolean
- **Default**: `$false`
- **Description**: Show user guide/help button
- **Requires**: `GuideFileName` to exist

#### `EnableCompletionMessage`
- **Type**: Boolean
- **Default**: `$true`
- **Description**: Show completion message after installation
- **Note**: Ignored in silent mode

#### `EnableDriverInstallation`
- **Type**: Boolean
- **Default**: `$false`
- **Description**: Enable automatic driver installation before setup
- **Requires**: `DriverFileName` to exist and contain valid INF

---

### Uninstall Configuration

#### `UninstallMethod`
- **Type**: String
- **Default**: `"GUID"`
- **Allowed Values**: 
  - `"GUID"` - Use Windows registry GUID (most common)
  - `"MSI"` - Use MSI file (for MSI-based installers)
  - `"ProgramName"` - Use program name lookup
  - `"Custom"` - Use custom uninstall string
- **Description**: Method to use for uninstallation
- **Example**: `"GUID"` for most applications

#### `UninstallGUID`
- **Type**: String (GUID format)
- **Default**: `"{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}"`
- **Description**: Windows registry GUID for the application
- **Format**: `{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}`
- **Note**: Required if `UninstallMethod` is `"GUID"`
- **How to Find**:
  1. Open Registry Editor (`regedit`)
  2. Navigate to: `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall`
  3. Look for your application folder (contains `DisplayName`)
  4. Copy the folder name (GUID)

#### `UninstallMSIFile`
- **Type**: String (File path)
- **Default**: `""`
- **Description**: Path to MSI file for uninstallation
- **Note**: Required if `UninstallMethod` is `"MSI"`
- **Example**: `"C:\Program Files\App\setup.msi"`

#### `UninstallProgramName`
- **Type**: String
- **Default**: `""`
- **Description**: Program name for WMI lookup
- **Note**: Required if `UninstallMethod` is `"ProgramName"`
- **Example**: `"Google Chrome"`, `"Visual Studio Code"`

#### `CustomUninstallString`
- **Type**: String (PowerShell expression)
- **Default**: `""`
- **Description**: Custom uninstall command/PowerShell code
- **Note**: Required if `UninstallMethod` is `"Custom"`
- **Example**: `"C:\Program Files\App\uninstall.exe /S"`

---

## Configuration Examples

### Example 1: Minimal Configuration

```powershell
$Config = @{
    AppName            = "My App"
    AppVersion         = "1.0.0"
    SetupFileName      = "setup.exe"
    SetupParameters    = "/s /norestart"
    UninstallGUID      = "{12345678-1234-1234-1234-123456789012}"
}
```

### Example 2: Full-Featured Configuration

```powershell
$Config = @{
    # Application info
    AppName            = "Professional Suite"
    AppVersion         = "2026.1.0"
    AppVendor          = "My Company"
    
    # Behavior
    RequiresReboot     = $true
    EnableGUI          = $true
    AlwaysOnTop        = $true
    
    # UI
    WindowTitle        = "Professional Suite Installation Wizard"
    ActionButtonText   = "Install Professional Suite"
    EstimatedInstallMinutes = 15
    
    # Files
    SetupFileName      = "ProfessionalSuite_2026.exe"
    SetupParameters    = "/s /norestart /l*v log.txt"
    IconFileName       = "img\app.ico"
    BackgroundImageFileName = "img\background.png"
    
    # Uninstall
    UninstallMethod    = "GUID"
    UninstallGUID      = "{ABC12345-DEF6-7890-GHIJ-KLMNOPQRST}"
}
```

### Example 3: Driver Installation

```powershell
$Config = @{
    AppName                  = "Graphics Driver"
    AppVersion               = "550.45"
    EnableDriverInstallation = $true
    DriverFileName           = "graphics.inf"
    SetupFileName            = "setup.exe"
    SetupParameters          = "/s /norestart"
    RequiresReboot           = $true
    EstimatedInstallMinutes  = 20
}
```

---

## Best Practices

1. **Always test** configuration changes before deployment
2. **Use meaningful values** for application name and vendor
3. **Set realistic timeouts** based on your environment
4. **Provide custom UI text** for better user experience
5. **Include required images** (icon, logo, background) for professional appearance
6. **Document custom parameters** if modifying setup parameters
7. **Verify GUID/MSI paths** before deploying to production
8. **Use consistent naming** across all configuration values

---

## Troubleshooting Configuration Issues

See [TROUBLESHOOTING.md](TROUBLESHOOTING.md) for common configuration-related issues.
