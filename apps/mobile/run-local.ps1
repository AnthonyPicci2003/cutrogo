param(
  [string]$Device = "chrome"
)

$ErrorActionPreference = "Stop"

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "../..")).Path
$envFile = Join-Path $repoRoot "apps/admin/.env.local"

if (-not (Test-Path -LiteralPath $envFile)) {
  throw "Manca apps/admin/.env.local. Configura prima il backend seguendo docs/operations/local-development.md."
}

$settings = @{}
foreach ($line in Get-Content -LiteralPath $envFile) {
  if ($line -match '^\s*(NEXT_PUBLIC_SUPABASE_URL|NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY|NEXT_PUBLIC_SUPABASE_ANON_KEY)\s*=\s*(.*)\s*$') {
    $value = $Matches[2].Trim()
    if ($value.Length -ge 2 -and (($value.StartsWith('"') -and $value.EndsWith('"')) -or ($value.StartsWith("'") -and $value.EndsWith("'")))) {
      $value = $value.Substring(1, $value.Length - 2)
    }
    $settings[$Matches[1]] = $value
  }
}

$url = $settings["NEXT_PUBLIC_SUPABASE_URL"]
$key = $settings["NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY"]
if (-not $key) { $key = $settings["NEXT_PUBLIC_SUPABASE_ANON_KEY"] }

if (-not $url -or -not $key -or $key.StartsWith("your-local-")) {
  throw "NEXT_PUBLIC_SUPABASE_URL e una chiave publishable/anon valida devono essere impostate in apps/admin/.env.local."
}

if ($Device -match '^(emulator|android)' -and $url -match '^http://(127\.0\.0\.1|localhost)(:\d+)?') {
  $url = $url -replace '^http://(127\.0\.0\.1|localhost)', 'http://10.0.2.2'
}

Push-Location (Join-Path $repoRoot "apps/mobile")
try {
  flutter run -d $Device "--dart-define=SUPABASE_URL=$url" "--dart-define=SUPABASE_PUBLISHABLE_KEY=$key"
} finally {
  Pop-Location
}
