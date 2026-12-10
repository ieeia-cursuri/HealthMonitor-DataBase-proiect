-- =====================================================================
-- Etapa 0 – serverul de baze de date raspunde si are versiunea potrivita.
-- Un test este un bloc DO: daca o conditie ASSERT este falsa, blocul
-- se opreste cu eroare, iar rulatorul de teste marcheaza fisierul cu [ESEC].
-- =====================================================================
DO $$
BEGIN
    ASSERT current_setting('server_version_num')::int >= 180000,
           'Este nevoie de PostgreSQL 18 sau mai nou';
    ASSERT current_database() = 'healthmonitor',
           'Baza de date trebuie sa se numeasca healthmonitor';
END $$;
