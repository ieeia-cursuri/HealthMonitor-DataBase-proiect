-- =====================================================================
-- HealthMonitor DB - indexuri (lucrarea 13)
-- Doar indexurile justificate de masuratorile din docs/performanta.md
-- (907 284 de masuratori, 30 de zile, o valoare pe minut).
-- Script idempotent: CREATE INDEX IF NOT EXISTS.
-- =====================================================================

-- I1 (ultimele valori ale unui parametru pentru un pacient): 41,7 ms -> 0,18 ms
-- egalitatile (pacient, parametru) intai, apoi coloana dupa care se ordoneaza
CREATE INDEX IF NOT EXISTS ix_mas_pac_param_timp
    ON masuratori (pacient_id, parametru_id, masurat_la DESC);

-- I2 (statistici pe ultimele 24 de ore, pentru toata clinica): 59,9 ms -> 32,2 ms
CREATE INDEX IF NOT EXISTS ix_mas_timp ON masuratori (masurat_la);

-- I3 (alarmele din ultimele 24 de ore): 3,0 ms -> 1,9 ms cu un index pe alarme (generata_la).
-- Castigul este neglijabil (alarme are ~16 000 de randuri), iar indexul ar incetini
-- fiecare inserare de alarma: NU il cream.

-- statisticile optimizatorului, actualizate dupa crearea indexurilor
ANALYZE masuratori;
