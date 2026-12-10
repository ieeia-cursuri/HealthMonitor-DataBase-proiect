# Lucrarea 11 – Funcții fereastră pentru serii de timp

## 11.1 Obiectivul etapei

Scrii [sql/interogari/11_ferestre.sql](../sql/interogari/11_ferestre.sql): analize pe seriile de timp ale pacienților. Înveți diferența dintre agregare (care reduce rândurile) și funcțiile fereastră (care le păstrează). Calculezi variația față de valoarea anterioară (`lag`) și media mobilă, faci clasamente pe grupuri (`row_number`, `rank`) și detectezi episoade de valori anormale consecutive.

## 11.2 Ce trebuie să știi dinainte

- Funcțiile de grup și `GROUP BY`: [Lucrarea 9](09-agregare.md).
- CTE-urile și view-ul `v_ultima_masurare` (cu `DISTINCT ON`): [Lucrarea 10](10-subinterogari-cte-views.md).
- Seriile generate: o valoare la 15 minute, 21 de serii (pacient, parametru): [Lucrarea 6](06-generator-masuratori.md).

## 11.3 Ideea de fereastră

### Teorie

O **funcție fereastră** (*window function*) calculează o valoare pentru fiecare rând, folosind un set de rânduri „vecine”: **fereastra**. Fereastra se definește cu `OVER (…)`:

- `PARTITION BY` împarte rândurile în grupuri independente (de exemplu, câte unul pentru fiecare pacient și parametru). Fereastra unui rând nu iese din partiția lui.
- `ORDER BY` ordonează rândurile în partiție (de exemplu, după moment).
- `ROWS …` sau `RANGE …` (cadrul, *frame*) spune câți vecini intră în calcul: `ROWS BETWEEN 3 PRECEDING AND CURRENT ROW` înseamnă rândul curent și cele 3 dinaintea lui.

Spre deosebire de `GROUP BY`, rândurile **nu se comasează**. Fiecare măsurătoare rămâne în rezultat, dar „vede” și vecinii ei.

Când aceeași fereastră se folosește de mai multe ori, ea primește un nume: `WINDOW w AS (…)`, apoi `OVER w`.

### În proiect

```sql
-- 675 de randuri pentru fiecare pacient: valoarea si media pulsului, pe acelasi rand
SELECT pacient_id, masurat_la, valoare,
       avg(valoare) OVER (PARTITION BY pacient_id) AS medie_pacient
FROM masuratori
WHERE parametru_id = 1;
```

Cu `GROUP BY pacient_id`, aceeași medie ar fi dat 5 rânduri, câte unul pe pacient. Cu `OVER (PARTITION BY pacient_id)` rămân toate cele 3 375 de rânduri, fiecare cu media pacientului lui.

### Rezultat

Funcțiile fereastră se calculează după `WHERE`, `GROUP BY` și `HAVING`, dar înainte de `ORDER BY` și `LIMIT`. De aceea nu pot apărea în `WHERE`. Pentru a filtra după rezultatul lor, interogarea se pune într-o subinterogare sau într-un CTE (secțiunea 11.5).

## 11.4 LAG și media mobilă

### Teorie

- `lag(valoare)` întoarce valoarea rândului **anterior** din partiție. Pe primul rând întoarce `NULL`. Perechea ei este `lead(valoare)`, rândul **următor**.
- `avg(valoare) OVER (… ROWS BETWEEN k PRECEDING AND CURRENT ROW)` este **media mobilă** pe ultimele k + 1 valori.
- `RANGE BETWEEN interval '2 hours' PRECEDING AND CURRENT ROW` alege vecinii după **timp**, nu după număr. Diferența contează când lipsesc valori, de exemplu în timpul unei pene de transmisie.

### În proiect

Variația față de valoarea anterioară și media pe ultima oră, pentru pulsul pacientului 1:

