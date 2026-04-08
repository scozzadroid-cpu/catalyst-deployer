#Requires -RunAsAdministrator
#
# CATALYST DEPLOYER - Enterprise Universal Installer/Uninstaller Template
# Version 5.3.0
# Author: Lorenzo Scozzafava
# Description: Professional PowerShell deployment framework for Intune, SCCM, and MDM solutions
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
    AppVersion                 = "5.3.0"
    AppVendor                  = "YOUR_VENDOR_NAME"
    AppScriptVersion           = "5.3.0"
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
    LogoFileName               = ""  # Optional: "logo.png" for company branding
    LogFileName                = if ($Uninstall) { "Uninstallation.log" } else { "Installation.log" }

    UninstallMethod            = "GUID"  # Options: "GUID", "MSI", "ProgramName", "Custom"
    UninstallGUID              = "{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}"
    UninstallMSIFile           = ""
    UninstallProgramName       = ""
    CustomUninstallString      = ""
}

# Global Variables
$Script:LogPath = "C:\ProgramData\Logs"
$Script:ExitCode = 0
$Script:Form = $null
$Script:LogTextBox = $null
$Script:ProgressBar = $null
$Script:StatusLabel = $null
$Script:ActionButton = $null
$Script:CloseButton = $null
$Script:InstallationRunning = $false
$Script:FormClosing = $false

function Write-Log {
    param(
        [string]$Message,
        [ValidateSet("Info", "Warning", "Error", "Success", "Debug")]
        [string]$Level = "Info"
    )

    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $logMessage = "[$timestamp] [$Level] $Message"

    # Console output with colors
    switch ($Level) {
        "Error"   { Write-Host $logMessage -ForegroundColor Red }
        "Warning" { Write-Host $logMessage -ForegroundColor Yellow }
        "Success" { Write-Host $logMessage -ForegroundColor Green }
        "Debug"   { if (-not $Quick) { Write-Host $logMessage -ForegroundColor Cyan } }
        default   { Write-Host $logMessage -ForegroundColor White }
    }

    # Log to file
    try {
        if (-not (Test-Path -Path $Script:LogPath)) {
            New-Item -ItemType Directory -Path $Script:LogPath -Force | Out-Null
        }

        $logFile = Join-Path $Script:LogPath $Config.LogFileName
        Add-Content -Path $logFile -Value $logMessage -ErrorAction SilentlyContinue

        # Log rotation
        if ((Get-Item $logFile -ErrorAction SilentlyContinue).Length -gt $Config.LogMaxSize) {
            $archiveLog = $logFile -replace '\.log$', "_$(Get-Date -Format 'yyyyMMdd_HHmmss').log"
            Move-Item $logFile $archiveLog -ErrorAction SilentlyContinue
        }
    } catch {
        # Silent fail for logging
    }

    # GUI logging with colors
    if (-not $Silent -and $Script:LogTextBox -and -not $Script:FormClosing) {
        try {
            if ($Script:LogTextBox.IsDisposed -or $Script:LogTextBox.InvokeRequired) {
                return
            }

            $ColorMap = @{
                "Info"    = [System.Drawing.Color]::FromArgb(173, 216, 230)
                "Warning" = [System.Drawing.Color]::FromArgb(238, 212, 132)
                "Error"   = [System.Drawing.Color]::FromArgb(255, 99, 99)
                "Success" = [System.Drawing.Color]::FromArgb(144, 238, 144)
                "Debug"   = [System.Drawing.Color]::FromArgb(200, 200, 200)
            }

            $displayTimestamp = Get-Date -Format 'HH:mm:ss'
            $fullMessage = "[$displayTimestamp] $Message`r`n"

            $startIndex = $Script:LogTextBox.Text.Length
            $Script:LogTextBox.AppendText($fullMessage)
            $Script:LogTextBox.Select($startIndex, $fullMessage.Length)
            $Script:LogTextBox.SelectionColor = $ColorMap[$Level]
            $Script:LogTextBox.Select($Script:LogTextBox.Text.Length, 0)
            $Script:LogTextBox.ScrollToCaret()

            if ($Script:Form -and -not $Script:Form.IsDisposed -and -not $Quick) {
                [System.Windows.Forms.Application]::DoEvents()
            }
        } catch {
            # Silent fail for GUI operations
        }
    }
}

