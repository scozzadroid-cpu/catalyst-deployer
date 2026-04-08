#MSC INSTALLER/UNINSTALLER SCRIPT 
#Version 2.2.0
#Author: Lorenzo Scozzafava

param(
    [switch]$uninstall
)

# Configuration
$config = @{
    LogFileName = "MSC_Action.log"
    InstallerTitle = "Software Installer"
    UninstallerTitle = "Software Uninstaller"
    InstallButtonText = "Install Software"
    UninstallButtonText = "Uninstall Software"
    WaitText = "Please wait..."
    GuideButtonText = "Open User Guide"
    CompletionMessageInstall = "Installation completed successfully."
    CompletionMessageUninstall = "Uninstallation completed successfully."
    
    EnableGuideButton = $true
    EnableCompletionMessage = $true
    EnableDriverInstallation = $true

    DriverFileName = "<driver_file>.inf"
    SetupFileName = "<setup_file>.exe"
    GuideFileName = "<guide_file>.pdf"
    IconFileName = "<icon_file>.ico"
    BackgroundImageFileName = "<background_image>.png"

    # Uninstall configuration
    # Choose one method and fill in the details
    UninstallMethod = "GUID"  # Options: "GUID", "MSI", "ProgramName"
    UninstallGUID = "{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}"
    # UninstallMSIFile = "$PSScriptRoot\Uninstall.msi"
    # UninstallProgramName = "Software Name"
}

