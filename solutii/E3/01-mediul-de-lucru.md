## E.1 Lucrarea 1 – Mediul de lucru

### Persistența datelor

```powershell
docker exec -it hm-db psql -U postgres -d healthmonitor -c "CREATE TABLE persistenta (x int)"
docker exec -it hm-db psql -U postgres -d healthmonitor -c "INSERT INTO persistenta VALUES (42)"
docker compose down          # containerul este sters, volumul hm-data ramane
docker compose up -d
docker exec -it hm-db psql -U postgres -d healthmonitor -c "SELECT * FROM persistenta;"
#  x
# ----
#  42                        -> tabelul si datele exista
docker compose down -v       # se sterge si volumul
docker compose up -d
docker exec -it hm-db psql -U postgres -d healthmonitor -c "SELECT * FROM persistenta;"
# ERROR:  relation "persistenta" does not exist
```

Concluzia: datele stau în volum, nu în container. `down` șterge doar containerul. `down -v` șterge și volumul. La pornirea următoare, PostgreSQL creează o bază nouă și goală, care conține doar baza `healthmonitor`, din variabila `POSTGRES_DB`.

### README.md

```markdown
# HealthMonitor DB - Ionescu Ion, varianta A (cardiac) + E3 (tratamente)
Baza de date a unui sistem de monitorizare la distanta a pacientilor.

## Pornirea serverului
1. Porniti Docker Desktop (indicatorul "Engine running").
2. In folderul proiectului: `docker compose up -d`
3. Conectare: localhost:5432, baza healthmonitor, utilizator postgres.

## Crearea bazei de la zero
Scripturile din sql/ se ruleaza in ordine, pe o baza goala:
01_schema.sql, 02_seed.sql, 03_generator.sql, 04_views.sql, 05_plpgsql.sql,
06_roles.sql, 07_indexuri.sql

## Structura
- data/  fisiere CSV pentru import
- docs/  cerinte, diagrama E-A, schema logica, performanta
- sql/   scripturile bazei de date
```

### Al doilea client

**Cu psql, din container:** `docker exec -it hm-db psql -U postgres -d healthmonitor`, apoi `\conninfo`. Comanda afișează baza, utilizatorul și portul conexiunii.

**Cu extensia PostgreSQL din VS Code:**
1. Apasă iconița elefantului din bara laterală → *Add Connection*.
2. Completează aceleași date ca în DBeaver: server `localhost`, port 5432, baza `healthmonitor`, utilizator `postgres`.
3. După conectare, tabelele apar în arborele conexiunii. Un fișier `.sql` se rulează cu butonul *Run* din colțul editorului.

Ambii clienți văd aceleași date, pentru că se conectează la același server.
