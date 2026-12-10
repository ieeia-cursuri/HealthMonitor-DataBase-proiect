# Lucrarea 12 – Funcții, proceduri și triggere (PL/pgSQL)

## 12.1 Obiectivul etapei

Scrii [sql/05_plpgsql.sql](../sql/05_plpgsql.sql): codul care rulează **în** baza de date. Înveți să scrii funcții și proceduri stocate în PL/pgSQL și triggere care validează datele și generează automat alarme. Mai înveți să implementezi reguli de business în baza de date, nu în aplicație. Pe lângă script, scrii [sql/05_teste_plpgsql.sql](../sql/05_teste_plpgsql.sql), o demonstrație cu cazurile reușite și cu erorile.

## 12.2 Ce trebuie să știi dinainte

- Tabelul `alarme` și constrângerile lui: [Lucrarea 4](04-tabele-constrangeri.md). Acolo ai văzut și de ce un `CHECK` nu poate compara valoarea cu domeniul fizic al parametrului.
- `INSERT … SELECT`, `NOT EXISTS`, view-ul `v_alarme_active`: lucrările [5](05-popularea-bazei.md) și [10](10-subinterogari-cte-views.md).
- Interogările din lucrările 8–10 care foloseau `alarme` au întors până acum 0 rânduri. După această etapă vor avea date.

## 12.3 De ce cod în baza de date?

### Teorie

Unele reguli trebuie respectate **indiferent cine scrie în bază**: aplicația web, un script de import, un administrator în DBeaver. Dacă regula „o valoare în afara pragurilor generează o alarmă” ar exista doar în aplicație, un import făcut direct în bază ar ocoli-o. Un trigger nu poate fi ocolit.

**PL/pgSQL** este limbajul procedural al PostgreSQL. Adaugă la SQL variabile (`DECLARE`), condiții (`IF … ELSIF … END IF`), bucle și erori (`RAISE EXCEPTION`). Codul se scrie între `$$ … $$`, un șir de caractere care poate conține apostrofuri fără să le dublezi.

| | Funcție (`FUNCTION`) | Procedură (`PROCEDURE`) | Trigger |
|---|---|---|---|
| Apel | `SELECT fn(…)`, în orice expresie | `CALL sp(…)` | automat, la `INSERT`/`UPDATE`/`DELETE` |
| Întoarce | o valoare (sau un tabel) | nimic (sau parametri `OUT`) | rândul nou (`NEW`), modificat sau nu |
| Tranzacții | nu poate face `COMMIT` | poate face `COMMIT` / `ROLLBACK` în interior | face parte din comanda care l-a declanșat |
| Folosire tipică | calcule, reguli de citire | operații care modifică date | validări, date derivate, audit |

### În proiect

[sql/05_plpgsql.sql](../sql/05_plpgsql.sql) are opt secțiuni:

1. trigger `BEFORE` de validare a valorilor (din Anexa A a îndrumarului);
2. trigger `AFTER` care generează alarme (Anexa A);
3. funcția `fn_scor_risc` (Anexa A);
4. procedura `sp_inregistreaza_masurare` (Anexa A);
5. alarmele pentru măsurătorile existente;
6. auditul tabelului `pacienti`;
7. procedura `sp_confirma_alarma`;
8. funcția `fn_tensiune_text`.

Secțiunile 6–8 sunt cerințele temei, comune tuturor variantelor.

### Rezultat

Scriptul este idempotent: `CREATE OR REPLACE` pentru funcții și proceduri, `DROP TRIGGER IF EXISTS` înainte de fiecare `CREATE TRIGGER`. Se rulează după `01`–`04`:

```powershell
Get-Content sql\05_plpgsql.sql | docker exec -i hm-db psql -U postgres -d healthmonitor -v ON_ERROR_STOP=1
```

## 12.4 Trigger de validare (BEFORE)

### Teorie

Un **trigger** este o funcție pe care baza de date o apelează automat la o operație pe un tabel. Se definește în doi pași: funcția-trigger (`RETURNS trigger`), apoi legarea ei de tabel (`CREATE TRIGGER`).

- `BEFORE … FOR EACH ROW` rulează **înainte** ca rândul să fie scris. Funcția primește rândul nou în variabila `NEW`. Îl poate modifica, îl poate accepta (`RETURN NEW`) sau poate opri operația (`RAISE EXCEPTION`).
- `AFTER … FOR EACH ROW` rulează **după** scriere, când rândul există deja (are `id`).

### În proiect

În lucrarea 4 am văzut că un `CHECK` nu poate compara valoarea cu domeniul fizic al parametrului, pentru că domeniul se află în alt tabel. Un trigger poate:

