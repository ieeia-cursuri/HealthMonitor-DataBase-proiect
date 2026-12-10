## E.9 Lucrarea 9 – Agregarea datelor

Interogările 1–7 sunt cele comune tuturor variantelor. Le găsești, rezolvate pe exemplul cardiac, în [sql/interogari/09_agregare.sql](../../sql/interogari/09_agregare.sql). Extensia E3 adaugă două agregări pe tabelele tratamentelor. Ele se pun la sfârșitul aceluiași fișier.

```sql
-- 8. (E3) aderenta la tratament: procentul de administrari luate, pe fiecare tratament
SELECT t.id, t.pacient_id, md.denumire,
       count(*) AS planificate,
       count(*) FILTER (WHERE a.status = 'LUAT') AS luate,
       round(100.0 * count(*) FILTER (WHERE a.status = 'LUAT') / count(*), 1) AS aderenta_pct
FROM tratamente t
JOIN medicamente md ON md.id = t.medicament_id
JOIN administrari a ON a.tratament_id = t.id
GROUP BY t.id, t.pacient_id, md.denumire
ORDER BY aderenta_pct;

-- 9. (E3) cate tratamente a prescris fiecare medic si pentru cati pacienti distincti
SELECT mc.nume, mc.prenume,
       count(t.id) AS nr_tratamente, count(DISTINCT t.pacient_id) AS nr_pacienti
FROM medici mc
LEFT JOIN tratamente t ON t.medic_id = mc.id
GROUP BY mc.id, mc.nume, mc.prenume
ORDER BY nr_tratamente DESC;
```

Rezultatul, la o rulare din 10.12.2026:

```
 id | pacient_id |  denumire   | planificate | luate | aderenta_pct
----+------------+-------------+-------------+-------+--------------
  2 |          1 | Tertensif   |           4 |     3 |         75.0
  4 |          4 | Paracetamol |           8 |     7 |         87.5
  1 |          1 | Concor      |           4 |     4 |        100.0
  3 |          2 | Eliquis     |          13 |    13 |        100.0
  5 |          5 | Concor      |           1 |     1 |        100.0
(5 rows)

   nume    | prenume | nr_tratamente | nr_pacienti
-----------+---------+---------------+-------------
 Popescu   | Andrei  |             3 |           2
 Ionescu   | Maria   |             1 |           1
 Georgescu | Radu    |             1 |           1
 Stoica    | Dana    |             0 |           0
(4 rows)
```

Observații:
- `100.0 * …` forțează împărțirea cu zecimale. `100 * 3 / 4` între numere întregi ar da 75, dar `100 * 7 / 8` ar da 87 în loc de 87,5.
- La interogarea 9, `count(t.id)` (nu `count(*)`) dă 0 pentru medicul fără tratamente. `count(*)` ar număra rândul produs de `LEFT JOIN`.
- `count(DISTINCT t.pacient_id)` numără pacienții o singură dată: Popescu a prescris 3 tratamente, dar pentru 2 pacienți.
- Interogarea 6 comună (pacienții cu cel puțin 3 alarme) întoarce deocamdată 0 rânduri. După lucrarea 12, în varianta E3, episodul de criză al pacientei 2 (Rusu Elena) îi adaugă 8 alarme consecutive de puls.
