# Performanța interogărilor – măsurători și indexuri

Document de proiect (lucrarea 13), pentru exemplul cardiac. Justifică fiecare index din [sql/07_indexuri.sql](../sql/07_indexuri.sql).

## Datele

- Volumul: [sql/performanta/01_volum_mare.sql](../sql/performanta/01_volum_mare.sql), adică generatorul din lucrarea 6 cu 30 de zile și o valoare pe minut. Trigger-ul de alarmă a fost dezactivat pe durata inserării, iar alarmele au fost create la sfârșit.
- Rezultatul: **907 284** de măsurători (86 MB, din care 66 MB tabelul și 19 MB cheia primară) și **16 283** de alarme, în 35 de secunde.
- După generare s-a rulat `ANALYZE` pe `masuratori` și `alarme`.
- Mediul: PostgreSQL 18 în Docker, pe un laptop. Contează raportul dintre timpi, nu valorile absolute.

## Metoda

Planurile și timpii provin din [sql/performanta/02_planuri.sql](../sql/performanta/02_planuri.sql), cu `EXPLAIN (ANALYZE, COSTS OFF)`. Fiecare interogare a fost rulată de două ori și s-a păstrat a doua rulare, cu datele deja în memorie. Pașii au fost aceștia:

1. planurile fără indexuri;
2. crearea indexurilor candidate și `ANALYZE`;
3. planurile cu indexuri;
4. păstrarea indexurilor cu câștig semnificativ.

## Rezultate

| Interogare | Plan înainte | Timp înainte | Index | Plan după | Timp după |
|---|---|---|---|---|---|
| E. pulsul pacientului 3, ultimele 24 h (exemplul din lecție) | Parallel Seq Scan + Sort; 905 844 de rânduri eliminate de filtru | 35,4 ms | `ix_mas_pac_param_timp` | Bitmap Index Scan + Sort | 0,75 ms |
| I1. ultimele 20 de valori HR ale pacientului 1 (lucrarea 7, interogarea 5) | Parallel Seq Scan + Sort (top-N heapsort) | 41,7 ms | `ix_mas_pac_param_timp` | Index Scan, fără sortare, se oprește după 20 de rânduri | 0,18 ms |
| I2. statistici pe ultimele 24 h, pe pacient și parametru (lucrarea 9, interogarea 2) | Parallel Seq Scan; 877 065 de rânduri eliminate de filtru | 59,9 ms | `ix_mas_timp` | Bitmap Index Scan pe 30 219 rânduri | 32,2 ms |
| I3. pacienții cu cel puțin 3 alarme în 24 h (lucrarea 9, interogarea 6) | Seq Scan pe `alarme` (16 283 de rânduri) | 3,0 ms | (încercat) `alarme (generata_la)` | Bitmap Index Scan | 1,9 ms |

Planul lui I1, înainte:

```
 Limit (actual time=37.375..41.652 rows=20.00 loops=1)
   ->  Gather Merge (actual time=37.373..41.647 rows=20.00 loops=1)
         ->  Sort (actual time=33.762..33.764 rows=20.00 loops=3)
               Sort Key: masuratori.masurat_la DESC
               Sort Method: top-N heapsort  Memory: 27kB
               ->  Parallel Seq Scan on masuratori (actual time=0.087..30.524 rows=14401.33 loops=3)
                     Filter: ((pacient_id = 1) AND (parametru_id = (InitPlan 1).col1))
                     Rows Removed by Filter: 288027
 Execution Time: 41.693 ms
```

și după:

```
 Limit (actual time=0.138..0.153 rows=20.00 loops=1)
   ->  Index Scan using ix_mas_pac_param_timp on masuratori (actual time=0.137..0.150 rows=20.00 loops=1)
 Execution Time: 0.175 ms
```

## Concluzii

- **I1 și E**: indexul compus `(pacient_id, parametru_id, masurat_la DESC)` găsește direct rândurile pacientului și parametrului, deja ordonate descrescător după timp. La I1, serverul citește doar primele 20 de intrări din index: este de peste 200 de ori mai rapid. Este interogarea cea mai frecventă a aplicației (graficul unui parametru), deci indexul se păstrează.
- **I2**: câștigul este mai mic, aproape de 2 ori. Cele 30 219 valori ale ultimei zile trebuie citite oricum, iar cea mai mare parte din timp merge pe sortare și pe calculul medianei. Serverul nu mai parcurge însă tot tabelul, iar diferența crește odată cu istoricul. Indexul pe `masurat_la` (7 MB) se păstrează.
- **I3**: câștigul este neglijabil (de la 3,0 la 1,9 ms). Tabelul `alarme` este mic, iar indexul ar încetini fiecare alarmă nouă. **Nu** se păstrează.
- **Costul indexurilor**: `ix_mas_pac_param_timp` are 27 MB, `ix_mas_timp` are 7 MB. Tabelul are 66 MB. Fiecare `INSERT` în `masuratori` actualizează acum trei indexuri (cu cheia primară), nu unul singur.
