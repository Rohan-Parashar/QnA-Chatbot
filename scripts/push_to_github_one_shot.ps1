<#
One-shot helper that runs the interactive create-and-push script with a temporary Process-scope bypass of execution policy.
This allows a single command that prompts you for username/repo and then PAT securely.

Usage:
  From repo root:
    .\scripts\push_to_github_one_shot.ps1

It will prompt for GitHub username and repo name and then call the interactive script.
#>

# Prompt for inputs
$GitHubUser = Read-Host -Prompt 'GitHub username (e.g. Rohan-Parashar)'
$RepoName = Read-Host -Prompt 'Repository name (e.g. QnA-Chatbot)'

# Temporarily bypass execution policy for this process and run the interactive script
Write-Host "Running interactive creator script..."
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force

# Use the call operator to invoke the interactive script in the scripts directory
$scriptPath = Join-Path -Path (Get-Location) -ChildPath 'scripts\create_and_push_github_repo_prompt.ps1'
if (-not (Test-Path $scriptPath)) {
  Write-Host "Interactive script not found at $scriptPath" -ForegroundColor Red
  exit 1
}
& $scriptPath -GitHubUser $GitHubUser -RepoName $RepoName

Write-Host "Finished. The process-scope execution policy has expired with this session."