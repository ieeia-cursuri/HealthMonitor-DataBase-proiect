-- Etapa 10: view-urile cerute exista si dau rezultate coerente (orice varianta).
DO $$
DECLARE
    v   text;
    f   text := '/proiect/sql/interogari/10_subinterogari.sql';
    txt text;
BEGIN
    FOREACH v IN ARRAY ARRAY['v_ultima_masurare', 'v_statistici_zilnice',
                             'v_alarme_active', 'v_fisa_pacient'] LOOP
        ASSERT EXISTS (SELECT FROM pg_views WHERE schemaname = 'public' AND viewname = v),
               'lipseste view-ul ' || v || ' (sql/04_views.sql)';
    END LOOP;
    ASSERT EXISTS (SELECT FROM pg_matviews WHERE schemaname = 'public'),
           'sql/04_views.sql trebuie sa creeze cel putin un view materializat';

    -- v_ultima_masurare: un rand pentru fiecare pereche (pacient, parametru) cu masuratori,
    -- iar valoarea este chiar ultima
    ASSERT (SELECT count(*) FROM v_ultima_masurare)
         = (SELECT count(*) FROM (SELECT DISTINCT pacient_id, parametru_id FROM masuratori) x),
           'v_ultima_masurare trebuie sa aiba cate un rand pe pereche pacient-parametru';
    ASSERT NOT EXISTS (SELECT FROM v_ultima_masurare v JOIN parametri p ON p.cod = v.cod
                       WHERE v.masurat_la <> (SELECT max(masurat_la) FROM masuratori m
                                              WHERE m.pacient_id = v.pacient_id
                                                AND m.parametru_id = p.id)),
           'v_ultima_masurare nu intoarce ultima masuratoare';

    -- v_statistici_zilnice acopera toate masuratorile
    ASSERT (SELECT sum(nr_valori) FROM v_statistici_zilnice) = (SELECT count(*) FROM masuratori),
           'v_statistici_zilnice nu numara toate masuratorile';

    -- v_fisa_pacient: cate un rand pentru fiecare pacient
    ASSERT (SELECT count(*) FROM v_fisa_pacient) = (SELECT count(*) FROM pacienti),
           'v_fisa_pacient trebuie sa aiba cate un rand pentru fiecare pacient';

    -- fisierul de interogari foloseste subinterogari si CTE
    ASSERT (pg_stat_file(f, true)).size > 0, 'lipseste ' || f;
    txt := lower(pg_read_file(f));
    ASSERT position('exists' IN txt) > 0, '10_subinterogari.sql nu foloseste EXISTS / NOT EXISTS';
    ASSERT txt ~ '(^|\n)\s*with\s', '10_subinterogari.sql nu foloseste CTE (WITH)';
    ASSERT txt ~ '\),\s*\w+\s+as\s*\(', '10_subinterogari.sql nu are doua CTE-uri inlantuite';
END $$;
