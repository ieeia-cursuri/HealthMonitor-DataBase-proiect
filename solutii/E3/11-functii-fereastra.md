## E.11 Lucrarea 11 – Funcții fereastră

Interogările lucrării sunt aceleași pentru toate variantele. Le găsești în [sql/interogari/11_ferestre.sql](../../sql/interogari/11_ferestre.sql). Profilul cardiac nu are nevoie de alt parametru principal: media mobilă se face tot pe puls (HR).

Diferența apare la rezultate. Generatorul E3 (soluția E.6) introduce un episod de criză la pacienta 2, iar interogarea 5 (*gaps and islands*, minim 3 valori anormale consecutive) îl găsește exact:

```
 pacient_id | cod |        inceput         |        sfarsit         | nr_valori
------------+-----+------------------------+------------------------+-----------
          2 | HR  | 2026-12-09 13:45:00+02 | 2026-12-09 15:30:00+02 |         8
(1 row)
```

Rezultatul este de la o rulare din 10.12.2026. Episodul începe cu aproximativ 26 de ore înainte de rularea generatorului.

Observații:
- Interogarea 5 găsește **doar** episodul introdus în generator. Anomaliile aleatoare de 2% apar izolat, foarte rar câte 3 la rând. Pe datele de referință, fără episod, interogarea nu întoarce nimic.
- Cele 8 valori acoperă 1 oră și 45 de minute (8 momente la 15 minute). Durata reală a episodului este de 2 ore, iar ultimul moment este socotit până la sfârșitul intervalului.
- Comparația din interogarea 1 (`row_number()` față de `DISTINCT ON`) nu întoarce niciun rând, deci cele două variante ale lui `v_ultima_masurare` sunt echivalente.
- La interogarea 6, toate dispozitivele au pauza de 15 minute: comportamentul ales în E.6 a fost episodul de criză, nu pana. Dacă s-ar fi ales „pana de 2 ore”, dispozitivul afectat ar avea `pauza_maxima` de 2 ore și 15 minute.
