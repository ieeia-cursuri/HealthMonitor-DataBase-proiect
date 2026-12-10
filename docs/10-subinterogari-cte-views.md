# Lucrarea 10 – Subinterogări, CTE și view-uri

## 10.1 Obiectivul etapei

Scrii două fișiere:
- [sql/04_views.sql](../sql/04_views.sql): view-urile pe care le va folosi aplicația web;
- [sql/interogari/10_subinterogari.sql](../sql/interogari/10_subinterogari.sql): interogări cu subinterogări și CTE-uri.

Înveți să pui o interogare în interiorul alteia (`IN`, `EXISTS`, subinterogare în `SELECT`), să structurezi o interogare lungă în pași cu nume (`WITH`) și să salvezi interogările importante în baza de date, ca view-uri sau view-uri materializate. View-urile sunt „interfața” bazei de date către aplicațiile care o folosesc.

## 10.2 Ce trebuie să știi dinainte

- `JOIN`, `LEFT JOIN`: [Lucrarea 8](08-interogari-join.md).
- `GROUP BY`, `FILTER`, funcțiile de grup: [Lucrarea 9](09-agregare.md).
- Primul CTE l-ai văzut deja în generator: [Lucrarea 6](06-generator-masuratori.md), secțiunea 6.6.

## 10.3 Subinterogări: IN și EXISTS

### Teorie

O **subinterogare** este un `SELECT` scris între paranteze, în interiorul altei interogări. Poate apărea:
- în `WHERE`, ca listă de valori (`id IN (SELECT …)`) sau ca test de existență (`EXISTS (SELECT …)`);
- în `SELECT`, ca valoare calculată pentru fiecare rând (o singură valoare: *subinterogare scalară*);
- în `FROM`, ca tabel temporar.

O subinterogare **corelată** folosește coloane din interogarea exterioară (`WHERE m.pacient_id = pc.id`). Ea se evaluează, logic, pentru fiecare rând exterior.

`EXISTS` întoarce adevărat dacă subinterogarea găsește măcar un rând și se oprește la primul găsit. `NOT EXISTS` este forma sigură a negației.

### În proiect

Pacienții care au avut cel puțin o alarmă `PESTE_PRAG` în ultimele 24 de ore:

```sql
SELECT pc.nume, pc.prenume
FROM pacienti pc
WHERE EXISTS (SELECT 1
              FROM masuratori m JOIN alarme a ON a.masuratoare_id = m.id
              WHERE m.pacient_id = pc.id
                AND a.tip = 'PESTE_PRAG'
                AND m.masurat_la >= now() - interval '24 hours');
```

Pacienții fără nicio valoare anormală în ultimele 3 zile (interogarea 3 din [10_subinterogari.sql](../sql/interogari/10_subinterogari.sql)):

```sql
SELECT pc.id, pc.nume, pc.prenume
FROM pacienti pc
WHERE NOT EXISTS (
    SELECT 1
    FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
    WHERE m.pacient_id = pc.id
      AND m.masurat_la >= now() - interval '3 days'
      AND m.valoare NOT BETWEEN p.prag_min AND p.prag_max)
ORDER BY pc.id;
```

### Rezultat

Prima interogare întoarce deocamdată 0 rânduri: tabelul `alarme` se umple abia în lucrarea 12.

```
 id |  nume   |  prenume
----+---------+------------
  6 | Stan    | Ioana
  7 | Dumitru | Mihai
  8 | Avram   | Constantin
  9 | Toma    | Gabriela
 10 | Barbu   | Lucia
(5 rows)
```

Rezultatul celei de-a doua merită citit atent. Apar exact pacienții **fără nicio măsurătoare**: pentru ei, `NOT EXISTS` este adevărat. Toți pacienții monitorizați au avut măcar o valoare anormală în 3 zile. Dacă vrei doar pacienții monitorizați, adaugă condiția `AND EXISTS (SELECT 1 FROM masuratori m WHERE m.pacient_id = pc.id)`.

> [!WARNING]
> **NOT IN și NULL**
>
> Dacă subinterogarea dintr-un `NOT IN` întoarce și un `NULL`, condiția nu mai este adevărată pentru niciun rând. Exemplu: `3 NOT IN (1, NULL)` înseamnă `3 <> 1 AND 3 <> NULL`, adică `true AND NULL`, adică `NULL`. Rândul dispare. Pentru negație, folosește `NOT EXISTS`.

