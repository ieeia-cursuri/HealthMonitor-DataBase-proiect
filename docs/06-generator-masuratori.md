# Lucrarea 6 – Generarea măsurătorilor simulate

## 6.1 Obiectivul etapei

Scrii [sql/03_generator.sql](../sql/03_generator.sql). Scriptul umple tabelul `masuratori` cu valori simulate, dar realiste, pe ultimele 7 zile: câte o valoare la 15 minute, pentru fiecare parametru al fiecărui pacient monitorizat. Înveți să generezi serii de timp cu `generate_series` și să modelezi o valoare măsurată. Introduci zeci de mii de rânduri cu o singură comandă `INSERT … SELECT`.

## 6.2 Ce trebuie să știi dinainte

- Datele de referință: pacienții, dispozitivele și asocierile dispozitiv–parametru din [sql/02_seed.sql](../sql/02_seed.sql) ([Lucrarea 5](05-popularea-bazei.md)).
- Intervalul normal (`prag_min`, `prag_max`) și domeniul fizic (`val_min_fizic`, `val_max_fizic`) al fiecărui parametru: [Lucrarea 3](03-normalizare-schema-logica.md).
- `INSERT … SELECT`: [Lucrarea 5](05-popularea-bazei.md), secțiunea 5.3.

## 6.3 De ce un generator?

Nu avem senzori reali, dar avem nevoie de date realiste și multe. Interogările de agregare, funcțiile fereastră și indexurile au sens doar pe zeci sau sute de mii de rânduri. Aceeași logică poate fi scrisă mai târziu într-un limbaj de programare, ca simulator care trimite valorile în timp real către o aplicație.

## 6.4 generate_series

### Teorie

Funcția `generate_series(start, stop, pas)` produce o serie de valori: numere sau momente de timp. Fiecare valoare devine un rând. Este „motorul” generatorului.

### În proiect

```sql
SELECT generate_series(1, 5);                                  -- 1, 2, 3, 4, 5
SELECT generate_series(TIMESTAMPTZ '2027-10-01 00:00',
                       TIMESTAMPTZ '2027-10-01 02:00',
                       interval '30 minutes');                 -- 5 momente
```

Generatorul folosește seria de momente de acum 7 zile (de la începutul orei curente) până acum, cu pas de 15 minute:

```sql
SELECT generate_series(date_trunc('hour', now()) - make_interval(days => 7),
                       now(),
                       interval '15 minutes') AS t;
```

### Rezultat

```
    generate_series
------------------------
 2027-10-01 00:00:00+03
 2027-10-01 00:30:00+03
 2027-10-01 01:00:00+03
 2027-10-01 01:30:00+03
 2027-10-01 02:00:00+03
(5 rows)
```

Seria pe 7 zile are între 673 și 676 de momente, în funcție de minutul la care rulează scriptul: 7 × 24 × 4 = 672 de pași, plus momentul de început, plus momentele din ora curentă.

## 6.5 Modelul valorii măsurate

### Teorie

O valoare biologică reală nu este constantă și nici complet aleatoare. Are o valoare medie, o variație zilnică (pulsul și tensiunea sunt mai mici noaptea), un zgomot de măsurare și, rar, valori anormale. Funcția `random()` întoarce un număr aleator între 0 și 1, iar `sin()` modelează variația periodică.

### În proiect

Pentru fiecare parametru cunoaștem intervalul normal [`prag_min`, `prag_max`]. Notăm cu `centru` mijlocul intervalului și cu `semi` jumătate din lățimea lui. Valoarea generată la momentul `t` este:

- **centru**, plus
- **variație zilnică**: `0.4 · semi · sin(2π · ora / 24)`;
- **zgomot**: `0.4 · semi · (2 · random() − 1)`, o valoare aleatoare între −0,4·semi și +0,4·semi;
- **anomalie** (cu probabilitate de 2%): în locul celor de mai sus, valoarea iese din intervalul normal, în sus sau în jos;
- în final, valoarea se limitează la domeniul fizic (`LEAST` / `GREATEST`) și se rotunjește: temperatura cu o zecimală, restul la întreg.

Pentru puls (60…100 bpm): `centru` = 80, `semi` = 20. Valorile obișnuite sunt între 64 și 96, iar anomaliile ies peste 104 sau sub 56.

### Rezultat

Fără anomalii, toate valorile ar rămâne în intervalul normal (variația și zgomotul adunate dau cel mult ±0,8·semi). Valorile anormale vin doar din cei 2%. Distribuția reală este în secțiunea 6.7.

## 6.6 Generatorul: un singur INSERT … SELECT

### Teorie

Generatorul este o singură comandă `INSERT … SELECT`, organizată cu **CTE**-uri (*Common Table Expressions*, clauza `WITH`): sub-interogări cu nume, citite de sus în jos ca pașii unui algoritm. CTE-urile se studiază în detaliu în lucrarea 10.

