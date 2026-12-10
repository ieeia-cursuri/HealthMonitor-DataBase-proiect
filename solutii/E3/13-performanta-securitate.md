## E.13 Lucrarea 13 – Performanță, tranzacții și securitate

Măsurătorile de performanță, `sql/07_indexuri.sql` și backup-ul se fac la fel ca în varianta de referință: [docs/performanta.md](../../docs/performanta.md) și [sql/performanta/](../../sql/performanta/). Volumul mare pentru E3 se obține cu generatorul de la E.6, cu `zile = 30` și `pas = interval '1 minute'`. Ca în [sql/performanta/01_volum_mare.sql](../../sql/performanta/01_volum_mare.sql), trigger-ul de alarmă este dezactivat pe durata inserării. Interogările alese și indexurile păstrate sunt aceleași: tabelele extensiei (`tratamente`, `administrari`) au doar câteva zeci de rânduri și nu au nevoie de indexuri.

Diferența apare la drepturi. La sfârșitul lui `sql/06_roles.sql` se adaugă:

```sql
-- (E3) medicul prescrie tratamente, iar aplicatia inregistreaza administrarile
GRANT INSERT, UPDATE ON tratamente, administrari TO hm_app;
-- (E3) raportarea vede si aderenta la tratament
GRANT SELECT ON mv_aderenta TO hm_raport;
```

Și în `sql/06_teste_roles.sql`, câte un test pentru fiecare drept nou:

```sql
SET ROLE hm_app;
INSERT INTO administrari (tratament_id, administrat_la, doza, status)
VALUES (1, now(), 1, 'LUAT');                                    -- permis
DELETE FROM tratamente WHERE id = 1;                             -- refuzat
RESET ROLE;

SET ROLE hm_raport;
SELECT pacient, medicament, aderenta_pct FROM mv_aderenta;       -- permis
SELECT * FROM tratamente;                                        -- refuzat
RESET ROLE;
```

Rezultatul așteptat:

```
INSERT 0 1
ERROR:  permission denied for table tratamente
...                                       (5 randuri din mv_aderenta)
ERROR:  permission denied for table tratamente
```

Observații:
- `REFRESH MATERIALIZED VIEW mv_aderenta` poate fi rulat doar de proprietarul view-ului (aici `postgres`). Încercat ca `hm_raport`, dă `permission denied for materialized view mv_aderenta`. Reîmprospătarea se programează deci pe server, nu din aplicația de raportare.
- Medicul care prescrie (`tratamente.medic_id`) nu este verificat de drepturi, ci de aplicație. O regulă de tipul „doar medicul curant poate prescrie” s-ar implementa, ca la `sp_confirma_alarma`, într-o procedură.
