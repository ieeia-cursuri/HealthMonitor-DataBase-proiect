# Lucrarea 14 – Predarea proiectului

## 14.1 Obiectivul etapei

Pregătești proiectul pentru predare. Verifici că baza se reconstruiește **de la zero**, din repository, pe orice calculator. Treci prin lista de verificare și pregătești prezentarea. Etapa adaugă scriptul [scripts/reconstruieste.ps1](../scripts/reconstruieste.ps1) și testul [tests/general/14_predare.sql](../tests/general/14_predare.sql), care verifică automat o parte din listă.

## 14.2 Ce trebuie să știi dinainte

- Toate lucrările 1–13. Scripturile `sql/01`–`07` trebuie să ruleze în ordine, pe o bază goală, fără erori.
- Grila de evaluare (Anexa B a îndrumarului): [lecția 0](00-introducere.md).
- Backup-ul și restaurarea: [Lucrarea 13](13-performanta-securitate.md), secțiunea 13.7.

## 14.3 Reconstrucția de la zero

### Teorie

Un proiect de baze de date este predat ca **scripturi**, nu ca o bază „care merge pe calculatorul meu”. Predarea începe cu o reconstrucție de la zero, pe calculatorul din laborator, din repository. Dacă reconstrucția eșuează, proiectul nu poate fi evaluat (condiția de acceptare din Anexa B).

O reconstrucție reușită dovedește trei lucruri:
- scripturile sunt complete: nimic nu a fost creat „de mână” în DBeaver și uitat;
- ordinea lor este corectă: fiecare script găsește ce îi trebuie de la cele dinainte;
- nu depind de date vechi din volumul Docker.

### În proiect

Îndrumarul propune o buclă în Git Bash. Ea trebuie să sară peste fișierele demonstrative `*_teste_*.sql`, care conțin erori intenționate. Altfel, `ON_ERROR_STOP=1` oprește reconstrucția la primul lor mesaj de eroare:

```bash
# in Git Bash
git clone <adresa-repository>
cd <folderul-proiectului>
docker compose down -v          # pornim de la o baza goala
docker compose up -d
until docker exec hm-db pg_isready -h localhost -U postgres -q; do sleep 1; done   # asteptam serverul
for f in sql/0*.sql; do
  case "$f" in *_teste*) continue ;; esac
  docker exec -i hm-db psql -U postgres -d healthmonitor -v ON_ERROR_STOP=1 < "$f" || break
done
```

În PowerShell, [scripts/reconstruieste.ps1](../scripts/reconstruieste.ps1) face același lucru. În plus, așteaptă singur serverul, oprește reconstrucția la primul script cu erori și afișează la final un rezumat:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/reconstruieste.ps1
```

> [!WARNING]
> **Diacriticele și simbolurile din scripturi**
>
> În Windows PowerShell 5.1, `Get-Content fisier.sql | docker exec -i hm-db psql …` citește fișierul cu altă codificare decât UTF-8. Orice caracter non-ASCII se strică: unitatea `°C` din `02_seed.sql` ajunge în bază ca `Â°C`. Scripturile fără diacritice (de exemplu, `01_schema.sql`) nu sunt afectate. Pentru scripturile cu diacritice sau simboluri, folosește DBeaver, bucla din Git Bash (redirecționarea `<` trimite fișierul neschimbat) sau `scripts/reconstruieste.ps1`, care copiază fișierul în container (`docker cp`) și îl rulează cu `psql -f`.

### Rezultat

```
Opresc serverul si sterg datele (docker compose down -v)...
 Container hm-db Removed
 Volume …_hm-data Removed
 …
 Container hm-db Started
Astept serverul PostgreSQL...
[OK]   sql/01_schema.sql
[OK]   sql/02_seed.sql
[OK]   sql/03_generator.sql
[OK]   sql/04_views.sql
[OK]   sql/05_plpgsql.sql
[OK]   sql/06_roles.sql
[OK]   sql/07_indexuri.sql

 pacienti | masuratori | alarme
----------+------------+--------
       10 |      14133 |    268
(1 row)

