#Requires -RunAsAdministrator
# CATALYST DEPLOYER - Enterprise Universal Installer/Uninstaller
# Version 5.4.0 | Author: Lorenzo Scozzafava
# Compact high-performance template for Intune, SCCM, MDM deployment

param([switch]$Uninstall, [switch]$Silent)

$Config = @{
    # Application Info
    AppName = "Software Installer"
    AppVersion = "1.0.0"
    AppVendor = "Your Company"

    # Setup & Uninstall
    SetupFileName = "setup.exe"
    SetupParameters = "/s /norestart"
    UninstallMethod = "GUID"  # Options: GUID, MSI, ProgramName, Custom
    UninstallGUID = "{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}"

    # UI & Behavior
    RequiresReboot = $false
    EnableGUI = $true
    AlwaysOnTop = $true
    EstimatedInstallMinutes = 10

    # Optional Features
    EnableGuideButton = $false
    GuideFileName = ""
    IconFileName = "img\icon.ico"
    LogoFileName = ""

    # Messages
    CompletionMessage = "Installation completed successfully."
}

$Global:LogPath = "C:\ProgramData\Logs"
$Global:LogFile = Join-Path $Global:LogPath (if ($Uninstall) { "Uninstallation.log" } else { "Installation.log" })

function Write-Log {
    param([string]$Message, [ValidateSet("Info", "Warning", "Error", "Success")][string]$Level = "Info")
    $time = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $logMsg = "[$time] [$Level] $Message"

    # Console colors
    $colors = @{ "Error" = "Red"; "Warning" = "Yellow"; "Success" = "Green"; "Info" = "White" }
    Write-Host $logMsg -ForegroundColor $colors[$Level]

    # Log file
    if (-not (Test-Path $Global:LogPath)) { mkdir $Global:LogPath | Out-Null }
    Add-Content -Path $Global:LogFile -Value $logMsg -ErrorAction SilentlyContinue
}

function Show-Error {
    param([string]$Message)
    Write-Log "ERROR: $Message" "Error"
    if (-not $Silent) {
        [System.Windows.Forms.MessageBox]::Show($Message, "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
    }
}

function New-StyledButton {
    param([string]$Text, [System.Drawing.Point]$Location, [System.Drawing.Size]$Size, [scriptblock]$Click)
    $btn = New-Object System.Windows.Forms.Button
    $btn.Text = $Text; $btn.Location = $Location; $btn.Size = $Size
    $btn.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Regular)
    $btn.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $btn.FlatAppearance.BorderSize = 0
    $btn.BackColor = [System.Drawing.Color]::FromArgb(0, 120, 215)  # Azure Blue
    $btn.ForeColor = [System.Drawing.Color]::White
    $btn.FlatAppearance.MouseOverBackColor = [System.Drawing.Color]::FromArgb(0, 100, 195)
    $btn.FlatAppearance.MouseDownBackColor = [System.Drawing.Color]::FromArgb(0, 80, 175)
    $btn.Add_Click($Click)
    return $btn
}

