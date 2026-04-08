#MSC INSTALLER SCRIPT 
#Version 1.0.2
#Changelog 1.0.2:
#Added Wait... functionality during installation

#Author: Lorenzo Scozzafava
##################
# CONFIGURAZIONE #
##################

# on-offa
#Bottone aggiuntivo per visualizzare guida
$enableGuideButton = $true
#Messaggio di completamento
$enableCompletionMessage = $true
#Installazione driver prerequisito silente
$enableDriverInstallation = $true

# Sostituire i valori generici con quelli relativi all'applicazione
$logFileName = "Install.log"
$installerTitle = "Installer Title"
$installButtonText = "Install Software Name"
$installWaitText = "Wait..."
$guideButtonText = "Open Guide Name"
$completionMessage = "Installazione completata."

$driverFileName = "<driver_file>.inf"
$setupFileName = "<setup_file>.exe"
$guideFileName = "<guide_file>.pdf"

##Grafica##
$iconFileName = "<icon_file>.ico"
$backgroundImageFileName = "<background_image>.png"

# Verifica che la directory C:\Temp esista e crea se non esiste
if (-not (Test-Path -Path "C:\Temp")) {
    New-Item -ItemType Directory -Path "C:\Temp"
}
Start-Transcript -Path "C:\ProgramData\MSC\Logs\$logFileName"
Set-Location $PSScriptRoot

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# Funzione del pulsante per lanciare l'installer
$button_install_click = {
    # Disabilita il pulsante per evitare clic multipli
    $ButtonInstall.Enabled = $false
    $ButtonInstall.Text = $installWaitText
    $ButtonInstall.Refresh()
    
    # Copia i file nella directory C:\Temp
    $currentDirectory = (Get-Location).Path
    $destinationPath = "C:\Temp"
    Copy-Item -Path "$currentDirectory\*" -Destination $destinationPath -Recurse -Force
    
    # Avvia il processo di installazione dei driver, se abilitato
    if ($enableDriverInstallation) {
        pnputil /add-driver "$destinationPath\$driverFileName" /install
    }
    
    # Avvia il processo di installazione del setup
    Start-Process "$destinationPath\$setupFileName" -Wait

    # Mostra un messaggio di completamento, se abilitato
    if ($enableCompletionMessage) {
        [System.Windows.Forms.MessageBox]::Show($completionMessage, "Installazione completata", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
    }

    # Ripristina il testo originale del pulsante
    $ButtonInstall.Text = $installButtonText
    $ButtonInstall.Refresh()

    # Chiudi il form principale
    $form.Close()
}

# Funzione del pulsante per aprire la guida PDF (se necessario)
$button_guide_click = {
    # Disabilita il pulsante per evitare clic multipli
    $ButtonGuide.Enabled = $false
    #Copia la guida in una posizione arrivabile dall'utente
    Copy-Item -Path ".\$guideFileName" -Destination "c:\temp"
    # Apri il PDF della guida
    Start-Process "c:\temp\$guideFileName"

    # Riabilita il pulsante
    $ButtonGuide.Enabled = $true
}

# Crea il form principale
$form = New-Object System.Windows.Forms.Form
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::Fixed3D
$form.MaximumSize = New-Object System.Drawing.Size(350, 400)
$form.Width = 340
$form.Height = 380
$form.Text = $installerTitle

# Pulsante per lanciare l'installer
$ButtonInstall = New-Object System.Windows.Forms.Button
$ButtonInstall.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Regular)
$ButtonInstall.Location = New-Object System.Drawing.Point(18, 260)
$ButtonInstall.Size = New-Object System.Drawing.Size(290, 65)
$ButtonInstall.Text = $installButtonText
$ButtonInstall.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$ButtonInstall.FlatAppearance.BorderSize = 0
$ButtonInstall.BackColor = [System.Drawing.Color]::FromArgb(220, 220, 220)
$ButtonInstall.ForeColor = [System.Drawing.Color]::Black
$ButtonInstall.FlatAppearance.MouseOverBackColor = [System.Drawing.Color]::FromArgb(200, 200, 200)
$ButtonInstall.FlatAppearance.MouseDownBackColor = [System.Drawing.Color]::FromArgb(180, 180, 180)
$ButtonInstall.Add_Click($button_install_click)
$form.Controls.Add($ButtonInstall)

# Pulsante per aprire la guida PDF (se abilitato)
if ($enableGuideButton) {
    $ButtonGuide = New-Object System.Windows.Forms.Button
    $ButtonGuide.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Regular)
    $ButtonGuide.Location = New-Object System.Drawing.Point(18, 180)
    $ButtonGuide.Size = New-Object System.Drawing.Size(290, 65)
    $ButtonGuide.Text = $guideButtonText
    $ButtonGuide.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $ButtonGuide.FlatAppearance.BorderSize = 0
    $ButtonGuide.BackColor = [System.Drawing.Color]::FromArgb(220, 220, 220)
    $ButtonGuide.ForeColor = [System.Drawing.Color]::Black
    $ButtonGuide.FlatAppearance.MouseOverBackColor = [System.Drawing.Color]::FromArgb(200, 200, 200)
    $ButtonGuide.FlatAppearance.MouseDownBackColor = [System.Drawing.Color]::FromArgb(180, 180, 180)
    $ButtonGuide.Add_Click($button_guide_click)
    $form.Controls.Add($ButtonGuide)
}

# Imposta l'icona del form
try {
    $form.Icon = [System.Drawing.Icon]::ExtractAssociatedIcon(".\$iconFileName")
}
catch {
    Write-Host "Icon file not found."
}

# Imposta l'immagine di sfondo del form
try {
    $Image = [System.Drawing.Image]::FromFile(".\$backgroundImageFileName")
    $form.BackgroundImage = $Image
}
catch {
    Write-Host "Background image file not found."
}

# Mostra il form
$form.ShowDialog()

Stop-Transcript