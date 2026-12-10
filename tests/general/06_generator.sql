-- =====================================================================
-- Etapa 6 – generatorul de masuratori, cerintele temei (orice varianta):
--   * cel putin 10 000 de masuratori;
--   * toate valorile sunt in domeniul fizic al parametrului;
--   * nicio masuratoare din viitor;
--   * exista si valori in afara intervalului normal (pentru alarme).
-- =====================================================================
DO $$
DECLARE
    n bigint;
BEGIN
    SELECT count(*) INTO n FROM masuratori;
    ASSERT n >= 10000, format('masuratori are %s randuri; sunt necesare cel putin 10 000', n);

    ASSERT NOT EXISTS (SELECT FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
                       WHERE m.valoare NOT BETWEEN p.val_min_fizic AND p.val_max_fizic),
           'Generatorul a produs valori in afara domeniului fizic (LEAST / GREATEST lipsesc?)';
    ASSERT NOT EXISTS (SELECT FROM masuratori WHERE masurat_la > now()),
           'Generatorul a produs masuratori din viitor';
    ASSERT EXISTS (SELECT FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
                   WHERE m.valoare NOT BETWEEN p.prag_min AND p.prag_max),
           'Generatorul trebuie sa produca si valori anormale (in afara intervalului normal)';
END $$;
