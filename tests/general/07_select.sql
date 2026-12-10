-- Etapa 07: interogarile simple exista si folosesc elementele cerute.
-- Fisierul este rulat de runner inainte de teste (sql/interogari/*.sql), deci
-- aici verificam doar ca exista si ca acopera conceptele lucrarii.
DO $$
DECLARE
    f   text := '/proiect/sql/interogari/07_select.sql';
    txt text;
    cuv text;
BEGIN
    ASSERT (pg_stat_file(f, true)).size > 0, 'lipseste ' || f;
    txt := lower(pg_read_file(f));
    FOREACH cuv IN ARRAY ARRAY['select', 'where', 'order by', 'limit', 'offset',
                               'case', 'like', 'to_char', 'age(', 'interval'] LOOP
        ASSERT position(cuv IN txt) > 0,
               '07_select.sql nu foloseste "' || cuv || '"';
    END LOOP;
    -- cel putin 7 interogari (cele comune; extensia le adauga pe ale ei)
    ASSERT (SELECT count(*) FROM regexp_matches(txt, '(^|\n)\s*select\s', 'g')) >= 7,
           '07_select.sql are prea putine interogari (minim 7)';
END $$;
