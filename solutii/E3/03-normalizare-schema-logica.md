## E.3 Lucrarea 3 – Schema logică

### docs/schema-logica.md (extras pentru extensia E3)

| Tabel | Coloană | Tip | NULL | Chei și reguli |
|----|----|----|----|----|
| medicamente | id | integer identity | nu | PK |
|  | denumire, substanta | varchar(80) | nu | UNIQUE (denumire, concentratie, unitate) |
|  | concentratie | numeric(8,2) | nu | CHECK > 0 |
|  | unitate | varchar(10) | nu | CHECK IN (mg, mcg, g, ml, UI) |
|  | forma | varchar(20) | nu | CHECK IN (comprimat, capsula, sirop, injectabil, plic) |
| tratamente | id | integer identity | nu | PK |
|  | pacient_id | integer | nu | FK → pacienti, ON DELETE CASCADE |
|  | medicament_id | integer | nu | FK → medicamente |
|  | medic_id | integer | nu | FK → medici (medicul care a prescris) |
|  | doza | numeric(6,2) | nu | CHECK > 0 și ≤ 10 unități |
|  | interval_ore | smallint | nu | CHECK între 1 și 168 (o săptămână) |
|  | data_start | date | nu |  |
|  | data_sfarsit | date | da | NULL = în curs; CHECK ≥ data_start |
| administrari | id | bigint identity | nu | PK |
|  | tratament_id | integer | nu | FK → tratamente, ON DELETE CASCADE |
|  | administrat_la | timestamptz | nu | UNIQUE (tratament_id, administrat_la) |
|  | doza | numeric(6,2) | nu | CHECK > 0 |
|  | status | varchar(10) | nu | implicit LUAT; CHECK IN (LUAT, OMIS, REFUZAT) |

### Valoare compusă și fapt istoric

- **Valoare compusă.** O prescripție se scrie de obicei „Concor 5 mg, 1 comprimat la 24 de ore”. Ca text, n-am putea calcula numărul de administrări planificate și n-am putea verifica doza. Am despărțit-o în valori atomice:
  - concentrația și unitatea stau în `medicamente`, pentru că sunt proprietăți ale medicamentului;
  - doza (numărul de unități) și intervalul în ore stau în `tratamente`, pentru că sunt proprietăți ale prescripției.

  Dacă am fi pus concentrația în `tratamente`, ea ar fi depins de medicament, nu de cheia tratamentului. Ar fi fost o dependență tranzitivă, adică o încălcare a 3NF.

- **Fapt istoric (1).** `tratamente.medic_id` este medicul care a **prescris** tratamentul, nu medicul curant actual (`pacienti.medic_id`). Dacă pacientul trece la alt medic, prescripția trebuie să arate în continuare cine a făcut-o. Ca și `masuratori.pacient_id`, coloana nu este redundantă.

- **Fapt istoric (2).** `administrari.doza` pare să repete doza din tratament. Ea este însă doza efectiv administrată la acel moment. Dacă medicul modifică doza tratamentului, administrările trecute trebuie să păstreze doza de atunci.
