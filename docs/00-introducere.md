# Introducere

## 0.1 Obiectivul etapei

Afli ce construim în acest proiect: baza de date a unui sistem de **monitorizare la distanță a pacienților**, numit **HealthMonitor DB**. Afli și cum este organizat proiectul și ce variantă primești. Înveți să folosești repository-ul de pe GitHub: cum alegi o etapă, cum o descarci și cum îi rulezi testele.

## 0.2 Ce trebuie să știi dinainte

Nimic special. Ai nevoie de un calculator cu Windows 10/11 (sau Linux/macOS), de un cont GitHub și de răbdare la instalări. Toate instrumentele se instalează pas cu pas în Lucrarea 1.

## 0.3 Scenariul proiectului

### Teorie

O **bază de date relațională** păstrează datele în tabele legate între ele și garantează că datele rămân corecte, chiar dacă le folosesc multe programe în același timp. Programul care o administrează se numește **SGBD** (sistem de gestiune a bazelor de date). În proiect folosim **PostgreSQL 18**.

### În proiect

O clinică monitorizează pacienți care stau acasă. Fiecare pacient poartă unul sau mai multe dispozitive (brățări, plasturi, glucometre). Dispozitivele măsoară periodic parametri biologici (puls, tensiune arterială, saturație de oxigen, temperatură, glicemie) și trimit valorile către clinică. Medicul curant urmărește valorile, primește **alarme** când un parametru iese din intervalul normal și consemnează consultațiile.

Baza de date trebuie să stocheze corect toate aceste informații și să refuze datele eronate. Trebuie să răspundă și rapid la întrebările medicului, de exemplu:

- „Care este ultima valoare a pulsului la pacientul X?”
- „Ce pacienți au avut alarme în ultimele 24 de ore?”
- „Cum a evoluat tensiunea în ultima săptămână?”

Fiecare student proiectează și construiește, în **14 lucrări**, o astfel de bază de date. Proiectul începe cu instalarea mediului de lucru și cu modelul entitate-asociere. Continuă cu interogări avansate pe serii de timp și cu programarea în baza de date. Se încheie cu performanța și securitatea.

### Rezultat

La final, baza de date de referință are 8 tabele, câteva mii de măsurători simulate, view-uri pentru aplicație, triggere care generează automat alarme și utilizatori cu drepturi minime. Structura ei este în diagrama de mai jos, pe care o construim în Lucrarea 2.

![Modelul entitate-asociere al exemplului cardiac](img/model-ea-cardiac.png)

## 0.4 Continuarea proiectului

Baza de date din acest proiect este gândită ca fundație pentru o aplicație. Aplicația are trei părți: un server care expune datele printr-un **API** (interfață prin care alte programe cer date), o interfață web pentru medic și un simulator de senzori care trimite valori în timp real. Aplicația poate folosi **direct** tabelele, view-urile, funcțiile și triggerele scrise aici. Continuarea este descrisă în îndrumarul separat „Aplicația web HealthMonitor”. O bază de date proiectată corect acum înseamnă mult mai puțină muncă atunci.

## 0.5 Tehnologiile folosite

| Componentă | Ce folosim | De ce |
|----|----|----|
| SGBD | PostgreSQL 18 | Gratuit, open source (cu codul sursă public), foarte răspândit în industrie. Are suport excelent pentru serii de timp și pentru instrumentele de dezvoltare a aplicațiilor (de exemplu, ORM-ul Prisma). |
| Rularea serverului | Docker Desktop + Docker Compose | Aceeași configurație pe orice calculator; serverul pornește și se oprește cu o singură comandă. |
| Client SQL | DBeaver Community (sau psql) | Editor SQL gratuit, care desenează automat diagramele E-A. |
| Versionare | Git + GitHub | Istoricul scripturilor; proiectul se predă printr-un repository. |
| Diagrame | draw.io / dbdiagram.io | Modelul entitate-asociere din lucrarea 2. |
| Documentul Word | pandoc | Îndrumarul în format Word se generează automat din lecțiile de aici. Studenții nu au nevoie de el. |

## 0.6 Organizarea proiectului

### Teorie

Un proiect de baze de date nu este o bază de date „făcută cu mouse-ul”. Este un set de **scripturi SQL**, adică fișiere text cu comenzi, care construiesc baza de la zero. Avantajele:

