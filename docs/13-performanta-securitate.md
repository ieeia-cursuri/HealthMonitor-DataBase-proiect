# Lucrarea 13 – Performanță, tranzacții și securitate

## 13.1 Obiectivul etapei

Pregătești baza pentru folosirea reală. În această etapă:
- citești planurile de execuție (`EXPLAIN ANALYZE`) pe aproape un milion de rânduri;
- creezi doar indexurile justificate de măsurători ([sql/07_indexuri.sql](../sql/07_indexuri.sql) și [docs/performanta.md](performanta.md));
- lucrezi cu tranzacții (`COMMIT`, `ROLLBACK`, `SAVEPOINT`);
- creezi utilizatori cu drepturi minime ([sql/06_roles.sql](../sql/06_roles.sql));
- faci un backup și o restaurare completă.

## 13.2 Ce trebuie să știi dinainte

- Generatorul de măsurători: [Lucrarea 6](06-generator-masuratori.md).
- Interogările ale căror performanțe le măsori: lucrările [7](07-interogari-select.md) și [9](09-agregare.md).
- Triggerele, procedurile și auditul: [Lucrarea 12](12-plpgsql.md). Contează aici cu ce drepturi rulează.

## 13.3 Un volum realist de date

### Teorie

Pe 14 000 de rânduri orice interogare este rapidă, iar diferențele nu se văd. Problemele de performanță apar abia la volume mari. De aceea măsurăm pe un volum apropiat de cel real: 21 de surse × o valoare pe minut × 30 de zile ≈ 900 000 de rânduri.

Trigger-ul de alarmă rulează o dată pentru fiecare rând inserat. La o inserare în masă, alarmele se creează mai repede la sfârșit, o singură dată, cu interogarea din lucrarea 12. `ANALYZE` actualizează statisticile pe care optimizatorul (*query planner*) le folosește ca să aleagă planul.

### În proiect

[sql/performanta/01_volum_mare.sql](../sql/performanta/01_volum_mare.sql) golește `masuratori` și `alarme`, apoi:

```sql
ALTER TABLE masuratori DISABLE TRIGGER masuratori_alarma;
-- ... generatorul din 03_generator.sql, cu zile = 30 si pas = interval '1 minute'
ALTER TABLE masuratori ENABLE TRIGGER masuratori_alarma;
-- ... alarmele pentru valorile anormale (ca in 05_plpgsql.sql)
ANALYZE masuratori;
ANALYZE alarme;
SELECT pg_size_pretty(pg_total_relation_size('masuratori'));
```

Scriptul se rulează manual, după `01`–`06` și **înainte** de `07_indexuri.sql`. Runner-ul de teste nu rulează fișierele din `sql/performanta/`.

```powershell
Get-Content sql\performanta\01_volum_mare.sql | docker exec -i hm-db psql -U postgres -d healthmonitor -v ON_ERROR_STOP=1
```

### Rezultat

```
 masuratori | alarme | dimensiune
------------+--------+------------
     907284 |  16283 | 86 MB
(1 row)
```

Generarea a durat 35 de secunde.

## 13.4 Planul de execuție și indexuri

### Teorie

`EXPLAIN` arată **planul** ales de server pentru o interogare. `EXPLAIN ANALYZE` execută interogarea și adaugă timpii și numărul real de rânduri. Termenii principali:

| Nod din plan | Ce face |
|---|---|
| `Seq Scan` | citește tot tabelul, rând cu rând (`Parallel` = pe mai multe procese) |
| `Index Scan` | parcurge indexul și citește doar rândurile găsite, în ordinea indexului |
| `Bitmap Index Scan` + `Bitmap Heap Scan` | adună din index pozițiile rândurilor, apoi le citește în ordinea de pe disc |
| `Sort` | sortează (`top-N heapsort` = păstrează doar primele N) |
| `Rows Removed by Filter` | rânduri citite degeaba |

Un **index** este o structură separată, ordonată după una sau mai multe coloane, ca indexul de la sfârșitul unei cărți. Un index **compus** este ordonat întâi după prima coloană, apoi după a doua și așa mai departe. Regula: întâi coloanele comparate cu egalitate, apoi coloana comparată cu un interval sau după care se sortează.

### În proiect

Interogarea cea mai frecventă a aplicației este „valorile unui parametru pentru un pacient, pe un interval de timp”:

