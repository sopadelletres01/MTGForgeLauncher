$base = Split-Path -Parent $MyInvocation.MyCommand.Path

$forge = if ($env:FORGE_DIR) { $env:FORGE_DIR } else { "$base\Forge" }

$temp = "$base\temp"
$staging = "$base\staging"
$backup = "$base\backup"

$sevenZip = "C:\Program Files\7-Zip\7z.exe"

Remove-Item $temp -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item $staging -Recurse -Force -ErrorAction SilentlyContinue

New-Item -ItemType Directory -Force -Path $temp | Out-Null
New-Item -ItemType Directory -Force -Path $staging | Out-Null

Write-Host "Obteniendo snapshot..."

# -------------------------
# API GITHUB
# -------------------------
$api = "https://api.github.com/repos/Card-Forge/forge/releases/tags/daily-snapshots"

$response = Invoke-RestMethod $api -Headers @{
    "User-Agent" = "Forge-Updater"
}

$asset = $response.assets | Where-Object { $_.name -like "*.tar.bz2" }

if (-not $asset) {
    Write-Host "ERROR: no se encontró tar.bz2"
    exit
}

$file = "$temp\$($asset.name)"

Write-Host "Descargando: $($asset.name)"
curl.exe -L --progress-bar $asset.browser_download_url -o $file

# -------------------------
# EXTRACCIÓN 1
# -------------------------
Write-Host "Extrayendo bz2..."

$process = Start-Process -FilePath $sevenZip `
    -ArgumentList "x `"$file`" -o`"$temp`" -y" `
    -Wait -PassThru

if ($process.ExitCode -ne 0) {
    Write-Host "ERROR: fallo al extraer bz2"
    exit
}

$tar = Get-ChildItem $temp -Filter "*.tar" | Select-Object -First 1

if (-not $tar) {
    Write-Host "ERROR: no se generó tar"
    exit
}

# -------------------------
# EXTRACCIÓN 2
# -------------------------
Write-Host "Extrayendo tar con 7zip..."

$process2 = Start-Process -FilePath $sevenZip `
    -ArgumentList "x `"$($tar.FullName)`" -o`"$staging`" -y" `
    -Wait -PassThru

if ($process2.ExitCode -ne 0) {
    Write-Host "ERROR: fallo al extraer tar"
    exit
}

# -------------------------
# VALIDACIÓN
# -------------------------
$exe = Get-ChildItem $staging -Recurse -Filter "forge.exe" | Select-Object -First 1

if (-not $exe) {
    Write-Host "ERROR: forge.exe no encontrado en staging"
    Get-ChildItem $staging -Recurse
    Remove-Item $staging -Recurse -Force
    exit
}

# -------------------------
# BACKUP SEGURO
# -------------------------
Write-Host "Aplicando actualización..."

if (Test-Path $forge) {

    Remove-Item $backup -Recurse -Force -ErrorAction SilentlyContinue
    Rename-Item $forge "backup"
}

# mover staging a forge (nombre dinámico)
$target = Split-Path $forge -Leaf
Rename-Item $staging $target

# -------------------------
# VERSION FILE
# -------------------------
Invoke-WebRequest `
 "https://github.com/Card-Forge/forge/releases/download/daily-snapshots/version.txt" `
 -OutFile "$base\version.txt"

# -------------------------
# CLEANUP
# -------------------------
Remove-Item $temp -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item $staging -Recurse -Force -ErrorAction SilentlyContinue

Write-Host "Temp files eliminados"
Write-Host "Update completado correctamente"