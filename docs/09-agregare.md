# Lucrarea 9 – Agregarea datelor de măsurare

## 9.1 Obiectivul etapei

Scrii [sql/interogari/09_agregare.sql](../sql/interogari/09_agregare.sql): rapoarte care rezumă mii de măsurători în câteva rânduri. Înveți funcțiile de grup (`count`, `min`, `max`, `avg`, `stddev_samp`, `percentile_cont`), gruparea cu `GROUP BY`, filtrarea grupurilor cu `HAVING` și agregarea pe ferestre de timp: oră, zi, 15 minute, 4 ore.

## 9.2 Ce trebuie să știi dinainte

- `WHERE`, `CASE`, funcțiile de timp (`date_trunc`, `extract`): [Lucrarea 7](07-interogari-select.md).
- `JOIN` și `LEFT JOIN`: [Lucrarea 8](08-interogari-join.md). Acolo am folosit deja `GROUP BY` și `string_agg` fără să le explicăm; acum le explicăm.
- Cum sunt generate măsurătorile (o valoare la 15 minute, 21 de surse): [Lucrarea 6](06-generator-masuratori.md).

## 9.3 Funcții de grup și GROUP BY

### Teorie

O **funcție de grup** (*aggregate function*) primește multe rânduri și întoarce o singură valoare:

| Funcție | Ce calculează |
|---|---|
| `count(*)` | numărul de rânduri |
| `count(coloana)` | numărul de valori **ne-NULL** din coloană |
| `min`, `max`, `avg`, `sum` | minimul, maximul, media, suma |
| `stddev_samp` | abaterea standard (cât de împrăștiate sunt valorile) |
| `percentile_cont(0.5) WITHIN GROUP (ORDER BY x)` | mediana: valoarea din mijlocul șirului ordonat |
| `string_agg(x, ', ')` | valorile lipite într-un text |

`GROUP BY` împarte rândurile în grupuri cu aceeași valoare a coloanelor de grupare. Funcțiile de grup se calculează apoi separat pentru fiecare grup. Rezultatul are câte un rând pe grup.

### În proiect

Statistici pe ultimele 24 de ore, pentru fiecare pacient și parametru (interogarea 2 din [09_agregare.sql](../sql/interogari/09_agregare.sql)):

```sql
SELECT m.pacient_id, p.cod,
       count(*)                                               AS nr,
       min(m.valoare)                                         AS minim,
       max(m.valoare)                                         AS maxim,
       round(avg(m.valoare), 1)                               AS medie,
       percentile_cont(0.5) WITHIN GROUP (ORDER BY m.valoare) AS mediana,
       round(stddev_samp(m.valoare), 2)                       AS abatere_std
FROM masuratori m
JOIN parametri p ON p.id = m.parametru_id
WHERE m.masurat_la >= now() - interval '24 hours'
GROUP BY m.pacient_id, p.cod
ORDER BY m.pacient_id, p.cod;
```

### Rezultat

```
 pacient_id |  cod   | nr | minim | maxim  | medie | mediana | abatere_std
------------+--------+----+-------+--------+-------+---------+-------------
          1 | BP_DIA | 95 | 56.00 |  86.00 |  74.5 |      75 |        6.52
          1 | BP_SYS | 95 | 73.00 | 133.00 | 114.6 |     114 |       10.08
          1 | HR     | 95 | 38.00 | 120.00 |  79.1 |      79 |       10.42
          1 | SPO2   | 95 | 91.00 | 100.00 |  97.1 |      97 |        1.36
          2 | BP_DIA | 95 | 45.00 |  99.00 |  74.9 |      75 |        7.24
...
          4 | TEMP   | 95 | 35.40 |  37.30 |  36.8 |    36.8 |        0.30
...
          5 | SPO2   | 95 | 91.00 | 100.00 |  96.9 |      97 |        1.31
(21 rows)
```

Sunt 21 de grupuri, câte unul pentru fiecare sursă de date din lucrarea 6. Fiecare grup are 95 de valori: 24 de ore × 4 valori pe oră, minus momentul care nu a intrat încă în fereastră.

