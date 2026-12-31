# Reproducerea celor cinci rapoarte

[Quiet Dashboard Lab](../README_RO.md) · [English](README.md)

Cele patru teste au avut loc pe 31 decembrie 2026. Cele două observații ale testului 3 au aceeași oră de început. A doua include și perioada de revenire.

| Probă | Interval UTC | Evenimente¹ | Semnale¹ | Sigma¹ | Lipsă |
| --- | --- | ---: | ---: | ---: | ---: |
| [1](test-1-control/report.md) | 02:01:27–02:01:37 | 15 / 15 | 1 / 1 | 0 / 0 | 0 |
| [2](test-2-socket-filter/report.md) | 02:07:21–02:07:31 | 16 / 16 | 1 / 1 | 1 / 1 | 0 |
| [3a](test-3-during-outage/report.md) | 02:19:35–02:21:36 | 47 / 11 | 12 / 0 | 1 / 0 | 36 |
| [3b](test-3-after-recovery/report.md) | 02:19:35–02:21:49 | 63 / 63 | 14 / 14 | 1 / 1 | 0 |
| [4](test-4-tcpdump/report.md) | 02:45:15–02:45:30 | 20 / 20 | 2 / 2 | 2 / 2 | 0 |

¹ În fiecare pereche, prima valoare aparține senzorului și a doua colectorului. Evenimentele lipsă se identifică prin compararea identificatorilor de audit. Un singur eveniment poate ocupa mai multe linii.

## Verificare offline

Rulează comenzile cu Python 3 din directorul principal al proiectului. Fiecare comandă afișează un raport fără a modifica datele. Linkurile din tabel deschid rapoartele salvate.

```bash
python3 analyse.py report sample-evidence/test-1-control 1798682487 1798682497
python3 analyse.py report sample-evidence/test-2-socket-filter 1798682841 1798682851
python3 analyse.py report sample-evidence/test-3-during-outage 1798683575 1798683696
python3 analyse.py report sample-evidence/test-3-after-recovery 1798683575 1798683709
python3 analyse.py report sample-evidence/test-4-tcpdump 1798685115 1798685130
```

Ultimele două argumente sunt începutul și sfârșitul intervalului în secunde Unix. Fișierele conțin deja datele din intervalul ales. Dacă schimbi intervalul, pregătește întâi fișierele corespunzătoare. Comanda de raportare nu le filtrează.

## Urmărește evenimentul 552

Compară [jurnalul senzorului](test-3-during-outage/source.log), [copia colectorului în timpul întreruperii](test-3-during-outage/collector.log) și [jurnalul de sosiri după revenire](test-3-after-recovery/arrival.log). Caută `:552)` în fiecare fișier. Identificatorul aparține acestei rulări.

| Eveniment | Senzor, UTC | Sosire, UTC | Întârziere |
| --- | --- | --- | --- |
| 552 · atașarea filtrului | 02:20:36.312 | 02:21:39.525 | 63,213 s |
| 535 · întârzierea maximă | 02:19:36.069 | 02:21:39.525 | 123,456 s |

Tabelul afișează timpii rotunjiți la milisecunde. Raportul rotunjește întârzierile la secunde întregi. [Verificarea manuală](test-3-during-outage/status.txt) măsoară timpul scurs de la ultimul semnal primit până la momentul verificării. Raportul măsoară pauza din interiorul intervalului analizat.

## Fișiere

- `source.log` și `collector.log` conțin cele două copii ale înregistrărilor de audit.
- `arrival.log` adaugă ora primirii la colector.
- `sigma-source.json` și `sigma-collector.json` conțin rezultatele salvate ale regulii. Python le citește fără să ruleze din nou Zircolite.
- `report.md` conține comparația. În datele incluse am înlocuit adresa internă a laboratorului cu `LAB-IP`. Utilizatorul `analyst` este un cont de laborator.
