# Lucrarea 7 – Interogări simple: SELECT

## 7.1 Obiectivul etapei

Scrii primele interogări de citire în [sql/interogari/07_select.sql](../sql/interogari/07_select.sql). Înveți să selectezi, să filtrezi și să sortezi rânduri, să lucrezi cu date calendaristice și momente de timp, să calculezi coloane noi cu `CASE` și să paginezi rezultatele, exact cum va cere aplicația web datele „pagină cu pagină”.

## 7.2 Ce trebuie să știi dinainte

- Tabelele și coloanele lor: [docs/schema-logica.md](schema-logica.md) ([Lucrarea 3](03-normalizare-schema-logica.md)).
- Datele de referință ([Lucrarea 5](05-popularea-bazei.md)) și măsurătorile generate ([Lucrarea 6](06-generator-masuratori.md)). Rezultatele de mai jos presupun că ai rulat, în ordine, `01_schema.sql`, `02_seed.sql` și `03_generator.sql`.
- Diferența dintre `= NULL` și `IS NULL`: [Lucrarea 5](05-popularea-bazei.md), secțiunea despre valori lipsă.

## 7.3 Structura comenzii SELECT

### Teorie

O interogare `SELECT` spune **ce** vrei să obții, nu **cum** să fie căutat. Clauzele se scriu mereu în această ordine:

```sql
SELECT coloane, expresii          -- ce afisam
FROM tabel                        -- de unde
WHERE conditie                    -- ce randuri pastram
ORDER BY coloana [ASC|DESC]       -- in ce ordine
LIMIT n OFFSET k;                 -- cate randuri, de la al catelea
```

Fără `ORDER BY`, ordinea rândurilor **nu este garantată**. Poate fi alta la rularea următoare sau după o modificare a datelor.

Un **alias** (`AS varsta`) dă un nume unei coloane calculate. Numele apare în capul tabelului rezultat și poate fi folosit în `ORDER BY`, dar nu și în `WHERE`.

### În proiect

Prima interogare din [sql/interogari/07_select.sql](../sql/interogari/07_select.sql): pacienții fiecărui medic, ordonați după nume. Legătura spre medic este coloana `medic_id` din `pacienti`. Numele medicului îl vom aduce în lucrarea 8, cu `JOIN`.

```sql
SELECT medic_id, nume, prenume
FROM pacienti
ORDER BY medic_id, nume, prenume;
```

### Rezultat

```
 medic_id |   nume   |  prenume
----------+----------+------------
        1 | Avram    | Constantin
        1 | Barbu    | Lucia
        1 | Matei    | Ion
        1 | Rusu     | Elena
        2 | Ciobanu  | Vasile
        2 | Lungu    | Ana
        2 | Stan     | Ioana
        2 | Toma     | Gabriela
        3 | Dumitru  | Mihai
        3 | Munteanu | Gheorghe
(10 rows)
```

## 7.4 Filtrarea rândurilor: WHERE

### Teorie

Clauza `WHERE` păstrează doar rândurile pentru care condiția este adevărată. O condiție care dă `NULL` (necunoscut) elimină rândul, la fel ca una falsă.

| Operator | Exemplu |
|---|---|
| `=`, `<>`, `<`, `>`, `<=`, `>=` | `valoare > 100` |
| `BETWEEN a AND b` | `valoare BETWEEN 60 AND 100` (capetele sunt incluse) |
| `IN (…)` | `cod IN ('BP_SYS', 'BP_DIA')` |
| `LIKE` / `ILIKE` | `nume ILIKE 'pop%'` (`ILIKE` ignoră diferența dintre literele mari și mici) |
| `IS NULL` / `IS NOT NULL` | `pacient_id IS NULL` |
| `AND`, `OR`, `NOT` | combinarea condițiilor; folosește paranteze când amesteci `AND` cu `OR` |

În `LIKE`, caracterul `%` înlocuiește orice șir de caractere (și șirul vid), iar `_` înlocuiește exact un caracter.

### În proiect

Pacienții al căror nume începe cu „m”, indiferent de majuscule, și dispozitivele din stoc sau inactive:

```sql
SELECT nume, prenume
FROM pacienti
WHERE nume ILIKE 'm%'
ORDER BY nume;

SELECT serie, model,
       CASE WHEN pacient_id IS NULL THEN 'in stoc' ELSE 'inactiv' END AS situatie
FROM dispozitive
WHERE pacient_id IS NULL OR NOT activ
ORDER BY serie;
```

O verificare rapidă a celor două reguli din tabel:

