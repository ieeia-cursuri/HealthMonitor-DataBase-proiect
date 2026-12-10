# Lucrarea 2 – Analiza cerințelor și modelul entitate-asociere

## 2.1 Obiectivul etapei

Înainte de orice comandă SQL, stabilești **ce** trebuie să păstreze baza de date. Formulezi cerințele sistemului. Din ele identifici entitățile, atributele și relațiile, cu cardinalitățile lor. La final desenezi diagrama **entitate-asociere** (E-A) a proiectului.

## 2.2 Ce trebuie să știi dinainte

- Scenariul proiectului și variantele: [Introducere](00-introducere.md), secțiunile 0.3 și 0.7.
- Mediul de lucru funcțional (Docker, DBeaver, Git): [Lucrarea 1](01-mediul-de-lucru.md). În această lucrare nu rulezi încă SQL.

## 2.3 Cerințele sistemului

### Teorie

O **cerință funcțională** este o propoziție care spune ce informații păstrează sistemul sau la ce întrebare trebuie să răspundă. Exemple: „fiecare pacient are un medic curant”, „vrem ultima valoare a pulsului”. Cerințele se scriu în limbajul clinicii, nu în SQL. Ele sunt contractul dintre cel care cere sistemul și cel care îl construiește. O cerință bună este scurtă, verificabilă și se referă la un singur lucru.

Proiectarea începe **înainte** de orice comandă SQL. O greșeală de model descoperită după ce baza are date costă mult mai mult decât una descoperită pe hârtie.

### În proiect

Cerințele exemplului cardiac sunt în [docs/cerinte.md](cerinte.md):

1. Clinica are medici; fiecare medic are o specialitate și un e-mail unic.
2. Fiecare pacient are un medic curant. Pacientul este identificat unic prin CNP.
3. Clinica deține dispozitive de monitorizare, identificate prin serie. Un dispozitiv poate fi în stoc (neasignat) sau asignat unui singur pacient; un pacient poate avea mai multe dispozitive.
4. Un dispozitiv măsoară unul sau mai mulți parametri; același tip de parametru poate fi măsurat de mai multe modele de dispozitive.
5. Pentru fiecare parametru se cunosc unitatea de măsură, domeniul fizic posibil (în afara lui valoarea e o eroare de senzor) și intervalul normal.
6. Fiecare măsurătoare reține pacientul, dispozitivul, parametrul, valoarea și momentul măsurării.
7. O măsurătoare în afara intervalului normal generează o alarmă, pe care medicul o confirmă.
8. Medicul consemnează consultațiile: data, diagnosticul, observații.
9. Sistemul trebuie să răspundă rapid la: ultima valoare a fiecărui parametru, statistici zilnice, alarme neconfirmate, evoluția în timp a unui parametru.

### Rezultat

Fiecare cerință va avea, mai târziu, o urmă în baza de date:
- cerințele 1–6 devin tabele și coloane (lucrările 3–4);
- „e-mail unic” și „identificat unic prin CNP” devin constrângeri `UNIQUE` (lucrarea 4);
- cerința 7 devine un trigger (lucrarea 12);
- cerința 9 devine view-uri și indexuri (lucrările 10 și 13).

## 2.4 Entități și atribute

### Teorie

O **entitate** este un lucru despre care păstrăm informații și ale cărui exemplare le putem deosebi între ele: un medic, un pacient, un dispozitiv. Un **atribut** este o proprietate a entității: numele medicului, seria dispozitivului. Un atribut (sau un grup de atribute) care deosebește exemplarele între ele se numește **cheie** (*key*): CNP-ul pentru pacient, seria pentru dispozitiv.

Regula practică: **substantivele** importante din cerințe devin entități sau atribute, iar **verbele** devin relații.

### În proiect

Din cerințe rezultă șapte entități:

| Entitate | Atribute principale | Cheie naturală |
|----|----|----|
| MEDIC | nume, prenume, specialitate, e-mail, telefon | e-mail |
| PACIENT | CNP, nume, prenume, data nașterii, sex, telefon, adresă | CNP |
| DISPOZITIV | serie, model, producător, data instalării, activ | serie |
| PARAMETRU | cod, denumire, unitate, domeniul fizic (min, max), intervalul normal (min, max) | cod |
| MĂSURĂTOARE | valoare, momentul măsurării | – |
| ALARMĂ | tipul (sub prag / peste prag), momentul generării, cine și când a confirmat | – |
| CONSULTAȚIE | data, diagnostic, observații | – |

### Rezultat

Fiecare entitate va deveni un tabel. Pe lângă cheia naturală, fiecare tabel primește o cheie artificială, numerică, `id` (lucrarea 4). MĂSURĂTOARE, ALARMĂ și CONSULTAȚIE nu au o cheie naturală, deci au nevoie de `id`.

