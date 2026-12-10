-- HealthMonitor DB - profilul cardiac (varianta de referinta)
-- Lucrarea 11: functii fereastra pentru serii de timp.
-- Scriptul doar citeste date; se ruleaza dupa 01..04.

-- 1. v_ultima_masurare rescris cu row_number() in loc de DISTINCT ON
WITH ultima_rn AS (
    SELECT pacient_id, pacient, cod, denumire, unitate, valoare, masurat_la, stare
    FROM (
        SELECT m.pacient_id, pc.nume || ' ' || pc.prenume AS pacient,
               p.cod, p.denumire, p.unitate, m.valoare, m.masurat_la,
               CASE WHEN m.valoare < p.prag_min THEN 'SUB_PRAG'
                    WHEN m.valoare > p.prag_max THEN 'PESTE_PRAG'
                    ELSE 'NORMAL' END AS stare,
               row_number() OVER (PARTITION BY m.pacient_id, m.parametru_id
                                  ORDER BY m.masurat_la DESC) AS rn
        FROM masuratori m
        JOIN parametri p  ON p.id  = m.parametru_id
        JOIN pacienti  pc ON pc.id = m.pacient_id
    ) x
    WHERE rn = 1
)
-- verificare: diferenta fata de view-ul cu DISTINCT ON este vida in ambele sensuri
(SELECT * FROM v_ultima_masurare EXCEPT SELECT * FROM ultima_rn)
UNION ALL
(SELECT * FROM ultima_rn EXCEPT SELECT * FROM v_ultima_masurare);

-- 2. media mobila pe 2 ore a pulsului, pentru pacientul 1, in ultimele 6 ore
SELECT masurat_la, valoare,
       round(avg(valoare) OVER (ORDER BY masurat_la
                                RANGE BETWEEN interval '2 hours' PRECEDING AND CURRENT ROW), 1)
           AS medie_mobila_2h
FROM masuratori
WHERE pacient_id = 1
  AND parametru_id = (SELECT id FROM parametri WHERE cod = 'HR')
  AND masurat_la >= now() - interval '6 hours'
ORDER BY masurat_la;

-- 3. salturi: variatia fata de masuratoarea anterioara depaseste 20% din latimea
--    intervalului normal (ultimele 24 de ore)
SELECT pacient_id, cod, masurat_la, anterior, valoare, salt
FROM (
    SELECT m.pacient_id, p.cod, m.masurat_la, m.valoare,
           lag(m.valoare) OVER w             AS anterior,
           m.valoare - lag(m.valoare) OVER w AS salt,
           p.prag_max - p.prag_min           AS latime
    FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
    WHERE m.masurat_la >= now() - interval '24 hours'
    WINDOW w AS (PARTITION BY m.pacient_id, m.parametru_id ORDER BY m.masurat_la)
) x
WHERE abs(salt) > 0.2 * latime
ORDER BY masurat_la DESC, pacient_id, cod;

-- 4. clasamentul pacientilor dupa procentul de valori anormale (ultimele 7 zile)
SELECT pacient_id, procent,
       rank() OVER (ORDER BY procent DESC) AS loc
FROM (
    SELECT m.pacient_id,
           round(100.0 * count(*) FILTER (WHERE m.valoare NOT BETWEEN p.prag_min AND p.prag_max)
                 / count(*), 2) AS procent
    FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
    WHERE m.masurat_la >= now() - interval '7 days'
    GROUP BY m.pacient_id
) x
ORDER BY loc, pacient_id;

-- 5. episoadele de cel putin 3 valori anormale consecutive (gaps and islands)
WITH marcat AS (
    SELECT m.pacient_id, p.cod, m.masurat_la,
           m.valoare NOT BETWEEN p.prag_min AND p.prag_max AS anormal,
           row_number() OVER (PARTITION BY m.pacient_id, m.parametru_id
                              ORDER BY m.masurat_la) AS rn_toate
    FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
),
grupat AS (
    SELECT *,
           rn_toate - row_number() OVER (PARTITION BY pacient_id, cod ORDER BY masurat_la) AS grp
    FROM marcat
    WHERE anormal
)
SELECT pacient_id, cod, min(masurat_la) AS inceput, max(masurat_la) AS sfarsit,
       count(*) AS nr_valori
FROM grupat
GROUP BY pacient_id, cod, grp
HAVING count(*) >= 3
ORDER BY inceput;

-- 6. durata medie si maxima dintre doua transmisii consecutive, pe dispozitiv
SELECT dispozitiv_id,
       avg(pauza) AS pauza_medie,
       max(pauza) AS pauza_maxima
FROM (
    SELECT dispozitiv_id,
           masurat_la - lag(masurat_la) OVER (PARTITION BY dispozitiv_id
                                              ORDER BY masurat_la) AS pauza
    FROM (SELECT DISTINCT dispozitiv_id, masurat_la FROM masuratori) t  -- un moment = o transmisie
) x
GROUP BY dispozitiv_id
ORDER BY pauza_maxima DESC, dispozitiv_id;
