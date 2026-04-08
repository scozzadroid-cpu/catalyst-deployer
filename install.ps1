#Requires -RunAsAdministrator
#
# CATALYST DEPLOYER - Universal Installer/Uninstaller Template
# Version 5.2.0
# Author: Lorenzo Scozzafava
# Description: Enterprise-grade PowerShell deployment framework for Intune, SCCM, and other MDM solutions
#

param(
    [switch]$Silent,
    [switch]$NoInteractive,
    [switch]$Schedule,
    [switch]$Quick,
    [switch]$DisableCloseButton,
    [switch]$Uninstall,
    [string]$LogPath = "$env:TEMP\SoftwareInstaller.log"
)

# Advanced Configuration
$Config = @{
    AppName                    = "Software Installer"
    AppVersion                 = "5.2.0"
    AppVendor                  = "YOUR_VENDOR_NAME"
    AppScriptVersion           = "5.2.0"
    WindowTitle                = if ($Uninstall) { "Software Uninstaller" } else { "Software Installer" }

    RequiresReboot             = $false
    CloseAppsCountdown         = 60
    BlockedProcesses           = @()
    EnableGUI                  = $true
    EnableBalloonNotifications = $true
    AlwaysOnTop                = $true
    EnableAdvancedLogging      = $true
    LogMaxSize                 = 10MB
    GlobalTimeoutMinutes       = 30
    ProcessTimeoutSeconds      = 900
    DownloadTimeoutSeconds     = 600
    ShowCloseButton            = -not $DisableCloseButton
    EstimatedInstallMinutes    = 10

    ActionButtonText           = if ($Uninstall) { "Uninstall Software" } else { "Install Software" }
    GuideButtonText            = "Open User Guide"
    WaitText                   = "Please wait..."
    CompletionMessage          = if ($Uninstall) { "Uninstallation completed successfully." } else { "Installation completed successfully." }

    EnableGuideButton          = $false
    EnableCompletionMessage    = $true
    EnableDriverInstallation   = $false

    SetupFileName              = "setup.exe"
    SetupParameters            = "/s"
    DriverFileName             = "driver.inf"
    GuideFileName              = "user_guide.pdf"
    IconFileName               = "img\icon.ico"
    LogoFileName               = "img\logo.png"
    BackgroundImageFileName    = "img\background.png"
    LogFileName                = if ($Uninstall) { "Uninstallation.log" } else { "Installation.log" }

    UninstallMethod            = "GUID"  # Options: "GUID", "MSI", "ProgramName", "Custom"
    UninstallGUID              = "{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}"
    UninstallMSIFile           = ""
    UninstallProgramName       = ""
    CustomUninstallString      = ""
}

$Script:LogPath = "C:\ProgramData\Logs"
$Script:ActionButton = $null

function Write-Log {
    param([string]$Message)
    $logMessage = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss'): $Message"
    Write-Host $logMessage
    Add-Content -Path (Join-Path $Script:LogPath $Config.LogFileName) -Value $logMessage -ErrorAction SilentlyContinue
}

function Show-ErrorMessage {
    param([string]$Message)
    Write-Log "ERROR: $Message"
    if (-not $Silent) {
        [System.Windows.Forms.MessageBox]::Show($Message, "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
    }
}

function Initialize-Environment {
    if (-not (Test-Path -Path $Script:LogPath)) {
        New-Item -ItemType Directory -Path $Script:LogPath -Force | Out-Null
    }
    Set-Location $PSScriptRoot
    Write-Log "Script started. Current directory: $PSScriptRoot"
}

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
    $button.FlatAppearance.BorderSize = 0
    $button.BackColor = [System.Drawing.Color]::FromArgb(220, 220, 220)
    $button.ForeColor = [System.Drawing.Color]::Black
    $button.FlatAppearance.MouseOverBackColor = [System.Drawing.Color]::FromArgb(200, 200, 200)
    $button.FlatAppearance.MouseDownBackColor = [System.Drawing.Color]::FromArgb(180, 180, 180)
    $button.Add_Click($ClickAction)
    return $button
}

