# Cerințele sistemului HealthMonitor DB

Varianta: **profilul A (cardiac)**, exemplul din lecții, fără extensie.
Parametri măsurați: HR (puls), BP_SYS și BP_DIA (tensiunea arterială sistolică și diastolică), SPO2 (saturația de oxigen), TEMP (temperatura corporală).

## Cerințe funcționale

1. Clinica are medici; fiecare medic are o specialitate și un e-mail unic.
2. Fiecare pacient are un medic curant. Pacientul este identificat unic prin CNP.
3. Clinica deține dispozitive de monitorizare, identificate prin serie. Un dispozitiv poate fi în stoc (neasignat) sau asignat unui singur pacient; un pacient poate avea mai multe dispozitive.
4. Un dispozitiv măsoară unul sau mai mulți parametri; același tip de parametru poate fi măsurat de mai multe modele de dispozitive.
5. Pentru fiecare parametru se cunosc unitatea de măsură, domeniul fizic posibil (în afara lui valoarea e o eroare de senzor) și intervalul normal.
6. Fiecare măsurătoare reține pacientul, dispozitivul, parametrul, valoarea și momentul măsurării.
7. O măsurătoare în afara intervalului normal generează o alarmă, pe care medicul o confirmă.
8. Medicul consemnează consultațiile: data, diagnosticul, observații.
9. Sistemul trebuie să răspundă rapid la: ultima valoare a fiecărui parametru, statistici zilnice, alarme neconfirmate, evoluția în timp a unui parametru.

## Entități

MEDIC, PACIENT, DISPOZITIV, PARAMETRU, MĂSURĂTOARE, ALARMĂ, CONSULTAȚIE.

## Relații și cardinalități

| Relație | Cardinalitate | Justificare |
|----|----|----|
| Medic – Pacient | 1 : N | un medic are mai mulți pacienți; un pacient are exact un medic curant (cerința 2) |
| Pacient – Dispozitiv | 0..1 : N | un dispozitiv aparține cel mult unui pacient, poate fi în stoc (cerința 3) |
| Dispozitiv – Parametru | N : M | un dispozitiv măsoară mai mulți parametri, un parametru e măsurat de mai multe dispozitive (cerința 4) |
| Pacient – Măsurătoare | 1 : N | fiecare măsurătoare aparține unui pacient (cerința 6) |
| Dispozitiv – Măsurătoare | 1 : N | fiecare măsurătoare provine de la un dispozitiv (cerința 6) |
| Parametru – Măsurătoare | 1 : N | fiecare măsurătoare este a unui parametru (cerința 6) |
| Măsurătoare – Alarmă | 1 : 0..1 | o măsurătoare generează cel mult o alarmă (cerința 7) |
| Medic – Alarmă | 0..1 : N | alarma este confirmată (sau nu încă) de un medic (cerința 7) |
| Pacient / Medic – Consultație | 1 : N | o consultație are un pacient și un medic (cerința 8) |

Diagrama: [model-ea.png](model-ea.png) (sursa editabilă: [model-ea.dbml](model-ea.dbml), pentru dbdiagram.io).
