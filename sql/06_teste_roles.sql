-- =====================================================================
-- HealthMonitor DB - demonstratie pentru sql/06_roles.sql
-- Fiecare drept acordat si fiecare drept refuzat. Se ruleaza manual, ca postgres:
--   Get-Content sql\06_teste_roles.sql | docker exec -i hm-db psql -U postgres -d healthmonitor
-- SET ROLE schimba utilizatorul curent fara parola (doar un superutilizator poate).
-- Totul se face intr-o tranzactie anulata la sfarsit. Runner-ul ignora *_teste_*.sql.
-- =====================================================================
\set ON_ERROR_ROLLBACK on
BEGIN;

SET ROLE hm_app;
SELECT count(*) FROM pacienti;                                   -- permis
CALL sp_inregistreaza_masurare('HM-CARD-0002', 'SPO2', 97);      -- permis
CALL sp_inregistreaza_masurare('HM-CARD-0002', 'HR', 150);       -- permis, cu alarma
UPDATE pacienti SET telefon = '0730000001' WHERE id = 6;         -- permis, cu audit
UPDATE alarme SET confirmata_de = 1, confirmata_la = now()
WHERE id = (SELECT min(id) FROM alarme WHERE confirmata_la IS NULL);  -- permis
UPDATE alarme SET tip = 'SUB_PRAG' WHERE id = 1;                 -- refuzat (coloana)
DELETE FROM masuratori WHERE id = 1;                             -- refuzat
DELETE FROM audit_pacienti;                                      -- refuzat
DROP TABLE consultatii;                                          -- refuzat
RESET ROLE;

SET ROLE hm_raport;
SELECT count(*) FROM v_alarme_active;                            -- permis
SELECT cod, round(avg(medie), 1) FROM v_statistici_zilnice GROUP BY cod ORDER BY cod;  -- permis
SELECT cnp FROM pacienti LIMIT 1;                                -- refuzat (tabelul)
INSERT INTO masuratori (pacient_id, dispozitiv_id, parametru_id, valoare, masurat_la)
VALUES (1, 1, 1, 70, now());                                     -- refuzat
RESET ROLE;

ROLLBACK;
