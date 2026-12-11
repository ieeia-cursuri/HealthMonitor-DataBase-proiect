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
- [x] `etapa-12` – PL/pgSQL: `sql/05_plpgsql.sql`
- [x] `etapa-13` – Performanță și securitate: `sql/06_roles.sql`, `sql/07_indexuri.sql`
- [x] `etapa-14` – Predarea proiectului

## Decizii (2026-12-10)

1. **Numele repo-ului:** `ieeia-cursuri/HealthMonitor-DataBase-proiect`, cu folderul local cu același nume. Ales de titular, pentru că vor urma și alte proiecte de baze de date.
2. **Structura codului ca în îndrumar:** `docker-compose.yml`, `sql/` și `data/` în rădăcină, **nu** sub `src/`. Aceasta este o abatere de la regula comună, aleasă ca studentul să-și compare proiectul 1:1 cu soluția. `docs/` conține atât lecțiile (`NN-*.md`), cât și documentele proiectului cerute de îndrumar (`cerinte.md`, `model-ea.png`, `schema-logica.md`).
3. **Răspunsurile la întrebări (Anexa D)** sunt la finalul fiecărei lecții, ascunse în `<details>`. **Soluțiile temelor (Anexa E, varianta A + E3)** sunt în `solutii/E3/NN-*.md`, în același tag cu lucrarea. În Word apar ca anexă.
4. **Grila de evaluare (Anexa B)** este în `etapa-00` (lecția 0, secțiunea 0.11). **Erorile frecvente (Anexa C)** sunt împărțite în lecțiile unde apar.
5. **Ritmul:** toate etapele se fac cap-coadă. Fiecare etapă are commit, tag, push și release, fără oprire pentru confirmare. Titularul verifică la final.
6. **Word:** pandoc cu `--reference-doc` = o copie a modelului, completată cu stilurile din `scripts/stiluri-extra.xml`, plus filtrul Lua `scripts/word.lua`. Filtrul face pagina de gardă, cuprinsul, blocurile de cod și casetele colorate. Nu folosim python-docx, pentru că Python nu e instalat pe calculatorul titularului, iar pandoc ajunge.
7. **Casetele din lecții** folosesc sintaxa GitHub: `[!NOTE]` = Observație, `[!WARNING]` = Atenție, `[!TIP]` = Temă pe proiectul propriu, `[!IMPORTANT]` = Livrabil. Pe GitHub apar colorate, iar în Word devin casetele din model.
8. **Testele** sunt SQL simplu (`DO` + `ASSERT`), fără extensii. Rulează într-un container separat `hm-test` (tmpfs, fără porturi): scripturile de două ori, apoi interogările, apoi testele. Sunt două grupe: `tests/general/` (orice variantă) și `tests/referinta/` (exemplul cardiac). GitHub Actions rulează aceleași teste la fiecare push.
9. **Scripturile de referință** sunt cele din Anexa A, împărțite pe lucrări. Datele din îndrumar (dispozitive instalate în 09.2027 și altele) se păstrează așa cum sunt.
10. **Site-ul cursului (GitHub Pages, 11.12.2026, la cererea titularului):** lecțiile și soluțiile se publică și ca site, la `https://ieeia-cursuri.github.io/HealthMonitor-DataBase-proiect/`, cu **MkDocs + tema Material**, la fel ca în celelalte cursuri IEEIA (pilotul: `eStudent-DataBase-curs`, decizia 17). Fișierele: `mkdocs.yml`, `scripts/site_hooks.py` (același în toate cursurile), `scripts/site.css`, `scripts/site-requirements.txt` (versiunea fixată) și `.github/workflows/site.yml`. Lecțiile **nu se scriu altfel pentru site**: la construire, casetele GitHub devin casete MkDocs (cu numele din Word), `<details>` devine casetă pliabilă, legăturile spre fișierele din afara `docs/` duc la GitHub (`main`), iar sub titlul fiecărei lecții `NN-*.md` apar butoanele etapei (zip-ul tag-ului, release-ul cu Word-ul, fișierele tag-ului, `compare` cu etapa anterioară, soluțiile). Site-ul arată starea de pe `main` și se reconstruiește la fiecare push pe `main` cu `mkdocs build --strict`: o legătură sau o ancoră greșită oprește publicarea. Python e necesar doar acolo (sau local, opțional); studenții nu instalează nimic. Tag-urile publicate nu se schimbă.

