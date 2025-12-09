# Loads modules
Import-Module posh-git -ErrorAction SilentlyContinue

Set-ExecutionPolicy Bypass -Scope Process

# Customizes the prompt style with timestamp, colors, and abbreviations.
function Set-PoshGitStyle {
    $GitPromptSettings.DefaultPromptPrefix.Text = '$(Get-Date -f "MM-dd HH:mm:ss") '
    $GitPromptSettings.DefaultPromptPrefix.ForegroundColor = [ConsoleColor]::DarkGray

    $GitPromptSettings.DefaultPromptSuffix.ForegroundColor = '#967bb6'

    $GitPromptSettings.DefaultPromptAbbreviateHomeDirectory = $true
    $GitPromptSettings.DefaultPromptPath.ForegroundColor = '#967bb6'
    $GitPromptSettings.DefaultPromptWriteStatusFirst = $false
}

Set-PoshGitStyle

function Update-AllPackages {
    try {
        Write-Host "Upgrading Chocolatey packages..." -ForegroundColor Cyan
        Update-ChocoPackages

        Write-Host "Upgrading .NET tools..." -ForegroundColor Cyan
        Update-DotnetTools

        Write-Host "Upgrading Winget apps..." -ForegroundColor Cyan
        Update-WingetApps
    } catch {
        Write-Error "An error occurred during upgrade: $_"
    }
}

function Update-ChocoPackages {
    if (-not (Get-Command choco -ErrorAction SilentlyContinue)) {
        Write-Error 'Chocolatey (choco) not found.'
        return
    }
    Write-Host 'Upgrading all Chocolatey packages...' -ForegroundColor Magenta
    choco upgrade all -y
    Write-Host 'Chocolatey upgrade complete.' -ForegroundColor Green
}

function Update-DotnetTools {
    if (-not (Get-Command dotnet -ErrorAction SilentlyContinue)) {
        Write-Error '.NET SDK (dotnet) not found.'
        return
    }
    Write-Host 'Upgrading global .NET tools...' -ForegroundColor Magenta
    $tools = dotnet tool list -g | Select-Object -Skip 2 | ForEach-Object { $_.Split(' ')[0] }
    foreach ($tool in $tools) {
        dotnet tool update $tool -g
    }
    Write-Host '.NET tools upgrade complete.' -ForegroundColor Green
}

function Update-WingetApps {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Error 'Winget not found.'
        return
    }
    Write-Host 'Retrieving Winget upgrades...' -ForegroundColor Magenta
    $raw = winget list -s winget --upgrade-available
    if (-not $raw) {
        Write-Warning 'No output from winget.'
        return
    }
    if ($raw -eq "No installed package found matching input criteria.") {
        Write-Host 'No upgrades available.' -ForegroundColor Green
        return
    }
    $headerLine = $raw | Select-String '^Name\s+Id\s+Version' | Select-Object -First 1
    if (-not $headerLine) {
        Write-Error "Could not detect Winget output header."
        return
    }
    $header    = $headerLine.Line
    $nameIdx   = $header.IndexOf('Name')
    $idIdx     = $header.IndexOf('Id')
    $verIdx    = $header.IndexOf('Version')
    $availIdx  = $header.IndexOf('Available')
    $raw = $raw | Where-Object { $_ -notmatch 'upgrades available\.$' }
    $items = foreach ($line in $raw[($headerLine.LineNumber + 1)..($raw.Count - 1)]) {
        if ($line.Trim().Length -eq 0) { continue }
        [PSCustomObject]@{
            Name             = $line.Substring($nameIdx,   $idIdx    - $nameIdx).Trim()
            Id               = $line.Substring($idIdx,     $verIdx   - $idIdx).Trim()
            Version          = $line.Substring($verIdx,    $availIdx - $verIdx).Trim()
            AvailableVersion = $line.Substring($availIdx).Trim()
        }
    }
    Write-Host ("{0} package(s) to upgrade:" -f $items.Count) -ForegroundColor Yellow
    $items | ForEach-Object { Write-Host (" - {0} (ID: {1})`t`t{2} -> {3}" -f $_.Name, $_.Id, $_.Version, $_.AvailableVersion) -ForegroundColor DarkGray }
    foreach ($item in $items) {
        Write-Host "Upgrading $($item.Id)..." -ForegroundColor Cyan
        winget upgrade --id $item.Id --source winget --accept-package-agreements --accept-source-agreements
    }
    Write-Host 'Winget upgrade complete.' -ForegroundColor Green
}
