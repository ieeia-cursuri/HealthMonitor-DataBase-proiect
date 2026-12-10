# Lucrarea 1 – Mediul de lucru

## 1.1 Obiectivul etapei

Instalezi și verifici tot ce îți trebuie pentru proiect. Mai întâi serverul PostgreSQL 18, rulat într-un container **Docker**. Apoi un client SQL (DBeaver), editorul de text și Git. La final, serverul pornește cu o singură comandă din fișierul `docker-compose.yml` al proiectului, iar repository-ul tău are primul commit.

> [!NOTE]
> Lucrarea este scrisă astfel încât mediul de lucru să poată fi instalat doar pe baza ei, pe orice calculator cu Windows 10 sau 11. Parcurge secțiunile în ordine și bifează la final lista de verificare din secțiunea 1.13. Pe calculatoarele din laborator, o parte din programe pot fi deja instalate.

## 1.2 Ce trebuie să știi dinainte

- Scenariul proiectului și organizarea folderului: [Introducere](00-introducere.md), secțiunile 0.3 și 0.6.
- Cum folosești etapele și testele din acest repository: [Introducere](00-introducere.md), secțiunile 0.8 și 0.9.

## 1.3 Serverul și clientul

### Teorie

O bază de date nu este un fișier pe care îl deschizi cu un program, ca un document Word. Ea este administrată de un **SGBD** (sistem de gestiune a bazelor de date). SGBD-ul este un program **server**: rulează permanent în fundal și ascultă pe un **port** de rețea, adică un număr prin care programele îl găsesc pe calculator (PostgreSQL folosește 5432). Serverul execută comenzile SQL primite de la programele **client**. Clientul poate fi un editor SQL cu interfață grafică, linia de comandă sau, mai târziu, o aplicație scrisă de tine.

De ce un server separat și nu o bibliotecă în aplicație? La aceleași date lucrează simultan mai multe programe: aplicația web, scripturile de import, administratorul din DBeaver. Un server unic le coordonează accesul și le aplică tuturor aceleași reguli.

### În proiect

| Componentă | Rol | Ce folosim | Secțiunea |
|----|----|----|----|
| Server de baze de date | stochează datele și execută comenzile SQL | PostgreSQL 18, în Docker (recomandat) sau instalat direct în Windows | 1.4–1.9 |
| Docker Desktop | rulează serverul PostgreSQL într-un container izolat | Docker Desktop pentru Windows, cu WSL 2 | 1.5–1.7 |
| Client SQL | scrierea și rularea comenzilor SQL, vizualizarea datelor | DBeaver Community; alternative: psql, pgAdmin, VS Code | 1.10 |
| Editor de text | fișierele `.sql`, `.yml`, `.md` ale proiectului | Visual Studio Code | 1.11 |
| Versionare | istoricul fișierelor proiectului, predarea lui | Git + un cont GitHub (sau GitLab) | 1.11 |

Pe Windows 10 și 11, toate programele se pot instala și din linia de comandă, cu **winget**, managerul de pachete inclus în Windows. Comenzile se rulează într-un terminal PowerShell. Instalarea din browser, descrisă pas cu pas în secțiunile următoare, duce la același rezultat.

```powershell
winget install -e --id Docker.DockerDesktop
winget install -e --id DBeaver.DBeaver.Community
winget install -e --id Git.Git
winget install -e --id Microsoft.VisualStudioCode
```

### Rezultat

După instalare, fiecare program răspunde la comanda lui de versiune, de exemplu `docker version`, `git --version` sau `code --version`. Secțiunea 1.13 le adună într-o listă de verificare.

## 1.4 Variante de instalare a serverului PostgreSQL

| Variantă | Avantaje | Dezavantaje | Când o alegi |
|----|----|----|----|
| A. Container Docker (recomandată) | aceeași configurație pe orice calculator; serverul se pornește, se oprește și se reface de la zero cu o comandă; nu „murdărește” sistemul; aceeași tehnică se folosește în industrie | cere Docker Desktop (virtualizare, WSL 2, drepturi de administrator la instalare); ocupă mai multă memorie | calculatorul propriu, cu Windows 10/11 și cel puțin 8 GB RAM |
| B. Instalare directă în Windows | instalare clasică, cu un asistent grafic; consum mic de memorie; pornește automat cu Windows | configurația diferă de la un calculator la altul; dezinstalarea completă este mai greoaie; versiunea se schimbă mai greu | calculatoare fără virtualizare sau fără Docker; calculatoare vechi |
| C. Linux sau macOS | PostgreSQL se instalează nativ, din managerul de pachete; Docker funcționează la fel | – | dacă lucrezi pe Linux sau macOS (secțiunea 1.7) |
| D. Serviciu în cloud | nimic de instalat; baza este accesibilă de oriunde | cont și conexiune la internet; limite la planurile gratuite; datele nu sunt pe calculatorul tău | doar ca soluție de rezervă, cu acordul cadrului didactic |

Lecțiile folosesc varianta A. Toate comenzile SQL sunt identice în toate variantele. Diferă doar felul în care pornești serverul și te conectezi la el. Pentru varianta B, secțiunea 1.9 dă echivalentul comenzilor Docker.

## 1.5 Docker: imagine, container, volum

### Teorie