```sql
EXPLAIN (ANALYZE, COSTS OFF)
SELECT masurat_la, valoare FROM masuratori
WHERE pacient_id = 3 AND parametru_id = 1 AND masurat_la >= now() - interval '24 hours'
ORDER BY masurat_la DESC;
```

Creăm un index compus, cu coloanele în ordinea în care sunt folosite:

```sql
CREATE INDEX IF NOT EXISTS ix_mas_pac_param_timp
    ON masuratori (pacient_id, parametru_id, masurat_la DESC);
```

[sql/performanta/02_planuri.sql](../sql/performanta/02_planuri.sql) conține această interogare și încă trei, alese din lucrările 7 și 9. Rezultatele, interpretarea lor și decizia pentru fiecare index sunt în [docs/performanta.md](performanta.md). Indexurile păstrate sunt în [sql/07_indexuri.sql](../sql/07_indexuri.sql).

### Rezultat

Înainte de index:

```
 Gather Merge (actual time=31.277..35.237 rows=1439.00 loops=1)
   ->  Sort (actual time=27.766..27.791 rows=479.67 loops=3)
         Sort Key: masurat_la DESC
         ->  Parallel Seq Scan on masuratori (actual time=4.267..27.620 rows=479.67 loops=3)
               Filter: ((pacient_id = 3) AND (parametru_id = 1) AND (masurat_la >= (now() - '24:00:00'::interval)))
               Rows Removed by Filter: 301948
 Execution Time: 35.414 ms
```

Fiecare dintre cele 3 procese a eliminat aproximativ 302 000 de rânduri. Serverul a citit deci tot tabelul, 907 284 de rânduri, ca să păstreze 1 439.

După index:

```
   ->  Bitmap Heap Scan on masuratori (actual time=0.097..0.277 rows=1439.00 loops=1)
         ->  Bitmap Index Scan on ix_mas_pac_param_timp (actual time=0.075..0.075 rows=1439.00 loops=1)
 Execution Time: 0.753 ms
```

Timpul scade de aproape 50 de ori. Indexul are însă un cost: ocupă 27 MB (tabelul are 66 MB) și încetinește fiecare `INSERT`, pentru că trebuie actualizat și el. Nu creăm indexuri „pentru orice eventualitate”, ci doar pentru interogările care contează. Indexul pe `alarme (generata_la)` a fost încercat și abandonat (vezi [docs/performanta.md](performanta.md)).

> [!NOTE]
> PostgreSQL creează automat indexuri pentru `PRIMARY KEY` și `UNIQUE`, dar **nu** și pentru cheile străine. Pe tabele mari, cheile străine folosite des în `JOIN`-uri au nevoie de un index (de exemplu, `masuratori.dispozitiv_id` sau `consultatii.pacient_id`). `alarme.masuratoare_id` are deja unul, creat de constrângerea `UNIQUE`.

## 13.5 Tranzacții

### Teorie

O **tranzacție** grupează mai multe comenzi care trebuie să reușească **toate sau niciuna** (atomicitate). În psql și DBeaver, în modul implicit *auto-commit*, fiecare comandă este propria tranzacție. Pentru a grupa comenzi, folosim `BEGIN … COMMIT`. `ROLLBACK` anulează tot, iar `SAVEPOINT` marchează un punct la care te poți întoarce fără să anulezi tot.

Sesiunile simultane sunt **izolate**. La nivelul implicit, `READ COMMITTED`, o sesiune nu vede modificările neconfirmate ale alteia. Două sesiuni nu pot modifica același rând în același timp: a doua așteaptă.

### În proiect

```sql
BEGIN;
UPDATE parametri SET prag_max = 110 WHERE cod = 'HR';
SAVEPOINT sp1;
UPDATE parametri SET prag_max = 120 WHERE cod = 'HR';
ROLLBACK TO sp1;                                   -- anuleaza doar ce a urmat dupa sp1
SELECT prag_max FROM parametri WHERE cod = 'HR';   -- 110
ROLLBACK;                                          -- anuleaza tot
SELECT prag_max FROM parametri WHERE cod = 'HR';   -- 100
```

Scripturile demonstrative din lucrările 12 și 13 (`05_teste_plpgsql.sql`, `06_teste_roles.sql`) se bazează pe același mecanism. Ele lucrează într-o tranzacție anulată la sfârșit, iar `\set ON_ERROR_ROLLBACK on` pune automat un `SAVEPOINT` înaintea fiecărei comenzi.

