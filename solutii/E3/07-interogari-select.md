## E.7 Lucrarea 7 – Interogări simple

Interogările 1–7 sunt cele comune tuturor variantelor. Le găsești, rezolvate pe exemplul cardiac, în [sql/interogari/07_select.sql](../../sql/interogari/07_select.sql). Extensia E3 adaugă două interogări pe tabelele `tratamente` și `administrari`. Ele se pun la sfârșitul aceluiași fișier.

```sql
-- 8. (E3) tratamentele in curs, cu durata de pana acum in zile
SELECT pacient_id, medicament_id, doza, interval_ore, data_start,
       current_date - data_start AS zile_de_tratament
FROM tratamente
WHERE data_sfarsit IS NULL OR data_sfarsit >= current_date
ORDER BY data_start;

-- 9. (E3) administrarile omise in ultimele 7 zile
SELECT tratament_id, to_char(administrat_la, 'DD.MM.YYYY HH24:MI') AS planificat_la
FROM administrari
WHERE status = 'OMIS' AND administrat_la >= now() - interval '7 days'
ORDER BY administrat_la;
```

Rezultatul, la o rulare din 10.12.2026:

```
 pacient_id | medicament_id | doza | interval_ore | data_start | zile_de_tratament
------------+---------------+------+--------------+------------+-------------------
          2 |             3 | 1.00 |           12 | 2026-12-04 |                 6
          1 |             1 | 1.00 |           24 | 2026-12-07 |                 3
          1 |             2 | 1.00 |           24 | 2026-12-07 |                 3
          5 |             1 | 1.00 |           24 | 2026-12-10 |                 0
(4 rows)

 tratament_id |  planificat_la
--------------+------------------
            4 | 04.12.2026 16:00
            2 | 08.12.2026 08:00
(2 rows)
```

Observații:
- La interogarea 8, diferența dintre două valori `date` este un număr întreg de zile. Între două `timestamptz` ar fi fost un `interval`.
- Condiția `data_sfarsit IS NULL OR data_sfarsit >= current_date` tratează un tratament fără dată de sfârșit ca „în curs”. Cu `data_sfarsit >= current_date` singură, aceste tratamente ar lipsi, pentru că o comparație cu `NULL` nu este adevărată.