## Corecturi față de îndrumarul original

- Lucrarea 1: `wsl –install` (cu liniuță lungă, copiată din Word) a devenit `wsl --install`. Calea `.wslconfig` a fost corectată în `C:\Users\<nume>\.wslconfig`.
- Lucrarea 1: comenzile pentru primul commit sunt scrise pentru PowerShell (`mkdir sql, docs, data`, `Out-File`). Am adăugat explicația pentru `.gitkeep`.
- Lucrarea 5: datele de referință din `sql/02_seed.sql` sunt cele din Anexa A, plus partea comună din soluția E.5: 5 pacienți importați din `data/pacienti.csv`, medicul Stoica Dana (fără pacienți) și 2 consultații recente. Astfel exemplul îndeplinește cerințele temei (10 pacienți, 5 consultații), iar testele generale trec și pe exemplu. Importul CSV numerotează rândurile (`nr serial`), ca pacienții 6–10 să aibă mereu aceiași identificatori.
- Lucrarea 9: variația zilnică din generator, `sin(2π · ora / 24)`, are maximul la ora 6 și minimul la ora 18, invers față de motivarea din lecția 6. Nota este în lecția 9 (tag-ul `etapa-06` nu se mută).
- Lucrarea 10: fișierul de interogări se numește `sql/interogari/10_subinterogari.sql`, ca în temă. `sql/04_views.sql` conține, pe lângă cele trei view-uri din Anexa A.5, `v_fisa_pacient` și view-ul materializat `mv_statistici_zilnice`, ca exemplul să acopere toată tema.
- Lucrarea 12: `sql/05_plpgsql.sql` conține Anexa A.6, alarmele pentru măsurătorile deja generate (secțiunea 12.4 din îndrumar) și partea comună a soluției E.12: audit, `sp_confirma_alarma`, `fn_tensiune_text`. Cheia tabelului de audit are nume explicit (`pk_audit_pacienti`), cerut de testul lucrării 4. Testul `tests/general/05_date.sql` nu mai cere date în tabelele `audit_%`.
- Lucrarea 13: `sql/06_roles.sql` adaugă la Anexa A.7 `GRANT INSERT ON alarme, audit_pacienti`, pentru că triggerele scriu cu drepturile aplicației. Fără el, o valoare anormală trimisă de `hm_app` ar eșua. Volumul mare și planurile sunt în `sql/performanta/` (neexecutate de runner). Parolele din Anexa A.7 au rămas, ca în `docker-compose.yml`, doar pentru laboratorul local; lecția explică `\password`. `roluri.sql` (backup-ul utilizatorilor) este în `.gitignore`.
- Lucrarea 14: bucla din îndrumar (`for f in sql/0*.sql`) ar rula și fișierele demonstrative `*_teste_*.sql`, care conțin erori intenționate. Lecția o corectează și adaugă `scripts/reconstruieste.ps1`. `Get-Content fisier.sql | docker exec -i …` din Windows PowerShell 5.1 strică non-ASCII (`°C` devine `Â°C`). Lecția 14 avertizează, iar scriptul de reconstrucție folosește `docker cp` + `psql -f`.
- Lecția 0 (actualizare pe `main`, 11.12.2026, la cererea titularului): secțiunea nouă **0.9 „Cum lucrezi cu etapele și cum îți salvezi munca”** – Git pentru începători: proiectul fără Git (Releases, `compare`), commit/tag/ramură/HEAD, starea *detached HEAD* și `git switch -c incercarea-mea etapa-04` (numele de ramură din README și din 0.8), salvarea pe trei niveluri (repository-ul privat al proiectului tău: `remote add origin` + `push -u`; pentru încercările pe exemplul cardiac, opțional, un repository propriu: `git remote set-url origin`, `push --all`, `push --tags`; corecturile cu `git pull` sau prin remote-ul `curs`; fork-ul din prima variantă a fost scos tot pe 11.12.2026), compararea cu soluția (`git diff etapa-NN`, `solutii/E3/`), GitHub Desktop și VS Code. Secțiunile următoare s-au renumerotat (0.10–0.14), cu trimiterile din lecția 1, README și decizia 4. Ieșirile provin din rulări reale, într-o copie temporară a repo-ului. Tag-urile publicate nu se schimbă: `etapa-00`…`etapa-14` au lecția fără această secțiune.
