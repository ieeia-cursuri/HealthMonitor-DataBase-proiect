-- Etapa 07 (exemplul cardiac): rezultatele interogarilor din 07_select.sql
-- si proprietatile pe care se bazeaza (paginare stricta, ILIKE, BETWEEN).
DO $$
DECLARE
    total   int;
    pagini  int;
BEGIN
    -- 1. pacientii pe medici: 4, 4, 2
    ASSERT (SELECT array_agg(n ORDER BY medic_id)
            FROM (SELECT medic_id, count(*) AS n FROM pacienti GROUP BY medic_id) x)
           = ARRAY[4, 4, 2]::bigint[], 'pacientii pe medici nu sunt 4, 4, 2';

    -- 3. ILIKE 'm%' gaseste Matei si Munteanu; LIKE 'm%' nu gaseste nimic
    ASSERT (SELECT count(*) FROM pacienti WHERE nume ILIKE 'm%') = 2, 'ILIKE m% trebuie sa dea 2';
    ASSERT (SELECT count(*) FROM pacienti WHERE nume LIKE 'm%') = 0, 'LIKE m% trebuie sa dea 0';

    -- 4. un singur dispozitiv in stoc sau inactiv: HM-CARD-0099
    ASSERT (SELECT array_agg(serie) FROM dispozitive WHERE pacient_id IS NULL OR NOT activ)
           = ARRAY['HM-CARD-0099']::varchar[], 'in stoc/inactiv trebuie sa fie doar HM-CARD-0099';

    -- 5. LIMIT 20 intoarce exact 20 de valori HR pentru pacientul 1
    ASSERT (SELECT count(*) FROM (SELECT 1 FROM masuratori
                                  WHERE pacient_id = 1 AND parametru_id = 1
                                  ORDER BY masurat_la DESC LIMIT 20) x) = 20, 'LIMIT 20';

    -- BETWEEN include capetele
    ASSERT 100 BETWEEN 60 AND 100 AND 60 BETWEEN 60 AND 100, 'BETWEEN include capetele';

    -- 7. paginarea cu ordine stricta acopera toate randurile, fiecare o singura data
    CREATE TEMP TABLE t_vazute (id bigint) ON COMMIT DROP;
    SELECT count(*) INTO total FROM masuratori WHERE pacient_id = 1;
    pagini := ceil(total / 25.0);
    FOR k IN 0 .. pagini - 1 LOOP
        INSERT INTO t_vazute
        SELECT id FROM masuratori WHERE pacient_id = 1
        ORDER BY masurat_la DESC, id DESC
        LIMIT 25 OFFSET k * 25;
    END LOOP;
    ASSERT (SELECT count(*) FROM t_vazute) = total, 'paginile nu au in total toate randurile';
    ASSERT (SELECT count(DISTINCT id) FROM t_vazute) = total, 'un rand apare pe doua pagini';
END $$;
