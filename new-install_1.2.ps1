# MSC INSTALLER/UNINSTALLER SCRIPT 
# Version 4.5.0
# Author: Lorenzo Scozzafava

param(
    [switch]$Uninstall,
    [switch]$Silent
)

# Configuration
$Config = @{
    LogFileName                = if ($Uninstall) { "Uninstallation.log" } else { "Installation.log" }
    WindowTitle                = if ($Uninstall) { "Software Uninstaller" } else { "Software Installer" }
    ActionButtonText           = if ($Uninstall) { "Uninstall Software" } else { "Install Software" }
    GuideButtonText            = "Open User Guide"
    WaitText                   = "Please wait..."
    CompletionMessage          = if ($Uninstall) { "Uninstallation completed successfully." } else { "Installation completed successfully." }
    
    EnableGuideButton          = $true
    EnableCompletionMessage    = $true
    EnableDriverInstallation   = $true
    AlwaysOnTop                = $false

    SetupFileName              = "setup.exe"  # Change to .msi if needed
    SetupParameters            = "/S"         # Silent parameter for EXE, change to "/qn" for MSI
    DriverFileName             = "driver.inf"
    GuideFileName              = "user_guide.pdf"
    IconFileName               = "img\icon.ico"
    BackgroundImageFileName    = "img\background.png"

    UninstallMethod            = "EXE"        # Can be "EXE", "MSI", "GUID", "ProgramName", or "Custom"
    UninstallGUID              = "{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}"
    UninstallMSIFile           = "uninstaller.msi"
    UninstallProgramName       = ""
    CustomUninstallString      = ""

    # GUI Configuration
    ButtonColor                = "#000000"  # Black
    ButtonTextColor            = "#FFFFFF"  # White
    FormBorderStyle            = "None"     # Removes window border
}

$Script:LogPath = "C:\ProgramData\MSC\Logs"
$Script:ActionButton = $null
$Script:WaitLabel = $null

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
    $button.BackColor = [System.Drawing.ColorTranslator]::FromHtml($Config.ButtonColor)
    $button.ForeColor = [System.Drawing.ColorTranslator]::FromHtml($Config.ButtonTextColor)
    $button.Font = New-Object System.Drawing.Font("Arial", 12)
    $button.Add_Click($ClickAction)
    return $button
}

function Set-WaitState {
    param([bool]$IsWaiting)
    if ($IsWaiting) {
        $Script:ActionButton.Visible = $false
        $Script:WaitLabel.Visible = $true
    } else {
        $Script:ActionButton.Visible = $true
        $Script:WaitLabel.Visible = $false
    }
    $form.Refresh()
}