```sql
SELECT masurat_la, valoare,
       valoare - lag(valoare) OVER w AS variatie,
       round(avg(valoare) OVER (w ROWS BETWEEN 3 PRECEDING AND CURRENT ROW), 1) AS medie_mobila_1h
FROM masuratori
WHERE pacient_id = 1 AND parametru_id = 1
WINDOW w AS (ORDER BY masurat_la)
ORDER BY masurat_la DESC
LIMIT 8;
```

Interogarea 2 din [11_ferestre.sql](../sql/interogari/11_ferestre.sql) calculează media mobilă pe 2 ore, cu `RANGE`.

### Rezultat

```
       masurat_la       | valoare | variatie | medie_mobila_1h
------------------------+---------+----------+-----------------
 2026-12-10 15:30:00+02 |   70.00 |    -5.00 |            74.3
 2026-12-10 15:15:00+02 |   75.00 |     5.00 |            74.3
 2026-12-10 15:00:00+02 |   70.00 |   -12.00 |            75.0
 2026-12-10 14:45:00+02 |   82.00 |    12.00 |            75.3
 2026-12-10 14:30:00+02 |   70.00 |    -8.00 |            74.0
 2026-12-10 14:15:00+02 |   78.00 |     7.00 |            77.0
 2026-12-10 14:00:00+02 |   71.00 |    -6.00 |            76.5
 2026-12-10 13:45:00+02 |   77.00 |    -5.00 |            77.3
(8 rows)
```

Cu o valoare la 15 minute, rândul curent și cele 3 anterioare acoperă o oră. Media mobilă netezește zgomotul. O variație bruscă poate fi semnalată chiar dacă valoarea este încă în intervalul normal.

Media mobilă pe 2 ore arată efectul unei valori anormale izolate: pulsul de 38 bpm de la 12:15 coboară media cu 9 bpm, iar după 2 ore valoarea iese din fereastră.

```
       masurat_la       | valoare | medie_mobila_2h
------------------------+---------+-----------------
 2026-12-10 12:00:00+02 |   86.00 |            89.1
 2026-12-10 12:15:00+02 |   38.00 |            80.0
 2026-12-10 12:30:00+02 |   72.00 |            79.1
...
 2026-12-10 14:15:00+02 |   78.00 |            72.4
 2026-12-10 14:30:00+02 |   70.00 |            76.0
```

> [!NOTE]
> Interogarea 3 caută „salturile”: variațiile mai mari de 20% din lățimea intervalului normal (8 bpm la puls). Pe datele de referință găsește 465 de rânduri din aproape 2 000 în ultimele 24 de ore. Pragul este prea mic pentru zgomotul generatorului, care poate ajunge singur la ±0,4·semi, adică ±20% din lățime, deci la o diferență de până la 40% între două valori succesive. Cu pragul de 40% rămân 96 de rânduri. Un prag se alege întotdeauna după ce te uiți la date.

## 11.5 Clasamente: row_number și rank

### Teorie

| Funcție | Valori la egalitate | Exemplu pentru 5, 3, 3, 1 |
|---|---|---|
| `row_number()` | numere diferite, ordinea între egali este arbitrară | 1, 2, 3, 4 |
| `rank()` | același loc, apoi un gol | 1, 2, 2, 4 |
| `dense_rank()` | același loc, fără gol | 1, 2, 2, 3 |

„Primele N din fiecare grup” se rezolvă cu `row_number() OVER (PARTITION BY grup ORDER BY …)` într-o subinterogare, apoi `WHERE rn <= N` în interogarea exterioară.

### În proiect

Cele mai mari 3 valori ale tensiunii sistolice, pentru fiecare pacient:

```sql
SELECT * FROM (
    SELECT pacient_id, valoare, masurat_la,
           row_number() OVER (PARTITION BY pacient_id
                              ORDER BY valoare DESC, masurat_la DESC) AS rn
    FROM masuratori
    WHERE parametru_id = 2
) t
WHERE rn <= 3
ORDER BY pacient_id, rn;
```

