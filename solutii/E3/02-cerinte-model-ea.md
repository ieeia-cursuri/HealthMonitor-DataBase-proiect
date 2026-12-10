## E.2 Lucrarea 2 – Cerințe și modelul E-A

### docs/cerinte.md (extras pentru extensia E3)

```markdown
## Varianta: profil A (cardiac) + extensia E3 (tratamente)
Parametri masurati: HR (puls), BP_SYS / BP_DIA (tensiune), SPO2, TEMP.

Cerinte pentru extensia E3:
- R1. Clinica pastreaza un nomenclator de medicamente: denumire comerciala,
  substanta activa, concentratie, unitate de masura si forma (comprimat, sirop ...).
- R2. Un medic prescrie unui pacient un tratament: medicamentul, doza (numarul de
  unitati per administrare), intervalul dintre administrari (in ore), data de
  inceput si, optional, data de sfarsit.
- R3. Un pacient poate avea simultan mai multe tratamente; acelasi medicament poate
  fi prescris mai multor pacienti.
- R4. Pentru fiecare administrare planificata se inregistreaza momentul si starea:
  luata, omisa sau refuzata.
- R5. Medicul vrea sa vada aderenta la tratament (procentul de administrari luate)
  si efectul tratamentului asupra parametrilor (valorile inainte si dupa).
```

### Entități și relații

Extensia adaugă trei entități: **MEDICAMENT**, **TRATAMENT** și **ADMINISTRARE**. Diagrama E-A a variantei este diagrama din lucrarea 2, la care se adaugă:

```
MEDIC 1 ────────< 0..* TRATAMENT 0..* >──────── 1 MEDICAMENT
                       │ 0..*
                       │
                       1
                    PACIENT

TRATAMENT 1 ────────< 0..* ADMINISTRARE
```

| Relație | Cardinalitate | Justificare |
|----|----|----|
| PACIENT – TRATAMENT | 1 : 0..* | un pacient poate avea niciunul sau mai multe tratamente; un tratament este al unui singur pacient |
| MEDICAMENT – TRATAMENT | 1 : 0..* | un medicament din nomenclator poate să nu fie prescris niciodată sau poate fi prescris de multe ori; un tratament folosește exact un medicament |
| PACIENT – MEDICAMENT (prin TRATAMENT) | N : M | un pacient ia mai multe medicamente, iar un medicament este luat de mai mulți pacienți; TRATAMENT este entitatea asociativă, cu atribute proprii (doză, interval, perioadă) |
| MEDIC – TRATAMENT | 1 : 0..* | tratamentul este prescris de un singur medic; un medic poate prescrie oricâte tratamente (sau niciunul) |
| TRATAMENT – ADMINISTRARE | 1 : 0..* | un tratament abia început nu are încă administrări; o administrare aparține unui singur tratament |
