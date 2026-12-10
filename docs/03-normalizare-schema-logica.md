# Lucrarea 3 – Normalizarea și schema logică

## 3.1 Obiectivul etapei

Transformi diagrama E-A într-o **schemă logică**: tabele, coloane, tipuri de date, chei primare și străine, reguli. Pe drum înveți să recunoști anomaliile unui tabel „plat” și să le elimini cu formele normale 1NF, 2NF și 3NF. Alegi și tipurile de date potrivite pentru valori măsurate și pentru momente în timp.

## 3.2 Ce trebuie să știi dinainte

- Entitățile, relațiile și cardinalitățile exemplului cardiac: [Lucrarea 2](02-cerinte-model-ea.md), secțiunile 2.4–2.6.
- Diagrama E-A: [docs/model-ea.png](model-ea.png).

## 3.3 Tabelul „plat” și anomaliile lui

### Teorie

Un tabel care amestecă informații despre lucruri diferite (pacienți, medici, dispozitive, măsurători) se numește **nenormalizat**. Funcționează pentru câteva rânduri, dar produce **anomalii**: situații în care datele devin contradictorii sau nu pot fi înregistrate.

- **anomalie de actualizare**: aceeași informație apare pe multe rânduri și trebuie modificată peste tot;
- **anomalie de inserare**: nu poți înregistra un lucru până nu există altul;
- **anomalie de ștergere**: ștergând un lucru, pierzi informații despre altul;
- **valori neatomice**: o celulă conține mai multe valori.

### În proiect

Să presupunem că dispozitivele trimit datele într-un fișier Excel, câte un rând pe măsurătoare:

| pacient | cnp | medic | medic_email | serie | parametru | prag | valoare | moment |
|----|----|----|----|----|----|----|----|----|
| Matei Ion | 1500312… | Popescu A. | andrei.popescu@… | HM-CARD-0001 | Puls (bpm) | 60-100 | 72 | 01.10 08:00 |
| Matei Ion | 1500312… | Popescu A. | andrei.popescu@… | HM-CARD-0001 | Tensiune | 140/90 | 135/85 | 01.10 08:00 |
| Rusu Elena | 2621105… | Popescu A. | andrei.popescu@… | HM-CARD-0002 | Puls (bpm) | 60-100 | 104 | 01.10 08:00 |

### Rezultat

Tabelul are toate cele patru anomalii:

- **actualizare**: dacă se schimbă e-mailul medicului, trebuie modificate mii de rânduri. Dacă uiți unul, datele devin contradictorii;
- **inserare**: nu poți înregistra un pacient nou până nu are măsurători;
- **ștergere**: dacă ștergi măsurătorile vechi, pierzi și informația despre medic sau dispozitiv;
- **valori neatomice**: „135/85” conține două valori, iar „Puls (bpm)” amestecă denumirea cu unitatea. Nu poți calcula media tensiunii sistolice.

## 3.4 Formele normale

### Teorie

**Normalizarea** împarte un tabel în mai multe tabele, astfel încât fiecare informație să fie păstrată **o singură dată**. Formele normale sunt trepte succesive:

- **1NF** (prima formă normală): toate valorile sunt atomice, fără liste și fără grupuri repetitive.
- **2NF**: 1NF și, în plus, fiecare atribut depinde de **toată** cheia, nu doar de o parte a ei. Contează doar când cheia are mai multe coloane.
- **3NF**: 2NF și, în plus, niciun atribut nu depinde de alt atribut care nu este cheie. Altfel spus, nu există **dependențe tranzitive** de forma cheie → A → B.

O formulare ușor de ținut minte: fiecare atribut depinde de cheie, de toată cheia și numai de cheie.

### În proiect

| Formă | Regula | Aplicată la exemplu |
|----|----|----|
| 1NF | Valori atomice, fără grupuri repetitive. | Tensiunea devine doi parametri (BP_SYS, BP_DIA). Unitatea de măsură devine coloană separată. Pragul se separă în `prag_min` și `prag_max`. |
| 2NF | 1NF + fiecare atribut depinde de **toată** cheia. | În `dispozitiv_parametri` (cheie: dispozitiv + parametru) nu punem unitatea de măsură: ea depinde doar de parametru. |
| 3NF | 2NF + niciun atribut nu depinde de alt atribut non-cheie. | E-mailul medicului depinde de medic, nu de măsurătoare, deci merge în tabelul `medici`. Pragurile depind de parametru, deci merg în tabelul `parametri`. |

> [!NOTE]
> **Întrebare**
>
> Tabelul `masuratori` conține `pacient_id`, deși pacientul se poate afla și prin dispozitiv (`dispozitive.pacient_id`). Este o încălcare a 3NF? Gândește-te înainte de a citi răspunsul de la sfârșitul lecției (întrebarea 4).

### Rezultat