> [!WARNING]
> **column "…" must appear in the GROUP BY clause**
>
> Orice coloană din `SELECT` care nu este într-o funcție de grup trebuie să apară în `GROUP BY`. Altfel, PostgreSQL nu știe ce valoare să afișeze pentru grup:
>
> ```
> SELECT m.pacient_id, p.cod, count(*) FROM masuratori m JOIN parametri p ON p.id = m.parametru_id GROUP BY m.pacient_id;
> ERROR:  column "p.cod" must appear in the GROUP BY clause or be used in an aggregate function
> ```
>
> Excepție: dacă grupezi după cheia primară a unui tabel (`GROUP BY md.id`), poți afișa orice coloană a acelui tabel, pentru că ea este determinată de cheie.

## 9.4 count(*), count(coloana) și LEFT JOIN

### Teorie

`count(*)` numără rândurile. `count(coloana)` sare peste `NULL`-uri. Diferența contează mai ales după un `LEFT JOIN`. Un medic fără pacienți apare ca un singur rând, cu coloanele pacientului `NULL`. `count(*)` ar da 1, iar `count(pc.id)` dă corect 0.

### În proiect

Numărul de pacienți al fiecărui medic, inclusiv medicii fără pacienți (interogarea 1):

```sql
SELECT md.nume, md.prenume, count(pc.id) AS nr_pacienti
FROM medici md
LEFT JOIN pacienti pc ON pc.medic_id = md.id
GROUP BY md.id, md.nume, md.prenume
ORDER BY nr_pacienti DESC, md.nume;

SELECT count(*) AS cu_stea, count(telefon) AS cu_telefon FROM pacienti;
```

### Rezultat

```
   nume    | prenume | nr_pacienti
-----------+---------+-------------
 Ionescu   | Maria   |           4
 Popescu   | Andrei  |           4
 Georgescu | Radu    |           2
 Stoica    | Dana    |           0
(4 rows)

 cu_stea | cu_telefon
---------+------------
      10 |          4
(1 row)
```

Șase pacienți nu au telefon (lucrarea 5), deci `count(telefon)` dă 4.

## 9.5 Agregarea pe intervale de timp

### Teorie

Pentru un grafic, medicul nu are nevoie de fiecare valoare, ci de o **valoare rezumat** pe interval, de exemplu media orară. Grupăm după momentul rotunjit:

- `date_trunc('hour' | 'day' | …, moment)` rotunjește la o unitate calendaristică;
- `date_bin(interval, moment, origine)` rotunjește la intervale oarecare (15 minute, 4 ore), numărate de la o origine fixă.

### În proiect

Media și mediana orară a pulsului pacientului 1, în ultimele 6 ore:

```sql
SELECT date_trunc('hour', m.masurat_la) AS ora,
       round(avg(m.valoare), 1) AS medie,
       percentile_cont(0.5) WITHIN GROUP (ORDER BY m.valoare) AS mediana,
       count(*) AS n
FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
WHERE m.pacient_id = 1 AND p.cod = 'HR'
  AND m.masurat_la >= now() - interval '6 hours'
GROUP BY ora
ORDER BY ora;
```

Numărul de valori pe intervale de 4 ore, pentru pacientul 2:

```sql
SELECT date_bin(interval '4 hours', masurat_la, TIMESTAMPTZ '2000-01-01') AS interval_4h,
       count(*)
FROM masuratori
WHERE pacient_id = 2
GROUP BY 1
ORDER BY 1 DESC;
```

`GROUP BY 1` înseamnă „după prima coloană din `SELECT`”. Este o prescurtare utilă când coloana este o expresie lungă.

### Rezultat

```
          ora           | medie | mediana | n
------------------------+-------+---------+---
 2026-12-10 10:00:00+02 |  93.3 |    86.5 | 4
 2026-12-10 11:00:00+02 |  85.8 |    85.5 | 4
 2026-12-10 12:00:00+02 |  70.0 |      78 | 4
 2026-12-10 13:00:00+02 |  77.3 |    76.5 | 4
 2026-12-10 14:00:00+02 |  75.3 |    74.5 | 4
 2026-12-10 15:00:00+02 |  71.7 |      70 | 3
(6 rows)

      interval_4h       | count
------------------------+-------
 2026-12-10 12:00:00+02 |    60
 2026-12-10 08:00:00+02 |    64
 2026-12-10 04:00:00+02 |    64
 2026-12-10 00:00:00+02 |    64
...
```

La ora 12, media (70,0) este mult sub mediană (78). Cauza este valoarea anormală de 38 bpm de la 12:15 (lucrarea 7, interogarea 5), care „trage” media în jos.

