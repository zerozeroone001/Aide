param(
  [string]$Root = "client/flutter_app"
)

$strictUtf8 = New-Object System.Text.UTF8Encoding($false, $true)
$targets = Get-ChildItem -Path $Root -Recurse -File -Include *.dart,*.yaml,*.yml,*.md
$errors = @()

foreach ($file in $targets) {
  $bytes = [System.IO.File]::ReadAllBytes($file.FullName)
  try {
    $text = $strictUtf8.GetString($bytes)
  } catch {
    $errors += "[ENCODING] $($file.FullName) is not valid UTF-8"
    continue
  }

  if ($text.Contains([char]0xFFFD)) {
    $errors += "[CONTENT]  $($file.FullName) contains replacement character U+FFFD (�)"
  }
}

if ($errors.Count -gt 0) {
  Write-Host "UTF-8 check failed:" -ForegroundColor Red
  $errors | ForEach-Object { Write-Host "  $_" }
  exit 1
}

Write-Host "UTF-8 check passed for $($targets.Count) files." -ForegroundColor Green