Tabelul plat se descompune în cele opt tabele din [docs/schema-logica.md](schema-logica.md): `medici`, `pacienti`, `parametri`, `dispozitive`, `dispozitiv_parametri`, `masuratori`, `alarme`, `consultatii`. E-mailul medicului apare acum o singură dată, în `medici`. Un rând din `masuratori` conține doar chei și valoarea: `(pacient_id, dispozitiv_id, parametru_id, valoare, masurat_la)`.

## 3.5 Convenții de denumire

### Teorie

Numele tabelelor și coloanelor sunt folosite zilnic în interogări, de tine și de aplicațiile construite peste baza de date. Un **ORM** (*Object-Relational Mapping*, de exemplu Prisma) generează automat clasele aplicației din numele tabelelor și coloanelor. Convențiile consecvente fac baza de date ușor de citit și de folosit.

### În proiect

- nume de tabele și coloane cu litere mici, cuvinte separate prin `_` (*snake_case*), fără diacritice și fără spații;
- tabelele la plural (`pacienti`); cheia primară se numește `id`, cheia străină `<entitate>_id` (`medic_id`);
- constrângerile au nume explicite: `pk_`, `uk_`, `fk_`, `ck_` + tabel + coloană (de exemplu `uk_pacienti_cnp`).

### Rezultat

Mesajele de eroare devin explicite. În lucrarea 4, un CNP duplicat produce `duplicate key value violates unique constraint "uk_pacienti_cnp"`: din nume știi imediat tabelul și coloana.

## 3.6 Tipurile de date

### Teorie

| Tip PostgreSQL | Pentru ce îl folosim | Exemplu |
|----|----|----|
| `integer` / `bigint` | chei, contoare; `bigint` pentru tabele foarte mari | `id`, `masuratori.id` |
| `numeric(p,s)` | valori măsurate: exacte, cu precizie fixă (nu `float`!) | `valoare numeric(8,2)` |
| `varchar(n)` / `text` | șiruri cu / fără limită | `nume varchar(50)`, `observatii text` |
| `char(n)` | șiruri de lungime fixă | `cnp char(13)` |
| `date` | dată calendaristică | `data_nasterii` |
| `timestamptz` | moment în timp, cu fus orar, **obligatoriu** pentru măsurători | `masurat_la` |
| `boolean` | adevărat / fals | `activ` |

`numeric(8,2)` înseamnă cel mult 8 cifre, dintre care 2 după virgulă, deci până la 999999,99.

**`numeric` și nu `float`.** `float` (`double precision`) este o valoare aproximativă, în baza 2: 0,1 + 0,2 nu dă exact 0,3. Pentru o temperatură de 36,6 °C vrem să regăsim exact 36,6 și să comparăm exact cu pragul de 37,5.

**`timestamptz` și nu `timestamp`.** `timestamptz` este un **moment absolut**: serverul îl păstrează în UTC și îl afișează în fusul orar al sesiunii. `timestamp` este doar o oră „de pe ceas”, fără fus orar.

### În proiect

Schema logică ([docs/schema-logica.md](schema-logica.md)) folosește `numeric(8,2)` pentru valori și praguri, și `timestamptz` pentru `masurat_la`, `inregistrat_la`, `generata_la`. Exemplu pentru tabelul `masuratori`:

| Coloană | Tip | NULL | Chei și reguli |
|----|----|----|----|
| id | bigint identity | nu | PK (bigint: milioane de rânduri) |
| pacient_id | integer | nu | FK → pacienti; pacientul **de la momentul măsurării** |
| dispozitiv_id | integer | nu | FK → dispozitive |
| parametru_id | integer | nu | FK → parametri |
| valoare | numeric(8,2) | nu | |
| masurat_la | timestamptz | nu | CHECK nu mai târziu de `inregistrat_la` + 5 minute |
| inregistrat_la | timestamptz | nu | implicit `now()` |

### Rezultat

Poți verifica ambele alegeri direct în PostgreSQL (în DBeaver sau psql):

```sql
SELECT 0.1::float8 + 0.2::float8 = 0.3     AS cu_float,
       0.1::numeric + 0.2::numeric = 0.3   AS cu_numeric,
       0.1::float8 + 0.2::float8           AS suma_float;
```

```
 cu_float | cu_numeric |     suma_float
----------+------------+---------------------
 f        | t          | 0.30000000000000004
```

În noaptea de 31 octombrie 2027, România trece la ora de iarnă, iar ora 03:30 apare de două ori. Cu `timestamptz`, cele două momente rămân diferite, la o oră distanță:

```sql
SELECT TIMESTAMPTZ '2027-10-31 03:30:00+03' AS prima,
       TIMESTAMPTZ '2027-10-31 03:30:00+02' AS a_doua,
       TIMESTAMPTZ '2027-10-31 03:30:00+02' - TIMESTAMPTZ '2027-10-31 03:30:00+03' AS diferenta;
```

```
         prima          |         a_doua         | diferenta
------------------------+------------------------+-----------
 2027-10-31 03:30:00+03 | 2027-10-31 03:30:00+02 | 01:00:00
```

