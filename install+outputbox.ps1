<#
.SYNOPSIS
    Template Aggiornato per Installer/Uninstaller PowerShell
.DESCRIPTION
    Questo script fornisce un'interfaccia grafica e una modalità silenziosa per l'installazione o la disinstallazione di software.
.NOTES
    Versione: 1.1.0
    Autore: Lorenzo Scozzafava
#>

[CmdletBinding()]
param(
    [switch]$Uninstall,
    [switch]$Silent,
    [string]$LogPath = "C:\ProgramData\MSC\Logs"
)

# Configurazione
$Script:Config = @{
    LogFileName             = if ($Uninstall) { "Uninstallation.log" } else { "Installation.log" }
    WindowTitle             = if ($Uninstall) { "Uninstall Software" } else { "Install Software" }
    ActionButtonText        = if ($Uninstall) { "Uninstall" } else { "Install" }
    WaitText                = "Please wait..."
    CompletionMessage       = if ($Uninstall) { "Uninstallation completed." } else { "Installation completed." }
    
    AlwaysOnTop             = $false
    SetupFileName           = "SoftwareSetup.exe"
    SetupParameters         = "/silent"
    IconFileName            = "img\icon.ico"
    BackgroundImageFileName = "img\background.png"
    UninstallParameters     = "/silent /uninstall"

    ButtonColor             = "#DAD187"  # giallo msc
    ButtonTextColor         = "#000000"  # nero
    FormBorderStyle         = "None"

    EnableOutputBox         = $true  # Nuova variabile per abilitare/disabilitare l'OutputBox
}

$Script:LogPath = $LogPath
$Script:InstallerPath = Join-Path $PSScriptRoot $Config.SetupFileName
$Script:Form = $null
$Script:ActionButton = $null
$Script:WaitLabel = $null
$Script:OutputBox = $null

function Write-Log {
    param(
        [string]$Message,
        [string]$Color = "White"
    )
    $logFile = Join-Path $Script:LogPath $Config.LogFileName
    $timeStamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    "$timeStamp - $Message" | Out-File -FilePath $logFile -Append
    Write-Host $Message -ForegroundColor $Color
    if (-not $Silent -and $null -ne $Script:OutputBox -and $Config.EnableOutputBox) {
        Update-OutputBox -Message $Message -Color $Color
    }
}

function Update-OutputBox {
    param(
        [string]$Message,
        [string]$Color = "black"
    )
    if ($null -eq $Script:OutputBox -or -not $Config.EnableOutputBox) { return }

    if ($Script:OutputBox.InvokeRequired) {
        $Script:OutputBox.Invoke([System.Windows.Forms.MethodInvoker] {
                $Script:OutputBox.SelectionColor = [System.Drawing.Color]::FromName($Color)
                $Script:OutputBox.AppendText($Message + "`r`n")
                $Script:OutputBox.ScrollToCaret()
            })
    }
    else {
        $Script:OutputBox.SelectionColor = [System.Drawing.Color]::FromName($Color)
        $Script:OutputBox.AppendText($Message + "`r`n")
        $Script:OutputBox.ScrollToCaret()
    }
}