> [!TIP]
> **Experiment: izolarea tranzacțiilor**
>
> Deschide două sesiuni: două ferestre psql (`docker exec -it hm-db psql -U postgres -d healthmonitor`) sau două editoare DBeaver, cu auto-commit oprit.
>
> 1. În sesiunea A: `BEGIN; UPDATE pacienti SET telefon = '0700000000' WHERE id = 1;` (fără `COMMIT`).
> 2. În sesiunea B: citește telefonul pacientului 1. Ce valoare vezi?
> 3. În sesiunea B: încearcă să modifici același rând. Ce se întâmplă?
> 4. În sesiunea A: `COMMIT;` și observă ce se întâmplă în B.

### Rezultat

Testul de referință al etapei rulează exact secvența de mai sus și verifică valorile 110 și 100. Răspunsul la experiment este la sfârșitul lecției (întrebarea 4).

## 13.6 Utilizatori și drepturi

### Teorie

Aplicația web nu se conectează niciodată ca `postgres` (superutilizator). Dacă aplicația ar fi compromisă, atacatorul ar putea șterge toată baza. Creăm un utilizator cu **drepturi minime** (*principle of least privilege*):

- `CREATE ROLE … LOGIN` creează un utilizator care se poate conecta;
- `GRANT drept ON obiect TO utilizator` acordă un drept;
- dreptul poate fi restrâns la anumite coloane: `GRANT UPDATE (confirmata_de, confirmata_la) ON alarme`;
- `SET ROLE utilizator` permite unui superutilizator să lucreze temporar „ca” altcineva, ca să testeze drepturile.

Un trigger rulează cu drepturile utilizatorului care a declanșat comanda. Când aplicația inserează o valoare anormală, trigger-ul de alarmă scrie în `alarme` **ca hm_app**. Aplicația are deci nevoie de `INSERT` pe `alarme` și pe `audit_pacienti`, dar nu și de `UPDATE` sau `DELETE` pe ele.

### În proiect

[sql/06_roles.sql](../sql/06_roles.sql) pornește de la scriptul din Anexa A a îndrumarului și îl completează:

| Utilizator | Poate | Nu poate |
|---|---|---|
| `hm_app` (aplicația) | citi toate tabelele; insera și modifica pacienți, dispozitive, consultații; insera măsurători; confirma alarme (doar coloanele de confirmare); apela procedurile | șterge măsurători; schimba tipul unei alarme; modifica sau șterge auditul; modifica structura |
| `hm_raport` (raportare) | citi view-urile (`v_…`) și view-ul materializat | citi tabelele (de exemplu, CNP-urile); scrie orice |

Completările față de Anexa A:

```sql
GRANT INSERT ON alarme, audit_pacienti TO hm_app;
GRANT EXECUTE ON PROCEDURE sp_confirma_alarma(bigint, integer) TO hm_app;
GRANT SELECT ON v_fisa_pacient, mv_statistici_zilnice TO hm_raport;
```

[sql/06_teste_roles.sql](../sql/06_teste_roles.sql) încearcă fiecare drept acordat și fiecare drept refuzat:

```powershell
Get-Content sql\06_teste_roles.sql | docker exec -i hm-db psql -U postgres -d healthmonitor
```

> [!WARNING]
> **Parolele din script**
>
> `hm_app_parola` și `hm_raport_parola` sunt, ca parola din `docker-compose.yml`, doar pentru laboratorul local. Pe un server real, parola se schimbă interactiv, cu `\password hm_app` în psql, și nu se scrie în niciun fișier din repository.

### Rezultat

```
SET
 count
-------
    10
(1 row)

CALL
CALL
UPDATE 1
UPDATE 1
ERROR:  permission denied for table alarme
ERROR:  permission denied for table masuratori
ERROR:  permission denied for table audit_pacienti
ERROR:  must be owner of table consultatii
RESET
SET
 count
-------
   237
(1 row)
...
ERROR:  permission denied for table pacienti
ERROR:  permission denied for table masuratori
```

Al doilea `CALL` inserează un puls de 150 și reușește. Fără `GRANT INSERT ON alarme`, ar fi eșuat cu `permission denied for table alarme`, din cauza trigger-ului.

> [!WARNING]
> **permission denied for table …**
>
> Ești conectat cu un utilizator fără dreptul respectiv. Este comportamentul dorit pentru `hm_app` când încearcă să șteargă măsurători. Dacă eroarea apare la o operație care ar trebui permisă, verifică și tabelele în care scriu triggerele.

