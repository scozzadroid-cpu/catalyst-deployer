# Enhanced Citrix Workspace Installation/Uninstallation Script - NO MESSAGEBOX VERSION
# Version: 11.1.0-Unified-Enhanced-NoMsgBox-WithTimeout
# Author: Lorenzo Scozzafava (Enhanced with Timeout and Alternative Download)

[CmdletBinding()]
param(
    [switch]$Uninstall,
    [switch]$Silent,
    [string]$DesiredVersion = "25.07",
    [string]$LogPath = "C:\ProgramData\MSC\Logs",
    [bool]$ForceOnTop = $false
)

$Script:Config = @{
    LogFileName             = if ($Uninstall) { "CitrixUninstallation2507ltsr.log" } else { "CitrixInstallation2507.log" }
    WindowTitle             = if ($Uninstall) { "Enhanced Uninstall Citrix Workspace" } else { "Enhanced Install Citrix Workspace" }
    ActionButtonText        = if ($Uninstall) { "Uninstall" } else { "Install" }
    WaitText                = "Please wait..."
    CompletionMessage       = if ($Uninstall) { "Uninstallation completed." } else { "Installation completed." }
    
    AlwaysOnTop             = $ForceOnTop
    SetupFileName           = "CitrixWorkspaceApp.exe"
SetupParameters = "/silent ADDLOCAL=ReceiverInside,ICA_Client,USB,DesktopViewer,AM,SSON,SelfService,WebHelper,CitrixEnterpriseBrowser InstallEPAClient=N /includeSSON /InstallEmbeddedBrowser=Y ENABLE_SSON=Yes /AutoUpdateCheck=disabled"
    IconFileName            = "img\icon.ico"
    BackgroundImageFileName = "img\background.png"
    UninstallParameters     = "/silent /uninstall"
    
    DotNetRuntimeFileName   = "dotnet-runtime-6.0.33-win-x86.exe"
    DotNetRuntimeParameters = "/install /quiet /norestart"
    
    AlternativeSetupUrl     = "https://downloads.citrix.com/25245/CitrixWorkspaceFullInstaller.exe?__gda__=exp=1760522883~acl=/*~hmac=e9bb861e40087952110a391d8a5fa1dd5b89de6fbf43e1b936598abe4c231fd4"
    AlternativeSetupPath    = "C:\temp\CitrixWorkspaceApp_Alternative.exe"
    ProcessTimeoutMinutes   = 8

    ButtonColor             = "#DAD187"
    ButtonTextColor         = "#000000"
    FormBorderStyle         = "None"
}

$Script:LogPath = $LogPath
$Script:InstallerPath = Join-Path $PSScriptRoot $Config.SetupFileName
$Script:Form = $null
$Script:ActionButton = $null
$Script:WaitLabel = $null
$Script:OutputBox = $null
$Script:CountdownTimer = $null
$Script:CountdownLabel = $null
$Script:CountdownValue = 15

function Write-Log {
    param(
        [string]$Message,
        [string]$Color = "White"
    )
    $logFile = Join-Path $Script:LogPath $Config.LogFileName
    $timeStamp = Get-Date -Format "yyyy-MM-dd HH-mm-ss"
    "$timeStamp - $Message" | Out-File -FilePath $logFile -Append
    Write-Host $Message -ForegroundColor $Color
    if (-not $Silent -and $null -ne $Script:OutputBox) {
        Update-OutputBox -Message $Message -Color $Color
    }
}

