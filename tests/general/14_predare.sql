-- Etapa 14: lista de verificare inainte de predare (orice varianta).
-- Reconstructia de la zero o face chiar runner-ul (sql/NN_*.sql, de doua ori);
-- aici se verifica fisierele cerute si comentariile interogarilor.
DO $$
DECLARE
    f        text;
    linie    text;
    cod      text;
    in_cmd   boolean;
    nr_linie int;
    lipsa    text[] := '{}';
BEGIN
    -- scripturile 01..07
    FOR i IN 1..7 LOOP
        IF NOT EXISTS (SELECT FROM pg_ls_dir('/proiect/sql') AS n
                       WHERE n ~ ('^0' || i || '_.*\.sql$') AND n !~ '_teste') THEN
            lipsa := lipsa || format('sql/0%s_*.sql', i);
        END IF;
    END LOOP;
    -- documentele proiectului
    FOREACH f IN ARRAY ARRAY['README.md', 'docs/cerinte.md', 'docs/schema-logica.md',
                             'docs/performanta.md'] LOOP
        IF (pg_stat_file('/proiect/' || f, true)).size IS NULL THEN
            lipsa := lipsa || f;
        END IF;
    END LOOP;
    IF NOT EXISTS (SELECT FROM pg_ls_dir('/proiect/docs') AS n WHERE n ~* '^model-ea.*\.(png|jpg|svg|pdf)$') THEN
        lipsa := lipsa || 'docs/model-ea.png'::text;
    END IF;
    ASSERT cardinality(lipsa) = 0, 'lipsesc: ' || array_to_string(lipsa, ', ');

    -- fiecare interogare din sql/interogari/ incepe cu un comentariu
    FOR f IN SELECT n FROM pg_ls_dir('/proiect/sql/interogari') AS n WHERE n ~ '\.sql$' ORDER BY n LOOP
        in_cmd := false;
        nr_linie := 0;
        FOR linie IN SELECT string_to_table(pg_read_file('/proiect/sql/interogari/' || f), E'\n') LOOP
            nr_linie := nr_linie + 1;
            IF NOT in_cmd AND btrim(linie, E' \t\r') <> '' THEN
                ASSERT ltrim(linie, E' \t') LIKE '--%',
                       format('sql/interogari/%s, linia %s: interogarea nu are un comentariu inainte', f, nr_linie);
                in_cmd := true;
            END IF;
            cod := rtrim(regexp_replace(linie, '--.*$', ''), E' \t\r');
            IF cod LIKE '%;' THEN
                in_cmd := false;
            END IF;
        END LOOP;
    END LOOP;
END $$;
