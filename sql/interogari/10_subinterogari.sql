-- HealthMonitor DB - profilul cardiac (varianta de referinta)
-- Lucrarea 10: subinterogari, CTE si citirea view-urilor din sql/04_views.sql.
-- Scriptul doar citeste date; se ruleaza dupa 01..04.

-- 1. ultima valoare a fiecarui parametru pentru pacientul 1 (view)
SELECT cod, valoare, unitate, masurat_la, stare
FROM v_ultima_masurare
WHERE pacient_id = 1
ORDER BY cod;

-- 2. fisa pacientilor (view)
SELECT id, nume, prenume, varsta, medic, nr_dispozitive, ultima_consultatie
FROM v_fisa_pacient
ORDER BY id;

-- 3. pacientii fara nicio valoare anormala in ultimele 3 zile (NOT EXISTS)
--    atentie: si pacientii fara masuratori apar in rezultat
SELECT pc.id, pc.nume, pc.prenume
FROM pacienti pc
WHERE NOT EXISTS (
    SELECT 1
    FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
    WHERE m.pacient_id = pc.id
      AND m.masurat_la >= now() - interval '3 days'
      AND m.valoare NOT BETWEEN p.prag_min AND p.prag_max)
ORDER BY pc.id;

-- 4. ultima consultatie a fiecarui pacient si numarul de alarme aparute de atunci
--    (subinterogari in SELECT; alarmele apar abia in lucrarea 12)
SELECT pc.id, pc.nume, uc.ultima,
       (SELECT count(*)
        FROM alarme a JOIN masuratori m ON m.id = a.masuratoare_id
        WHERE m.pacient_id = pc.id AND a.generata_la > uc.ultima) AS alarme_de_atunci
FROM pacienti pc
CROSS JOIN LATERAL (SELECT max(c.data_consultatie) AS ultima
                    FROM consultatii c WHERE c.pacient_id = pc.id) uc
WHERE uc.ultima IS NOT NULL
ORDER BY alarme_de_atunci DESC, pc.id;

-- 5. pacientii cu pulsul mediu peste media tuturor pacientilor (CTE folosit de doua ori)
WITH puls AS (
    SELECT m.pacient_id, avg(m.valoare) AS medie
    FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
    WHERE p.cod = 'HR'
    GROUP BY m.pacient_id
)
SELECT pc.nume, round(puls.medie, 1) AS medie_puls
FROM puls JOIN pacienti pc ON pc.id = puls.pacient_id
WHERE puls.medie > (SELECT avg(medie) FROM puls)
ORDER BY medie_puls DESC;

-- 6. CTE-uri inlantuite: variatia pulsului mediu din ultimele 24 h
--    fata de media din restul saptamanii, pentru fiecare pacient
WITH puls AS (
    SELECT m.pacient_id, m.valoare, m.masurat_la
    FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
    WHERE p.cod = 'HR' AND m.masurat_la >= now() - interval '7 days'
),
medii AS (
    SELECT pacient_id,
           avg(valoare) FILTER (WHERE masurat_la >= now() - interval '24 hours') AS medie_24h,
           avg(valoare) FILTER (WHERE masurat_la <  now() - interval '24 hours') AS medie_anterioara
    FROM puls
    GROUP BY pacient_id
),
variatie AS (
    SELECT pacient_id,
           round(medie_24h, 1)        AS medie_24h,
           round(medie_anterioara, 1) AS medie_anterioara,
           round(100 * (medie_24h - medie_anterioara) / medie_anterioara, 1) AS variatie_pct
    FROM medii
)
SELECT v.*, pc.nume, pc.prenume
FROM variatie v JOIN pacienti pc ON pc.id = v.pacient_id
ORDER BY v.variatie_pct DESC;

-- 7. statisticile zilnice ale pacientului 4, citite din view-ul materializat
SELECT zi, cod, nr_valori, medie, nr_anormale
FROM mv_statistici_zilnice
WHERE pacient_id = 4 AND cod = 'TEMP'
ORDER BY zi;
