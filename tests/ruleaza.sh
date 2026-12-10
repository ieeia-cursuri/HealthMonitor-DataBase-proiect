#!/usr/bin/env bash
# =====================================================================
# Ruleaza testele proiectului (Linux / macOS / Git Bash / GitHub Actions).
# Face exact ce face tests/ruleaza.ps1:
#   1. porneste un server PostgreSQL 18 gol, separat (containerul hm-test);
#   2. ruleaza sql/NN_*.sql in ordine, de DOUA ori (fara NN_teste_*.sql);
#   3. ruleaza interogarile din sql/interogari/;
#   4. ruleaza testele din tests/general/ si tests/referinta/;
#   5. opreste si sterge serverul de test.
# Utilizare (din radacina proiectului):
#   bash tests/ruleaza.sh [--doar-general] [--pastreaza-serverul]
# =====================================================================
set -u
cd "$(dirname "$0")/.."

DOAR_GENERAL=0
PASTREAZA=0
for a in "$@"; do
  case "$a" in
    --doar-general) DOAR_GENERAL=1 ;;
    --pastreaza-serverul) PASTREAZA=1 ;;
  esac
done

COMPOSE=(docker compose -f tests/docker-compose.test.yml -p hm-test)
ESECURI=0

psql_fisier() {   # $1 = calea fisierului, relativa la radacina proiectului
  local iesire
  if iesire=$(MSYS_NO_PATHCONV=1 docker exec -e PGOPTIONS="-c client_min_messages=warning" hm-test \
      psql -X -q -U postgres -d healthmonitor -v ON_ERROR_STOP=1 -f "/proiect/$1" 2>&1); then
    echo "  [OK]   $1"
    return 0
  fi
  echo "  [ESEC] $1"
  echo "$iesire" | sed 's/^/         /'
  return 1
}

oprire() { [ "$PASTREAZA" -eq 1 ] || "${COMPOSE[@]}" down >/dev/null 2>&1; }
trap oprire EXIT

echo "Pornesc serverul de test (hm-test)..."
if ! "${COMPOSE[@]}" up -d --wait >/dev/null 2>&1; then
  echo "Nu pot porni containerul de test. Este pornit Docker?"
  exit 1
fi

if [ -f docker-compose.yml ]; then
  echo "Fisierul docker-compose.yml:"
  if err=$(docker compose -f docker-compose.yml config -q 2>&1); then
    echo "  [OK]   docker-compose.yml este valid"
  else
    echo "  [ESEC] docker-compose.yml: $err"; ESECURI=$((ESECURI + 1))
  fi
fi

shopt -s nullglob
SCRIPTURI=()
for s in sql/[0-9][0-9]_*.sql; do
  case "$s" in *_teste*) ;; *) SCRIPTURI+=("$s") ;; esac   # fisierele *_teste* contin comenzi care trebuie sa esueze
done
for runda in 1 2; do
  echo "Scripturile din sql/ (rularea $runda din 2):"
  [ ${#SCRIPTURI[@]} -eq 0 ] && echo "  (inca nu exista scripturi)"
  for s in "${SCRIPTURI[@]}"; do psql_fisier "$s" || ESECURI=$((ESECURI + 1)); done
  [ "$ESECURI" -gt 0 ] && break
done

INTEROGARI=(sql/interogari/*.sql)
if [ ${#INTEROGARI[@]} -gt 0 ] && [ "$ESECURI" -eq 0 ]; then
  echo "Interogarile din sql/interogari/:"
  for s in "${INTEROGARI[@]}"; do psql_fisier "$s" || ESECURI=$((ESECURI + 1)); done
fi

FOLDERE=(tests/general)
[ "$DOAR_GENERAL" -eq 0 ] && FOLDERE+=(tests/referinta)
for f in "${FOLDERE[@]}"; do
  TESTE=("$f"/*.sql)
  [ ${#TESTE[@]} -eq 0 ] && continue
  echo "Testele din $f/:"
  for t in "${TESTE[@]}"; do psql_fisier "$t" || ESECURI=$((ESECURI + 1)); done
done

if [ "$ESECURI" -eq 0 ]; then
  echo "TOATE TESTELE AU TRECUT."
  exit 0
fi
echo "$ESECURI fisier(e) cu erori."
exit 1
