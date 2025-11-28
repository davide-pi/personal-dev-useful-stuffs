# Loads modules
Import-Module posh-git -ErrorAction SilentlyContinue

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

# Add more module imports or customizations below as needed.
