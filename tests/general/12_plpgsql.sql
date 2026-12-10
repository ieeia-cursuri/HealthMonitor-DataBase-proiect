-- Etapa 12: triggerele, procedura si auditul functioneaza (orice varianta).
-- Totul ruleaza intr-o tranzactie anulata la sfarsit.
BEGIN;
DO $$
DECLARE
    v_serie  text;
    v_cod    text;
    v_max    numeric;
    v_prag   numeric;
    n_alarme bigint;
    v_pac    integer;
BEGIN
    -- obiectele cerute exista
    ASSERT EXISTS (SELECT FROM pg_proc WHERE proname = 'sp_inregistreaza_masurare' AND prokind = 'p'),
           'lipseste procedura sp_inregistreaza_masurare';
    ASSERT EXISTS (SELECT FROM pg_proc WHERE proname = 'sp_confirma_alarma' AND prokind = 'p'),
           'lipseste procedura sp_confirma_alarma';
    ASSERT EXISTS (SELECT FROM pg_proc WHERE proname = 'fn_scor_risc' AND prokind = 'f'),
           'lipseste functia fn_scor_risc';
    ASSERT (SELECT count(*) FROM pg_trigger WHERE tgrelid = 'masuratori'::regclass
                                             AND NOT tgisinternal) >= 2,
           'masuratori trebuie sa aiba cel putin doua triggere (validare si alarma)';
    ASSERT to_regclass('audit_pacienti') IS NOT NULL, 'lipseste tabelul audit_pacienti';
    ASSERT EXISTS (SELECT FROM pg_trigger WHERE tgrelid = 'pacienti'::regclass AND NOT tgisinternal),
           'pacienti trebuie sa aiba un trigger de audit';

    -- fiecare valoare anormala existenta are alarma (inclusiv cele din generator)
    ASSERT NOT EXISTS (SELECT FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
                       WHERE m.valoare NOT BETWEEN p.prag_min AND p.prag_max
                         AND NOT EXISTS (SELECT FROM alarme a WHERE a.masuratoare_id = m.id)),
           'exista valori anormale fara alarma (lipseste pasul pentru masuratorile vechi?)';

    -- un dispozitiv activ, asignat, si un parametru pe care il masoara
    SELECT d.serie, p.cod, p.val_max_fizic, p.prag_max
    INTO v_serie, v_cod, v_max, v_prag
    FROM dispozitive d
    JOIN dispozitiv_parametri dp ON dp.dispozitiv_id = d.id
    JOIN parametri p ON p.id = dp.parametru_id
    WHERE d.activ AND d.pacient_id IS NOT NULL
    ORDER BY d.id, p.id LIMIT 1;

    -- valoare imposibila: respinsa
    BEGIN
        CALL sp_inregistreaza_masurare(v_serie, v_cod, v_max + 1);
        RAISE EXCEPTION 'TEST ESUAT: o valoare peste domeniul fizic a fost acceptata';
    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM LIKE 'TEST ESUAT%' THEN RAISE; END IF;
    END;

    -- valoare peste prag, dar posibila: acceptata, cu alarma PESTE_PRAG
    SELECT count(*) INTO n_alarme FROM alarme;
    CALL sp_inregistreaza_masurare(v_serie, v_cod, least(v_prag + 1, v_max));
    ASSERT (SELECT count(*) FROM alarme) = n_alarme + 1, 'valoarea peste prag nu a generat alarma';
    ASSERT (SELECT tip FROM alarme ORDER BY id DESC LIMIT 1) = 'PESTE_PRAG', 'tipul alarmei';

    -- auditul: o modificare reala se scrie, una identica nu
    SELECT id INTO v_pac FROM pacienti ORDER BY id LIMIT 1;
    UPDATE pacienti SET telefon = '0799000000' WHERE id = v_pac;
    UPDATE pacienti SET telefon = '0799000000' WHERE id = v_pac;
    ASSERT (SELECT count(*) FROM audit_pacienti WHERE pacient_id = v_pac
              AND moment = now()) >= 1, 'modificarea pacientului nu a fost auditata';
END $$;
ROLLBACK;
