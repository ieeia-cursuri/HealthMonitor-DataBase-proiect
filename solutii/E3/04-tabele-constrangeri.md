## E.4 Lucrarea 4 – Tabele și constrângeri

Varianta are 11 tabele: cele 8 din exemplul cardiac (`sql/01_schema.sql`) și cele 3 ale extensiei. Relațiile N : M sunt două:
- `dispozitiv_parametri`, între dispozitive și parametri;
- `tratamente`, între pacienți și medicamente, cu atribute proprii.

Constrângerile `CHECK` cu sens fizic sau medical acoperă domeniul și pragurile parametrilor, CNP-ul, sexul, data nașterii și perechea `confirmata_de` / `confirmata_la`. La ele se adaugă cele 8 ale extensiei.

### sql/01_schema.sql – tabelele extensiei

```sql
-- Extensia E3 - Tratamente (se adauga la sfarsitul lui sql/01_schema.sql)
DROP TABLE IF EXISTS administrari, tratamente, medicamente CASCADE;

CREATE TABLE medicamente (
    id              integer GENERATED ALWAYS AS IDENTITY,
    denumire        varchar(80)  NOT NULL,          -- denumirea comerciala
    substanta       varchar(80)  NOT NULL,          -- substanta activa
    concentratie    numeric(8,2) NOT NULL,
    unitate         varchar(10)  NOT NULL,
    forma           varchar(20)  NOT NULL,
    CONSTRAINT pk_medicamente       PRIMARY KEY (id),
    CONSTRAINT uk_medicamente       UNIQUE (denumire, concentratie, unitate),
    CONSTRAINT ck_medicamente_conc  CHECK (concentratie > 0),
    CONSTRAINT ck_medicamente_unit  CHECK (unitate IN ('mg', 'mcg', 'g', 'ml', 'UI')),
    CONSTRAINT ck_medicamente_forma CHECK (forma IN ('comprimat', 'capsula', 'sirop', 'injectabil', 'plic'))
);

-- tratamente = asocierea N:M pacienti - medicamente, cu atribute proprii
CREATE TABLE tratamente (
    id              integer GENERATED ALWAYS AS IDENTITY,
    pacient_id      integer      NOT NULL,
    medicament_id   integer      NOT NULL,
    medic_id        integer      NOT NULL,          -- medicul care a prescris (fapt istoric)
    doza            numeric(6,2) NOT NULL,          -- unitati de administrare (ex. 1 comprimat)
    interval_ore    smallint     NOT NULL,          -- la cate ore se administreaza
    data_start      date         NOT NULL,
    data_sfarsit    date,                           -- NULL = tratament in curs
    CONSTRAINT pk_tratamente        PRIMARY KEY (id),
    CONSTRAINT ck_trat_doza         CHECK (doza > 0 AND doza <= 10),
    CONSTRAINT ck_trat_interval     CHECK (interval_ore BETWEEN 1 AND 168),
    CONSTRAINT ck_trat_perioada     CHECK (data_sfarsit IS NULL OR data_sfarsit >= data_start),
    -- ON DELETE CASCADE: tratamentele nu au sens fara pacient (datele pacientului se sterg impreuna)
    CONSTRAINT fk_trat_pacient      FOREIGN KEY (pacient_id)    REFERENCES pacienti (id) ON DELETE CASCADE,
    -- RESTRICT (implicit): un medicament prescris nu poate fi sters din nomenclator
    CONSTRAINT fk_trat_medicament   FOREIGN KEY (medicament_id) REFERENCES medicamente (id),
    -- RESTRICT (implicit): istoricul prescrierilor nu se pierde cand pleaca un medic
    CONSTRAINT fk_trat_medic        FOREIGN KEY (medic_id)      REFERENCES medici (id)
);

CREATE TABLE administrari (
    id              bigint GENERATED ALWAYS AS IDENTITY,
    tratament_id    integer      NOT NULL,
    administrat_la  timestamptz  NOT NULL,
    doza            numeric(6,2) NOT NULL,
    status          varchar(10)  NOT NULL DEFAULT 'LUAT',
    CONSTRAINT pk_administrari      PRIMARY KEY (id),
    CONSTRAINT uk_admin_moment      UNIQUE (tratament_id, administrat_la),
    CONSTRAINT ck_admin_doza        CHECK (doza > 0),
    CONSTRAINT ck_admin_status      CHECK (status IN ('LUAT', 'OMIS', 'REFUZAT')),
    -- ON DELETE CASCADE: o administrare apartine strict unui tratament
    CONSTRAINT fk_admin_tratament   FOREIGN KEY (tratament_id) REFERENCES tratamente (id) ON DELETE CASCADE
);
```

### sql/01_teste_constrangeri.sql