**Problema.** Instalarea unui server direct pe calculator depinde de multe lucruri: versiunea sistemului de operare, programele deja instalate, setările regionale, alte versiuni ale aceluiași program. De aici vine celebra replică „la mine merge”: același program se comportă diferit pe calculatoare diferite. **Docker** rezolvă problema împachetând programul împreună cu tot ce îi trebuie (biblioteci, configurație) într-o unitate standard, numită **container**. Un container rulează la fel pe orice calculator cu Docker.

**Container și mașină virtuală.** O **mașină virtuală** emulează un calculator complet, cu propriul sistem de operare: pornește în zeci de secunde și ocupă gigaocteți. Un **container** folosește nucleul sistemului de operare gazdă și izolează doar procesul (sistemul de fișiere, rețeaua, resursele): pornește într-o secundă și ocupă doar cât programul. Imaginile folosite, inclusiv PostgreSQL, sunt imagini Linux. De aceea, pe Windows, Docker Desktop rulează containerele într-o mașină virtuală Linux foarte ușoară, gestionată de **WSL 2** (Windows Subsystem for Linux).

| Noțiune | Ce este | În proiectul nostru |
|----|----|----|
| Imagine (*image*) | șablonul unui container: programul și tot ce îi trebuie, doar pentru citire; are un nume și o versiune (*tag*) | `postgres:18`, imaginea oficială PostgreSQL, versiunea 18 |
| Registru (*registry*) | depozitul public din care se descarcă imaginile | Docker Hub (hub.docker.com) |
| Container | o instanță în execuție a unei imagini, cu propriul proces, sistem de fișiere și rețea | `hm-db`, serverul nostru PostgreSQL |
| Volum (*volume*) | spațiu de stocare persistent, gestionat de Docker și montat în container | `hm-data`, fișierele bazei de date |
| Port publicat | legătura dintre un port al calculatorului și un port al containerului | `5432:5432`: DBeaver se conectează la `localhost:5432` |
| Montare de folder (*bind mount*) | un folder al calculatorului, vizibil în container | `./data` → `/data`, fișierele CSV pentru import |

O analogie cu programarea orientată pe obiecte: imaginea este **clasa**, containerul este **obiectul** (o instanță), iar volumul este fișierul în care obiectul își salvează datele. Din aceeași imagine se pot crea oricâte containere.

### În proiect

![Mediul de lucru: DBeaver se conectează la serverul PostgreSQL care rulează în containerul hm-db](img/arhitectura-docker.png)

*Figura 1. Mediul de lucru: DBeaver se conectează la serverul PostgreSQL care rulează în containerul `hm-db`.*

Pe calculatorul tău rulează Docker Desktop. În el, imaginea `postgres:18` creează containerul `hm-db`. Containerul își ține datele în volumul `hm-data` și publică portul 5432, iar clienții SQL se conectează la acest port.

### Rezultat

După ce pornești serverul (secțiunea 1.8), `docker ps` arată containerul în execuție, creat din imaginea `postgres:18`:

```
NAMES     IMAGE         STATUS
hm-db     postgres:18   Up 1 second
```

## 1.6 Dockerfile și docker-compose.yml

### Teorie

Un **Dockerfile** este rețeta după care se construiește o imagine **nouă**, pornind de la una existentă. Fiecare linie este o instrucțiune: `FROM` (imaginea de bază), `COPY` (copiază fișiere în imagine), `ENV` (variabile de mediu), `RUN` (execută o comandă la construcție), `CMD` (comanda de pornire). Exemplul următor este o imagine PostgreSQL care conține deja scripturile proiectului și le rulează automat la prima pornire:

```dockerfile
# Imaginea noastra porneste de la imaginea oficiala PostgreSQL 18
FROM postgres:18
# Scripturile din folderul sql/ ruleaza automat la prima pornire (pe o baza goala)
COPY sql/ /docker-entrypoint-initdb.d/
# Fusul orar implicit al serverului
ENV TZ=Europe/Bucharest
```

Într-un Dockerfile, comentariile se scriu doar pe linii separate, care încep cu `#`. Un `#` scris după o instrucțiune ar fi considerat parte din ea.

```powershell
# construieste imaginea healthmonitor-db din Dockerfile-ul din folderul curent
docker build -t healthmonitor-db .
# porneste un container din noua imagine
docker run -d --name hm-proba -e POSTGRES_PASSWORD=postgres healthmonitor-db
```

Comanda `docker run` are deja multe opțiuni și ar trebui tastată identic de fiecare dată. **Docker Compose** descrie containerele într-un fișier text, `docker-compose.yml`, scris în formatul **YAML** (un format de configurare bazat pe indentare). Fișierul se păstrează în proiect, alături de cod, și spune ce imagine se folosește, ce variabile de mediu, ce porturi și ce volume. Toată configurația pornește cu o singură comandă, `docker compose up`, și este identică pe calculatorul fiecărui student. Un fișier compose poate descrie mai multe servicii, de exemplu o bază de date și o aplicație, care pornesc împreună și comunică între ele.

|  | Dockerfile | docker-compose.yml |
|----|----|----|
| Ce descrie | cum se **construiește** o imagine | cum se **rulează** unul sau mai multe containere |
| Comanda | `docker build` | `docker compose up`, `down`, `logs` … |
| Conținut tipic | `FROM`, `COPY`, `RUN`, `CMD` | servicii, imagini, porturi, volume, variabile de mediu |
| În proiectul nostru | nu este necesar | `docker-compose.yml`: serverul PostgreSQL |

