# ============================================================================
# UNIVERSAL SOFTWARE INSTALLATION/UNINSTALLATION SCRIPT - TEMPLATE
# ============================================================================
# Version: 12.0.0-Universal-Template
# Author: Lorenzo Scozzafava
# Description: Universal template for software deployment via Intune
# ============================================================================

# ============================================================================
# CONFIGURAZIONE VARIABILI - MODIFICARE QUESTA SEZIONE PER OGNI SOFTWARE
# ============================================================================

[CmdletBinding()]
param(
    [switch]$Uninstall,
    [switch]$Silent,
    [string]$DesiredVersion = "1.0.0",
    [string]$LogPath = "C:\ProgramData\Logs",
    [bool]$ForceOnTop = $false
)

# --- INFORMAZIONI PRODOTTO ---
$PRODUCT_NAME = "SoftwareName"                       # Nome del prodotto (usato nei log e messaggi)
$PRODUCT_VERSION = "1.0.0"                           # Versione del prodotto
$PRODUCT_PUBLISHER = "PublisherName"                 # Nome del publisher

# --- FILE E PERCORSI ---
$SETUP_FILENAME = "setup.exe"                        # Nome del file di installazione nella stessa cartella dello script
$SETUP_ALTERNATIVE_URL = ""                          # URL alternativo per download (se necessario)
$SETUP_ALTERNATIVE_PATH = "C:\temp\SoftwareInstaller_Alternative.exe"
$TEMP_DIRECTORY = "C:\temp"                          # Cartella temporanea per download

# --- PARAMETRI INSTALLAZIONE ---
$INSTALL_PARAMETERS = "/silent /norestart"           # Parametri per l'installazione silenziosa
$INSTALL_TIMEOUT_MINUTES = 15                        # Timeout in minuti per l'installazione

# --- PARAMETRI DISINSTALLAZIONE ---
$UNINSTALL_PARAMETERS = "/silent /uninstall"         # Parametri per la disinstallazione
$CLEANUP_TOOL_FILENAME = "cleanup.exe"               # Nome del tool di cleanup (se disponibile)

# --- PROCESSI DA TERMINARE ---
$PROCESSES_TO_KILL = @(
    "process1",
    "process2",
    "process3"
    # Aggiungere qui i nomi dei processi da terminare prima dell'installazione/disinstallazione
)

# --- PERCORSI DI INSTALLAZIONE DA VERIFICARE ---
$INSTALLATION_PATHS = @(
    "C:\Program Files\$PRODUCT_PUBLISHER\$PRODUCT_NAME\main.exe",
    "C:\Program Files (x86)\$PRODUCT_PUBLISHER\$PRODUCT_NAME\main.exe"
    # Percorsi dei file principali per verificare se il software è installato
)

# --- CLEANUP TOOL PATHS ---
$CLEANUP_TOOL_PATHS = @(
    "C:\Program Files\$PRODUCT_PUBLISHER\$PRODUCT_NAME\cleanup.exe",
    "C:\Program Files (x86)\$PRODUCT_PUBLISHER\$PRODUCT_NAME\cleanup.exe"
    # Percorsi dove cercare eventuali tool di pulizia del software
)

# --- PERCORSI REGISTRO DA RIMUOVERE ---
$REGISTRY_PATHS = @(
    "HKCU:\Software\$PRODUCT_PUBLISHER",
    "HKLM:\SOFTWARE\$PRODUCT_PUBLISHER",
    "HKLM:\SOFTWARE\WOW6432Node\$PRODUCT_PUBLISHER",
    "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\$PRODUCT_NAME",
    "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$PRODUCT_NAME"
    # Aggiungere qui eventuali chiavi di registro da rimuovere durante la disinstallazione
)

# --- CARTELLE DA RIMUOVERE ---
$FOLDERS_TO_REMOVE = @(
    "C:\Program Files (x86)\$PRODUCT_PUBLISHER",
    "C:\Program Files\$PRODUCT_PUBLISHER",
    "$env:APPDATA\$PRODUCT_PUBLISHER",
    "$env:LOCALAPPDATA\$PRODUCT_PUBLISHER",
    "$env:ProgramData\$PRODUCT_PUBLISHER"
    # Aggiungere qui le cartelle da rimuovere durante la disinstallazione
)

