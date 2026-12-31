<p><picture>
  <source media="(max-width: 640px)" srcset="assets/banner-ro-mobile.svg">
  <img src="assets/banner-ro.svg" width="100%" alt="Quiet Dashboard Lab · Linux, auditd, rsyslog, Sigma">
</picture></p>

[English](README.md) · **Română** · [Telecom Security](https://dragosvictor.co.uk/telecom-security/quiet-dashboard-lab) · [Dovezi](sample-evidence/README_RO.md)

## Ce verifici când nu apar alerte?

Senzorul a înregistrat **47 de evenimente**. La colector au ajuns doar **11**. Regula Sigma a găsit o potrivire pe senzor și niciuna pe colector. Primul indiciu a fost lipsa semnalului pe care senzorul îl trimitea la fiecare zece secunde.

Pe 31 decembrie 2026 am rulat patru teste pe două mașini virtuale Linux temporare. La al treilea am întrerupt intenționat trimiterea logurilor. Senzorul a continuat să scrie în jurnalul local. Nu am folosit malware.

<p><picture>
  <source media="(max-width: 640px)" srcset="assets/timeline-ro-mobile.svg">
  <img src="assets/timeline-ro.svg" width="100%" alt="Senzorul înregistrează evenimentul 552 la 02:20:36 UTC. Colectorul îl primește la 02:21:39.">
</picture></p>

Colectorul a primit **evenimentul 552** la aproximativ **63 de secunde** după înregistrarea pe senzor. Evenimentul 535 a avut cea mai mare întârziere, de **123 de secunde**. În final au ajuns toate cele **36 de evenimente lipsă**.

## Rezultatele regulii Sigma

În coloana **Sigma**, prima valoare arată câte potriviri a găsit regula pe senzor, iar a doua câte a găsit la colector. **Lipsă** include toate evenimentele de audit care nu au ajuns la colector până la momentul verificării.

| Probă | Sigma | Lipsă |
| --- | ---: | ---: |
| [1 · Control](sample-evidence/test-1-control/report.md) | 0 / 0 | 0 |
| [2 · Filtru de test](sample-evidence/test-2-socket-filter/report.md) | 1 / 1 | 0 |
| [3a · Întrerupere](sample-evidence/test-3-during-outage/report.md) | 1 / **0** | **36** |
| [3b · Revenire](sample-evidence/test-3-after-recovery/report.md) | 1 / 1 | 0 |
| [4 · `tcpdump`](sample-evidence/test-4-tcpdump/report.md) | 2 / 2 | 0 |

**3a și 3b sunt două observații ale aceluiași test.** Ambele intervale încep la 02:19:35 UTC. Al doilea include încă 13 secunde de activitate. Am comparat identificatorii și am verificat că toate cele 36 de evenimente au ajuns la colector, chiar dacă totalul a crescut la 63.

## Cum aș investiga o astfel de alertă

1. **Verific dacă mai ajung logurile.** La [verificarea manuală](sample-evidence/test-3-during-outage/status.txt), ultimul semnal periodic avea 129 de secunde. Pragul era de 30 de secunde. Aș semnala întreruperea înainte de a interpreta o căutare fără rezultate.
2. **Verific ce s-a schimbat.** Unul dintre ultimele 11 evenimente conținea comanda care a oprit trimiterea logurilor. Aș verifica dacă ora și contul corespund unei intervenții aprobate.
3. **Analizez contextul fiecărei potriviri.** Aceeași regulă a identificat de două ori activitatea utilitarului `tcpdump`. Înainte de escaladare, aș verifica cine l-a rulat, cu ce scop și unde a ajuns rezultatul.

[Investigația completă în engleză](https://dragosvictor.co.uk/telecom-security/quiet-dashboard-lab) · [Compară logurile salvate](sample-evidence/README_RO.md)

## Cum funcționează laboratorul

Pe senzor, [auditd](vm/quiet-dashboard.rules) scrie într-un jurnal local. [rsyslog](vm/sensor-setup.sh) trimite o copie către [a doua mașină virtuală](vm/collector-setup.sh). Zircolite aplică [regula Sigma](bpf_socket_filter.yml) ambelor copii salvate. [Scriptul de analiză](analyse.py) compară identificatorii, intervalele dintre semnale și întârzierile la recepție.

[Programul de test](vm/bpf_demo.py) atașează un filtru inofensiv unui socket și se închide fără să citească pachete. Regula urmărește un singur comportament asociat cu [BPFDoor](https://attack.mitre.org/software/S1161/). Nu am rulat BPFDoor și nu am testat regula pe acest malware.

Scripturile laboratorului și regula Sigma au fost pregătite cu asistență AI. Am rulat personal testele și am analizat logurile.

## Verifică rezultatul

Din directorul principal al proiectului, rulează comanda cu Python 3. Folosește doar fișierele salvate, fără mașini virtuale.

```bash
python3 analyse.py report sample-evidence/test-3-during-outage 1798683575 1798683696
```

Compară rezultatul cu [raportul salvat](sample-evidence/test-3-during-outage/report.md). Scriptul citește rezultatele Sigma existente din fișierele JSON. Am inclus [cele cinci intervale și comenzile aferente](sample-evidence/README_RO.md).

<details>
<summary>Rulează laboratorul pe două mașini virtuale temporare</summary>

[Scriptul laboratorului](lab.sh) folosește [Lima](https://lima-vm.io), Python 3, circa 2 GB de memorie disponibilă și acces la internet. Am folosit un Mac cu Apple silicon. Varianta x86-64 nu a fost testată. Alege un mediu în care numele `qd-sensor` și `qd-collector` sunt libere.

Scriptul marchează fiecare mașină virtuală pe care o creează. Dacă una dintre cele două mașini nu are marcaj sau aparține altui dosar de proiect, scriptul se oprește fără să le modifice. Rulează `./lab.sh down` din același dosar înainte de a-l muta sau redenumi.

```bash
./lab.sh up
./lab.sh test 1
./lab.sh test 2
./lab.sh test 3
./lab.sh test 4
```

Instalarea verifică suma SHA-256 pentru [Zircolite](https://github.com/wagga40/Zircolite) 4.12.0 și îl rulează pe colector. Rezultatele se salvează în `evidence/`. La final, comanda `./lab.sh down` șterge ambele mașini virtuale de laborator.

</details>

## Limite și pasul următor

Am rulat fiecare test o singură dată, cu puțină activitate în fundal. Regula poate analiza doar ce înregistrează auditd. Recuperarea a fost posibilă datorită jurnalului local. Logurile au circulat necriptat într-o rețea virtuală privată.

Verificarea semnalelor periodice este manuală. Aș automatiza-o și aș testa dacă apare o alertă atunci când trec mai mult de 30 de secunde de la ultimul semnal al unui sistem.

---

**Dragoș Victor** · [GitHub](https://github.com/Oxigen76) · [LinkedIn](https://www.linkedin.com/in/dragos-n-9430b1274) · [Portofoliu](https://dragosvictor.co.uk)
