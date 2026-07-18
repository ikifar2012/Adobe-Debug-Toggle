# Adobe CEP debug mode and .debug file manager for Windows

function Show-SelectionMenu {
    param(
        [Parameter(Mandatory)][string]$Title,
        [Parameter(Mandatory)][string[]]$Items,
        [int]$DefaultIndex = 0
    )

    if ($Items.Count -eq 0) { return $null }
    $selectedIndex = [Math]::Max(0, [Math]::Min($DefaultIndex, $Items.Count - 1))

    # ReadKey is unavailable when input is redirected, so retain a basic fallback.
    if ([Console]::IsInputRedirected) {
        Write-Host "`n$Title" -ForegroundColor Cyan
        for ($index = 0; $index -lt $Items.Count; $index++) {
            Write-Host "$($index + 1). $($Items[$index])"
        }
        $answer = Read-Host "Choose an option"
        $number = 0
        if ([int]::TryParse($answer, [ref]$number) -and $number -ge 1 -and $number -le $Items.Count) {
            return $number - 1
        }
        return $null
    }

    Clear-Host
    Write-Host $Title -ForegroundColor Cyan
    Write-Host "Up/Down: move  PageUp/PageDown: scroll  Enter: select  Esc: cancel" -ForegroundColor DarkGray
    $menuTop = [Console]::CursorTop
    $viewportRows = [Math]::Min(15, [Math]::Max(3, [Console]::WindowHeight - $menuTop - 2))
    $viewportStart = [Math]::Max(0, [Math]::Min($selectedIndex, $Items.Count - $viewportRows))
    $previousCursorVisibility = [Console]::CursorVisible

    try {
        [Console]::CursorVisible = $false
        while ($true) {
            if ($selectedIndex -lt $viewportStart) {
                $viewportStart = $selectedIndex
            } elseif ($selectedIndex -ge ($viewportStart + $viewportRows)) {
                $viewportStart = $selectedIndex - $viewportRows + 1
            }

            [Console]::SetCursorPosition(0, $menuTop)
            for ($row = 0; $row -lt $viewportRows; $row++) {
                $index = $viewportStart + $row
                if ($index -ge $Items.Count) {
                    Write-Host (" " * ([Math]::Max(1, [Console]::WindowWidth - 1)))
                    continue
                }

                $prefix = if ($index -eq $selectedIndex) { "> " } else { "  " }
                $line = "$prefix$($Items[$index])"
                $maximumWidth = [Math]::Max(1, [Console]::WindowWidth - 1)
                if ($line.Length -gt $maximumWidth) {
                    if ($maximumWidth -gt 3) {
                        $line = $line.Substring(0, $maximumWidth - 3) + "..."
                    } else {
                        $line = $line.Substring(0, $maximumWidth)
                    }
                }
                $padding = [Math]::Max(0, [Console]::WindowWidth - $line.Length - 1)
                if ($index -eq $selectedIndex) {
                    Write-Host ($line + (" " * $padding)) -ForegroundColor Black -BackgroundColor Cyan
                } else {
                    Write-Host ($line + (" " * $padding))
                }
            }
            $status = " $($selectedIndex + 1) of $($Items.Count) "
            $statusPadding = [Math]::Max(0, [Console]::WindowWidth - $status.Length - 1)
            Write-Host ($status + (" " * $statusPadding)) -ForegroundColor DarkGray

            $key = [Console]::ReadKey($true).Key
            switch ($key) {
                "UpArrow" { $selectedIndex = ($selectedIndex - 1 + $Items.Count) % $Items.Count }
                "DownArrow" { $selectedIndex = ($selectedIndex + 1) % $Items.Count }
                "PageUp" { $selectedIndex = [Math]::Max(0, $selectedIndex - $viewportRows) }
                "PageDown" { $selectedIndex = [Math]::Min($Items.Count - 1, $selectedIndex + $viewportRows) }
                "Home" { $selectedIndex = 0 }
                "End" { $selectedIndex = $Items.Count - 1 }
                "Enter" { return $selectedIndex }
                "Escape" { return $null }
            }
        }
    } finally {
        [Console]::CursorVisible = $previousCursorVisibility
    }
}