# --- FILE TEMPORANEI DA PULIRE ---
$TEMP_PATTERNS = @(
    "$env:TEMP\$PRODUCT_NAME-*",
    "$env:TEMP\${PRODUCT_NAME}Installer-*"
    # Pattern di file temporanei da rimuovere
)

# --- SERVIZI DA DISABILITARE ---
$SERVICES_TO_DISABLE = @(
    "${PRODUCT_NAME}UpdateService",
    "${PRODUCT_NAME}Service"
    # Aggiungere qui i nomi dei servizi da disabilitare
)

# --- CONFIGURAZIONE AUTO-UPDATE (se applicabile) ---
$DISABLE_AUTO_UPDATE = $false                        # Disabilita aggiornamenti automatici (impostare a $true se necessario)
$AUTO_UPDATE_REGISTRY_PATHS = @(
    "HKLM:\SOFTWARE\Policies\$PRODUCT_PUBLISHER\$PRODUCT_NAME",
    "HKLM:\SOFTWARE\$PRODUCT_PUBLISHER\Updates",
    "HKLM:\SOFTWARE\WOW6432Node\$PRODUCT_PUBLISHER\Updates"
    # Aggiungere qui i path di registro per disabilitare gli aggiornamenti automatici
)

# --- DIPENDENZE (es. .NET Runtime) ---
$REQUIRES_DEPENDENCY = $false                        # Richiede installazione dipendenze (impostare a $true se necessario)
$DEPENDENCY_FILENAME = "dependency.exe"              # Nome del file dipendenza (es. vcredist, .NET Runtime, ecc.)
$DEPENDENCY_PARAMETERS = "/silent /norestart"        # Parametri per l'installazione della dipendenza

# --- INTERFACCIA GRAFICA ---
$ICON_FILENAME = "img\icon.ico"                      # Icona della finestra
$BACKGROUND_IMAGE_FILENAME = "img\background.png"    # Immagine di sfondo
$BUTTON_COLOR = "#DAD187"                            # Colore del pulsante (esadecimale)
$BUTTON_TEXT_COLOR = "#000000"                       # Colore del testo del pulsante
$WINDOW_TITLE_INSTALL = "Install $PRODUCT_NAME"      # Titolo finestra installazione
$WINDOW_TITLE_UNINSTALL = "Uninstall $PRODUCT_NAME"  # Titolo finestra disinstallazione
$BUTTON_TEXT_INSTALL = "Install"                     # Testo pulsante installazione
$BUTTON_TEXT_UNINSTALL = "Uninstall"                 # Testo pulsante disinstallazione
$COUNTDOWN_SECONDS = 15                              # Secondi di countdown prima dell'avvio

# --- LOG ---
$LOG_FILENAME_INSTALL = "${PRODUCT_NAME}_Installation.log"
$LOG_FILENAME_UNINSTALL = "${PRODUCT_NAME}_Uninstallation.log"

# --- RICERCA WMI PRODOTTI ---
$WMI_PRODUCT_SEARCH_PATTERN = "*${PRODUCT_PUBLISHER}*"  # Pattern per cercare prodotti WMI

# ============================================================================
# FINE CONFIGURAZIONE VARIABILI
# ============================================================================

# ============================================================================
# CONFIGURAZIONE INTERNA SCRIPT (NON MODIFICARE)
# ============================================================================

