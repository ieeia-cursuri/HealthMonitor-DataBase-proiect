# Lucrarea 8 – Interogări pe mai multe tabele: JOIN

## 8.1 Obiectivul etapei

Scrii [sql/interogari/08_join.sql](../sql/interogari/08_join.sql): interogări care adună informația din mai multe tabele. Înveți să legi tabelele prin chei străine (`INNER JOIN`), să păstrezi rândurile fără corespondent (`LEFT JOIN`), să legi un tabel cu el însuși (*self-join*) și să parcurgi o relație N : M.

## 8.2 Ce trebuie să știi dinainte

- Cheile străine dintre tabele: [Lucrarea 4](04-tabele-constrangeri.md) și diagrama [docs/model-ea.png](model-ea.png).
- Decizia de a păstra sistolica și diastolica în rânduri separate în `masuratori`: [Lucrarea 3](03-normalizare-schema-logica.md).
- `SELECT`, `WHERE`, `ORDER BY`, `LIMIT`, `IS NULL`: [Lucrarea 7](07-interogari-select.md).

## 8.3 INNER JOIN

### Teorie

Datele unui pacient sunt împărțite, prin normalizare, în mai multe tabele. `JOIN` le adună la loc. Pentru fiecare rând din tabelul din stânga, `JOIN … ON condiție` caută rândurile din tabelul din dreapta pentru care condiția este adevărată. De obicei condiția leagă cheia străină de cheia primară: `pc.medic_id = md.id`.

`INNER JOIN` (sau, simplu, `JOIN`) păstrează doar perechile care se potrivesc. Un rând fără corespondent dispare din rezultat.

Când apar mai multe tabele, fiecare primește un **alias** scurt (`pc`, `md`), iar coloanele se scriu cu prefix: `pc.nume`, `md.nume`. Fără prefix, `nume` ar fi ambiguu, pentru că există în ambele tabele.

### În proiect

Pentru fiecare parametru, modelele de dispozitive care îl pot măsura. Relația dispozitiv–parametru este N : M, deci drumul trece prin tabelul de legătură `dispozitiv_parametri`:

```sql
SELECT DISTINCT p.cod, p.denumire, d.model
FROM parametri p
JOIN dispozitiv_parametri dp ON dp.parametru_id = p.id
JOIN dispozitive d           ON d.id = dp.dispozitiv_id
ORDER BY p.cod, d.model;
```

`DISTINCT` elimină rândurile identice: sunt 6 brățări CardioBand 2, dar modelul trebuie să apară o singură dată pentru fiecare parametru.

### Rezultat

```
  cod   |           denumire            |    model
--------+-------------------------------+--------------
 BP_DIA | Tensiune arteriala diastolica | CardioBand 2
 BP_SYS | Tensiune arteriala sistolica  | CardioBand 2
 HR     | Puls                          | CardioBand 2
 SPO2   | Saturatie oxigen              | CardioBand 2
 TEMP   | Temperatura corporala         | ThermoPatch
(5 rows)
```

## 8.4 LEFT JOIN

### Teorie

`LEFT JOIN` păstrează **toate** rândurile din tabelul din stânga. Unde nu există corespondent, coloanele din dreapta sunt `NULL`.

Două utilizări tipice:
- liste complete: toate dispozitivele, inclusiv cele din stoc;
- căutarea rândurilor **fără** corespondent: `LEFT JOIN … WHERE dreapta.id IS NULL`.

Funcția `coalesce(a, b)` întoarce primul argument care nu este `NULL`. Este utilă pentru a afișa un text în locul unui `NULL`.

### În proiect

Lista dispozitivelor, cu pacientul și parametrii măsurați:

```sql
SELECT d.serie, d.model,
       coalesce(p.nume || ' ' || p.prenume, '(in stoc)') AS pacient,
       string_agg(pr.cod, ', ' ORDER BY pr.cod) AS parametri
FROM dispozitive d
LEFT JOIN pacienti p              ON p.id = d.pacient_id
LEFT JOIN dispozitiv_parametri dp ON dp.dispozitiv_id = d.id
LEFT JOIN parametri pr            ON pr.id = dp.parametru_id
GROUP BY d.id, d.serie, d.model, p.nume, p.prenume
ORDER BY d.serie;
```