function Remove-TempFiles {
    Write-Log "Removing temporary files..."
    $filesToRemove = @($Config.SetupFileName, $Config.DriverFileName, $Config.GuideFileName)
    foreach ($file in $filesToRemove) {
        if (![string]::IsNullOrEmpty($file)) {
            $fullPath = Join-Path $env:TEMP $file
            if (Test-Path $fullPath) {
                try {
                    Remove-Item $fullPath -Force -ErrorAction Stop
                    Write-Log "Removed temporary file: $fullPath"
                } catch {
                    Write-Log "Failed to remove temporary file: $fullPath. Error: $_"
                }
            }
        }
    }
}

function Install-Software {
    Write-Log "Starting installation process..."
    $Script:ActionButton.Enabled = $false
    $Script:ActionButton.Text = $Config.WaitText

    $sourceSetupPath = Join-Path $PSScriptRoot $Config.SetupFileName
    $destSetupPath = Join-Path $env:TEMP $Config.SetupFileName
    
    if (Test-Path $sourceSetupPath) {
        Copy-Item -Path $sourceSetupPath -Destination $destSetupPath -Force
        Write-Log "Copied $($Config.SetupFileName) to $env:TEMP"
    } else {
        Show-ErrorMessage "Setup file not found: $sourceSetupPath"
        return
    }

    if ($Config.EnableDriverInstallation) {
        $sourceDriverPath = Join-Path $PSScriptRoot $Config.DriverFileName
        $destDriverPath = Join-Path $env:TEMP $Config.DriverFileName
        
        if (Test-Path $sourceDriverPath) {
            Copy-Item -Path $sourceDriverPath -Destination $destDriverPath -Force
            Write-Log "Copied $($Config.DriverFileName) to $env:TEMP"
            
            Write-Log "Installing driver..."
            $driverResult = Start-Process pnputil -ArgumentList "/add-driver `"$destDriverPath`" /install" -Wait -PassThru
            if ($driverResult.ExitCode -eq 0) {
                Write-Log "Driver installation completed successfully"
            } else {
                Write-Log "WARNING: Driver installation failed with exit code $($driverResult.ExitCode)"
            }
        } else {
            Write-Log "WARNING: Driver file not found: $sourceDriverPath"
        }
    }

    Write-Log "Running setup with parameters: $($Config.SetupParameters)"
    $setupResult = Start-Process $destSetupPath -ArgumentList $Config.SetupParameters -Wait -PassThru

    if ($setupResult.ExitCode -eq 0) {
        Write-Log "Installation completed successfully"
    } else {
        Write-Log "WARNING: Installation completed with exit code $($setupResult.ExitCode)"
    }

    Remove-TempFiles

    if ($Config.EnableCompletionMessage -and -not $Silent) {
        [System.Windows.Forms.MessageBox]::Show($Config.CompletionMessage, "Installation Complete", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
    }

    Write-Log "Installation process finished"
    if (-not $Silent) { $form.Close() }
}

function Uninstall-Software {
    Write-Log "Starting uninstallation process..."
    $Script:ActionButton.Enabled = $false
    $Script:ActionButton.Text = $Config.WaitText

    switch ($Config.UninstallMethod) {
        "GUID" { 
            $uninstallString = Get-UninstallString $Config.UninstallGUID
            if ($uninstallString) {
                $uninstallResult = Start-Process "cmd.exe" -ArgumentList "/c $uninstallString /quiet" -Wait -PassThru
                if ($uninstallResult.ExitCode -eq 0) {
                    Write-Log "Uninstallation completed successfully"
                } else {
                    Write-Log "WARNING: Uninstallation completed with exit code $($uninstallResult.ExitCode)"
                }
            } else {
                Show-ErrorMessage "Uninstall string not found for GUID: $($Config.UninstallGUID)"
            }
        }
        "MSI" { 
            if (Test-Path $Config.UninstallMSIFile) {
                $uninstallResult = Start-Process "msiexec.exe" -ArgumentList "/x `"$($Config.UninstallMSIFile)`" /qn" -Wait -PassThru
                if ($uninstallResult.ExitCode -eq 0) {
                    Write-Log "MSI uninstallation completed successfully"
                } else {
                    Write-Log "WARNING: MSI uninstallation completed with exit code $($uninstallResult.ExitCode)"
                }
            } else {
                Show-ErrorMessage "MSI file not found: $($Config.UninstallMSIFile)"
            }
        }
        "ProgramName" { 
            $app = Get-WmiObject -Class Win32_Product | Where-Object { $_.Name -like "*$($Config.UninstallProgramName)*" }
            if ($app) {
                $uninstallResult = $app.Uninstall()
                if ($uninstallResult.ReturnValue -eq 0) {
                    Write-Log "Program uninstallation completed successfully"
                } else {
                    Write-Log "WARNING: Program uninstallation completed with return value $($uninstallResult.ReturnValue)"
                }
            } else {
                Show-ErrorMessage "Program not found: $($Config.UninstallProgramName)"
            }
        }
        "Custom" { 
            if ($Config.CustomUninstallString) {
                try {
                    Write-Log "Executing custom uninstall string: $($Config.CustomUninstallString)"
                    $uninstallResult = Invoke-Expression $Config.CustomUninstallString
                    Write-Log "Custom uninstall process completed. Result: $uninstallResult"
                } catch {
                    Show-ErrorMessage "Error executing custom uninstall string: $_"
                }
            } else {
                Show-ErrorMessage "Custom uninstall string not specified"
            }
        }
    }

    Remove-TempFiles

    if ($Config.EnableCompletionMessage -and -not $Silent) {
        [System.Windows.Forms.MessageBox]::Show($Config.CompletionMessage, "Uninstallation Complete", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
    }

    Write-Log "Uninstallation process finished"
    if (-not $Silent) { $form.Close() }
}