- scripturile se pot citi, compara și versiona cu Git;
- oricine poate reconstrui baza identic, pe alt calculator;
- o greșeală se corectează în script, apoi scriptul se rulează din nou.

### În proiect

Toate fișierele proiectului stau într-un singur folder, versionat cu Git. Scripturile SQL sunt numerotate. Ele trebuie să poată fi rulate **în ordine, pe o bază goală**, fără erori. Aceasta este condiția minimă pentru acceptarea proiectului.

```
HealthMonitor-DataBase-proiect/
├── docker-compose.yml        serverul PostgreSQL (lucrarea 1)
├── README.md                 descrierea proiectului, varianta, cum se rulează
├── data/                     fișiere CSV pentru import (lucrarea 5)
├── docs/                     lecțiile (acest text) și documentele proiectului:
│   ├── NN-<subiect>.md         lecția fiecărei etape
│   ├── cerinte.md              cerințele (lucrarea 2)
│   ├── model-ea.png            diagrama entitate-asociere (lucrarea 2)
│   └── schema-logica.md        tabele, chei, tipuri (lucrarea 3)
├── sql/
│   ├── 01_schema.sql         tabele și constrângeri (lucrarea 4)
│   ├── 02_seed.sql           date de referință (lucrarea 5)
│   ├── 03_generator.sql      măsurători simulate (lucrarea 6)
│   ├── 04_views.sql          view-uri (lucrarea 10)
│   ├── 05_plpgsql.sql        funcții, proceduri, triggere (lucrarea 12)
│   ├── 06_roles.sql          utilizatori și drepturi (lucrarea 13)
│   ├── 07_indexuri.sql       indexuri (lucrarea 13)
│   └── interogari/           câte un fișier pentru lucrările 7–11
├── tests/                    testele automate (vezi 0.9)
├── solutii/E3/               soluțiile temelor pe varianta de exemplu A + E3
├── scripts/                  generarea documentului Word
├── word/                     documentul Word generat
└── model/                    modelul Word al îndrumarului
```

### Rezultat

În repository, fiecare etapă adaugă fișierele lucrării ei. La `etapa-00` există doar scheletul: lecția de față, testele și generatorul Word. Folderele `sql/` și `data/` se umplu începând cu lucrările 4 și 5.

## 0.7 Variantele individuale

Toate lecțiile sunt construite pe un singur exemplu, profilul **cardiac** (A). Fiecare student primește însă de la cadrul didactic o **variantă proprie**, ca proiectele să fie diferite. Varianta este formată dintr-un **profil de pacient** (B–F) și o **extensie** (E1–E6). Profilul stabilește ce parametri se măsoară. Extensia adaugă o parte de model pe care o proiectezi singur, fără exemplu în îndrumar.

> [!NOTE]
> Exemplele din lecții se **adaptează** la varianta ta, nu se copiază.

### Profiluri de pacient

| Profil | Parametri măsurați (cod – unitate – interval normal orientativ) |
|----|----|
| A. Cardiac (exemplul din lecții, nu se alege) | HR – bpm – 60…100; BP_SYS – mmHg – 90…140; BP_DIA – mmHg – 60…90; SPO2 – % – 94…100; TEMP – °C – 36,1…37,5 |
| B. Diabet | GLU – mg/dL – 70…180; HR – bpm – 60…100; BP_SYS / BP_DIA; GREUTATE – kg – prag individual |
| C. Respirator (BPOC, astm) | SPO2 – % – 92…100; RR (frecvență respiratorie) – resp/min – 12…20; HR – bpm – 60…100; TEMP – °C – 36,1…37,5 |
| D. Post-operator | TEMP – °C – 36,1…37,8; HR – bpm – 60…100; RR – resp/min – 12…20; BP_SYS / BP_DIA; DURERE – scală 0…10 – 0…3 (introdusă manual din aplicația mobilă) |
| E. Sarcină cu risc | BP_SYS – mmHg – 90…140; BP_DIA – mmHg – 60…90; HR – bpm – 60…110; GLU – mg/dL – 70…140; TEMP – °C – 36,1…37,5 |
| F. Renal (dializă) | BP_SYS / BP_DIA; HR – bpm – 60…100; GREUTATE – kg – prag individual; TEMP – °C – 36,1…37,5 |

> [!WARNING]
> Valorile din tabel sunt **didactice și orientative**, alese pentru a genera date realiste în laborator. Ele nu reprezintă recomandări medicale.

