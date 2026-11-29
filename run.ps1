# Avvia la dashboard delle fasce di Van Allen.
#
#   .\run.ps1            build release, copia in dist\ e avvio
#   .\run.ps1 -NoRun     build release e copia in dist\, senza avviare
#   .\run.ps1 -Debug     build debug (piu' veloce da compilare, piu' lenta a schermo)
#   .\run.ps1 -Test      esegue i test del core invece di avviare l'app
#
# launch.bat avvia per primo dist\vanallen.exe: per questo la build release
# viene sempre copiata li', altrimenti resterebbe in uso la versione vecchia.

param(
    [switch]$Debug,
    [switch]$Test,
    [switch]$NoRun
)

$ErrorActionPreference = 'Stop'
Set-Location -Path $PSScriptRoot

if ($Test) {
    cargo test -p vanallen-core
    exit $LASTEXITCODE
}

if ($Debug) {
    cargo run -p vanallen
    exit $LASTEXITCODE
}

cargo build -p vanallen --release
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$src  = Join-Path $PSScriptRoot 'target\release\vanallen.exe'
$dist = Join-Path $PSScriptRoot 'dist'
$dst  = Join-Path $dist 'vanallen.exe'
New-Item -ItemType Directory -Force -Path $dist | Out-Null

# l'exe in dist\ non si puo' sovrascrivere mentre e' aperto: chiudo le istanze
$aperte = Get-Process -Name vanallen -ErrorAction SilentlyContinue |
    Where-Object { $_.Path -eq $dst }
if ($aperte) {
    Write-Host "Chiudo la dashboard gia' aperta da dist\ ..."
    $aperte | Stop-Process -Force
    $aperte | Wait-Process -Timeout 10 -ErrorAction SilentlyContinue
}

# anche dopo la chiusura Windows tiene il file bloccato per qualche istante
for ($i = 1; ; $i++) {
    try {
        Copy-Item -Path $src -Destination $dst -Force
        break
    } catch {
        if ($i -ge 20) { throw }
        Start-Sleep -Milliseconds 500
    }
}
Write-Host "Copiato in dist\vanallen.exe"

if ($NoRun) { exit 0 }

& $dst
exit $LASTEXITCODE