`string_agg` și `GROUP BY` lipesc codurile parametrilor unui dispozitiv într-un singur text. Gruparea se studiază în lucrarea 9.

Medicii fără niciun pacient (interogarea 2 din [08_join.sql](../sql/interogari/08_join.sql)):

```sql
SELECT md.nume, md.prenume, md.specialitate
FROM medici md
LEFT JOIN pacienti pc ON pc.medic_id = md.id
WHERE pc.id IS NULL;
```

### Rezultat

```
    serie     |    model     |      pacient      |        parametri
--------------+--------------+-------------------+--------------------------
 HM-CARD-0001 | CardioBand 2 | Matei Ion         | BP_DIA, BP_SYS, HR, SPO2
 HM-CARD-0002 | CardioBand 2 | Rusu Elena        | BP_DIA, BP_SYS, HR, SPO2
 HM-CARD-0003 | CardioBand 2 | Ciobanu Vasile    | BP_DIA, BP_SYS, HR, SPO2
 HM-CARD-0004 | CardioBand 2 | Lungu Ana         | BP_DIA, BP_SYS, HR, SPO2
 HM-CARD-0005 | CardioBand 2 | Munteanu Gheorghe | BP_DIA, BP_SYS, HR, SPO2
 HM-CARD-0099 | CardioBand 2 | (in stoc)         | BP_DIA, BP_SYS, HR, SPO2
 HM-THERM-001 | ThermoPatch  | Lungu Ana         | TEMP
(7 rows)

  nume  | prenume | specialitate
--------+---------+--------------
 Stoica | Dana    | Pneumologie
(1 row)
```

> [!NOTE]
> **Întrebare**
>
> Ce se schimbă dacă înlocuiești primul `LEFT JOIN` cu `JOIN` în lista dispozitivelor? Încearcă, apoi verifică răspunsul de la sfârșitul lecției.

## 8.5 Lanțuri de JOIN

### Teorie

O întrebare poate cere un drum lung prin model. Fiecare `JOIN` face un pas pe o cheie străină. Ordinea pașilor urmează diagrama E-A.

Combinarea `LEFT JOIN` cu `count(coloana)` dă 0 pentru rândurile fără corespondent: `count(coloana)` numără doar valorile nenule, în timp ce `count(*)` numără toate rândurile rezultate din `JOIN`.

### În proiect

Numărul de alarme al fiecărui pacient, cu medicul curant. Drumul în model este medic → pacient → măsurătoare → alarmă:

```sql
SELECT md.nume AS medic, pc.nume || ' ' || pc.prenume AS pacient, count(a.id) AS nr_alarme
FROM medici md
JOIN pacienti pc       ON pc.medic_id = md.id
LEFT JOIN masuratori m ON m.pacient_id = pc.id
LEFT JOIN alarme a     ON a.masuratoare_id = m.id
GROUP BY md.nume, pc.id, pc.nume, pc.prenume
ORDER BY nr_alarme DESC;
```

În acest moment tabelul `alarme` este gol: alarmele vor fi create automat de un trigger abia în lucrarea 12. Toți pacienții apar deci cu 0 alarme. Același lanț, cu un pas mai scurt, arată deja diferența dintre pacienți: înlocuiește `count(a.id)` cu `count(m.id)` și scoate ultimul `JOIN`.

### Rezultat

```
   medic   |      pacient      | nr_masuratori
-----------+-------------------+---------------
 Ionescu   | Lungu Ana         |          3375
 Ionescu   | Ciobanu Vasile    |          2700
 Popescu   | Matei Ion         |          2700
 Georgescu | Munteanu Gheorghe |          2700
 Popescu   | Rusu Elena        |          2700
 Popescu   | Avram Constantin  |             0
 Popescu   | Barbu Lucia       |             0
 Georgescu | Dumitru Mihai     |             0
 Ionescu   | Stan Ioana        |             0
 Ionescu   | Toma Gabriela     |             0
(10 rows)
```

Lungu Ana are și plasturele de temperatură, deci 5 parametri × 675 de momente. Pacienții încărcați din CSV nu au dispozitive, deci au 0 măsurători. Fără `LEFT JOIN` ar fi dispărut din listă.

## 8.6 Self-join: tensiunea arterială ca „135/85”

### Teorie

Un **self-join** leagă un tabel cu el însuși. Tabelul apare de două ori în `FROM`, cu două aliasuri diferite, ca și cum ar fi două tabele separate. Aliasurile sunt obligatorii: fără ele, `masuratori.valoare` ar fi ambiguu.

