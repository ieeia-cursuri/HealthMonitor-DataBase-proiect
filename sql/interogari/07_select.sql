-- HealthMonitor DB - profilul cardiac (varianta de referinta)
-- Lucrarea 7: interogari simple (SELECT, filtrare, timp, CASE, paginare).
-- Scriptul doar citeste date; se poate rula oricand dupa 01..03.

-- 1. pacientii fiecarui medic, ordonati dupa nume
SELECT medic_id, nume, prenume
FROM pacienti
ORDER BY medic_id, nume, prenume;

-- 2. pacientii cu varsta intre 40 si 60 de ani (inclusiv), cu varsta calculata
SELECT nume, prenume, data_nasterii,
       extract(year FROM age(data_nasterii))::int AS varsta
FROM pacienti
WHERE age(data_nasterii) >= interval '40 years'
  AND age(data_nasterii) <  interval '61 years'
ORDER BY varsta;

-- 3. pacientii al caror nume incepe cu o litera data (aici 'm'), indiferent de majuscule
SELECT nume, prenume
FROM pacienti
WHERE nume ILIKE 'm%'
ORDER BY nume;

-- 4. dispozitivele din stoc si dispozitivele inactive
SELECT serie, model,
       CASE WHEN pacient_id IS NULL THEN 'in stoc' ELSE 'inactiv' END AS situatie
FROM dispozitive
WHERE pacient_id IS NULL OR NOT activ
ORDER BY serie;

-- 5. ultimele 20 de valori ale pulsului (HR) pentru pacientul 1
SELECT to_char(masurat_la, 'DD.MM.YYYY HH24:MI') AS moment, valoare
FROM masuratori
WHERE pacient_id = 1
  AND parametru_id = (SELECT id FROM parametri WHERE cod = 'HR')
ORDER BY masurat_la DESC
LIMIT 20;

-- 6. valorile din afara intervalului normal din ultimele 48 de ore, cu starea calculata
SELECT m.pacient_id, p.cod, m.valoare,
       to_char(m.masurat_la, 'DD.MM HH24:MI') AS moment,
       CASE WHEN m.valoare < p.prag_min THEN 'SUB PRAG'
            ELSE 'PESTE PRAG'
       END AS stare
FROM masuratori m
JOIN parametri p ON p.id = m.parametru_id
WHERE m.masurat_la >= now() - interval '48 hours'
  AND m.valoare NOT BETWEEN p.prag_min AND p.prag_max
ORDER BY m.masurat_la DESC, m.id DESC;

-- 7. pagina a 4-a din masuratorile pacientului 1, cate 25 pe pagina
--    OFFSET = (pagina - 1) * 25; id face ordinea stricta
SELECT id, parametru_id, valoare, masurat_la
FROM masuratori
WHERE pacient_id = 1
ORDER BY masurat_la DESC, id DESC
LIMIT 25 OFFSET 75;
