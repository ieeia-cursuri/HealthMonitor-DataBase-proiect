# Lucrarea 5 – Popularea bazei de date (DML)

## 5.1 Obiectivul etapei

Umpli tabelele cu **datele de referință** ale clinicii: medici, parametri, pacienți, dispozitive, consultații. Înveți comenzile **DML** (*Data Manipulation Language*): `INSERT`, `UPDATE`, `DELETE`. Înveți să lucrezi corect cu valoarea `NULL` și să imporți date dintr-un fișier CSV. Rezultatul este scriptul [sql/02_seed.sql](../sql/02_seed.sql), care poate fi rulat din nou oricând.

## 5.2 Ce trebuie să știi dinainte

- Tabelele și constrângerile din [sql/01_schema.sql](../sql/01_schema.sql): [Lucrarea 4](04-tabele-constrangeri.md).
- Montarea folderului `data` în container (`./data:/data`): [Lucrarea 1](01-mediul-de-lucru.md), secțiunea 1.6.

## 5.3 INSERT

### Teorie

`INSERT INTO tabel (coloane) VALUES (...)` adaugă rânduri. O singură comandă poate introduce mai multe rânduri, separate prin virgulă. Coloanele cu `GENERATED ALWAYS AS IDENTITY` (`id`) sau cu `DEFAULT` (`creat_la`) nu se scriu: le completează serverul.

Datele pot proveni și dintr-o interogare: `INSERT INTO … SELECT …`. Clauza **RETURNING** întoarce rândurile afectate, inclusiv cheile generate. Aplicațiile o folosesc des, pentru că au nevoie de `id`-ul rândului abia creat.

### În proiect

[sql/02_seed.sql](../sql/02_seed.sql) introduce medicii, parametrii profilului cardiac, pacienții și dispozitivele:

```sql
INSERT INTO medici (nume, prenume, specialitate, email, telefon) VALUES
    ('Popescu',  'Andrei', 'Cardiologie',      'andrei.popescu@clinica.ro', '0741000001'),
    ('Ionescu',  'Maria',  'Cardiologie',      'maria.ionescu@clinica.ro',  '0741000002'),
    ('Georgescu','Radu',   'Medicina interna', 'radu.georgescu@clinica.ro', NULL);
```

Asocierea dispozitivelor cu parametrii pe care îi măsoară se face după model, fără să scriem manual fiecare pereche de identificatori:

```sql
-- CardioBand masoara puls, tensiune si SpO2; ThermoPatch masoara temperatura
INSERT INTO dispozitiv_parametri (dispozitiv_id, parametru_id)
SELECT d.id, p.id
FROM dispozitive d
JOIN parametri p ON (d.model = 'CardioBand 2' AND p.cod IN ('HR', 'BP_SYS', 'BP_DIA', 'SPO2'))
                 OR (d.model = 'ThermoPatch'  AND p.cod = 'TEMP');
```

### Rezultat

`RETURNING` arată imediat cheia generată și valoarea implicită:

```sql
INSERT INTO consultatii (pacient_id, medic_id, diagnostic)
VALUES (1, 1, 'Control de rutina')
RETURNING id, data_consultatie;
```

```
 id |       data_consultatie
----+------------------------------
  6 | 2026-12-10 15:36:39.99308+02
(1 row)

INSERT 0 1
```

Asocierea după model produce 25 de rânduri: 6 brățări CardioBand × 4 parametri + 1 plasture ThermoPatch × 1 parametru.

## 5.4 Valoarea NULL

### Teorie

`NULL` înseamnă „valoare necunoscută”. Nu este zero și nici șir gol. Orice comparație cu `NULL` dă rezultat necunoscut, nu adevărat. De aceea `NULL` se testează cu `IS NULL` / `IS NOT NULL`, **niciodată** cu `= NULL`. Funcția `coalesce(a, b, …)` întoarce prima valoare care nu este `NULL`. Se folosește la afișare, ca să înlocuiască `NULL`.