```sql
CREATE OR REPLACE FUNCTION trg_valideaza_masurare() RETURNS trigger AS $$
DECLARE
    p parametri%ROWTYPE;
BEGIN
    SELECT * INTO p FROM parametri WHERE id = NEW.parametru_id;
    IF NEW.valoare NOT BETWEEN p.val_min_fizic AND p.val_max_fizic THEN
        RAISE EXCEPTION 'Valoare % % imposibila pentru %, domeniu [% - %]',
              NEW.valoare, p.unitate, p.cod, p.val_min_fizic, p.val_max_fizic;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS masuratori_valideaza ON masuratori;
CREATE TRIGGER masuratori_valideaza
    BEFORE INSERT OR UPDATE OF valoare ON masuratori
    FOR EACH ROW EXECUTE FUNCTION trg_valideaza_masurare();
```

`parametri%ROWTYPE` declară o variabilă cu aceeași structură ca un rând din `parametri`. În `RAISE`, fiecare `%` din mesaj este înlocuit cu următorul argument.

### Rezultat

```
ERROR:  Valoare 400.00 bpm imposibila pentru HR, domeniu [20.00 - 250.00]
CONTEXT:  PL/pgSQL function trg_valideaza_masurare() line 7 at RAISE
```

## 12.5 Trigger care generează alarme (AFTER)

### Teorie

Trigger-ul de alarmă rulează **după** inserare. Măsurătoarea are atunci `id` și poate fi referită de alarmă, prin cheia străină `masuratoare_id`. Pentru `AFTER`, valoarea întoarsă este ignorată, deci funcția întoarce `NULL`.

Trigger-ul face parte din aceeași comandă, deci din aceeași tranzacție. Dacă el eșuează, se anulează și inserarea măsurătorii. Nu poate rămâne o valoare anormală fără alarma ei.

### În proiect

```sql
CREATE OR REPLACE FUNCTION trg_genereaza_alarma() RETURNS trigger AS $$
DECLARE
    p parametri%ROWTYPE;
BEGIN
    SELECT * INTO p FROM parametri WHERE id = NEW.parametru_id;
    IF NEW.valoare < p.prag_min THEN
        INSERT INTO alarme (masuratoare_id, tip) VALUES (NEW.id, 'SUB_PRAG');
    ELSIF NEW.valoare > p.prag_max THEN
        INSERT INTO alarme (masuratoare_id, tip) VALUES (NEW.id, 'PESTE_PRAG');
    END IF;
    RETURN NULL;          -- pentru AFTER, valoarea returnata este ignorata
END;
$$ LANGUAGE plpgsql;
```

Măsurătorile din generator au fost introduse **înainte** de crearea trigger-ului, deci nu au alarme. Secțiunea 5 a scriptului le creează o singură dată, cu un `INSERT … SELECT`. `NOT EXISTS` face pasul idempotent: la o a doua rulare nu mai inserează nimic.

```sql
INSERT INTO alarme (masuratoare_id, tip, generata_la)
SELECT m.id,
       CASE WHEN m.valoare < p.prag_min THEN 'SUB_PRAG' ELSE 'PESTE_PRAG' END,
       m.masurat_la
FROM masuratori m JOIN parametri p ON p.id = m.parametru_id
WHERE m.valoare NOT BETWEEN p.prag_min AND p.prag_max
  AND NOT EXISTS (SELECT 1 FROM alarme a WHERE a.masuratoare_id = m.id);
```

### Rezultat

```
    tip     | count
------------+-------
 PESTE_PRAG |    97
 SUB_PRAG   |   119
(2 rows)
```

Sunt 216 alarme, câte una pentru fiecare valoare anormală produsă de generator în rularea folosită pentru lecție. Interogările din lucrările 8–10 care foloseau `alarme` (lanțul medic → pacient → alarmă, pacienții cu cel puțin 3 alarme, `v_alarme_active`) au acum date.

> [!NOTE]
> **Extensia E1 (praguri personalizate)**
>
> Trigger-ul de alarmă citește întâi pragul din `praguri_pacient` și folosește pragul general doar dacă nu există unul personalizat. Exemplu: `coalesce(pp.prag_max, p.prag_max)`, dintr-un `LEFT JOIN praguri_pacient pp ON pp.pacient_id = NEW.pacient_id AND pp.parametru_id = NEW.parametru_id`.

## 12.6 Funcție: scorul de risc

### Teorie