function Install-Software {
    Write-Log "Starting installation process..."
    Set-WaitState -IsWaiting $true

    $sourceSetupPath = Join-Path $PSScriptRoot $Config.SetupFileName
    $destSetupPath = Join-Path $env:TEMP $Config.SetupFileName
    
    if (Test-Path $sourceSetupPath) {
        Copy-Item -Path $sourceSetupPath -Destination $destSetupPath -Force
        Write-Log "Copied $($Config.SetupFileName) to $env:TEMP"
    } else {
        Show-ErrorMessage "Setup file not found: $sourceSetupPath"
        Set-WaitState -IsWaiting $false
        return
    }

    if ($Config.EnableDriverInstallation) {
        Install-Driver
    }

    Write-Log "Running setup..."
    if ([string]::IsNullOrWhiteSpace($Config.SetupParameters)) {
        $setupResult = Start-Process $destSetupPath -Wait -PassThru
    } else {
        Write-Log "Using setup parameters: $($Config.SetupParameters)"
        $setupResult = Start-Process $destSetupPath -ArgumentList $Config.SetupParameters -Wait -PassThru
    }

    if ($setupResult.ExitCode -eq 0) {
        Write-Log "Installation completed successfully"
    } else {
        Write-Log "WARNING: Installation completed with exit code $($setupResult.ExitCode)"
    }

    Set-WaitState -IsWaiting $false

    if ($Config.EnableCompletionMessage -and -not $Silent) {
        [System.Windows.Forms.MessageBox]::Show($Config.CompletionMessage, "Installation Complete", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
    }

    Write-Log "Installation process finished"
    if (-not $Silent) { $form.Close() }
}


function Install-Driver {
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

function Uninstall-Software {
    Write-Log "Starting uninstallation process..."
    Set-WaitState -IsWaiting $true

    switch ($Config.UninstallMethod) {
        "EXE" {
            $uninstallExePath = Join-Path $PSScriptRoot $Config.SetupFileName
            if (Test-Path $uninstallExePath) {
                $uninstallResult = Start-Process $uninstallExePath -ArgumentList "/uninstall /S" -Wait -PassThru
                if ($uninstallResult.ExitCode -eq 0) {
                    Write-Log "EXE uninstallation completed successfully"
                } else {
                    Write-Log "WARNING: EXE uninstallation completed with exit code $($uninstallResult.ExitCode)"
                }
            } else {
                Show-ErrorMessage "EXE file not found: $uninstallExePath"
            }
        }
        "MSI" { 
            $uninstallMSIPath = Join-Path $PSScriptRoot $Config.UninstallMSIFile
            if (Test-Path $uninstallMSIPath) {
                $uninstallResult = Start-Process "msiexec.exe" -ArgumentList "/x `"$uninstallMSIPath`" /qn" -Wait -PassThru
                if ($uninstallResult.ExitCode -eq 0) {
                    Write-Log "MSI uninstallation completed successfully"
                } else {
                    Write-Log "WARNING: MSI uninstallation completed with exit code $($uninstallResult.ExitCode)"
                }
            } else {
                Show-ErrorMessage "MSI file not found: $uninstallMSIPath"
            }
        }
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

    Set-WaitState -IsWaiting $false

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
    $form.Size = New-Object System.Drawing.Size(410, 450)
    $form.StartPosition = "CenterScreen"
    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::$($Config.FormBorderStyle)
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.TopMost = $Config.AlwaysOnTop

    $Script:ActionButton = New-StyledButton -Text $Config.ActionButtonText `
        -Location (New-Object System.Drawing.Point(65, 320)) `
        -Size (New-Object System.Drawing.Size(280, 65)) `
        -ClickAction $(if ($Uninstall) { ${function:Uninstall-Software} } else { ${function:Install-Software} })
    $form.Controls.Add($Script:ActionButton)

    if ($Config.EnableGuideButton -and -not $Uninstall) {
        $guideButton = New-StyledButton -Text $Config.GuideButtonText `
            -Location (New-Object System.Drawing.Point(65, 240)) `
            -Size (New-Object System.Drawing.Size(280, 65)) `
            -ClickAction ${function:Open-Guide}
        $form.Controls.Add($guideButton)
    }

    $Script:WaitLabel = New-Object System.Windows.Forms.Label
    $Script:WaitLabel.Text = $Config.WaitText
    $Script:WaitLabel.Location = New-Object System.Drawing.Point(65, 320)
    $Script:WaitLabel.Size = New-Object System.Drawing.Size(280, 65)
    $Script:WaitLabel.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $Script:WaitLabel.Font = New-Object System.Drawing.Font("Arial", 14, [System.Drawing.FontStyle]::Bold)
    $Script:WaitLabel.ForeColor = [System.Drawing.ColorTranslator]::FromHtml($Config.ButtonTextColor)
    $Script:WaitLabel.BackColor = [System.Drawing.ColorTranslator]::FromHtml($Config.ButtonColor)
    $Script:WaitLabel.Visible = $false
    $form.Controls.Add($Script:WaitLabel)

    $iconPath = Join-Path $PSScriptRoot $Config.IconFileName
    if (Test-Path $iconPath) {
        $icon = New-Object System.Drawing.Icon($iconPath)
        $form.Icon = $icon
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