## 2.5 Relații și cardinalități

### Teorie

O **relație** (asociere) leagă două entități: „medicul *are* pacienți”, „dispozitivul *măsoară* parametri”. Pentru fiecare relație se stabilește **cardinalitatea**: câte exemplare dintr-o parte corespund unui exemplar din cealaltă.

- **1 : N** (unu la mulți): un medic are mai mulți pacienți, un pacient are un singur medic curant.
- **1 : 1** sau **1 : 0..1**: o măsurătoare generează cel mult o alarmă.
- **N : M** (mulți la mulți): un dispozitiv măsoară mai mulți parametri, iar un parametru este măsurat de mai multe dispozitive.

Notația `0..1` spune că partenerul este **opțional**: poate lipsi. Notația `1` spune că partenerul este **obligatoriu**.

### În proiect

| Relație | Cardinalitate | Cum se citește |
|----|----|----|
| Medic – Pacient | 1 : N | un medic are mai mulți pacienți; un pacient are exact un medic curant |
| Pacient – Dispozitiv | 0..1 : N | un dispozitiv aparține cel mult unui pacient (poate fi în stoc) |
| Dispozitiv – Parametru | N : M | un dispozitiv măsoară mai mulți parametri, un parametru e măsurat de mai multe dispozitive |
| Pacient – Măsurătoare | 1 : N | fiecare măsurătoare aparține unui pacient |
| Dispozitiv – Măsurătoare | 1 : N | fiecare măsurătoare provine de la un dispozitiv |
| Parametru – Măsurătoare | 1 : N | fiecare măsurătoare este a unui parametru |
| Măsurătoare – Alarmă | 1 : 0..1 | o măsurătoare generează cel mult o alarmă |
| Medic – Alarmă | 0..1 : N | alarma este confirmată (sau nu încă) de un medic |
| Pacient / Medic – Consultație | 1 : N | o consultație are un pacient și un medic |

### Rezultat

Cardinalitățile decid unde ajung cheile străine. Partea „N” a unei relații 1 : N primește cheia străină: `pacienti.medic_id`, `masuratori.pacient_id`. Partea opțională (`0..1`) devine o cheie străină care acceptă `NULL`: `dispozitive.pacient_id` este `NULL` pentru un dispozitiv din stoc.

## 2.6 Relația N : M și tabelul de legătură

### Teorie

O relație **N : M** nu se poate implementa direct între două tabele. Într-o coloană a unui rând nu încap mai multe valori. Relația devine un **tabel de legătură** care conține cheile ambelor entități. Perechea de chei este cheia primară a tabelului de legătură, ca aceeași asociere să nu apară de două ori. Tabelul poate avea și atribute proprii ale asocierii, de exemplu frecvența de măsurare.

### În proiect

Relația Dispozitiv – Parametru devine tabelul `dispozitiv_parametri (dispozitiv_id, parametru_id)`. Brățara CardioBand măsoară HR, BP_SYS, BP_DIA și SPO2, deci are patru rânduri în tabelul de legătură. Plasturele ThermoPatch măsoară doar TEMP, deci are un rând.

### Rezultat

În diagrama de mai jos, `dispozitiv_parametri` apare ca un tabel cu două chei străine, ambele marcate PK. Între el și fiecare entitate este o relație 1 : N.

## 2.7 Diagrama entitate-asociere

### Teorie

**Diagrama E-A** desenează entitățile ca dreptunghiuri, cu atributele lor, și relațiile ca linii. Pe fiecare capăt al unei linii este scrisă cardinalitatea. Instrumente gratuite:
- **draw.io** (app.diagrams.net), pentru desen liber;
- **dbdiagram.io**, unde descrii tabelele în text (limbajul DBML) și diagrama se desenează singură;
- **DBeaver**, care generează diagrama dintr-o bază de date existentă (lucrarea 4).

### În proiect

Diagrama exemplului cardiac este [docs/model-ea.png](model-ea.png). Sursa ei editabilă este [docs/model-ea.dbml](model-ea.dbml): o poți importa pe dbdiagram.io și o poți modifica pentru varianta ta. Un fragment:

```
Table dispozitive {
  id integer [pk]
  serie varchar [unique]
  pacient_id integer [null, ref: > pacienti.id]  // 0..1 pacient: NULL = in stoc
  ...
}

// relatia N:M dispozitiv - parametru devine tabel de legatura
Table dispozitiv_parametri {
  dispozitiv_id integer [ref: > dispozitive.id]
  parametru_id integer [ref: > parametri.id]
  indexes { (dispozitiv_id, parametru_id) [pk] }
}
```

### Rezultat

