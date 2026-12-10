-- Etapa 12 (exemplul cardiac): mesajele de eroare, alarmele, scorul de risc,
-- auditul si confirmarea alarmelor. Tranzactie anulata la sfarsit.
BEGIN;
CREATE FUNCTION pg_temp.eroare(comanda text) RETURNS text AS $$
BEGIN
    EXECUTE comanda;
    RETURN NULL;
EXCEPTION WHEN raise_exception THEN
    RETURN SQLERRM;
END;
$$ LANGUAGE plpgsql;

DO $$
DECLARE
    v_alarma bigint;
    n        bigint;
BEGIN
    -- alarmele = exact valorile anormale
    ASSERT (SELECT count(*) FROM alarme)
         = (SELECT count(*) FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
            WHERE m.valoare NOT BETWEEN p.prag_min AND p.prag_max), 'alarme = valori anormale';
    ASSERT NOT EXISTS (SELECT FROM alarme a JOIN masuratori m ON m.id = a.masuratoare_id
                       JOIN parametri p ON p.id = m.parametru_id
                       WHERE a.tip <> CASE WHEN m.valoare < p.prag_min THEN 'SUB_PRAG'
                                           ELSE 'PESTE_PRAG' END), 'tipul alarmelor';

    -- mesajele procedurii si ale triggerului de validare
    ASSERT pg_temp.eroare($q$CALL sp_inregistreaza_masurare('HM-CARD-0001', 'HR', 400)$q$)
           = 'Valoare 400.00 bpm imposibila pentru HR, domeniu [20.00 - 250.00]', 'valoare imposibila';
    ASSERT pg_temp.eroare($q$CALL sp_inregistreaza_masurare('HM-CARD-0001', 'TEMP', 37)$q$)
           = 'Dispozitivul HM-CARD-0001 nu masoara parametrul TEMP', 'parametru nemasurat';
    ASSERT pg_temp.eroare($q$CALL sp_inregistreaza_masurare('HM-CARD-0099', 'HR', 70)$q$)
           = 'Dispozitivul HM-CARD-0099 nu este activ / asignat', 'dispozitiv din stoc';
    ASSERT pg_temp.eroare($q$CALL sp_inregistreaza_masurare('HM-XXXX-0000', 'HR', 70)$q$)
           = 'Dispozitiv necunoscut: HM-XXXX-0000', 'dispozitiv necunoscut';

    -- o valoare normala nu produce alarma; 145 bpm produce PESTE_PRAG pentru pacientul 1
    SELECT count(*) INTO n FROM alarme;
    CALL sp_inregistreaza_masurare('HM-CARD-0001', 'HR', 75);
    ASSERT (SELECT count(*) FROM alarme) = n, 'valoarea normala a produs alarma';
    CALL sp_inregistreaza_masurare('HM-CARD-0001', 'HR', 145);
    ASSERT (SELECT (m.pacient_id, a.tip)::text FROM alarme a JOIN masuratori m ON m.id = a.masuratoare_id
            ORDER BY a.id DESC LIMIT 1) = '(1,PESTE_PRAG)', 'alarma pentru 145 bpm';

    -- scorul de risc: 0 pentru pacientii fara masuratori, intre 0 si 100 pentru ceilalti
    ASSERT (SELECT bool_and(fn_scor_risc(id) = 0) FROM pacienti WHERE id > 5), 'scor 0 pentru 6..10';
    ASSERT (SELECT bool_and(fn_scor_risc(id, 168) BETWEEN 0 AND 100) FROM pacienti), 'scor in 0..100';

    -- auditul: doua UPDATE-uri identice dau un singur rand de audit
    UPDATE pacienti SET telefon = '0730999999' WHERE id = 1;
    UPDATE pacienti SET telefon = '0730999999' WHERE id = 1;
    ASSERT (SELECT count(*) FROM audit_pacienti WHERE pacient_id = 1 AND moment = now()) = 1,
           'auditul trebuie sa aiba un singur rand';
    ASSERT (SELECT valoare_veche->>'telefon' || '>' || (valoare_noua->>'telefon')
            FROM audit_pacienti WHERE pacient_id = 1 AND moment = now()) = '0730111222>0730999999',
           'valorile din audit';

    -- confirmarea: doar medicul curant (pacientul 3 are medicul 2), o singura data
    SELECT a.id INTO v_alarma FROM alarme a JOIN masuratori m ON m.id = a.masuratoare_id
    WHERE m.pacient_id = 3 ORDER BY a.id LIMIT 1;
    ASSERT pg_temp.eroare(format('CALL sp_confirma_alarma(%s, 1)', v_alarma))
           = 'Medicul 1 nu este medicul curant al pacientului (medic curant: 2)', 'alt medic';
    CALL sp_confirma_alarma(v_alarma, 2);
    ASSERT (SELECT confirmata_de FROM alarme WHERE id = v_alarma) = 2, 'confirmarea';
    ASSERT pg_temp.eroare(format('CALL sp_confirma_alarma(%s, 2)', v_alarma))
           = format('Alarma %s a fost deja confirmata', v_alarma), 'deja confirmata';
    ASSERT pg_temp.eroare('CALL sp_confirma_alarma(999999, 2)') = 'Alarma 999999 nu exista', 'inexistenta';
    ASSERT (SELECT count(*) FROM v_alarme_active) = (SELECT count(*) FROM alarme) - 1,
           'alarma confirmata nu mai apare in v_alarme_active';

    -- tensiunea ca text
    ASSERT (SELECT bool_and(fn_tensiune_text(id) ~ '^\d+/\d+$') FROM pacienti WHERE id <= 5),
           'fn_tensiune_text trebuie sa intoarca "sistolica/diastolica"';
    ASSERT (SELECT fn_tensiune_text(6)) IS NULL, 'fara masuratori, fn_tensiune_text intoarce NULL';
END $$;
ROLLBACK;