### În proiect

Proiectul **nu are nevoie** de un Dockerfile propriu, pentru că imaginea oficială `postgres:18` este suficientă. Un Dockerfile devine necesar când împachetezi o aplicație proprie, de exemplu un server web scris de tine. Fișierul [docker-compose.yml](../docker-compose.yml) din rădăcina proiectului este:

```yaml
# Serverul PostgreSQL al proiectului (Lucrarea 1).
# Pornire: docker compose up -d     Oprire: docker compose stop
services:
  db:
    image: postgres:18
    container_name: hm-db
    restart: unless-stopped
    environment:
      POSTGRES_DB: healthmonitor
      POSTGRES_USER: postgres
      POSTGRES_PASSWORD: postgres
    command: ["postgres", "-c", "timezone=Europe/Bucharest"]
    ports:
      - "5432:5432"
    volumes:
      - hm-data:/var/lib/postgresql   # datele bazei (persista intre reporniri)
      - ./data:/data:ro               # fisiere CSV pentru import

volumes:
  hm-data:
```

| Linie | Semnificație |
|----|----|
| `services:` `db:` | un singur serviciu, numit `db` |
| `image: postgres:18` | imaginea oficială PostgreSQL, versiunea 18, descărcată automat la prima pornire |
| `container_name: hm-db` | numele containerului, folosit în comenzi (`docker exec hm-db …`) |
| `restart: unless-stopped` | containerul repornește automat odată cu Docker Desktop, dacă nu a fost oprit manual |
| `environment:` | variabile citite de imaginea PostgreSQL la **prima** pornire: numele bazei, utilizatorul și parola administratorului |
| `command: … timezone=Europe/Bucharest` | pornește serverul cu fusul orar al României |
| `ports: "5432:5432"` | portul 5432 al calculatorului → portul 5432 al containerului (`port_calculator:port_container`) |
| `hm-data:/var/lib/postgresql` | fișierele bazei de date se păstrează în volumul `hm-data` |
| `./data:/data:ro` | folderul `data` al proiectului apare în container ca `/data`, doar pentru citire (*read-only*, fișierele CSV) |

> [!WARNING]
> Indentarea contează în YAML: se folosesc **spații**, nu tab-uri, câte două pentru fiecare nivel. O indentare greșită produce erori de tipul `yaml: line 5: did not find expected key`.

> [!NOTE]
> Parola `postgres` este acceptabilă doar pentru serverul de laborator de pe propriul calculator, care nu este accesibil din exterior. În Lucrarea 13 aplicația primește un utilizator separat, cu drepturi minime.

### Rezultat

`docker compose config -q` verifică fișierul fără să pornească nimic. Dacă fișierul este corect, comanda nu afișează nimic. Rulatorul de teste face aceeași verificare:

```
Fisierul docker-compose.yml:
  [OK]   docker-compose.yml este valid
```

## 1.7 Instalarea Docker Desktop pe Windows

### Cerințe

- Windows 11, sau Windows 10 pe 64 de biți, actualizat (versiunea 22H2 sau mai nouă);
- cel puțin 8 GB de memorie RAM (merge și cu 4 GB, dar încet) și circa 10 GB liberi pe disc;
- **virtualizarea hardware activată** în BIOS/UEFI (Intel VT-x sau AMD-V/SVM);
- drepturi de **administrator** pe calculator, pentru instalare;
- conexiune la internet, pentru descărcarea programului și a imaginilor.

### Pasul 1: verificarea virtualizării

Deschide **Task Manager** (Ctrl+Shift+Esc) → tab-ul **Performance / Performanță** → **CPU**. În dreapta jos trebuie să scrie **Virtualization: Enabled** (Virtualizare: Activat).

Dacă scrie *Disabled*, virtualizarea trebuie activată din BIOS/UEFI:

1. Repornește calculatorul și apasă repetat tasta de acces (de obicei F2, Del, F10 sau Esc, în funcție de producător).
2. Caută opțiunea **Intel Virtualization Technology** (Intel VT-x) sau **SVM Mode** (la procesoarele AMD). De obicei este în meniurile *Advanced*, *CPU Configuration* sau *Security*.
3. Setează opțiunea pe **Enabled**, apoi salvează și ieși (F10).

Pe laptopuri, opțiunea poate avea alt nume. Caută denumirea exactă în manualul modelului.

### Pasul 2: instalarea WSL 2

Deschide **PowerShell ca administrator** (Start → tastează „PowerShell” → click dreapta → *Run as administrator*) și rulează:

```powershell
wsl --install --no-distribution   # instaleaza doar WSL 2, fara Ubuntu
# reporneste calculatorul, apoi verifica:
wsl --status                      # "Default Version: 2"
wsl --update                      # aduce WSL la ultima versiune
```

Dacă WSL era deja instalat, `wsl --install` afișează doar un mesaj de informare.

> [!WARNING]
> Fără opțiunea `--no-distribution`, comanda `wsl --install` instalează automat Ubuntu dacă pe calculator nu există nicio distribuție Linux proprie, chiar dacă WSL era deja instalat. Dacă Ubuntu a fost instalat din greșeală și nu îl folosești, îl poți elimina cu `wsl --unregister Ubuntu`. Comanda șterge definitiv distribuția și fișierele din ea. **Nu** o rula pentru distribuția `docker-desktop`: aceasta aparține Docker Desktop și conține toate imaginile, containerele și volumele.