## 10.4 Subinterogări în SELECT și LATERAL

### Teorie

O subinterogare scalară în `SELECT` calculează o valoare pentru fiecare rând: numărul de dispozitive ale pacientului, data ultimei consultații. Este adesea mai ușor de citit decât un `JOIN` cu `GROUP BY` și evită înmulțirea rândurilor din lucrarea 8.

`CROSS JOIN LATERAL (SELECT …)` este o subinterogare în `FROM` care poate folosi coloanele tabelelor din stânga. Rezultatul ei poate fi refolosit, cu un nume, în restul interogării.

### În proiect

Ultima consultație a fiecărui pacient și numărul de alarme apărute de atunci (interogarea 4):

```sql
SELECT pc.id, pc.nume, uc.ultima,
       (SELECT count(*)
        FROM alarme a JOIN masuratori m ON m.id = a.masuratoare_id
        WHERE m.pacient_id = pc.id AND a.generata_la > uc.ultima) AS alarme_de_atunci
FROM pacienti pc
CROSS JOIN LATERAL (SELECT max(c.data_consultatie) AS ultima
                    FROM consultatii c WHERE c.pacient_id = pc.id) uc
WHERE uc.ultima IS NOT NULL
ORDER BY alarme_de_atunci DESC, pc.id;
```

`uc.ultima` este calculat o singură dată, în `LATERAL`. Apoi este folosit de două ori: în subinterogarea din `SELECT` și în `WHERE`.

### Rezultat

```
 id |   nume   |            ultima             | alarme_de_atunci
----+----------+-------------------------------+------------------
  1 | Matei    | 2027-09-01 10:00:00+03        |                0
  2 | Rusu     | 2027-09-01 11:30:00+03        |                0
  3 | Ciobanu  | 2026-12-05 15:42:43.266669+02 |                0
  4 | Lungu    | 2027-09-05 09:15:00+03        |                0
  5 | Munteanu | 2026-12-08 15:42:43.266669+02 |                0
(5 rows)
```

> [!NOTE]
> Consultațiile 1–3 din [sql/02_seed.sql](../sql/02_seed.sql) au date fixe, din septembrie 2027 (calendarul îndrumarului). Dacă rulezi înainte de acea dată, ele sunt „în viitor”. Consultațiile 4 și 5 sunt relative la `now()`. De aceea au o fracțiune de secundă.

## 10.5 CTE: clauza WITH

### Teorie

Un **CTE** (*Common Table Expression*) dă nume unei interogări intermediare: `WITH nume AS (SELECT …)`. Interogarea principală o folosește apoi ca pe un tabel, de câte ori are nevoie. Mai multe CTE-uri se înlănțuie, separate prin virgulă: fiecare îl poate folosi pe cel dinainte. O interogare lungă se citește astfel de sus în jos, ca pașii unui algoritm.

### În proiect

Pacienții cu pulsul mediu peste media pulsului tuturor pacienților. CTE-ul `puls` este folosit de două ori:

```sql
WITH puls AS (
    SELECT m.pacient_id, avg(m.valoare) AS medie
    FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
    WHERE p.cod = 'HR'
    GROUP BY m.pacient_id
)
SELECT pc.nume, round(puls.medie, 1) AS medie_puls
FROM puls JOIN pacienti pc ON pc.id = puls.pacient_id
WHERE puls.medie > (SELECT avg(medie) FROM puls)
ORDER BY medie_puls DESC;
```

Interogarea 6 din [10_subinterogari.sql](../sql/interogari/10_subinterogari.sql) înlănțuie trei CTE-uri: `puls` (datele brute) → `medii` (media pe ultimele 24 de ore și pe restul săptămânii) → `variatie` (diferența procentuală).

### Rezultat

