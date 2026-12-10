-- =====================================================================
-- Etapa 1 – mediul de lucru: fisierele proiectului.
-- Proiectul este montat in containerul de test la /proiect (doar citire),
-- deci serverul poate citi fisierele cu pg_stat_file si pg_read_file.
-- =====================================================================
DO $$
DECLARE
    compose text;
    f text;
BEGIN
    -- fisierele si folderele cerute de livrabilul lucrarii 1
    FOREACH f IN ARRAY ARRAY['docker-compose.yml', 'README.md', '.gitignore', 'sql', 'data', 'docs'] LOOP
        ASSERT (pg_stat_file('/proiect/' || f, true)).modification IS NOT NULL,
               format('Lipseste %s din folderul proiectului', f);
    END LOOP;

    compose := pg_read_file('/proiect/docker-compose.yml');
    ASSERT compose ~ 'image:\s*postgres:18',
           'docker-compose.yml trebuie sa foloseasca imaginea postgres:18';
    ASSERT compose ~ 'POSTGRES_DB:\s*healthmonitor',
           'Baza de date trebuie sa se numeasca healthmonitor (POSTGRES_DB)';
    ASSERT compose ~ 'timezone=Europe/Bucharest',
           'Serverul trebuie pornit cu fusul orar Europe/Bucharest';
    ASSERT compose ~ ':/var/lib/postgresql',
           'Datele bazei trebuie pastrate intr-un volum montat la /var/lib/postgresql';
    ASSERT compose ~ '\./data:/data',
           'Folderul data al proiectului trebuie montat in container la /data';
END $$;
