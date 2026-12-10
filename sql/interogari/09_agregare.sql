-- HealthMonitor DB - profilul cardiac (varianta de referinta)
-- Lucrarea 9: agregarea datelor (functii de grup, GROUP BY, HAVING, FILTER, date_bin).
-- Scriptul doar citeste date; se poate rula oricand dupa 01..03.

-- 1. numarul de pacienti al fiecarui medic, inclusiv medicii fara pacienti (0)
SELECT md.nume, md.prenume, count(pc.id) AS nr_pacienti
FROM medici md
LEFT JOIN pacienti pc ON pc.medic_id = md.id
GROUP BY md.id, md.nume, md.prenume
ORDER BY nr_pacienti DESC, md.nume;

-- 2. statistici pe ultimele 24 de ore, pentru fiecare pacient si parametru
SELECT m.pacient_id, p.cod,
       count(*)                                             AS nr,
       min(m.valoare)                                       AS minim,
       max(m.valoare)                                       AS maxim,
       round(avg(m.valoare), 1)                             AS medie,
       percentile_cont(0.5) WITHIN GROUP (ORDER BY m.valoare) AS mediana,
       round(stddev_samp(m.valoare), 2)                     AS abatere_std
FROM masuratori m
JOIN parametri p ON p.id = m.parametru_id
WHERE m.masurat_la >= now() - interval '24 hours'
GROUP BY m.pacient_id, p.cod
ORDER BY m.pacient_id, p.cod;

-- 3. media zilnica a fiecarui parametru, pentru pacientul 1, pe ultima saptamana
SELECT date_trunc('day', m.masurat_la)::date AS zi, p.cod, round(avg(m.valoare), 1) AS medie
FROM masuratori m
JOIN parametri p ON p.id = m.parametru_id
WHERE m.pacient_id = 1
  AND m.masurat_la >= now() - interval '7 days'
GROUP BY zi, p.cod
ORDER BY zi, p.cod;

-- 4. procentul de valori anormale pe fiecare parametru, in toata clinica
SELECT p.cod,
       count(*) AS total,
       count(*) FILTER (WHERE m.valoare NOT BETWEEN p.prag_min AND p.prag_max) AS anormale,
       round(100.0 * count(*) FILTER (WHERE m.valoare NOT BETWEEN p.prag_min AND p.prag_max)
             / count(*), 2) AS procent
FROM masuratori m
JOIN parametri p ON p.id = m.parametru_id
GROUP BY p.cod
ORDER BY procent DESC;

-- 5. ora din zi cu cel mai mare puls mediu
SELECT extract(hour FROM m.masurat_la) AS ora, round(avg(m.valoare), 1) AS puls_mediu
FROM masuratori m
JOIN parametri p ON p.id = m.parametru_id
WHERE p.cod = 'HR'
GROUP BY ora
ORDER BY puls_mediu DESC
LIMIT 1;

-- 6. pacientii cu cel putin 3 alarme in ultimele 24 de ore (HAVING)
--    (tabelul alarme se umple abia in lucrarea 12)
SELECT pc.id, pc.nume, pc.prenume, count(*) AS nr_alarme
FROM alarme a
JOIN masuratori m ON m.id = a.masuratoare_id
JOIN pacienti pc  ON pc.id = m.pacient_id
WHERE a.generata_la >= now() - interval '24 hours'
GROUP BY pc.id, pc.nume, pc.prenume
HAVING count(*) >= 3
ORDER BY nr_alarme DESC;

-- 7. activitatea clinicii pe intervale de 15 minute, in ultimele 2 ore:
--    cate valori s-au primit, de la cati pacienti si cate au fost anormale
SELECT date_bin('15 minutes', m.masurat_la, TIMESTAMPTZ '2000-01-01') AS interval_start,
       count(*)                     AS nr_valori,
       count(DISTINCT m.pacient_id) AS nr_pacienti,
       count(*) FILTER (WHERE m.valoare NOT BETWEEN p.prag_min AND p.prag_max) AS anormale
FROM masuratori m
JOIN parametri p ON p.id = m.parametru_id
WHERE m.masurat_la >= now() - interval '2 hours'
GROUP BY interval_start
ORDER BY interval_start;