```
   nume   | medie_puls
----------+------------
 Ciobanu  |       80.3
 Rusu     |       80.2
 Munteanu |       80.1
(3 rows)

 pacient_id | medie_24h | medie_anterioara | variatie_pct |   nume   | prenume
------------+-----------+------------------+--------------+----------+----------
          2 |      81.3 |             80.0 |          1.6 | Rusu     | Elena
          3 |      80.9 |             80.2 |          0.9 | Ciobanu  | Vasile
          4 |      79.6 |             80.0 |         -0.5 | Lungu    | Ana
          1 |      79.1 |             80.2 |         -1.4 | Matei    | Ion
          5 |      79.1 |             80.3 |         -1.4 | Munteanu | Gheorghe
(5 rows)
```

Pe date generate cu aceeași regulă pentru toți pacienții, variațiile sunt mici, sub 2%. Pe date reale (sau cu extensia din tema lucrării 6), un pacient care se agravează ar ieși în evidență pe primul rând.

## 10.6 View-uri

### Teorie

Un **view** este o interogare salvată în baza de date, sub un nume. Se folosește ca un tabel, dar nu stochează date: la fiecare citire, interogarea se execută din nou, deci rezultatul este mereu la zi.

View-urile sunt foarte utile pentru aplicații. Un server web citește `v_ultima_masurare` printr-un simplu `SELECT … WHERE pacient_id = …`, fără să cunoască detaliile din spate. Interogarea complicată este scrisă și testată o singură dată, în baza de date.

### În proiect

[sql/04_views.sql](../sql/04_views.sql) conține cele trei view-uri din Anexa A a îndrumarului, plus fișa pacientului:

| View | Ce întoarce | Folosit de |
|---|---|---|
| `v_ultima_masurare` | ultima valoare a fiecărui parametru, pentru fiecare pacient, cu starea ei | ecranul de monitorizare |
| `v_statistici_zilnice` | minim, maxim, medie, abatere și numărul de valori anormale, pe zi | graficele |
| `v_alarme_active` | alarmele neconfirmate, cu tot contextul necesar medicului | lista de alarme |
| `v_fisa_pacient` | date personale, medic, numărul de dispozitive, ultima consultație | pagina pacientului |

```sql
CREATE OR REPLACE VIEW v_ultima_masurare AS
SELECT DISTINCT ON (m.pacient_id, m.parametru_id)
       m.pacient_id, pc.nume || ' ' || pc.prenume AS pacient,
       p.cod, p.denumire, p.unitate,
       m.valoare, m.masurat_la,
       CASE WHEN m.valoare < p.prag_min THEN 'SUB_PRAG'
            WHEN m.valoare > p.prag_max THEN 'PESTE_PRAG'
            ELSE 'NORMAL' END AS stare
FROM masuratori m
JOIN parametri p  ON p.id  = m.parametru_id
JOIN pacienti  pc ON pc.id = m.pacient_id
ORDER BY m.pacient_id, m.parametru_id, m.masurat_la DESC;
```

```sql
SELECT cod, valoare, unitate, masurat_la, stare
FROM v_ultima_masurare
WHERE pacient_id = 1
ORDER BY cod;
```

`CREATE OR REPLACE VIEW` face scriptul idempotent: îl poți rula de mai multe ori. La rularea lui `01_schema.sql`, `DROP TABLE … CASCADE` șterge și view-urile care depind de tabele. De aceea `04_views.sql` se rulează întotdeauna după `01`–`03`.

> [!NOTE]
> `DISTINCT ON (a, b)` este o extensie PostgreSQL. Păstrează **primul** rând din fiecare grup (a, b), în ordinea dată de `ORDER BY`. Pentru că sortăm descrescător după `masurat_la`, primul rând este ultima măsurătoare. Lucrarea 11 arată soluția standard SQL, cu `row_number()`.

### Rezultat

```
  cod   | valoare | unitate |       masurat_la       | stare
--------+---------+---------+------------------------+--------
 BP_DIA |   69.00 | mmHg    | 2026-12-10 15:30:00+02 | NORMAL
 BP_SYS |  114.00 | mmHg    | 2026-12-10 15:30:00+02 | NORMAL
 HR     |   70.00 | bpm     | 2026-12-10 15:30:00+02 | NORMAL
 SPO2   |   95.00 | %       | 2026-12-10 15:30:00+02 | NORMAL
(4 rows)
```

Fișa pacienților, citită din `v_fisa_pacient` (interogarea 2):