# Ensure required directories exist
$dirs = @("C:\Temp", "C:\ProgramData\MSC\Logs")
foreach ($dir in $dirs) {
    if (-not (Test-Path -Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
}

# Start logging
Start-Transcript -Path "C:\ProgramData\MSC\Logs\$($config.LogFileName)"
Set-Location $PSScriptRoot

# Load required assemblies
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# Helper function to create buttons
function New-StyledButton {
    param($Text, $Location, $Size, $ClickAction)
    $button = New-Object System.Windows.Forms.Button
    $button.Font = New-Object System.Drawing.Font("Segoe UI", 10)
    $button.Location = $Location
    $button.Size = $Size
    $button.Text = $Text
    $button.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $button.FlatAppearance.BorderSize = 0
    $button.BackColor = [System.Drawing.Color]::FromArgb(220, 220, 220)
    $button.ForeColor = [System.Drawing.Color]::Black
    $button.FlatAppearance.MouseOverBackColor = [System.Drawing.Color]::FromArgb(200, 200, 200)
    $button.FlatAppearance.MouseDownBackColor = [System.Drawing.Color]::FromArgb(180, 180, 180)
    $button.Add_Click($ClickAction)
    return $button
}

# Install function
function Install-Software {
    $ButtonAction.Enabled = $false
    $ButtonAction.Text = $config.WaitText
    $ButtonAction.Refresh()
    
    Copy-Item -Path "$PSScriptRoot\*" -Destination "C:\Temp" -Recurse -Force
    
    if ($config.EnableDriverInstallation -and $config.DriverFileName) {
        pnputil /add-driver "C:\Temp\$($config.DriverFileName)" /install
    }
    
    Start-Process "C:\Temp\$($config.SetupFileName)" -Wait

    if ($config.EnableCompletionMessage) {
        [System.Windows.Forms.MessageBox]::Show($config.CompletionMessageInstall, "Installation Complete", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
    }

    $form.Close()
}

# Uninstall function
function Uninstall-Software {
    $ButtonAction.Enabled = $false
    $ButtonAction.Text = $config.WaitText
    $ButtonAction.Refresh()
    
    switch ($config.UninstallMethod) {
        "GUID" {
            if ($config.UninstallGUID) {
                $uninstallString = $null
                $registryPaths = @(
                    "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$($config.UninstallGUID)",
                    "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\$($config.UninstallGUID)"
                )
                
                foreach ($path in $registryPaths) {
                    $uninstallString = (Get-ItemProperty -Path $path -Name UninstallString -ErrorAction SilentlyContinue).UninstallString
                    if ($uninstallString) { break }
                }

                if ($uninstallString) {
                    Start-Process "cmd.exe" -ArgumentList "/c $uninstallString /quiet" -Wait
                } else {
                    [System.Windows.Forms.MessageBox]::Show("Uninstall string not found for GUID: $($config.UninstallGUID)", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
                }
            } else {
                [System.Windows.Forms.MessageBox]::Show("Uninstall GUID not specified in configuration.", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
            }
        }
        "MSI" {
            if ($config.UninstallMSIFile -and (Test-Path $config.UninstallMSIFile)) {
                Start-Process "msiexec.exe" -ArgumentList "/x `"$($config.UninstallMSIFile)`" /qn" -Wait
            } else {
                [System.Windows.Forms.MessageBox]::Show("MSI file not found or not specified: $($config.UninstallMSIFile)", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
            }
        }
        "ProgramName" {
            if ($config.UninstallProgramName) {
                $app = Get-WmiObject -Class Win32_Product | Where-Object { $_.Name -like "*$($config.UninstallProgramName)*" }
                if ($app) {
                    $app.Uninstall()
                } else {
                    [System.Windows.Forms.MessageBox]::Show("Program not found: $($config.UninstallProgramName)", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
                }
            } else {
                [System.Windows.Forms.MessageBox]::Show("Uninstall program name not specified in configuration.", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
            }
        }
        default {
            [System.Windows.Forms.MessageBox]::Show("Invalid uninstall method specified in configuration.", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
        }
    }

    if ($config.EnableCompletionMessage) {
        [System.Windows.Forms.MessageBox]::Show($config.CompletionMessageUninstall, "Uninstallation Complete", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
    }

    $ButtonAction.Enabled = $true
    $ButtonAction.Text = $config.UninstallButtonText
    $form.Close()
}

# Open guide function
function Open-Guide {
    if ($config.GuideFileName -and (Test-Path ".\$($config.GuideFileName)")) {
        Copy-Item -Path ".\$($config.GuideFileName)" -Destination "C:\Temp"
        Start-Process "C:\Temp\$($config.GuideFileName)"
    } else {
        [System.Windows.Forms.MessageBox]::Show("Guide file not found or not specified.", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
    }
}

# Create main form
$form = New-Object System.Windows.Forms.Form
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::Fixed3D
$form.MaximumSize = New-Object System.Drawing.Size(350, 400)
$form.Size = New-Object System.Drawing.Size(340, 380)
$form.Text = if ($uninstall) { $config.UninstallerTitle } else { $config.InstallerTitle }

# Create action button
$ButtonAction = New-StyledButton -Text $(if ($uninstall) { $config.UninstallButtonText } else { $config.InstallButtonText }) `
                                 -Location (New-Object System.Drawing.Point(25, 260)) `
                                 -Size (New-Object System.Drawing.Size(290, 65)) `
                                 -ClickAction $(if ($uninstall) { ${function:Uninstall-Software} } else { ${function:Install-Software} })
$form.Controls.Add($ButtonAction)

# Create guide button if enabled and not in uninstall mode
if ($config.EnableGuideButton -and -not $uninstall) {
    $ButtonGuide = New-StyledButton -Text $config.GuideButtonText `
                                    -Location (New-Object System.Drawing.Point(25, 180)) `
                                    -Size (New-Object System.Drawing.Size(290, 65)) `
                                    -ClickAction ${function:Open-Guide}
    $form.Controls.Add($ButtonGuide)
}

# Set form icon
try {
    $form.Icon = [System.Drawing.Icon]::ExtractAssociatedIcon(".\$($config.IconFileName)")
}
catch {
    Write-Host "Icon file not found."
}

# Set form background image
try {
    $form.BackgroundImage = [System.Drawing.Image]::FromFile(".\$($config.BackgroundImageFileName)")
}
catch {
    Write-Host "Background image file not found."
}

# Show form
$form.ShowDialog()

Stop-Transcript