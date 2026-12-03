# BattlePets Revived

*[Read in English](README.md)*

[![Support me on Ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/xsauroxplayer)

![L'isola di Enchantia](docs/screenshot.png)

**BattlePets** (Thom Robertson / Aggressive Game Designs, 1999), un gioco di ruolo in stile Pokémon in cui si
catturano e allenano mostriciattoli, che gira su Windows 10 e 11 da una cartella, scalato alle risoluzioni moderne.
Si esplorano caverne buie e castelli infestati, si catturano e allenano i BattlePets e si sfidano sei maghi malvagi
per liberare l'isola di Enchantia.

Questa è la **versione completa 1.0**. La shareware 1.01 che si trova facilmente in rete ha solo le prime due zone:
le mancano 4 mappe, 18 BattlePets, 4 maghi e 3 musiche, e nessuna patch può sbloccare ciò che non è sul disco.

Il gioco imposta una modalità video 640x480 a 16 bit a schermo intero esclusivo con DirectDraw. Questo progetto gli
dà un suo `ddraw.dll`, così gira in una finestra o a schermo intero senza bordi a qualsiasi risoluzione.
`BattlePets.exe` e i dati del gioco sono quelli originali.

## Giocare

1. Scarica `BattlePets-Revived.zip` dalla pagina [Releases](../../releases) ed estrailo.
2. Avvia `BattlePets\BattlePets.exe`.

Non serve installare nulla. Il gioco va in una finestra senza bordi a tutto schermo, scalato sul monitor in 4:3.
Alt+Invio passa a una finestra e viceversa. Si gioca col mouse; Invio mostra i tuoi BattlePets. I salvataggi vanno
in `saves\` dentro la cartella del gioco: tienila in un posto dove si può scrivere (non in Programmi).

## Cosa sistema

- **Grafica.** Il nuovo `ddraw.dll` implementa il DirectDraw usato dal gioco (superfici a 16 bit, color key, testo
  GDI sulle superfici, catena di flip) in memoria di sistema e mostra l'immagine con Direct3D 11 (GDI di riserva),
  scalata sul monitor con un filtro nitido. Il desktop mantiene la sua risoluzione e Alt+Tab è sicuro (il readme
  originale dice che faceva crashare il gioco).
- **Fotogrammi.** Il gioco disegna un fotogramma quando `GetTickCount` è avanzato di 33 ms. Su Windows NT quel
  contatore avanza solo ogni 15,6 ms, quindi andava a 21 fotogrammi al secondo invece di 30; ora riceve un orologio
  al millisecondo. L'attesa attiva tra un fotogramma e l'altro non tiene più un core della CPU al 100%.
- **Salvare e caricare.** Il gioco dà alla finestra dei file un buffer di 128 byte per il percorso completo e lo
  tronca al primo punto per aggiungere `.gam`: i percorsi lunghi fallivano senza avvisi e le cartelle con un punto
  nel nome rompevano il salvataggio. Ora la finestra si apre in `saves\` accanto al gioco, centrata, e il gioco
  riceve un percorso relativo corto.
- **Nessuna installazione.** Il gioco non tocca mai il registro; lo stop del CD audio che manda all'uscita non fa
  danni senza un lettore CD.

## Stato

Provato su Windows 11 (3440x1440): titolo, nuova partita, mappa dell'isola, Genwood Forest (camminando nel
labirinto), menu delle opzioni, finestra di salvataggio, schermo intero e finestra. Non provati dai test
automatici: le zone e i maghi successivi, le sessioni lunghe. Le segnalazioni sono benvenute.

## Impostazioni

`battlepets.ini`, accanto al gioco:

| Sezione | Chiave | Valori (predefinito per primo) | Effetto |
| --- | --- | --- | --- |
| `[display]` | `mode` | `fullscreen`, `window` | fullscreen è una finestra senza bordi grande quanto il monitor |
| `[display]` | `filter` | `sharp`, `smooth`, `nearest` | scalatura: pixel netti e uniformi, bilineare, o semplice ripetizione dei pixel |
| `[display]` | `integer_scale` | `0`, `1` | solo multipli interi (bordi neri) |
| `[display]` | `renderer` | `gpu`, `gdi` | Direct3D 11, o GDI se la scheda video dà problemi |
| `[display]` | `fps` | `60` | massimo di fotogrammi al secondo mostrati (il gioco ne disegna circa 30; la sua velocità non cambia) |
| `[debug]` | `log` | `1`, `0`, `2` | `ddraw_log.txt`: 0 niente, 1 avvio e problemi, 2 tutto |

## Compilare

Servono Python 3 (con `capstone` e `pefile` solo per gli strumenti di analisi), 7-Zip e Visual Studio 2022 con C++.
Il gioco non è in questo repository: la build prende `BattlePets.zip` dall'item `battle-pets` dell'Internet Archive
("BattlePets FULL VERSION v1.0", 6.635.753 byte, MD5 `fe72d5597ad2f9890c90db8d754a223b`). Mettilo in `source\`,
oppure passa il suo percorso.

```
pwsh -File tools/make_dist.ps1 [-Zip "percorso\di\BattlePets.zip"]
```

Esegue `build.bat` (la DLL) e `tools\build.py` (la cartella del gioco, che controlla l'MD5 dell'exe), poi scrive
`dist\BattlePets\` e `dist\BattlePets-Revived.zip`. `build.bat` seguito da `python tools/build.py --force` crea la
cartella di prova `game\` (impostazioni e salvataggi vengono conservati).

| Percorso | Contenuto |
| --- | --- |
| `wrapper\src\` | i sorgenti di `ddraw.dll` (C): `ddraw.c`, `surface.c` DirectDraw; `present.c` la finestra, il ritmo dei fotogrammi e la presentazione Direct3D 11 / GDI; `dialogs.c` le finestre di salvataggio e caricamento; `dd_main.c` export, l'orologio del gioco, log dei crash |
| `wrapper\battlepets.ini` | le impostazioni predefinite |
| `tools\` | `build.py`, `make_dist.ps1`, `run_test.ps1`, `disasm.py`, `strings.py`, script di esportazione di Ghidra |
| `NOTES.md` | come funzionano il gioco e il port, e le scoperte dietro ogni correzione |

## Test

`tools\run_test.ps1` avvia il gioco, clicca e preme tasti ai secondi indicati, fa screenshot, lo chiude e stampa il
log:

```
pwsh -File tools/run_test.ps1 -Seconds 30 -Shots "12 20" -FrameShots 4 -Front -Keys "6:click@321,293 9:click@322,240"
```

`click@x,y` clicca quel punto dell'immagine 640x480; `type=nome{ENTER}` scrive nella finestra che ha il focus. Non
parte se `BattlePets.exe` è già in esecuzione. Variabili d'ambiente lette da `ddraw.dll`:

| Variabile | Effetto |
| --- | --- |
| `BP_LOG_LEVEL=n` | livello di log, sostituisce `[debug] log`; 2 aggiunge ogni superficie e statistiche ogni 2 s |
| `BP_LOG=percorso` | file di log al posto di `ddraw_log.txt` |
| `BP_SHOTS=n` | salva il fotogramma mostrato ogni n secondi in `shots\` |

## Licenza

Il codice di questo repository è sotto [licenza MIT](LICENSE). BattlePets e i suoi dati appartengono ai rispettivi
titolari dei diritti.

## Supporto

Questo progetto è gratuito. Se ti è utile, puoi [offrirmi un caffè su Ko-fi](https://ko-fi.com/xsauroxplayer).