### În proiect

```sql
SELECT serie FROM dispozitive WHERE pacient_id IS NULL;           -- dispozitivele din stoc
SELECT nume, coalesce(telefon, '(fara telefon)') AS telefon FROM medici;   -- inlocuieste NULL
```

### Rezultat

```
    serie
--------------
 HM-CARD-0099
(1 row)

   nume    |    telefon
-----------+----------------
 Popescu   | 0741000001
 Ionescu   | 0741000002
 Georgescu | (fara telefon)
 Stoica    | (fara telefon)
(4 rows)
```

Comparația greșită nu găsește nimic. `WHERE telefon = NULL` întoarce 0 pacienți, iar `WHERE telefon IS NULL` întoarce 6: Ciobanu Vasile și cei 5 pacienți importați din CSV, care nu au telefon.

## 5.5 UPDATE și DELETE

### Teorie

`UPDATE tabel SET coloana = valoare WHERE condiție` modifică rândurile care îndeplinesc condiția. `DELETE FROM tabel WHERE condiție` le șterge. Ambele acceptă `RETURNING`.

> [!WARNING]
> `UPDATE` și `DELETE` fără `WHERE` modifică sau șterg **toate** rândurile din tabel. Scrie întâi un `SELECT` cu aceeași condiție `WHERE` și verifică ce rânduri ar fi afectate.

### În proiect

```sql
-- asignam dispozitivul din stoc unui pacient
UPDATE dispozitive
SET pacient_id = 3, data_instalare = current_date
WHERE serie = 'HM-CARD-0099'
RETURNING serie, pacient_id;

DELETE FROM consultatii WHERE id = 3 RETURNING *;
```

Aceste comenzi nu fac parte din `02_seed.sql`, pentru că modifică datele de referință. Le rulezi în DBeaver ca exercițiu, apoi reconstruiești datele rulând din nou `02_seed.sql`.

### Rezultat

```
    serie     | pacient_id
--------------+------------
 HM-CARD-0099 |          3
(1 row)

UPDATE 1
 id | pacient_id | medic_id |    data_consultatie    |      diagnostic       |          observatii
----+------------+----------+------------------------+-----------------------+------------------------------
  3 |          4 |        2 | 2027-09-05 09:15:00+03 | Insuficienta cardiaca | Monitorizare si temperatura.
(1 row)

DELETE 1
```

## 5.6 Import din CSV

### Teorie

Un fișier **CSV** (*comma-separated values*) este un tabel în format text: un rând pe linie, valorile separate prin virgulă, iar primul rând conține numele coloanelor. Comanda `COPY tabel FROM 'fisier' WITH (FORMAT csv, HEADER true)` încarcă fișierul direct în tabel. Fișierul este citit **de server**, deci trebuie să fie pe calculatorul serverului: la noi, în container.

### În proiect

Lista de pacienți vine adesea din alt sistem, ca fișier CSV. Folderul `data` din proiect este montat în container la `/data` (vezi `docker-compose.yml`), deci serverul poate citi direct [data/pacienti.csv](../data/pacienti.csv):

```
cnp,nume,prenume,data_nasterii,sex,medic_email
2800505226706,Stan,Ioana,1980-05-05,F,maria.ionescu@clinica.ro
1990101226707,Dumitru,Mihai,1999-01-01,M,radu.georgescu@clinica.ro
1670415226708,Avram,Constantin,1967-04-15,M,andrei.popescu@clinica.ro
2730930226709,Toma,Gabriela,1973-09-30,F,maria.ionescu@clinica.ro
2551212226710,Barbu,Lucia,1955-12-12,F,andrei.popescu@clinica.ro
```

În CSV, medicul este identificat prin e-mail. Îl transformăm în `medic_id` printr-un **tabel temporar**, adică un tabel care dispare la sfârșitul sesiunii. Coloana `nr serial` numerotează rândurile în ordinea din fișier, ca pacienții să primească identificatorii 6–10 în aceeași ordine la fiecare rulare:

