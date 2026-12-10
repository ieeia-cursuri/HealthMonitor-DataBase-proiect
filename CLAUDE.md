# HealthMonitor DB – reguli specifice proiectului

Citește întâi `../CLAUDE.md` (regulile comune) și `PLAN.md` (etapele și deciziile).

## Proiectul
- Repo: `ieeia-cursuri/HealthMonitor-DataBase-proiect` (public). Folder local: `D:\ieeia-cursuri\HealthMonitor-DataBase-proiect`.
- Conținutul vine din îndrumarul `model/HealthMonitor DataBase -proiect.docx`: Introducere + 14 lucrări + anexele A (scripturi), B (grilă), C (erori), D (răspunsuri), E (soluții A+E3).
- Tehnologii: PostgreSQL 18 în Docker (`postgres:18`), SQL, PL/pgSQL. Nu există cod de aplicație; „aplicația” sunt scripturile din `sql/`.
- Etapa `etapa-NN` = Lucrarea N; `etapa-00` = Introducerea.

## Abateri de la structura comună (vezi PLAN.md, deciziile 2–4)
- Codul stă în `sql/`, `data/`, `docker-compose.yml` (nu în `src/`).
- `docs/` conține lecțiile `NN-*.md` și documentele proiectului (`cerinte.md`, `model-ea.png`, `schema-logica.md`, `performanta.md`).
- Răspunsurile la întrebări: în lecție, în `<details>`. Soluțiile temelor: `solutii/E3/NN-*.md` (+ `solutii/E3/sql/` dacă e cazul).

## Comenzi
- Teste: `powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1` (sau `bash tests/ruleaza.sh`). Au nevoie de Docker pornit.
- Word: `powershell -ExecutionPolicy Bypass -File scripts/genereaza-word.ps1` → `word/HealthMonitor-DataBase-proiect.docx`.
- Release: `gh release create etapa-NN word/HealthMonitor-DataBase-proiect.docx --title "Etapa N: <titlu>" --notes-file docs/NN-<subiect>.md`.

## Convenții
- Lecțiile: casete GitHub `[!NOTE]`/`[!WARNING]`/`[!TIP]`/`[!IMPORTANT]` (Observație/Atenție/Temă/Livrabil).
- Concepte: `## N.k Titlu`, apoi `### Teorie`, `### În proiect`, `### Rezultat`.
- Rezultatele afișate în lecții provin din rulări reale în Docker.
- Comentariile SQL fără diacritice (ca în îndrumar); textul lecțiilor cu diacritice.
- Un test nou = fișier `tests/general/NN_*.sql` sau `tests/referinta/NN_*.sql`, cu blocuri `DO` + `ASSERT`.
- După fiecare etapă: actualizează cuprinsul din README, bifa din PLAN.md și catalogul `../_catalog/profile/README.md`.
