-- Etapa 11: interogarile cu functii fereastra exista si folosesc elementele cerute.
-- Fisierul este rulat de runner inainte de teste (sql/interogari/*.sql).
DO $$
DECLARE
    f   text := '/proiect/sql/interogari/11_ferestre.sql';
    txt text;
    cuv text;
BEGIN
    ASSERT (pg_stat_file(f, true)).size > 0, 'lipseste ' || f;
    txt := lower(pg_read_file(f));
    FOREACH cuv IN ARRAY ARRAY['over', 'partition by', 'lag(', 'row_number()', 'rank()',
                               'preceding'] LOOP
        ASSERT position(cuv IN txt) > 0,
               '11_ferestre.sql nu foloseste "' || cuv || '"';
    END LOOP;
    ASSERT (SELECT count(*) FROM regexp_matches(txt, '(^|\n)\s*(select|with)\s', 'g')) >= 6,
           '11_ferestre.sql are prea putine interogari (minim 6)';
END $$;
