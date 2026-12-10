# Lucrarea 4 – Crearea tabelelor și constrângeri (DDL)

## 4.1 Obiectivul etapei

Scrii primul script SQL al proiectului, [sql/01_schema.sql](../sql/01_schema.sql). Scriptul creează cele opt tabele din schema logică, cu toate constrângerile lor. Pentru fiecare constrângere verifici că **refuză** datele greșite, cu teste care trebuie să eșueze. Scriptul trebuie să poată fi rulat de oricâte ori.

## 4.2 Ce trebuie să știi dinainte

- Schema logică (tabele, tipuri, chei, reguli): [docs/schema-logica.md](schema-logica.md), din [Lucrarea 3](03-normalizare-schema-logica.md).
- Pornirea serverului și conectarea din DBeaver sau psql: [Lucrarea 1](01-mediul-de-lucru.md), secțiunile 1.8 și 1.10.

## 4.3 Cheia primară automată: IDENTITY

### Teorie

**DDL** (*Data Definition Language*) este partea din SQL care definește structura: `CREATE TABLE`, `ALTER TABLE`, `DROP TABLE`. **Cheia primară** (*primary key*) identifică unic fiecare rând. În PostgreSQL, o cheie primară numerică se generează automat cu `GENERATED ALWAYS AS IDENTITY`: serverul alocă valoarea la fiecare `INSERT`. `ALWAYS` interzice introducerea manuală a unei valori, așa că nu pot apărea conflicte între cheile generate și cele introduse de mână.

### În proiect

```sql
CREATE TABLE medici (
    id            integer GENERATED ALWAYS AS IDENTITY,
    nume          varchar(50)  NOT NULL,
    prenume       varchar(50)  NOT NULL,
    specialitate  varchar(60)  NOT NULL,
    email         varchar(100) NOT NULL,
    telefon       varchar(15),
    creat_la      timestamptz  NOT NULL DEFAULT now(),
    CONSTRAINT pk_medici        PRIMARY KEY (id),
    CONSTRAINT uk_medici_email  UNIQUE (email),
    CONSTRAINT ck_medici_email  CHECK (email LIKE '%_@_%._%')
);
```

Toate tabelele au `id integer GENERATED ALWAYS AS IDENTITY`. Excepție fac `masuratori` și `alarme`, care folosesc `bigint`, pentru că vor avea milioane de rânduri.

### Rezultat

O încercare de a alege singur cheia este refuzată:

```sql
INSERT INTO medici (id, nume, prenume, specialitate, email) VALUES (99, 'X', 'Y', 'Z', 'x@y.ro');
```

```
ERROR:  cannot insert a non-DEFAULT value into column "id"
DETAIL:  Column "id" is an identity column defined as GENERATED ALWAYS.
HINT:  Use OVERRIDING SYSTEM VALUE to override.
```

## 4.4 Tipurile de constrângeri

### Teorie

O **constrângere** (*constraint*) este o regulă pe care serverul o verifică la fiecare `INSERT` și `UPDATE`. Datele care o încalcă sunt refuzate, oricare ar fi programul care le trimite: DBeaver, un script, aplicația web.

| Constrângere | Ce garantează | Exemplu în HealthMonitor |
|----|----|----|
| `PRIMARY KEY` | fiecare rând are o valoare unică și nenulă | `pk_pacienti PRIMARY KEY (id)` |
| `UNIQUE` | nu există două rânduri cu aceeași valoare | `uk_pacienti_cnp UNIQUE (cnp)` |
| `NOT NULL` | coloana trebuie completată | `nume varchar(50) NOT NULL` |
| `CHECK` | valoarea respectă o regulă | `CHECK (sex IN ('M', 'F'))`, `CHECK (cnp ~ '^[1-8][0-9]{12}$')` |
| `FOREIGN KEY` | valoarea există în tabelul referit | `FOREIGN KEY (medic_id) REFERENCES medici (id)` |
| `DEFAULT` | valoare implicită dacă lipsește | `creat_la timestamptz DEFAULT now()` |