```sql
SELECT 'Popescu' LIKE 'pop%'   AS cu_like,
       'Popescu' ILIKE 'pop%'  AS cu_ilike,
       100 BETWEEN 60 AND 100  AS capat_inclus;
```

### Rezultat

```
   nume   | prenume
----------+----------
 Matei    | Ion
 Munteanu | Gheorghe
(2 rows)

    serie     |    model     | situatie
--------------+--------------+----------
 HM-CARD-0099 | CardioBand 2 | in stoc
(1 row)

 cu_like | cu_ilike | capat_inclus
---------+----------+--------------
 f       | t        | t
(1 row)
```

## 7.5 Lucrul cu timpul

### Teorie

Interogările pe măsurători filtrează aproape întotdeauna pe un interval de timp. Funcțiile și operatorii de bază:

| Expresie | Rezultat |
|---|---|
| `now()` | momentul curent (`timestamptz`) |
| `current_date` | data curentă |
| `now() - interval '24 hours'` | acum 24 de ore |
| `date_trunc('hour', masurat_la)` | momentul rotunjit în jos la oră (14:37 → 14:00) |
| `extract(hour FROM masurat_la)` | ora, ca număr |
| `age(data_nasterii)` | intervalul de la data nașterii până azi |
| `to_char(masurat_la, 'DD.MM.YYYY HH24:MI')` | formatare ca text |

Vârsta se calculează cu `age()`, nu prin scăderea anilor. `2026 − 1967 = 59` este greșit pentru cineva care își serbează ziua mai târziu în an.

### În proiect

Pacienții peste 65 de ani și pacienții cu vârsta între 40 și 60 de ani (inclusiv):

```sql
SELECT nume, prenume, data_nasterii,
       extract(year FROM age(data_nasterii)) AS varsta
FROM pacienti
WHERE age(data_nasterii) > interval '65 years'
ORDER BY data_nasterii;

SELECT nume, prenume, data_nasterii,
       extract(year FROM age(data_nasterii))::int AS varsta
FROM pacienti
WHERE age(data_nasterii) >= interval '40 years'
  AND age(data_nasterii) <  interval '61 years'
ORDER BY varsta;
```

Condiția `< interval '61 years'` include și pacienții care au 60 de ani și câteva luni. Un pacient care împlinește 61 de ani mâine are încă 60.

Valorile pulsului peste 100 la pacientul 1, în ultimele 24 de ore:

```sql
SELECT to_char(m.masurat_la, 'DD.MM HH24:MI') AS moment, m.valoare
FROM masuratori m
WHERE m.pacient_id = 1
  AND m.parametru_id = (SELECT id FROM parametri WHERE cod = 'HR')
  AND m.valoare > 100
  AND m.masurat_la >= now() - interval '24 hours'
ORDER BY m.masurat_la DESC;
```

Subinterogarea `(SELECT id FROM parametri WHERE cod = 'HR')` caută id-ul parametrului după cod. Astfel interogarea nu depinde de un număr scris „de mână”. Subinterogările se studiază în lucrarea 10.

### Rezultat

Rularea a fost făcută pe 10.12.2026. Vârstele și momentele tale vor fi altele.

```
   nume   | prenume  | data_nasterii | varsta
----------+----------+---------------+--------
 Munteanu | Gheorghe | 1945-09-18    |     81
 Matei    | Ion      | 1950-03-12    |     76
 Barbu    | Lucia    | 1955-12-12    |     70
 Lungu    | Ana      | 1958-02-01    |     68
(4 rows)

  nume   |  prenume   | data_nasterii | varsta
---------+------------+---------------+--------
 Stan    | Ioana      | 1980-05-05    |     46
 Toma    | Gabriela   | 1973-09-30    |     53
 Ciobanu | Vasile     | 1971-07-20    |     55
 Avram   | Constantin | 1967-04-15    |     59
(4 rows)

   moment    | valoare
-------------+---------
 10.12 10:00 |  120.00
(1 row)
```

> [!WARNING]
> **Orele afișate sunt decalate cu 2–3 ore**
>
> Fusul orar al sesiunii nu este `Europe/Bucharest`. Verifică cu `SHOW timezone;` și cu opțiunea `-c timezone=…` din `docker-compose.yml` ([Lucrarea 1](01-mediul-de-lucru.md)). În decembrie, ora României este `+02`; vara este `+03`.

## 7.6 Expresii condiționale: CASE

### Teorie

`CASE` calculează o valoare în funcție de condiții, ca un `if … else if … else` din programare. Condițiile se verifică în ordine. Prima adevărată dă rezultatul; dacă niciuna nu este adevărată, rezultatul vine din `ELSE` (sau este `NULL`, dacă `ELSE` lipsește).