### Pasul 3: instalarea Docker Desktop

1. Deschide pagina **https://www.docker.com/products/docker-desktop/** și descarcă **Docker Desktop for Windows – AMD64**. Varianta AMD64 este pentru procesoarele Intel și AMD obișnuite; ARM64 este doar pentru laptopurile cu procesor Snapdragon. Alternativ, în PowerShell: `winget install -e --id Docker.DockerDesktop`.
2. Rulează fișierul descărcat, `Docker Desktop Installer.exe`, și acceptă cererea de drepturi de administrator.
3. În fereastra de configurare, lasă bifată opțiunea **Use WSL 2 instead of Hyper-V (recommended)**. Scurtătura de pe desktop e la alegere.
4. Așteaptă finalizarea instalării (câteva minute) și apasă **Close and log out** sau **Close and restart**, după caz.

### Pasul 4: prima pornire

1. Pornește **Docker Desktop** din meniul Start.
2. Acceptă termenii de utilizare (*Docker Subscription Service Agreement*). Docker Desktop este gratuit pentru uz personal, educațional și pentru firmele mici.
3. Autentificarea cu un cont Docker este opțională: o poți sări (*Skip* / *Continue without signing in*). La fel și chestionarul de la prima pornire.
4. Așteaptă până când indicatorul din colțul din stânga jos al ferestrei arată **Engine running** (motorul Docker rulează).

### Pasul 5: verificarea

Deschide un terminal obișnuit (PowerShell, fără drepturi de administrator) și rulează:

```powershell
docker version               # trebuie sa apara doua sectiuni: Client si Server
docker run --rm hello-world  # descarca o imagine de test si o ruleaza
```

Dacă ultima comandă afișează mesajul **Hello from Docker!**, instalarea este completă. Dacă primești `'docker' is not recognized`, închide și redeschide terminalul. Variabila `PATH` se actualizează doar în terminalele noi.

Setări utile (iconița Docker din bara de sistem → *Settings*):

- *General → Start Docker Desktop when you sign in to your computer*: debifează dacă nu vrei ca Docker să pornească automat la fiecare deschidere a calculatorului. Atunci îl pornești manual, înainte de lucru.
- Memoria maximă folosită de WSL 2 se poate limita cu un fișier text, `.wslconfig`, creat în folderul utilizatorului (`C:\Users\<nume>\.wslconfig`). După ce îl creezi, rulează `wsl --shutdown`.

```ini
[wsl2]
memory=4GB
```

### Probleme frecvente la instalare

| Mesaj / simptom | Cauză și rezolvare |
|----|----|
| *Virtualization support not detected* / *Hardware assisted virtualization … must be enabled* | Virtualizarea este dezactivată în BIOS/UEFI (pasul 1). |
| *WSL 2 installation is incomplete* / *WSL needs updating* | Rulează `wsl --update` în PowerShell ca administrator și repornește Docker Desktop. |
| Docker Desktop rămâne la *Starting the Docker Engine…* | Repornește calculatorul. Dacă problema persistă: *Troubleshoot* (iconița cu gândac) → *Restart*, apoi *Clean / Purge data*. |
| Nu ai drepturi de administrator (calculator de laborator) | Docker Desktop nu poate fi instalat. Cere instalarea administratorului de sistem sau folosește varianta B (secțiunea 1.9). |
| Calculatorul devine foarte lent | WSL 2 folosește prea multă memorie: limitează-o cu `.wslconfig` și oprește Docker Desktop când nu lucrezi. |
| Conflict cu alte programe de virtualizare | Versiunile vechi de VirtualBox sau VMware nu pot rula simultan cu WSL 2. Actualizează-le la o versiune recentă. |

**Linux:** instalezi Docker Engine din managerul de pachete al distribuției (pe Ubuntu: `sudo apt install docker.io docker-compose-v2`). Apoi adaugi utilizatorul în grupul `docker` (`sudo usermod -aG docker $USER`) și te deloghezi. **macOS:** instalezi Docker Desktop for Mac (varianta Apple silicon sau Intel) de pe aceeași pagină. Alternative gratuite la Docker Desktop, compatibile cu fișierele `docker-compose.yml`: **Podman Desktop** și **Rancher Desktop**.

## 1.8 Pornirea serverului PostgreSQL

### Teorie

Docker Compose citește `docker-compose.yml` din folderul curent. La prima pornire, imaginea `postgres:18` creează baza `healthmonitor` și utilizatorul `postgres`, cu parola din variabilele de mediu. La pornirile următoare, datele vin din volum, iar variabilele de mediu nu mai sunt citite.

| Comandă | Efect | Datele |
|----|----|----|
| `docker compose up -d` | creează (dacă e nevoie) și pornește containerul, în fundal (`-d`, *detached*) | păstrate |
| `docker compose stop` / `start` | oprește / pornește containerul existent | păstrate |
| `docker compose down` | șterge containerul (și rețeaua) | păstrate în volum |
| `docker compose down -v` | șterge containerul **și volumul** | **pierdute**: baza se reface de la zero |
| `docker compose logs -f db` | mesajele serverului, urmărite continuu (Ctrl+C pentru ieșire) | – |
| `docker exec -it hm-db psql …` | rulează clientul psql în container | – |
| `docker exec -i hm-db psql … < fisier.sql` | rulează un script SQL din proiect | – |

