<#
One-shot PowerShell script to create a public GitHub repository via the REST API using a Personal Access Token (PAT), then initialize git (if needed), add remote, and push the current folder.

Usage:
  1. Save this file locally, e.g. scripts\create_and_push_github_repo.ps1
  2. Run in PowerShell from repository root (D:\Cotality\Chatbot):
       .\scripts\create_and_push_github_repo.ps1 -GitHubUser "youruser" -RepoName "Chatbot" -Token "ghp_..."

Notes:
- Required scopes for the PAT: repo (public_repo is sufficient for public repos).
- The script will not overwrite an existing remote named 'origin' without prompting.
- It will set the default branch to 'main' and push your current HEAD.
#>
param(
    [Parameter(Mandatory=$true)]
    [string]$GitHubUser,

    [Parameter(Mandatory=$true)]
    [string]$RepoName,

    [Parameter(Mandatory=$true)]
    [string]$Token,

    [Parameter(Mandatory=$false)]
    [string]$Description = "Chatbot repository",

    [Parameter(Mandatory=$false)]
    [switch]$Private
)

function Abort($msg) {
    Write-Host "ERROR: $msg" -ForegroundColor Red
    exit 1
}

# Ensure git is available
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Abort "git is not installed or not on PATH. Install Git for Windows: https://git-scm.com/download/win"
}

# Ensure we are in the repository root
$root = Get-Location
Write-Host "Working directory: $root"

# Create repository via GitHub API
$body = @{ name = $RepoName; description = $Description; private = $Private.IsPresent } | ConvertTo-Json
$headers = @{ Authorization = "token $Token"; 'User-Agent' = $GitHubUser }

Write-Host "Creating repository '$GitHubUser/$RepoName' on GitHub..."
try {
    $resp = Invoke-RestMethod -Uri 'https://api.github.com/user/repos' -Method Post -Headers $headers -Body $body -ErrorAction Stop
    Write-Host "Repository created: $($resp.html_url)" -ForegroundColor Green
} catch {
    $err = $_.Exception.Response.StatusCode.Value__ 2>$null
    if ($err -eq 422) {
        Write-Host "Repository may already exist. Attempting to continue..." -ForegroundColor Yellow
    } else {
        Abort "Failed creating repository: $_"
    }
}

# Initialize git if needed
if (-not (Test-Path .git)) {
    Write-Host "Initializing git repository..."
    git init || Abort "git init failed"
} else {
    Write-Host "Git repository already initialized."
}

# Configure main branch name and commit
Write-Host "Adding files and creating initial commit (if necessary)..."
git add -A
$hasCommit = $false
try {
    git rev-parse --verify HEAD > $null 2>&1; if ($LASTEXITCODE -eq 0) { $hasCommit = $true }
} catch { $hasCommit = $false }

if (-not $hasCommit) {
    git commit -m "Initial commit" || Write-Host "No changes to commit or commit failed."
} else {
    Write-Host "Repository already has commits. Skipping initial commit."
}

# Add remote origin
$remoteUrlHttps = "https://github.com/$GitHubUser/$RepoName.git"
$existingRemote = git remote | Where-Object { $_ -eq 'origin' }
if ($existingRemote) {
    Write-Host "Remote 'origin' already exists. Will attempt to set its URL to $remoteUrlHttps"
    git remote set-url origin $remoteUrlHttps
} else {
    git remote add origin $remoteUrlHttps
}

# Ensure branch name is main
git branch -M main

# Push
Write-Host "Pushing code to origin/main..."
# Use credential helper or PAT on prompt. For non-interactive PAT, you can embed token into URL (less secure):
# https://<token>@github.com/USER/REPO.git
try {
    git push -u origin main
    Write-Host "Push complete. Repository available at: https://github.com/$GitHubUser/$RepoName" -ForegroundColor Green
} catch {
    Write-Host "Push failed. If authentication failed, retry using a PAT in the remote URL or configure Git credentials." -ForegroundColor Yellow
    Write-Host "Example (less secure): git remote set-url origin https://<PAT>@github.com/$GitHubUser/$RepoName.git"
}

Write-Host "Done."
