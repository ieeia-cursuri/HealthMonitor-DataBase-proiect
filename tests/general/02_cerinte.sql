-- =====================================================================
-- Etapa 2 – analiza cerintelor: documentele proiectului.
-- Verifica existenta cerintelor si a diagramei E-A si un minim de continut.
-- =====================================================================
DO $$
DECLARE
    cerinte text;
    nr_cerinte int;
BEGIN
    ASSERT (pg_stat_file('/proiect/docs/model-ea.png', true)).size > 0,
           'Lipseste diagrama E-A: docs/model-ea.png';
    ASSERT (pg_stat_file('/proiect/docs/cerinte.md', true)).size > 0,
           'Lipseste docs/cerinte.md';

    cerinte := pg_read_file('/proiect/docs/cerinte.md');
    -- cerintele sunt elemente de lista: "1. ...", "- R1. ..." sau "- ..."
    SELECT count(*) INTO nr_cerinte
    FROM regexp_matches(cerinte, '^\s*(\d+\.|-\s+R\d+\.)\s+\S', 'gn');
    ASSERT nr_cerinte >= 8,
           format('docs/cerinte.md are %s cerinte numerotate; sunt necesare cel putin 8', nr_cerinte);
    ASSERT cerinte ~* 'cardinalitat',
           'docs/cerinte.md trebuie sa contina cardinalitatile relatiilor';
END $$;