function Update-OutputBox {
    param(
        [string]$Message,
        [string]$Color = "black"
    )
    if ($null -eq $Script:OutputBox) { return }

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
    Write-Log "ERROR $Message" -Color "Red"
    if (-not $Silent) {
        [System.Windows.Forms.MessageBox]::Show($Message, "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
    }
}

function Initialize-Environment {
    if (-not (Test-Path -Path $Script:LogPath)) {
        New-Item -ItemType Directory -Path $Script:LogPath -Force | Out-Null
    }
    
    if (-not (Test-Path -Path "C:\temp")) {
        New-Item -ItemType Directory -Path "C:\temp" -Force | Out-Null
    }
    
    Set-Location $PSScriptRoot
    Write-Log "Enhanced script started. Current directory $PSScriptRoot" -Color "Cyan"
}

function Download-AlternativeSetup {
    Write-Log "Downloading alternative Citrix Workspace setup..." -Color "Yellow"
    
    try {
        if (Test-Path $Config.AlternativeSetupPath) {
            Remove-Item $Config.AlternativeSetupPath -Force -ErrorAction SilentlyContinue
        }
        
        $webClient = New-Object System.Net.WebClient
        $webClient.Headers.Add("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36")
        
        Write-Log "Starting download from alternative source..." -Color "Cyan"
        $webClient.DownloadFile($Config.AlternativeSetupUrl, $Config.AlternativeSetupPath)
        
        if (Test-Path $Config.AlternativeSetupPath) {
            $fileSize = (Get-Item $Config.AlternativeSetupPath).Length / 1MB
            Write-Log "Alternative setup downloaded successfully. Size $([math]::Round($fileSize, 2)) MB" -Color "Green"
            return $true
        }
        else {
            Write-Log "Alternative setup download failed - file not found" -Color "Red"
            return $false
        }
    }
    catch {
        Write-Log "Error downloading alternative setup $_" -Color "Red"
        return $false
    }
    finally {
        if ($webClient) {
            $webClient.Dispose()
        }
    }
}

function Start-ProcessWithTimeout {
    param(
        [string]$FilePath,
        [string]$Arguments,
        [int]$TimeoutMinutes = $Config.ProcessTimeoutMinutes
    )
    
    Write-Log "Starting process $FilePath with timeout $TimeoutMinutes minutes" -Color "Yellow"
    
    try {
        $process = Start-Process -FilePath $FilePath -ArgumentList $Arguments -PassThru
        $processId = $process.Id
        
        Write-Log "Process started with PID $processId" -Color "Gray"
        
        $timeoutMs = $TimeoutMinutes * 60 * 1000
        $finished = $process.WaitForExit($timeoutMs)
        
        if ($finished) {
            $exitCode = $process.ExitCode
            Write-Log "Process completed normally with exit code $exitCode" -Color "Green"
            return @{ Success = $true; ExitCode = $exitCode; TimedOut = $false }
        }
        else {
            Write-Log "Process timed out after $TimeoutMinutes minutes. Terminating..." -Color "Red"
            
            try {
                if (-not $process.HasExited) {
                    $process.Kill()
                    $process.WaitForExit(5000)
                }
                Write-Log "Process terminated due to timeout" -Color "Yellow"
            }
            catch {
                Write-Log "Error terminating timed out process $_" -Color "Red"
            }
            
            return @{ Success = $false; ExitCode = -1; TimedOut = $true }
        }
    }
    catch {
        Write-Log "Error starting process with timeout $_" -Color "Red"
        return @{ Success = $false; ExitCode = -1; TimedOut = $false }
    }
}

function Stop-CitrixProcesses {
    Write-Log "Stopping Citrix processes..." -Color "Yellow"
    
    $processNames = @("wfica32", "concentr", "pnamain", "selfservice", "receiver", "AuthManager", "SelfServicePlugin", "CDViewer", "wfcrun32", "redirector", "CitrixReceiverUpdater")
    
    $killedCount = 0
    foreach ($processName in $processNames) {
        try {
            $processes = Get-Process -Name $processName -ErrorAction SilentlyContinue
            foreach ($process in $processes) {
                Write-Log "Stopping process $($process.ProcessName) (PID $($process.Id))" -Color "Gray"
                $process.CloseMainWindow() | Out-Null
                Start-Sleep -Seconds 2
                if (-not $process.HasExited) {
                    $process.Kill()
                }
                $killedCount++
            }
        }
        catch {
            Write-Log "Could not stop process $processName $_" -Color "Yellow"
        }
    }
    
    if ($killedCount -gt 0) {
        Write-Log "Killed $killedCount Citrix processes. Waiting 3 seconds..." -Color "Yellow"
        Start-Sleep -Seconds 3
    }
}

function Remove-CitrixRegistry {
    Write-Log "Performing registry cleanup..." -Color "Yellow"
    
    $registryPaths = @(
        "HKCU:\Software\Citrix",
        "HKLM:\SOFTWARE\Citrix",
        "HKLM:\SOFTWARE\WOW6432Node\Citrix",
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\CitrixOnlinePluginPackWeb",
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\CitrixOnlinePluginPackWeb",
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Citrix Workspace",
        "HKLM:\SYSTEM\CurrentControlSet\Services\CitrixWorkspaceUpdateService",
        "HKLM:\SYSTEM\CurrentControlSet\Services\CitrixWorkspaceUpdaterService"
    )

    foreach ($regPath in $registryPaths) {
        try {
            if (Test-Path $regPath) {
                Remove-Item -Path $regPath -Recurse -Force -ErrorAction SilentlyContinue
                Write-Log "Removed registry path $regPath" -Color "Green"
            }
        }
        catch {
            Write-Log "Error removing registry path $regPath $_" -Color "Yellow"
        }
    }
}

function Remove-CitrixFiles {
    Write-Log "Performing file system cleanup..." -Color "Yellow"
    
    $folderPaths = @(
        "C:\Program Files (x86)\Citrix",
        "C:\Program Files\Citrix", 
        "$env:APPDATA\Citrix",
        "$env:LOCALAPPDATA\Citrix",
        "$env:ProgramData\Citrix"
    )

    foreach ($folderPath in $folderPaths) {
        try {
            if (Test-Path $folderPath) {
                Remove-Item -Path $folderPath -Recurse -Force -ErrorAction SilentlyContinue
                Write-Log "Removed folder $folderPath" -Color "Green"
            }
        }
        catch {
            Write-Log "Error removing folder $folderPath $_" -Color "Yellow"
        }
    }
    
    Write-Log "Cleaning temporary files..." -Color "Yellow"
    $tempPaths = @(
        "$env:TEMP\Ctx-*",
        "$env:TEMP\CWAInstaller-*", 
        "$env:TEMP\TrolleyExpress-*"
    )

    foreach ($tempPath in $tempPaths) {
        try {
            Get-ChildItem -Path $tempPath -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        }
        catch {
            # Silent cleanup
        }
    }
}

function Invoke-MSIUninstall {
    Write-Log "Attempting MSI-based uninstallation..." -Color "Yellow"
    
    try {
        $citrixProducts = Get-WmiObject -Class Win32_Product -ErrorAction SilentlyContinue | Where-Object { 
            $_.Name -like "*Citrix*" -and ($_.Name -like "*Workspace*" -or $_.Name -like "*Receiver*" -or $_.Name -like "*ICA Client*")
        }
        
        if (-not $citrixProducts) {
            Write-Log "No Citrix products found via WMI" -Color "Gray"
            return 0
        }
        
        foreach ($product in $citrixProducts) {
            try {
                Write-Log "Uninstalling $($product.Name) - $($product.IdentifyingNumber)" -Color "Cyan"
                $result = Start-ProcessWithTimeout -FilePath "msiexec.exe" -Arguments "/x `"$($product.IdentifyingNumber)`" /quiet /norestart /l*v `"$env:TEMP\CitrixMSIUninstall-$($product.IdentifyingNumber).log`""
                
                if ($result.Success -and ($result.ExitCode -eq 0 -or $result.ExitCode -eq 1605)) {
                    Write-Log "Successfully processed $($product.Name) (Exit code $($result.ExitCode))" -Color "Green"
                }
                elseif ($result.TimedOut) {
                    Write-Log "MSI uninstall timed out for $($product.Name)" -Color "Red"
                }
                else {
                    Write-Log "Failed to uninstall $($product.Name) with code $($result.ExitCode)" -Color "Yellow"
                }
            }
            catch {
                Write-Log "Error uninstalling $($product.Name) $_" -Color "Red"
            }
        }
        
        return 0
    }
    catch {
        Write-Log "Error during MSI uninstallation $_" -Color "Red"
        return 1
    }
}

function Invoke-CitrixCleanupTool {
    Write-Log "Using Citrix CleanUp tool..." -Color "Yellow"
    
    $cleanupPaths = @(
        "C:\Program Files (x86)\Citrix\ICA Client\SelfServicePlugin\CleanUp.exe",
        "C:\Program Files\Citrix\ICA Client\SelfServicePlugin\CleanUp.exe",
        "ReceiverCleanupUtility.exe"
    )
    
    foreach ($cleanupPath in $cleanupPaths) {
        $fullPath = if (Test-Path $cleanupPath) { $cleanupPath } else { Join-Path $PSScriptRoot $cleanupPath }
        
        if (Test-Path $fullPath) {
            try {
                Write-Log "Found CleanUp tool at $fullPath" -Color "Cyan"
                $result = Start-ProcessWithTimeout -FilePath $fullPath -Arguments "/silent"
                
                if ($result.Success -and $result.ExitCode -eq 0) {
                    Write-Log "CleanUp tool completed successfully" -Color "Green"
                }
                elseif ($result.TimedOut) {
                    Write-Log "CleanUp tool timed out" -Color "Red"
                }
                else {
                    Write-Log "CleanUp tool completed with code $($result.ExitCode)" -Color "Yellow"
                }
                return $result.ExitCode
            }
            catch {
                Write-Log "CleanUp tool failed $_" -Color "Red"
            }
        }
    }
    
    Write-Log "CleanUp tool not found, continuing..." -Color "Gray"
    return 0
}

function Is-CitrixInstalled {
    $citrixPaths = @(
        "C:\Program Files (x86)\Citrix\ICA Client\wfica32.exe",
        "C:\Program Files\Citrix\ICA Client\wfica32.exe"
    )
    
    foreach ($path in $citrixPaths) {
        if (Test-Path $path) {
            return $true
        }
    }
    return $false
}

function Install-DotNetRuntime {
    Write-Log "Starting .NET Runtime 6.0.33 installation..." -Color "Cyan"
    
    $dotNetRuntimePath = Join-Path $PSScriptRoot $Config.DotNetRuntimeFileName
    if (-not (Test-Path $dotNetRuntimePath)) {
        Write-Log "ERROR .NET Runtime installer not found at $dotNetRuntimePath" -Color "Red"
        return -1
    }

    try {
        $result = Start-ProcessWithTimeout -FilePath $dotNetRuntimePath -Arguments $Config.DotNetRuntimeParameters

        if ($result.Success -and $result.ExitCode -eq 0) {
            Write-Log ".NET Runtime 6.0.33 installation completed successfully." -Color "Green"
        }
        elseif ($result.TimedOut) {
            Write-Log ".NET Runtime 6.0.33 installation timed out" -Color "Red"
        }
        else {
            Write-Log ".NET Runtime 6.0.33 installation failed with code $($result.ExitCode)" -Color "Red"
        }

        return $result.ExitCode
    }
    catch {
        Write-Log "Error during .NET Runtime installation $_" -Color "Red"
        return -1
    }
}

function Set-CitrixAutoUpdateDisabled {
    Write-Log "Applying enhanced auto-update disable methods..." -Color "Cyan"
    
    try {
        Write-Log "Configuring registry-based auto-update disable..." -Color "Yellow"
        
        $registryPaths = @(
            "HKLM:\SOFTWARE\Policies\Citrix\CitrixWorkspace",
            "HKLM:\SOFTWARE\WOW6432Node\Citrix\Dazzle",
            "HKLM:\SOFTWARE\Citrix\Dazzle",
            "HKLM:\SOFTWARE\Policies\Citrix\CitrixWorkspace\Updates"
        )

        foreach ($path in $registryPaths) {
            if (-not (Test-Path $path)) {
                New-Item -Path $path -Force | Out-Null
                Write-Log "Created registry path $path"
            }

            Set-ItemProperty -Path $path -Name "AutoUpdateCheck" -Value "disabled" -Type String -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $path -Name "EnableAutoUpdateCheck" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $path -Name "UpdatesEnabled" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $path -Name "CheckForUpdates" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $path -Name "EnableAutoUpdatePolicy" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $path -Name "AutoUpdatePolicy" -Value "Disabled" -Type String -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $path -Name "UpdateCheckEnabled" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $path -Name "NotifyUpdates" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
        }
        
        Write-Log "Disabling Citrix update services..." -Color "Yellow"
        
        $services = @("CitrixWorkspaceUpdateService", "CitrixWorkspaceUpdaterService")
        
        foreach ($serviceName in $services) {
            $service = Get-Service -Name $serviceName -ErrorAction SilentlyContinue
            if ($service) {
                if ($service.Status -eq "Running") {
                    Stop-Service -Name $serviceName -Force -ErrorAction SilentlyContinue
                    Write-Log "Stopped service $serviceName"
                }
                Set-Service -Name $serviceName -StartupType Disabled -ErrorAction SilentlyContinue
                Write-Log "Disabled service $serviceName" -Color "Green"
            }
        }

        Write-Log "Enhanced auto-update disable methods completed successfully" -Color "Green"
        return $true
    }
    catch {
        Write-Log "Error applying enhanced auto-update disable methods $_" -Color "Red"
        return $false
    }
}

function Invoke-CitrixInstallation {
    param(
        [string]$InstallerPath,
        [string]$InstallMethod
    )
    
    Write-Log "Attempting installation using $InstallMethod method..." -Color "Yellow"
    Write-Log "Installer path $InstallerPath" -Color "Gray"
    
    if (-not (Test-Path $InstallerPath)) {
        Write-Log "ERROR Installer not found at $InstallerPath" -Color "Red"
        return -1
    }
    
    $installParams = @(
        "$($Config.SetupParameters) /CleanInstall",
        "$($Config.SetupParameters) /CleanInstall /ForceInstall",
        "$($Config.SetupParameters) /ForceInstall",
        $Config.SetupParameters
    )
    
    foreach ($params in $installParams) {
        Write-Log "Trying installation with parameters $params" -Color "Cyan"
        
        $result = Start-ProcessWithTimeout -FilePath $InstallerPath -Arguments $params
        
        if ($result.Success -and $result.ExitCode -eq 0) {
            Write-Log "Installation completed successfully with $InstallMethod method" -Color "Green"
            return 0
        }
        elseif ($result.TimedOut) {
            Write-Log "Installation timed out with parameters $params. Trying next method..." -Color "Yellow"
            continue
        }
        else {
            Write-Log "Installation failed with exit code $($result.ExitCode). Trying next method..." -Color "Yellow"
            continue
        }
    }
    
    Write-Log "All installation attempts failed with $InstallMethod method" -Color "Red"
    return -1
}

function Uninstall-CitrixWorkspaceEnhanced {
    Write-Log "=== STARTING ENHANCED CITRIX WORKSPACE UNINSTALLATION ===" -Color "Cyan"
    Set-WaitState -IsWaiting $true

    try {
        $exitCodes = @()
        
        Stop-CitrixProcesses
        
        Write-Log "Step 1 - Attempting standard uninstall method..." -Color "Yellow"
        if (Test-Path $Script:InstallerPath) {
            try {
                $result = Start-ProcessWithTimeout -FilePath $Script:InstallerPath -Arguments $Config.UninstallParameters
                $exitCodes += "Standard=$($result.ExitCode)"
                
                if ($result.Success -and $result.ExitCode -eq 0) {
                    Write-Log "Standard uninstall completed successfully" -Color "Green"
                }
                elseif ($result.TimedOut) {
                    Write-Log "Standard uninstall timed out, proceeding with enhanced methods..." -Color "Yellow"
                }
                else {
                    Write-Log "Standard uninstall failed with code $($result.ExitCode), proceeding with enhanced methods..." -Color "Yellow"
                }
            }
            catch {
                Write-Log "Standard uninstall failed $_" -Color "Red"
            }
        }
        
        Start-Sleep -Seconds 2
        
        Write-Log "Step 2 - Using Citrix CleanUp tool..." -Color "Yellow"
        $cleanupExitCode = Invoke-CitrixCleanupTool
        $exitCodes += "CleanUp=$cleanupExitCode"
        
        Start-Sleep -Seconds 2
        
        Write-Log "Step 3 - MSI-based uninstallation..." -Color "Yellow"
        $msiExitCode = Invoke-MSIUninstall
        $exitCodes += "MSI=$msiExitCode"
        
        Start-Sleep -Seconds 2
        
        Stop-CitrixProcesses
        
        Write-Log "Step 4 - Registry cleanup..." -Color "Yellow"
        Remove-CitrixRegistry
        
        Write-Log "Step 5 - File system cleanup..." -Color "Yellow"  
        Remove-CitrixFiles
        
        Write-Log "Step 6 - Verifying uninstallation..." -Color "Yellow"
        Start-Sleep -Seconds 3
        $stillInstalled = Is-CitrixInstalled
        
        if (-not $stillInstalled) {
            Write-Log "ENHANCED UNINSTALLATION COMPLETED SUCCESSFULLY - Citrix Workspace is no longer detected" -Color "Green"
            $finalExitCode = 0
        }
        else {
            Write-Log "WARNING Citrix Workspace may still be partially installed" -Color "Yellow"
            $finalExitCode = 1
        }

        Write-Log "Uninstallation summary Exit codes [$($exitCodes -join ', ')]" -Color "Cyan"
        Write-Log "=== ENHANCED UNINSTALLATION COMPLETED ===" -Color "Cyan"
        
        return $finalExitCode
        
    }
    catch {
        Write-Log "CRITICAL ERROR during Enhanced Citrix Workspace uninstallation $_" -Color "Red"
        return -1
    }
}

function Install-CitrixWorkspaceEnhanced {
    Write-Log "=== STARTING ENHANCED CITRIX WORKSPACE INSTALLATION ===" -Color "Cyan"
    Set-WaitState -IsWaiting $true

    try {
        if (-not (Test-Path $Script:InstallerPath)) {
            Write-Log "Primary installer not found at $Script:InstallerPath" -Color "Yellow"
        }

        Write-Log "Performing pre-installation cleanup..." -Color "Yellow"
        $uninstallResult = Uninstall-CitrixWorkspaceEnhanced
        
        Write-Log "Waiting for system to settle..." -Color "Yellow"
        Start-Sleep -Seconds 5

        # Try primary installer first
        $exitCode = -1
        if (Test-Path $Script:InstallerPath) {
            $exitCode = Invoke-CitrixInstallation -InstallerPath $Script:InstallerPath -InstallMethod "Primary"
        }

        # If primary fails, try alternative download
        if ($exitCode -ne 0) {
            Write-Log "Primary installation failed. Trying alternative download..." -Color "Yellow"
            
            $downloadSuccess = Download-AlternativeSetup
            if ($downloadSuccess) {
                $exitCode = Invoke-CitrixInstallation -InstallerPath $Config.AlternativeSetupPath -InstallMethod "Alternative"
            }
            else {
                Write-Log "Alternative download failed. Trying .NET Runtime installation..." -Color "Yellow"
            }
        }

        # If still failing, try with .NET Runtime
        if ($exitCode -ne 0) {
            Write-Log "Installation still failing. Installing .NET Runtime and retrying..." -Color "Yellow"
            
            $dotNetExitCode = Install-DotNetRuntime
            if ($dotNetExitCode -ne 0) {
                Write-Log "WARNING .NET Runtime installation failed. Proceeding anyway..." -Color "Yellow"
            }

            Start-Sleep -Seconds 3
            
            # Retry with primary installer after .NET
            if (Test-Path $Script:InstallerPath) {
                $exitCode = Invoke-CitrixInstallation -InstallerPath $Script:InstallerPath -InstallMethod "Primary-PostDotNet"
            }
            
            # If primary still fails, retry with alternative
            if ($exitCode -ne 0 -and (Test-Path $Config.AlternativeSetupPath)) {
                $exitCode = Invoke-CitrixInstallation -InstallerPath $Config.AlternativeSetupPath -InstallMethod "Alternative-PostDotNet"
            }
        }

        if ($exitCode -eq 0) {
            Write-Log "ENHANCED CITRIX WORKSPACE INSTALLATION COMPLETED SUCCESSFULLY" -Color "Green"
            
            Write-Log "Applying enhanced anti-autoupdate protection..." -Color "Cyan"
            Start-Sleep -Seconds 3
            
            $enhancedResult = Set-CitrixAutoUpdateDisabled
            
            if ($enhancedResult) {
                Write-Log "Enhanced auto-update protection applied successfully" -Color "Green"
            }
            else {
                Write-Log "WARNING Enhanced auto-update protection failed, but installation succeeded" -Color "Yellow"
            }
        }
        else {
            Write-Log "Enhanced Citrix Workspace installation failed with all methods. Final exit code $exitCode" -Color "Red"
        }

        # Clean up alternative installer
        if (Test-Path $Config.AlternativeSetupPath) {
            try {
                Remove-Item $Config.AlternativeSetupPath -Force -ErrorAction SilentlyContinue
                Write-Log "Cleaned up alternative installer" -Color "Gray"
            }
            catch {
                Write-Log "Could not clean up alternative installer" -Color "Yellow"
            }
        }

        $logFiles = Get-ChildItem -Path $env:TEMP -Filter "CWAInstaller-*.log" -ErrorAction SilentlyContinue
        if ($logFiles) {
            Write-Log "Installation logs found. Latest log excerpts" -Color "Cyan"
            $latestLog = $logFiles | Sort-Object LastWriteTime -Descending | Select-Object -First 1
            $logContent = Get-Content $latestLog.FullName -Tail 15 -ErrorAction SilentlyContinue
            foreach ($line in $logContent) {
                Write-Log $line -Color "Gray"
            }
        }

        Write-Log "=== ENHANCED INSTALLATION COMPLETED ===" -Color "Cyan"
        return $exitCode
        
    }
    catch {
        Write-Log "CRITICAL ERROR during Enhanced Citrix Workspace installation $_" -Color "Red"
        return -1
    }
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
        $Script:CountdownLabel.Visible = $false
        if ($null -ne $Script:CountdownTimer) {
            $Script:CountdownTimer.Stop()
        }
    }
    else {
        $Script:ActionButton.Visible = $true
        $Script:WaitLabel.Visible = $false
        $Script:CountdownLabel.Visible = $false
    }
    $Script:Form.Refresh()
}