`~` înseamnă potrivire cu o **expresie regulată**. `'^[1-8][0-9]{12}$'` cere o cifră între 1 și 8, urmată de exact 12 cifre.

### În proiect

O constrângere `CHECK` poate compara mai multe coloane ale aceluiași rând. În tabelul `parametri` impunem ordinea logică a limitelor: domeniul fizic conține intervalul normal.

```sql
CONSTRAINT ck_parametri_prag CHECK (val_min_fizic <= prag_min
                                    AND prag_min < prag_max
                                    AND prag_max <= val_max_fizic)
```

În `alarme`, perechea „cine a confirmat / când” este completată ori în întregime, ori deloc:

```sql
CONSTRAINT ck_alarme_confirm  CHECK ((confirmata_de IS NULL) = (confirmata_la IS NULL))
```

### Rezultat

Structura unui tabel se vede în psql cu `\d masuratori`, sau în DBeaver: dublu-click pe tabel → tab-ul *Properties*.

```
                                    Table "public.masuratori"
     Column     |           Type           | Collation | Nullable |           Default
----------------+--------------------------+-----------+----------+------------------------------
 id             | bigint                   |           | not null | generated always as identity
 pacient_id     | integer                  |           | not null |
 dispozitiv_id  | integer                  |           | not null |
 parametru_id   | integer                  |           | not null |
 valoare        | numeric(8,2)             |           | not null |
 masurat_la     | timestamp with time zone |           | not null |
 inregistrat_la | timestamp with time zone |           | not null | now()
Indexes:
    "pk_masuratori" PRIMARY KEY, btree (id)
Check constraints:
    "ck_mas_timp" CHECK (masurat_la <= (inregistrat_la + '00:05:00'::interval))
Foreign-key constraints:
    "fk_mas_dispozitiv" FOREIGN KEY (dispozitiv_id) REFERENCES dispozitive(id)
    "fk_mas_pacient" FOREIGN KEY (pacient_id) REFERENCES pacienti(id) ON DELETE CASCADE
    "fk_mas_parametru" FOREIGN KEY (parametru_id) REFERENCES parametri(id)
Referenced by:
    TABLE "alarme" CONSTRAINT "fk_alarme_mas" FOREIGN KEY (masuratoare_id) REFERENCES masuratori(id) ON DELETE CASCADE
```

## 4.5 Ce se întâmplă la ștergere: ON DELETE

### Teorie

Pentru fiecare cheie străină se decide ce se întâmplă când rândul referit este șters:

| Opțiune | Efect |
|----|----|
| (implicit) `NO ACTION` / `RESTRICT` | ștergerea este refuzată |
| `CASCADE` | se șterg și rândurile dependente |
| `SET NULL` | cheia străină devine `NULL` (coloana trebuie să accepte `NULL`) |

### În proiect

| Cheie străină | Opțiune | De ce |
|----|----|----|
| `pacienti.medic_id` | implicit (refuz) | nu ștergem un medic care are pacienți |
| `masuratori.pacient_id` | `CASCADE` | dacă un pacient este șters (de exemplu, la cererea lui), dispar și măsurătorile |
| `dispozitive.pacient_id` | `SET NULL` | dispozitivul pacientului șters revine în stoc |

```sql
CONSTRAINT fk_dispozitive_pac    FOREIGN KEY (pacient_id) REFERENCES pacienti (id)
                                 ON DELETE SET NULL
```

### Rezultat

Testul [tests/referinta/04_constrangeri.sql](../tests/referinta/04_constrangeri.sql) șterge un pacient de test și verifică două lucruri: dispozitivul lui are acum `pacient_id` `NULL`, iar măsurătorile lui au dispărut. Ștergerea medicului care are pacienți este refuzată de `fk_pacienti_medic`.

## 4.6 Scriptul complet, care poate fi rulat din nou

### Teorie