function Show-ErrorMessage {
    param([string]$Message)
    Write-Log "ERROR: $Message" -Color "Red"
    if (-not $Silent -and -not $Config.AlwaysOnTop) {
        [System.Windows.Forms.MessageBox]::Show($Message, "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
    }
}

function Initialize-Environment {
    if (-not (Test-Path -Path $Script:LogPath)) {
        New-Item -ItemType Directory -Path $Script:LogPath -Force | Out-Null
    }
    Set-Location $PSScriptRoot
    Write-Log "Script started. Current directory: $PSScriptRoot" -Color "Cyan"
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
    if ($null -eq $Script:Form) { return }
    if ($IsWaiting) {
        $Script:ActionButton.Visible = $false
        $Script:WaitLabel.Visible = $true
    }
    else {
        $Script:ActionButton.Visible = $true
        $Script:WaitLabel.Visible = $false
    }
    $Script:Form.Refresh()
}

function Start-SoftwareProcess {
    param ([string]$Arguments)
    $process = Start-Process -FilePath $Script:InstallerPath -ArgumentList $Arguments -PassThru
    return $process
}

function Is-SoftwareInstalled {
    # Implementa la logica per verificare se il software è installato
    # Esempio:
    # $softwarePath = "C:\Program Files\Software\software.exe"
    # return Test-Path $softwarePath
    return $false
}

function Install-Software {
    Write-Log "Starting software installation..." -Color "Cyan"
    Set-WaitState -IsWaiting $true

    try {
        if (-not (Test-Path $Script:InstallerPath)) {
            throw "Installer not found at: $Script:InstallerPath"
        }

        $process = Start-SoftwareProcess -Arguments $Config.SetupParameters
        $process.WaitForExit()
        $exitCode = $process.ExitCode

        if ($exitCode -eq 0) {
            Write-Log "Software installation completed successfully." -Color "Green"
        }
        else {
            Write-Log "Software installation failed with code: $exitCode" -Color "Red"
        }

        return $exitCode
    }
    catch {
        Write-Log "Error during software installation: $_" -Color "Red"
        return -1
    }
    finally {
        Set-WaitState -IsWaiting $false
    }
}

function Uninstall-Software {
    Write-Log "Starting software uninstallation..." -Color "Cyan"
    Set-WaitState -IsWaiting $true

    try {
        $process = Start-SoftwareProcess -Arguments $Config.UninstallParameters
        $process.WaitForExit()
        $exitCode = $process.ExitCode

        if ($exitCode -eq 0) {
            Write-Log "Software uninstallation completed successfully" -Color "Green"
        }
        else {
            Write-Log "WARNING: Software uninstallation completed with code $exitCode" -Color "Yellow"
        }

        return $exitCode
    }
    catch {
        Write-Log "Error during software uninstallation: $_" -Color "Red"
        return -1
    }
    finally {
        Set-WaitState -IsWaiting $false
    }
}

function New-MainForm {
    try {
        Add-Type -AssemblyName System.Windows.Forms
        Add-Type -AssemblyName System.Drawing
    }
    catch {
        Write-Log "Error loading required assemblies: $_" -Color "Red"
        return $null
    }

    $backgroundPath = Join-Path $PSScriptRoot $Config.BackgroundImageFileName
    if (-not (Test-Path $backgroundPath)) {
        Write-Log "Background image not found: $backgroundPath" -Color "Yellow"
        return $null
    }

    try {
        $backgroundImage = [System.Drawing.Image]::FromFile($backgroundPath)
    }
    catch {
        Write-Log "Error loading background image: $_" -Color "Red"
        return $null
    }

    $form = New-Object System.Windows.Forms.Form
    $form.Text = $Config.WindowTitle
    $form.Size = New-Object System.Drawing.Size ($backgroundImage.Width), ($backgroundImage.Height)
    $form.StartPosition = "CenterScreen"
    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::$($Config.FormBorderStyle)
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.TopMost = $Config.AlwaysOnTop

    if ($Config.EnableOutputBox) {
        $Script:OutputBox = New-Object System.Windows.Forms.RichTextBox
        $Script:OutputBox.Location = New-Object System.Drawing.Point ($form.Width * 0.15), ($form.Height * 0.45)
        $Script:OutputBox.Size = New-Object System.Drawing.Size ($form.Width * 0.7), ($form.Height * 0.25)
        $Script:OutputBox.BackColor = [System.Drawing.Color]::Black
        $Script:OutputBox.ForeColor = [System.Drawing.Color]::White
        $Script:OutputBox.Font = New-Object System.Drawing.Font("Consolas", 8)
        $Script:OutputBox.ReadOnly = $true
        $Script:OutputBox.Multiline = $true
        $Script:OutputBox.ScrollBars = "Vertical"
        $Script:OutputBox.BorderStyle = [System.Windows.Forms.BorderStyle]::None
        $form.Controls.Add($Script:OutputBox)
    }

    $Script:ActionButton = New-StyledButton -Text $Config.ActionButtonText `
        -Location (New-Object System.Drawing.Point ($form.Width * 0.15), ($form.Height * 0.80)) `
        -Size (New-Object System.Drawing.Size ($form.Width * 0.7), ($form.Height * 0.15)) `
        -ClickAction {
        $Script:ActionButton.Visible = $false
        $Script:WaitLabel.Visible = $true
        if ($Uninstall) { 
            $exitCode = Uninstall-Software
        }
        else { 
            $exitCode = Install-Software
        }
        $Script:ActionButton.Visible = $true
        $Script:WaitLabel.Visible = $false
            
        if ($exitCode -eq 0) {
            if (-not $Config.AlwaysOnTop) {
                [System.Windows.Forms.MessageBox]::Show($Config.CompletionMessage, "Operation Completed", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
            }
        }
        else {
            if (-not $Config.AlwaysOnTop) {
                [System.Windows.Forms.MessageBox]::Show("Operation failed with code: $exitCode", "Operation Failed", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
            }
        }
        $form.Close()
    }
    $form.Controls.Add($Script:ActionButton)

    $Script:WaitLabel = New-Object System.Windows.Forms.Label
    $Script:WaitLabel.Text = $Config.WaitText
    $Script:WaitLabel.Location = New-Object System.Drawing.Point ($form.Width * 0.15), ($form.Height * 0.80)
    $Script:WaitLabel.Size = New-Object System.Drawing.Size ($form.Width * 0.7), ($form.Height * 0.15)
    $Script:WaitLabel.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $Script:WaitLabel.Font = New-Object System.Drawing.Font("Arial", 14, [System.Drawing.FontStyle]::Bold)
    $Script:WaitLabel.ForeColor = [System.Drawing.ColorTranslator]::FromHtml($Config.ButtonTextColor)
    $Script:WaitLabel.BackColor = [System.Drawing.ColorTranslator]::FromHtml($Config.ButtonColor)
    $Script:WaitLabel.Visible = $false
    $form.Controls.Add($Script:WaitLabel)
    
    $iconPath = Join-Path $PSScriptRoot $Config.IconFileName
    if (Test-Path $iconPath) {
        try {
            $icon = New-Object System.Drawing.Icon($iconPath)
            $form.Icon = $icon
        }
        catch {
            Write-Log "Error loading icon: $_" -Color "Yellow"
        }
    }
    
    $form.BackgroundImage = $backgroundImage
    $form.BackgroundImageLayout = [System.Windows.Forms.ImageLayout]::Stretch
    
    return $form
}

# Esecuzione Principale
try {
    Initialize-Environment
    
    if ($Silent) {
        Write-Log "Executing in silent mode" -Color "Cyan"
        if ($Uninstall) { 
            $exitCode = Uninstall-Software
        }
        else { 
            $exitCode = Install-Software
        }
        
        if ($exitCode -eq 0) {
            Write-Log "Operation completed successfully" -Color "Green"
        }
        else {
            Write-Log "Operation failed with code: $exitCode" -Color "Red"
        }
    }
    else {
        Add-Type -AssemblyName System.Windows.Forms
        Add-Type -AssemblyName System.Drawing
        $Script:Form = New-MainForm
        if ($null -eq $Script:Form) {
            throw "Unable to create main form."
        }
        $Script:Form.ShowDialog()
    }
}
catch {
    Write-Log "CRITICAL ERROR: $_" -Color "Red"
    Show-ErrorMessage "An unexpected error occurred. Check the log file for details."
}
finally {
    Write-Log "Script execution completed" -Color "Cyan"
}