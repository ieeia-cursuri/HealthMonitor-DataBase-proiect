-- =====================================================================
-- Etapa 5 – datele de referinta, cerintele temei (orice varianta):
--   * cel putin 3 medici, 10 pacienti si 5 consultatii;
--   * cel putin un dispozitiv in stoc (fara pacient);
--   * data/pacienti.csv are cel putin 5 pacienti;
--   * toate tabelele au date, in afara de masuratori si alarme
--     (masuratorile vin din generator, lucrarea 6).
-- =====================================================================
DO $$
DECLARE
    t record;
    n bigint;
    csv text;
BEGIN
    ASSERT (SELECT count(*) FROM medici) >= 3, 'Sunt necesari cel putin 3 medici';
    ASSERT (SELECT count(*) FROM pacienti) >= 10, 'Sunt necesari cel putin 10 pacienti';
    ASSERT (SELECT count(*) FROM consultatii) >= 5, 'Sunt necesare cel putin 5 consultatii';
    ASSERT EXISTS (SELECT FROM dispozitive WHERE pacient_id IS NULL),
           'Cel putin un dispozitiv trebuie sa fie in stoc (pacient_id NULL)';

    ASSERT (pg_stat_file('/proiect/data/pacienti.csv', true)).size > 0,
           'Lipseste data/pacienti.csv';
    csv := pg_read_file('/proiect/data/pacienti.csv');
    ASSERT (SELECT count(*) FROM regexp_matches(csv, '^\d{13},', 'gn')) >= 5,
           'data/pacienti.csv trebuie sa contina cel putin 5 pacienti (randuri care incep cu CNP-ul)';

    FOR t IN SELECT table_name FROM information_schema.tables
             WHERE table_schema = 'public' AND table_type = 'BASE TABLE'
               AND table_name NOT IN ('masuratori', 'alarme')
               AND table_name NOT LIKE 'audit\_%'      -- tabelele de audit (lucrarea 12) pornesc goale
    LOOP
        EXECUTE format('SELECT count(*) FROM %I', t.table_name) INTO n;
        ASSERT n > 0, format('Tabelul %s nu are date in 02_seed.sql', t.table_name);
    END LOOP;
END $$;