`CROSS JOIN` combină **fiecare** rând dintr-o parte cu **fiecare** rând din cealaltă (produsul cartezian). Aici exact asta vrem: fiecare sursă (pacient, dispozitiv, parametru) cu fiecare moment de timp.

### În proiect

[sql/03_generator.sql](../sql/03_generator.sql):

```sql
WITH cfg AS (
    SELECT 7                    AS zile,
           interval '15 minutes' AS pas,
           0.02                 AS prob_anomalie       -- 2% valori anormale
),
momente AS (
    SELECT generate_series(date_trunc('hour', now()) - make_interval(days => cfg.zile),
                           now(),
                           cfg.pas) AS t
    FROM cfg
),
surse AS (                         -- ce pacient, ce dispozitiv, ce parametru
    SELECT d.pacient_id, d.id AS dispozitiv_id, p.*,
           (p.prag_min + p.prag_max) / 2 AS centru,
           (p.prag_max - p.prag_min) / 2 AS semi
    FROM dispozitive d
    JOIN dispozitiv_parametri dp ON dp.dispozitiv_id = d.id
    JOIN parametri p             ON p.id = dp.parametru_id
    WHERE d.activ AND d.pacient_id IS NOT NULL
),
brut AS (
    SELECT s.pacient_id, s.dispozitiv_id, s.id AS parametru_id, m.t,
           s.val_min_fizic, s.val_max_fizic, s.cod,
           CASE
             WHEN random() < (SELECT prob_anomalie FROM cfg) THEN
                  -- anomalie: iese din intervalul normal, in sus sau in jos
                  CASE WHEN random() < 0.5
                       THEN s.prag_max + s.semi * (0.2 + random())
                       ELSE s.prag_min - s.semi * (0.2 + random())
                  END
             ELSE s.centru
                  + 0.4 * s.semi * sin(2 * pi() * extract(hour FROM m.t) / 24)
                  + 0.4 * s.semi * (2 * random() - 1)
           END::numeric AS v           -- random() si sin() intorc double precision
    FROM surse s CROSS JOIN momente m
)
INSERT INTO masuratori (pacient_id, dispozitiv_id, parametru_id, valoare, masurat_la)
SELECT pacient_id, dispozitiv_id, parametru_id,
       round(LEAST(GREATEST(v, val_min_fizic), val_max_fizic),
             CASE WHEN cod = 'TEMP' THEN 1 ELSE 0 END),
       t
FROM brut;
```

> [!NOTE]
> Funcțiile `random()` și `sin()` întorc `double precision`. Conversia `::numeric` este necesară pentru că `round(valoare, zecimale)` există doar pentru tipul `numeric`. Fără ea, PostgreSQL afișează:
> ```
> ERROR:  function round(double precision, integer) does not exist
> ```

Generatorul nu șterge măsurătorile vechi. Golirea lor o face `02_seed.sql` (`TRUNCATE … masuratori …`), care rulează înaintea lui. De aceea scripturile se rulează întotdeauna în ordine.

### Rezultat

Pe exemplul cardiac există 21 de surse: 5 brățări CardioBand × 4 parametri + 1 plasture ThermoPatch × 1 parametru. Pacienții 6–10 nu au dispozitive, deci nu au măsurători. 21 de surse × 675 de momente = **14 175 de măsurători**, într-o rulare făcută la minutul 36 al orei.

## 6.7 Verificarea datelor generate

### Teorie

Un generator se verifică cu interogări de sumar: câte valori, minimul, maximul și media pe fiecare parametru, plus procentul de valori anormale. `GROUP BY` și funcțiile de agregare se studiază în lucrarea 9. Aici le folosim doar pentru verificare.

### În proiect

```sql
SELECT p.cod, count(*) AS nr_valori, min(m.valoare), max(m.valoare), round(avg(m.valoare), 1) AS medie
FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
GROUP BY p.cod ORDER BY p.cod;
```

### Rezultat

```
  cod   | nr_valori |  min  |  max   | medie
--------+-----------+-------+--------+-------
 BP_DIA |      3375 | 42.00 | 108.00 |  75.0
 BP_SYS |      3375 | 61.00 | 167.00 | 115.2
 HR     |      3375 | 36.00 | 124.00 |  80.1
 SPO2   |      3375 | 90.00 | 100.00 |  97.0
 TEMP   |       675 | 35.30 |  38.30 |  36.8
(5 rows)
```

Mediile sunt aproape de mijlocul intervalelor normale. Minimele și maximele provin din anomalii. La rularea de mai sus au fost 244 de valori în afara intervalului normal din 14 175, adică **1,72%**, aproape de cei 2% aleși. Valorile tale vor fi altele, pentru că generatorul folosește `random()` și `now()`.

## 6.8 Testează

