# Proiectul HealthMonitor DB

**Baze de date relaționale – proiect practic în 14 lucrări.**
Baza de date a unui sistem de monitorizare la distanță a pacienților, construită pas cu pas în PostgreSQL 18.

Acest repository este **soluția de referință** pe exemplul din lecții (profilul cardiac). Fiecare lucrare are o etapă, adică un tag `etapa-NN`. Un tag conține proiectul exact în starea de la sfârșitul lucrării. Pentru fiecare etapă găsești:

- **lecția**, cu teoria și partea practică puse în paralel (`docs/NN-*.md`);
- **codul**: scripturile SQL și fișierele de date;
- **testele** automate ale etapei;
- **documentul Word** al îndrumarului, atașat release-ului;
- **soluția temei** pe varianta de exemplu A + E3 (`solutii/E3/`).

Toate cursurile: [github.com/ieeia-cursuri](https://github.com/ieeia-cursuri)

📖 **Citește cursul online:** [ieeia-cursuri.github.io/HealthMonitor-DataBase-proiect](https://ieeia-cursuri.github.io/HealthMonitor-DataBase-proiect/) (lecțiile și soluțiile, cu căutare).

## Cuprinsul etapelor

| Etapa | Lucrarea | Lecția | Stare |
|----|----|----|----|
| `etapa-00` | Introducere: scenariul, variantele, evaluarea | [00-introducere](docs/00-introducere.md) | publicată |
| `etapa-01` | Mediul de lucru (Docker, PostgreSQL, DBeaver, Git) | [01-mediul-de-lucru](docs/01-mediul-de-lucru.md) | publicată |
| `etapa-02` | Analiza cerințelor și modelul entitate-asociere | [02-cerinte-model-ea](docs/02-cerinte-model-ea.md) | publicată |
| `etapa-03` | Normalizarea și schema logică | [03-normalizare-schema-logica](docs/03-normalizare-schema-logica.md) | publicată |
| `etapa-04` | Crearea tabelelor și constrângeri (DDL) | [04-tabele-constrangeri](docs/04-tabele-constrangeri.md) | publicată |
| `etapa-05` | Popularea bazei de date (DML) | [05-popularea-bazei](docs/05-popularea-bazei.md) | publicată |
| `etapa-06` | Generarea măsurătorilor simulate | [06-generator-masuratori](docs/06-generator-masuratori.md) | publicată |
| `etapa-07` | Interogări simple: SELECT | [07-interogari-select](docs/07-interogari-select.md) | publicată |
| `etapa-08` | Interogări pe mai multe tabele: JOIN | [08-interogari-join](docs/08-interogari-join.md) | publicată |
| `etapa-09` | Agregarea datelor de măsurare | [09-agregare](docs/09-agregare.md) | publicată |
| `etapa-10` | Subinterogări, CTE și view-uri | [10-subinterogari-cte-views](docs/10-subinterogari-cte-views.md) | publicată |
| `etapa-11` | Funcții fereastră pentru serii de timp | [11-functii-fereastra](docs/11-functii-fereastra.md) | publicată |
| `etapa-12` | Funcții, proceduri și triggere (PL/pgSQL) | [12-plpgsql](docs/12-plpgsql.md) | publicată |
| `etapa-13` | Performanță, tranzacții și securitate | [13-performanta-securitate](docs/13-performanta-securitate.md) | publicată |
| `etapa-14` | Predarea proiectului | [14-predarea-proiectului](docs/14-predarea-proiectului.md) | publicată |

## Ce trebuie instalat

| Program | Pentru ce | Când |
|----|----|----|
| [Git](https://git-scm.com/downloads) | descărcarea etapelor, versionarea proiectului tău | de la început |
| [Docker Desktop](https://www.docker.com/products/docker-desktop/) | serverul PostgreSQL 18 și testele | Lucrarea 1 |
| [DBeaver Community](https://dbeaver.io/download/) | editorul SQL | Lucrarea 1 |
| [pandoc](https://pandoc.org/installing.html) | doar pentru a regenera documentul Word (nu este necesar studenților) | opțional |

Pașii detaliați de instalare sunt în Lucrarea 1.

## Cum folosești o etapă

```powershell
git clone https://github.com/ieeia-cursuri/HealthMonitor-DataBase-proiect
cd HealthMonitor-DataBase-proiect
git switch --detach etapa-00          # proiectul la sfarsitul etapei alese
```

Fără Git: pagina [Releases](https://github.com/ieeia-cursuri/HealthMonitor-DataBase-proiect/releases) → etapa dorită → *Source code (zip)* și documentul Word.

Vrei să rezolvi singur etapa următoare și să compari apoi cu soluția?

```powershell
git switch -c incercarea-mea etapa-00   # pornesti de la etapa 0
git diff etapa-00 etapa-01              # dupa ce ai lucrat: ce contine solutia etapei 1
```

## Testele

Testele pornesc un server PostgreSQL separat și gol, în Docker. Pe acest server rulează scripturile din `sql/` de două ori, apoi interogările și testele. Ai nevoie doar de Docker Desktop pornit.

```powershell
powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1
```

Pe Linux/macOS sau în Git Bash: `bash tests/ruleaza.sh`. Opțiunea `-DoarGeneral` (`--doar-general`) rulează doar testele valabile pentru orice variantă. Pe acestea le poți folosi și în proiectul tău. Detalii în [lecția 0, secțiunea 0.10](docs/00-introducere.md#010-testele-automate).

## Site-ul cursului

Lecțiile și soluțiile se pot citi și ca site: **[ieeia-cursuri.github.io/HealthMonitor-DataBase-proiect](https://ieeia-cursuri.github.io/HealthMonitor-DataBase-proiect/)**. Site-ul are meniu cu lucrările, căutare și, sub titlul fiecărei lecții, butoanele etapei: codul (zip), documentul Word, fișierele de pe GitHub, diferențele față de etapa anterioară și soluțiile. Arată conținutul ultimei etape (`main`); codul unei etape anume îl iei de la tag-ul ei.

Site-ul se reconstruiește automat la fiecare push pe `main` (`.github/workflows/site.yml`), cu [MkDocs](https://www.mkdocs.org/) și tema Material, din aceleași fișiere `docs/*.md` și `solutii/` ca documentul Word. Ca să-l vezi local înainte de publicare (opțional, cere Python 3):

```powershell
pip install -r scripts/site-requirements.txt
mkdocs serve        # apoi deschizi http://127.0.0.1:8000/HealthMonitor-DataBase-proiect/
```

## Structura

```
docs/        lecțiile (câte una pe etapă) și documentele proiectului
sql/         scripturile SQL, rulate în ordinea numerelor
data/        fișierele CSV pentru import
tests/       testele automate și serverul de test
solutii/E3/  soluțiile temelor pe varianta de exemplu A + E3
scripts/     reconstruirea bazei; generarea documentului Word (pandoc)
word/        documentul Word generat
model/       modelul Word al îndrumarului (nu se modifică)
```

## Reconstruiește baza de la zero

Scriptul șterge baza serverului `hm-db` (inclusiv volumul cu date), o recreează și rulează în ordine scripturile `sql/NN_*.sql`, fără fișierele demonstrative `*_teste_*`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/reconstruieste.ps1
```

Detalii în [lecția 14](docs/14-predarea-proiectului.md).

Documentul Word se regenerează cu `powershell -ExecutionPolicy Bypass -File scripts/genereaza-word.ps1`.