### În proiect

**Pasul 1.** Fișierul `docker-compose.yml` există deja în proiect (secțiunea 1.6). În proiectul tău, creezi folderul proiectului, de exemplu `D:\Proiecte\Ionescu\healthmonitor-db`, cu subfolderele din secțiunea 0.6, și copiezi fișierul în el.

**Pasul 2.** Deschide un terminal **în folderul proiectului** și pornește serverul. În Explorer: click dreapta pe folder → *Open in Terminal*. În VS Code: *Terminal → New Terminal*.

```powershell
docker compose up -d     # descarca imaginea (prima data) si porneste containerul in fundal
docker ps                # hm-db trebuie sa apara cu STATUS "Up"
docker compose logs db   # cauta "database system is ready to accept connections"
```

**Pasul 3.** Conectează-te din linia de comandă, cu clientul **psql**, care există în container:

```powershell
docker exec -it hm-db psql -U postgres -d healthmonitor
```

```
healthmonitor=# SELECT version();
healthmonitor=# SHOW timezone;      -- trebuie sa fie Europe/Bucharest
healthmonitor=# \l                  -- lista bazelor de date
healthmonitor=# \dt                 -- lista tabelelor (deocamdata goala)
healthmonitor=# \q                  -- iesire
```

### Rezultat

```
                                                      version
--------------------------------------------------------------------------------------------------------------------
 PostgreSQL 18.7 (Debian 18.7-1.pgdg13+2) on x86_64-pc-linux-gnu, compiled by gcc (Debian 14.2.0-19) 14.2.0, 64-bit
(1 row)

     TimeZone
------------------
 Europe/Bucharest
(1 row)
```

Ultima linie din `docker compose logs db` este `database system is ready to accept connections`. Cifrele de după 18 (aici 18.7) depind de momentul în care ai descărcat imaginea.

> [!WARNING]
> **Erori frecvente la pornire**
>
> - `port is already allocated` / `bind: address already in use`: portul 5432 este folosit de alt server PostgreSQL, de exemplu unul instalat și în Windows. Schimbă în `docker-compose.yml` linia de port în `"5433:5432"` și folosește portul 5433 în DBeaver.
> - `password authentication failed for user "postgres"`: volumul a fost creat anterior, cu altă parolă. Parola din `docker-compose.yml` se aplică doar la prima creare a volumului. Rezolvare: `docker compose down -v`, apoi `docker compose up -d`. Atenție, se pierd datele.
> - Orele afișate sunt decalate cu 2–3 ore: fusul orar al sesiunii nu este `Europe/Bucharest`. Verifică cu `SHOW timezone;` și opțiunea `-c timezone=…` din `docker-compose.yml`.

## 1.9 Varianta B: PostgreSQL instalat direct în Windows

Dacă nu poți folosi Docker, instalează PostgreSQL cu kitul oficial pentru Windows, produs de EDB.

1. Deschide **https://www.postgresql.org/download/windows/** → *Download the installer* și descarcă versiunea **18**, pentru **Windows x86-64**. Alternativ, în PowerShell: `winget install -e --id PostgreSQL.PostgreSQL.18`.
2. Rulează kitul, cu drepturi de administrator. Folderul de instalare implicit este `C:\Program Files\PostgreSQL\18`.
3. La **Select Components**, păstrează bifate *PostgreSQL Server*, *pgAdmin 4* (un client grafic, opțional) și *Command Line Tools* (psql). *Stack Builder* nu este necesar.
4. Lasă folderul de date implicit.
5. Alege **parola utilizatorului `postgres`**, adică a administratorului serverului. Noteaz-o: fără ea nu te poți conecta. Pentru laborator poți folosi chiar `postgres`.
6. Lasă **portul 5432** și *Locale: Default locale*, apoi finalizează instalarea. La final, debifează lansarea Stack Builder.

Serverul rulează ca **serviciu Windows**, numit `postgresql-x64-18`, și pornește automat cu calculatorul. Îl poți opri sau trece pe pornire manuală din aplicația *Services* (`services.msc`). Ca psql să funcționeze în orice terminal, adaugă folderul `C:\Program Files\PostgreSQL\18\bin` în variabila de mediu **Path**: Start → „variabile de mediu” → *Edit the system environment variables* → *Environment Variables* → *Path* → *Edit* → *New*. Apoi deschide un terminal nou.

Creează baza de date a proiectului și setează fusul orar:

```
psql -U postgres
postgres=# CREATE DATABASE healthmonitor;
postgres=# ALTER DATABASE healthmonitor SET timezone TO 'Europe/Bucharest';
postgres=# \q
```