```powershell
git switch --detach etapa-06
powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1
```

- [tests/general/06_generator.sql](../tests/general/06_generator.sql) verifică patru lucruri, pentru orice variantă:
  - cel puțin 10 000 de măsurători;
  - toate valorile sunt în domeniul fizic;
  - nicio măsurătoare nu este din viitor;
  - există valori anormale.
- [tests/referinta/06_generator.sql](../tests/referinta/06_generator.sql) verifică exemplul cardiac:
  - între 21 × 673 și 21 × 676 de rânduri;
  - 21 de serii egale;
  - nicio măsurătoare pentru pacienții 6–10;
  - rotunjirea corectă;
  - un procent de valori anormale între 0,5% și 5%. Valorile sunt aleatoare, deci testul acceptă un interval.

```
  [OK]   sql/03_generator.sql
...
  [OK]   tests/general/06_generator.sql
...
  [OK]   tests/referinta/06_generator.sql
TOATE TESTELE AU TRECUT.
```

## 6.9 Lucrează singur

> [!TIP]
> **Temă pe proiectul propriu**
>
> - Adaptează generatorul la varianta proprie: parametrii și rotunjirea fiecăruia.
> - Adaugă **un** comportament realist, la alegere:
>   - o „pană” de 2 ore, în care un dispozitiv nu trimite date;
>   - un episod de criză la un pacient anume (mai multe valori anormale consecutive);
>   - o tendință (de exemplu, greutatea crește lent pe parcursul săptămânii).
> - Verifică rezultatul cu interogări și descrie în comentariu ce ai observat.

> [!IMPORTANT]
> **Livrabil**
>
> `sql/03_generator.sql`. După rulare, tabelul `masuratori` are cel puțin 10 000 de rânduri.

Soluția model pentru extensia E3 (episod de criză + efectul tratamentului): [solutii/E3/06-generator-masuratori.md](../solutii/E3/06-generator-masuratori.md).

Următoarea etapă: pornind de la `etapa-06`, scrie primele interogări pe datele generate (filtrare, timp, `CASE`, paginare) în `sql/interogari/07_select.sql`. Verifică apoi cu testele din `etapa-07`.

## 6.10 Întrebări de verificare

1. Câte rânduri produce generatorul pentru 10 pacienți, 4 parametri, 7 zile și un pas de 15 minute? Verifică apoi în bază.
2. De ce limităm valoarea la domeniul fizic, dar nu și la intervalul normal?
3. Ce rol are `CROSS JOIN` în generator?

<details>
<summary>Răspunsuri</summary>

**1.** Numărul de surse este 10 × 4 = 40 de perechi (pacient, parametru), presupunând că fiecare pacient are un dispozitiv care măsoară cei 4 parametri. Numărul de momente se calculează astfel: seria începe cu 7 zile înainte de începutul orei curente și se termină acum, cu pas de 15 minute. Asta înseamnă 7 × 24 × 4 = 672 de pași, plus momentul de început, plus momentele din ora curentă care au trecut deja: între 673 și 676 de momente, în funcție de minutul la care rulează scriptul. Rezultatul: între **26 920 și 27 040 de rânduri** (40 × 673 până la 40 × 676). Verificare pe exemplul cardiac: 21 de perechi × 675 de momente = 14 175 de măsurători. Numărul de momente pentru rularea curentă se află cu:

```sql
SELECT count(*) FROM generate_series(date_trunc('hour', now()) - make_interval(days => 7), now(), interval '15 minutes');
```

**2.** Domeniul fizic este limita a ceea ce **poate exista**: un puls de 400 bpm este imposibil. O astfel de valoare ar fi, oricum, o eroare de senzor, nu o stare a pacientului, iar trigger-ul de validare din lucrarea 12 o va respinge. Intervalul normal este doar limita a ceea ce este **sănătos**. Valorile din afara lui sunt rare, dar reale, și sunt exact cele care trebuie să genereze alarme. Dacă le-am elimina, generatorul nu ar mai produce date pentru alarme, episoade și rapoarte de valori anormale.

**3.** `CROSS JOIN` face produsul cartezian dintre sursele de date (fiecare pereche dispozitiv–parametru) și momentele de timp. Fiecare sursă este combinată cu fiecare moment, deci se generează câte o valoare pentru fiecare parametru, la fiecare moment. Este una dintre puținele situații în care produsul cartezian este exact ce ne trebuie. În lucrarea 8, același efect produs din greșeală, prin omiterea condiției `ON`, este o eroare.

</details>

## 6.11 Ce s-a schimbat

```powershell
git diff --stat etapa-05 etapa-06
```

Etapa adaugă:
- scriptul `sql/03_generator.sql`;
- testele `tests/general/06_generator.sql` și `tests/referinta/06_generator.sql`;
- lecția de față și soluția E.6.