function Update-Progress {
    param(
        [int]$Percentage,
        [string]$Status = ""
    )

    try {
        if (-not $Silent -and $Script:ProgressBar -and -not $Script:FormClosing) {
            if ($Script:ProgressBar.IsDisposed -or $Script:ProgressBar.InvokeRequired) {
                return
            }

            if ($Percentage -gt 100) { $Percentage = 100 }
            if ($Percentage -lt 0) { $Percentage = 0 }

            $Script:ProgressBar.Value = $Percentage

            if ($Status -and $Script:StatusLabel -and -not $Script:StatusLabel.IsDisposed) {
                $Script:StatusLabel.Text = $Status
            }

            if ($Script:Form -and -not $Script:Form.IsDisposed) {
                if (-not $Quick -or ($Percentage % 10 -eq 0)) {
                    [System.Windows.Forms.Application]::DoEvents()
                }
            }
        }

        if (-not $Quick) {
            Write-Log "Progress $Percentage% - $Status" "Debug"
        }
    } catch {
        # Silent fail for GUI operations
    }
}

function Update-WindowTitle {
    param([string]$AdditionalInfo = "")

    try {
        if ($Script:Form -and -not $Script:Form.IsDisposed -and -not $Script:FormClosing) {
            $baseTitle = "$($Config.AppName) v$($Config.AppVersion)"
            $timeInfo = "Estimated time ~$($Config.EstimatedInstallMinutes) min"

            if ($AdditionalInfo) {
                $Script:Form.Text = "$baseTitle - $timeInfo - $AdditionalInfo"
            } else {
                $Script:Form.Text = "$baseTitle - $timeInfo"
            }
        }
    } catch {
        # Silent fail
    }
}

function Hide-InstallationButtons {
    try {
        if ($Script:ActionButton -and -not $Script:ActionButton.IsDisposed) {
            $Script:ActionButton.Visible = $false
        }
        if ($Script:CloseButton -and -not $Script:CloseButton.IsDisposed) {
            $Script:CloseButton.Visible = $false
        }

        if ($Script:Form -and -not $Script:Form.IsDisposed) {
            [System.Windows.Forms.Application]::DoEvents()
        }
    } catch {
        # Silent fail for GUI operations
    }
}

function Show-InstallationButtons {
    try {
        if ($Script:ActionButton -and -not $Script:ActionButton.IsDisposed) {
            $Script:ActionButton.Visible = $true
        }
        if ($Script:CloseButton -and $Config.ShowCloseButton -and -not $Script:CloseButton.IsDisposed) {
            $Script:CloseButton.Visible = $true
        }

        if ($Script:Form -and -not $Script:Form.IsDisposed) {
            [System.Windows.Forms.Application]::DoEvents()
        }
    } catch {
        # Silent fail for GUI operations
    }
}

