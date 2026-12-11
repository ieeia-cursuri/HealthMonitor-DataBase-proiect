# Introducere

## 0.1 Obiectivul etapei

Afli ce construim în acest proiect: baza de date a unui sistem de **monitorizare la distanță a pacienților**, numit **HealthMonitor DB**. Afli și cum este organizat proiectul și ce variantă primești. Înveți să folosești repository-ul de pe GitHub: cum alegi o etapă, cum o descarci, cum lucrezi pe o ramură proprie fără să-ți pierzi munca și cum îi rulezi testele.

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
├── tests/                    testele automate (vezi 0.10)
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
3. rula scripturile și testele etapei (secțiunea 0.10);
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

`git tag` afișează toate etapele publicate. `git log --oneline` arată câte un commit pe etapă, cu titlul `Etapa N: <titlu>`. Ce înseamnă comenzile de mai sus și cum îți salvezi munca afli în secțiunea următoare, 0.9.

## 0.9 Cum lucrezi cu etapele și cum îți salvezi munca

Dacă folosești Git pentru prima dată, citește această secțiune înainte de Lucrarea 1. Ea răspunde la trei întrebări: cum ajungi la codul unei etape, cum scrii cod propriu fără să-l pierzi și cum îți compari rezultatul cu soluția.

### Fără Git: citești, descarci, compari

Poți urma proiectul și fără să scrii nicio comandă Git:

