-- =====================================================================
-- Etapa 5 – datele de referinta ale exemplului cardiac.
-- TRUNCATE ... RESTART IDENTITY face ca identificatorii sa fie mereu aceiasi,
-- oricate rulari ar avea 02_seed.sql.
-- =====================================================================
DO $$
BEGIN
    ASSERT (SELECT count(*) FROM medici) = 4, 'Sunt asteptati 4 medici';
    ASSERT (SELECT count(*) FROM parametri) = 5, 'Sunt asteptati 5 parametri (HR, BP_SYS, BP_DIA, SPO2, TEMP)';
    ASSERT (SELECT count(*) FROM pacienti) = 10, 'Sunt asteptati 10 pacienti (5 in script + 5 din CSV)';
    ASSERT (SELECT count(*) FROM dispozitive) = 7, 'Sunt asteptate 7 dispozitive';
    ASSERT (SELECT count(*) FROM dispozitiv_parametri) = 25,
           'Sunt asteptate 25 de asocieri: 6 CardioBand x 4 parametri + 1 ThermoPatch x 1';
    ASSERT (SELECT count(*) FROM consultatii) = 5, 'Sunt asteptate 5 consultatii';

    -- identificatorii sunt stabili
    ASSERT (SELECT nume || ' ' || prenume FROM pacienti WHERE id = 1) = 'Matei Ion',
           'Pacientul 1 trebuie sa fie Matei Ion (RESTART IDENTITY)';
    -- importul din CSV: ordinea din fisier si medicul gasit dupa e-mail
    ASSERT (SELECT nume || ' ' || prenume FROM pacienti WHERE id = 6) = 'Stan Ioana',
           'Pacientul 6 trebuie sa fie primul rand din data/pacienti.csv (Stan Ioana)';
    ASSERT (SELECT m.email FROM pacienti p JOIN medici m ON m.id = p.medic_id WHERE p.cnp = '2800505226706')
           = 'maria.ionescu@clinica.ro',
           'Stan Ioana trebuie sa aiba medicul din CSV (maria.ionescu@clinica.ro)';

    -- dispozitivul din stoc si medicul fara pacienti
    ASSERT (SELECT serie FROM dispozitive WHERE pacient_id IS NULL) = 'HM-CARD-0099',
           'HM-CARD-0099 trebuie sa fie singurul dispozitiv in stoc';
    ASSERT NOT EXISTS (SELECT FROM pacienti p JOIN medici m ON m.id = p.medic_id
                       WHERE m.email = 'dana.stoica@clinica.ro'),
           'Medicul Stoica Dana nu are inca pacienti';
    -- NULL: comparatia cu = NULL nu gaseste nimic, IS NULL gaseste pacientii fara telefon
    ASSERT (SELECT count(*) FROM pacienti WHERE telefon = NULL) = 0, '= NULL nu trebuie sa gaseasca randuri';
    ASSERT (SELECT count(*) FROM pacienti WHERE telefon IS NULL) = 6, '6 pacienti nu au telefon';
END $$;
