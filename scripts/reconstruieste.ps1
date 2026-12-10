# Reconstruieste baza de date de la zero, din repository (Lucrarea 14).
# Rulare, din folderul proiectului:
#   powershell -ExecutionPolicy Bypass -File scripts/reconstruieste.ps1
# ATENTIE: "docker compose down -v" sterge volumul, deci toate datele bazei.
#
# Ruleaza in ordine sql/NN_*.sql, fara fisierele demonstrative *_teste_*.sql
# (acelea contin erori intentionate). Fiecare script este copiat in container
# si rulat cu psql -f: asa nu se strica diacriticele si simbolurile (de exemplu
# unitatea "grade C" din 02_seed.sql), cum se intampla cu Get-Content | docker exec
# in Windows PowerShell 5.1.
param(
    [switch]$PastreazaDatele   # nu sterge volumul; doar ruleaza din nou scripturile
)

Set-Location (Split-Path -Parent $PSScriptRoot)
$container = "hm-db"

if (-not $PastreazaDatele) {
    Write-Host "Opresc serverul si sterg datele (docker compose down -v)..."
    docker compose down -v
}
docker compose up -d
if ($LASTEXITCODE -ne 0) { Write-Host "Serverul nu a pornit (vezi mesajul de mai sus)."; exit 1 }

# Asteptam serverul pe TCP: serverul temporar din timpul initializarii
# accepta doar conexiuni locale (socket), deci nu raspunde aici.
Write-Host "Astept serverul PostgreSQL..."
$gata = $false
for ($i = 0; $i -lt 60; $i++) {
    docker exec $container pg_isready -h localhost -U postgres -d healthmonitor *> $null
    if ($LASTEXITCODE -eq 0) { $gata = $true; break }
    Start-Sleep -Seconds 1
}
if (-not $gata) { Write-Host "Serverul nu raspunde dupa 60 de secunde."; exit 1 }

$scripturi = Get-ChildItem sql -File |
    Where-Object { $_.Name -match '^\d\d_.*\.sql$' -and $_.Name -notmatch '_teste' } |
    Sort-Object Name

foreach ($s in $scripturi) {
    docker cp $s.FullName "${container}:/tmp/$($s.Name)" | Out-Null
    docker exec -e PGOPTIONS="-c client_min_messages=warning" $container `
        psql -X -q -U postgres -d healthmonitor -v ON_ERROR_STOP=1 -f "/tmp/$($s.Name)"
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[ESEC] sql/$($s.Name) - reconstructia s-a oprit aici."
        exit 1
    }
    Write-Host "[OK]   sql/$($s.Name)"
}

Write-Host ""
docker exec $container psql -X -U postgres -d healthmonitor -c `
    "SELECT (SELECT count(*) FROM pacienti) AS pacienti, (SELECT count(*) FROM masuratori) AS masuratori, (SELECT count(*) FROM alarme) AS alarme;"
Write-Host "Baza a fost reconstruita."
