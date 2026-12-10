# =====================================================================
# Ruleaza testele proiectului (Windows / PowerShell).
#   1. porneste un server PostgreSQL 18 gol, separat (containerul hm-test);
#   2. ruleaza sql/NN_*.sql in ordine, de DOUA ori (scripturile trebuie
#      sa poata fi rulate din nou fara erori); fisierele NN_teste_*.sql
#      (comenzi care trebuie sa esueze) sunt sarite;
#   3. ruleaza interogarile din sql/interogari/ (trebuie sa nu dea erori);
#   4. ruleaza testele din tests/general/ si tests/referinta/;
#   5. opreste si sterge serverul de test.
# Utilizare (din radacina proiectului):
#   powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1
#   ... -DoarGeneral        doar testele valabile pentru orice varianta
#   ... -PastreazaServerul  nu opri containerul la final (pentru depanare)
# =====================================================================
param([switch]$DoarGeneral, [switch]$PastreazaServerul)

$radacina = Split-Path -Parent $PSScriptRoot
Set-Location $radacina
$compose = @("compose", "-f", "tests/docker-compose.test.yml", "-p", "hm-test")
$esecuri = 0

function Invoke-Psql([string]$fisier, [switch]$Silentios) {
    # fisierul este citit din interiorul containerului: /proiect/<cale>
    $cale = "/proiect/" + ($fisier -replace '\\', '/')
    $iesire = & docker exec -e PGOPTIONS="-c client_min_messages=warning" hm-test `
        psql -X -q -U postgres -d healthmonitor -v ON_ERROR_STOP=1 -f $cale 2>&1
    $cod = $LASTEXITCODE
    if ($cod -ne 0) {
        Write-Host "  [ESEC] $fisier" -ForegroundColor Red
        $iesire | ForEach-Object { Write-Host "         $_" }
        return $false
    }
    if (-not $Silentios) { Write-Host "  [OK]   $fisier" -ForegroundColor Green }
    return $true
}

Write-Host "Pornesc serverul de test (hm-test)..."
& docker @compose up -d --wait 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Nu pot porni containerul de test. Este pornit Docker Desktop?" -ForegroundColor Red
    exit 1
}

try {
    if (Test-Path docker-compose.yml) {
        Write-Host "Fisierul docker-compose.yml:"
        $err = & docker compose -f docker-compose.yml config -q 2>&1
        if ($LASTEXITCODE -eq 0) { Write-Host "  [OK]   docker-compose.yml este valid" -ForegroundColor Green }
        else { Write-Host "  [ESEC] docker-compose.yml: $err" -ForegroundColor Red; $esecuri++ }
    }
    $scripturi = @(Get-ChildItem sql -Filter "*.sql" -ErrorAction SilentlyContinue | Where-Object { $_.Name -match "^\d\d_" -and $_.Name -notmatch "_teste" } | Sort-Object Name)
    foreach ($runda in 1, 2) {
        Write-Host "Scripturile din sql/ (rularea $runda din 2):"
        if ($scripturi.Count -eq 0) { Write-Host "  (inca nu exista scripturi)" }
        foreach ($s in $scripturi) {
            if (-not (Invoke-Psql "sql/$($s.Name)")) { $esecuri++ }
        }
        if ($esecuri -gt 0) { break }
    }

    $interogari = @(Get-ChildItem sql/interogari -Filter "*.sql" -ErrorAction SilentlyContinue | Sort-Object Name)
    if ($interogari.Count -gt 0 -and $esecuri -eq 0) {
        Write-Host "Interogarile din sql/interogari/:"
        foreach ($s in $interogari) {
            if (-not (Invoke-Psql "sql/interogari/$($s.Name)")) { $esecuri++ }
        }
    }

    $foldere = @("tests/general")
    if (-not $DoarGeneral) { $foldere += "tests/referinta" }
    foreach ($f in $foldere) {
        $teste = @(Get-ChildItem $f -Filter "*.sql" -ErrorAction SilentlyContinue | Sort-Object Name)
        if ($teste.Count -eq 0) { continue }
        Write-Host "Testele din ${f}/:"
        foreach ($t in $teste) {
            if (-not (Invoke-Psql "$f/$($t.Name)")) { $esecuri++ }
        }
    }
}
finally {
    if (-not $PastreazaServerul) { & docker @compose down 2>&1 | Out-Null }
}

if ($esecuri -eq 0) {
    Write-Host "TOATE TESTELE AU TRECUT." -ForegroundColor Green
    exit 0
}
Write-Host "$esecuri fisier(e) cu erori." -ForegroundColor Red
exit 1