```
 id |   nume   |  prenume   | varsta |     medic      | nr_dispozitive |      ultima_consultatie
----+----------+------------+--------+----------------+----------------+-------------------------------
  1 | Matei    | Ion        |     76 | Popescu Andrei |              1 | 2027-09-01 10:00:00+03
  2 | Rusu     | Elena      |     64 | Popescu Andrei |              1 | 2027-09-01 11:30:00+03
  3 | Ciobanu  | Vasile     |     55 | Ionescu Maria  |              1 | 2026-12-05 15:42:43.266669+02
  4 | Lungu    | Ana        |     68 | Ionescu Maria  |              2 | 2027-09-05 09:15:00+03
...
 10 | Barbu    | Lucia      |     70 | Popescu Andrei |              0 |
(10 rows)
```

## 10.7 View-uri materializate

### Teorie

Un **view materializat** stochează rezultatul pe disc. Citirea lui este foarte rapidă, dar datele rămân „înghețate” până la următorul `REFRESH MATERIALIZED VIEW`. Se potrivește pentru rapoarte costisitoare pe date care nu se mai schimbă, cum sunt statisticile pe zile încheiate.

### În proiect

La sfârșitul [sql/04_views.sql](../sql/04_views.sql):

```sql
DROP MATERIALIZED VIEW IF EXISTS mv_statistici_zilnice;
CREATE MATERIALIZED VIEW mv_statistici_zilnice AS
SELECT * FROM v_statistici_zilnice;
```

Pentru a aduce datele la zi (de exemplu, o dată pe noapte):

```sql
REFRESH MATERIALIZED VIEW mv_statistici_zilnice;
```

### Rezultat

Temperatura pacientei 4, pe zile, citită din view-ul materializat (interogarea 7):

```
     zi     | cod  | nr_valori | medie | nr_anormale
------------+------+-----------+-------+-------------
 2026-12-03 | TEMP |        36 | 36.58 |           1
 2026-12-04 | TEMP |        96 | 36.80 |           0
 2026-12-05 | TEMP |        96 | 36.81 |           1
 2026-12-06 | TEMP |        96 | 36.80 |           2
 2026-12-07 | TEMP |        96 | 36.75 |           4
 2026-12-08 | TEMP |        96 | 36.79 |           0
 2026-12-09 | TEMP |        96 | 36.79 |           2
 2026-12-10 | TEMP |        63 | 36.87 |           2
(8 rows)
```

Zilele complete au 96 de valori (24 × 4). Prima și ultima zi sunt parțiale, pentru că fereastra generatorului începe și se termină în mijlocul unei zile.

## 10.8 Testează

```powershell
git switch --detach etapa-10
powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1
```

Runner-ul rulează acum și `sql/04_views.sql`, de două ori, după `01`–`03`.

- [tests/general/10_views.sql](../tests/general/10_views.sql) verifică, pentru orice variantă:
  - cele patru view-uri și cel puțin un view materializat există;
  - `v_ultima_masurare` are câte un rând pe pereche pacient–parametru și chiar ultima valoare;
  - `v_statistici_zilnice` acoperă toate măsurătorile;
  - `v_fisa_pacient` are câte un rând pentru fiecare pacient;
  - `10_subinterogari.sql` folosește `EXISTS` și două CTE-uri înlănțuite.
- [tests/referinta/10_views.sql](../tests/referinta/10_views.sql) verifică pe exemplul cardiac:
  - conținutul view-urilor (21 de ultime valori, 6 dispozitive, 5 pacienți cu consultații);
  - view-ul materializat este identic cu sursa lui;
  - `NOT EXISTS` întoarce pacienții 6–10;
  - capcana `NOT IN` cu `NULL`.

```
  [OK]   sql/04_views.sql
...
  [OK]   sql/interogari/10_subinterogari.sql
...
  [OK]   tests/general/10_views.sql
...
  [OK]   tests/referinta/10_views.sql
TOATE TESTELE AU TRECUT.
```

## 10.9 Lucrează singur