Un script de creare care poate fi rulat de mai multe ori, cu același rezultat, se numește **idempotent**. Pentru un script de schemă, cea mai simplă cale este să înceapă prin a șterge ce există: `DROP TABLE IF EXISTS … CASCADE`. `IF EXISTS` evită eroarea la prima rulare. `CASCADE` șterge și obiectele care depind de tabele, de exemplu cheile străine din alte tabele și view-urile.

### În proiect

[sql/01_schema.sql](../sql/01_schema.sql) începe cu:

```sql
DROP TABLE IF EXISTS alarme, masuratori, dispozitiv_parametri, dispozitive,
                     consultatii, pacienti, parametri, medici CASCADE;
```

Apoi urmează cele opt `CREATE TABLE`, în ordinea dependențelor: un tabel se creează după tabelele pe care le referă. La fiecare rulare, baza se reconstruiește de la zero. Rulezi scriptul din DBeaver (*File → Open File…*, apoi *Execute SQL Script*, Alt+X) sau din linia de comandă:

```powershell
Get-Content sql\01_schema.sql | docker exec -i hm-db psql -U postgres -d healthmonitor -v ON_ERROR_STOP=1
```

În Git Bash sau `cmd` merge și forma scurtă `docker exec -i hm-db psql -U postgres -d healthmonitor -v ON_ERROR_STOP=1 < sql/01_schema.sql`. `ON_ERROR_STOP=1` oprește scriptul la prima eroare, în loc să continue cu tabele lipsă.

> [!WARNING]
> Mesajul `relation "…" does not exist` înseamnă că tabelul nu a fost creat sau că ești conectat la altă bază. Verifică baza curentă cu `SELECT current_database();` și ordinea în care rulezi scripturile.

### Rezultat

La prima rulare apar doar mesaje de informare (`NOTICE: table "alarme" does not exist, skipping`). `\dt` listează cele opt tabele:

```
                  List of tables
 Schema |         Name         | Type  |  Owner
--------+----------------------+-------+----------
 public | alarme               | table | postgres
 public | consultatii          | table | postgres
 public | dispozitiv_parametri | table | postgres
 public | dispozitive          | table | postgres
 public | masuratori           | table | postgres
 public | medici               | table | postgres
 public | pacienti             | table | postgres
 public | parametri            | table | postgres
(8 rows)
```

În DBeaver, click dreapta pe schema `public` → *View Diagram* desenează diagrama E-A din tabelele create. Ea trebuie să semene cu [docs/model-ea.png](model-ea.png).

## 4.7 Testarea constrângerilor

### Teorie

O constrângere este utilă doar dacă refuză datele greșite. Pentru fiecare constrângere scriem un test care **trebuie** să eșueze. Notăm și mesajul de eroare, care conține numele constrângerii. De aceea constrângerile au nume explicite.

### În proiect

Exemplele de mai jos se pot rula direct în DBeaver. Fiecare comandă trebuie să fie refuzată:

```sql
-- CNP invalid (incepe cu 9)
INSERT INTO pacienti (cnp, nume, prenume, data_nasterii, sex, medic_id)
VALUES ('9500312226701', 'Test', 'Test', DATE '1950-03-12', 'M', 1);
-- medic inexistent
INSERT INTO pacienti (cnp, nume, prenume, data_nasterii, sex, medic_id)
VALUES ('1500312226799', 'Test', 'Test', DATE '1950-03-12', 'M', 999);
-- praguri in ordine gresita
INSERT INTO parametri (cod, denumire, unitate, val_min_fizic, val_max_fizic, prag_min, prag_max)
VALUES ('X', 'Test', 'u', 0, 100, 80, 20);
```

În testul automat [tests/referinta/04_constrangeri.sql](../tests/referinta/04_constrangeri.sql), aceeași idee este scrisă o singură dată, ca funcție. `trebuie_sa_esueze` execută comanda și verifică trei lucruri:
- comanda a fost refuzată;
- refuzul vine de la constrângerea așteptată;
- funcția nu „prinde” o eroare venită din alt motiv.