$Script:Config = @{
    LogFileName             = if ($Uninstall) { $LOG_FILENAME_UNINSTALL } else { $LOG_FILENAME_INSTALL }
    WindowTitle             = if ($Uninstall) { $WINDOW_TITLE_UNINSTALL } else { $WINDOW_TITLE_INSTALL }
    ActionButtonText        = if ($Uninstall) { $BUTTON_TEXT_UNINSTALL } else { $BUTTON_TEXT_INSTALL }
    WaitText                = "Please wait..."
    CompletionMessage       = if ($Uninstall) { "Uninstallation completed." } else { "Installation completed." }

    AlwaysOnTop             = $ForceOnTop
    SetupFileName           = $SETUP_FILENAME
    SetupParameters         = $INSTALL_PARAMETERS
    IconFileName            = $ICON_FILENAME
    BackgroundImageFileName = $BACKGROUND_IMAGE_FILENAME
    UninstallParameters     = $UNINSTALL_PARAMETERS

    DotNetRuntimeFileName   = $DEPENDENCY_FILENAME
    DotNetRuntimeParameters = $DEPENDENCY_PARAMETERS

    AlternativeSetupUrl     = $SETUP_ALTERNATIVE_URL
    AlternativeSetupPath    = $SETUP_ALTERNATIVE_PATH
    ProcessTimeoutMinutes   = $INSTALL_TIMEOUT_MINUTES

    ButtonColor             = $BUTTON_COLOR
    ButtonTextColor         = $BUTTON_TEXT_COLOR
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
$Script:CountdownValue = $COUNTDOWN_SECONDS

# ============================================================================
# FUNZIONI CORE
# ============================================================================

function Write-Log {
    param(
        [string]$Message,
        [string]$Color = "White"
    )
    $logFile = Join-Path $Script:LogPath $Config.LogFileName
    $timeStamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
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
    Write-Log "ERROR: $Message" -Color "Red"
    if (-not $Silent) {
        [System.Windows.Forms.MessageBox]::Show($Message, "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
    }
}

function Initialize-Environment {
    if (-not (Test-Path -Path $Script:LogPath)) {
        New-Item -ItemType Directory -Path $Script:LogPath -Force | Out-Null
    }

    if (-not (Test-Path -Path $TEMP_DIRECTORY)) {
        New-Item -ItemType Directory -Path $TEMP_DIRECTORY -Force | Out-Null
    }

    Set-Location $PSScriptRoot
    Write-Log "Script started. Product: $PRODUCT_NAME v$PRODUCT_VERSION" -Color "Cyan"
    Write-Log "Current directory: $PSScriptRoot" -Color "Cyan"
}

function Get-AlternativeSetup {
    Write-Log "Downloading alternative setup from URL..." -Color "Yellow"

    try {
        if (Test-Path $Config.AlternativeSetupPath) {
            Remove-Item $Config.AlternativeSetupPath -Force -ErrorAction SilentlyContinue
        }

        $webClient = New-Object System.Net.WebClient
        $webClient.Headers.Add("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36")

        Write-Log "Starting download from: $SETUP_ALTERNATIVE_URL" -Color "Cyan"
        $webClient.DownloadFile($Config.AlternativeSetupUrl, $Config.AlternativeSetupPath)

        if (Test-Path $Config.AlternativeSetupPath) {
            $fileSize = (Get-Item $Config.AlternativeSetupPath).Length / 1MB
            Write-Log "Alternative setup downloaded successfully. Size: $([math]::Round($fileSize, 2)) MB" -Color "Green"
            return $true
        }
        else {
            Write-Log "Alternative setup download failed - file not found" -Color "Red"
            return $false
        }
    }
    catch {
        Write-Log "Error downloading alternative setup: $_" -Color "Red"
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

    Write-Log "Starting process: $FilePath with timeout: $TimeoutMinutes minutes" -Color "Yellow"

    try {
        $process = Start-Process -FilePath $FilePath -ArgumentList $Arguments -PassThru
        $processId = $process.Id

        Write-Log "Process started with PID: $processId" -Color "Gray"

        $timeoutMs = $TimeoutMinutes * 60 * 1000
        $finished = $process.WaitForExit($timeoutMs)

        if ($finished) {
            $exitCode = $process.ExitCode
            Write-Log "Process completed normally with exit code: $exitCode" -Color "Green"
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
                Write-Log "Error terminating timed out process: $_" -Color "Red"
            }

            return @{ Success = $false; ExitCode = -1; TimedOut = $true }
        }
    }
    catch {
        Write-Log "Error starting process with timeout: $_" -Color "Red"
        return @{ Success = $false; ExitCode = -1; TimedOut = $false }
    }
}

function Stop-ProductProcesses {
    Write-Log "Stopping $PRODUCT_NAME processes..." -Color "Yellow"

    $killedCount = 0
    foreach ($processName in $PROCESSES_TO_KILL) {
        try {
            $processes = Get-Process -Name $processName -ErrorAction SilentlyContinue
            foreach ($process in $processes) {
                Write-Log "Stopping process: $($process.ProcessName) (PID: $($process.Id))" -Color "Gray"
                $process.CloseMainWindow() | Out-Null
                Start-Sleep -Seconds 2
                if (-not $process.HasExited) {
                    $process.Kill()
                }
                $killedCount++
            }
        }
        catch {
            Write-Log "Could not stop process $processName - ${_}" -Color "Yellow"
        }
    }

    if ($killedCount -gt 0) {
        Write-Log "Killed $killedCount processes. Waiting 3 seconds..." -Color "Yellow"
        Start-Sleep -Seconds 3
    }
}

function Remove-ProductRegistry {
    Write-Log "Performing registry cleanup..." -Color "Yellow"

    foreach ($regPath in $REGISTRY_PATHS) {
        try {
            if (Test-Path $regPath) {
                Remove-Item -Path $regPath -Recurse -Force -ErrorAction SilentlyContinue
                Write-Log "Removed registry path: $regPath" -Color "Green"
            }
        }
        catch {
            Write-Log "Error removing registry path $regPath - ${_}" -Color "Yellow"
        }
    }
}

function Remove-ProductFiles {
    Write-Log "Performing file system cleanup..." -Color "Yellow"

    foreach ($folderPath in $FOLDERS_TO_REMOVE) {
        try {
            if (Test-Path $folderPath) {
                Remove-Item -Path $folderPath -Recurse -Force -ErrorAction SilentlyContinue
                Write-Log "Removed folder: $folderPath" -Color "Green"
            }
        }
        catch {
            Write-Log "Error removing folder $folderPath - ${_}" -Color "Yellow"
        }
    }

    Write-Log "Cleaning temporary files..." -Color "Yellow"
    foreach ($tempPath in $TEMP_PATTERNS) {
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
        $products = Get-WmiObject -Class Win32_Product -ErrorAction SilentlyContinue | Where-Object {
            $_.Name -like $WMI_PRODUCT_SEARCH_PATTERN
        }

        if (-not $products) {
            Write-Log "No products found via WMI matching pattern: $WMI_PRODUCT_SEARCH_PATTERN" -Color "Gray"
            return 0
        }

        foreach ($product in $products) {
            try {
                Write-Log "Uninstalling: $($product.Name) - $($product.IdentifyingNumber)" -Color "Cyan"
                $result = Start-ProcessWithTimeout -FilePath "msiexec.exe" -Arguments "/x `"$($product.IdentifyingNumber)`" /quiet /norestart /l*v `"$env:TEMP\MSIUninstall-$($product.IdentifyingNumber).log`""

                if ($result.Success -and ($result.ExitCode -eq 0 -or $result.ExitCode -eq 1605)) {
                    Write-Log "Successfully processed: $($product.Name) (Exit code: $($result.ExitCode))" -Color "Green"
                }
                elseif ($result.TimedOut) {
                    Write-Log "MSI uninstall timed out for: $($product.Name)" -Color "Red"
                }
                else {
                    Write-Log "Failed to uninstall $($product.Name) with code: $($result.ExitCode)" -Color "Yellow"
                }
            }
            catch {
                Write-Log "Error uninstalling $($product.Name): $_" -Color "Red"
            }
        }

        return 0
    }
    catch {
        Write-Log "Error during MSI uninstallation: $_" -Color "Red"
        return 1
    }
}

function Invoke-CleanupTool {
    Write-Log "Using cleanup tool..." -Color "Yellow"

    foreach ($cleanupPath in $CLEANUP_TOOL_PATHS) {
        $fullPath = if (Test-Path $cleanupPath) { $cleanupPath } else { Join-Path $PSScriptRoot $CLEANUP_TOOL_FILENAME }

        if (Test-Path $fullPath) {
            try {
                Write-Log "Found cleanup tool at: $fullPath" -Color "Cyan"
                $result = Start-ProcessWithTimeout -FilePath $fullPath -Arguments "/silent"

                if ($result.Success -and $result.ExitCode -eq 0) {
                    Write-Log "Cleanup tool completed successfully" -Color "Green"
                }
                elseif ($result.TimedOut) {
                    Write-Log "Cleanup tool timed out" -Color "Red"
                }
                else {
                    Write-Log "Cleanup tool completed with code: $($result.ExitCode)" -Color "Yellow"
                }
                return $result.ExitCode
            }
            catch {
                Write-Log "Cleanup tool failed: $_" -Color "Red"
            }
        }
    }

    Write-Log "Cleanup tool not found, continuing..." -Color "Gray"
    return 0
}

function Test-ProductInstalled {
    foreach ($path in $INSTALLATION_PATHS) {
        if (Test-Path $path) {
            return $true
        }
    }
    return $false
}

function Install-Dependency {
    if (-not $REQUIRES_DEPENDENCY) {
        Write-Log "No dependency required, skipping..." -Color "Gray"
        return 0
    }

    Write-Log "Starting dependency installation: $DEPENDENCY_FILENAME" -Color "Cyan"

    $dependencyPath = Join-Path $PSScriptRoot $Config.DotNetRuntimeFileName
    if (-not (Test-Path $dependencyPath)) {
        Write-Log "ERROR: Dependency installer not found at: $dependencyPath" -Color "Red"
        return -1
    }

    try {
        $result = Start-ProcessWithTimeout -FilePath $dependencyPath -Arguments $Config.DotNetRuntimeParameters

        if ($result.Success -and $result.ExitCode -eq 0) {
            Write-Log "Dependency installation completed successfully." -Color "Green"
        }
        elseif ($result.TimedOut) {
            Write-Log "Dependency installation timed out" -Color "Red"
        }
        else {
            Write-Log "Dependency installation failed with code: $($result.ExitCode)" -Color "Red"
        }

        return $result.ExitCode
    }
    catch {
        Write-Log "Error during dependency installation: $_" -Color "Red"
        return -1
    }
}

function Set-DisableAutoUpdate {
    if (-not $DISABLE_AUTO_UPDATE) {
        Write-Log "Auto-update disable not configured, skipping..." -Color "Gray"
        return $true
    }

    Write-Log "Applying auto-update disable methods..." -Color "Cyan"

    try {
        Write-Log "Configuring registry-based auto-update disable..." -Color "Yellow"

        foreach ($path in $AUTO_UPDATE_REGISTRY_PATHS) {
            if (-not (Test-Path $path)) {
                New-Item -Path $path -Force | Out-Null
                Write-Log "Created registry path: $path"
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

        Write-Log "Disabling update services..." -Color "Yellow"

        foreach ($serviceName in $SERVICES_TO_DISABLE) {
            $service = Get-Service -Name $serviceName -ErrorAction SilentlyContinue
            if ($service) {
                if ($service.Status -eq "Running") {
                    Stop-Service -Name $serviceName -Force -ErrorAction SilentlyContinue
                    Write-Log "Stopped service: $serviceName"
                }
                Set-Service -Name $serviceName -StartupType Disabled -ErrorAction SilentlyContinue
                Write-Log "Disabled service: $serviceName" -Color "Green"
            }
        }

        Write-Log "Auto-update disable methods completed successfully" -Color "Green"
        return $true
    }
    catch {
        Write-Log "Error applying auto-update disable methods: $_" -Color "Red"
        return $false
    }
}

function Invoke-ProductInstallation {
    param(
        [string]$InstallerPath,
        [string]$InstallMethod
    )

    Write-Log "Attempting installation using $InstallMethod method..." -Color "Yellow"
    Write-Log "Installer path: $InstallerPath" -Color "Gray"

    if (-not (Test-Path $InstallerPath)) {
        Write-Log "ERROR: Installer not found at: $InstallerPath" -Color "Red"
        return -1
    }

    $installParams = @(
        "$($Config.SetupParameters) /CleanInstall",
        "$($Config.SetupParameters) /CleanInstall /ForceInstall",
        "$($Config.SetupParameters) /ForceInstall",
        $Config.SetupParameters
    )

    foreach ($params in $installParams) {
        Write-Log "Trying installation with parameters: $params" -Color "Cyan"

        $result = Start-ProcessWithTimeout -FilePath $InstallerPath -Arguments $params

        if ($result.Success -and $result.ExitCode -eq 0) {
            Write-Log "Installation completed successfully with $InstallMethod method" -Color "Green"
            return 0
        }
        elseif ($result.TimedOut) {
            Write-Log "Installation timed out with parameters: $params. Trying next method..." -Color "Yellow"
            continue
        }
        else {
            Write-Log "Installation failed with exit code: $($result.ExitCode). Trying next method..." -Color "Yellow"
            continue
        }
    }

    Write-Log "All installation attempts failed with $InstallMethod method" -Color "Red"
    return -1
}

function Uninstall-ProductEnhanced {
    Write-Log "=== STARTING $PRODUCT_NAME UNINSTALLATION ===" -Color "Cyan"
    Set-WaitState -IsWaiting $true

    try {
        $exitCodes = @()

        Stop-ProductProcesses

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
                    Write-Log "Standard uninstall failed with code: $($result.ExitCode), proceeding with enhanced methods..." -Color "Yellow"
                }
            }
            catch {
                Write-Log "Standard uninstall failed: $_" -Color "Red"
            }
        }

        Start-Sleep -Seconds 2

        Write-Log "Step 2 - Using cleanup tool..." -Color "Yellow"
        $cleanupExitCode = Invoke-CleanupTool
        $exitCodes += "CleanUp=$cleanupExitCode"

        Start-Sleep -Seconds 2

        Write-Log "Step 3 - MSI-based uninstallation..." -Color "Yellow"
        $msiExitCode = Invoke-MSIUninstall
        $exitCodes += "MSI=$msiExitCode"

        Start-Sleep -Seconds 2

        Stop-ProductProcesses

        Write-Log "Step 4 - Registry cleanup..." -Color "Yellow"
        Remove-ProductRegistry

        Write-Log "Step 5 - File system cleanup..." -Color "Yellow"
        Remove-ProductFiles

        Write-Log "Step 6 - Verifying uninstallation..." -Color "Yellow"
        Start-Sleep -Seconds 3
        $stillInstalled = Test-ProductInstalled

        if (-not $stillInstalled) {
            Write-Log "UNINSTALLATION COMPLETED SUCCESSFULLY - $PRODUCT_NAME is no longer detected" -Color "Green"
            $finalExitCode = 0
        }
        else {
            Write-Log "WARNING: $PRODUCT_NAME may still be partially installed" -Color "Yellow"
            $finalExitCode = 1
        }

        Write-Log "Uninstallation summary - Exit codes: [$($exitCodes -join ', ')]" -Color "Cyan"
        Write-Log "=== UNINSTALLATION COMPLETED ===" -Color "Cyan"

        return $finalExitCode

    }
    catch {
        Write-Log "CRITICAL ERROR during $PRODUCT_NAME uninstallation: $_" -Color "Red"
        return -1
    }
}

function Install-ProductEnhanced {
    Write-Log "=== STARTING $PRODUCT_NAME INSTALLATION ===" -Color "Cyan"
    Set-WaitState -IsWaiting $true

    try {
        if (-not (Test-Path $Script:InstallerPath)) {
            Write-Log "Primary installer not found at: $Script:InstallerPath" -Color "Yellow"
        }

        Write-Log "Performing pre-installation cleanup..." -Color "Yellow"
        Uninstall-ProductEnhanced | Out-Null

        Write-Log "Waiting for system to settle..." -Color "Yellow"
        Start-Sleep -Seconds 5

        # Try primary installer first
        $exitCode = -1
        if (Test-Path $Script:InstallerPath) {
            $exitCode = Invoke-ProductInstallation -InstallerPath $Script:InstallerPath -InstallMethod "Primary"
        }

        # If primary fails, try alternative download
        if ($exitCode -ne 0 -and $SETUP_ALTERNATIVE_URL) {
            Write-Log "Primary installation failed. Trying alternative download..." -Color "Yellow"

            $downloadSuccess = Get-AlternativeSetup
            if ($downloadSuccess) {
                $exitCode = Invoke-ProductInstallation -InstallerPath $Config.AlternativeSetupPath -InstallMethod "Alternative"
            }
            else {
                Write-Log "Alternative download failed. Trying dependency installation..." -Color "Yellow"
            }
        }

        # If still failing, try with dependency
        if ($exitCode -ne 0 -and $REQUIRES_DEPENDENCY) {
            Write-Log "Installation still failing. Installing dependency and retrying..." -Color "Yellow"

            $dependencyExitCode = Install-Dependency
            if ($dependencyExitCode -ne 0) {
                Write-Log "WARNING: Dependency installation failed. Proceeding anyway..." -Color "Yellow"
            }

            Start-Sleep -Seconds 3

            # Retry with primary installer after dependency
            if (Test-Path $Script:InstallerPath) {
                $exitCode = Invoke-ProductInstallation -InstallerPath $Script:InstallerPath -InstallMethod "Primary-PostDependency"
            }

            # If primary still fails, retry with alternative
            if ($exitCode -ne 0 -and (Test-Path $Config.AlternativeSetupPath)) {
                $exitCode = Invoke-ProductInstallation -InstallerPath $Config.AlternativeSetupPath -InstallMethod "Alternative-PostDependency"
            }
        }

        if ($exitCode -eq 0) {
            Write-Log "$PRODUCT_NAME INSTALLATION COMPLETED SUCCESSFULLY" -Color "Green"

            if ($DISABLE_AUTO_UPDATE) {
                Write-Log "Applying auto-update protection..." -Color "Cyan"
                Start-Sleep -Seconds 3

                $updateResult = Set-DisableAutoUpdate

                if ($updateResult) {
                    Write-Log "Auto-update protection applied successfully" -Color "Green"
                }
                else {
                    Write-Log "WARNING: Auto-update protection failed, but installation succeeded" -Color "Yellow"
                }
            }
        }
        else {
            Write-Log "$PRODUCT_NAME installation failed with all methods. Final exit code: $exitCode" -Color "Red"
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

        Write-Log "=== INSTALLATION COMPLETED ===" -Color "Cyan"
        return $exitCode

    }
    catch {
        Write-Log "CRITICAL ERROR during $PRODUCT_NAME installation: $_" -Color "Red"
        return -1
    }
}

# ============================================================================
# FUNZIONI INTERFACCIA GRAFICA
# ============================================================================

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

    $Script:CountdownValue = $COUNTDOWN_SECONDS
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

                $exitCode = Install-ProductEnhanced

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
        Write-Log "Error loading required assemblies: $_" -Color "Red"
        return $null
    }

    $backgroundPath = Join-Path $PSScriptRoot $Config.BackgroundImageFileName
    $backgroundImage = $null

    if (Test-Path $backgroundPath) {
        try {
            $backgroundImage = [System.Drawing.Image]::FromFile($backgroundPath)
        }
        catch {
            Write-Log "Error loading background image: $_" -Color "Red"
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
    $Script:CountdownLabel.Text = "Starting installation in $COUNTDOWN_SECONDS seconds..."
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

            $exitCode = Uninstall-ProductEnhanced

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
            Write-Log "Error loading icon: $_" -Color "Yellow"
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

# ============================================================================
# ESECUZIONE PRINCIPALE
# ============================================================================

try {
    Initialize-Environment

    if ($Silent) {
        Write-Log "Executing in silent mode" -Color "Cyan"
        if ($Uninstall) {
            $exitCode = Uninstall-ProductEnhanced
        }
        else {
            $exitCode = Install-ProductEnhanced
        }

        if ($exitCode -eq 0) {
            Write-Log "Operation completed successfully" -Color "Green"
        }
        else {
            Write-Log "Operation completed with warnings. Exit code: $exitCode" -Color "Yellow"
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

    New-Item -Path "$Script:LogPath\${PRODUCT_NAME}_completed.txt" -ItemType File -Force -ErrorAction SilentlyContinue
}
