-- Etapa 09 (exemplul cardiac): rezultatele agregarilor si regulile lor.
DO $$
BEGIN
    -- 1. pacienti pe medic cu LEFT JOIN + count(pc.id): 4, 4, 2, 0
    ASSERT (SELECT array_agg(n ORDER BY n DESC) FROM (
                SELECT count(pc.id) AS n FROM medici md
                LEFT JOIN pacienti pc ON pc.medic_id = md.id GROUP BY md.id) x)
           = ARRAY[4, 4, 2, 0]::bigint[], 'pacienti pe medic: 4, 4, 2, 0';

    -- count(*) numara randurile, count(coloana) doar valorile ne-NULL
    ASSERT (SELECT (count(*), count(telefon)) FROM pacienti)::text = '(10,4)',
           'count(*) = 10 si count(telefon) = 4';

    -- valori pe parametru: 4 parametri x 5 pacienti, TEMP la un singur pacient
    ASSERT (SELECT count(DISTINCT n) FROM (
                SELECT count(*) AS n FROM masuratori WHERE parametru_id <> 5
                GROUP BY parametru_id) x) = 1, 'parametrii bratarii au acelasi numar de valori';
    ASSERT (SELECT count(*) FROM masuratori WHERE parametru_id <> 5)
         = 20 * (SELECT count(*) FROM masuratori WHERE parametru_id = 5),
           'fiecare parametru al bratarii are de 5 ori mai multe valori decat TEMP';

    -- date_bin pe 15 minute: fiecare interval are exact cele 21 de surse
    ASSERT NOT EXISTS (SELECT 1 FROM masuratori
                       GROUP BY date_bin('15 minutes', masurat_la, TIMESTAMPTZ '2000-01-01')
                       HAVING count(*) <> 21), 'un interval de 15 minute nu are 21 de valori';

    -- mediana este robusta la o valoare aberanta, media nu
    ASSERT (SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY v)
            FROM (VALUES (72), (75), (78), (80), (180)) t(v)) = 78, 'mediana';
    ASSERT (SELECT avg(v) FROM (VALUES (72), (75), (78), (80), (180)) t(v)) = 97, 'media';

    -- HAVING filtreaza grupurile: nicio pereche pacient-parametru nu are peste 5% anormale
    ASSERT NOT EXISTS (SELECT 1 FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
                       GROUP BY m.pacient_id, p.cod
                       HAVING count(*) FILTER (WHERE m.valoare NOT BETWEEN p.prag_min AND p.prag_max)
                              > 0.05 * count(*)),
           'o pereche pacient-parametru are peste 5% valori anormale';
END $$;