Interogarea 1 din [11_ferestre.sql](../sql/interogari/11_ferestre.sql) rescrie `v_ultima_masurare` cu `row_number()` în loc de `DISTINCT ON` și compară cele două variante cu `EXCEPT`. Interogarea 4 face clasamentul pacienților după procentul de valori anormale, cu `rank()`.

### Rezultat

```
 pacient_id | valoare |       masurat_la       | rn
------------+---------+------------------------+----
          1 |  160.00 | 2026-12-08 22:15:00+02 |  1
          1 |  157.00 | 2026-12-08 10:45:00+02 |  2
          1 |  156.00 | 2026-12-09 13:15:00+02 |  3
          2 |  167.00 | 2026-12-06 18:15:00+02 |  1
...
          5 |  154.00 | 2026-12-09 00:00:00+02 |  3
(15 rows)

 pacient_id | procent | loc
------------+---------+-----
          2 |    1.83 |   1
          5 |    1.79 |   2
          3 |    1.64 |   3
          4 |    1.34 |   4
          1 |    1.12 |   5
(5 rows)
```

Comparația de la interogarea 1 întoarce 0 rânduri: cele două variante dau exact același rezultat.

## 11.6 Episoade: valori anormale consecutive

### Teorie

O singură valoare anormală poate fi o eroare de citire. Mai multe valori anormale **consecutive** formează un episod clinic. Tehnica se numește „*gaps and islands*” (goluri și insule).

Numerotăm rândurile de două ori:
- `rn1`: numărul de ordine printre toate măsurătorile seriei;
- `rn2`: numărul de ordine printre măsurătorile cu aceeași stare (normală sau anormală).

Pe o secvență continuă de rânduri anormale, ambele cresc cu 1 la fiecare rând, deci diferența `rn1 − rn2` rămâne constantă. Ea identifică episodul. Gruparea după această diferență dă câte un rând pentru fiecare episod.

```
 t  stare    rn1  rn2  rn1-rn2
 1  normal    1    1    0
 2  anormal   2    1    1   <- episodul 1
 3  anormal   3    2    1   <-
 4  normal    4    2    2
 5  anormal   5    3    2   <- episodul 2
 6  anormal   6    4    2   <-
 7  anormal   7    5    2   <-
```

### În proiect

```sql
WITH marcat AS (
    SELECT m.pacient_id, m.parametru_id, m.masurat_la,
           (m.valoare NOT BETWEEN p.prag_min AND p.prag_max) AS anormal
    FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
),
grupat AS (
    SELECT *,
           row_number() OVER (PARTITION BY pacient_id, parametru_id ORDER BY masurat_la)
         - row_number() OVER (PARTITION BY pacient_id, parametru_id, anormal ORDER BY masurat_la) AS grp
    FROM marcat
)
SELECT pacient_id, parametru_id,
       min(masurat_la) AS inceput, max(masurat_la) AS sfarsit, count(*) AS nr_valori
FROM grupat
WHERE anormal
GROUP BY pacient_id, parametru_id, grp
HAVING count(*) >= 2
ORDER BY nr_valori DESC, inceput;
```

Interogarea 5 din [11_ferestre.sql](../sql/interogari/11_ferestre.sql) caută episoadele de cel puțin 3 valori.

### Rezultat

```
 pacient_id | parametru_id |        inceput         |        sfarsit         | nr_valori
------------+--------------+------------------------+------------------------+-----------
          3 |            2 | 2026-12-05 01:45:00+02 | 2026-12-05 02:00:00+02 |         2
          3 |            1 | 2026-12-08 21:30:00+02 | 2026-12-08 21:45:00+02 |         2
          2 |            1 | 2026-12-09 16:30:00+02 | 2026-12-09 16:45:00+02 |         2
(3 rows)
```