Baza a fost reconstruita.
```

Numărul de măsurători depinde de minutul la care rulezi (21 × 673…676), iar numărul de alarme este aleator.

## 14.4 Lista de verificare înainte de predare

### Teorie

Lista de mai jos este cea din îndrumar. Pentru fiecare punct, coloana a doua spune cum îl verifici. Unde scrie „test”, verificarea este automată: `tests/general/` merge și pe proiectul tău, cu `-DoarGeneral`.

### În proiect

| Ce se verifică | Cum |
|---|---|
| `README.md` conține numele, varianta (profil + extensie) și pașii de rulare | citești README ca un coleg care vede proiectul prima dată |
| `docs/` conține cerințele, diagrama E-A actualizată, schema logică și raportul de performanță | test: `14_predare.sql` (fișierele există) |
| scripturile `01`–`07` rulează în ordine, pe o bază goală, fără erori | `scripts/reconstruieste.ps1`; runner-ul de teste face același lucru, de două ori |
| fiecare interogare din `sql/interogari/` are un comentariu cu întrebarea la care răspunde | test: `14_predare.sql` (prima linie a fiecărei interogări este un comentariu) |
| istoricul Git arată munca de pe parcursul proiectului, nu un singur commit la final | `git log --oneline --reverse` |
| toate testele etapelor anterioare trec | `tests/ruleaza.ps1 -DoarGeneral` |

```powershell
git log --oneline --reverse
```

### Rezultat

Pe repository-ul de referință, istoricul are câte un commit și un tag pentru fiecare etapă:

```
… Etapa 0: Introducere
… Etapa 1: Mediul de lucru
…
… Etapa 13: Performanță, tranzacții și securitate
… Etapa 14: Predarea proiectului
```

Istoricul tău va avea mai multe commit-uri pe etapă, cu mesaje care spun ce s-a schimbat. Așa trebuie să arate.

## 14.5 Prezentarea

Fiecare student are 10 minute:

1. prezintă modelul: diagrama E-A și deciziile de proiectare (de ce o entitate separată, de ce acest `ON DELETE`);
2. rulează 3–4 interogări alese de cadrul didactic din `sql/interogari/`;
3. demonstrează trigger-ul de alarmă, de exemplu cu `CALL sp_inregistreaza_masurare(…)` și o valoare peste prag, apoi `SELECT * FROM v_alarme_active`;
4. demonstrează extensia proprie;
5. răspunde la întrebări din listele de la sfârșitul lucrărilor.

> [!TIP]
> Pregătește demonstrațiile ca scripturi (de exemplu, `sql/05_teste_plpgsql.sql`), nu le scrie pe loc. O tranzacție anulată la sfârșit (`BEGIN … ROLLBACK`) îți permite să repeți demonstrația de câte ori vrei, pe aceleași date.

Ponderile din grila de evaluare (Anexa B):

| Componentă | Lucrări | Pondere |
|---|---|---|
| Analiză și modelare | 2–3 | 15% |
| Schema și constrângeri | 4 | 15% |
| Date și generator | 5–6 | 10% |
| Interogări | 7–11 | 30% |
| PL/pgSQL | 12 | 15% |
| Performanță și securitate | 13 | 5% |
| Prezentare | 14 | 10% |

Descrierea completă a fiecărei componente este în [lecția 0](00-introducere.md).

## 14.6 Ce urmează

Păstrează repository-ul. Proiectul poate continua cu o aplicație web (îndrumarul „Aplicația web HealthMonitor”). Atunci, în același proiect se adaugă folderele `api/` (serverul) și `web/` (interfața).

Primul pas va fi generarea automată a modelelor din structura bazei tale de date, de exemplu cu `prisma db pull`. Cu cât numele de tabele și coloane sunt mai clare, cu atât codul aplicației va fi mai ușor de scris. Aplicația va folosi exact ce ai construit aici:
- utilizatorul `hm_app`;
- view-urile `v_ultima_masurare`, `v_statistici_zilnice`, `v_alarme_active`, `v_fisa_pacient`;
- procedura `sp_inregistreaza_masurare`.

## 14.7 Testează

```powershell
git switch --detach etapa-14
powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1
powershell -ExecutionPolicy Bypass -File scripts/reconstruieste.ps1
```

`scripts/reconstruieste.ps1` folosește serverul proiectului (`hm-db`, portul 5432) și **șterge datele lui**. Runner-ul de teste folosește un server separat și nu atinge baza ta.

[tests/general/14_predare.sql](../tests/general/14_predare.sql) verifică, pentru orice variantă:
- existența scripturilor `sql/01`–`07`;
- existența fișierelor `README.md`, `docs/cerinte.md`, `docs/schema-logica.md`, `docs/performanta.md` și a diagramei `docs/model-ea.*`;
- faptul că fiecare interogare din `sql/interogari/` începe cu un comentariu.

```
  [OK]   tests/general/14_predare.sql
...
TOATE TESTELE AU TRECUT.
```

## 14.8 Lucrează singur

> [!TIP]
> **Temă pe proiectul propriu**
>
> - Clonează-ți repository-ul într-un folder nou și reconstruiește baza de acolo, cu `scripts/reconstruieste.ps1` sau cu bucla din Git Bash. Corectează orice script care eșuează.
> - Rulează testele generale pe proiectul tău (`-DoarGeneral`) și corectează ce nu trece.
> - Completează `README.md`: numele tău, varianta (profil + extensie), pașii de rulare.
> - Pregătește scriptul demonstrației pentru prezentare.

> [!IMPORTANT]
> **Livrabil**
>
> Link-ul la repository-ul proiectului, cu un tag `predare` pe commit-ul predat (`git tag -a predare -m "Predare"`, apoi `git push origin predare`). Baza se reconstruiește din acel commit fără erori.

## 14.9 Ce s-a schimbat

```powershell
git diff --stat etapa-13 etapa-14
```

Etapa adaugă:
- scriptul `scripts/reconstruieste.ps1`;
- testul `tests/general/14_predare.sql`;
- lecția de față.

README-ul are o secțiune nouă, „Reconstruiește baza de la zero”. Toate etapele sunt publicate.