### Extensii

| Extensie | Ce se adaugă la model |
|----|----|
| E1. Praguri personalizate | Tabela `praguri_pacient`: pentru anumiți pacienți medicul stabilește alte limite decât cele generale. Alarmele folosesc pragul personalizat, dacă există. |
| E2. Istoricul dispozitivelor | Un dispozitiv trece în timp de la un pacient la altul. Tabela `asignari_dispozitive` (`de_la`, `pana_la`); un dispozitiv nu poate fi asignat simultan la doi pacienți. |
| E3. Tratamente | Medicamente, tratamente prescrise (doză, frecvență, perioadă) și administrări. Interogări care compară valorile înainte și după începerea unui tratament. |
| E4. Mentenanța dispozitivelor | Calibrări și defecte. Măsurătorile făcute de un dispozitiv cu calibrarea expirată sunt marcate ca nesigure. |
| E5. Notificări și severitate | Niveluri de severitate pentru alarme (avertizare / critic), contactele de urgență ale pacientului și jurnalul notificărilor trimise. |
| E6. Programări | Programări la consultație cu status (programată, efectuată, anulată), durată și cabinet; nu se permit suprapuneri pentru același medic. |

## 0.8 Cum folosești acest repository

### Teorie

Un **repository** (prescurtat *repo*) este un folder al cărui istoric este păstrat de **Git**. Fiecare salvare din istoric se numește **commit**. Unui commit important i se poate pune o etichetă, numită **tag**. Pe GitHub, un tag poate avea o pagină de **release**, cu fișiere atașate.

### În proiect

Fiecare lucrare are un tag: `etapa-00` (introducerea), `etapa-01` … `etapa-14`. Un tag conține proiectul **exact în starea de la sfârșitul lucrării** respective. La fiecare etapă poți:

1. descărca codul: pagina **Releases** → `etapa-NN` → *Source code (zip)*;
2. citi lecția: `docs/NN-<subiect>.md` (direct pe GitHub) sau documentul Word atașat release-ului;
3. rula scripturile și testele etapei (secțiunea 0.9);
4. lucra singur la etapa următoare și compara apoi cu soluția.

Cu Git, aceleași lucruri arată așa:

```
git clone https://github.com/ieeia-cursuri/HealthMonitor-DataBase-proiect
cd HealthMonitor-DataBase-proiect
git switch -c incercarea-mea etapa-04     # pornesc de la sfarsitul lucrarii 4
git diff etapa-04 etapa-05                # ce s-a schimbat in lucrarea 5
```

> [!IMPORTANT]
> Proiectul **tău** (pe varianta ta) se face într-un repository separat, al tău. Acest repository este soluția de referință pe profilul cardiac: îl folosești ca exemplu, nu îl predai.

### Rezultat

`git tag` afișează toate etapele publicate. `git log --oneline` arată câte un commit pe etapă, cu titlul `Etapa N: <titlu>`.

## 0.9 Testele automate

### Teorie

Un **test automat** este un program care verifică singur dacă alt program face ce trebuie. Testul nu presupune că totul e bine: verifică efectiv și raportează **OK** sau **eșec**. La o bază de date verificăm, de exemplu, că un tabel există, că o constrângere refuză date greșite sau că o interogare dă rezultatul așteptat.

### În proiect

Testele sunt fișiere SQL în `tests/`. Fiecare test este un bloc `DO` cu condiții `ASSERT`. Dacă o condiție este falsă, blocul se oprește cu eroare. Primul test, [tests/general/00_server.sql](../tests/general/00_server.sql), verifică serverul:

```sql
DO $$
BEGIN
    ASSERT current_setting('server_version_num')::int >= 180000,
           'Este nevoie de PostgreSQL 18 sau mai nou';
    ASSERT current_database() = 'healthmonitor',
           'Baza de date trebuie sa se numeasca healthmonitor';
END $$;
```

Testele se rulează cu scriptul `tests/ruleaza.ps1` (Windows) sau `tests/ruleaza.sh` (Linux, macOS, Git Bash). Scriptul face următorii pași:

1. pornește un server PostgreSQL 18 **gol și separat**, containerul `hm-test`. Baza ta de lucru nu este atinsă;
2. rulează `sql/NN_*.sql` în ordine, **de două ori**, ca să verifice că scripturile pot fi rulate din nou;
3. rulează interogările din `sql/interogari/`;
4. rulează testele din `tests/general/` și `tests/referinta/`;
5. oprește și șterge serverul de test.