Comenzile 2, 3, 5 și 8 presupun datele de referință din lucrarea 5 (medicul 1, pacientul cu CNP `1500312226701`). Rulează fișierul după `02_seed.sql`. Mesajele de mai jos au fost obținute pe PostgreSQL 18.

```sql
-- 01_teste_constrangeri.sql: fiecare comanda TREBUIE sa esueze

-- 1. CNP invalid (prima cifra 9)
INSERT INTO pacienti (cnp, nume, prenume, data_nasterii, sex, medic_id)
VALUES ('9500312226701', 'Test', 'Unu', DATE '1950-03-12', 'M', 1);
-- ERROR: new row for relation "pacienti" violates check constraint "ck_pacienti_cnp"

-- 2. CNP duplicat
INSERT INTO pacienti (cnp, nume, prenume, data_nasterii, sex, medic_id)
VALUES ('1500312226701', 'Test', 'Doi', DATE '1950-03-12', 'M', 1);
-- ERROR: duplicate key value violates unique constraint "uk_pacienti_cnp"

-- 3. medic inexistent
INSERT INTO pacienti (cnp, nume, prenume, data_nasterii, sex, medic_id)
VALUES ('1500312226799', 'Test', 'Trei', DATE '1950-03-12', 'M', 99);
-- ERROR: insert or update on table "pacienti" violates foreign key constraint "fk_pacienti_medic"
-- DETAIL: Key (medic_id)=(99) is not present in table "medici".

-- 4. praguri inversate pentru un parametru
INSERT INTO parametri (cod, denumire, unitate, val_min_fizic, val_max_fizic, prag_min, prag_max)
VALUES ('X', 'Test', 'u', 0, 100, 80, 20);
-- ERROR: new row for relation "parametri" violates check constraint "ck_parametri_prag"

-- 5. alarma confirmata fara momentul confirmarii
INSERT INTO alarme (masuratoare_id, tip, confirmata_de) VALUES (1, 'PESTE_PRAG', 1);
-- ERROR: new row for relation "alarme" violates check constraint "ck_alarme_confirm"

-- 6. (E3) tratament care se termina inainte sa inceapa
INSERT INTO tratamente (pacient_id, medicament_id, medic_id, doza, interval_ore, data_start, data_sfarsit)
VALUES (1, 1, 1, 1, 24, DATE '2027-10-10', DATE '2027-10-01');
-- ERROR: new row for relation "tratamente" violates check constraint "ck_trat_perioada"

-- 7. (E3) administrare cu un status necunoscut
INSERT INTO administrari (tratament_id, administrat_la, doza, status) VALUES (1, now(), 1, 'UITAT');
-- ERROR: new row for relation "administrari" violates check constraint "ck_admin_status"

-- 8. stergerea unui medic care are pacienti
DELETE FROM medici WHERE id = 1;
-- ERROR: update or delete on table "medici" violates foreign key constraint "fk_pacienti_medic" on table "pacienti"
-- DETAIL: Key (id)=(1) is still referenced from table "pacienti".
```

### Justificarea opțiunilor ON DELETE

| Cheie străină | Opțiune | Justificare |
|----|----|----|
| `fk_pacienti_medic` | RESTRICT | un medic care are pacienți nu poate fi șters; pacienții se mută întâi la alt medic |
| `fk_dispozitive_pac` | SET NULL | la ștergerea pacientului, dispozitivul nu dispare: revine în stoc |
| `fk_dp_disp` | CASCADE | lista parametrilor măsurați nu are sens fără dispozitiv |
| `fk_dp_param` | RESTRICT | un parametru măsurat de dispozitive nu se poate șterge din nomenclator |
| `fk_mas_pacient` | CASCADE | ștergerea unui pacient (de exemplu, la cererea lui) șterge toate datele lui medicale |
| `fk_mas_dispozitiv` | RESTRICT | un dispozitiv cu măsurători nu se șterge, ci se marchează inactiv; altfel s-ar pierde istoricul |
| `fk_mas_parametru` | RESTRICT | măsurătorile nu pot rămâne fără parametru (unitate, praguri) |
| `fk_alarme_mas` | CASCADE | alarma nu are sens fără măsurătoarea care a declanșat-o |
| `fk_alarme_medic` | RESTRICT | nu se pierde informația despre cine a confirmat alarma |
| `fk_cons_pacient` | CASCADE | consultațiile fac parte din datele pacientului |
| `fk_cons_medic` | RESTRICT | istoricul consultațiilor păstrează medicul care le-a făcut |
| `fk_trat_pacient` | CASCADE | tratamentele fac parte din datele pacientului |
| `fk_trat_medicament` | RESTRICT | un medicament prescris nu se poate șterge din nomenclator |
| `fk_trat_medic` | RESTRICT | prescripția păstrează medicul care a făcut-o |
| `fk_admin_tratament` | CASCADE | administrările aparțin strict tratamentului |