> [!NOTE]
> Mediana (`percentile_cont(0.5)`) este mai robustă decât media: o singură valoare aberantă mută media, dar aproape nu schimbă mediana. Pentru șirul 72, 75, 78, 80, 76 media este 76,2 și mediana 76. Dacă 76 este înlocuit cu un puls citit greșit, 180, media sare la 97,0, iar mediana devine doar 78. Pentru datele de la senzori, mediana este adesea o alegere mai bună.

Interogarea 5 caută ora din zi cu cel mai mare puls mediu. Pe datele generate, rezultatul este ora 5 (88,2 bpm), iar minimul este la ora 19 (71,6 bpm). Explicația este în generator: variația zilnică `sin(2π · ora / 24)` are maximul la ora 6 și minimul la ora 18.

> [!NOTE]
> **Notă la lucrarea 6**
>
> Lecția 6 motivează variația zilnică prin faptul că pulsul și tensiunea sunt mai mici noaptea. Formula din generatorul de referință face invers: valorile sunt maxime dimineața devreme și minime seara. Este o simplificare, nu un model fiziologic. Dacă vrei ritmul real, decalează faza: `sin(2π · (ora − 10) / 24)` are maximul la ora 16 și minimul la ora 4.

## 9.6 FILTER și HAVING

### Teorie

- `FILTER (WHERE …)` restrânge **o singură** funcție de grup la anumite rânduri. Celelalte calcule din același `SELECT` văd în continuare toate rândurile.
- `HAVING` filtrează **grupurile**, după agregare.
- `WHERE` filtrează **rândurile**, înainte de agregare. De aceea `WHERE` nu poate folosi funcții de grup, iar `HAVING` poate.

Ordinea logică de execuție este: `FROM`/`JOIN` → `WHERE` → `GROUP BY` → funcțiile de grup → `HAVING` → `SELECT` → `ORDER BY` → `LIMIT`.

### În proiect

Perechile pacient–parametru cu mai mult de 10 valori anormale:

```sql
SELECT m.pacient_id, p.cod,
       count(*) AS total,
       count(*) FILTER (WHERE m.valoare NOT BETWEEN p.prag_min AND p.prag_max) AS anormale
FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
GROUP BY m.pacient_id, p.cod
HAVING count(*) FILTER (WHERE m.valoare NOT BETWEEN p.prag_min AND p.prag_max) > 10
ORDER BY anormale DESC;
```

Interogarea 4 din [09_agregare.sql](../sql/interogari/09_agregare.sql) calculează procentul de valori anormale pe parametru, pentru toată clinica. Interogarea 7 rezumă activitatea pe intervale de 15 minute cu `date_bin`.

### Rezultat

```
 pacient_id |  cod   | total | anormale
------------+--------+-------+----------
          5 | BP_SYS |   675 |       20
          2 | BP_DIA |   675 |       16
          2 | HR     |   675 |       16
          2 | BP_SYS |   675 |       14
          3 | BP_SYS |   675 |       14
          3 | HR     |   675 |       13
          4 | BP_DIA |   675 |       13
          4 | TEMP   |   675 |       12
          5 | HR     |   675 |       12
          3 | BP_DIA |   675 |       11
(10 rows)

  cod   | total | anormale | procent
--------+-------+----------+---------
 BP_SYS |  3375 |       64 |    1.90
 TEMP   |   675 |       12 |    1.78
 BP_DIA |  3375 |       60 |    1.78
 HR     |  3375 |       57 |    1.69
 SPO2   |  3375 |       23 |    0.68
(5 rows)
```

SpO2 are mult mai puține valori anormale decât ceilalți parametri, deși generatorul produce anomalii cu aceeași probabilitate, 2%. Motivul: intervalul normal 94–100 se lipește de maximul fizic, 100. Jumătate din anomalii ies „în sus”, peste 100, iar `LEAST` le readuce la 100, adică în intervalul normal.

## 9.7 Testează

```powershell
git switch --detach etapa-09
powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1
```

- [tests/general/09_agregare.sql](../tests/general/09_agregare.sql) verifică, pentru orice variantă, că fișierul `09_agregare.sql`:
  - are cel puțin 7 interogări;
  - folosește `GROUP BY`, `HAVING`, `count`, `avg`, `min`, `max`, `percentile_cont`, `FILTER` și `date_bin`.