## 13.7 Backup și restaurare

### Teorie

`pg_dump` salvează o bază într-un fișier: structura, datele, drepturile. Formatul `-Fc` (*custom*) este comprimat și se restaurează cu `pg_restore`. Utilizatorii (`hm_app`, `hm_raport`) aparțin **serverului**, nu bazei, deci `pg_dump` nu îi salvează. Ei se salvează separat, cu `pg_dumpall --roles-only`.

### În proiect

```powershell
# 1. backup: baza (format comprimat) si utilizatorii
docker exec hm-db pg_dump -U postgres -Fc -f /tmp/hm.dump healthmonitor
docker exec hm-db sh -c "pg_dumpall -U postgres --roles-only > /tmp/roluri.sql"
docker cp hm-db:/tmp/hm.dump ./hm.dump
docker cp hm-db:/tmp/roluri.sql ./roluri.sql
# 2. stergerea completa (containerul si volumul cu date)
docker compose down -v
docker compose up -d
# 3. restaurare: intai utilizatorii, apoi baza
docker cp ./roluri.sql hm-db:/tmp/roluri.sql
docker cp ./hm.dump hm-db:/tmp/hm.dump
docker exec hm-db psql -U postgres -f /tmp/roluri.sql
docker exec hm-db pg_restore -U postgres -d healthmonitor /tmp/hm.dump
docker exec hm-db psql -U postgres -d healthmonitor -c "SELECT count(*) FROM masuratori"
```

Fișierele `*.dump` nu se pun în Git: sunt în [.gitignore](../.gitignore). Fișierul `roluri.sql` conține parolele criptate ale utilizatorilor, deci nu se pune nici el.

### Rezultat

Pe volumul mare, backup-ul a durat sub 2 secunde. Fișierul `hm.dump` are 6 MB, față de 86 MB cât ocupă tabelul cu indexuri: formatul comprimat nu salvează indexurile, ci doar comenzile care le recreează. Restaurarea a durat 5 secunde.

Pe un server nou, fără `roluri.sql`, `pg_restore` termină cu `errors ignored on restore: 19`: fiecare `GRANT` către un utilizator inexistent eșuează. Cu `roluri.sql` rulat înainte, singurul mesaj este `role "postgres" already exists`, care este normal, iar `count(*)` dă 907 284.

## 13.8 Testează

```powershell
git switch --detach etapa-13
powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1
```

Runner-ul rulează acum și `sql/06_roles.sql` și `sql/07_indexuri.sql`, de două ori.

- [tests/general/13_securitate.sql](../tests/general/13_securitate.sql) verifică, pentru orice variantă:
  - `hm_app` și `hm_raport` există și nu sunt superutilizatori;
  - drepturile esențiale: aplicația inserează, dar nu șterge sau modifică măsurători; raportarea doar citește view-uri;
  - `masuratori` are cel puțin un index pe lângă cheia primară;
  - `docs/performanta.md` există și conține planuri și timpi;
  - ca `hm_app`, o valoare anormală trece (cu alarmă), iar o ștergere este refuzată.
- [tests/referinta/13_securitate.sql](../tests/referinta/13_securitate.sql) verifică:
  - definiția exactă a indexului compus și lipsa indexului nejustificat;
  - drepturile pe coloane și pe audit;
  - obiectele citite de `hm_raport`;
  - secvența `SAVEPOINT` / `ROLLBACK TO` / `ROLLBACK`.

```
  [OK]   sql/06_roles.sql
  [OK]   sql/07_indexuri.sql
...
  [OK]   tests/general/13_securitate.sql
...
  [OK]   tests/referinta/13_securitate.sql
TOATE TESTELE AU TRECUT.
```

## 13.9 Lucrează singur

> [!TIP]
> **Temă pe proiectul propriu**
>
> - Generează cel puțin 500 000 de măsurători pentru varianta ta.
> - Alege 3 interogări importante din lucrările 7–11. Pentru fiecare, notează în `docs/performanta.md` planul și timpul, înainte și după indexare.
> - Scrie `sql/07_indexuri.sql` doar cu indexurile justificate de aceste măsurători.
> - Scrie `sql/06_roles.sql` cu doi utilizatori: aplicația (`hm_app`) și un utilizator de raportare, doar pentru citire. Testează fiecare drept acordat și fiecare drept refuzat.
> - Fă un backup, șterge baza (`docker compose down -v`) și restaureaz-o.

