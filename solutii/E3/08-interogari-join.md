## E.8 Lucrarea 8 – Interogări pe mai multe tabele

Interogările 1–6 sunt cele comune tuturor variantelor. Le găsești, rezolvate pe exemplul cardiac, în [sql/interogari/08_join.sql](../../sql/interogari/08_join.sql). Extensia E3 adaugă două interogări cu `JOIN` pe tabelele `tratamente` și `medicamente`. Ele se pun la sfârșitul aceluiași fișier.

```sql
-- 7. (E3) tratamentele, cu pacientul, medicamentul si medicul care l-a prescris
SELECT pc.nume || ' ' || pc.prenume AS pacient,
       md.denumire || ' ' || trim_scale(md.concentratie) || ' ' || md.unitate AS medicament,
       t.doza, 'la ' || t.interval_ore || ' ore' AS frecventa,
       t.data_start, coalesce(t.data_sfarsit::text, 'in curs') AS sfarsit,
       mc.nume AS prescris_de
FROM tratamente t
JOIN pacienti pc    ON pc.id = t.pacient_id
JOIN medicamente md ON md.id = t.medicament_id
JOIN medici mc      ON mc.id = t.medic_id
ORDER BY pacient, t.data_start;

-- 8. (E3) pacientii care nu au niciun tratament (LEFT JOIN + IS NULL)
SELECT pc.id, pc.nume, pc.prenume
FROM pacienti pc
LEFT JOIN tratamente t ON t.pacient_id = pc.id
WHERE t.id IS NULL
ORDER BY pc.id;
```

Rezultatul, la o rulare din 10.12.2026:

```
      pacient      |     medicament     | doza | frecventa | data_start |  sfarsit   | prescris_de
-------------------+--------------------+------+-----------+------------+------------+-------------
 Lungu Ana         | Paracetamol 500 mg | 1.00 | la 8 ore  | 2026-12-04 | 2026-12-06 | Ionescu
 Matei Ion         | Concor 5 mg        | 1.00 | la 24 ore | 2026-12-07 | in curs    | Popescu
 Matei Ion         | Tertensif 1.5 mg   | 1.00 | la 24 ore | 2026-12-07 | in curs    | Popescu
 Munteanu Gheorghe | Concor 5 mg        | 1.00 | la 24 ore | 2026-12-10 | in curs    | Georgescu
 Rusu Elena        | Eliquis 5 mg       | 1.00 | la 12 ore | 2026-12-04 | in curs    | Popescu
(5 rows)

 id |  nume   |  prenume
----+---------+------------
  3 | Ciobanu | Vasile
  6 | Stan    | Ioana
  7 | Dumitru | Mihai
  8 | Avram   | Constantin
  9 | Toma    | Gabriela
 10 | Barbu   | Lucia
(6 rows)
```

Observații:
- Tabelul `medici` apare sub aliasul `mc`, pentru că `md` este deja folosit pentru `medicamente`. Aliasurile se aleg liber, dar trebuie să fie unice în interogare.
- `trim_scale(md.concentratie)` elimină zerourile de la sfârșit (`5.00` devine `5`). Funcția există din PostgreSQL 13.
- `coalesce(t.data_sfarsit::text, 'in curs')` are nevoie de conversia la `text`: cele două argumente ale lui `coalesce` trebuie să aibă același tip.
- Medicul fără pacienți (Stoica Dana) apare, în interogarea 2, doar datorită `LEFT JOIN`.
