#MSC INSTALLER/UNINSTALLER SCRIPT 
#Version 3.3.1
#Author: Lorenzo Scozzafava

param([switch]$uninstall, [switch]$silent)

$config = @{
    LogFileName = "Dell_wireless_Qualcomm_snapdragonx62.log"
    InstallerTitle = "Software Installer"
     UninstallerTitle = "Software Uninstaller"
    InstallButtonText = "Install Dell Wireless Driver"
     UninstallButtonText = "Uninstall Software"
    WaitText = "Please wait..."
     GuideButtonText = "Open User Guide"
    CompletionMessageInstall = "Installation completed successfully."
    CompletionMessageUninstall = "Uninstallation completed successfully."
    EnableGuideButton = $false; EnableCompletionMessage = $true
    EnableDriverInstallation = $true; EnableAlwaysOnTop = $false
    DriverFileName = "driver_file.inf"
    SetupFileName = "Dell.EXE"
    SetupParameters = "/s /i"
    GuideFileName = "guide_file.pdf"
    IconFileName = "img\logo.ico"
    BackgroundImageFileName = "img\receita.png"

    UninstallMethod = "GUID"
    UninstallGUID = "{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}"
    UninstallMSIFile = ""
    UninstallProgramName = ""
    CustomUninstallString = ""
}

$script:LogPath = "C:\ProgramData\MSC\Logs"
$script:ButtonAction = $null

function Write-Log($message) {
    $logMessage = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss'): $message"
    Write-Host $logMessage
    Add-Content -Path (Join-Path $script:LogPath $config.LogFileName) -Value $logMessage -ErrorAction SilentlyContinue
}

function Show-ErrorMessage($message) {
    Write-Log "ERROR: $message"
    if (-not $silent) { [System.Windows.Forms.MessageBox]::Show($message, "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error) }
}

function New-StyledButton($Text, $Location, $Size, $ClickAction) {
    $button = New-Object System.Windows.Forms.Button
    $button.Font = New-Object System.Drawing.Font("Segoe UI", 10)
    $button.Location = $Location; $button.Size = $Size; $button.Text = $Text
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
    @($config.SetupFileName, $config.DriverFileName, $config.GuideFileName) | ForEach-Object {
        $fullPath = Join-Path $env:TEMP $_
        if (Test-Path $fullPath) { Remove-Item $fullPath -Force -ErrorAction SilentlyContinue }
    }
}

function Install-Software {
    Write-Log "Starting installation process..."
    if (-not $silent) { $script:ButtonAction.Enabled = $false; $script:ButtonAction.Text = $config.WaitText }
    
    $destSetupPath = Join-Path $env:TEMP $config.SetupFileName
    Copy-Item -Path (Join-Path $PSScriptRoot $config.SetupFileName) -Destination $destSetupPath -Force
    
    if ($config.EnableDriverInstallation) {
        $destDriverPath = Join-Path $env:TEMP $config.DriverFileName
        Copy-Item -Path (Join-Path $PSScriptRoot $config.DriverFileName) -Destination $destDriverPath -Force
        Start-Process pnputil -ArgumentList "/add-driver `"$destDriverPath`" /install" -Wait -NoNewWindow
    }
    
    Start-Process $destSetupPath -ArgumentList $config.SetupParameters -Wait -NoNewWindow
    
    Remove-TempFiles
    if ($config.EnableCompletionMessage -and -not $silent) {
        [System.Windows.Forms.MessageBox]::Show($config.CompletionMessageInstall, "Installation Complete", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
    }
    if (-not $silent) { $form.Close() }
}

function Uninstall-Software {
    Write-Log "Starting uninstallation process..."
    if (-not $silent) { $script:ButtonAction.Enabled = $false; $script:ButtonAction.Text = $config.WaitText }
    
    switch ($config.UninstallMethod) {
        "GUID" {
            $uninstallString = (Get-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$($config.UninstallGUID)" -Name UninstallString -ErrorAction SilentlyContinue).UninstallString
            if ($uninstallString) { Start-Process "cmd.exe" -ArgumentList "/c $uninstallString /quiet" -Wait -NoNewWindow }
            else { Show-ErrorMessage "Uninstall string not found for GUID: $($config.UninstallGUID)" }
        }
        "MSI" { 
            if (Test-Path $config.UninstallMSIFile) { Start-Process "msiexec.exe" -ArgumentList "/x `"$($config.UninstallMSIFile)`" /qn" -Wait -NoNewWindow }
            else { Show-ErrorMessage "MSI file not found: $($config.UninstallMSIFile)" }
        }
        "ProgramName" {
            $app = Get-WmiObject -Class Win32_Product | Where-Object { $_.Name -like "*$($config.UninstallProgramName)*" }
            if ($app) { $app.Uninstall() }
            else { Show-ErrorMessage "Program not found: $($config.UninstallProgramName)" }
        }
        "Custom" { 
            if ($config.CustomUninstallString) { Invoke-Expression $config.CustomUninstallString }
            else { Show-ErrorMessage "Custom uninstall string not specified." }
        }
        default { Show-ErrorMessage "Invalid uninstall method specified." }
    }
    
    Remove-TempFiles
    if ($config.EnableCompletionMessage -and -not $silent) {
        [System.Windows.Forms.MessageBox]::Show($config.CompletionMessageUninstall, "Uninstallation Complete", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
    }
    if (-not $silent) { $form.Close() }
}

function New-MainForm {
    $form = New-Object System.Windows.Forms.Form
    $form.StartPosition = "CenterScreen"
    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::Fixed3D
    $form.MaximizeBox = $false; $form.MinimizeBox = $false
    $form.Size = New-Object System.Drawing.Size(380, 380)
    $form.Text = if ($uninstall) { $config.UninstallerTitle } else { $config.InstallerTitle }
    $form.TopMost = $config.EnableAlwaysOnTop

    $script:ButtonAction = New-StyledButton -Text $(if ($uninstall) { $config.UninstallButtonText } else { $config.InstallButtonText }) `
        -Location (New-Object System.Drawing.Point(25, 260)) -Size (New-Object System.Drawing.Size(280, 65)) `
        -ClickAction $(if ($uninstall) { ${function:Uninstall-Software} } else { ${function:Install-Software} })
    $form.Controls.Add($script:ButtonAction)

    if ($config.EnableGuideButton -and -not $uninstall) {
        $ButtonGuide = New-StyledButton -Text $config.GuideButtonText -Location (New-Object System.Drawing.Point(25, 180)) `
            -Size (New-Object System.Drawing.Size(280, 65)) -ClickAction { Start-Process (Join-Path $PSScriptRoot $config.GuideFileName) }
        $form.Controls.Add($ButtonGuide)
    }

    $form.Icon = [System.Drawing.Icon]::ExtractAssociatedIcon((Join-Path $PSScriptRoot $config.IconFileName))
    $form.BackgroundImage = [System.Drawing.Image]::FromFile((Join-Path $PSScriptRoot $config.BackgroundImageFileName))
    $form.BackgroundImageLayout = [System.Windows.Forms.ImageLayout]::Stretch

    return $form
}

# Main Execution
try {
    if (-not (Test-Path $script:LogPath)) { New-Item -ItemType Directory -Path $script:LogPath -Force | Out-Null }
    Set-Location $PSScriptRoot
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing

    if ($silent) {
        Write-Log "Running in silent mode"
        if ($uninstall) { Uninstall-Software } else { Install-Software }
    } else {
        $form = New-MainForm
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