### În proiect

Starea fiecărei valori a pacientului 2, față de intervalul normal al parametrului:

```sql
SELECT p.cod, m.valoare,
       CASE WHEN m.valoare < p.prag_min THEN 'SUB PRAG'
            WHEN m.valoare > p.prag_max THEN 'PESTE PRAG'
            ELSE 'normal'
       END AS stare
FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
WHERE m.pacient_id = 2
ORDER BY m.masurat_la DESC, m.id DESC
LIMIT 10;
```

`JOIN … ON` aduce pragurile parametrului lângă fiecare măsurătoare. Îl explicăm pe larg în lucrarea 8.

În [07_select.sql](../sql/interogari/07_select.sql), interogarea 6 păstrează doar valorile anormale din ultimele 48 de ore (`valoare NOT BETWEEN prag_min AND prag_max`). Ca urmare, `CASE`-ul ei are nevoie doar de două ramuri.

### Rezultat

```
  cod   | valoare | stare
--------+---------+--------
 SPO2   |   97.00 | normal
 BP_DIA |   73.00 | normal
 BP_SYS |  103.00 | normal
 HR     |   81.00 | normal
 SPO2   |   96.00 | normal
 BP_DIA |   72.00 | normal
 BP_SYS |  105.00 | normal
 HR     |   82.00 | normal
 SPO2   |  100.00 | normal
 BP_DIA |   73.00 | normal
(10 rows)
```

Interogarea 6 a găsit 73 de valori anormale în ultimele 48 de ore. Primele rânduri:

```
 pacient_id |  cod   | valoare |   moment    |   stare
------------+--------+---------+-------------+------------
          5 | SPO2   |   91.00 | 10.12 14:45 | SUB PRAG
          4 | BP_SYS |  145.00 | 10.12 14:15 | PESTE PRAG
          4 | TEMP   |   35.40 | 10.12 13:15 | SUB PRAG
          5 | BP_SYS |  152.00 | 10.12 12:45 | PESTE PRAG
...
(73 rows)
```

## 7.7 Paginarea rezultatelor

### Teorie

O aplicație web nu afișează 14 000 de rânduri deodată, ci câte o pagină. Pagina k (numărând de la 0), cu n rânduri pe pagină, se obține cu `LIMIT n OFFSET k·n`.

Ordinea trebuie să fie **strictă**: două rânduri nu pot avea aceeași poziție. Generatorul produce multe măsurători cu același `masurat_la` (toate sursele, la același moment). Cu `ORDER BY masurat_la`, un rând poate apărea pe două pagini sau pe niciuna. Adăugăm deci `id` ca ultim criteriu: este unic.

### În proiect

```sql
-- pagina a 3-a (k = 2), 5 randuri pe pagina
SELECT id, pacient_id, valoare, masurat_la
FROM masuratori
ORDER BY masurat_la DESC, id DESC
LIMIT 5 OFFSET 10;
```

În [07_select.sql](../sql/interogari/07_select.sql), interogarea 7 cere pagina a 4-a din măsurătorile pacientului 1, câte 25 pe pagină: `LIMIT 25 OFFSET 75`, adică `OFFSET = (pagina − 1) · 25`.

### Rezultat

```
  id  | pacient_id | valoare |       masurat_la
------+------------+---------+------------------------
 7425 |          1 |   69.00 | 2026-12-10 15:30:00+02
 6750 |          5 |  102.00 | 2026-12-10 15:30:00+02
 6075 |          4 |  103.00 | 2026-12-10 15:30:00+02
 5400 |          3 |  115.00 | 2026-12-10 15:30:00+02
 4725 |          2 |  103.00 | 2026-12-10 15:30:00+02
(5 rows)
```

Toate cele cinci rânduri au același moment. Ordinea lor este fixată numai de `id DESC`.

> [!NOTE]
> `OFFSET` mare înseamnă că serverul citește și aruncă toate rândurile dinaintea paginii. Pentru pagini foarte îndepărtate există paginarea „după cheie” (*keyset pagination*): `WHERE (masurat_la, id) < (:ultimul_moment, :ultimul_id)`. Pentru proiect, `LIMIT/OFFSET` este suficient.

## 7.8 Testează

```powershell
git switch --detach etapa-07
powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1
```