| În lecții (Docker) | Echivalent în varianta B |
|----|----|
| `docker exec -it hm-db psql -U postgres -d healthmonitor` | `psql -U postgres -d healthmonitor` |
| `docker exec -i hm-db psql … < sql\01_schema.sql` | `psql -U postgres -d healthmonitor -f sql\01_schema.sql` |
| `COPY t FROM '/data/pacienti.csv' …` (lucrarea 5) | `\copy t FROM 'data/pacienti.csv' …` în psql (fișierul este citit de client, nu de server) |
| `docker exec hm-db pg_dump …` (lucrarea 13) | `pg_dump -U postgres -Fc -f hm.dump healthmonitor` |
| `docker compose down -v` (baza de la zero) | `DROP DATABASE healthmonitor;` urmat de `CREATE DATABASE healthmonitor;` |

Dezinstalarea se face din *Settings → Apps → PostgreSQL 18 → Uninstall*. Folderul de date rămâne pe disc și se șterge manual, dacă nu mai e necesar.

> [!NOTE]
> Testele automate ale proiectului (secțiunea 1.14) au nevoie de Docker. În varianta B rulezi scripturile manual, cu `psql -f`, în ordinea numerelor.

## 1.10 Clientul SQL

### DBeaver Community

**DBeaver** este un client SQL gratuit și open source, care lucrează cu majoritatea bazelor de date. Are un editor SQL cu completare automată, un navigator prin obiectele bazei, editarea datelor în tabel și diagrame entitate-asociere generate automat.

**Instalare:**

1. Deschide **https://dbeaver.io/download/** și descarcă, din coloana *Community Edition*, varianta **Windows (installer)**. Alternativ: `winget install -e --id DBeaver.DBeaver.Community`.
2. Rulează kitul, alege limba și acceptă licența.
3. Alege instalarea **For me (current user)**, care nu cere drepturi de administrator, sau instalarea pentru toți utilizatorii.
4. Lasă bifată componenta **Include Java** (DBeaver rulează pe Java, iar kitul conține versiunea potrivită) și finalizează instalarea.

Pe calculatoarele fără drepturi de instalare se poate folosi varianta **Windows (zip)**. Arhiva se dezarhivează într-un folder oarecare, iar programul pornește cu `dbeaver.exe`.

**Prima conexiune:**

1. Pornește DBeaver. Dacă îți propune o bază de date de exemplu, refuz-o.
2. Apasă iconița **New Database Connection** (priza cu semnul plus, sus în stânga) sau *Database → New Database Connection*, alege **PostgreSQL** și apasă *Next*.
3. Pe tab-ul *Main* completează: **Host** `localhost`, **Port** `5432`, **Database** `healthmonitor`, **Authentication** *Database Native*, **Username** `postgres`, **Password** `postgres`. Bifează *Save password*.
4. Apasă **Test Connection**. La prima conexiune, DBeaver cere descărcarea driverului PostgreSQL: apasă **Download**. Rezultatul așteptat este mesajul *Connected*.
5. Apasă **Finish**. Conexiunea apare în panoul *Database Navigator*, în stânga.

| Acțiune | Cum |
|----|----|
| Editor SQL nou | click pe conexiune → *SQL Editor → New SQL script* (Ctrl+]) |
| Execută instrucțiunea pe care se află cursorul | Ctrl+Enter |
| Execută tot scriptul (toate instrucțiunile) | Alt+X |
| Deschide un script `.sql` din proiect | *File → Open File…* |
| Reîmprospătează lista de tabele după `CREATE` | click pe conexiune → F5 |
| Diagrama E-A a bazei | click dreapta pe schema `public` → *View Diagram* |
| Mod tranzacțional (auto-commit / manual) | butonul *Auto* / *Manual Commit* din bara de unelte (lucrarea 13) |

### Alternative la DBeaver

| Client | Descriere | Instalare |
|----|----|----|
| psql | clientul oficial în linie de comandă; ideal pentru rularea scripturilor și pentru verificări rapide | inclus în container (`docker exec -it hm-db psql …`) și în kitul Windows (*Command Line Tools*) |
| pgAdmin 4 | clientul grafic oficial PostgreSQL, cu interfață web; editorul SQL se numește *Query Tool* | inclus în kitul Windows; separat de pe pgadmin.org sau `winget install -e --id PostgreSQL.pgAdmin` |
| VS Code + extensia **PostgreSQL** (Microsoft) | conexiuni, navigator de obiecte și rularea interogărilor direct în editorul de cod | în VS Code: *Extensions* (Ctrl+Shift+X) → caută „PostgreSQL” (publicat de Microsoft, ID `ms-ossdata.vscode-pgsql`) → *Install* |
| VS Code + **SQLTools** | extensie generică pentru SQL, cu un driver pentru PostgreSQL | extensiile *SQLTools* (`mtxr.sqltools`) și *SQLTools PostgreSQL/Cockroach Driver* (`mtxr.sqltools-driver-pg`) |
| DataGrip (JetBrains) | client profesional, comercial | licență gratuită pentru studenți, prin programul educațional JetBrains |

Cele mai folosite comenzi psql sunt:
- `\l`: bazele de date;
- `\dt`: tabelele;
- `\d nume_tabel`: structura unui tabel;
- `\x`: afișarea pe verticală, pentru rânduri lungi;
- `\timing`: durata fiecărei comenzi;
- `\i fisier.sql`: rulează un script;
- `\q`: ieșirea.

## 1.11 Editorul de text și Git