O funcție întoarce o valoare și poate fi folosită direct în `SELECT`. Când corpul este o singură interogare, fără variabile sau `IF`, funcția se scrie în SQL simplu (`LANGUAGE sql`). Parametrii pot avea valori implicite (`DEFAULT 24`). `STABLE` îi spune planificatorului că funcția doar citește: în aceeași comandă, cu aceleași argumente, dă același rezultat.

### În proiect

Scorul de risc este procentul de valori anormale din ultimele `p_ore` ore:

```sql
CREATE OR REPLACE FUNCTION fn_scor_risc(p_pacient_id integer, p_ore integer DEFAULT 24)
RETURNS numeric AS $$
    SELECT coalesce(round(100.0 * count(*) FILTER (WHERE m.valoare NOT BETWEEN p.prag_min AND p.prag_max)
                          / nullif(count(*), 0), 1), 0)
    FROM masuratori m
    JOIN parametri p ON p.id = m.parametru_id
    WHERE m.pacient_id = p_pacient_id
      AND m.masurat_la >= now() - make_interval(hours => p_ore);
$$ LANGUAGE sql STABLE;
```

```sql
SELECT pc.id, pc.nume,
       fn_scor_risc(pc.id)      AS risc_24h,
       fn_scor_risc(pc.id, 168) AS risc_7_zile
FROM pacienti pc
ORDER BY risc_24h DESC, pc.id;
```

`nullif(count(*), 0)` transformă 0 în `NULL`, deci împărțirea dă `NULL` în loc de eroare. `coalesce(…, 0)` transformă apoi `NULL` în 0 pentru pacienții fără măsurători.

### Rezultat

```
 id |   nume   | risc_24h | risc_7_zile
----+----------+----------+-------------
  2 | Rusu     |      3.7 |         1.8
  5 | Munteanu |      2.6 |         1.8
  1 | Matei    |      2.1 |         1.2
  3 | Ciobanu  |      1.3 |         1.6
  4 | Lungu    |      1.1 |         1.3
  6 | Stan     |        0 |           0
...
 10 | Barbu    |        0 |           0
(10 rows)
```

## 12.7 Procedură: înregistrarea unei măsurători

### Teorie

O procedură se apelează cu `CALL` și este potrivită pentru operații care modifică date. `SELECT … INTO variabila` copiază rezultatul unei interogări într-o variabilă. După el, `FOUND` spune dacă s-a găsit vreun rând.

### În proiect

În realitate, dispozitivul nu cunoaște identificatorii interni ai bazei. El trimite doar seria proprie, codul parametrului și valoarea. Procedura `sp_inregistreaza_masurare` află pacientul, verifică asocierile și inserează măsurătoarea. Trigger-ele se declanșează automat. Este exact operația pe care o va apela un server de aplicație la fiecare valoare primită de la dispozitive.

```sql
CALL sp_inregistreaza_masurare('HM-CARD-0001', 'HR', 145);   -- ok + alarma PESTE_PRAG
CALL sp_inregistreaza_masurare('HM-CARD-0001', 'HR', 400);   -- valoare imposibila
CALL sp_inregistreaza_masurare('HM-CARD-0001', 'TEMP', 37);  -- parametru nemasurat
CALL sp_inregistreaza_masurare('HM-CARD-0099', 'HR', 70);    -- dispozitiv din stoc
```

Codul complet este în secțiunea 4 a [sql/05_plpgsql.sql](../sql/05_plpgsql.sql).

### Rezultat

Din [sql/05_teste_plpgsql.sql](../sql/05_teste_plpgsql.sql):

```
CALL
    tip     | valoare |          masurat_la
------------+---------+-------------------------------
 PESTE_PRAG |  145.00 | 2026-12-10 15:57:52.337362+02
(1 row)

ERROR:  Valoare 400.00 bpm imposibila pentru HR, domeniu [20.00 - 250.00]
ERROR:  Dispozitivul HM-CARD-0001 nu masoara parametrul TEMP
ERROR:  Dispozitivul HM-CARD-0099 nu este activ / asignat
ERROR:  Dispozitiv necunoscut: HM-XXXX-0000
```

## 12.8 Audit, confirmarea alarmelor și tensiunea ca text

### Teorie

- Într-un trigger pe `UPDATE`, `OLD` este rândul dinainte, iar `NEW` cel de după. `TG_OP` spune operația (`INSERT`, `UPDATE`, `DELETE`). `current_user` este utilizatorul conectat.
- `to_jsonb(rând)` transformă un rând întreg în JSON. Auditul poate păstra astfel valorile vechi și noi fără o coloană pentru fiecare câmp.
- `SELECT … FOR UPDATE` blochează rândurile citite până la sfârșitul tranzacției. Două confirmări simultane ale aceleiași alarme nu pot trece amândouă (lucrarea 13).