> [!IMPORTANT]
> **Livrabil**
>
> `sql/06_roles.sql` (cu un fișier de teste), `sql/07_indexuri.sql` și `docs/performanta.md`. După restaurare, numărul de măsurători este același ca înainte de backup.

Soluția de referință: fișierele de mai sus și scripturile din [sql/performanta/](../sql/performanta/). Completările pentru extensia E3 sunt în [solutii/E3/13-performanta-securitate.md](../solutii/E3/13-performanta-securitate.md).

Următoarea etapă: pornind de la `etapa-13`, pregătește predarea proiectului (lucrarea 14). Verifică lista de predare din `etapa-14`.

## 13.10 Întrebări de verificare

1. Ce înseamnă `Seq Scan` într-un plan de execuție? Este întotdeauna un lucru rău?
2. De ce contează ordinea coloanelor într-un index compus?
3. Ce drepturi ar trebui să aibă utilizatorul aplicației și de ce nu ar trebui să fie `postgres`?
4. (Experimentul) Ce valoare vede sesiunea B? Ce se întâmplă la modificare și după `COMMIT`?

<details>
<summary>Răspunsuri</summary>

**1.** `Seq Scan` (scanare secvențială) înseamnă că serverul citește **tot** tabelul, rând cu rând, și păstrează rândurile care respectă condiția. Nu este întotdeauna rău. Pentru tabele mici (`parametri`, `medici`) sau pentru interogări care oricum păstrează o mare parte din rânduri (o statistică pe tot tabelul), citirea secvențială este mai rapidă decât folosirea unui index. Este o problemă când, dintr-un tabel mare, se păstrează puține rânduri, ca în exemplul din lecție: au fost citite 907 284 de rânduri ca să se păstreze 1 439. Acolo, un index potrivit reduce timpul de zeci de ori.

**2.** Un index compus este ordonat ca o carte de telefon: întâi după prima coloană, apoi, la valori egale, după a doua și așa mai departe. Indexul `(pacient_id, parametru_id, masurat_la)` poate fi folosit eficient pentru căutări după `pacient_id`, după `pacient_id` și `parametru_id` sau după toate trei. Nu poate fi folosit eficient pentru o căutare doar după `masurat_la`, la fel cum, într-o carte de telefon ordonată după nume, nu poți căuta după prenume. Regula: întâi coloanele comparate cu egalitate, apoi coloana comparată cu un interval (timpul).

**3.** Doar drepturile strict necesare funcționării:
- citire pe tabelele și view-urile folosite;
- inserare și modificare doar unde aplicația chiar scrie;
- execuție pe procedurile pe care le apelează.

Nu are drepturi de ștergere a măsurătorilor, de modificare a structurii (DDL) sau de creare de utilizatori. `postgres` este superutilizator: poate șterge orice tabel, poate citi orice bază de pe server și poate ocoli orice drept. Dacă aplicația ar fi compromisă (de exemplu, printr-un *SQL injection*), atacatorul ar avea aceleași drepturi ca ea. Cu un utilizator limitat (`hm_app`), paguba posibilă este mult mai mică. Este **principiul drepturilor minime**.

**4.** Cât timp sesiunea A nu a dat `COMMIT`, sesiunea B vede **valoarea veche** a telefonului: modificările neconfirmate nu sunt vizibile altor sesiuni (nivelul de izolare `READ COMMITTED`). Când B încearcă să modifice același rând, comanda ei **așteaptă** (se blochează), pentru că rândul este blocat de tranzacția deschisă a lui A. După `COMMIT` în A, comanda lui B se deblochează și se execută imediat. Valoarea finală este cea scrisă de B, ultima modificare confirmată. Experimentul arată de ce tranzacțiile trebuie să fie scurte: o tranzacție lăsată deschisă blochează alți utilizatori.

</details>

## 13.11 Ce s-a schimbat

```powershell
git diff --stat etapa-12 etapa-13
```

Etapa adaugă:
- scripturile `sql/06_roles.sql`, `sql/06_teste_roles.sql` și `sql/07_indexuri.sql`;
- folderul `sql/performanta/` (volumul mare și planurile);
- documentul `docs/performanta.md`;
- testele `tests/general/13_securitate.sql` și `tests/referinta/13_securitate.sql`;
- lecția de față și soluția E.13.
