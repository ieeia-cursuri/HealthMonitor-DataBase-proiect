-- Etapa 11 (exemplul cardiac): rezultatele functiilor fereastra.
DO $$
BEGIN
    -- row_number() = 1 da acelasi rezultat ca DISTINCT ON din v_ultima_masurare
    ASSERT NOT EXISTS (
        SELECT pacient_id, cod, valoare, masurat_la FROM v_ultima_masurare
        EXCEPT
        SELECT pacient_id, cod, valoare, masurat_la FROM (
            SELECT m.pacient_id, p.cod, m.valoare, m.masurat_la,
                   row_number() OVER (PARTITION BY m.pacient_id, m.parametru_id
                                      ORDER BY m.masurat_la DESC) AS rn
            FROM masuratori m JOIN parametri p ON p.id = m.parametru_id) x
        WHERE rn = 1), 'row_number() = 1 difera de DISTINCT ON';

    -- lag() intoarce NULL doar pe primul rand din fiecare partitie (21 de serii)
    ASSERT (SELECT count(*) FROM (
                SELECT lag(valoare) OVER (PARTITION BY pacient_id, parametru_id
                                          ORDER BY masurat_la) AS ant
                FROM masuratori) x WHERE ant IS NULL) = 21, 'lag: 21 de valori NULL';

    -- media mobila pe 2 ore (RANGE): fereastra unui rand din interior are 9 valori
    ASSERT (SELECT max(n) FROM (
                SELECT count(*) OVER (ORDER BY masurat_la
                                      RANGE BETWEEN interval '2 hours' PRECEDING AND CURRENT ROW) AS n
                FROM masuratori WHERE pacient_id = 1 AND parametru_id = 1) x) = 9,
           'fereastra de 2 ore trebuie sa aiba 9 valori (8 pasi de 15 minute + randul curent)';

    -- rank() lasa goluri dupa egalitati, dense_rank() nu
    ASSERT (SELECT array_agg(r ORDER BY v DESC) FROM (
                SELECT v, rank() OVER (ORDER BY v DESC) AS r
                FROM (VALUES (5), (3), (3), (1)) t(v)) x) = ARRAY[1, 2, 2, 4]::bigint[], 'rank';
    ASSERT (SELECT array_agg(r ORDER BY v DESC) FROM (
                SELECT v, dense_rank() OVER (ORDER BY v DESC) AS r
                FROM (VALUES (5), (3), (3), (1)) t(v)) x) = ARRAY[1, 2, 2, 3]::bigint[], 'dense_rank';

    -- gaps and islands pe o serie cunoscuta: N A A N A A A N -> episoadele de 2 si 3 valori
    ASSERT (SELECT array_agg(n ORDER BY inceput) FROM (
                SELECT min(t) AS inceput, count(*) AS n FROM (
                    SELECT t, anormal,
                           row_number() OVER (ORDER BY t)
                         - row_number() OVER (PARTITION BY anormal ORDER BY t) AS grp
                    FROM (VALUES (1, false), (2, true), (3, true), (4, false),
                                 (5, true), (6, true), (7, true), (8, false)) s(t, anormal)) g
                WHERE anormal GROUP BY grp) e) = ARRAY[2, 3]::bigint[], 'gaps and islands';

    -- generatorul nu are pene: toate pauzele dintre transmisii sunt de 15 minute
    ASSERT NOT EXISTS (
        SELECT 1 FROM (
            SELECT masurat_la - lag(masurat_la) OVER (PARTITION BY dispozitiv_id
                                                      ORDER BY masurat_la) AS pauza
            FROM (SELECT DISTINCT dispozitiv_id, masurat_la FROM masuratori) t) x
        WHERE pauza <> interval '15 minutes'), 'exista o pauza diferita de 15 minute';
END $$;