```sql
CREATE TEMP TABLE t_import (nr serial,              -- ordinea randurilor din fisier
                            cnp char(13), nume varchar(50), prenume varchar(50),
                            data_nasterii date, sex char(1), medic_email varchar(100));
COPY t_import (cnp, nume, prenume, data_nasterii, sex, medic_email)
     FROM '/data/pacienti.csv' WITH (FORMAT csv, HEADER true);

INSERT INTO pacienti (cnp, nume, prenume, data_nasterii, sex, medic_id)
SELECT t.cnp, t.nume, t.prenume, t.data_nasterii, t.sex, m.id
FROM t_import t
JOIN medici m ON m.email = t.medic_email
ORDER BY t.nr;
```

> [!WARNING]
> `could not open file "/data/…" for reading` înseamnă că fișierul CSV nu este în folderul `data` al proiectului sau că folderul nu este montat. Verifică secțiunea `volumes` din `docker-compose.yml`. În varianta B (PostgreSQL instalat în Windows) folosește `\copy` din psql: fișierul este citit atunci de client (Lucrarea 1, secțiunea 1.9).

### Rezultat

```sql
SELECT id, nume, prenume, medic_id, telefon FROM pacienti ORDER BY id;
```

```
 id |   nume   |  prenume   | medic_id |  telefon
----+----------+------------+----------+------------
  1 | Matei    | Ion        |        1 | 0730111222
  2 | Rusu     | Elena      |        1 | 0730111333
  3 | Ciobanu  | Vasile     |        2 |
  4 | Lungu    | Ana        |        2 | 0730111444
  5 | Munteanu | Gheorghe   |        3 | 0730111555
  6 | Stan     | Ioana      |        2 |
  7 | Dumitru  | Mihai      |        3 |
  8 | Avram    | Constantin |        1 |
  9 | Toma     | Gabriela   |        2 |
 10 | Barbu    | Lucia      |        1 |
(10 rows)
```

## 5.7 Golirea tabelelor și rularea din nou

### Teorie

`TRUNCATE` golește tabelele dintr-o dată. `RESTART IDENTITY` repornește numerotarea cheilor de la 1. `CASCADE` golește și tabelele care le referă.

### În proiect

`02_seed.sql` începe cu:

```sql
TRUNCATE alarme, masuratori, dispozitiv_parametri, dispozitive,
         consultatii, pacienti, parametri, medici RESTART IDENTITY CASCADE;
```

Scriptul se termină cu un medic nou, fără pacienți (util la `LEFT JOIN`, lucrările 8–9), și cu două consultații recente. În total sunt 4 medici, 10 pacienți, 7 dispozitive (unul în stoc) și 5 consultații.

### Rezultat

Scriptul poate fi rulat din nou, iar identificatorii rămân aceiași: pacientul 1 este întotdeauna Matei Ion, iar pacientul 6 este întotdeauna Stan Ioana. Lecțiile următoare se bazează pe acești identificatori. Testul [tests/referinta/05_seed.sql](../tests/referinta/05_seed.sql) verifică numărul de rânduri și identificatorii.

## 5.8 Testează

```powershell
git switch --detach etapa-05
powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1
```

```
Scripturile din sql/ (rularea 1 din 2):
  [OK]   sql/01_schema.sql
  [OK]   sql/02_seed.sql
Scripturile din sql/ (rularea 2 din 2):
  [OK]   sql/01_schema.sql
  [OK]   sql/02_seed.sql
...
  [OK]   tests/general/05_date.sql
...
  [OK]   tests/referinta/05_seed.sql
TOATE TESTELE AU TRECUT.
```

[tests/general/05_date.sql](../tests/general/05_date.sql) verifică cerințele temei, pentru orice variantă:
- cel puțin 3 medici, 10 pacienți și 5 consultații;
- cel puțin un dispozitiv în stoc;
- cel puțin 5 pacienți în `data/pacienti.csv`;
- date în toate tabelele, în afară de `masuratori` și `alarme`.

