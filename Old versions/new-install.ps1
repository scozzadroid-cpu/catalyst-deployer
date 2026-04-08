#MSC INSTALLER/UNINSTALLER SCRIPT 
#Version 5.0.0
#Author: Lorenzo Scozzafava

param(
    [switch]$Uninstall,
    [switch]$Silent
)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# Configuration
$Config = @{
    LogFileName                = if ($Uninstall) { "Uninstallation.log" } else { "Installation.log" }
    WindowTitle                = if ($Uninstall) { "Software Uninstaller" } else { "Software Installer" }
    ActionButtonText           = if ($Uninstall) { "Uninstall Software" } else { "Install Software" }
    GuideButtonText            = "Open User Guide"
    WaitText                   = "Please wait..."
    CompletionMessage          = if ($Uninstall) { "Uninstallation completed successfully." } else { "Installation completed successfully." }
    
    EnableGuideButton          = $false
    EnableCompletionMessage    = $true
    EnableDriverInstallation   = $false
    AlwaysOnTop                = $false

    SetupFileName              = "setup.exe"
    SetupParameters            = "/s"
    DriverFileName             = "driver.inf"
    GuideFileName              = "user_guide.pdf"
    BackgroundImage            = "background.png"

    UninstallMethod            = "GUID"  # Options: "GUID", "MSI", "ProgramName", "Custom"
    UninstallGUID              = "{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}"
    UninstallMSIFile           = ""
    UninstallProgramName       = ""
    CustomUninstallString      = ""
}

$Script:LogPath = "C:\ProgramData\MSC\Logs"
$Script:ActionButton = $null
$Script:GuideButton = $null
$Script:ProgressBar = $null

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
    $button.BackColor = [System.Drawing.Color]::FromArgb(0, 120, 215)
    $button.ForeColor = [System.Drawing.Color]::White
    $button.Font = New-Object System.Drawing.Font("Segoe UI", 12, [System.Drawing.FontStyle]::Bold)
    $button.Cursor = [System.Windows.Forms.Cursors]::Hand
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
    Update-UIForProcessing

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

    Update-UIAfterProcessing

    if ($Config.EnableCompletionMessage -and -not $Silent) {
        [System.Windows.Forms.MessageBox]::Show($Config.CompletionMessage, "Installation Complete", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
    }

    Write-Log "Installation process finished"
    if (-not $Silent) { $Script:Form.Close() }
}

function Uninstall-Software {
    Write-Log "Starting uninstallation process..."
    Update-UIForProcessing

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

    Update-UIAfterProcessing

    if ($Config.EnableCompletionMessage -and -not $Silent) {
        [System.Windows.Forms.MessageBox]::Show($Config.CompletionMessage, "Uninstallation Complete", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
    }

    Write-Log "Uninstallation process finished"
    if (-not $Silent) { $Script:Form.Close() }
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
    $form.Size = New-Object System.Drawing.Size(400, 300)
    $form.StartPosition = "CenterScreen"
    $form.FormBorderStyle = "FixedDialog"
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.TopMost = $Config.AlwaysOnTop

    if (Test-Path $Config.BackgroundImage) {
        $form.BackgroundImage = [System.Drawing.Image]::FromFile($Config.BackgroundImage)
        $form.BackgroundImageLayout = "Stretch"
    }

    $titleLabel = New-Object System.Windows.Forms.Label
    $titleLabel.Text = "SOFTWARE INSTALLER"
    $titleLabel.Location = New-Object System.Drawing.Point(20, 20)
    $titleLabel.Size = New-Object System.Drawing.Size(360, 40)
    $titleLabel.Font = New-Object System.Drawing.Font("Segoe UI", 24, [System.Drawing.FontStyle]::Bold)
    $titleLabel.ForeColor = [System.Drawing.Color]::White
    $titleLabel.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $titleLabel.BackColor = [System.Drawing.Color]::Transparent
    $form.Controls.Add($titleLabel)

    $Script:ActionButton = New-StyledButton -Text $Config.ActionButtonText `
        -Location (New-Object System.Drawing.Point(100, 160)) `
        -Size (New-Object System.Drawing.Size(200, 50)) `
        -ClickAction $(if ($Uninstall) { ${function:Uninstall-Software} } else { ${function:Install-Software} })
    $form.Controls.Add($Script:ActionButton)

    if ($Config.EnableGuideButton -and -not $Uninstall) {
        $Script:GuideButton = New-StyledButton -Text $Config.GuideButtonText `
            -Location (New-Object System.Drawing.Point(100, 220)) `
            -Size (New-Object System.Drawing.Size(200, 40)) `
            -ClickAction ${function:Open-Guide}
        $form.Controls.Add($Script:GuideButton)
    }

    $Script:ProgressBar = New-Object System.Windows.Forms.ProgressBar
    $Script:ProgressBar.Location = New-Object System.Drawing.Point(20, 270)
    $Script:ProgressBar.Size = New-Object System.Drawing.Size(360, 10)
    $Script:ProgressBar.Style = "Marquee"
    $Script:ProgressBar.MarqueeAnimationSpeed = 30
    $Script:ProgressBar.Visible = $false
    $form.Controls.Add($Script:ProgressBar)

    $Script:Form = $form
    return $form
}

function Update-UIForProcessing {
    if (-not $Silent) {
        $Script:ActionButton.Enabled = $false
        $Script:ActionButton.Text = $Config.WaitText
        $Script:ProgressBar.Visible = $true
        if ($Script:GuideButton) { $Script:GuideButton.Enabled = $false }
        $Script:Form.Refresh()
    }
}

function Update-UIAfterProcessing {
    if (-not $Silent) {
        $Script:ActionButton.Enabled = $true
        $Script:ActionButton.Text = $Config.ActionButtonText
        $Script:ProgressBar.Visible = $false
        if ($Script:GuideButton) { $Script:GuideButton.Enabled = $true }
    }
}

# Main Execution
try {
    Initialize-Environment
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
    Write-Log "Script execution complete