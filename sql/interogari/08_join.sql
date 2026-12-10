-- HealthMonitor DB - profilul cardiac (varianta de referinta)
-- Lucrarea 8: interogari pe mai multe tabele (INNER JOIN, LEFT JOIN, self-join).
-- Scriptul doar citeste date; se poate rula oricand dupa 01..03.

-- 1. fisa pacientului 1: date personale, medicul curant, dispozitivele, numarul de consultatii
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

-- 2. medicii fara niciun pacient (LEFT JOIN + IS NULL)
SELECT md.nume, md.prenume, md.specialitate
FROM medici md
LEFT JOIN pacienti pc ON pc.medic_id = md.id
WHERE pc.id IS NULL;

-- 3. pentru fiecare parametru, modelele de dispozitive care il pot masura (relatia N:M)
SELECT DISTINCT p.cod, p.denumire, d.model
FROM parametri p
JOIN dispozitiv_parametri dp ON dp.parametru_id = p.id
JOIN dispozitive d           ON d.id = dp.dispozitiv_id
ORDER BY p.cod, d.model;

-- 4. masuratorile pacientului 4 din ultima zi, cu parametrul, unitatea si seria dispozitivului
SELECT m.masurat_la, p.denumire, m.valoare, p.unitate, d.serie
FROM masuratori m
JOIN parametri p   ON p.id = m.parametru_id
JOIN dispozitive d ON d.id = m.dispozitiv_id
WHERE m.pacient_id = 4
  AND m.masurat_la >= now() - interval '1 day'
ORDER BY m.masurat_la DESC, p.cod;

-- 5. alarmele neconfirmate, cu pacientul, medicul curant si valoarea
--    (tabelul alarme se umple abia in lucrarea 12, prin trigger)
SELECT a.id, a.tip, pc.nume || ' ' || pc.prenume AS pacient,
       md.nume || ' ' || md.prenume AS medic_curant,
       p.cod, m.valoare, p.unitate, m.masurat_la
FROM alarme a
JOIN masuratori m ON m.id = a.masuratoare_id
JOIN parametri p  ON p.id = m.parametru_id
JOIN pacienti pc  ON pc.id = m.pacient_id
JOIN medici md    ON md.id = pc.medic_id
WHERE a.confirmata_la IS NULL
ORDER BY m.masurat_la DESC;

-- 6. self-join: pulsul si saturatia masurate la acelasi moment, pentru pacientul 2
SELECT hr.masurat_la, hr.valoare AS puls, sp.valoare AS spo2
FROM masuratori hr
JOIN masuratori sp ON sp.pacient_id = hr.pacient_id
                  AND sp.masurat_la = hr.masurat_la
                  AND sp.parametru_id = (SELECT id FROM parametri WHERE cod = 'SPO2')
WHERE hr.pacient_id = 2
  AND hr.parametru_id = (SELECT id FROM parametri WHERE cod = 'HR')
ORDER BY hr.masurat_la DESC
LIMIT 10;
