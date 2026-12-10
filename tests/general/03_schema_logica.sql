-- =====================================================================
-- Etapa 3 – schema logica: docs/schema-logica.md exista si descrie
-- tabelele cu tipuri, chei primare si chei straine.
-- =====================================================================
DO $$
DECLARE
    s text;
    nr_tabele int;
BEGIN
    ASSERT (pg_stat_file('/proiect/docs/schema-logica.md', true)).size > 0,
           'Lipseste docs/schema-logica.md';
    s := pg_read_file('/proiect/docs/schema-logica.md');

    -- fiecare tabel are un titlu "## nume_tabel" sau un rand de tabel care incepe cu numele lui
    SELECT count(*) INTO nr_tabele FROM regexp_matches(s, '^#{2,3}\s+[a-z_]+', 'gn');
    ASSERT nr_tabele >= 8,
           format('docs/schema-logica.md descrie %s tabele (titluri ## nume_tabel); sunt necesare cel putin 8', nr_tabele);
    ASSERT s ~ '\mPK\M', 'docs/schema-logica.md trebuie sa marcheze cheile primare (PK)';
    ASSERT s ~ '\mFK\M', 'docs/schema-logica.md trebuie sa marcheze cheile straine (FK)';
    ASSERT s ~* 'timestamptz', 'Momentele in timp trebuie sa foloseasca tipul timestamptz';
    ASSERT s ~* 'numeric', 'Valorile masurate trebuie sa foloseasca tipul numeric';
END $$;
