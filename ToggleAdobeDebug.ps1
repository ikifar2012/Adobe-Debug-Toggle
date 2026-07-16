# Clears the screen and presents the menu
Clear-Host
Write-Host "===============================" -ForegroundColor Cyan
Write-Host " ADOBE CSXS DEBUG MODE MANAGER " -ForegroundColor Cyan
Write-Host "===============================" -ForegroundColor Cyan
Write-Host "1. Enable PlayerDebugMode (Allow extensions)" -ForegroundColor Green
Write-Host "2. Disable PlayerDebugMode (Secure / Turn off)" -ForegroundColor Yellow
Write-Host "3. Cancel and Exit"
Write-Host ""

# Captures user input
$choice = Read-Host "Choose an option (1-3)"

# Determines the target value based on your choice
if ($choice -eq "1") {
    $targetValue = "1"
    $actionText = "Enabled"
    $color = "Green"
} elseif ($choice -eq "2") {
    $targetValue = "0"
    $actionText = "Disabled"
    $color = "Yellow"
} else {
    Write-Host "Operation cancelled." -ForegroundColor Red
    Exit
}

# Targets the Adobe registry directory
$adobePath = "HKCU:\Software\Adobe"

# Dynamically finds all subfolders starting with 'CSXS' (matching your image)
$csxsFolders = Get-ChildItem -Path $adobePath | Where-Object { $_.PSChildName -like "CSXS*" }

foreach ($folder in $csxsFolders) {
    # Applies the setting (creates the property if it doesn't exist, updates it if it does)
    New-ItemProperty -Path $folder.PSPath -Name "PlayerDebugMode" -Value $targetValue -PropertyType String -Force -ErrorAction SilentlyContinue | Out-Null
    Write-Host "$actionText PlayerDebugMode in $($folder.PSChildName)" -ForegroundColor $color
}

Write-Host "`nDone! Restart Premiere Pro for changes to take effect." -ForegroundColor Cyan