### În proiect

Sistolica și diastolica sunt rânduri separate în `masuratori` (decizia din lucrarea 3). Pentru afișarea obișnuită le alăturăm pe același pacient și același moment:

```sql
SELECT s.masurat_la,
       s.valoare::int || '/' || d.valoare::int AS tensiune
FROM masuratori s
JOIN masuratori d ON d.pacient_id = s.pacient_id
                 AND d.masurat_la = s.masurat_la
                 AND d.parametru_id = (SELECT id FROM parametri WHERE cod = 'BP_DIA')
WHERE s.parametru_id = (SELECT id FROM parametri WHERE cod = 'BP_SYS')
  AND s.pacient_id = 1
ORDER BY s.masurat_la DESC
LIMIT 3;
```

Interogarea 6 din [08_join.sql](../sql/interogari/08_join.sql) face același lucru pentru puls și saturație, la pacientul 2.

### Rezultat

```
       masurat_la       | tensiune
------------------------+----------
 2026-12-10 15:30:00+02 | 114/69
 2026-12-10 15:15:00+02 | 113/73
 2026-12-10 15:00:00+02 | 113/73
(3 rows)
```

> [!WARNING]
> **Produsul cartezian**
>
> Cu sintaxa veche (tabele separate prin virgulă, condiția în `WHERE`), o condiție uitată nu dă eroare. Rezultatul este **produsul cartezian**: fiecare rând dintr-un tabel combinat cu fiecare rând din celălalt. `SELECT count(*) FROM masuratori, pacienti;` întoarce 141 750 de rânduri (14 175 × 10), toate fără sens. Scrie întotdeauna legăturile cu `JOIN … ON`.

## 8.7 Fișa pacientului: JOIN-uri care înmulțesc rândurile

### Teorie

Când legi un rând de **două** tabele „copil” independente (dispozitive și consultații), rândurile se înmulțesc. Un pacient cu 2 dispozitive și 3 consultații dă 2 × 3 = 6 rânduri înainte de grupare. Numărătorile simple ar fi deci greșite. `count(DISTINCT …)` și `string_agg(DISTINCT …)` repară efectul.

### În proiect

Interogarea 1 din [08_join.sql](../sql/interogari/08_join.sql):

```sql
SELECT pc.nume || ' ' || pc.prenume AS pacient, pc.cnp, pc.telefon,
       md.nume || ' ' || md.prenume AS medic, md.specialitate,
       string_agg(DISTINCT d.serie, ', ') AS dispozitive,
       count(DISTINCT c.id) AS nr_consultatii
FROM pacienti pc
JOIN medici md           ON md.id = pc.medic_id
LEFT JOIN dispozitive d  ON d.pacient_id = pc.id
LEFT JOIN consultatii c  ON c.pacient_id = pc.id
WHERE pc.id = 1
GROUP BY pc.id, md.id;
```

`GROUP BY pc.id, md.id` este permis pentru că `id` este cheie primară. PostgreSQL știe că celelalte coloane ale pacientului și ale medicului sunt determinate de ea (lucrarea 9).

### Rezultat

```
  pacient  |      cnp      |  telefon   |     medic      | specialitate | dispozitive  | nr_consultatii
-----------+---------------+------------+----------------+--------------+--------------+----------------
 Matei Ion | 1500312226701 | 0730111222 | Popescu Andrei | Cardiologie  | HM-CARD-0001 |              1
(1 row)
```

## 8.8 Testează

```powershell
git switch --detach etapa-08
powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1
```

- [tests/general/08_join.sql](../tests/general/08_join.sql) verifică, pentru orice variantă, că fișierul `08_join.sql`:
  - are cel puțin 6 interogări;
  - folosește `JOIN … ON`, `LEFT JOIN` și `IS NULL`;
  - conține un self-join pe `masuratori`.
- [tests/referinta/08_join.sql](../tests/referinta/08_join.sql) verifică pe exemplul cardiac:
  - 7 dispozitive cu `LEFT JOIN` față de 6 cu `JOIN`;
  - medicul fără pacienți este Stoica;
  - relația N : M parametru–model are 5 perechi distincte;
  - fișa pacientului 1;
  - 5 pacienți cu 0 măsurători;
  - perechile puls–saturație ale pacientului 2.