function Get-CepExtensions {
    $searchRoots = @((Join-Path $env:APPDATA "Adobe\CEP\extensions"))

    $extensions = foreach ($root in $searchRoots) {
        if (-not (Test-Path -LiteralPath $root -PathType Container)) { continue }

        Get-ChildItem -LiteralPath $root -Filter manifest.xml -File -Recurse -ErrorAction SilentlyContinue |
            Where-Object { $_.Directory.Name -eq "CSXS" } |
            ForEach-Object {
                $extensionFolder = $_.Directory.Parent.FullName
                try {
                    [xml]$manifest = Get-Content -LiteralPath $_.FullName -Raw -ErrorAction Stop
                    $bundleName = [string]$manifest.ExtensionManifest.ExtensionBundleName
                    $bundleId = [string]$manifest.ExtensionManifest.ExtensionBundleId
                    [pscustomobject]@{
                        Name = if ($bundleName) { $bundleName } elseif ($bundleId) { $bundleId } else { Split-Path $extensionFolder -Leaf }
                        Path = $extensionFolder
                        ManifestPath = $_.FullName
                    }
                } catch {
                    Write-Warning "Could not read manifest: $($_.FullName)"
                }
            }
    }

    @($extensions | Sort-Object Path -Unique)
}

function Get-ExtensionFromFolder {
    param([Parameter(Mandatory)][string]$Folder)

    $resolvedFolder = (Resolve-Path -LiteralPath $Folder -ErrorAction Stop).Path
    $manifestPath = Join-Path $resolvedFolder "CSXS\manifest.xml"
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
        throw "No CSXS\manifest.xml was found in '$resolvedFolder'."
    }

    [xml]$manifest = Get-Content -LiteralPath $manifestPath -Raw -ErrorAction Stop
    $bundleName = [string]$manifest.ExtensionManifest.ExtensionBundleName
    $bundleId = [string]$manifest.ExtensionManifest.ExtensionBundleId
    [pscustomobject]@{
        Name = if ($bundleName) { $bundleName } elseif ($bundleId) { $bundleId } else { Split-Path $resolvedFolder -Leaf }
        Path = $resolvedFolder
        ManifestPath = $manifestPath
    }
}

function New-CepDebugFile {
    param(
        [Parameter(Mandatory)]$Extension,
        [Parameter(Mandatory)][ValidateRange(1, 65535)][int]$Port
    )

    [xml]$manifest = Get-Content -LiteralPath $Extension.ManifestPath -Raw -ErrorAction Stop
    $manifestExtensions = @($manifest.ExtensionManifest.DispatchInfoList.Extension)
    if ($manifestExtensions.Count -eq 0) {
        throw "The manifest does not contain any DispatchInfoList Extension entries."
    }

    $debugDocument = New-Object System.Xml.XmlDocument
    $declaration = $debugDocument.CreateXmlDeclaration("1.0", "UTF-8", $null)
    [void]$debugDocument.AppendChild($declaration)
    $extensionList = $debugDocument.CreateElement("ExtensionList")
    [void]$debugDocument.AppendChild($extensionList)

    foreach ($manifestExtension in $manifestExtensions) {
        $extensionId = [string]$manifestExtension.Id
        if ([string]::IsNullOrWhiteSpace($extensionId)) { continue }

        $hostNames = @($manifestExtension.DispatchInfo.HostList.Host | ForEach-Object { [string]$_.Name }) |
            Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
            Select-Object -Unique

        if ($hostNames.Count -eq 0) {
            $hostNames = @($manifest.ExtensionManifest.ExecutionEnvironment.HostList.Host | ForEach-Object { [string]$_.Name }) |
                Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
                Select-Object -Unique
        }
        if ($hostNames.Count -eq 0) {
            Write-Warning "Skipping '$extensionId' because its manifest does not specify a host."
            continue
        }

        $debugExtension = $debugDocument.CreateElement("Extension")
        $debugExtension.SetAttribute("Id", $extensionId)
        $hostList = $debugDocument.CreateElement("HostList")
        foreach ($hostName in $hostNames) {
            $debugHost = $debugDocument.CreateElement("Host")
            $debugHost.SetAttribute("Name", $hostName)
            $debugHost.SetAttribute("Port", [string]$Port)
            [void]$hostList.AppendChild($debugHost)
        }
        [void]$debugExtension.AppendChild($hostList)
        [void]$extensionList.AppendChild($debugExtension)
    }

    if (-not $extensionList.HasChildNodes) {
        throw "No extension/host combinations could be read from the manifest."
    }

    $debugPath = Join-Path $Extension.Path ".debug"
    if (Test-Path -LiteralPath $debugPath) {
        $overwrite = Read-Host "A .debug file already exists. Overwrite it? (y/N)"
        if ($overwrite -notmatch '^(?i)y(es)?$') {
            Write-Host "Operation cancelled." -ForegroundColor Yellow
            return
        }
    }

    $settings = New-Object System.Xml.XmlWriterSettings
    $settings.Indent = $true
    $settings.Encoding = New-Object System.Text.UTF8Encoding($false)
    $writer = [System.Xml.XmlWriter]::Create($debugPath, $settings)
    try { $debugDocument.Save($writer) } finally { $writer.Dispose() }

    $attributes = [System.IO.File]::GetAttributes($debugPath)
    [System.IO.File]::SetAttributes($debugPath, ($attributes -bor [System.IO.FileAttributes]::Hidden))
    Write-Host "Created $debugPath" -ForegroundColor Green
    Write-Host "Open http://localhost:$Port/ after opening the panel in its Adobe host." -ForegroundColor Cyan
}

