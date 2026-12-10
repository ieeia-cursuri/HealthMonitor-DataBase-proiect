-- Etapa 09: interogarile de agregare exista si folosesc elementele cerute.
-- Fisierul este rulat de runner inainte de teste (sql/interogari/*.sql).
DO $$
DECLARE
    f   text := '/proiect/sql/interogari/09_agregare.sql';
    txt text;
    cuv text;
BEGIN
    ASSERT (pg_stat_file(f, true)).size > 0, 'lipseste ' || f;
    txt := lower(pg_read_file(f));
    FOREACH cuv IN ARRAY ARRAY['group by', 'having', 'count(', 'avg(', 'min(', 'max(',
                               'percentile_cont', 'filter', 'date_bin'] LOOP
        ASSERT position(cuv IN txt) > 0,
               '09_agregare.sql nu foloseste "' || cuv || '"';
    END LOOP;
    ASSERT (SELECT count(*) FROM regexp_matches(txt, '(^|\n)\s*select\s', 'g')) >= 7,
           '09_agregare.sql are prea putine interogari (minim 7)';
END $$;
