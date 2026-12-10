-- =====================================================================
-- HealthMonitor DB - planurile de executie ale interogarilor masurate
-- in docs/performanta.md (lucrarea 13). Se ruleaza manual, dupa
-- 01_volum_mare.sql: o data fara indexuri, apoi dupa 07_indexuri.sql.
-- Fiecare interogare se ruleaza de doua ori; conteaza a doua rulare
-- (prima poate citi datele de pe disc, a doua le gaseste in memorie).
-- =====================================================================
\timing off

-- E. exemplul din lectie: pulsul pacientului 3 in ultimele 24 de ore
EXPLAIN (ANALYZE, COSTS OFF)
SELECT masurat_la, valoare FROM masuratori
WHERE pacient_id = 3 AND parametru_id = 1 AND masurat_la >= now() - interval '24 hours'
ORDER BY masurat_la DESC;

-- I1. ultimele 20 de valori HR ale pacientului 1 (lucrarea 7, interogarea 5)
EXPLAIN (ANALYZE, COSTS OFF)
SELECT to_char(masurat_la, 'DD.MM.YYYY HH24:MI') AS moment, valoare
FROM masuratori
WHERE pacient_id = 1
  AND parametru_id = (SELECT id FROM parametri WHERE cod = 'HR')
ORDER BY masurat_la DESC
LIMIT 20;

-- I2. statistici pe ultimele 24 de ore, pe pacient si parametru (lucrarea 9, interogarea 2)
EXPLAIN (ANALYZE, COSTS OFF)
SELECT m.pacient_id, p.cod, count(*), min(m.valoare), max(m.valoare),
       round(avg(m.valoare), 1),
       percentile_cont(0.5) WITHIN GROUP (ORDER BY m.valoare),
       round(stddev_samp(m.valoare), 2)
FROM masuratori m
JOIN parametri p ON p.id = m.parametru_id
WHERE m.masurat_la >= now() - interval '24 hours'
GROUP BY m.pacient_id, p.cod;

-- I3. pacientii cu cel putin 3 alarme in ultimele 24 de ore (lucrarea 9, interogarea 6)
EXPLAIN (ANALYZE, COSTS OFF)
SELECT pc.id, pc.nume, pc.prenume, count(*) AS nr_alarme
FROM alarme a
JOIN masuratori m ON m.id = a.masuratoare_id
JOIN pacienti pc  ON pc.id = m.pacient_id
WHERE a.generata_la >= now() - interval '24 hours'
GROUP BY pc.id, pc.nume, pc.prenume
HAVING count(*) >= 3;