> [!TIP]
> **Temă pe proiectul propriu**
>
> Scrie `sql/04_views.sql` și `sql/interogari/10_subinterogari.sql`:
>
> - cele trei view-uri din exemplu, adaptate variantei tale;
> - un view `v_fisa_pacient` (date personale, medic, numărul de dispozitive, data ultimei consultații), care va alimenta pagina pacientului din aplicația web;
> - pacienții care nu au avut nicio valoare anormală în ultimele 3 zile (`NOT EXISTS`);
> - pentru fiecare pacient, ultima consultație și numărul de alarme apărute de atunci (subinterogare în `SELECT`);
> - o interogare cu cel puțin două CTE-uri înlănțuite;
> - un view materializat pentru un raport al extensiei.

> [!IMPORTANT]
> **Livrabil**
>
> `sql/04_views.sql` rulează fără erori după `01`–`03` și poate fi rulat de mai multe ori.

Soluția de referință: [sql/04_views.sql](../sql/04_views.sql) și [sql/interogari/10_subinterogari.sql](../sql/interogari/10_subinterogari.sql). View-ul materializat al extensiei E3 este în [solutii/E3/10-subinterogari-cte-views.md](../solutii/E3/10-subinterogari-cte-views.md).

Următoarea etapă: pornind de la `etapa-10`, analizează seriile de timp cu funcții fereastră în `sql/interogari/11_ferestre.sql`. Verifică apoi cu testele din `etapa-11`.

## 10.10 Întrebări de verificare

1. Care este diferența dintre un view și un view materializat? Când alegi fiecare variantă?
2. De ce este util pentru aplicația web ca rapoartele să fie view-uri în baza de date?
3. Rescrie interogarea cu `EXISTS` din secțiunea 10.3 folosind `IN`.

<details>
<summary>Răspunsuri</summary>

**1.** Un **view** stochează doar interogarea. La fiecare citire, interogarea se execută din nou: datele sunt întotdeauna la zi, dar costul este plătit la fiecare citire. Un **view materializat** stochează rezultatul. Citirea este foarte rapidă, dar datele rămân cele de la ultimul `REFRESH MATERIALIZED VIEW`.

Alegem view-ul pentru date care trebuie să fie actuale și pentru interogări rapide: ultima valoare, alarmele active. Alegem view-ul materializat pentru rapoarte costisitoare pe date care nu se mai schimbă, sau la care o mică întârziere este acceptabilă: statistici pe zile încheiate, rapoarte lunare. Reîmprospătarea se programează, de exemplu, o dată pe noapte.

**2.** Interogarea complicată este scrisă și testată **o singură dată**, în baza de date. Aplicația citește view-ul printr-un simplu `SELECT … WHERE pacient_id = …`. Avantajele:
- mai multe aplicații (interfața web, un raport, un export) folosesc același calcul, deci rezultatele sunt identice;
- dacă structura tabelelor se schimbă, se modifică doar definiția view-ului, nu și codul aplicațiilor;
- view-ul poate primi drepturi separate: utilizatorul de raportare vede doar view-urile, nu și tabelele (lucrarea 13).

Aplicația web HealthMonitor citește exact astfel `v_ultima_masurare`, `v_statistici_zilnice` și `v_alarme_active`.

**3.**

```sql
SELECT pc.nume, pc.prenume
FROM pacienti pc
WHERE pc.id IN (SELECT m.pacient_id
                FROM masuratori m JOIN alarme a ON a.masuratoare_id = m.id
                WHERE a.tip = 'PESTE_PRAG'
                  AND m.masurat_la >= now() - interval '24 hours');
```

Subinterogarea nu mai este corelată (nu folosește `pc.id`). Ea întoarce lista pacienților cu alarme, iar `IN` verifică apartenența la listă. Ambele variante întorc aceiași pacienți. Diferența apare la `NOT IN`: dacă subinterogarea întoarce și un `NULL`, `NOT IN` nu mai găsește niciun rând. De aceea, pentru negație se preferă `NOT EXISTS`.

</details>

## 10.11 Ce s-a schimbat

```powershell
git diff --stat etapa-09 etapa-10
```

Etapa adaugă:
- scripturile `sql/04_views.sql` și `sql/interogari/10_subinterogari.sql`;
- testele `tests/general/10_views.sql` și `tests/referinta/10_views.sql`;
- lecția de față și soluția E.10.

Conține și o corectură în soluția E.9: episodul de criză din varianta E3 este al pacientei 2, nu al pacientului 1.
