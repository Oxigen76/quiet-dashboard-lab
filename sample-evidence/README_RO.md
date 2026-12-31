# Reproducerea celor cinci rapoarte

[Quiet Dashboard Lab](../README_RO.md) · [English](README.md)

Cele patru teste au avut loc pe 31 decembrie 2026. Cele două observații ale testului 3 au aceeași oră de început. A doua include și perioada de revenire.

## Evenimente de audit

Fiecare pereche arată mai întâi rezultatul senzorului, apoi pe cel al colectorului. Am comparat identificatorii pentru a număra evenimentele lipsă. Un eveniment poate ocupa mai multe linii în jurnal.

| Probă | Evenimente | Lipsă |
| --- | ---: | ---: |
| [1](test-1-control/report.md) | 15 / 15 | 0 |
| [2](test-2-socket-filter/report.md) | 16 / 16 | 0 |
| [3a](test-3-during-outage/report.md) | **47 / 11** | **36** |
| [3b](test-3-after-recovery/report.md) | 63 / 63 | 0 |
| [4](test-4-tcpdump/report.md) | 20 / 20 | 0 |

## Semnale periodice și potriviri Sigma

În intervalul **3a**, la colector nu a ajuns niciunul dintre cele 12 semnale periodice. Evenimentul detectat de regula Sigma pe senzor a apărut la colector abia după revenirea conexiunii, în **3b**.

| Probă | Semnale | Sigma |
| --- | ---: | ---: |
| [1](test-1-control/report.md) | 1 / 1 | 0 / 0 |
| [2](test-2-socket-filter/report.md) | 1 / 1 | 1 / 1 |
| [3a](test-3-during-outage/report.md) | **12 / 0** | **1 / 0** |
| [3b](test-3-after-recovery/report.md) | 14 / 14 | 1 / 1 |
| [4](test-4-tcpdump/report.md) | 2 / 2 | 2 / 2 |

## Intervalele testelor în UTC

| Probă | Început | Sfârșit |
| --- | ---: | ---: |
| [1](test-1-control/report.md) | 02:01:27 | 02:01:37 |
| [2](test-2-socket-filter/report.md) | 02:07:21 | 02:07:31 |
| [3a](test-3-during-outage/report.md) | 02:19:35 | 02:21:36 |
| [3b](test-3-after-recovery/report.md) | 02:19:35 | 02:21:49 |
| [4](test-4-tcpdump/report.md) | 02:45:15 | 02:45:30 |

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

Ambele evenimente au ajuns la colector la **02:21:39,525 UTC**. Evenimentul **552** marchează atașarea filtrului. Evenimentul **535** a avut cea mai mare întârziere.

| ID | Senzor | Întârziere |
| --- | ---: | ---: |
| 552 | 02:20:36,312 | 63,213 s |
| 535 | 02:19:36,069 | 123,456 s |

Orele de la senzor sunt în UTC, rotunjite la milisecunde. Raportul rotunjește întârzierile la secunde întregi. [Verificarea manuală](test-3-during-outage/status.txt) măsoară timpul scurs de la ultimul semnal primit până la momentul verificării. Raportul măsoară pauza din interiorul intervalului analizat.

## Fișiere

- `source.log` și `collector.log` conțin cele două copii ale înregistrărilor de audit.
- `arrival.log` adaugă ora primirii la colector.
- `sigma-source.json` și `sigma-collector.json` conțin rezultatele salvate ale regulii. Python le citește fără să ruleze din nou Zircolite.
- `report.md` conține comparația. În datele incluse am înlocuit adresa internă a laboratorului cu `LAB-IP`. Utilizatorul `analyst` este un cont de laborator.
