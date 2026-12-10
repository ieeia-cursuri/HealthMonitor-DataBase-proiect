## E.6 Lucrarea 6 – Generatorul adaptat

Profilul cardiac păstrează parametrii și rotunjirea din generatorul de referință: temperatura cu o zecimală, restul fără zecimale. Comportamentul realist ales este episodul de criză. În plus, generatorul simulează efectul tratamentului din extensie. Scriptul înlocuiește `sql/03_generator.sql` și presupune tabelele și datele extensiei din soluțiile E.4 și E.5.

```sql
-- 03_generator.sql (varianta A + E3)
-- Fata de generatorul din Anexa A:
--  (1) episod de criza: pacienta 2 are tahicardie (puls 125-145) timp de 2 ore, acum ~25 de ore;
--  (2) comportament specific extensiei E3: dupa inceperea tratamentului cu bisoprolol,
--      pulsul mediu al pacientului scade cu aproximativ 12%.
WITH cfg AS (
    SELECT 7                     AS zile,
           interval '15 minutes' AS pas,
           0.02                  AS prob_anomalie,
           now() - interval '26 hours' AS criza_start,
           now() - interval '24 hours' AS criza_sfarsit
),
momente AS (
    SELECT generate_series(date_trunc('hour', now()) - make_interval(days => cfg.zile),
                           now(), cfg.pas) AS t
    FROM cfg
),
surse AS (
    SELECT d.pacient_id, d.id AS dispozitiv_id, p.*,
           (p.prag_min + p.prag_max) / 2 AS centru,
           (p.prag_max - p.prag_min) / 2 AS semi,
           (SELECT min(t.data_start)                           -- NULL daca nu ia bisoprolol
            FROM tratamente t JOIN medicamente md ON md.id = t.medicament_id
            WHERE t.pacient_id = d.pacient_id AND md.substanta = 'bisoprolol') AS start_bb
    FROM dispozitive d
    JOIN dispozitiv_parametri dp ON dp.dispozitiv_id = d.id
    JOIN parametri p             ON p.id = dp.parametru_id
    WHERE d.activ AND d.pacient_id IS NOT NULL
),
brut AS (
    SELECT s.pacient_id, s.dispozitiv_id, s.id AS parametru_id, m.t,
           s.val_min_fizic, s.val_max_fizic, s.cod,
           CASE
             WHEN s.pacient_id = 2 AND s.cod = 'HR'                       -- (1) criza
                  AND m.t BETWEEN cfg.criza_start AND cfg.criza_sfarsit
                  THEN 125 + 20 * random()
             WHEN random() < cfg.prob_anomalie THEN
                  CASE WHEN random() < 0.5
                       THEN s.prag_max + s.semi * (0.2 + random())
                       ELSE s.prag_min - s.semi * (0.2 + random())
                  END
             ELSE (s.centru
                   + 0.4 * s.semi * sin(2 * pi() * extract(hour FROM m.t) / 24)
                   + 0.4 * s.semi * (2 * random() - 1))
                  * CASE WHEN s.cod = 'HR' AND m.t >= s.start_bb THEN 0.88 ELSE 1 END   -- (2)
           END::numeric AS v
    FROM surse s CROSS JOIN momente m CROSS JOIN cfg
)
INSERT INTO masuratori (pacient_id, dispozitiv_id, parametru_id, valoare, masurat_la)
SELECT pacient_id, dispozitiv_id, parametru_id,
       round(LEAST(GREATEST(v, val_min_fizic), val_max_fizic),
             CASE WHEN cod = 'TEMP' THEN 1 ELSE 0 END),
       t
FROM brut;
```

### Verificare

```sql
-- Verificare (1): valorile pulsului pacientei 2 in jurul episodului de criza
SELECT to_char(m.masurat_la, 'DD.MM HH24:MI') AS moment, m.valoare
FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
WHERE m.pacient_id = 2 AND p.cod = 'HR'
  AND m.masurat_la BETWEEN now() - interval '26 hours 30 minutes' AND now() - interval '23 hours 30 minutes'
ORDER BY m.masurat_la;

-- Verificare (2): pulsul mediu al pacientului 1, inainte si dupa inceperea tratamentului
SELECT m.masurat_la >= t.data_start AS dupa_tratament,
       count(*) AS nr_valori, round(avg(m.valoare), 1) AS puls_mediu
FROM masuratori m
JOIN parametri  p ON p.id = m.parametru_id AND p.cod = 'HR'
JOIN tratamente t ON t.pacient_id = m.pacient_id AND t.medicament_id = 1
WHERE m.pacient_id = 1
GROUP BY 1 ORDER BY 1;
```

Rezultatul, la o rulare din 10.12.2026:

```
   moment    | valoare
-------------+---------
 09.12 13:15 |   82.00
 09.12 13:30 |   80.00
 09.12 13:45 |  138.00      <- inceputul episodului
 09.12 14:00 |  136.00
 ...
 09.12 15:30 |  126.00      <- sfarsitul episodului (8 valori consecutive peste 100)
 09.12 15:45 |   79.00
 09.12 16:00 |   77.00

 dupa_tratament | nr_valori | puls_mediu
----------------+-----------+------------
 f              |       324 |       79.4
 t              |       351 |       71.4
```

Observații:
- Episodul apare ca 8 valori consecutive între 125 și 145 bpm. Fiecare dintre ele va produce o alarmă (lucrarea 12).
- Pulsul mediu al pacientului 1 scade de la circa 79 la circa 71 bpm după începerea tratamentului. O parte din valori coboară sub pragul de 60 bpm, ceea ce ar trebui să-l facă pe medic atent la o posibilă bradicardie.