function Install-Software {
    Write-Log "Starting installation..." "Info"
    $Global:ActionBtn.Enabled = $false
    $Global:ActionBtn.Text = "Installing..."

    try {
        $tempPath = Join-Path $env:TEMP $Config.SetupFileName
        Copy-Item -Path (Join-Path $PSScriptRoot $Config.SetupFileName) -Destination $tempPath -Force
        Start-Process -FilePath $tempPath -ArgumentList $Config.SetupParameters -Wait -NoNewWindow
        Remove-Item $tempPath -Force -ErrorAction SilentlyContinue

        Write-Log "Installation completed successfully" "Success"
        if (-not $Silent) {
            [System.Windows.Forms.MessageBox]::Show($Config.CompletionMessage, "Success", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
            $Global:Form.Close()
        }
    } catch {
        Show-Error "Installation failed: $_"
    }
}

function Uninstall-Software {
    Write-Log "Starting uninstallation..." "Info"
    $Global:ActionBtn.Enabled = $false
    $Global:ActionBtn.Text = "Uninstalling..."

    try {
        switch ($Config.UninstallMethod) {
            "GUID" {
                $path = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$($Config.UninstallGUID)"
                $uninstStr = (Get-ItemProperty -Path $path -Name UninstallString -ErrorAction SilentlyContinue).UninstallString
                if ($uninstStr) {
                    Start-Process "cmd.exe" -ArgumentList "/c $uninstStr /quiet" -Wait -NoNewWindow
                } else {
                    throw "Uninstall string not found for GUID: $($Config.UninstallGUID)"
                }
            }
            "MSI" {
                if (Test-Path $Config.UninstallMSIFile) {
                    Start-Process "msiexec.exe" -ArgumentList "/x `"$($Config.UninstallMSIFile)`" /qn" -Wait -NoNewWindow
                } else {
                    throw "MSI file not found"
                }
            }
            "ProgramName" {
                $app = Get-WmiObject -Class Win32_Product | Where-Object { $_.Name -like "*$($Config.UninstallProgramName)*" }
                if ($app) { $app.Uninstall() } else { throw "Program not found" }
            }
            "Custom" {
                if ($Config.CustomUninstallString) { Invoke-Expression $Config.CustomUninstallString }
            }
        }

        Write-Log "Uninstallation completed successfully" "Success"
        if (-not $Silent) {
            [System.Windows.Forms.MessageBox]::Show("Uninstallation completed successfully.", "Success", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
            $Global:Form.Close()
        }
    } catch {
        Show-Error "Uninstallation failed: $_"
    }
}

function New-MainForm {
    $form = New-Object System.Windows.Forms.Form
    $form.Text = if ($Uninstall) { "$($Config.AppName) - Uninstaller" } else { "$($Config.AppName) - Installer v$($Config.AppVersion)" }
    $form.StartPosition = "CenterScreen"
    $form.Size = New-Object System.Drawing.Size(500, 600)
    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedSingle
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.TopMost = $Config.AlwaysOnTop
    $form.BackColor = [System.Drawing.Color]::FromArgb(25, 25, 25)

    # Title Label
    $titleLabel = New-Object System.Windows.Forms.Label
    $titleLabel.Text = if ($Uninstall) { "Uninstall $($Config.AppName)" } else { "Install $($Config.AppName)" }
    $titleLabel.ForeColor = [System.Drawing.Color]::White
    $titleLabel.Font = New-Object System.Drawing.Font("Segoe UI", 16, [System.Drawing.FontStyle]::Bold)
    $titleLabel.AutoSize = $true
    $titleLabel.Location = New-Object System.Drawing.Point(20, 20)
    $form.Controls.Add($titleLabel)

    # Subtitle Label
    $subtitleLabel = New-Object System.Windows.Forms.Label
    $subtitleLabel.Text = if ($Uninstall) { "Version $($Config.AppVersion)" } else { "Version $($Config.AppVersion) | Vendor: $($Config.AppVendor)" }
    $subtitleLabel.ForeColor = [System.Drawing.Color]::FromArgb(170, 170, 170)
    $subtitleLabel.Font = New-Object System.Drawing.Font("Segoe UI", 10)
    $subtitleLabel.AutoSize = $true
    $subtitleLabel.Location = New-Object System.Drawing.Point(20, 50)
    $form.Controls.Add($subtitleLabel)

    # Separator Line
    $separator = New-Object System.Windows.Forms.Label
    $separator.BackColor = [System.Drawing.Color]::FromArgb(60, 60, 60)
    $separator.Size = New-Object System.Drawing.Size(460, 1)
    $separator.Location = New-Object System.Drawing.Point(20, 75)
    $form.Controls.Add($separator)

    # Log Output Box
    $logBox = New-Object System.Windows.Forms.RichTextBox
    $logBox.Location = New-Object System.Drawing.Point(20, 90)
    $logBox.Size = New-Object System.Drawing.Size(460, 350)
    $logBox.BackColor = [System.Drawing.Color]::FromArgb(35, 35, 35)
    $logBox.ForeColor = [System.Drawing.Color]::White
    $logBox.Font = New-Object System.Drawing.Font("Consolas", 9)
    $logBox.ReadOnly = $true
    $logBox.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $form.Controls.Add($logBox)

    # Store reference globally
    $Global:LogTextBox = $logBox

    # Status Label
    $statusLabel = New-Object System.Windows.Forms.Label
    $statusLabel.Text = "Ready"
    $statusLabel.ForeColor = [System.Drawing.Color]::FromArgb(0, 200, 100)
    $statusLabel.Font = New-Object System.Drawing.Font("Segoe UI", 10)
    $statusLabel.AutoSize = $true
    $statusLabel.Location = New-Object System.Drawing.Point(20, 450)
    $form.Controls.Add($statusLabel)

    # Action Button
    $Global:ActionBtn = New-StyledButton -Text (if ($Uninstall) { "Uninstall" } else { "Install" }) `
        -Location (New-Object System.Drawing.Point(20, 480)) `
        -Size (New-Object System.Drawing.Size(220, 50)) `
        -Click $(if ($Uninstall) { ${function:Uninstall-Software} } else { ${function:Install-Software} })
    $form.Controls.Add($Global:ActionBtn)

    # Guide Button (if enabled)
    if ($Config.EnableGuideButton -and -not $Uninstall -and $Config.GuideFileName) {
        $guideBtn = New-StyledButton -Text "User Guide" `
            -Location (New-Object System.Drawing.Point(260, 480)) `
            -Size (New-Object System.Drawing.Size(220, 50)) `
            -Click { Start-Process (Join-Path $PSScriptRoot $Config.GuideFileName) }
        $form.Controls.Add($guideBtn)
    }

    # Close Button
    $closeBtn = New-Object System.Windows.Forms.Button
    $closeBtn.Text = "Close"
    $closeBtn.Location = New-Object System.Drawing.Point(20, 540)
    $closeBtn.Size = New-Object System.Drawing.Size(460, 40)
    $closeBtn.Font = New-Object System.Drawing.Font("Segoe UI", 10)
    $closeBtn.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $closeBtn.FlatAppearance.BorderSize = 1
    $closeBtn.FlatAppearance.BorderColor = [System.Drawing.Color]::FromArgb(60, 60, 60)
    $closeBtn.BackColor = [System.Drawing.Color]::FromArgb(45, 45, 45)
    $closeBtn.ForeColor = [System.Drawing.Color]::White
    $closeBtn.Add_Click({ $form.Close() })
    $form.Controls.Add($closeBtn)

    # Try to set icon if it exists
    if ($Config.IconFileName -and (Test-Path (Join-Path $PSScriptRoot $Config.IconFileName))) {
        try {
            $form.Icon = [System.Drawing.Icon]::ExtractAssociatedIcon((Join-Path $PSScriptRoot $Config.IconFileName))
        } catch { }
    }

    return $form
}

# Main Execution
try {
    Set-Location $PSScriptRoot
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing

    Write-Log "Catalyst Deployer v5.4.0 started" "Info"

    if ($Silent) {
        Write-Log "Running in silent mode" "Info"
        if ($Uninstall) { Uninstall-Software } else { Install-Software }
    } else {
        if ($Config.EnableGUI) {
            $Global:Form = New-MainForm
            $Global:Form.ShowDialog() | Out-Null
        } else {
            if ($Uninstall) { Uninstall-Software } else { Install-Software }
        }
    }

    Write-Log "Execution completed" "Success"
} catch {
    Write-Log "CRITICAL ERROR: $_" "Error"
    Show-Error "An unexpected error occurred: $_"
    exit 1
}
