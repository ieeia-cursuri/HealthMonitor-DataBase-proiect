-- =====================================================================
-- Etapa 4 – cerintele schemei, valabile pentru orice varianta:
--   * cel putin 8 tabele;
--   * cel putin o relatie N:M (tabel de legatura);
--   * cel putin 5 constrangeri CHECK;
--   * toate constrangerile au nume explicit (pk_, uk_, fk_, ck_ ...).
-- Faptul ca 01_schema.sql ruleaza de doua ori fara erori il verifica
-- rulatorul de teste.
-- =====================================================================
DO $$
DECLARE
    nr_tabele  int;
    nr_check   int;
    nr_nm      int;
    implicite  text;
BEGIN
    SELECT count(*) INTO nr_tabele
    FROM information_schema.tables
    WHERE table_schema = 'public' AND table_type = 'BASE TABLE';
    ASSERT nr_tabele >= 8, format('Schema are %s tabele; sunt necesare cel putin 8', nr_tabele);

    -- tabel de legatura: o cheie primara sau unica formata din cel putin doua coloane,
    -- fiecare fiind cheie straina, catre cel putin doua tabele diferite
    SELECT count(*) INTO nr_nm
    FROM pg_constraint k
    JOIN pg_class t ON t.oid = k.conrelid
    JOIN pg_namespace n ON n.oid = t.relnamespace AND n.nspname = 'public'
    WHERE k.contype IN ('p', 'u')
      AND cardinality(k.conkey) >= 2
      AND (SELECT count(DISTINCT f.confrelid)
           FROM pg_constraint f
           WHERE f.conrelid = k.conrelid AND f.contype = 'f'
             AND f.conkey <@ k.conkey) >= 2;
    ASSERT nr_nm >= 1, 'Schema trebuie sa contina cel putin o relatie N:M (tabel de legatura)';

    SELECT count(*) INTO nr_check
    FROM pg_constraint k
    JOIN pg_namespace n ON n.oid = k.connamespace AND n.nspname = 'public'
    WHERE k.contype = 'c';
    ASSERT nr_check >= 5, format('Schema are %s constrangeri CHECK; sunt necesare cel putin 5', nr_check);

    -- numele generate automat de PostgreSQL se termina in _pkey, _key, _fkey, _check, _excl
    SELECT string_agg(k.conname, ', ') INTO implicite
    FROM pg_constraint k
    JOIN pg_namespace n ON n.oid = k.connamespace AND n.nspname = 'public'
    WHERE k.contype IN ('p', 'u', 'f', 'c', 'x')
      AND k.conname ~ '_(pkey|key|fkey|check|excl)$';
    ASSERT implicite IS NULL,
           format('Constrangeri fara nume explicit (CONSTRAINT nume ...): %s', implicite);
END $$;
