# Schema logică HealthMonitor DB (profilul cardiac)

Schema rezultă din diagrama E-A ([model-ea.png](model-ea.png)), adusă în forma normală 3 (3NF).
Convenții: tabele la plural, `snake_case`, fără diacritice; cheia primară `id`; cheia străină `<entitate>_id`; constrângerile au nume explicite `pk_`, `uk_`, `fk_`, `ck_` + tabel + coloană.

## medici

| Coloană | Tip | NULL | Chei și reguli |
|----|----|----|----|
| id | integer identity | nu | PK |
| nume, prenume | varchar(50) | nu | |
| specialitate | varchar(60) | nu | |
| email | varchar(100) | nu | UNIQUE; CHECK formă de adresă (`%_@_%._%`) |
| telefon | varchar(15) | da | |
| creat_la | timestamptz | nu | implicit `now()` |

## pacienti

| Coloană | Tip | NULL | Chei și reguli |
|----|----|----|----|
| id | integer identity | nu | PK |
| cnp | char(13) | nu | UNIQUE; CHECK 13 cifre, prima între 1 și 8 |
| nume, prenume | varchar(50) | nu | |
| data_nasterii | date | nu | CHECK după 1900-01-01 |
| sex | char(1) | nu | CHECK IN ('M', 'F') |
| telefon | varchar(15) | da | |
| adresa | varchar(200) | da | |
| medic_id | integer | nu | FK → medici (medicul curant); ștergerea medicului este refuzată |
| creat_la | timestamptz | nu | implicit `now()` |

## parametri

| Coloană | Tip | NULL | Chei și reguli |
|----|----|----|----|
| id | integer identity | nu | PK |
| cod | varchar(10) | nu | UNIQUE (HR, BP_SYS, BP_DIA, SPO2, TEMP) |
| denumire | varchar(60) | nu | |
| unitate | varchar(15) | nu | |
| val_min_fizic, val_max_fizic | numeric(8,2) | nu | domeniul fizic; CHECK min < max |
| prag_min, prag_max | numeric(8,2) | nu | intervalul normal; CHECK val_min_fizic ≤ prag_min < prag_max ≤ val_max_fizic |

## dispozitive

| Coloană | Tip | NULL | Chei și reguli |
|----|----|----|----|
| id | integer identity | nu | PK |
| serie | varchar(20) | nu | UNIQUE |
| model | varchar(50) | nu | |
| producator | varchar(50) | da | |
| data_instalare | date | da | |
| pacient_id | integer | **da** | FK → pacienti; NULL = în stoc; la ștergerea pacientului devine NULL |
| activ | boolean | nu | implicit `true` |

## dispozitiv_parametri (tabel de legătură N : M)

| Coloană | Tip | NULL | Chei și reguli |
|----|----|----|----|
| dispozitiv_id | integer | nu | PK (împreună cu parametru_id); FK → dispozitive, ștergere în cascadă |
| parametru_id | integer | nu | PK (împreună cu dispozitiv_id); FK → parametri |

## masuratori

| Coloană | Tip | NULL | Chei și reguli |
|----|----|----|----|
| id | bigint identity | nu | PK (bigint: milioane de rânduri) |
| pacient_id | integer | nu | FK → pacienti, ștergere în cascadă; pacientul **de la momentul măsurării** |
| dispozitiv_id | integer | nu | FK → dispozitive |
| parametru_id | integer | nu | FK → parametri |
| valoare | numeric(8,2) | nu | (domeniul fizic se verifică în lucrarea 12) |
| masurat_la | timestamptz | nu | CHECK nu mai târziu de `inregistrat_la` + 5 minute |
| inregistrat_la | timestamptz | nu | implicit `now()` |

## alarme

| Coloană | Tip | NULL | Chei și reguli |
|----|----|----|----|
| id | bigint identity | nu | PK |
| masuratoare_id | bigint | nu | UNIQUE (1 : 0..1); FK → masuratori, ștergere în cascadă |
| tip | varchar(12) | nu | CHECK IN ('SUB_PRAG', 'PESTE_PRAG') |
| generata_la | timestamptz | nu | implicit `now()` |
| confirmata_de | integer | da | FK → medici |
| confirmata_la | timestamptz | da | CHECK: `confirmata_de` și `confirmata_la` sunt ambele NULL sau ambele completate |

## consultatii

| Coloană | Tip | NULL | Chei și reguli |
|----|----|----|----|
| id | integer identity | nu | PK |
| pacient_id | integer | nu | FK → pacienti, ștergere în cascadă |
| medic_id | integer | nu | FK → medici |
| data_consultatie | timestamptz | nu | implicit `now()` |
| diagnostic | varchar(200) | da | |
| observatii | text | da | |

## Decizii

- **Tensiunea arterială** se păstrează ca doi parametri (BP_SYS, BP_DIA), nu ca text „135/85” (1NF). Afișarea „135/85” se obține cu un self-join (lucrarea 8).
- **`masuratori.pacient_id`** nu este redundant: `dispozitive.pacient_id` arată cui aparține dispozitivul *acum*, iar `masuratori.pacient_id` arată al cui era la momentul măsurării (fapt istoric). Nu încalcă 3NF.
- **Valorile măsurate** sunt `numeric(8,2)`, nu `float`: comparațiile cu pragurile trebuie să fie exacte.
- **Momentele** sunt `timestamptz`: un moment absolut, corect și la trecerea la ora de iarnă.