function Get-UninstallString {
    param($guid)
    $registryPaths = @(
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$guid",
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\$guid"
    )
    foreach ($path in $registryPaths) {
        $uninstallString = (Get-ItemProperty -Path $path -Name UninstallString -ErrorAction SilentlyContinue).UninstallString
        if ($uninstallString) { return $uninstallString }
    }
    return $null
}

function Open-Guide {
    $guidePath = Join-Path $PSScriptRoot $Config.GuideFileName
    if (Test-Path $guidePath) {
        Start-Process $guidePath
        Write-Log "User guide opened: $guidePath"
    } else {
        Show-ErrorMessage "Guide file not found: $guidePath"
    }
}

function New-MainForm {
    $form = New-Object System.Windows.Forms.Form
    $form.Text = $Config.WindowTitle
    $form.Size = New-Object System.Drawing.Size(380, 380)
    $form.StartPosition = "CenterScreen"
    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.TopMost = $Config.AlwaysOnTop

    $Script:ActionButton = New-StyledButton -Text $Config.ActionButtonText `
        -Location (New-Object System.Drawing.Point(25, 260)) `
        -Size (New-Object System.Drawing.Size(280, 65)) `
        -ClickAction $(if ($Uninstall) { ${function:Uninstall-Software} } else { ${function:Install-Software} })
    $form.Controls.Add($Script:ActionButton)

    if ($Config.EnableGuideButton -and -not $Uninstall) {
        $guideButton = New-StyledButton -Text $Config.GuideButtonText `
            -Location (New-Object System.Drawing.Point(25, 180)) `
            -Size (New-Object System.Drawing.Size(280, 65)) `
            -ClickAction ${function:Open-Guide}
        $form.Controls.Add($guideButton)
    }

    $iconPath = Join-Path $PSScriptRoot $Config.IconFileName
    if (Test-Path $iconPath) {
        $form.Icon = [System.Drawing.Icon]::ExtractAssociatedIcon($iconPath)
    }

    $backgroundPath = Join-Path $PSScriptRoot $Config.BackgroundImageFileName
    if (Test-Path $backgroundPath) {
        $form.BackgroundImage = [System.Drawing.Image]::FromFile($backgroundPath)
        $form.BackgroundImageLayout = [System.Windows.Forms.ImageLayout]::Stretch
    }

    return $form
}

# Main Execution
try {
    Initialize-Environment
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing

    if ($Silent) {
        Write-Log "Running in silent mode"
        if ($Uninstall) { Uninstall-Software } else { Install-Software }
    } else {
        $form = New-MainForm
        Write-Log "Displaying form..."
        $form.ShowDialog()
    }
}
catch {
    Write-Log "CRITICAL ERROR: $_"
    Show-ErrorMessage "An unexpected error occurred. Please check the log file for details."
}
finally {
    Write-Log "Script execution completed"
}