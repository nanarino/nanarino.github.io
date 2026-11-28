# Build on the main branch and replace gh-pages with a single commit of dist.
# Does not push. Prints the force-push command for you to run.
$ErrorActionPreference = "Stop"

function Step {
  param([Parameter(Mandatory = $true)][scriptblock]$Command)
  & $Command
  if ($LASTEXITCODE -ne 0) {
    throw "Command failed with exit code ${LASTEXITCODE}: $Command"
  }
}

function Copy-GitBlob {
  param([string]$Spec, [string]$Dest)
  & git cat-file -e $Spec 2>$null
  if ($LASTEXITCODE -ne 0) { return $false }
  & cmd.exe /d /c "git cat-file blob $Spec > `"$Dest`""
  if ($LASTEXITCODE -ne 0) { throw "Could not write $Spec" }
  return $true
}

Set-Location $PSScriptRoot
Set-Location (git rev-parse --show-toplevel)
if ($LASTEXITCODE -ne 0) { throw "Not inside a git repository" }

$dirty = git status --porcelain
if ($LASTEXITCODE -ne 0) { throw "git status failed" }
if ($dirty) {
  throw "Working tree is not clean. Commit or restore changes before running this script."
}

$mainRef = git rev-parse --abbrev-ref origin/HEAD
if ($LASTEXITCODE -ne 0) { throw "Could not resolve origin/HEAD" }
$main = $mainRef -replace "^origin/", ""

Step { git checkout $main }
Step { gleam run -m lustre/dev build }

foreach ($required in @("dist\index.html", "dist\index.js")) {
  if (-not (Test-Path $required)) {
    throw "Build output is missing $required"
  }
}

$stage = Join-Path ([System.IO.Path]::GetTempPath()) ("gh-pages-" + [guid]::NewGuid().ToString("n"))
New-Item -ItemType Directory -Path $stage | Out-Null

try {
  Copy-Item -Path "dist\*" -Destination $stage -Recurse -Force
  Copy-Item -Path ".gitignore" -Destination (Join-Path $stage ".gitignore") -Force

  $keptCname = Copy-GitBlob "gh-pages:CNAME" (Join-Path $stage "CNAME")
  if (-not $keptCname) {
    $keptCname = Copy-GitBlob "origin/gh-pages:CNAME" (Join-Path $stage "CNAME")
  }
  if (-not $keptCname) {
    Write-Host "Warning: CNAME was not found. The custom domain may stop working."
  }

  # A parentless commit, the non-interactive result of git rebase -i --root.
  Step { git -C $stage init -b pages }
  Step { git -C $stage add -A }
  Step { git -C $stage commit -m "deploy" }

  Step { git fetch --no-tags $stage "+HEAD:refs/heads/gh-pages" }
}
finally {
  if (Test-Path $stage) {
    Remove-Item $stage -Recurse -Force
  }
}

if (Test-Path "dist") {
  Remove-Item "dist" -Recurse -Force
}

Step { git checkout gh-pages }

$count = git rev-list --count HEAD
if ($LASTEXITCODE -ne 0) { throw "Could not read gh-pages history" }
if ($count -ne "1") {
  throw "gh-pages should have exactly 1 commit, found $count"
}

Write-Host ""
Write-Host "Switched to gh-pages. History now has a single commit:"
git log --oneline
Write-Host ""
Write-Host "When you are ready, force-push manually:"
Write-Host "git push --force origin gh-pages"