![Modelul HealthMonitor DB pentru profilul cardiac](model-ea.png)

*Figura 2. Modelul HealthMonitor DB pentru profilul cardiac. PK = cheie primară, FK = cheie străină (italic), UK = valoare unică; 1 / N = cardinalitatea relației.*

## 2.8 Testează

```powershell
git switch --detach etapa-02
powershell -ExecutionPolicy Bypass -File tests/ruleaza.ps1
```

Testul nou, [tests/general/02_cerinte.sql](../tests/general/02_cerinte.sql), verifică trei lucruri:
- `docs/model-ea.png` există;
- `docs/cerinte.md` are cel puțin 8 cerințe numerotate (`1.` sau `- R1.`);
- `docs/cerinte.md` conține cardinalitățile.

Testul nu poate verifica dacă modelul este *corect*: asta se discută cu cadrul didactic.

```
Testele din tests/general/:
  [OK]   tests/general/00_server.sql
  [OK]   tests/general/01_mediul.sql
  [OK]   tests/general/02_cerinte.sql
TOATE TESTELE AU TRECUT.
```

## 2.9 Lucrează singur

> [!TIP]
> **Temă pe proiectul propriu**
>
> - Scrie în `docs/cerinte.md` lista de cerințe pentru **varianta proprie**: profilul de pacient și extensia. Extensia trebuie să adauge cel puțin două entități noi.
> - Desenează diagrama E-A (draw.io sau dbdiagram.io) și export-o ca `docs/model-ea.png`.
> - Pentru fiecare relație, notează cardinalitatea și o propoziție care o justifică.

> [!IMPORTANT]
> **Livrabil**
>
> `docs/cerinte.md` și `docs/model-ea.png`, discutate cu cadrul didactic înainte de lucrarea 3.

Soluția model pentru extensia E3 (tratamente): [solutii/E3/02-cerinte-model-ea.md](../solutii/E3/02-cerinte-model-ea.md).

Următoarea etapă: pornind de la `etapa-02`, transformă diagrama în schema logică (tabele, coloane, tipuri, chei), în forma normală 3. Compară apoi cu `etapa-03`.

## 2.10 Întrebări de verificare

1. De ce dispozitivul are o relație 0..1 cu pacientul și nu 1?
2. Cum se implementează o relație N : M?
3. Medicul care confirmă alarma trebuie să fie medicul curant al pacientului? Cum ai impune această regulă, dacă e necesară?

<details>
<summary>Răspunsuri</summary>

**1.** Un dispozitiv poate exista în clinică fără să fie asignat cuiva: este nou și stă în stoc, a fost returnat de un pacient sau este în reparație. Dacă relația ar fi 1, fiecare dispozitiv ar trebui să aibă obligatoriu un pacient, iar dispozitivele din stoc nu ar putea fi înregistrate. În tabel, relația 0..1 se traduce printr-o cheie străină care acceptă `NULL` (`dispozitive.pacient_id` fără `NOT NULL`).

**2.** Printr-un **tabel de legătură** care conține cheile primare ale ambelor entități, ca chei străine. Combinația lor este cheia primară a tabelului de legătură (sau, cel puțin, o constrângere `UNIQUE`), ca aceeași pereche să nu apară de două ori. La noi: `dispozitiv_parametri (dispozitiv_id, parametru_id)`. Tabelul de legătură poate avea și atribute proprii ale asocierii, de exemplu frecvența de măsurare a parametrului de către acel dispozitiv.

**3.** Depinde de cerințele clinicii. Dacă doar medicul curant are dreptul să confirme (varianta strictă), regula trebuie impusă. Dacă în lipsa lui poate confirma un medic de gardă, regula nu se aplică, dar se păstrează cine a confirmat (`confirmata_de`). Regula nu poate fi impusă cu o constrângere `CHECK` sau cu o cheie străină, pentru că implică trei tabele: `alarme` → `masuratori` → `pacienti.medic_id`. Variante:
- un **trigger** `BEFORE UPDATE` pe `alarme`, care compară `NEW.confirmata_de` cu medicul curant al pacientului și ridică o excepție dacă diferă;
- o procedură stocată prin care se face confirmarea (exercițiul `sp_confirma_alarma` din lucrarea 12).

Într-o aplicație web construită peste baza de date, aceeași regulă se verifică și pe server.

</details>

## 2.11 Ce s-a schimbat

```powershell
git diff --stat etapa-01 etapa-02
```

Etapa adaugă:
- documentele proiectului `docs/cerinte.md`, `docs/model-ea.png` și `docs/model-ea.dbml`;
- testul `tests/general/02_cerinte.sql`;
- lecția de față și soluția E.2.

Încă nu există niciun script SQL: baza de date este, deocamdată, doar pe hârtie.