Pe datele de referință apar doar „episoade” de câte 2 valori, iar interogarea 5 (minim 3) nu găsește nimic. Este de așteptat: anomaliile aleatoare de 2% apar aproape întotdeauna izolat. Cu un episod de criză introdus în generator (tema lucrării 6), interogarea îl găsește exact. Vezi soluția E3.

> [!NOTE]
> **Întrebare**
>
> Rulează doar CTE-ul `grupat` pentru un pacient și un parametru și urmărește cum se schimbă coloana `grp`. De ce rămâne constantă pe durata unui episod?

## 11.7 Pauzele dintre transmisii

### Teorie

`lag()` aplicat pe moment, nu pe valoare, dă **timpul scurs** de la transmisia anterioară. Media și maximul acestor pauze arată dacă un dispozitiv a avut pene.

### În proiect

Interogarea 6 din [11_ferestre.sql](../sql/interogari/11_ferestre.sql):

```sql
SELECT dispozitiv_id, avg(pauza) AS pauza_medie, max(pauza) AS pauza_maxima
FROM (
    SELECT dispozitiv_id,
           masurat_la - lag(masurat_la) OVER (PARTITION BY dispozitiv_id
                                              ORDER BY masurat_la) AS pauza
    FROM (SELECT DISTINCT dispozitiv_id, masurat_la FROM masuratori) t  -- un moment = o transmisie
) x
GROUP BY dispozitiv_id
ORDER BY pauza_maxima DESC, dispozitiv_id;
```

`DISTINCT` este necesar pentru că o brățară trimite 4 valori la același moment. Fără el, 3 din 4 pauze ar fi 0.

### Rezultat

```
 dispozitiv_id | pauza_medie | pauza_maxima
---------------+-------------+--------------
             1 | 00:15:00    | 00:15:00
...
             6 | 00:15:00    | 00:15:00
(6 rows)
```

Generatorul de referință nu are pene, deci toate pauzele sunt de 15 minute. Cu o pană de 2 ore (una dintre variantele temei din lucrarea 6), dispozitivul afectat ar avea `pauza_maxima` de 2 ore și 15 minute.

## 11.8 Testează

```powershell
git switch --detach etapa-11
powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1
```

- [tests/general/11_ferestre.sql](../tests/general/11_ferestre.sql) verifică, pentru orice variantă, că fișierul `11_ferestre.sql`:
  - are cel puțin 6 interogări;
  - folosește `OVER`, `PARTITION BY`, `lag`, `row_number`, `rank` și un cadru `PRECEDING`.
- [tests/referinta/11_ferestre.sql](../tests/referinta/11_ferestre.sql) verifică:
  - `row_number() = 1` dă același rezultat ca `DISTINCT ON`;
  - `lag` dă `NULL` doar pe primul rând al celor 21 de serii;
  - fereastra de 2 ore are 9 valori;
  - diferența dintre `rank` și `dense_rank`;
  - tehnica *gaps and islands*, pe o serie cunoscută;
  - toate pauzele dintre transmisii sunt de 15 minute.

```
  [OK]   sql/interogari/11_ferestre.sql
...
  [OK]   tests/general/11_ferestre.sql
...
  [OK]   tests/referinta/11_ferestre.sql
TOATE TESTELE AU TRECUT.
```

## 11.9 Lucrează singur

> [!TIP]
> **Temă pe proiectul propriu**
>
> Scrie în `sql/interogari/11_ferestre.sql`:
>
> - `v_ultima_masurare` rescris cu `row_number()` în loc de `DISTINCT ON`;
> - media mobilă pe 2 ore pentru parametrul principal al variantei tale;
> - valorile la care variația față de măsurătoarea anterioară depășește 20% din lățimea intervalului normal;
> - clasamentul pacienților după procentul de valori anormale (`rank()`);
> - episoadele de cel puțin 3 valori anormale consecutive (verifică-le cu episodul de criză introdus în generator la lucrarea 6);
> - durata medie dintre două măsurători consecutive, pentru fiecare dispozitiv (detectează penele de transmisie).