function Start-CountdownForInstall {
    if ($Uninstall) { return }
    
    $Script:CountdownValue = 15
    $Script:CountdownLabel.Visible = $true
    $Script:ActionButton.Visible = $false
    
    $Script:CountdownTimer = New-Object System.Windows.Forms.Timer
    $Script:CountdownTimer.Interval = 1000
    $Script:CountdownTimer.Add_Tick({
            $Script:CountdownValue--
            $Script:CountdownLabel.Text = "Starting installation in $($Script:CountdownValue) seconds..."
        
            if ($Script:CountdownValue -le 0) {
                $Script:CountdownTimer.Stop()
                $Script:CountdownLabel.Visible = $false
            
                $exitCode = Install-CitrixWorkspaceEnhanced
            
                Start-Sleep -Seconds 5
                Set-WaitState -IsWaiting $false
            
                if ($exitCode -eq 0) {
                    Write-Log "Operation completed successfully. Closing form automatically..." -Color "Green"
                }
                else {
                    Write-Log "Operation completed with warnings. Check log for details. Closing form..." -Color "Yellow"
                }
            
                Start-Sleep -Seconds 2
                $Script:Form.Close()
            }
        })
    $Script:CountdownTimer.Start()
}

function New-MainForm {
    try {
        Add-Type -AssemblyName System.Windows.Forms
        Add-Type -AssemblyName System.Drawing
    }
    catch {
        Write-Log "Error loading required assemblies $_" -Color "Red"
        return $null
    }

    $backgroundPath = Join-Path $PSScriptRoot $Config.BackgroundImageFileName
    $backgroundImage = $null
    
    if (Test-Path $backgroundPath) {
        try {
            $backgroundImage = [System.Drawing.Image]::FromFile($backgroundPath)
        }
        catch {
            Write-Log "Error loading background image $_" -Color "Red"
        }
    }

    $form = New-Object System.Windows.Forms.Form
    $form.Text = $Config.WindowTitle
    
    if ($null -ne $backgroundImage) {
        $form.Size = New-Object System.Drawing.Size ($backgroundImage.Width), ($backgroundImage.Height)
    }
    else {
        $form.Size = New-Object System.Drawing.Size 800, 600
    }
    
    $form.StartPosition = "CenterScreen"
    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.TopMost = $Config.AlwaysOnTop

    $Script:OutputBox = New-Object System.Windows.Forms.RichTextBox
    $Script:OutputBox.Location = New-Object System.Drawing.Point ($form.Width * 0.15), ($form.Height * 0.45)
    $Script:OutputBox.Size = New-Object System.Drawing.Size ($form.Width * 0.7), ($form.Height * 0.25)
    $Script:OutputBox.BackColor = [System.Drawing.Color]::Black
    $Script:OutputBox.ForeColor = [System.Drawing.Color]::White
    $Script:OutputBox.Font = New-Object System.Drawing.Font("Consolas", 8)
    $Script:OutputBox.ReadOnly = $true
    $Script:OutputBox.Multiline = $true
    $Script:OutputBox.ScrollBars = "Vertical"
    $Script:OutputBox.Visible = $true
    $Script:OutputBox.BorderStyle = [System.Windows.Forms.BorderStyle]::None
    $form.Controls.Add($Script:OutputBox)

    $Script:CountdownLabel = New-Object System.Windows.Forms.Label
    $Script:CountdownLabel.Text = "Starting installation in 15 seconds..."
    $Script:CountdownLabel.Location = New-Object System.Drawing.Point ($form.Width * 0.15), ($form.Height * 0.75)
    $Script:CountdownLabel.Size = New-Object System.Drawing.Size ($form.Width * 0.7), ($form.Height * 0.10)
    $Script:CountdownLabel.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $Script:CountdownLabel.Font = New-Object System.Drawing.Font("Arial", 11, [System.Drawing.FontStyle]::Bold)
    $Script:CountdownLabel.ForeColor = [System.Drawing.ColorTranslator]::FromHtml($Config.ButtonTextColor)
    $Script:CountdownLabel.BackColor = [System.Drawing.ColorTranslator]::FromHtml($Config.ButtonColor)
    $Script:CountdownLabel.Visible = $false
    $form.Controls.Add($Script:CountdownLabel)

    $Script:ActionButton = New-StyledButton -Text $Config.ActionButtonText `
        -Location (New-Object System.Drawing.Point ($form.Width * 0.15), ($form.Height * 0.80)) `
        -Size (New-Object System.Drawing.Size ($form.Width * 0.7), ($form.Height * 0.15)) `
        -ClickAction {
        if ($Uninstall) {
            Set-WaitState -IsWaiting $true
            
            $exitCode = Uninstall-CitrixWorkspaceEnhanced
            
            Start-Sleep -Seconds 5
            Set-WaitState -IsWaiting $false
            
            if ($exitCode -eq 0) {
                Write-Log "Operation completed successfully. Closing form automatically..." -Color "Green"
            }
            else {
                Write-Log "Operation completed with warnings. Check log for details. Closing form..." -Color "Yellow"
            }
            
            Start-Sleep -Seconds 2
            $Script:Form.Close()
        }
        else {
            Start-CountdownForInstall
        }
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
            Write-Log "Error loading icon $_" -Color "Yellow"
        }
    }
    
    if ($null -ne $backgroundImage) {
        $form.BackgroundImage = $backgroundImage
        $form.BackgroundImageLayout = [System.Windows.Forms.ImageLayout]::Stretch
    }
    
    if (-not $Uninstall) {
        $form.Add_Shown({
                Start-CountdownForInstall
            })
    }
    
    return $form
}

# Main Execution
try {
    Initialize-Environment
    
    if ($Silent) {
        Write-Log "Executing in silent mode" -Color "Cyan"
        if ($Uninstall) { 
            $exitCode = Uninstall-CitrixWorkspaceEnhanced
        }
        else { 
            $exitCode = Install-CitrixWorkspaceEnhanced
        }
        
        if ($exitCode -eq 0) {
            Write-Log "Operation completed successfully" -Color "Green"
        }
        else {
            Write-Log "Operation completed with warnings. Exit code $exitCode" -Color "Yellow"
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
    Write-Log "CRITICAL ERROR $_" -Color "Red"
    Show-ErrorMessage "An unexpected error occurred. Check the log file for details."
}
finally {
    Write-Log "Enhanced script execution completed" -Color "Cyan"
    
    New-Item -Path "C:\ProgramData\MSC\Logs\citrix_enhanced_unified.txt" -ItemType File -Force -ErrorAction SilentlyContinue
}