-- =====================================================================
-- Etapa 6 – generatorul exemplului cardiac.
-- 21 de surse (5 CardioBand x 4 parametri + 1 ThermoPatch x 1) x 673..676
-- momente (7 zile, pas de 15 minute, in functie de minutul rularii).
-- =====================================================================
DO $$
DECLARE
    n bigint;
    procent numeric;
BEGIN
    SELECT count(*) INTO n FROM masuratori;
    ASSERT n BETWEEN 21 * 673 AND 21 * 676,
           format('Sunt asteptate intre %s si %s masuratori, exista %s', 21 * 673, 21 * 676, n);

    -- fiecare pereche (pacient, parametru) are acelasi numar de valori
    ASSERT (SELECT count(DISTINCT c) FROM (SELECT count(*) AS c FROM masuratori
                                           GROUP BY pacient_id, parametru_id) x) = 1,
           'Toate seriile (pacient, parametru) trebuie sa aiba acelasi numar de valori';
    ASSERT (SELECT count(*) FROM (SELECT DISTINCT pacient_id, parametru_id FROM masuratori) x) = 21,
           'Sunt asteptate 21 de serii (pacient, parametru)';

    -- doar pacientii cu dispozitive au masuratori (1-5); 6-10 nu au dispozitive
    ASSERT NOT EXISTS (SELECT FROM masuratori WHERE pacient_id > 5),
           'Pacientii 6-10 nu au dispozitive, deci nu au masuratori';

    -- rotunjirea: temperatura cu o zecimala, restul fara zecimale
    ASSERT NOT EXISTS (SELECT FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
                       WHERE p.cod <> 'TEMP' AND m.valoare <> round(m.valoare)),
           'Valorile (in afara de TEMP) trebuie rotunjite la intreg';
    ASSERT NOT EXISTS (SELECT FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
                       WHERE p.cod = 'TEMP' AND m.valoare <> round(m.valoare, 1)),
           'Temperatura trebuie rotunjita la o zecimala';

    -- aproximativ 2% valori anormale (anomaliile rare); intervalul este larg,
    -- pentru ca valorile sunt aleatoare
    SELECT 100.0 * count(*) FILTER (WHERE m.valoare NOT BETWEEN p.prag_min AND p.prag_max) / count(*)
    INTO procent
    FROM masuratori m JOIN parametri p ON p.id = m.parametru_id;
    ASSERT procent BETWEEN 0.5 AND 5,
           format('Procentul de valori anormale este %s%%; asteptat in jur de 2%%', round(procent, 2));
END $$;