- [tests/referinta/09_agregare.sql](../tests/referinta/09_agregare.sql) verifică pe exemplul cardiac:
  - pacienții pe medic sunt 4, 4, 2 și 0;
  - `count(*)` dă 10, iar `count(telefon)` dă 4;
  - fiecare interval de 15 minute are exact 21 de valori;
  - mediana rezistă la o valoare aberantă, iar media nu;
  - nicio pereche pacient–parametru nu depășește 5% valori anormale.

```
  [OK]   sql/interogari/09_agregare.sql
...
  [OK]   tests/general/09_agregare.sql
...
  [OK]   tests/referinta/09_agregare.sql
TOATE TESTELE AU TRECUT.
```

## 9.8 Lucrează singur

> [!TIP]
> **Temă pe proiectul propriu**
>
> Scrie în `sql/interogari/09_agregare.sql`:
>
> - numărul de pacienți al fiecărui medic, inclusiv medicii fără pacienți (0);
> - pentru fiecare pacient și parametru, pe ultimele 24 de ore: minim, maxim, medie, mediană, abatere standard;
> - media zilnică a fiecărui parametru, pentru un pacient, pe ultima săptămână;
> - procentul de valori anormale pe fiecare parametru, la nivelul întregii clinici;
> - ora din zi cu cel mai mare puls mediu (sau cu cea mai mare valoare a parametrului principal al variantei tale);
> - pacienții cu cel puțin 3 alarme în ultimele 24 de ore (`HAVING`);
> - o statistică pe intervale de 15 minute, cu `date_bin`;
> - două agregări pe tabelele extensiei.

> [!IMPORTANT]
> **Livrabil**
>
> `sql/interogari/09_agregare.sql`, cu fiecare interogare precedată de un comentariu. Interogarea alarmelor întoarce deocamdată 0 rânduri: tabelul `alarme` se umple în lucrarea 12.

Soluția de referință pentru primele 7 interogări este [sql/interogari/09_agregare.sql](../sql/interogari/09_agregare.sql). Agregările extensiei E3 sunt în [solutii/E3/09-agregare.md](../solutii/E3/09-agregare.md).

Următoarea etapă: pornind de la `etapa-09`, scrie subinterogări, CTE-uri și primele view-uri (`sql/04_views.sql`, `sql/interogari/10_cte_view.sql`). Verifică apoi cu testele din `etapa-10`.

## 9.9 Întrebări de verificare

1. Care este diferența dintre `WHERE` și `HAVING`?
2. De ce `count(*)` și `count(coloana)` pot da rezultate diferite?
3. Când preferi mediana în locul mediei?

<details>
<summary>Răspunsuri</summary>

**1.** `WHERE` filtrează **rândurile**, înainte de grupare și de calculul funcțiilor de grup, deci nu poate folosi funcții de grup. `HAVING` filtrează **grupurile**, după grupare, deci poate folosi funcții de grup (`HAVING count(*) > 10`). Într-o interogare se pot folosi amândouă. De exemplu, `WHERE` păstrează doar măsurătorile din ultimele 24 de ore, iar `HAVING` păstrează doar pacienții cu mai mult de 3 valori anormale. Condițiile care nu depind de agregare se pun în `WHERE`, ca baza să grupeze mai puține rânduri.

**2.** `count(*)` numără toate rândurile din grup. `count(coloana)` numără doar rândurile în care coloana **nu este NULL**. Diferența apare la coloanele cu valori lipsă (`count(telefon)` dă 4 din 10) și, foarte des, după un `LEFT JOIN`. Un medic fără pacienți are un rând cu coloanele din `pacienti` `NULL`: `count(*)` dă 1, iar `count(pc.id)` dă corect 0.

**3.** Când datele pot conține **valori aberante** (*outliers*), cum sunt citirile greșite ale unui senzor sau valorile dintr-un episod scurt. O singură valoare extremă (un puls citit greșit ca 180) schimbă vizibil media, dar aproape deloc mediana, care este valoarea din mijlocul șirului ordonat. Mediana descrie deci mai bine „valoarea tipică” a unui pacient. Media rămâne utilă când toate valorile contează la fel și distribuția este simetrică. Ideal, se afișează amândouă.

</details>

## 9.10 Ce s-a schimbat

```powershell
git diff --stat etapa-08 etapa-09
```

Etapa adaugă:
- scriptul `sql/interogari/09_agregare.sql`;
- testele `tests/general/09_agregare.sql` și `tests/referinta/09_agregare.sql`;
- lecția de față și soluția E.9.