- Runner-ul rulează întâi scripturile `sql/0N_*.sql`, apoi fiecare fișier din `sql/interogari/`. O eroare de sintaxă în `07_select.sql` apare ca `[ESEC]`.
- [tests/general/07_select.sql](../tests/general/07_select.sql) verifică, pentru orice variantă:
  - fișierul conține cel puțin 7 interogări;
  - interogările folosesc elementele lucrării: `WHERE`, `ORDER BY`, `LIMIT`, `OFFSET`, `CASE`, `LIKE`, `to_char`, `age(`, `interval`.
- [tests/referinta/07_select.sql](../tests/referinta/07_select.sql) verifică pe exemplul cardiac:
  - repartiția pacienților pe medici: 4, 4 și 2;
  - `ILIKE 'm%'` găsește 2 pacienți, iar `LIKE 'm%'` niciunul;
  - singurul dispozitiv din stoc este `HM-CARD-0099`;
  - `BETWEEN` include capetele;
  - paginarea cu ordine strictă parcurge toate măsurătorile pacientului 1, fiecare exact o dată.

```
  [OK]   sql/interogari/07_select.sql
...
  [OK]   tests/general/07_select.sql
...
  [OK]   tests/referinta/07_select.sql
TOATE TESTELE AU TRECUT.
```

## 7.9 Lucrează singur

> [!TIP]
> **Temă pe proiectul propriu**
>
> Scrie în `sql/interogari/07_select.sql` interogări pentru:
>
> - pacienții fiecărui medic, ordonați după nume (folosind direct `medic_id`);
> - pacienții cu vârsta între 40 și 60 de ani, cu vârsta calculată;
> - pacienții al căror nume începe cu o literă dată, fără a ține cont de literele mari și mici;
> - dispozitivele din stoc și dispozitivele inactive;
> - ultimele 20 de valori ale unui parametru pentru un pacient, cu momentul formatat `DD.MM.YYYY HH24:MI`;
> - valorile din afara intervalului normal din ultimele 48 de ore, cu o coloană de stare calculată cu `CASE`;
> - pagina a 4-a din măsurătorile unui pacient, câte 25 pe pagină;
> - două interogări specifice extensiei tale.

> [!IMPORTANT]
> **Livrabil**
>
> `sql/interogari/07_select.sql`: cel puțin 9 interogări, fiecare precedată de un comentariu care spune ce întoarce. Scriptul rulează fără erori după `01`–`03`.

Soluția de referință pentru primele 7 interogări este [sql/interogari/07_select.sql](../sql/interogari/07_select.sql). Interogările extensiei E3 sunt în [solutii/E3/07-interogari-select.md](../solutii/E3/07-interogari-select.md).

Următoarea etapă: pornind de la `etapa-07`, scrie interogări care combină mai multe tabele (`JOIN`) în `sql/interogari/08_join.sql`. Verifică apoi cu testele din `etapa-08`.

## 7.10 Întrebări de verificare

1. De ce, la paginare, sortarea trebuie făcută după un criteriu unic?
2. Ce diferență este între `LIKE` și `ILIKE`?
3. Includ capetele intervalului `BETWEEN 60 AND 100`?

<details>
<summary>Răspunsuri</summary>

**1.** Fără `ORDER BY`, sau cu un criteriu care se repetă, ordinea rândurilor cu aceeași valoare nu este garantată și poate diferi de la o execuție la alta. Generatorul produce multe măsurători cu același `masurat_la` (toate sursele, la același moment). Cu `ORDER BY masurat_la`, o măsurătoare poate apărea pe pagina 2 și din nou pe pagina 3, iar alta pe niciuna. Un criteriu unic adăugat la final (`ORDER BY masurat_la DESC, id DESC`) face ordinea complet determinată, deci paginile nu se suprapun și nu au goluri. Testul de referință al etapei verifică exact acest lucru.

**2.** `LIKE` ține cont de literele mari și mici: `nume LIKE 'pop%'` nu găsește „Popescu”. `ILIKE` (specific PostgreSQL) le ignoră: `nume ILIKE 'pop%'` găsește „Popescu”, „POPESCU” și „popescu”. Varianta standard SQL, care funcționează în orice bază de date, este `upper(nume) LIKE upper('pop%')`.

**3.** Da. `valoare BETWEEN 60 AND 100` este echivalent cu `valoare >= 60 AND valoare <= 100`. De aceea, la verificarea pragurilor, un puls de exact 100 este considerat normal.

</details>

## 7.11 Ce s-a schimbat

```powershell
git diff --stat etapa-06 etapa-07
```

Etapa adaugă:
- folderul `sql/interogari/` cu primul script, `07_select.sql`;
- testele `tests/general/07_select.sql` și `tests/referinta/07_select.sql`;
- lecția de față și soluția E.7.