**Visual Studio Code** (https://code.visualstudio.com, sau `winget install -e --id Microsoft.VisualStudioCode`) este editorul recomandat pentru fișierele proiectului. Are evidențierea sintaxei pentru SQL, YAML și Markdown, un terminal integrat și suport pentru Git. Extensii utile: *PostgreSQL* sau *SQLTools* (secțiunea 1.10), *Docker* (Microsoft), *YAML* (Red Hat).

**Git** (https://git-scm.com/download/win, sau `winget install -e --id Git.Git`) păstrează istoricul fișierelor proiectului. La instalare, opțiunile implicite sunt potrivite. După instalare, configurează o singură dată numele și adresa de e-mail, care apar în fiecare commit:

```powershell
git config --global user.name "Ion Ionescu"
git config --global user.email "ion.ionescu@student.exemplu.ro"
```

Pentru predarea proiectului, creează un cont pe **GitHub** (github.com) sau **GitLab** (gitlab.com), după indicația cadrului didactic, și un repository privat pentru proiect.

## 1.12 Primul tabel și primul commit

### Teorie

**SQL** (*Structured Query Language*) este limbajul prin care clientul îi spune serverului ce să facă. Comenzile se împart în familii, pe care le învățăm pe rând:

- **DDL** (*Data Definition Language*) definește structura, de exemplu `CREATE TABLE` și `DROP TABLE` (lucrarea 4);
- **DML** (*Data Manipulation Language*) lucrează cu datele, de exemplu `INSERT` (lucrarea 5) și `SELECT` (lucrarea 7).

Fiecare comandă SQL se termină cu `;`.

### În proiect

În DBeaver (sau în psql), creează un tabel de test, introdu date, citește-le și șterge tabelul:

```sql
CREATE TABLE test (id integer, mesaj varchar(50));
INSERT INTO test VALUES (1, 'Salut, PostgreSQL!'), (2, 'Al doilea rand');
SELECT * FROM test;
DROP TABLE test;
```

Apoi inițializează repository-ul Git al proiectului tău și fă primul commit, într-un terminal deschis în folderul proiectului:

```powershell
git init
mkdir sql, docs, data
"# HealthMonitor DB - <Nume Prenume>, varianta <profil + extensie>" | Out-File README.md -Encoding utf8
git add .
git commit -m "Lucrarea 1: mediul de lucru"
```

Git nu păstrează foldere goale. Pune în fiecare folder gol un fișier gol, `.gitkeep`, ca structura să ajungă în repository. Exemplul de față are `sql/.gitkeep` și `data/.gitkeep`.

Fișierul **.gitignore** din folderul proiectului spune ce **nu** se pune în Git. Pentru acest proiect, asta înseamnă copiile de siguranță ale bazei (`*.dump`) și fișierele temporare ale editoarelor:

```
# .gitignore
*.dump
.vscode/
.dbeaver/
```

### Rezultat

```
CREATE TABLE
INSERT 0 2
 id |       mesaj
----+--------------------
  1 | Salut, PostgreSQL!
  2 | Al doilea rand
(2 rows)

DROP TABLE
```

`INSERT 0 2` înseamnă că s-au inserat 2 rânduri. `git log --oneline` afișează primul commit.

## 1.13 Lista de verificare a mediului de lucru

| Verificare | Rezultat așteptat |
|----|----|
| `docker version` | secțiunile *Client* și *Server* |
| `docker ps` | containerul `hm-db`, cu starea *Up* |
| `docker exec -it hm-db psql -U postgres -d healthmonitor -c "SHOW timezone"` | `Europe/Bucharest` |
| conexiunea din DBeaver (sau din clientul ales) | *Connected*; baza `healthmonitor` apare în navigator |
| `git --version` și `git log` | versiunea Git și primul commit |
| folderul proiectului | `docker-compose.yml`, `README.md`, `.gitignore`, folderele `sql`, `docs`, `data` |

## 1.14 Testează

Rulează testele etapei din folderul acestui repository, cu Docker Desktop pornit:

```powershell
git switch --detach etapa-01
powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1
```

Testul nou, [tests/general/01_mediul.sql](../tests/general/01_mediul.sql), verifică fișierele cerute de livrabil. Verifică și că `docker-compose.yml` folosește imaginea `postgres:18`, baza `healthmonitor`, fusul orar `Europe/Bucharest`, volumul pentru date și folderul `data`. Proiectul este montat în containerul de test la `/proiect`, așa că serverul poate citi fișierele cu `pg_read_file`.

```
Fisierul docker-compose.yml:
  [OK]   docker-compose.yml este valid
...
Testele din tests/general/:
  [OK]   tests/general/00_server.sql
  [OK]   tests/general/01_mediul.sql
TOATE TESTELE AU TRECUT.
```

Testele din `tests/general/` sunt valabile și pentru proiectul tău. Copiază folderul `tests/` în proiectul tău și rulează `tests/ruleaza.ps1 -DoarGeneral`.

## 1.15 Lucrează singur

> [!TIP]
> **Temă pe proiectul propriu**
>
> - Verifică persistența datelor: creează un tabel, rulează `docker compose down`, apoi `docker compose up -d`. Tabelul mai există? Dar după `docker compose down -v`?
> - Completează `README.md` cu varianta primită și cu pașii de pornire a serverului.
> - Conectează-te la baza de date cu un al doilea client (psql sau extensia din VS Code), pe lângă cel principal.

> [!IMPORTANT]
> **Livrabil**
>
> Repository cu `docker-compose.yml`, `README.md`, `.gitignore` și structura de foldere din secțiunea 0.6. Testele `tests/general/` trec cu `-DoarGeneral`.

Soluția model: [solutii/E3/01-mediul-de-lucru.md](../solutii/E3/01-mediul-de-lucru.md).

Următoarea etapă: pornind de la `etapa-01`, scrie cerințele sistemului și desenează modelul entitate-asociere (Lucrarea 2). Compară apoi cu `etapa-02`.

## 1.16 Întrebări de verificare

1. Care este diferența dintre o imagine Docker, un container și un volum?
2. De ce baza de date rulează ca server separat și nu ca bibliotecă în interiorul aplicației?
3. Ce se întâmplă cu datele la `docker compose down`? Dar la `docker compose down -v`?
4. Ce diferență este între un fișier Dockerfile și un fișier `docker-compose.yml`?
5. De ce Docker Desktop are nevoie de WSL 2 (sau de o mașină virtuală) pe Windows?
6. Ce înseamnă `"5432:5432"` în secțiunea `ports`? Când îl schimbi?

<details>
<summary>Răspunsuri</summary>

**1.** **Imaginea** (de exemplu `postgres:18`) este un șablon care nu se modifică: sistemul de fișiere cu programul PostgreSQL și tot ce îi trebuie. **Containerul** este o instanță în execuție a imaginii, cu propria rețea și propriile procese. Containerul se poate opri, porni și șterge. **Volumul** este spațiul de stocare persistent, gestionat de Docker și montat în container (la noi, în `/var/lib/postgresql`). Datele bazei stau în volum, nu în container. De aceea supraviețuiesc ștergerii containerului. Analogia cu programarea pe obiecte: imaginea este clasa, containerul este obiectul, iar volumul este fișierul pe disc în care obiectul își salvează datele.

**2.** La aceleași date au acces simultan mai multe programe și mai mulți utilizatori: aplicația web, scripturile de import, administratorul din DBeaver, rapoartele. Un server unic:
- gestionează accesul concurent (tranzacții, blocări);
- aplică aceleași constrângeri și drepturi tuturor clienților;
- rulează independent de aplicații: o aplicație poate fi repornită fără ca datele să fie afectate;
- poate fi mutat pe alt calculator, salvat sau scalat separat.

O bază de date de tip bibliotecă (de exemplu SQLite) este potrivită doar pentru un singur program, cu un singur utilizator.

**3.** `docker compose down` oprește și șterge containerul și rețeaua, dar **păstrează volumul**. La următorul `docker compose up -d`, PostgreSQL pornește cu aceleași date. `docker compose down -v` șterge și volumele, deci **toate datele se pierd**, iar la pornirea următoare se creează o bază goală. Varianta `-v` se folosește intenționat, când vrem să reconstruim baza de la zero din scripturi.

**4.** **Dockerfile** este rețeta după care se **construiește o imagine** nouă (`docker build`). Pornește de la o imagine existentă (`FROM`) și îi adaugă fișiere (`COPY`), comenzi executate la construcție (`RUN`), variabile de mediu (`ENV`) și comanda de pornire (`CMD`). **docker-compose.yml** descrie cum se **rulează** unul sau mai multe containere din imagini deja existente (`docker compose up`): ce imagine, ce porturi, ce volume, ce variabile de mediu, ce dependențe între servicii. Cele două se completează. Un serviciu din compose poate folosi o imagine oficială (`image: postgres:18`, cazul nostru) sau o imagine construită dintr-un Dockerfile al proiectului (`build: .`). Pentru baza de date nu avem nevoie de Dockerfile, pentru că imaginea oficială se configurează complet prin variabile de mediu și volume.

**5.** Un container nu are propriul sistem de operare: procesele lui rulează direct pe **nucleul** sistemului gazdă. Imaginile folosite (inclusiv `postgres:18`) conțin programe compilate pentru Linux, care au nevoie de un nucleu Linux. Windows are alt nucleu, deci Docker Desktop pornește o mașină virtuală Linux foarte ușoară, gestionată de WSL 2 (sau, mai vechi, de Hyper-V). Containerele rulează în ea. De aceea sunt necesare virtualizarea hardware activată în BIOS/UEFI și componenta WSL 2. Pe Linux, Docker rulează direct, fără mașină virtuală.

**6.** Formatul este `port_calculator:port_container`. Conexiunile primite pe portul 5432 al calculatorului (de exemplu, de la DBeaver, la `localhost:5432`) sunt transmise portului 5432 din container, pe care ascultă PostgreSQL. Fără această linie, serverul ar fi accesibil doar din interiorul rețelei Docker. Se schimbă **doar prima** valoare, atunci când portul 5432 al calculatorului este deja ocupat de un PostgreSQL instalat în Windows sau de alt container. Cu `"5433:5432"`, clientul se conectează la portul 5433, iar în container serverul ascultă tot pe 5432.

</details>

## 1.17 Ce s-a schimbat

```powershell
git diff --stat etapa-00 etapa-01
```

Etapa adaugă:
- `docker-compose.yml`;
- folderele `sql/` și `data/` (cu `.gitkeep`);
- testul `tests/general/01_mediul.sql`;
- verificarea fișierului compose în rulatoarele de teste;
- lecția de față și soluția E.1.