function Remove-CepDebugFile {
    param([Parameter(Mandatory)]$Extension)

    $debugPath = Join-Path $Extension.Path ".debug"
    if (-not (Test-Path -LiteralPath $debugPath -PathType Leaf)) {
        Write-Host "No .debug file exists for '$($Extension.Name)'." -ForegroundColor Yellow
        return
    }

    Write-Host "Debug file: $debugPath" -ForegroundColor DarkGray
    $confirmation = Read-Host "Remove this .debug file? (y/N)"
    if ($confirmation -notmatch '^(?i)y(es)?$') {
        Write-Host "Operation cancelled." -ForegroundColor Yellow
        return
    }

    Remove-Item -LiteralPath $debugPath -Force -ErrorAction Stop
    Write-Host "Removed $debugPath" -ForegroundColor Green
}

function Select-CepExtension {
    $extensions = @(Get-CepExtensions)
    $items = @($extensions | ForEach-Object { "$($_.Name)  [$($_.Path)]" })
    $items += "Enter an extension folder manually..."
    $selectionIndex = Show-SelectionMenu -Title "Select a CEP extension" -Items $items

    if ($null -eq $selectionIndex) { return $null }
    if ($selectionIndex -eq $extensions.Count) {
        $folder = Read-Host "Enter the extension's top-level folder"
        return Get-ExtensionFromFolder -Folder $folder
    }
    $extensions[$selectionIndex]
}

Clear-Host
Write-Host "===============================" -ForegroundColor Cyan
Write-Host " ADOBE CSXS DEBUG MODE MANAGER " -ForegroundColor Cyan
Write-Host "===============================" -ForegroundColor Cyan
Write-Host "1. Enable PlayerDebugMode (Allow extensions)" -ForegroundColor Green
Write-Host "2. Disable PlayerDebugMode (Secure / Turn off)" -ForegroundColor Yellow
Write-Host "3. Create a .debug file for an extension" -ForegroundColor Cyan
Write-Host "4. Remove an extension's .debug file" -ForegroundColor Yellow
Write-Host "5. Cancel and Exit"
Write-Host ""

$choice = Read-Host "Choose an option (1-5)"
if ($choice -eq "5") {
    Write-Host "Operation cancelled." -ForegroundColor Yellow
    exit
}

if ($choice -eq "3") {
    try {
        $extension = Select-CepExtension
        if ($null -eq $extension) {
            Write-Host "Operation cancelled." -ForegroundColor Yellow
            exit
        }

        $portText = Read-Host "Remote debugging port (press Enter for 8088)"
        if ([string]::IsNullOrWhiteSpace($portText)) { $portText = "8088" }
        $port = 0
        if (-not [int]::TryParse($portText, [ref]$port) -or $port -lt 1 -or $port -gt 65535) {
            throw "The port must be a number from 1 through 65535."
        }
        New-CepDebugFile -Extension $extension -Port $port
    } catch {
        Write-Host "Could not create the .debug file: $($_.Exception.Message)" -ForegroundColor Red
        exit 1
    }
    exit
}

if ($choice -eq "4") {
    try {
        $extension = Select-CepExtension
        if ($null -eq $extension) {
            Write-Host "Operation cancelled." -ForegroundColor Yellow
            exit
        }
        Remove-CepDebugFile -Extension $extension
    } catch {
        Write-Host "Could not remove the .debug file: $($_.Exception.Message)" -ForegroundColor Red
        exit 1
    }
    exit
}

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
    exit
}

$adobePath = "HKCU:\Software\Adobe"
if (-not (Test-Path $adobePath)) {
    Write-Host "Adobe registry settings were not found for the current user." -ForegroundColor Red
    exit 1
}

$csxsFolders = @(Get-ChildItem -Path $adobePath -ErrorAction SilentlyContinue |
    Where-Object { $_.PSChildName -like "CSXS*" })

if ($csxsFolders.Count -eq 0) {
    Write-Host "No CSXS registry keys were found for the current user." -ForegroundColor Red
    exit 1
}

foreach ($folder in $csxsFolders) {
    New-ItemProperty -Path $folder.PSPath -Name "PlayerDebugMode" -Value $targetValue -PropertyType String -Force -ErrorAction Stop | Out-Null
    Write-Host "$actionText PlayerDebugMode in $($folder.PSChildName)" -ForegroundColor $color
}

Write-Host "`nDone! Restart the Adobe application for changes to take effect." -ForegroundColor Cyan
