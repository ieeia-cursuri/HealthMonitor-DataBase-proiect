## E.12 Lucrarea 12 – Funcții, proceduri și triggere

Pentru profilul cardiac, cele două triggere și procedura `sp_inregistreaza_masurare` din Anexa A rămân neschimbate: pragurile sunt citite din tabelul `parametri`. Auditul, `sp_confirma_alarma` și `fn_tensiune_text` sunt comune tuturor variantelor. Le găsești în [sql/05_plpgsql.sql](../../sql/05_plpgsql.sql), secțiunile 6–8.

Extensia E3 adaugă, la sfârșitul lui `sql/05_plpgsql.sql`, o funcție care măsoară efectul unui tratament: media unui parametru cu n zile înainte și după începerea lui.

```sql
-- (E3) Efectul unui tratament: media unui parametru cu p_zile inainte si dupa inceputul lui
CREATE OR REPLACE FUNCTION fn_efect_tratament(p_tratament_id integer, p_cod varchar,
                                              p_zile integer DEFAULT 3)
RETURNS TABLE (perioada text, nr_valori bigint, medie numeric) AS $$
    SELECT CASE WHEN m.masurat_la < t.data_start THEN 'inainte' ELSE 'dupa' END,
           count(*), round(avg(m.valoare), 1)
    FROM tratamente t
    JOIN masuratori m ON m.pacient_id = t.pacient_id
    JOIN parametri p  ON p.id = m.parametru_id AND p.cod = p_cod
    WHERE t.id = p_tratament_id
      AND m.masurat_la >= t.data_start - p_zile
      AND m.masurat_la <  t.data_start + p_zile
    GROUP BY 1
    ORDER BY 1 DESC;
$$ LANGUAGE sql STABLE;
```

Test, la sfârșitul lui `sql/05_teste_plpgsql.sql`:

```sql
SELECT * FROM fn_efect_tratament(1, 'HR');      -- 3 zile, implicit
SELECT * FROM fn_efect_tratament(1, 'HR', 2);
```

Rezultatul, la o rulare din 10.12.2026 (tratamentul 1, Concor, începe pe 07.12.2026):

```
 perioada | nr_valori | medie
----------+-----------+-------
 inainte  |       288 |  80.0
 dupa     |       288 |  70.9
(2 rows)

 perioada | nr_valori | medie
----------+-----------+-------
 inainte  |       192 |  80.0
 dupa     |       192 |  71.0
(2 rows)
```

Observații:
- Funcția întoarce un **tabel** (`RETURNS TABLE`), deci se apelează în `FROM`, ca un tabel: `SELECT * FROM fn_efect_tratament(…)`.
- `t.data_start - p_zile` scade un număr de zile dintr-o dată calendaristică (`date - integer = date`). Comparația cu `masurat_la` (`timestamptz`) folosește miezul nopții, ora României.
- 288 = 3 zile × 96 de valori pe zi. Scăderea de aproximativ 9 bpm este efectul simulat în generatorul E3 (soluția E.6). Pe date reale, aceeași funcție ar arăta dacă tratamentul are efectul așteptat.
- Pentru extensia E1 (praguri personalizate), trigger-ul de alarmă se modifică așa cum arată nota din secțiunea 12.5 a lecției.