Funcția este temporară (schema `pg_temp`), iar tot testul rulează într-o tranzacție anulată la final (`ROLLBACK`). Astfel testul nu lasă date în baza de date.

```sql
SELECT pg_temp.trebuie_sa_esueze(
    $q$INSERT INTO parametri (cod, denumire, unitate, val_min_fizic, val_max_fizic, prag_min, prag_max)
       VALUES ('X', 'Test', 'u', 0, 100, 80, 20)$q$,
    'ck_parametri_prag');
```

`$q$ … $q$` este un șir de caractere în care apostroafele nu trebuie dublate (*dollar quoting*).

### Rezultat

Mesajele primite pentru cele trei comenzi:

```
ERROR:  new row for relation "pacienti" violates check constraint "ck_pacienti_cnp"
ERROR:  insert or update on table "pacienti" violates foreign key constraint "fk_pacienti_medic"
DETAIL:  Key (medic_id)=(999) is not present in table "medici".
ERROR:  new row for relation "parametri" violates check constraint "ck_parametri_prag"
```

Primul test eșuează la CNP chiar dacă nu există medicul 1, pentru că o constrângere `CHECK` se verifică înaintea cheilor străine.

## 4.8 Modificarea structurii: ALTER TABLE

### Teorie

`ALTER TABLE` modifică un tabel existent: adaugă sau șterge coloane și constrângeri, redenumește coloane.

```sql
ALTER TABLE pacienti ADD COLUMN grupa_sanguina varchar(3);
ALTER TABLE pacienti ADD CONSTRAINT ck_pacienti_grupa
      CHECK (grupa_sanguina IN ('0+','0-','A+','A-','B+','B-','AB+','AB-'));
ALTER TABLE pacienti RENAME COLUMN grupa_sanguina TO grupa_sange;
ALTER TABLE pacienti DROP COLUMN grupa_sange;
```

### În proiect

În proiect **nu** păstrăm comenzi `ALTER` răzlețe. Orice modificare se face direct în `01_schema.sql`, apoi scriptul se rulează din nou.

> [!NOTE]
> Pe o bază de date care are deja date în producție, nu poți șterge și recrea tabelele. Acolo modificările de structură se gestionează prin **migrații**: scripturi numerotate, aplicate o singură dată, în ordine.

### Rezultat

După `ADD COLUMN`, `\d pacienti` afișează coloana nouă. După `DROP COLUMN`, coloana dispare împreună cu constrângerea ei.

## 4.9 Testează

```powershell
git switch --detach etapa-04
powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1
```

```
Scripturile din sql/ (rularea 1 din 2):
  [OK]   sql/01_schema.sql
Scripturile din sql/ (rularea 2 din 2):
  [OK]   sql/01_schema.sql
Testele din tests/general/:
  ...
  [OK]   tests/general/04_schema.sql
Testele din tests/referinta/:
  [OK]   tests/referinta/04_constrangeri.sql
TOATE TESTELE AU TRECUT.
```

- [tests/general/04_schema.sql](../tests/general/04_schema.sql) verifică cerințele temei, pentru orice variantă:
  - cel puțin 8 tabele;
  - cel puțin o relație N : M (un tabel cu o cheie primară sau unică formată din chei străine către două tabele diferite);
  - cel puțin 5 constrângeri `CHECK`;
  - nicio constrângere cu nume generat automat (`…_pkey`, `…_fkey`, `…_check`).
- [tests/referinta/04_constrangeri.sql](../tests/referinta/04_constrangeri.sql) verifică 12 constrângeri ale exemplului cardiac, regula `GENERATED ALWAYS` și efectul `SET NULL` / `CASCADE`.

## 4.10 Lucrează singur

