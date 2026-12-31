# Quiet Dashboard Lab

[![en](https://img.shields.io/badge/lang-en-red.svg)](README.md)
[![ro](https://img.shields.io/badge/lang-ro-blue.svg)](README_RO.md)

Când un dashboard nu arată nicio alertă, nu s-a întâmplat nimic sau nu mai ajung logurile? Laboratorul testează întrebarea cu două mașini virtuale Linux de unică folosință, auditd, rsyslog și o regulă Sigma. L-am rulat pe 31 decembrie 2026.

> **Cum a fost făcut:** scripturile și regula au fost pregătite cu asistență AI. Testele le-am rulat și logurile le-am citit eu. Nu am folosit malware.

Articolul complet, în engleză: [Testing a Quiet Dashboard](https://dragosvictor.co.uk/telecom-security/quiet-dashboard-lab).

## Ce am găsit

| Test | Potriviri pe senzor | Potriviri la colector | Evenimente lipsă la colector |
| --- | --- | --- | --- |
| 1. Eveniment obișnuit | 0 | 0 | 0 |
| 2. Filtru inofensiv pe socket | 1 | 1 | 0 |
| 3. Același filtru, cu trimiterea logurilor oprită | 1 | **0** | **36** |
| 3. După restabilire | 1 | 1 | 0 |
| 4. `tcpdump` | 2 | 2 | 0 |

- **Colectorul nu vedea, ceea ce nu înseamnă că totul era în regulă.** Semnalul util a fost lipsa heartbeat-ului.
- **Ultimele înregistrări primite explicau cauza.** Una conține comanda care a oprit trimiterea logurilor.
- **După restabilire, raportul arăta aproape normal.** A rămas un indiciu: o întârziere de până la 123 de secunde între eveniment și sosire.
- **Regula se potrivește și la `tcpdump`.** Descrie un comportament, deci fiecare potrivire trebuie analizată.

## Verifică dovezile fără să rulezi laboratorul

[sample-evidence/](sample-evidence) conține înregistrările audit din testele 2, 3 și 4. Ai nevoie doar de Python 3:

```bash
python3 analyse.py report sample-evidence/test-3-during-outage 1798683575 1798683696
```

Cele două numere sunt începutul și sfârșitul testului: 02:19:35 și 02:21:36 UTC. Rezultatul trebuie să fie același cu [report.md](sample-evidence/test-3-during-outage/report.md). Numărul de potriviri Sigma vine din fișierele `sigma-*.json` salvate.

**Ce am modificat în înregistrări:** adresa IP internă a laboratorului este înlocuită cu `LAB-IP`. Restul este așa cum a fost înregistrat, limitat la intervalul testului. `analyst` este un cont de laborator. Testul 1 nu este inclus.

## Rulează laboratorul

Ai nevoie de [Lima](https://lima-vm.io), Python 3, circa 2 GB de memorie liberă și internet. L-am testat pe un Mac cu Apple silicon. Varianta x86-64 nu este testată.

```bash
./lab.sh up
```

```bash
./lab.sh test 3
```

Testele 1, 2 și 4 se rulează la fel. Rezultatele se salvează în `evidence/`. Ștergi ambele mașini cu:

```bash
./lab.sh down
```

Instalarea descarcă [Zircolite](https://github.com/wagga40/Zircolite) 4.12.0 pentru evaluarea regulii Sigma, îi verifică suma SHA-256 și îl rulează numai în colector.

Schema, lista fișierelor și toate limitele sunt în [README-ul în engleză](README.md#how-it-works).

## Limite principale

- Regula acoperă un singur comportament raportat pentru BPFDoor. Nu am testat-o cu BPFDoor.
- Am rulat fiecare test o singură dată, pe două mașini cu puțină activitate.
- Înregistrările au revenit pentru că senzorul și-a păstrat logul local.
- Verificarea tăcerii se face manual. Colectorul nu ridică încă singur alerta.

## Contact

**Dragoș Victor** · [GitHub](https://github.com/Oxigen76) · [LinkedIn](https://www.linkedin.com/in/dragos-n-9430b1274) · [Portofoliu](https://dragosvictor.co.uk)
