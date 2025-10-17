<#
Interactive PowerShell helper to create a GitHub repo and push current folder.
This script prompts for the PAT securely instead of taking it as a command-line argument.

Usage:
  From repo root:
    .\scripts\create_and_push_github_repo_prompt.ps1 -GitHubUser "youruser" -RepoName "Chatbot"

You will be prompted for your PAT securely.
#>
param(
    [Parameter(Mandatory=$true)]
    [string]$GitHubUser,

    [Parameter(Mandatory=$true)]
    [string]$RepoName,

    [Parameter(Mandatory=$false)]
    [string]$Description = "Chatbot repository",

    [Parameter(Mandatory=$false)]
    [switch]$Private
)

function Abort($msg) {
    Write-Host "ERROR: $msg" -ForegroundColor Red
    exit 1
}

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Abort "git is not installed or not on PATH. Install Git for Windows: https://git-scm.com/download/win"
}

Write-Host "Repository root: $(Get-Location)"

# Prompt for PAT securely
$sec = Read-Host -Prompt "Enter GitHub Personal Access Token (will not be echoed)" -AsSecureString
$bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
$token = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr)
[System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)

if (-not $token) { Abort "No token provided." }

$body = @{ name = $RepoName; description = $Description; private = $Private.IsPresent } | ConvertTo-Json
$headers = @{ Authorization = "token $token"; 'User-Agent' = $GitHubUser }

Write-Host "Creating repository '$GitHubUser/$RepoName' on GitHub..."
try {
    $resp = Invoke-RestMethod -Uri 'https://api.github.com/user/repos' -Method Post -Headers $headers -Body $body -ErrorAction Stop
    Write-Host "Repository created: $($resp.html_url)" -ForegroundColor Green
} catch {
    Write-Host "Warning: repository creation may have failed or already exists. Trying to continue..." -ForegroundColor Yellow
}

if (-not (Test-Path .git)) {
    Write-Host "Initializing git repository..."
    try {
        git init -q
    } catch {
        Abort "git init failed: $_"
    }
} else {
    Write-Host "Git repository already initialized."
}

git add -A
$hasCommit = $false
try {
    git rev-parse --verify HEAD > $null 2>&1
    if ($LASTEXITCODE -eq 0) { $hasCommit = $true }
} catch {
    $hasCommit = $false
}

if (-not $hasCommit) {
    try {
        git commit -m "Initial commit" -q
    } catch {
        Write-Host "No changes to commit or commit failed." -ForegroundColor Yellow
    }
}

$remoteUrl = "https://github.com/$GitHubUser/$RepoName.git"
$existing = git remote | Where-Object { $_ -eq 'origin' }
if ($existing) { git remote set-url origin $remoteUrl } else { git remote add origin $remoteUrl }

git branch -M main

Write-Host "Pushing to origin/main (you may be prompted for credentials)..."
try {
    git push -u origin main
    Write-Host "Push complete. https://github.com/$GitHubUser/$RepoName" -ForegroundColor Green
} catch {
    Write-Host "Push failed. If authentication fails, consider using an SSH key or embedding a PAT in the remote URL (not recommended)." -ForegroundColor Yellow
}

# Wipe token from memory
[System.GC]::Collect(); [System.GC]::WaitForPendingFinalizers(); Remove-Variable token -ErrorAction SilentlyContinue

Write-Host "Done."
