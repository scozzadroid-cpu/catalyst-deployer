# Start logging operations to a log file
$logPath = "C:\ProgramData\MSC\Logs\Detect_Citrix_2507_2503_2402.log"
Start-Transcript -Path $logPath -Append 
$CitrixPath = "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\CitrixOnlinePluginPackWeb"
$ExpectedVersions = @("24.2.3001.9","25.7.1.9")
$DisplayVersion = Get-ItemProperty -Path $CitrixPath -Name "DisplayVersion" -ErrorAction SilentlyContinue | Select-Object -ExpandProperty "DisplayVersion"
if ($DisplayVersion -ne $null) {
   # Check if the current version matches either of the expected versions
   if ($ExpectedVersions -contains $DisplayVersion) {
       Write-Host "Compliant: Citrix Workspace 2507 or 2503 or 2402 detected (Version: $DisplayVersion)"
       exit 0
   }
   else {
       Write-Host "NonCompliant: Citrix Workspace version ($DisplayVersion) does not match 2507 or 2503 or 2402"
       exit 1
   }
}
else {
   Write-Host "NonCompliant: Citrix Workspace 2507 or 2503 or 2402 not found"
   exit 1
}
Stop-Transcript