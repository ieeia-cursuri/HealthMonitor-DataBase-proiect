-- Etapa 13: utilizatorii cu drepturi minime, indexurile si documentul de performanta
-- (orice varianta).
DO $$
DECLARE
    txt text;
BEGIN
    -- doi utilizatori, niciunul superutilizator
    ASSERT EXISTS (SELECT FROM pg_roles WHERE rolname = 'hm_app' AND rolcanlogin AND NOT rolsuper),
           'lipseste utilizatorul hm_app (LOGIN, fara SUPERUSER)';
    ASSERT EXISTS (SELECT FROM pg_roles WHERE rolname = 'hm_raport' AND rolcanlogin AND NOT rolsuper),
           'lipseste utilizatorul hm_raport (LOGIN, fara SUPERUSER)';

    -- aplicatia: citeste, insereaza masuratori, nu sterge masuratori
    ASSERT has_table_privilege('hm_app', 'masuratori', 'SELECT'), 'hm_app trebuie sa citeasca masuratori';
    ASSERT has_table_privilege('hm_app', 'masuratori', 'INSERT'), 'hm_app trebuie sa insereze masuratori';
    ASSERT NOT has_table_privilege('hm_app', 'masuratori', 'DELETE'), 'hm_app NU trebuie sa stearga masuratori';
    ASSERT NOT has_table_privilege('hm_app', 'masuratori', 'UPDATE'), 'hm_app NU trebuie sa modifice masuratori';
    ASSERT NOT has_table_privilege('hm_app', 'alarme', 'DELETE'), 'hm_app NU trebuie sa stearga alarme';

    -- raportarea: view-urile da, tabelele nu, nicio scriere
    ASSERT has_table_privilege('hm_raport', 'v_ultima_masurare', 'SELECT'), 'hm_raport trebuie sa citeasca v_ultima_masurare';
    ASSERT NOT has_table_privilege('hm_raport', 'pacienti', 'SELECT'), 'hm_raport NU trebuie sa citeasca pacienti';
    ASSERT NOT EXISTS (SELECT FROM information_schema.role_table_grants
                       WHERE grantee = 'hm_raport' AND privilege_type <> 'SELECT'),
           'hm_raport trebuie sa aiba doar drepturi de citire';

    -- cel putin un index creat pentru masuratori, pe langa cheia primara
    ASSERT EXISTS (SELECT FROM pg_indexes WHERE tablename = 'masuratori'
                   AND indexname <> 'pk_masuratori'),
           'masuratori nu are niciun index (sql/07_indexuri.sql)';

    -- documentul cu masuratorile de performanta
    ASSERT (pg_stat_file('/proiect/docs/performanta.md', true)).size > 0, 'lipseste docs/performanta.md';
    txt := lower(pg_read_file('/proiect/docs/performanta.md'));
    ASSERT position('explain' IN txt) > 0 AND position('ms' IN txt) > 0,
           'docs/performanta.md trebuie sa contina planurile (EXPLAIN) si timpii masurati';
END $$;

-- comportamentul real, ca hm_app: o valoare anormala trece si creeaza alarma
BEGIN;
DO $$
DECLARE
    v_serie text; v_cod text; v_prag numeric; v_max numeric;
BEGIN
    SELECT d.serie, p.cod, p.prag_max, p.val_max_fizic INTO v_serie, v_cod, v_prag, v_max
    FROM dispozitive d JOIN dispozitiv_parametri dp ON dp.dispozitiv_id = d.id
    JOIN parametri p ON p.id = dp.parametru_id
    WHERE d.activ AND d.pacient_id IS NOT NULL ORDER BY d.id, p.id LIMIT 1;

    SET LOCAL ROLE hm_app;
    CALL sp_inregistreaza_masurare(v_serie, v_cod, least(v_prag + 1, v_max));
    BEGIN
        DELETE FROM masuratori WHERE id = (SELECT max(id) FROM masuratori);
        RAISE EXCEPTION 'TEST ESUAT: hm_app a putut sterge o masuratoare';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    RESET ROLE;
END $$;
ROLLBACK;
