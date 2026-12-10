## E.5 Lucrarea 5 – Popularea bazei de date

Datele comune ale variantei sunt chiar cele din `sql/02_seed.sql` al exemplului:
- 4 medici, dintre care unul fără pacienți;
- 10 pacienți, dintre care 5 importați din `data/pacienti.csv`;
- 7 dispozitive, dintre care unul în stoc;
- 5 consultații.

Extensia E3 adaugă la sfârșitul scriptului nomenclatorul de medicamente, tratamentele și administrările.

### sql/02_seed.sql – completări pentru extensia E3

```sql
-- 4. Extensia E3: nomenclatorul de medicamente
TRUNCATE administrari, tratamente, medicamente RESTART IDENTITY CASCADE;
INSERT INTO medicamente (denumire, substanta, concentratie, unitate, forma) VALUES
    ('Concor',    'bisoprolol',   5,   'mg', 'comprimat'),
    ('Tertensif', 'indapamida',   1.5, 'mg', 'comprimat'),
    ('Eliquis',   'apixaban',     5,   'mg', 'comprimat'),
    ('Paracetamol','paracetamol', 500, 'mg', 'comprimat');

-- 5. Tratamente: doua in curs, unul incheiat, unul inceput azi
INSERT INTO tratamente (pacient_id, medicament_id, medic_id, doza, interval_ore, data_start, data_sfarsit) VALUES
    (1, 1, 1, 1, 24, current_date - 3, NULL),               -- Matei: Concor zilnic, de 3 zile
    (1, 2, 1, 1, 24, current_date - 3, NULL),               -- Matei: Tertensif zilnic
    (2, 3, 1, 1, 12, current_date - 6, NULL),               -- Rusu: Eliquis la 12 ore
    (4, 4, 2, 1,  8, current_date - 6, current_date - 4),   -- Lungu: Paracetamol 2 zile (incheiat)
    (5, 1, 3, 1, 24, current_date,     NULL);               -- Munteanu: Concor, din ziua curenta

-- 6. Administrari: cate una la fiecare interval_ore, de la ora 08:00 a primei zile
--    pana acum (sau pana la sfarsitul tratamentului); ~10% omise
INSERT INTO administrari (tratament_id, administrat_la, doza, status)
SELECT t.id, g.moment, t.doza,
       CASE WHEN random() < 0.1 THEN 'OMIS' ELSE 'LUAT' END
FROM tratamente t
CROSS JOIN LATERAL generate_series(
        t.data_start + time '08:00',
        LEAST(now(), coalesce(t.data_sfarsit + time '23:59', now())),
        make_interval(hours => t.interval_ore)) AS g(moment)
WHERE g.moment <= now();
```

Rezultatul: 4 medicamente, 5 tratamente și câteva zeci de administrări. La o rulare din 10.12.2026 au fost 30 de administrări, dintre care 5 omise.

### Comenzi UPDATE și DELETE

```sql
-- 3 x UPDATE
-- a) dispozitivul din stoc este dat pacientului 6 (Stan Ioana)
UPDATE dispozitive
SET pacient_id = 6, data_instalare = current_date
WHERE serie = 'HM-CARD-0099' AND pacient_id IS NULL
RETURNING id, serie, pacient_id, data_instalare;

-- b) pacientul 3 este preluat de alt medic
UPDATE pacienti SET medic_id = 1
WHERE id = 3
RETURNING id, nume, prenume, medic_id;

-- c) tratamentul cu Paracetamol al pacientei 4 este prelungit cu o zi
UPDATE tratamente SET data_sfarsit = data_sfarsit + 1
WHERE pacient_id = 4 AND medicament_id = 4
RETURNING id, data_start, data_sfarsit;

-- 2 x DELETE
-- d) se sterg administrarile omise ale unui tratament incheiat (erau inregistrate din greseala)
DELETE FROM administrari
WHERE status = 'OMIS'
  AND tratament_id IN (SELECT id FROM tratamente WHERE data_sfarsit < current_date)
RETURNING id, tratament_id, administrat_la;

-- e) pacientul 7 (Dumitru Mihai), introdus din greseala: se sterge cu tot ce ii apartine
DELETE FROM pacienti WHERE cnp = '1990101226707'
RETURNING id, nume, prenume;
```

Rezultatul primei comenzi:

```
 id |    serie     | pacient_id | data_instalare
----+--------------+------------+----------------
  7 | HM-CARD-0099 |          6 | 2026-12-10
```

> [!NOTE]
> Fiecare comandă are o condiție care o face sigură la o a doua rulare. Dispozitivul se asignează doar dacă este încă în stoc (`pacient_id IS NULL`), iar pacientul se șterge după CNP, nu după `id`. `RETURNING` arată exact ce rânduri au fost atinse: un rezultat gol semnalează o condiție greșită.