- **Lecțiile** se citesc direct pe GitHub, în folderul `docs/` al repository-ului [ieeia-cursuri/HealthMonitor-DataBase-proiect](https://github.com/ieeia-cursuri/HealthMonitor-DataBase-proiect), sau pe site-ul proiectului, https://ieeia-cursuri.github.io/HealthMonitor-DataBase-proiect/.
- **Codul unei etape** se descarcă din pagina **Releases** a repository-ului: alegi etapa (de exemplu `etapa-05`), apoi **Source code (zip)**. În aceeași pagină găsești și documentul Word al îndrumarului, așa cum era la acea etapă.
- **Diferențele dintre două etape** se văd în browser. De exemplu, tot ce s-a schimbat de la lucrarea 4 la lucrarea 5: https://github.com/ieeia-cursuri/HealthMonitor-DataBase-proiect/compare/etapa-04...etapa-05. Schimbi numerele din adresă pentru alte etape.
- **Pentru rulare** ai nevoie de Docker Desktop: serverul PostgreSQL pornește cu `docker compose up -d` (din Lucrarea 1), iar testele cu scriptul din secțiunea 0.10. Scripturile SQL le scrii și le rulezi în DBeaver (sau în psql).

Când scrii cod propriu, Git devine util: îți păstrează fiecare variantă și îți arată exact prin ce diferă munca ta de soluție.

### Patru noțiuni: commit, tag, ramură, HEAD

#### Teorie

- **Commit** – o „fotografie” a tuturor fișierelor proiectului la un moment dat, cu un mesaj care spune ce s-a schimbat. Commit-urile se înșiră unul după altul și formează **istoricul**. Fiecare are un cod unic, de exemplu `24e653e`.
- **Tag** (etichetă) – un **semn de carte fix**, pus pe un commit. `etapa-05` arată mereu același commit: proiectul de la sfârșitul lucrării 5. Tag-urile proiectului nu se mută niciodată.
- **Ramură** (*branch*) – un **semn de carte care avansează**. Când faci un commit pe o ramură, ramura se mută singură pe commit-ul nou. Ramura principală se numește `main` și conține ultima versiune.
- **HEAD** – înseamnă **„tu ești aici”**: commit-ul ale cărui fișiere le vezi acum în folder. De obicei, HEAD arată spre o ramură și, prin ea, spre ultimul ei commit.

#### În proiect

Istoricul acestui repository, simplificat. Fiecare `o` este un commit:

```
  etapa-00   etapa-01   ...   etapa-04   etapa-05          etapa-14
     |          |                |          |                 |
     o----------o---- ... -------o----------o---- ... --------o  <- main  <- HEAD
```

Fiecare tag arată spre commit-ul de la sfârșitul unei lucrări. `main` arată spre ultimul commit. După `git clone`, HEAD arată spre `main`, deci în folder vezi ultima versiune a proiectului.

#### Rezultat

`git log --oneline --decorate` afișează istoricul, cu tag-urile și ramurile fiecărui commit. De exemplu, lucrările 4 și 5:

```
9e1a32e (tag: etapa-05) Etapa 5: Popularea bazei de date (DML)
24e653e (tag: etapa-04) Etapa 4: Crearea tabelelor și constrângeri (DDL)
```

### Starea „detached HEAD” și ramura proprie

#### Teorie

`git checkout etapa-04` mută HEAD pe commit-ul etichetat `etapa-04`, iar fișierele din folder devin cele de la sfârșitul lucrării 4. Un tag nu avansează, deci HEAD nu mai stă pe o ramură, ci direct pe un commit. Git numește această stare **detached HEAD** („HEAD desprins”):

```
  etapa-00   ...   etapa-04   etapa-05          etapa-14
     |                |          |                 |
     o---- ... -------o----------o---- ... --------o  <- main
                      ^
                     HEAD
```

Ca să privești codul unei etape sau să-i rulezi testele, starea aceasta e perfectă (de aceea secțiunea 0.12 folosește `git switch --detach etapa-00`). Problema apare dacă scrii cod și faci commit-uri în ea. Commit-urile noi (`A`, `B`) pornesc din `etapa-04`, dar **nicio ramură nu le ține minte**: doar HEAD arată spre ele.

```
                  etapa-04
                      |
     o---- ... -------o----------o---- ... --------o  <- main
                       \
                        A----B  <- HEAD  (nicio ramură nu le ține minte)
```

După `git switch main`, HEAD pleacă spre `main`, iar `A` și `B` rămân fără niciun nume. Nu le mai vezi în `git log`, iar Git le șterge singur după o vreme. Git te avertizează, dar avertismentul se trece ușor cu vederea.

#### În proiect

Soluția este să creezi o ramură proprie chiar de la început, într-un singur pas:

```powershell
git switch -c incercarea-mea etapa-04
```

`switch -c` (*create*) creează ramura `incercarea-mea` pe commit-ul `etapa-04` și te mută pe ea. Fișierele din folder sunt cele de la sfârșitul lucrării 4, ca după `checkout`, dar acum lucrezi pe o ramură. Fiecare commit nou o face să avanseze:

```
                  etapa-04
                      |
     o---- ... -------o----------o---- ... --------o  <- main
                       \
                        A----B  <- incercarea-mea  <- HEAD
```

> [!NOTE]
> **Regula de reținut**
>
> **Tag-ul e pentru privit, ramura e pentru lucrat.**

#### Rezultat

Mesajul afișat de `git checkout etapa-04` (Git 2.51), în care Git însuși recomandă `git switch -c`:

```
Note: switching to 'etapa-04'.

You are in 'detached HEAD' state. You can look around, make experimental
changes and commit them, and you can discard any commits you make in this
state without impacting any branches by switching back to a branch.

If you want to create a new branch to retain commits you create, you may
do so (now or later) by using -c with the switch command. Example:

  git switch -c <new-branch-name>
...
HEAD is now at 24e653e Etapa 4: Crearea tabelelor și constrângeri (DDL)
```

Avertismentul care apare dacă ai făcut totuși un commit în starea *detached HEAD* și pleci spre `main`:

```
Warning: you are leaving 1 commit behind, not connected to
any of your branches:

  db7d492 Incercarea mea

If you want to keep it by creating a new branch, this may be a good time
to do so with:

 git branch <new-branch-name> db7d492
```

Dacă vezi acest mesaj, munca nu e încă pierdută: rulează imediat comanda propusă, cu un nume de ramură (`git branch salvare db7d492`, cu codul din mesajul tău). Iar cu ramura creată de la început:

```
PS> git switch -c incercarea-mea etapa-04
Switched to a new branch 'incercarea-mea'
```

### Cum îți salvezi munca: trei niveluri

#### Teorie

Munca ta poate fi salvată în trei locuri, fiecare mai sigur decât cel dinainte:

| Nivel | Ce faci | Unde ajunge munca | Te apără de |
|---|---|---|---|
| 1. Fișierul | **Ctrl+S** în editor sau în DBeaver | pe disc | închiderea editorului |
| 2. Istoricul local | `git add` + `git commit` | în istoricul Git din folderul proiectului | o modificare greșită: te întorci la orice commit |
| 3. Copia online | `git push` | pe GitHub (sau GitLab), în contul tău | pierderea sau schimbarea calculatorului |

În acest proiect lucrezi în **două** repository-uri: acesta, al exemplului cardiac, pe care îl parcurgi și îl compari pe ramura `incercarea-mea`, și **repository-ul proiectului tău** (pe varianta ta), creat în Lucrarea 1. Ce predai este al doilea.

#### În proiect

**Nivelul 2: commit-ul.** Trei comenzi, pe ramura ta (sau în repository-ul proiectului tău):

```powershell
git status
git add .
git commit -m "Lucrarea 5: datele de referinta"
```

- `git status` arată ce s-a schimbat de la ultimul commit: fișierele modificate și fișierele noi (*untracked*, pe care Git nu le urmărește încă).
- `git add .` pregătește toate schimbările din folderul curent (punctul) pentru commit.
- `git commit -m "..."` face „fotografia”, cu un mesaj scurt despre ce ai lucrat.

> [!NOTE]
> **Sfat**
>
> Fă commit-uri dese, ca niște puncte de salvare dintr-un joc. De fiecare dată când ceva merge (un script rulează fără erori, un test trece), fă un commit. Dacă după aceea strici ceva, te întorci la ultimul punct bun.

**Nivelul 3: copia online a proiectului tău.** În Lucrarea 1 creezi pe GitHub (sau GitLab) un repository privat pentru proiect și faci primul commit pe calculator. Le legi o singură dată, cu comenzile pe care ți le arată chiar pagina repository-ului gol (`numele-tau` este numele contului tău, iar `healthmonitor-db` numele ales pentru repository):

```powershell
git remote add origin https://github.com/numele-tau/healthmonitor-db.git
git branch -M main
git push -u origin main
```

`git remote add` ține minte adresa repository-ului online sub numele `origin`. `git branch -M main` dă ramurii numele `main` (unele versiuni de Git o numesc `master`). `-u` (*upstream*) ține minte legătura dintre ramura `main` și copia ei online; după aceea, un simplu `git push` e suficient. La primul push, Git îți cere să te autentifici, într-o fereastră a browserului.

**Rutina zilnică**, după ce ai lucrat la proiect:

```powershell
git add .
git commit -m "ce am lucrat azi"
git push
```

Commit-urile trimise așa sunt livrabilele verificate la începutul fiecărei lucrări (secțiunea 0.11).

**Încercările pe exemplul cardiac.** Repository-ul de referință este complet: toate lucrările sunt deja publicate. După `git clone` ai pe calculator tot: istoricul, toate etapele și toate tag-urile, deci poți lucra pe ramura `incercarea-mea` fără nicio legătură cu GitHub. Dacă vrei totuși o copie de siguranță online și pentru ea, îți faci încă un repository propriu, gol (public sau privat; privat înseamnă că încercările tale nu sunt vizibile pentru alții): pe GitHub, **New repository** → un nume, de exemplu `healthmonitor-exemplu` → **Public** sau **Private** → **nu** bifa *Add a README* → **Create repository**. Apoi, în folderul clonat:

```powershell
git remote set-url origin https://github.com/numele-tau/healthmonitor-exemplu.git
git push -u origin --all
git push origin --tags
```

- `git remote set-url origin ...` schimbă adresa lui `origin` (adresa de la care ai clonat): până acum era repository-ul de referință, de acum este repository-ul tău.
- `git push -u origin --all` trimite toate ramurile (`main` și `incercarea-mea`); `-u` ține minte legătura fiecăreia cu copia ei online, apoi ajunge `git push`.
- `git push origin --tags` trimite tag-urile, adică etapele (`etapa-00` … `etapa-14`), ca să le ai și online, pentru comparații.

La primul push, Git îți cere să te autentifici pe GitHub, într-o fereastră a browserului.

> [!NOTE]
> **Observație: copia online este doar o copie de siguranță**
>
> Pentru exemplul cardiac, pasul online nu e obligatoriu: după `git clone`, totul există deja pe calculatorul tău. Ce predai este doar repository-ul proiectului tău.

#### Rezultat

`git status` pe ramura `incercarea-mea`, după ce ai scris `sql/02_seed.sql` (lucrarea 5):

```
On branch incercarea-mea
Untracked files:
  (use "git add <file>..." to include in what will be committed)
	sql/02_seed.sql

nothing added to commit but untracked files present (use "git add" to track)
```

Commit-ul:

```
[incercarea-mea fe5f36f] Lucrarea 5: datele de referinta
 1 file changed, 73 insertions(+)
 create mode 100644 sql/02_seed.sql
```

La primul `git push -u origin main`, ultimul rând confirmă legătura: `branch 'main' set up to track 'origin/main'.`

Pentru copia exemplului cardiac, `git push -u origin --all` confirmă legătura pentru fiecare ramură, iar `git push origin --tags` trimite cele 15 etape:

```
branch 'incercarea-mea' set up to track 'origin/incercarea-mea'.
branch 'main' set up to track 'origin/main'.
 * [new branch]      incercarea-mea -> incercarea-mea
 * [new branch]      main -> main
```

```
 * [new tag]         etapa-00 -> etapa-00
 * [new tag]         etapa-01 -> etapa-01
...
 * [new tag]         etapa-14 -> etapa-14
```

> [!NOTE]
> **Dacă profesorul publică o corectură**
>
> Cât timp `origin` este încă repository-ul de referință (nu ai rulat `git remote set-url`), corectura vine cu `git switch main`, apoi `git pull`. După `set-url`, copia ta nu mai este legată de repository-ul de referință. Adaugi o dată adresa lui, cu numele `curs`, și aduci noutățile:
>
> ```powershell
> git remote add curs https://github.com/ieeia-cursuri/HealthMonitor-DataBase-proiect.git
> git fetch curs --tags
> ```
>
> Corecturile ajung în `curs/main`: le vezi cu `git log --oneline main..curs/main`, iar `git switch main`, apoi `git merge curs/main` le aduc în ramura ta `main`.

### Compară-te cu soluția

#### În proiect

Fiecare lucrare are două soluții:

- partea **ghidată** (exemplul cardiac) este tag-ul lucrării: soluția lucrării 5 este `etapa-05`;
- **tema pe proiectul propriu** are o soluție model pe varianta de exemplu A + E3, în [solutii/E3/](../solutii/E3/) (de exemplu `solutii/E3/05-popularea-bazei.md`). Varianta ta e alta, deci o citești ca exemplu, nu o compari linie cu linie.

Ai pornit de la `etapa-04` și ai refăcut singur partea ghidată a lucrării 5, pe ramura `incercarea-mea`:

```powershell
git diff etapa-05
git diff --stat etapa-05 -- sql data
```

- `git diff etapa-05` arată, rând cu rând, prin ce diferă fișierele tale de soluția lucrării 5. Rândurile cu `-` sunt în soluție și lipsesc la tine; rândurile cu `+` sunt la tine și nu sunt în soluție. Ieșirea lungă se parcurge cu săgețile; ieși cu tasta `q`.
- Diferă și lecțiile, testele și documentul Word, pentru că ele vin odată cu etapa. Ca să vezi doar scripturile și datele, pui după `--` folderele care te interesează. `--stat` afișează doar lista fișierelor și numărul de rânduri diferite.

Pentru proiectul tău (alt repository, cu alt istoric), comparația cu Git nu are sens; acolo te verifici cu testele `tests/general/`, valabile pentru orice variantă (secțiunea 0.10).

Ca să te muți între versiuni, schimbi ramura:

```powershell
git switch main
git switch incercarea-mea
```

`git switch main` aduce în folder ultima versiune a proiectului de referință, iar `git switch incercarea-mea` te întoarce la munca ta. Fă întâi commit: dacă ai modificări nesalvate în Git într-un fișier care diferă între ramuri, schimbarea se oprește cu eroarea `Your local changes to the following files would be overwritten by checkout`.

#### Rezultat

`git diff --stat etapa-05 -- sql data`, după ce ai scris `sql/02_seed.sql`, dar nu și fișierul de import:

```
 data/.gitkeep     | 0
 data/pacienti.csv | 6 ------
 2 files changed, 6 deletions(-)
```

`sql/02_seed.sql` nu apare în listă: este identic cu soluția. Mai ai de pregătit fișierul CSV `data/pacienti.csv`.

### Varianta fără linie de comandă

Aceiași pași se pot face și cu butoane:

- **GitHub Desktop** (https://desktop.github.com): *Clone repository*, *Current branch → New branch*, *Commit to incercarea-mea*. Pentru copia online a exemplului, schimbi adresa lui `origin` din *Repository → Repository settings → Remote*, apoi *Push origin*. Pentru proiectul tău: *Add an Existing Repository* (folderul din Lucrarea 1), apoi *Publish repository*, cu opțiunea *Keep this code private*.
- **Panoul Source Control din VS Code** (iconița cu ramificații din bara din stânga): lista fișierelor modificate, butonul **+** (echivalentul lui `git add`), câmpul pentru mesaj și butonul **Commit**, apoi **Sync Changes** (trimite commit-urile noi, ca `git push`). Pentru o ramură nouă, încă netrimisă, butonul se numește **Publish Branch**. Numele ramurii apare în colțul din stânga jos; un clic pe el te lasă să creezi o ramură sau să schimbi ramura.

> [!NOTE]
> **Observație: unde rulezi comenzile git**
>
> Pe Windows, comenzile `git` din această secțiune merg la fel în PowerShell și în **Git Bash**, terminalul instalat odată cu Git (clic dreapta în folder → *Open Git Bash here*). În Git Bash, testele se rulează cu `bash tests/ruleaza.sh`.

## 0.10 Testele automate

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

## 0.11 Desfășurare și evaluare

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

## 0.12 Testează

Deocamdată nu ai Docker instalat, deci testele se rulează după Lucrarea 1. Dacă ai deja Docker:

```powershell
git clone https://github.com/ieeia-cursuri/HealthMonitor-DataBase-proiect
cd HealthMonitor-DataBase-proiect
git switch --detach etapa-00
powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1
```

## 0.13 Lucrează singur

> [!TIP]
> **Temă pe proiectul propriu**
>
> - Află de la cadrul didactic varianta ta: profilul (B–F) și extensia (E1–E6).
> - Notează pentru varianta ta parametrii măsurați, cu unitățile și intervalele normale, din tabelul de profiluri.
> - Citește descrierea extensiei tale și notează trei întrebări pe care le-ar pune medicul și la care baza ta de date trebuie să răspundă.
> - Fă-ți cont pe GitHub, dacă nu ai deja.

Pornind de la `etapa-00`, următorul pas este Lucrarea 1: instalezi Docker Desktop și pornești serverul PostgreSQL. Verifici cu testele din `etapa-01`.

## 0.14 Ce s-a schimbat

Este prima etapă, deci nu există o etapă anterioară cu care să compari. Lista fișierelor adăugate:

```
git show --stat etapa-00
```
