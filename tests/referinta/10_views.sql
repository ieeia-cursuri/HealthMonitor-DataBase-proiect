-- Etapa 10 (exemplul cardiac): continutul view-urilor si regulile subinterogarilor.
DO $$
BEGIN
    ASSERT (SELECT count(*) FROM v_ultima_masurare) = 21, 'v_ultima_masurare: 21 de randuri';

    -- fisa: 6 dispozitive atribuite, 5 pacienti cu consultatii
    ASSERT (SELECT sum(nr_dispozitive) FROM v_fisa_pacient) = 6, 'v_fisa_pacient: 6 dispozitive';
    ASSERT (SELECT count(ultima_consultatie) FROM v_fisa_pacient) = 5, 'v_fisa_pacient: 5 consultati';

    -- statistici zilnice: 21 de surse x 8 zile calendaristice (inceputul si sfarsitul sunt partiale)
    ASSERT (SELECT count(*) FROM v_statistici_zilnice)
         = 21 * (SELECT count(DISTINCT zi) FROM v_statistici_zilnice), 'v_statistici_zilnice';

    -- view-ul materializat are acelasi continut ca view-ul din care provine
    ASSERT NOT EXISTS (SELECT * FROM mv_statistici_zilnice EXCEPT SELECT * FROM v_statistici_zilnice),
           'mv_statistici_zilnice difera de v_statistici_zilnice';

    -- NOT EXISTS: fara valori anormale in 3 zile sunt exact pacientii fara masuratori (6..10)
    ASSERT (SELECT array_agg(pc.id ORDER BY pc.id) FROM pacienti pc
            WHERE NOT EXISTS (SELECT 1 FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
                              WHERE m.pacient_id = pc.id
                                AND m.masurat_la >= now() - interval '3 days'
                                AND m.valoare NOT BETWEEN p.prag_min AND p.prag_max))
           = ARRAY[6, 7, 8, 9, 10], 'NOT EXISTS: pacientii 6..10';

    -- capcana NOT IN: un NULL in lista face conditia necunoscuta pentru orice valoare
    ASSERT NOT EXISTS (SELECT 1 WHERE 3 NOT IN (SELECT 1 UNION SELECT NULL)), 'NOT IN cu NULL';
END $$;