> [!TIP]
> **Temă pe proiectul propriu**
>
> - Scrie `sql/01_schema.sql` pentru varianta proprie. Cerințe:
>   - minimum 8 tabele;
>   - cel puțin o relație N : M;
>   - cel puțin 5 constrângeri `CHECK` cu sens fizic sau medical;
>   - toate constrângerile cu nume explicit.
> - Scrie `sql/01_teste_constrangeri.sql` cu cel puțin 6 comenzi care trebuie să eșueze. Pentru fiecare, notează în comentariu mesajul de eroare primit.
> - Pentru fiecare cheie străină, justifică în comentariu opțiunea `ON DELETE` aleasă.

> [!IMPORTANT]
> **Livrabil**
>
> `sql/01_schema.sql` (rulează de două ori la rând fără erori) și `sql/01_teste_constrangeri.sql`. Testele `tests/general/` trec cu `-DoarGeneral`.

Fișierul `01_teste_constrangeri.sql` conține comenzi care eșuează intenționat. Rulatorul de teste sare peste fișierele care conțin `_teste` în nume. Îl rulezi tu, în DBeaver, și compari mesajele.

Soluția model pentru extensia E3: [solutii/E3/04-tabele-constrangeri.md](../solutii/E3/04-tabele-constrangeri.md).

Următoarea etapă: pornind de la `etapa-04`, scrie `sql/02_seed.sql` cu datele de referință (medici, parametri, pacienți, dispozitive, consultații) și importă pacienții dintr-un fișier CSV. Verifică apoi cu testele din `etapa-05`.

## 4.11 Întrebări de verificare

1. De ce `GENERATED ALWAYS` și nu `GENERATED BY DEFAULT`?
2. Se poate verifica printr-o constrângere `CHECK` că o valoare măsurată se află în domeniul fizic al parametrului său? De ce? Răspunsul complet vine în lucrarea 12.
3. Ce ar însemna `ON DELETE CASCADE` pe `pacienti.medic_id`?

<details>
<summary>Răspunsuri</summary>

**1.** Cu `GENERATED ALWAYS`, baza de date este singura care alocă valorile cheii primare. O încercare de a introduce manual o valoare este refuzată (secțiunea 4.3). Cu `GENERATED BY DEFAULT`, valoarea manuală ar fi acceptată, dar secvența nu ar afla de ea. Mai târziu, secvența ar genera exact acea valoare, iar inserarea ar eșua cu o eroare de cheie duplicat, greu de înțeles. `ALWAYS` elimină această capcană. Pentru situațiile excepționale (de exemplu, un import care trebuie să păstreze identificatorii), există clauza explicită `OVERRIDING SYSTEM VALUE`.

**2.** Nu. O constrângere `CHECK` poate folosi doar coloanele rândului care se inserează (`valoare`, `parametru_id`) și nu poate citi alte tabele. Domeniul fizic (`val_min_fizic`, `val_max_fizic`) se află în tabelul `parametri`. Verificarea se face cu un **trigger** `BEFORE INSERT`, care citește parametrul și refuză valoarea (`trg_valideaza_masurare`, lucrarea 12). O alternativă ar fi copierea limitelor în fiecare măsurătoare, dar ar fi o redundanță care încalcă normalizarea.

**3.** Ștergerea unui medic ar șterge automat **toți pacienții lui**. În lanț s-ar șterge și măsurătorile, alarmele și consultațiile acestor pacienți (au și ele `ON DELETE CASCADE`), iar dispozitivele lor ar reveni în stoc (`SET NULL`). Este un comportament periculos: plecarea unui medic din clinică nu înseamnă dispariția pacienților și a istoricului lor medical. Corect este refuzul ștergerii (opțiunea implicită), urmat de transferul pacienților la alt medic.

</details>

## 4.12 Ce s-a schimbat

```powershell
git diff --stat etapa-03 etapa-04
```

Etapa adaugă:
- primul script, `sql/01_schema.sql`;
- testele `tests/general/04_schema.sql` și `tests/referinta/04_constrangeri.sql`;
- lecția de față și soluția E.4.

Tabelele sunt create, dar goale: le populăm în lucrarea 5.