### În proiect

Secțiunile 6–8 din [sql/05_plpgsql.sql](../sql/05_plpgsql.sql):

- **auditul** (`audit_pacienti` și trigger-ul `pacienti_audit`): orice `INSERT`, `UPDATE` sau `DELETE` pe `pacienti` scrie un rând cu utilizatorul, momentul și valorile veche și nouă. Un `UPDATE` care nu schimbă nimic (`NEW IS DISTINCT FROM OLD` este fals) nu se scrie. Tabelul de audit nu are cheie străină spre `pacienti`: istoricul trebuie să rămână și după ștergerea pacientului.
- **`sp_confirma_alarma(p_alarma_id, p_medic_id)`** refuză confirmarea dacă alarma nu există, dacă este deja confirmată sau dacă medicul nu este medicul curant al pacientului.
- **`fn_tensiune_text(p_pacient_id, p_moment)`** întoarce tensiunea ca text „135/85”, la ultimul moment de dinaintea lui `p_moment`. Folosește același self-join ca în lucrarea 8.

```sql
UPDATE pacienti SET telefon = '0730999999' WHERE id = 1;
UPDATE pacienti SET telefon = '0730999999' WHERE id = 1;   -- fara schimbare: nu se auditeaza
SELECT pacient_id, operatie, utilizator,
       valoare_veche->>'telefon' AS telefon_vechi,
       valoare_noua->>'telefon'  AS telefon_nou
FROM audit_pacienti;

CALL sp_confirma_alarma(:alarma, 1);   -- medicul 1 nu este medicul curant al pacientului 3
CALL sp_confirma_alarma(:alarma, 2);   -- reuseste
CALL sp_confirma_alarma(:alarma, 2);   -- deja confirmata

SELECT id, nume, fn_tensiune_text(id) AS tensiune_acum,
       fn_tensiune_text(id, now() - interval '1 day') AS tensiune_ieri
FROM pacienti WHERE id <= 5 ORDER BY id;
```

`->>` extrage un câmp din JSON, ca text.

### Rezultat

```
 pacient_id | operatie | utilizator | telefon_vechi | telefon_nou
------------+----------+------------+---------------+-------------
          1 | UPDATE   | postgres   | 0730111222    | 0730999999
(1 row)

ERROR:  Medicul 1 nu este medicul curant al pacientului (medic curant: 2)
CALL
ERROR:  Alarma 27 a fost deja confirmata

 id |   nume   | tensiune_acum | tensiune_ieri
----+----------+---------------+---------------
  1 | Matei    | 114/69        | 117/70
  2 | Rusu     | 103/73        | 108/69
  3 | Ciobanu  | 115/71        | 99/73
  4 | Lungu    | 103/65        | 98/66
  5 | Munteanu | 102/75        | 111/65
(5 rows)
```

> [!WARNING]
> **Constrângeri cu nume și în tabelele noi**
>
> Testul din lucrarea 4 verifică **toate** tabelele, nu doar cele din `01_schema.sql`. Un `PRIMARY KEY` scris direct pe coloană primește numele implicit `audit_pacienti_pkey`, iar testul eșuează. Scrie și aici `CONSTRAINT pk_audit_pacienti PRIMARY KEY (id)`.

## 12.9 Testează

```powershell
git switch --detach etapa-12
powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1
```

Runner-ul rulează acum și `sql/05_plpgsql.sql`, de două ori. Sare peste `sql/05_teste_plpgsql.sql`, care conține erori intenționate. Pe acesta îl rulezi tu:

```powershell
Get-Content sql\05_teste_plpgsql.sql | docker exec -i hm-db psql -U postgres -d healthmonitor
```

Demonstrația lucrează într-o tranzacție anulată la sfârșit (`ROLLBACK`), deci baza rămâne neschimbată. `\set ON_ERROR_ROLLBACK on` anulează doar comanda greșită, nu toată tranzacția.

- [tests/general/12_plpgsql.sql](../tests/general/12_plpgsql.sql) verifică, pentru orice variantă:
  - procedurile, funcția de risc, cele două triggere pe `masuratori`, tabelul și trigger-ul de audit există;
  - fiecare valoare anormală are alarmă;
  - o valoare imposibilă este respinsă;
  - o valoare peste prag produce o alarmă `PESTE_PRAG`;
  - o modificare a unui pacient apare în audit.
