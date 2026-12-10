## E.10 Lucrarea 10 – Subinterogări, CTE și view-uri

Pentru profilul cardiac, cele trei view-uri din Anexa A rămân neschimbate: parametrii sunt citiți din tabelul `parametri`, deci view-urile funcționează pentru orice parametru. View-ul `v_fisa_pacient` și interogările 1–7 sunt comune tuturor variantelor. Le găsești în [sql/04_views.sql](../../sql/04_views.sql) și [sql/interogari/10_subinterogari.sql](../../sql/interogari/10_subinterogari.sql).

Extensia E3 adaugă, la sfârșitul lui `sql/04_views.sql`, un view materializat pentru raportul de aderență la tratament:

```sql
-- (E3) view materializat: aderenta la tratament, pe pacient si medicament
DROP MATERIALIZED VIEW IF EXISTS mv_aderenta;
CREATE MATERIALIZED VIEW mv_aderenta AS
SELECT t.pacient_id, pc.nume || ' ' || pc.prenume AS pacient,
       md.denumire AS medicament,
       count(a.id) AS planificate,
       count(a.id) FILTER (WHERE a.status = 'LUAT') AS luate,
       round(100.0 * count(a.id) FILTER (WHERE a.status = 'LUAT')
             / nullif(count(a.id), 0), 1) AS aderenta_pct,
       now() AS calculat_la
FROM tratamente t
JOIN pacienti pc    ON pc.id = t.pacient_id
JOIN medicamente md ON md.id = t.medicament_id
LEFT JOIN administrari a ON a.tratament_id = t.id
GROUP BY t.pacient_id, pc.nume, pc.prenume, md.denumire;
```

Citirea, în `sql/interogari/10_subinterogari.sql`, și reîmprospătarea, de exemplu o dată pe zi:

```sql
REFRESH MATERIALIZED VIEW mv_aderenta;
SELECT * FROM mv_aderenta ORDER BY aderenta_pct;
```

Rezultatul, la o rulare din 10.12.2026:

```
 pacient_id |      pacient      | medicament  | planificate | luate | aderenta_pct |          calculat_la
------------+-------------------+-------------+-------------+-------+--------------+-------------------------------
          1 | Matei Ion         | Tertensif   |           4 |     3 |         75.0 | 2026-12-10 15:51:45.713738+02
          4 | Lungu Ana         | Paracetamol |           8 |     7 |         87.5 | 2026-12-10 15:51:45.713738+02
          2 | Rusu Elena        | Eliquis     |          13 |    13 |        100.0 | 2026-12-10 15:51:45.713738+02
          5 | Munteanu Gheorghe | Concor      |           1 |     1 |        100.0 | 2026-12-10 15:51:45.713738+02
          1 | Matei Ion         | Concor      |           4 |     4 |        100.0 | 2026-12-10 15:51:45.713738+02
(5 rows)
```

Observații:
- În `v_fisa_pacient`, numărul de dispozitive și ultima consultație sunt calculate cu subinterogări în `SELECT`. Cu `JOIN`-uri și `GROUP BY`, rezultatul ar fi același, dar view-ul ar fi mai greu de citit și ar trebui evitată înmulțirea rândurilor (lucrarea 8).
- `LEFT JOIN administrari` păstrează și un tratament abia început, fără nicio administrare. `nullif(count(a.id), 0)` evită atunci împărțirea la zero: procentul devine `NULL` în loc de eroare.
- View-ul materializat ține rezultatul pe disc și se actualizează doar la `REFRESH`. De aceea are coloana `calculat_la`: cine citește raportul vede cât de vechi sunt datele.