> [!IMPORTANT]
> **Livrabil**
>
> `sql/interogari/11_ferestre.sql`, cu fiecare interogare precedată de un comentariu. Notează în comentariu ce ai observat pe datele tale (de exemplu, câte episoade a găsit interogarea 5).

Soluția de referință este [sql/interogari/11_ferestre.sql](../sql/interogari/11_ferestre.sql). Rezultatele pe varianta E3, cu episodul de criză, sunt în [solutii/E3/11-functii-fereastra.md](../solutii/E3/11-functii-fereastra.md).

Următoarea etapă: pornind de la `etapa-11`, mută logica în baza de date: funcții, proceduri și triggere PL/pgSQL în `sql/05_plpgsql.sql`. Verifică apoi cu testele din `etapa-12`.

## 11.10 Întrebări de verificare

1. Ce diferență este între `avg(valoare)` cu `GROUP BY` și `avg(valoare) OVER (…)`?
2. Ce face `PARTITION BY` într-o funcție fereastră?
3. Cum afli momentul primei măsurători a fiecărui pacient cu o funcție fereastră?
4. (Caseta „Întrebare”) De ce coloana `grp` rămâne constantă pe durata unui episod?

<details>
<summary>Răspunsuri</summary>

**1.** Cu `GROUP BY`, rândurile fiecărui grup sunt **comasate** într-unul singur: din 675 de valori ale pulsului unui pacient rămâne un singur rând, cu media. Cu `OVER (…)`, **toate rândurile rămân** în rezultat, iar fiecare primește în plus media calculată pe fereastra lui: tot grupul sau doar vecinii (de exemplu, ultimele 4 valori). Astfel se pot afișa, pe același rând, valoarea curentă și media mobilă sau diferența față de medie.

**2.** Împarte rândurile în grupuri independente (partiții), de exemplu câte una pentru fiecare pacient și parametru. Fereastra unui rând nu depășește partiția lui: `lag` nu ia valoarea anterioară a altui pacient, iar `row_number` reîncepe de la 1 în fiecare partiție. Fără `PARTITION BY`, toate rândurile formează o singură partiție.

**3.**

```sql
SELECT pacient_id, masurat_la AS prima_masurare
FROM (SELECT pacient_id, masurat_la,
             row_number() OVER (PARTITION BY pacient_id ORDER BY masurat_la) AS rn
      FROM masuratori) t
WHERE rn = 1
ORDER BY pacient_id;
```

Varianta cu `row_number()` permite afișarea oricăror coloane ale primei măsurători (valoarea, parametrul). O variantă cu `first_value(masurat_la) OVER (PARTITION BY pacient_id ORDER BY masurat_la)` și `DISTINCT` dă același rezultat. Când ne trebuie doar momentul, cea mai simplă soluție rămâne totuși agregarea: `SELECT pacient_id, min(masurat_la) FROM masuratori GROUP BY pacient_id`. Toate trei variantele dau același rezultat.

**4.** `grp` este diferența dintre două numerotări: numărul de ordine al rândului printre toate măsurătorile seriei (`rn1`) și numărul de ordine printre măsurătorile cu aceeași stare, normală sau anormală (`rn2`). Pe durata unui episod, rândurile anormale sunt consecutive, deci ambele numerotări cresc cu 1 la fiecare rând, iar diferența lor rămâne aceeași. Când apare o valoare normală, `rn1` continuă să crească, dar `rn2` al rândurilor anormale „stă pe loc”. Următorul episod anormal pornește deci cu o diferență mai mare. Fiecare episod are propria valoare `grp`, după care se poate grupa.

</details>

## 11.11 Ce s-a schimbat

```powershell
git diff --stat etapa-10 etapa-11
```

Etapa adaugă:
- scriptul `sql/interogari/11_ferestre.sql`;
- testele `tests/general/11_ferestre.sql` și `tests/referinta/11_ferestre.sql`;
- lecția de față și soluția E.11.
