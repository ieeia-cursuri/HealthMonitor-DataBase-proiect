# Planul proiectului HealthMonitor DB

Sursa conținutului: îndrumarul `model/HealthMonitor DataBase -proiect.docx` (Ediția 2027): Introducere + 14 lucrări + anexele A–E.
Etapa `etapa-NN` corespunde Lucrării N. `etapa-00` este Introducerea.

## Etapele

- [x] `etapa-00` – Introducere: scheletul repo-ului, generatorul Word, rulatorul de teste, grila de evaluare
- [x] `etapa-01` – Mediul de lucru: `docker-compose.yml`, instalarea, primul tabel
- [x] `etapa-02` – Cerințe și modelul E-A: `docs/cerinte.md`, `docs/model-ea.png`
- [x] `etapa-03` – Normalizarea și schema logică: `docs/schema-logica.md`
- [x] `etapa-04` – DDL: `sql/01_schema.sql` + testele constrângerilor
- [x] `etapa-05` – DML: `data/*.csv`, `sql/02_seed.sql`
- [x] `etapa-06` – Generatorul: `sql/03_generator.sql`
- [x] `etapa-07` – SELECT: `sql/interogari/07_select.sql`
- [x] `etapa-08` – JOIN: `sql/interogari/08_join.sql`
- [x] `etapa-09` – Agregare: `sql/interogari/09_agregare.sql`
- [x] `etapa-10` – Subinterogări, CTE, view-uri: `sql/04_views.sql`, `sql/interogari/10_cte_view.sql`
- [x] `etapa-11` – Funcții fereastră: `sql/interogari/11_ferestre.sql`
- [ ] `etapa-12` – PL/pgSQL: `sql/05_plpgsql.sql`
- [ ] `etapa-13` – Performanță și securitate: `sql/06_roles.sql`, `sql/07_indexuri.sql`
- [ ] `etapa-14` – Predarea proiectului

## Decizii (2026-12-10)

1. **Numele repo-ului:** `ieeia-cursuri/HealthMonitor-DataBase-proiect`, cu folderul local cu același nume. Ales de titular, pentru că vor urma și alte proiecte de baze de date.
2. **Structura codului ca în îndrumar:** `docker-compose.yml`, `sql/` și `data/` în rădăcină, **nu** sub `src/`. Aceasta este o abatere de la regula comună, aleasă ca studentul să-și compare proiectul 1:1 cu soluția. `docs/` conține atât lecțiile (`NN-*.md`), cât și documentele proiectului cerute de îndrumar (`cerinte.md`, `model-ea.png`, `schema-logica.md`).
3. **Răspunsurile la întrebări (Anexa D)** sunt la finalul fiecărei lecții, ascunse în `<details>`. **Soluțiile temelor (Anexa E, varianta A + E3)** sunt în `solutii/E3/NN-*.md`, în același tag cu lucrarea. În Word apar ca anexă.
4. **Grila de evaluare (Anexa B)** este în `etapa-00` (lecția 0, secțiunea 0.10). **Erorile frecvente (Anexa C)** sunt împărțite în lecțiile unde apar.
5. **Ritmul:** toate etapele se fac cap-coadă. Fiecare etapă are commit, tag, push și release, fără oprire pentru confirmare. Titularul verifică la final.
6. **Word:** pandoc cu `--reference-doc` = o copie a modelului, completată cu stilurile din `scripts/stiluri-extra.xml`, plus filtrul Lua `scripts/word.lua`. Filtrul face pagina de gardă, cuprinsul, blocurile de cod și casetele colorate. Nu folosim python-docx, pentru că Python nu e instalat pe calculatorul titularului, iar pandoc ajunge.
7. **Casetele din lecții** folosesc sintaxa GitHub: `[!NOTE]` = Observație, `[!WARNING]` = Atenție, `[!TIP]` = Temă pe proiectul propriu, `[!IMPORTANT]` = Livrabil. Pe GitHub apar colorate, iar în Word devin casetele din model.
8. **Testele** sunt SQL simplu (`DO` + `ASSERT`), fără extensii. Rulează într-un container separat `hm-test` (tmpfs, fără porturi): scripturile de două ori, apoi interogările, apoi testele. Sunt două grupe: `tests/general/` (orice variantă) și `tests/referinta/` (exemplul cardiac). GitHub Actions rulează aceleași teste la fiecare push.
9. **Scripturile de referință** sunt cele din Anexa A, împărțite pe lucrări. Datele din îndrumar (dispozitive instalate în 09.2027 și altele) se păstrează așa cum sunt.

## Corecturi față de îndrumarul original

- Lucrarea 1: `wsl –install` (cu liniuță lungă, copiată din Word) a devenit `wsl --install`. Calea `.wslconfig` a fost corectată în `C:\Users\<nume>\.wslconfig`.
- Lucrarea 1: comenzile pentru primul commit sunt scrise pentru PowerShell (`mkdir sql, docs, data`, `Out-File`). Am adăugat explicația pentru `.gitkeep`.
- Lucrarea 5: datele de referință din `sql/02_seed.sql` sunt cele din Anexa A, plus partea comună din soluția E.5: 5 pacienți importați din `data/pacienti.csv`, medicul Stoica Dana (fără pacienți) și 2 consultații recente. Astfel exemplul îndeplinește cerințele temei (10 pacienți, 5 consultații), iar testele generale trec și pe exemplu. Importul CSV numerotează rândurile (`nr serial`), ca pacienții 6–10 să aibă mereu aceiași identificatori.
