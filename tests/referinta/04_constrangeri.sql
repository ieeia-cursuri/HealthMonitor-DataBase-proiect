-- =====================================================================
-- Etapa 4 – constrangerile refuza datele gresite (exemplul cardiac).
-- Totul ruleaza intr-o tranzactie anulata la final (ROLLBACK): testul
-- nu lasa date in baza.
-- =====================================================================
BEGIN;

-- Functie ajutatoare, temporara (schema pg_temp, dispare la deconectare):
-- comanda TREBUIE sa fie refuzata, iar refuzul trebuie sa vina de la
-- constrangerea cu numele dat.
CREATE FUNCTION pg_temp.trebuie_sa_esueze(comanda text, constrangere text)
RETURNS void AS $$
DECLARE
    c text;
BEGIN
    EXECUTE comanda;
    RAISE EXCEPTION 'TEST ESUAT: comanda a fost acceptata, dar trebuia refuzata de %: %',
          constrangere, comanda;
EXCEPTION
    WHEN integrity_constraint_violation THEN
        GET STACKED DIAGNOSTICS c = CONSTRAINT_NAME;
        IF c IS DISTINCT FROM constrangere THEN
            RAISE EXCEPTION 'TEST ESUAT: comanda a fost refuzata de "%", nu de "%": %',
                  c, constrangere, comanda;
        END IF;
END $$ LANGUAGE plpgsql;

-- date de lucru, doar pentru acest test
INSERT INTO medici (nume, prenume, specialitate, email)
VALUES ('Test', 'Medic', 'Cardiologie', 'test.medic@test.ro');
INSERT INTO pacienti (cnp, nume, prenume, data_nasterii, sex, medic_id)
SELECT '1991231226799', 'Test', 'Pacient', DATE '1999-12-31', 'M', id
FROM medici WHERE email = 'test.medic@test.ro';
INSERT INTO parametri (cod, denumire, unitate, val_min_fizic, val_max_fizic, prag_min, prag_max)
VALUES ('T_TEST', 'Parametru de test', 'u', 0, 100, 20, 80);
INSERT INTO dispozitive (serie, model, pacient_id)
SELECT 'TEST-0001', 'Test', id FROM pacienti WHERE cnp = '1991231226799';
INSERT INTO masuratori (pacient_id, dispozitiv_id, parametru_id, valoare, masurat_la)
SELECT p.id, d.id, pr.id, 50, now() - interval '1 hour'
FROM pacienti p, dispozitive d, parametri pr
WHERE p.cnp = '1991231226799' AND d.serie = 'TEST-0001' AND pr.cod = 'T_TEST';

-- 1. Constrangerile refuza datele gresite --------------------------------
SELECT pg_temp.trebuie_sa_esueze(
    $q$INSERT INTO medici (nume, prenume, specialitate, email) VALUES ('A', 'B', 'C', 'fara-arond')$q$,
    'ck_medici_email');
SELECT pg_temp.trebuie_sa_esueze(
    $q$INSERT INTO medici (nume, prenume, specialitate, email) VALUES ('A', 'B', 'C', 'test.medic@test.ro')$q$,
    'uk_medici_email');
SELECT pg_temp.trebuie_sa_esueze(
    $q$INSERT INTO pacienti (cnp, nume, prenume, data_nasterii, sex, medic_id)
       SELECT '9500312226701', 'A', 'B', DATE '1950-03-12', 'M', id FROM medici WHERE email = 'test.medic@test.ro'$q$,
    'ck_pacienti_cnp');
SELECT pg_temp.trebuie_sa_esueze(
    $q$INSERT INTO pacienti (cnp, nume, prenume, data_nasterii, sex, medic_id)
       SELECT '1991231226799', 'A', 'B', DATE '1999-12-31', 'M', id FROM medici WHERE email = 'test.medic@test.ro'$q$,
    'uk_pacienti_cnp');
SELECT pg_temp.trebuie_sa_esueze(
    $q$INSERT INTO pacienti (cnp, nume, prenume, data_nasterii, sex, medic_id)
       SELECT '1500312226788', 'A', 'B', DATE '1950-03-12', 'X', id FROM medici WHERE email = 'test.medic@test.ro'$q$,
    'ck_pacienti_sex');
SELECT pg_temp.trebuie_sa_esueze(
    $q$INSERT INTO pacienti (cnp, nume, prenume, data_nasterii, sex, medic_id)
       VALUES ('1500312226788', 'A', 'B', DATE '1950-03-12', 'M', -1)$q$,
    'fk_pacienti_medic');
SELECT pg_temp.trebuie_sa_esueze(
    $q$INSERT INTO parametri (cod, denumire, unitate, val_min_fizic, val_max_fizic, prag_min, prag_max)
       VALUES ('X', 'Test', 'u', 0, 100, 80, 20)$q$,
    'ck_parametri_prag');
SELECT pg_temp.trebuie_sa_esueze(
    $q$INSERT INTO parametri (cod, denumire, unitate, val_min_fizic, val_max_fizic, prag_min, prag_max)
       VALUES ('Y', 'Test', 'u', 100, 0, 20, 80)$q$,
    'ck_parametri_dom');
SELECT pg_temp.trebuie_sa_esueze(
    $q$INSERT INTO masuratori (pacient_id, dispozitiv_id, parametru_id, valoare, masurat_la)
       SELECT p.id, d.id, pr.id, 50, now() + interval '1 hour'
       FROM pacienti p, dispozitive d, parametri pr
       WHERE p.cnp = '1991231226799' AND d.serie = 'TEST-0001' AND pr.cod = 'T_TEST'$q$,
    'ck_mas_timp');
SELECT pg_temp.trebuie_sa_esueze(
    $q$INSERT INTO alarme (masuratoare_id, tip) SELECT max(id), 'PREA_MARE' FROM masuratori$q$,
    'ck_alarme_tip');
SELECT pg_temp.trebuie_sa_esueze(
    $q$INSERT INTO alarme (masuratoare_id, tip, confirmata_de)
       SELECT max(m.id), 'PESTE_PRAG', min(md.id) FROM masuratori m, medici md$q$,
    'ck_alarme_confirm');
SELECT pg_temp.trebuie_sa_esueze(
    $q$DELETE FROM medici WHERE email = 'test.medic@test.ro'$q$,
    'fk_pacienti_medic');

-- 2. Cheia primara IDENTITY nu accepta valori introduse manual ----------
DO $$
BEGIN
    INSERT INTO medici (id, nume, prenume, specialitate, email) VALUES (99999, 'X', 'Y', 'Z', 'x@y.ro');
    RAISE EXCEPTION 'TEST ESUAT: GENERATED ALWAYS a acceptat o valoare manuala pentru id';
EXCEPTION
    WHEN generated_always THEN NULL;   -- eroarea asteptata
END $$;

-- 3. ON DELETE: SET NULL pentru dispozitive, CASCADE pentru masuratori --
DELETE FROM pacienti WHERE cnp = '1991231226799';
DO $$
BEGIN
    ASSERT (SELECT pacient_id FROM dispozitive WHERE serie = 'TEST-0001') IS NULL,
           'La stergerea pacientului, dispozitivul trebuie sa revina in stoc (SET NULL)';
    ASSERT NOT EXISTS (SELECT FROM masuratori m JOIN dispozitive d ON d.id = m.dispozitiv_id
                       WHERE d.serie = 'TEST-0001'),
           'La stergerea pacientului, masuratorile lui trebuie sterse (CASCADE)';
END $$;

ROLLBACK;
