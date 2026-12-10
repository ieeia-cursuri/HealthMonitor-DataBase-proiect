-- =====================================================================
-- HealthMonitor DB - demonstratie pentru sql/05_plpgsql.sql
-- Arata cazurile reusite si erorile asteptate. Se ruleaza manual, cu psql
-- (fara ON_ERROR_STOP): erorile fac parte din demonstratie. ON_ERROR_ROLLBACK
-- anuleaza doar comanda gresita, nu toata tranzactia. Rulare din PowerShell:
--   Get-Content sql\05_teste_plpgsql.sql | docker exec -i hm-db psql -U postgres -d healthmonitor
-- Totul se face intr-o tranzactie anulata la sfarsit, deci baza ramane neschimbata.
-- Runner-ul de teste ignora fisierele *_teste_*.sql.
-- =====================================================================
\set ON_ERROR_ROLLBACK on
BEGIN;

-- 1. procedura + triggerele: o valoare anormala produce o alarma
CALL sp_inregistreaza_masurare('HM-CARD-0001', 'HR', 145);
SELECT a.tip, m.valoare, m.masurat_la
FROM alarme a JOIN masuratori m ON m.id = a.masuratoare_id
ORDER BY a.id DESC LIMIT 1;

-- 2. erorile procedurii si ale triggerului de validare
CALL sp_inregistreaza_masurare('HM-CARD-0001', 'HR', 400);    -- valoare imposibila
CALL sp_inregistreaza_masurare('HM-CARD-0001', 'TEMP', 37);   -- parametru nemasurat
CALL sp_inregistreaza_masurare('HM-CARD-0099', 'HR', 70);     -- dispozitiv din stoc
CALL sp_inregistreaza_masurare('HM-XXXX-0000', 'HR', 70);     -- dispozitiv necunoscut

-- 3. scorul de risc
SELECT pc.id, pc.nume,
       fn_scor_risc(pc.id)      AS risc_24h,
       fn_scor_risc(pc.id, 168) AS risc_7_zile
FROM pacienti pc
ORDER BY risc_24h DESC, pc.id;

-- 4. auditul: a doua modificare identica nu se mai scrie
UPDATE pacienti SET telefon = '0730999999' WHERE id = 1;
UPDATE pacienti SET telefon = '0730999999' WHERE id = 1;
SELECT pacient_id, operatie, utilizator,
       valoare_veche->>'telefon' AS telefon_vechi,
       valoare_noua->>'telefon'  AS telefon_nou
FROM audit_pacienti
ORDER BY id DESC LIMIT 1;

-- 5. confirmarea alarmelor: doar medicul curant, o singura data
SELECT a.id AS alarma
FROM alarme a JOIN masuratori m ON m.id = a.masuratoare_id
WHERE m.pacient_id = 3 AND a.confirmata_la IS NULL
ORDER BY a.id LIMIT 1 \gset
CALL sp_confirma_alarma(:alarma, 1);     -- medicul 1 nu este medicul curant al pacientului 3
CALL sp_confirma_alarma(:alarma, 2);     -- reuseste
CALL sp_confirma_alarma(:alarma, 2);     -- deja confirmata
CALL sp_confirma_alarma(999999, 2);      -- inexistenta

-- 6. tensiunea ca text, acum si cu o zi in urma
SELECT id, nume, fn_tensiune_text(id) AS tensiune_acum,
       fn_tensiune_text(id, now() - interval '1 day') AS tensiune_ieri
FROM pacienti WHERE id <= 5 ORDER BY id;

ROLLBACK;