```
  [OK]   sql/interogari/08_join.sql
...
  [OK]   tests/general/08_join.sql
...
  [OK]   tests/referinta/08_join.sql
TOATE TESTELE AU TRECUT.
```

## 8.9 Lucrează singur

> [!TIP]
> **Temă pe proiectul propriu**
>
> Scrie în `sql/interogari/08_join.sql`:
>
> - fișa pacientului: date personale, medicul curant (nume, specialitate), dispozitivele și numărul de consultații;
> - medicii fără niciun pacient (`LEFT JOIN` + `IS NULL`);
> - pentru fiecare parametru, modelele de dispozitive care îl pot măsura;
> - măsurătorile unui pacient din ultima zi, cu denumirea parametrului, unitatea și seria dispozitivului;
> - alarmele neconfirmate cu numele pacientului, al medicului curant și valoarea care a declanșat alarma;
> - un self-join potrivit variantei tale (de exemplu, pulsul și saturația la același moment);
> - două interogări cu `JOIN` care folosesc tabelele extensiei.

> [!IMPORTANT]
> **Livrabil**
>
> `sql/interogari/08_join.sql`, cu fiecare interogare precedată de un comentariu. Interogarea alarmelor întoarce deocamdată 0 rânduri. Va avea date după lucrarea 12.

Soluția de referință pentru primele 6 interogări este [sql/interogari/08_join.sql](../sql/interogari/08_join.sql). Interogările extensiei E3 sunt în [solutii/E3/08-interogari-join.md](../solutii/E3/08-interogari-join.md).

Următoarea etapă: pornind de la `etapa-08`, scrie rapoarte cu `GROUP BY`, funcții de agregare și `HAVING` în `sql/interogari/09_agregare.sql`. Verifică apoi cu testele din `etapa-09`.

## 8.10 Întrebări de verificare

1. Când se folosește `LEFT JOIN` în loc de `INNER JOIN`?
2. De ce, într-un self-join, tabelul trebuie să aibă două aliasuri?
3. Ce se întâmplă dacă uiți condiția `ON` dintr-un `JOIN`?
4. (Caseta „Întrebare”) Ce se schimbă dacă înlocuiești primul `LEFT JOIN` cu `JOIN` în lista dispozitivelor?

<details>
<summary>Răspunsuri</summary>

**1.** Când vrem **toate** rândurile din tabelul din stânga, chiar dacă nu au corespondent în tabelul din dreapta. Pentru ele, coloanele din dreapta sunt `NULL`. Exemple:
- toate dispozitivele, inclusiv cele din stoc;
- toți medicii, inclusiv cei fără pacienți;
- toți pacienții, cu numărul lor de alarme (0 pentru cei fără alarme).

`INNER JOIN` păstrează doar rândurile cu corespondent în ambele tabele.

**2.** Același tabel apare de două ori în interogare, cu roluri diferite: o dată pentru sistolică, o dată pentru diastolică. Fără aliasuri, `masuratori.valoare` ar fi ambiguu: baza de date nu ar ști la care dintre cele două „copii” ne referim. Aliasurile (`s` și `d`) le dau nume diferite, ca și cum ar fi două tabele separate.

**3.** Cu sintaxa `JOIN … ON`, PostgreSQL dă eroare de sintaxă, deci greșeala este semnalată imediat. Cu sintaxa veche (tabele separate prin virgulă și condițiile în `WHERE`) sau cu `CROSS JOIN`, se obține **produsul cartezian**: fiecare rând din primul tabel combinat cu fiecare rând din al doilea. Pe baza de referință, `masuratori` × `pacienti` dă 141 750 de rânduri fără sens. Cu mai multe tabele, numărul crește foarte repede.

**4.** Dispare din rezultat dispozitivul din stoc (`HM-CARD-0099`). El are `pacient_id` `NULL`, deci niciun pacient corespondent. Rezultă 6 dispozitive în loc de 7, iar celelalte rânduri rămân neschimbate.

</details>

## 8.11 Ce s-a schimbat

```powershell
git diff --stat etapa-07 etapa-08
```

Etapa adaugă:
- scriptul `sql/interogari/08_join.sql`;
- testele `tests/general/08_join.sql` și `tests/referinta/08_join.sql`;
- lecția de față și soluția E.8.
