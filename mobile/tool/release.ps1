param(
  [Parameter(Mandatory)][string]$Tag,
  [string]$ApiConfig = "config/staging.json",
  [string]$ConfigDir = "config"
)
$ErrorActionPreference = "Continue"

function Fail($m) { Write-Host $m -ForegroundColor Red; exit 1 }
function Run($exe, [string[]]$a) { & $exe @a; if ($LASTEXITCODE -ne 0) { Fail "$exe failed" } }
function Fingerprint($lines) {
  $m = $lines | Select-String 'SHA256:\s*([0-9A-F:]+)' | Select-Object -First 1
  if (-not $m) { return $null }
  return $m.Matches[0].Groups[1].Value
}

if ($Tag -notmatch '^v(\d+\.\d+\.\d+)$') { Fail "Tag must look like vX.Y.Z, got '$Tag'" }
$name = $Matches[1]
$number = if ($env:GITHUB_RUN_NUMBER) { $env:GITHUB_RUN_NUMBER } else { (git rev-list --count HEAD) }

if (-not (Test-Path android/key.properties)) { Fail "android/key.properties missing. Refusing to build." }
$props = @{}
Get-Content android/key.properties | ForEach-Object {
  $i = $_.IndexOf('=')
  if ($i -gt 0) { $props[$_.Substring(0, $i).Trim()] = $_.Substring($i + 1).Trim() }
}
foreach ($k in 'storePassword','keyAlias','storeFile') { if (-not $props[$k]) { Fail "key.properties lacks $k" } }

$expected = Fingerprint (keytool -list -v -keystore $props.storeFile -alias $props.keyAlias -storepass $props.storePassword)
if (-not $expected) { Fail "Could not read the upload key fingerprint" }

foreach ($f in $ApiConfig, "$ConfigDir/firebase.staging.json", "$ConfigDir/firebase.prod.json") {
  if (-not (Test-Path $f)) { Fail "Missing $f" }
}

New-Item -ItemType Directory -Force build/symbols/staging, build/symbols/prod, dist | Out-Null

Run flutter @('build','apk','--release','--flavor','staging',
  '--build-name',$name,'--build-number',$number,
  '--obfuscate','--split-debug-info=build/symbols/staging',
  "--dart-define-from-file=$ApiConfig","--dart-define-from-file=$ConfigDir/firebase.staging.json")

$apk = Get-ChildItem build/app/outputs/flutter-apk -Filter "*staging*release*.apk" |
  Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $apk) { Fail "Staging APK not found" }
$actual = Fingerprint (keytool -printcert -jarfile $apk.FullName)
if ($actual -ne $expected) { Fail "APK is not signed with the upload key. Refusing release." }
Copy-Item $apk.FullName "dist/ronditrack-staging-$name+$number.apk" -Force

Run flutter @('build','appbundle','--release','--flavor','prod',
  '--build-name',$name,'--build-number',$number,
  '--obfuscate','--split-debug-info=build/symbols/prod',
  "--dart-define-from-file=$ApiConfig","--dart-define-from-file=$ConfigDir/firebase.prod.json")

$aab = Get-ChildItem build/app/outputs/bundle -Recurse -Filter "*.aab" |
  Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $aab) { Fail "App bundle not found" }
$actualAab = Fingerprint (keytool -printcert -jarfile $aab.FullName)
if ($actualAab -ne $expected) { Fail "Bundle is not signed with the upload key. Refusing release." }
Copy-Item $aab.FullName "dist/ronditrack-prod-$name+$number.aab" -Force

Write-Host "Release $name ($number) built and verified." -ForegroundColor Green