## 5.9 Lucrează singur

> [!TIP]
> **Temă pe proiectul propriu**
>
> - Scrie `sql/02_seed.sql` pentru varianta proprie. Datele minime:
>   - cel puțin 3 medici;
>   - 10 pacienți, dintre care cel puțin 5 importați din `data/pacienti.csv`;
>   - dispozitive, cel puțin unul în stoc;
>   - asocierile dispozitiv–parametru;
>   - 5 consultații;
>   - datele pentru tabelele extensiei.
> - Scrie 3 comenzi `UPDATE` și 2 comenzi `DELETE` cu sens pentru aplicație (de exemplu, mutarea unui dispozitiv la alt pacient), toate cu `RETURNING`.

> [!IMPORTANT]
> **Livrabil**
>
> `sql/02_seed.sql` și `data/pacienti.csv`. Rularea `01_schema.sql` + `02_seed.sql` pe o bază goală nu produce erori.

Soluția model pentru extensia E3: [solutii/E3/05-popularea-bazei.md](../solutii/E3/05-popularea-bazei.md).

Următoarea etapă: pornind de la `etapa-05`, scrie `sql/03_generator.sql`, care generează măsurători simulate pe ultimele 7 zile. Verifică apoi cu testele din `etapa-06`.

## 5.10 Întrebări de verificare

1. De ce `WHERE telefon = NULL` nu întoarce niciun rând?
2. Ce face `RETURNING` și de ce este util pentru o aplicație?
3. Ce diferență este între `DELETE FROM masuratori` și `TRUNCATE masuratori`?

<details>
<summary>Răspunsuri</summary>

**1.** `NULL` înseamnă „valoare necunoscută”, iar orice comparație cu o valoare necunoscută are ca rezultat tot necunoscut (`NULL`), nu adevărat. Clauza `WHERE` păstrează doar rândurile pentru care condiția este **adevărată**, deci nu păstrează niciunul, nici măcar pe cele cu telefonul `NULL`. Testul corect este `telefon IS NULL`. Pe baza de referință, `telefon = NULL` găsește 0 pacienți, iar `telefon IS NULL` găsește 6.

**2.** `RETURNING` face ca o comandă `INSERT`, `UPDATE` sau `DELETE` să întoarcă rândurile afectate, cu coloanele cerute, ca un `SELECT`. Aplicația află astfel, **în aceeași comandă**, valorile generate de baza de date: cheia primară a rândului nou, valorile implicite (`creat_la`), rezultatul triggerelor. Fără `RETURNING` ar fi nevoie de o a doua interogare. Cu mai mulți utilizatori simultan, acea interogare ar putea găsi alt rând decât cel tocmai inserat.

**3.** Ambele golesc tabelul, dar diferit:
- `DELETE` parcurge și șterge rândurile unul câte unul. Este lent pe tabele mari, declanșează triggerele de ștergere, poate avea o clauză `WHERE` și poate întoarce rândurile șterse cu `RETURNING`.
- `TRUNCATE` eliberează dintr-o dată tot spațiul tabelului. Este practic instantaneu, nu declanșează triggerele de ștergere pe rând și nu poate avea `WHERE`. Cu `RESTART IDENTITY` repornește numerotarea cheilor. Dacă alte tabele referă tabelul, comanda este refuzată. Excepție face varianta `CASCADE`, care le golește și pe acelea (la noi, `alarme`).

În PostgreSQL ambele comenzi pot fi anulate cu `ROLLBACK`, dacă sunt executate într-o tranzacție.

</details>

## 5.11 Ce s-a schimbat

```powershell
git diff --stat etapa-04 etapa-05
```

Etapa adaugă:
- scriptul `sql/02_seed.sql` și fișierul `data/pacienti.csv`;
- testele `tests/general/05_date.sql` și `tests/referinta/05_seed.sql`;
- lecția de față și soluția E.5.