- [tests/referinta/12_plpgsql.sql](../tests/referinta/12_plpgsql.sql) verifică pe exemplul cardiac:
  - numărul și tipul alarmelor;
  - textul exact al fiecărui mesaj de eroare;
  - scorul de risc;
  - auditul fără rânduri duplicate;
  - confirmarea alarmelor, cu toate cele trei refuzuri;
  - formatul tensiunii.

```
  [OK]   sql/05_plpgsql.sql
...
  [OK]   tests/general/12_plpgsql.sql
...
  [OK]   tests/referinta/12_plpgsql.sql
TOATE TESTELE AU TRECUT.
```

## 12.10 Lucrează singur

> [!TIP]
> **Temă pe proiectul propriu**
>
> Scrie `sql/05_plpgsql.sql`:
>
> - cele două triggere și procedura, adaptate variantei tale (pentru E1: alarma folosește pragul personalizat, dacă există);
> - un trigger de **audit**: orice modificare a datelor unui pacient se scrie într-un tabel `audit_pacienti` (cine, când, valoarea veche, valoarea nouă; folosește `OLD`, `NEW`, `current_user`);
> - o procedură `sp_confirma_alarma(p_alarma_id, p_medic_id)` care refuză confirmarea dacă medicul nu este medicul curant al pacientului;
> - o funcție `fn_tensiune_text(p_pacient_id, p_moment)` care întoarce tensiunea ca text „135/85” (sau o funcție echivalentă pentru varianta ta);
> - o funcție sau procedură specifică extensiei.

> [!IMPORTANT]
> **Livrabil**
>
> `sql/05_plpgsql.sql`, plus un fișier de teste (`sql/05_teste_plpgsql.sql`) care arată atât cazurile reușite, cât și erorile.

Soluția de referință: [sql/05_plpgsql.sql](../sql/05_plpgsql.sql) și [sql/05_teste_plpgsql.sql](../sql/05_teste_plpgsql.sql). Funcția specifică extensiei E3 este în [solutii/E3/12-plpgsql.md](../solutii/E3/12-plpgsql.md).

Următoarea etapă: pornind de la `etapa-12`, lucrezi la performanță, tranzacții și securitate: indexuri, `EXPLAIN`, roluri și backup. Verifică apoi cu testele din `etapa-13`.

## 12.11 Întrebări de verificare

1. De ce trigger-ul de validare este `BEFORE`, iar cel de alarmă `AFTER`?
2. Ce se întâmplă cu măsurătoarea dacă trigger-ul de alarmă eșuează?
3. De ce regula de generare a alarmelor stă în baza de date și nu în aplicația web?

<details>
<summary>Răspunsuri</summary>

**1.** Trigger-ul de **validare** trebuie să ruleze **înainte** de scriere. Doar așa poate opri inserarea (cu `RAISE EXCEPTION`) sau corecta rândul nou (`NEW`) înainte ca acesta să ajungă în tabel. Trigger-ul de **alarmă** rulează **după** inserare, pentru că alarma referă măsurătoarea prin cheie străină (`masuratoare_id`): id-ul măsurătorii este cunoscut, iar rândul există, abia după inserare. În plus, el rulează doar pentru măsurătorile care au trecut de validare.

**2.** Inserarea măsurătorii este **anulată**. Trigger-ul face parte din aceeași comandă, deci din aceeași tranzacție. Dacă trigger-ul aruncă o eroare, întreaga comandă eșuează: nici măsurătoarea, nici alarma nu rămân în baza de date (atomicitate). Este comportamentul dorit, pentru că nu poate exista o valoare anormală înregistrată fără alarma ei. Aplicația primește eroarea și poate retrimite valoarea.

**3.** Regula trebuie respectată **indiferent cine scrie** măsurătorile: aplicația web, un script de import, un administrator în DBeaver, un alt program care va fi scris peste câțiva ani. Dacă regula ar fi doar în aplicația web, orice altă cale de scriere ar ocoli-o și ar lăsa valori anormale fără alarmă. În baza de date, regula este scrisă o singură dată și nu poate fi ocolită. Aplicația rămâne responsabilă de afișarea și notificarea alarmelor.

</details>

## 12.12 Ce s-a schimbat

```powershell
git diff --stat etapa-11 etapa-12
```

Etapa adaugă:
- scripturile `sql/05_plpgsql.sql` și `sql/05_teste_plpgsql.sql`;
- testele `tests/general/12_plpgsql.sql` și `tests/referinta/12_plpgsql.sql`;
- lecția de față și soluția E.12.

Modifică și testul [tests/general/05_date.sql](../tests/general/05_date.sql): tabelele de audit (`audit_%`) pornesc goale, deci nu mai sunt verificate ca populate de `02_seed.sql`.
