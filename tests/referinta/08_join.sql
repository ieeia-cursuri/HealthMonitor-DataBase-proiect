-- Etapa 08 (exemplul cardiac): rezultatele interogarilor cu JOIN.
DO $$
BEGIN
    -- lista dispozitivelor: LEFT JOIN pastreaza toate 7, JOIN pierde dispozitivul din stoc
    ASSERT (SELECT count(*) FROM dispozitive d LEFT JOIN pacienti p ON p.id = d.pacient_id) = 7,
           'LEFT JOIN dispozitive-pacienti trebuie sa dea 7 randuri';
    ASSERT (SELECT count(*) FROM dispozitive d JOIN pacienti p ON p.id = d.pacient_id) = 6,
           'JOIN dispozitive-pacienti trebuie sa dea 6 randuri';

    -- medicii fara pacienti: doar Stoica Dana
    ASSERT (SELECT array_agg(md.nume) FROM medici md
            LEFT JOIN pacienti pc ON pc.medic_id = md.id WHERE pc.id IS NULL)
           = ARRAY['Stoica']::varchar[], 'medicul fara pacienti trebuie sa fie Stoica';

    -- N:M: modelele pentru fiecare parametru (5 perechi distincte)
    ASSERT (SELECT count(*) FROM (SELECT DISTINCT p.cod, d.model FROM parametri p
            JOIN dispozitiv_parametri dp ON dp.parametru_id = p.id
            JOIN dispozitive d ON d.id = dp.dispozitiv_id) x) = 5,
           'parametru-model: trebuie 5 perechi distincte';

    -- fisa pacientului 1: un dispozitiv, o consultatie, medicul Popescu
    ASSERT (SELECT (count(DISTINCT d.id), count(DISTINCT c.id), min(md.nume))
            FROM pacienti pc JOIN medici md ON md.id = pc.medic_id
            LEFT JOIN dispozitive d ON d.pacient_id = pc.id
            LEFT JOIN consultatii c ON c.pacient_id = pc.id
            WHERE pc.id = 1)::text = '(1,1,Popescu)', 'fisa pacientului 1';

    -- LEFT JOIN + count(coloana): pacientii fara masuratori apar cu 0 (6..10)
    ASSERT (SELECT count(*) FROM (SELECT pc.id FROM pacienti pc
            LEFT JOIN masuratori m ON m.pacient_id = pc.id
            GROUP BY pc.id HAVING count(m.id) = 0) x) = 5,
           'trebuie 5 pacienti cu 0 masuratori';

    -- self-join: fiecare valoare HR a pacientului 2 are exact o pereche SpO2 la acelasi moment
    ASSERT (SELECT count(*) FROM masuratori hr
            JOIN masuratori sp ON sp.pacient_id = hr.pacient_id AND sp.masurat_la = hr.masurat_la
                              AND sp.parametru_id = 4
            WHERE hr.pacient_id = 2 AND hr.parametru_id = 1)
         = (SELECT count(*) FROM masuratori WHERE pacient_id = 2 AND parametru_id = 1),
           'self-join HR/SpO2 nu are o pereche pentru fiecare moment';
END $$;