Testele sunt împărțite în două grupe:

- `tests/general/` verifică cerințele valabile pentru **orice** variantă: de exemplu, numărul minim de tabele sau faptul că toate constrângerile au nume. Le poți copia în proiectul tău.
- `tests/referinta/` verifică exact exemplul cardiac.

La fiecare tag `etapa-NN` trec toate testele etapelor 0…N.

### Rezultat

Ai nevoie de Docker, instalat în Lucrarea 1. După aceea rulezi testele din folderul proiectului:

```powershell
powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1
```

```
Pornesc serverul de test (hm-test)...
Scripturile din sql/ (rularea 1 din 2):
  (inca nu exista scripturi)
Scripturile din sql/ (rularea 2 din 2):
  (inca nu exista scripturi)
Testele din tests/general/:
  [OK]   tests/general/00_server.sql
TOATE TESTELE AU TRECUT.
```

La prima rulare, Docker descarcă imaginea `postgres:18` (aproximativ 150 MB), așa că durează mai mult.

## 0.10 Desfășurare și evaluare

- La începutul fiecărei lucrări se verifică livrabilul lucrării anterioare: un commit în repository-ul tău.
- Fiecare lucrare are o parte **ghidată**, în care parcurgi exemplul cardiac, și o **temă pe proiectul propriu**. Tema se continuă acasă dacă nu se termină în laborator.
- La predarea proiectului trebuie să poți răspunde la întrebările de la sfârșitul fiecărei lucrări. Răspunsurile sunt în lecție, ascunse sub „Răspunsuri”. Soluțiile model ale temelor sunt în [solutii/E3/](../solutii/E3/).

> [!WARNING]
> **Condiția de acceptare:** scripturile rulează în ordine, pe o bază goală, fără erori. Fără această condiție, proiectul nu se evaluează.

### Grila de evaluare

| Componentă | Lucrări | Pondere | Ce urmărim |
|----|----|----|----|
| Analiză și modelare | 2–3 | 15% | cerințe complete pentru variantă; diagramă E-A corectă; normalizare justificată; extensia proiectată coerent |
| Schema și constrângeri | 4 | 15% | tipuri de date potrivite; constrângeri cu sens fizic sau medical; ON DELETE justificat; teste de constrângeri |
| Date și generator | 5–6 | 10% | date de referință realiste; import CSV; generator adaptat, cu comportamentul suplimentar ales |
| Interogări | 7–11 | 30% | corectitudine; acoperirea tuturor cerințelor; folosirea potrivită a JOIN, agregărilor, CTE, funcțiilor fereastră; view-urile pentru aplicație |
| PL/pgSQL | 12 | 15% | triggere, funcții și proceduri corecte; tratarea erorilor; testele de succes și de eroare |
| Performanță și securitate | 13 | 5% | indexuri justificate prin măsurători; roluri cu drepturi minime; backup și restaurare |
| Prezentare | 14 | 10% | claritatea explicațiilor; răspunsurile la întrebări; istoricul Git |

## 0.11 Testează

Deocamdată nu ai Docker instalat, deci testele se rulează după Lucrarea 1. Dacă ai deja Docker:

```powershell
git clone https://github.com/ieeia-cursuri/HealthMonitor-DataBase-proiect
cd HealthMonitor-DataBase-proiect
git switch --detach etapa-00
powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1
```

## 0.12 Lucrează singur

> [!TIP]
> **Temă pe proiectul propriu**
>
> - Află de la cadrul didactic varianta ta: profilul (B–F) și extensia (E1–E6).
> - Notează pentru varianta ta parametrii măsurați, cu unitățile și intervalele normale, din tabelul de profiluri.
> - Citește descrierea extensiei tale și notează trei întrebări pe care le-ar pune medicul și la care baza ta de date trebuie să răspundă.
> - Fă-ți cont pe GitHub, dacă nu ai deja.

Pornind de la `etapa-00`, următorul pas este Lucrarea 1: instalezi Docker Desktop și pornești serverul PostgreSQL. Verifici cu testele din `etapa-01`.

## 0.13 Ce s-a schimbat

Este prima etapă, deci nu există o etapă anterioară cu care să compari. Lista fișierelor adăugate:

```
git show --stat etapa-00
```