Cu `timestamp`, ambele ar fi `2027-10-31 03:30:00`, iar ordinea lor s-ar pierde.

## 3.7 Testează

```powershell
git switch --detach etapa-03
powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1
```

Testul nou, [tests/general/03_schema_logica.sql](../tests/general/03_schema_logica.sql), verifică trei lucruri în `docs/schema-logica.md`:
- documentul descrie cel puțin 8 tabele (câte un titlu `## nume_tabel`);
- sunt marcate cheile primare (`PK`) și străine (`FK`);
- sunt folosite tipurile `timestamptz` și `numeric`.

```
  [OK]   tests/general/03_schema_logica.sql
TOATE TESTELE AU TRECUT.
```

## 3.8 Lucrează singur

> [!TIP]
> **Temă pe proiectul propriu**
>
> - Pornind de la diagrama din lucrarea 2, scrie `docs/schema-logica.md`. Pentru fiecare tabel notează coloanele, tipul de date, dacă acceptă `NULL`, cheia primară, cheile străine și regulile `CHECK`.
> - Identifică în varianta proprie cel puțin o situație asemănătoare cu tensiunea arterială (valoare compusă) sau cu `pacient_id` (fapt istoric) și explică decizia luată.

> [!IMPORTANT]
> **Livrabil**
>
> `docs/schema-logica.md`. Dacă diagrama E-A s-a modificat, actualizeaz-o și pe ea.

Soluția model pentru extensia E3: [solutii/E3/03-normalizare-schema-logica.md](../solutii/E3/03-normalizare-schema-logica.md).

Următoarea etapă: pornind de la `etapa-03`, scrie `sql/01_schema.sql` cu `CREATE TABLE` pentru toate cele opt tabele și cu toate constrângerile din schema logică. Verifică apoi cu testele din `etapa-04`.

## 3.9 Întrebări de verificare

1. Dă un exemplu de anomalie de actualizare în tabelul plat.
2. De ce tensiunea arterială se stochează ca doi parametri și nu ca text „135/85”?
3. De ce folosim `timestamptz` și nu `timestamp` pentru momentul măsurării?
4. (Întrebarea din secțiunea 3.4) Tabelul `masuratori` conține `pacient_id`, deși pacientul se poate afla prin dispozitiv. Este o încălcare a 3NF?

<details>
<summary>Răspunsuri</summary>

**1.** E-mailul medicului Popescu Andrei apare pe fiecare rând al fiecărui pacient al lui, adică pe mii de rânduri. Dacă medicul își schimbă adresa, trebuie modificate toate aceste rânduri. Dacă se omite unul (de exemplu, un `UPDATE` cu o condiție greșită), același medic apare cu două e-mailuri diferite, iar datele devin contradictorii. Același lucru se întâmplă cu pragurile unui parametru: o modificare a pragului de puls trebuie făcută pe toate rândurile cu puls.

**2.** „135/85” nu este o valoare atomică, deci încalcă prima formă normală. Conține două mărimi, fiecare cu intervalul ei normal: sistolica 90–140, diastolica 60–90. Ca text, nu se pot calcula media sau maximul, nu se pot compara valorile cu pragurile și nu se poate valida domeniul fizic. Orice interogare ar trebui să despartă textul. Ca doi parametri (BP_SYS, BP_DIA), fiecare valoare este un număr cu propriile praguri și alarme, iar afișarea „135/85” se obține la nevoie, cu un self-join (lucrarea 8).

**3.** `timestamptz` reprezintă un **moment absolut în timp**: serverul îl stochează în UTC și îl afișează în fusul orar al sesiunii. `timestamp` stochează doar o dată și o oră „de pe ceas”, fără să știe în ce fus orar. Consecințele folosirii lui `timestamp`:
- la trecerea la ora de iarnă, ora 03:30 apare de două ori, iar cele două măsurători nu mai pot fi ordonate corect;
- un dispozitiv sau un utilizator din alt fus orar ar interpreta greșit orele;
- calculele de durată pot fi greșite cu o oră.

Cu `timestamptz`, toate aceste situații sunt tratate corect de baza de date.

**4.** Nu. `dispozitive.pacient_id` arată cui aparține dispozitivul **acum**, iar `masuratori.pacient_id` arată al cui era la momentul măsurării. Când dispozitivul trece la alt pacient, măsurătorile vechi trebuie să rămână ale primului pacient. Valoarea nu depinde de dispozitiv, ci de măsurătoare, deci nu există o dependență tranzitivă.

</details>

## 3.10 Ce s-a schimbat

```powershell
git diff --stat etapa-02 etapa-03
```

Etapa adaugă:
- documentul `docs/schema-logica.md`;
- testul `tests/general/03_schema_logica.sql`;
- lecția de față și soluția E.3.

Schema logică este „rețeta” după care scriem în lucrarea 4 primul script SQL, `sql/01_schema.sql`.
