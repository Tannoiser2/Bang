# BANG!

Versione digitale in italiano di BANG!, il party game western di Emiliano Sciarra (dV Giochi): ruoli segreti, duelli e
cattive compagnie. Da 3 a 8 giocatori.

Si gioca qui: https://tannoiser2.github.io/Bang/

- **Da soli** contro il computer, dal tavolo.
- **TV e telefoni**: il tavolo 2D sta sulla TV (Godot 4.7, versione web); ognuno entra con il QR code e gioca dal telefono
  (`telefono.html`, pagina leggera): ruolo e mano restano segreti, le carte sono i comandi.
- **Online** con Firebase (radice `bang`, regola comune della ludoteca): chi è lontano vede anche il tavolo in piccolo.
  Chi ospita può giocare pure dallo schermo del tavolo.
- **Salvataggio** automatico dopo ogni mossa, nel browser e su Firebase.
- **Tutorial** guidato in 29 passi e **regolamento** completo, anche sul telefono.
- I posti liberi li prende il computer, che non conosce né i ruoli nascosti né le mani degli altri.

## Che cosa c'è

| Espansione | Contenuto |
|---|---|
| Gioco base | 80 carte, 16 personaggi |
| Dodge City | 40 carte (verdi comprese), 15 personaggi, regole per 3 e 8 giocatori |
| Mezzogiorno di fuoco | 13 eventi |
| Per un pugno di carte | 15 eventi |
| Wild West Show | 10 eventi, 8 personaggi |
| Gold Rush | 24 equipaggiamenti, pepite, 8 personaggi |
| La valle delle ombre | 16 carte, 8 personaggi |
| Armed & Dangerous | 28 carte (13 arancioni), 8 personaggi, cariche |
| La grande rapina al treno | 16 carte, 16 Vagoni, 13 stazioni, 2 Locomotive, 8 personaggi |
| Leggende | 16 personaggi a due lati, 16 Imprese, segnalini Fama |
| Pistoleri ombra | variante di Gold Rush: gli eliminati tornano nel loro turno |
| Carte promo | 5 personaggi, 2 eventi |

Scelte fatte dove il regolamento non è esplicito: le cariche per Al Preacher e Mexicali Kid si possono pagare anche dalle carte;
quelle della Bomba non si spendono; per Black Jack leggendario le figure valgono 10 e l'Asso 11.

## Il Gioco di dadi

Dal menu (o dal telefono del capotavola) si sceglie tra «Gioco di carte» e «Gioco di dadi»: BANG! The Dice Game di Michael Palm
e Lukas Zach, gioco base completo, 16 personaggi, da 3 a 8 giocatori, con tutorial in 24 passi e regolamento propri.
Le espansioni Old Saloon e Undead or Alive non ci sono: il modulo di Tabletop Simulator contiene solo la scatola base.
I casi meno chiari e le scelte fatte sono nel capitolo «Precisazioni» del regolamento.

- `scripts/motore_dadi.gd` (regole, estende `motore.gd`), `ia_dadi.gd`, `tavolo_dadi.gd`, `tutorial_dadi.gd`.
- `tools/scrivi_dadi.py` scrive `dati/dadi.json` e `dati/regolamento_dadi.json`; `tools/prepara_dadi.py` prepara la grafica originale.
- Prove: `tests/regole_dadi.gd`, `tests/sim_dadi.gd`, `GIOCO=dadi` per `tests/foto.gd`, ultimo argomento `dadi` per `tests/browser.py`.

## Com'è fatto

- `scripts/motore.gd`: le regole. Quando serve una decisione si aspetta la risposta (`await chiedi`); fra una decisione e l'altra le
  scene (`await mostra`) lasciano al tavolo il tempo di far vedere cosa succede. Il salvataggio è il seme iniziale più l'elenco
  delle risposte: per riprendere si rigioca tutto. **Se si cambiano le regole va aumentata `VERSIONE`**, così le partite vecchie
  non si riaprono sbagliate.
- `scripts/ia.gd`: i giocatori del computer. `scripts/tutorial.gd`: la partita guidata.
- `scripts/main.gd`: menu, sala, salvataggi, telefoni. `scripts/vista.gd` e `scripts/tavolo.gd`: il disegno.
- `web/`: pagina dei telefoni, ponte con Firebase, suoni.
- `tools/dati_carte.py`: tutte le carte in italiano. Da qui `prepara_grafica.py` ricompone le carte originali del modulo di
  Tabletop Simulator (titoli rifatti con le lettere dei titoli originali), `scrivi_dati.py` scrive `dati/carte.json` e
  `scrivi_regolamento.py` scrive `dati/regolamento.json`.

## Prove

- `godot --headless --path . --script tests/regole.gd`: prove mirate delle regole.
- `PARTITE=500 godot --headless --path . --script tests/sim.gd`: partite automatiche con espansioni a caso (`CASO=1` per mosse a caso).
- `xvfb-run godot --path . --rendering-driver opengl3 --script tests/foto.gd`: foto delle schermate.
- `tools/costruisci_web.sh godot && python3 tests/browser.py build/web /tmp/web`: tavolo e telefoni nel browser.
- `python3 tools/controlla_glifi.py`: ogni carattere deve esistere nei font.

Si pubblica a mano (Actions, Pubblica) o con un commit che contiene `[pubblica]`.
