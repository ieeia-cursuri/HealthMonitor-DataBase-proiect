-- =====================================================================
-- HealthMonitor DB - un volum realist de date (lucrarea 13)
-- 30 de zile, o valoare pe minut: aproape un milion de masuratori.
-- Se ruleaza manual, dupa 01..06 si INAINTE de 07_indexuri.sql, ca sa
-- poata fi masurate interogarile fara indexuri. Dureaza cateva zeci de secunde.
-- Runner-ul de teste NU ruleaza fisierele din sql/performanta/.
-- =====================================================================

-- masuratorile de 7 zile se inlocuiesc cu cele de 30 de zile
TRUNCATE masuratori, alarme;

-- trigger-ul de alarma ar rula o data pentru fiecare rand: il oprim temporar,
-- iar alarmele se creeaza la sfarsit, o singura data (ca in 05_plpgsql.sql)
ALTER TABLE masuratori DISABLE TRIGGER masuratori_alarma;

WITH cfg AS (
    SELECT 30                   AS zile,
           interval '1 minute'  AS pas,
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

ALTER TABLE masuratori ENABLE TRIGGER masuratori_alarma;

INSERT INTO alarme (masuratoare_id, tip, generata_la)
SELECT m.id,
       CASE WHEN m.valoare < p.prag_min THEN 'SUB_PRAG' ELSE 'PESTE_PRAG' END,
       m.masurat_la
FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
WHERE m.valoare NOT BETWEEN p.prag_min AND p.prag_max;

-- statisticile folosite de optimizator (cate randuri, ce valori)
ANALYZE masuratori;
ANALYZE alarme;

SELECT (SELECT count(*) FROM masuratori) AS masuratori,
       (SELECT count(*) FROM alarme)     AS alarme,
       pg_size_pretty(pg_total_relation_size('masuratori')) AS dimensiune;
