-- Etapa 08: interogarile cu JOIN exista si folosesc elementele cerute.
-- Fisierul este rulat de runner inainte de teste (sql/interogari/*.sql).
DO $$
DECLARE
    f   text := '/proiect/sql/interogari/08_join.sql';
    txt text;
    cuv text;
BEGIN
    ASSERT (pg_stat_file(f, true)).size > 0, 'lipseste ' || f;
    txt := lower(pg_read_file(f));
    FOREACH cuv IN ARRAY ARRAY['join', 'left join', ' on ', 'is null'] LOOP
        ASSERT position(cuv IN txt) > 0,
               '08_join.sql nu foloseste "' || cuv || '"';
    END LOOP;
    ASSERT (SELECT count(*) FROM regexp_matches(txt, '(^|\n)\s*select\s', 'g')) >= 6,
           '08_join.sql are prea putine interogari (minim 6)';
    -- self-join: acelasi tabel apare de cel putin doua ori intr-un FROM/JOIN cu aliasuri diferite
    ASSERT txt ~ 'masuratori\s+(as\s+)?\w+\s+(inner\s+)?join\s+masuratori\s',
           '08_join.sql nu contine un self-join pe masuratori';
END $$;