function Show-ErrorMessage {
    param([string]$Message)
    Write-Log "ERROR: $Message" "Error"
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
    $button.FlatAppearance.BorderSize = 1
    $button.BackColor = [System.Drawing.Color]::FromArgb(0, 120, 215)      # PowerShell Azure Blue
    $button.ForeColor = [System.Drawing.Color]::White
    $button.FlatAppearance.BorderColor = [System.Drawing.Color]::FromArgb(0, 100, 200)
    $button.FlatAppearance.MouseOverBackColor = [System.Drawing.Color]::FromArgb(0, 140, 240)
    $button.FlatAppearance.MouseDownBackColor = [System.Drawing.Color]::FromArgb(0, 80, 180)
    $button.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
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
    Write-Log "Starting installation process..." "Info"
    Hide-InstallationButtons
    Update-Progress 10 "Initializing installation"

    $sourceSetupPath = Join-Path $PSScriptRoot $Config.SetupFileName
    $destSetupPath = Join-Path $env:TEMP $Config.SetupFileName

    if (Test-Path $sourceSetupPath) {
        Copy-Item -Path $sourceSetupPath -Destination $destSetupPath -Force
        Write-Log "Copied $($Config.SetupFileName) to $env:TEMP" "Info"
    } else {
        Show-ErrorMessage "Setup file not found: $sourceSetupPath"
        Show-InstallationButtons
        return
    }

    if ($Config.EnableDriverInstallation) {
        $sourceDriverPath = Join-Path $PSScriptRoot $Config.DriverFileName
        $destDriverPath = Join-Path $env:TEMP $Config.DriverFileName

        if (Test-Path $sourceDriverPath) {
            Copy-Item -Path $sourceDriverPath -Destination $destDriverPath -Force
            Write-Log "Copied $($Config.DriverFileName) to $env:TEMP" "Info"

            Write-Log "Installing driver..." "Info"
            Update-Progress 30 "Installing driver"
            $driverResult = Start-Process pnputil -ArgumentList "/add-driver `"$destDriverPath`" /install" -Wait -PassThru
            if ($driverResult.ExitCode -eq 0) {
                Write-Log "Driver installation completed successfully" "Success"
            } else {
                Write-Log "WARNING: Driver installation failed with exit code $($driverResult.ExitCode)" "Warning"
            }
        } else {
            Write-Log "WARNING: Driver file not found: $sourceDriverPath" "Warning"
        }
    }

    Write-Log "Running setup with parameters: $($Config.SetupParameters)" "Info"
    Update-Progress 50 "Running installer"
    $setupResult = Start-Process $destSetupPath -ArgumentList $Config.SetupParameters -Wait -PassThru

    if ($setupResult.ExitCode -eq 0) {
        Write-Log "Installation completed successfully" "Success"
        Update-Progress 90 "Installation completed"
    } else {
        Write-Log "WARNING: Installation completed with exit code $($setupResult.ExitCode)" "Warning"
    }

    Remove-TempFiles

    Update-Progress 100 "Finalizing"
    if ($Config.EnableCompletionMessage -and -not $Silent) {
        [System.Windows.Forms.MessageBox]::Show($Config.CompletionMessage, "Installation Complete", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
    }

    Write-Log "Installation process finished" "Success"
    if (-not $Silent) { $script:Form.Close() }
}

function Uninstall-Software {
    Write-Log "Starting uninstallation process..." "Info"
    Hide-InstallationButtons
    Update-Progress 10 "Initializing uninstallation"

    switch ($Config.UninstallMethod) {
        "GUID" {
            $uninstallString = Get-UninstallString $Config.UninstallGUID
            if ($uninstallString) {
                Update-Progress 50 "Uninstalling application"
                $uninstallResult = Start-Process "cmd.exe" -ArgumentList "/c $uninstallString /quiet" -Wait -PassThru
                if ($uninstallResult.ExitCode -eq 0) {
                    Write-Log "Uninstallation completed successfully" "Success"
                } else {
                    Write-Log "WARNING: Uninstallation completed with exit code $($uninstallResult.ExitCode)" "Warning"
                }
            } else {
                Show-ErrorMessage "Uninstall string not found for GUID: $($Config.UninstallGUID)"
                Show-InstallationButtons
                return
            }
        }
        "MSI" {
            if (Test-Path $Config.UninstallMSIFile) {
                Update-Progress 50 "Uninstalling application"
                $uninstallResult = Start-Process "msiexec.exe" -ArgumentList "/x `"$($Config.UninstallMSIFile)`" /qn" -Wait -PassThru
                if ($uninstallResult.ExitCode -eq 0) {
                    Write-Log "MSI uninstallation completed successfully" "Success"
                } else {
                    Write-Log "WARNING: MSI uninstallation completed with exit code $($uninstallResult.ExitCode)" "Warning"
                }
            } else {
                Show-ErrorMessage "MSI file not found: $($Config.UninstallMSIFile)"
                Show-InstallationButtons
                return
            }
        }
        "ProgramName" {
            $app = Get-WmiObject -Class Win32_Product | Where-Object { $_.Name -like "*$($Config.UninstallProgramName)*" }
            if ($app) {
                Update-Progress 50 "Uninstalling application"
                $uninstallResult = $app.Uninstall()
                if ($uninstallResult.ReturnValue -eq 0) {
                    Write-Log "Program uninstallation completed successfully" "Success"
                } else {
                    Write-Log "WARNING: Program uninstallation completed with return value $($uninstallResult.ReturnValue)" "Warning"
                }
            } else {
                Show-ErrorMessage "Program not found: $($Config.UninstallProgramName)"
                Show-InstallationButtons
                return
            }
        }
        "Custom" {
            if ($Config.CustomUninstallString) {
                try {
                    Write-Log "Executing custom uninstall string: $($Config.CustomUninstallString)" "Info"
                    Update-Progress 50 "Uninstalling application"
                    $uninstallResult = Invoke-Expression $Config.CustomUninstallString
                    Write-Log "Custom uninstall process completed. Result: $uninstallResult" "Success"
                } catch {
                    Show-ErrorMessage "Error executing custom uninstall string: $_"
                    Show-InstallationButtons
                    return
                }
            } else {
                Show-ErrorMessage "Custom uninstall string not specified"
                Show-InstallationButtons
                return
            }
        }
    }

    Remove-TempFiles
    Update-Progress 100 "Finalizing"

    if ($Config.EnableCompletionMessage -and -not $Silent) {
        [System.Windows.Forms.MessageBox]::Show($Config.CompletionMessage, "Uninstallation Complete", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
    }

    Write-Log "Uninstallation process finished" "Success"
    if (-not $Silent) { $script:Form.Close() }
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
        Write-Log "User guide opened: $guidePath" "Info"
    } else {
        Show-ErrorMessage "Guide file not found: $guidePath"
    }
}

