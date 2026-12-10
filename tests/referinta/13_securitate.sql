-- Etapa 13 (exemplul cardiac): indexurile, drepturile exacte si tranzactiile.

-- indexurile justificate in docs/performanta.md, cu coloanele in ordinea corecta
DO $$
BEGIN
    ASSERT (SELECT indexdef FROM pg_indexes WHERE indexname = 'ix_mas_pac_param_timp')
         = 'CREATE INDEX ix_mas_pac_param_timp ON public.masuratori USING btree (pacient_id, parametru_id, masurat_la DESC)',
           'ix_mas_pac_param_timp: (pacient_id, parametru_id, masurat_la DESC)';
    ASSERT EXISTS (SELECT FROM pg_indexes WHERE indexname = 'ix_mas_timp'), 'lipseste ix_mas_timp';
    ASSERT NOT EXISTS (SELECT FROM pg_indexes WHERE tablename = 'alarme' AND indexdef LIKE '%generata_la%'),
           'indexul pe alarme(generata_la) nu este justificat';

    -- drepturile pe coloane: aplicatia confirma alarmele, dar nu le schimba tipul
    ASSERT has_column_privilege('hm_app', 'alarme', 'confirmata_la', 'UPDATE'), 'confirmata_la';
    ASSERT NOT has_column_privilege('hm_app', 'alarme', 'tip', 'UPDATE'), 'tip';
    -- triggerele scriu cu drepturile aplicatiei: alarme si audit doar INSERT
    ASSERT has_table_privilege('hm_app', 'audit_pacienti', 'INSERT'), 'audit: INSERT';
    ASSERT NOT has_table_privilege('hm_app', 'audit_pacienti', 'DELETE'), 'audit: fara DELETE';
    ASSERT has_function_privilege('hm_app', 'sp_confirma_alarma(bigint, integer)', 'EXECUTE'), 'sp_confirma_alarma';
    -- raportarea citeste exact cele 4 view-uri acordate si view-ul materializat
    -- (information_schema nu listeaza view-urile materializate)
    ASSERT (SELECT array_agg(table_name::text ORDER BY table_name) FROM information_schema.role_table_grants
            WHERE grantee = 'hm_raport')
         = ARRAY['v_alarme_active', 'v_fisa_pacient', 'v_statistici_zilnice', 'v_ultima_masurare'],
           'view-urile citite de hm_raport';
    ASSERT has_table_privilege('hm_raport', 'mv_statistici_zilnice', 'SELECT'), 'mv_statistici_zilnice';
END $$;

-- tranzactii: SAVEPOINT anuleaza doar ce a urmat dupa el, ROLLBACK anuleaza tot
BEGIN;
UPDATE parametri SET prag_max = 110 WHERE cod = 'HR';
SAVEPOINT sp1;
UPDATE parametri SET prag_max = 120 WHERE cod = 'HR';
ROLLBACK TO sp1;
DO $$ BEGIN
    ASSERT (SELECT prag_max FROM parametri WHERE cod = 'HR') = 110, 'dupa ROLLBACK TO sp1: 110';
END $$;
ROLLBACK;
DO $$ BEGIN
    ASSERT (SELECT prag_max FROM parametri WHERE cod = 'HR') = 100, 'dupa ROLLBACK: 100';
END $$;
