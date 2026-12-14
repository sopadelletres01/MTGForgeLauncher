$base = Split-Path -Parent $MyInvocation.MyCommand.Path

$forge = if ($env:FORGE_DIR) { $env:FORGE_DIR } else { "$base\Forge" }
$forge = $forge.TrimEnd('\')
$versionFile = "$base\version.txt"
$exe = "$forge\forge.exe"

$versionUrl = "https://github.com/Card-Forge/forge/releases/download/daily-snapshots/version.txt"

$ProgressPreference = 'SilentlyContinue'

# Codigo de salida: 0 si todo fue bien, 1 si hubo algun error
# (ForgeLauncher.bat solo hace pausa en ese caso).
$exitCode = 0

# -------------------------
# ULTIMA VERSION PUBLICADA
# -------------------------
function Get-LatestVersion {
    $tmp = [System.IO.Path]::GetTempFileName()
    try {
        Invoke-WebRequest $versionUrl -OutFile $tmp -UseBasicParsing -TimeoutSec 15
        $v = (Get-Content $tmp -Raw)
        if ($v) { return $v.Trim() }
        return $null
    } catch {
        return $null
    } finally {
        Remove-Item $tmp -Force -ErrorAction SilentlyContinue
    }
}

function Invoke-Updater([string]$version) {
    # Out-Host: la salida del updater (progreso de 7-Zip, etc.) va a la
    # consola y no se mezcla con el valor que devuelve esta funcion.
    & "$base\updater.ps1" -Version $version | Out-Host
    return ($LASTEXITCODE -eq 0)
}

# -------------------------
# JAVA
# -------------------------
# Forge necesita Java 17 o superior y no lo incluye. forge.exe lo busca en
# JAVA_HOME, en el registro (JavaSoft) y en el PATH; aqui miramos lo mismo
# para avisar con un mensaje claro. Es solo un aviso: Forge se intenta
# abrir igualmente.
$minJava = 17

# Devuelve la version principal de un java.exe (8, 17, 21...) o 0
function Get-JavaMajor([string]$javaExe) {
    $v = $null

    # Rapido: el archivo "release" de la instalacion (<home>\bin\java.exe -> <home>\release)
    $release = Join-Path (Split-Path (Split-Path $javaExe -Parent) -Parent) "release"
    if (Test-Path $release) {
        $line = Select-String -Path $release -Pattern '^JAVA_VERSION="([^"]+)"' | Select-Object -First 1
        if ($line) { $v = $line.Matches[0].Groups[1].Value }
    }

    # Si no hay "release" (p. ej. el acceso directo java8path de Oracle), se ejecuta java -version
    if (-not $v) {
        $out = (& $javaExe -version 2>&1 | Out-String)
        if ($out -match 'version "([^"]+)"') { $v = $Matches[1] }
    }

    if (-not $v) { return 0 }
    # "1.8.0_402" -> 8 ; "17.0.2" -> 17 ; "21" -> 21
    $parts = $v.Split('.')
    if ($parts[0] -eq "1" -and $parts.Count -gt 1) { return [int]$parts[1] }
    return [int]($parts[0] -replace '\D.*$', '')
}

function Get-JavaExes {
    $homes = @()
    if ($env:JAVA_HOME) { $homes += $env:JAVA_HOME }

    foreach ($root in 'HKLM:\SOFTWARE\JavaSoft', 'HKLM:\SOFTWARE\WOW6432Node\JavaSoft') {
        foreach ($kind in 'JDK', 'JRE', 'Java Development Kit', 'Java Runtime Environment') {
            Get-ChildItem "$root\$kind" -ErrorAction SilentlyContinue | ForEach-Object {
                $h = (Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue).JavaHome
                if ($h) { $homes += $h }
            }
        }
    }

    $exes = @($homes | ForEach-Object { Join-Path $_.TrimEnd('\') "bin\java.exe" })
    $exes += Get-Command java.exe -All -ErrorAction SilentlyContinue | ForEach-Object { $_.Source }

    return $exes | Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique
}

function Test-Java {
    $best = 0
    foreach ($j in Get-JavaExes) {
        try { $m = Get-JavaMajor $j } catch { $m = 0 }
        if ($m -gt $best) { $best = $m }
    }

    if ($best -ge $minJava) { return $true }

    Write-Host ""
    if ($best -eq 0) {
        Write-Host "AVISO: no se ha encontrado Java en este equipo."
    } else {
        Write-Host "AVISO: Java $best es demasiado antiguo para Forge."
    }
    Write-Host "Forge necesita Java $minJava o superior. Descargalo de:"
    Write-Host "  https://adoptium.net/temurin/releases/"
    Write-Host "Se intentara abrir Forge igualmente."
    return $false
}

# -------------------------
# DETECTAR INSTALACION
# -------------------------
if (-not (Test-Path $exe)) {

    Write-Host "Forge no esta instalado. Instalando por primera vez..."

    $latest = Get-LatestVersion
    if (-not $latest) {
        Write-Host "ERROR: no se pudo consultar la ultima version. Comprueba tu conexion a internet."
        exit 1
    }

    if (-not (Invoke-Updater $latest)) {
        $exitCode = 1
    }
}
else {

    $current = if (Test-Path $versionFile) {
        (Get-Content $versionFile -Raw).Trim()
    } else {
        ""
    }

    $latest = Get-LatestVersion

    if (-not $latest) {

        Write-Host "No se pudo comprobar si hay actualizaciones (sin conexion?)."
        Write-Host "Abriendo la version instalada: $current"

    } elseif ($current -eq $latest) {

        # Al dia: se abre Forge directamente, sin preguntar.
        Write-Host "Forge esta al dia ($current)."

    } else {

        Write-Host "Version instalada: $current"
        Write-Host "Nueva version:     $latest"

        $choice = Read-Host "Hay una version nueva. Actualizar? (S/N)"

        if ($choice -match "^[SsYy]") {
            if (-not (Invoke-Updater $latest)) {
                $exitCode = 1
                if (Test-Path $exe) {
                    Write-Host ""
                    Write-Host "La actualizacion ha fallado. Abriendo la version instalada."
                }
            }
        }
    }
}

# -------------------------
# ARRANCAR FORGE
# -------------------------
if (Test-Path $exe) {
    if (-not (Test-Java)) {
        $exitCode = 1
    }
    Start-Process $exe -WorkingDirectory $forge
} else {
    Write-Host "ERROR: forge.exe no existe"
    Write-Host "Instalacion incompleta o update fallido"
    $exitCode = 1
}

exit $exitCode