function New-MainForm {
    $form = New-Object System.Windows.Forms.Form
    $form.Text = $Config.WindowTitle
    $form.Size = New-Object System.Drawing.Size(700, 550)
    $form.StartPosition = "CenterScreen"
    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.TopMost = $Config.AlwaysOnTop
    $form.BackColor = [System.Drawing.Color]::FromArgb(25, 25, 25)          # Dark background
    $form.ForeColor = [System.Drawing.Color]::White

    # Logo panel (optional)
    if (-not [string]::IsNullOrEmpty($Config.LogoFileName)) {
        $logoPath = Join-Path $PSScriptRoot $Config.LogoFileName
        if (Test-Path $logoPath) {
            try {
                $logoPanel = New-Object System.Windows.Forms.Panel
                $logoPanel.Size = New-Object System.Drawing.Size(700, 100)
                $logoPanel.Location = New-Object System.Drawing.Point(0, 0)
                $logoPanel.BackColor = [System.Drawing.Color]::FromArgb(40, 40, 40)

                $logoImage = New-Object System.Windows.Forms.PictureBox
                $logoImage.Image = [System.Drawing.Image]::FromFile($logoPath)
                $logoImage.Size = New-Object System.Drawing.Size(680, 90)
                $logoImage.Location = New-Object System.Drawing.Point(10, 5)
                $logoImage.SizeMode = [System.Windows.Forms.PictureBoxSizeMode]::Zoom
                $logoPanel.Controls.Add($logoImage)
                $form.Controls.Add($logoPanel)

                Write-Log "Logo image loaded: $logoPath" "Success"
                $logoHeight = 120
            } catch {
                Write-Log "Failed to load logo image: $_" "Warning"
                $logoHeight = 0
            }
        } else {
            $logoHeight = 0
        }
    } else {
        $logoHeight = 0
    }

    # Log text box
    $Script:LogTextBox = New-Object System.Windows.Forms.RichTextBox
    $Script:LogTextBox.Size = New-Object System.Drawing.Size(670, 250)
    $logBoxY = [int](10 + $logoHeight)
    $Script:LogTextBox.Location = New-Object System.Drawing.Point(15, $logBoxY)
    $Script:LogTextBox.BackColor = [System.Drawing.Color]::FromArgb(30, 30, 30)
    $Script:LogTextBox.ForeColor = [System.Drawing.Color]::White
    $Script:LogTextBox.Font = New-Object System.Drawing.Font("Consolas", 9)
    $Script:LogTextBox.ReadOnly = $true
    $Script:LogTextBox.ScrollBars = [System.Windows.Forms.RichTextBoxScrollBars]::Vertical
    $form.Controls.Add($Script:LogTextBox)

    # Progress bar
    $progressBarY = [int](270 + $logoHeight)
    $Script:ProgressBar = New-Object System.Windows.Forms.ProgressBar
    $Script:ProgressBar.Size = New-Object System.Drawing.Size(670, 25)
    $Script:ProgressBar.Location = New-Object System.Drawing.Point(15, $progressBarY)
    $Script:ProgressBar.Minimum = 0
    $Script:ProgressBar.Maximum = 100
    $Script:ProgressBar.Style = [System.Windows.Forms.ProgressBarStyle]::Continuous
    $form.Controls.Add($Script:ProgressBar)

    # Status label
    $statusLabelY = [int](300 + $logoHeight)
    $Script:StatusLabel = New-Object System.Windows.Forms.Label
    $Script:StatusLabel.Size = New-Object System.Drawing.Size(670, 20)
    $Script:StatusLabel.Location = New-Object System.Drawing.Point(15, $statusLabelY)
    $Script:StatusLabel.Text = "Ready"
    $Script:StatusLabel.Font = New-Object System.Drawing.Font("Segoe UI", 9)
    $Script:StatusLabel.BackColor = [System.Drawing.Color]::FromArgb(25, 25, 25)
    $Script:StatusLabel.ForeColor = [System.Drawing.Color]::FromArgb(173, 216, 230)  # Light blue
    $form.Controls.Add($Script:StatusLabel)

    # Action button
    $actionButtonY = [int](330 + $logoHeight)
    $Script:ActionButton = New-StyledButton -Text $Config.ActionButtonText `
        -Location (New-Object System.Drawing.Point(15, $actionButtonY)) `
        -Size (New-Object System.Drawing.Size(320, 40)) `
        -ClickAction $(if ($Uninstall) { ${function:Uninstall-Software} } else { ${function:Install-Software} })
    $form.Controls.Add($Script:ActionButton)

    # Guide button (optional)
    if ($Config.EnableGuideButton -and -not $Uninstall) {
        $guideButtonY = [int](330 + $logoHeight)
        $guideButton = New-StyledButton -Text $Config.GuideButtonText `
            -Location (New-Object System.Drawing.Point(365, $guideButtonY)) `
            -Size (New-Object System.Drawing.Size(320, 40)) `
            -ClickAction ${function:Open-Guide}
        $form.Controls.Add($guideButton)
    }

    # Close button
    if ($Config.ShowCloseButton) {
        $closeButtonY = [int](380 + $logoHeight)
        $Script:CloseButton = New-StyledButton -Text "Close" `
            -Location (New-Object System.Drawing.Point(15, $closeButtonY)) `
            -Size (New-Object System.Drawing.Size(670, 40)) `
            -ClickAction { $form.Close() }
        $form.Controls.Add($Script:CloseButton)
    }

    return $form
}

# Main Execution
try {
    Initialize-Environment
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing

    if ($Silent) {
        Write-Log "Running in silent mode" "Info"
        if ($Uninstall) { Uninstall-Software } else { Install-Software }
    } else {
        $script:Form = New-MainForm
        Write-Log "Displaying form..." "Info"
        $script:Form.ShowDialog() | Out-Null
    }
}
catch {
    Write-Log "CRITICAL ERROR: $_" "Error"
    Show-ErrorMessage "An unexpected error occurred. Please check the log file for details."
}
finally {
    Write-Log "Script execution completed" "Info"
    exit $Script:ExitCode
}
