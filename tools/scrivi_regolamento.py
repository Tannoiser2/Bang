"""Scrive dati/regolamento.json: capitoli del regolamento, usati dal tavolo e dai telefoni.
Blocchi: h titoletto, p paragrafo, l punto elenco, c fila di carte (nomi delle immagini)."""
import json, os, dati_carte as d
q = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
def im(t):
    return 'c%03d' % [i for i, c in enumerate(d.MAZZO) if c['t'] == t][0]
def quante(t, e): return sum(1 for c in d.MAZZO if c['t'] == t and c['e'] == e)
def carte(l, e): return [{'l': '%s (%d): %s' % (d.T[t][0], quante(t, e), d.T[t][2])} for t in l]
def pers(e, note={}): return [{'l': '%s (%d): %s%s' % (v[1], v[2], v[4], (' ' + note[k]) if k in note else '')} for k, v in d.P.items() if v[3] == e]
H = lambda t: {'h': t}
P = lambda t: {'p': t}
L = lambda *a: [{'l': x} for x in a]
C = lambda *a: {'c': list(a)}
R = []
def cap(t, *b):
    l = []
    for x in b: l += x if isinstance(x, list) else [x]
    R.append({'t': t, 'b': l})

cap('In breve',
 P('BANG! è una sparatoria all\'italiana, in stile spaghetti western, per 4-7 giocatori (da 3 a 8 con le regole di Dodge City). Ognuno ha un ruolo segreto e un personaggio famoso del vecchio West.'),
 C('r_sceriffo', 'r_vice', 'r_fuorilegge', 'r_rinnegato'),
 H('Che cosa devi fare'),
 L('Sceriffo: è l\'unico che gioca a ruolo scoperto. Deve eliminare tutti i Fuorilegge e il Rinnegato.',
   'Vice: aiuta e protegge lo Sceriffo, a ogni costo. Vince insieme a lui, anche da eliminato.',
   'Fuorilegge: devono uccidere lo Sceriffo. Vincono tutti insieme, ma non si fanno scrupoli a eliminarsi fra loro per la ricompensa.',
   'Rinnegato: vuole diventare il nuovo Sceriffo. Deve restare l\'ultimo in gioco, eliminando lo Sceriffo per ultimo.'),
 H('Come si gioca'),
 P('A turno, in senso orario, si pescano 2 carte, se ne giocano quante si vuole e si scartano quelle di troppo. Con i BANG! si spara a chi è a portata, con i Mancato! ci si salva. Chi resta senza punti vita è eliminato e mostra il suo ruolo.'),
 P('Il bello è capire chi sta con chi: guarda chi spara a chi, e fidati poco.'))

cap('Preparazione',
 H('I ruoli'),
 P('Si distribuiscono coperti, in base al numero di giocatori. Lo Sceriffo si scopre subito, gli altri tengono segreto il proprio.'),
 L('3 giocatori: Vice, Fuorilegge, Rinnegato, tutti scoperti (vedi Dodge City).', '4 giocatori: Sceriffo, Rinnegato, 2 Fuorilegge.', '5 giocatori: Sceriffo, Rinnegato, 2 Fuorilegge, 1 Vice.',
   '6 giocatori: Sceriffo, Rinnegato, 3 Fuorilegge, 1 Vice.', '7 giocatori: Sceriffo, Rinnegato, 3 Fuorilegge, 2 Vice.', '8 giocatori: Sceriffo, 2 Rinnegati, 3 Fuorilegge, 2 Vice.'),
 H('I personaggi'),
 P('Ognuno riceve un personaggio scoperto. I proiettili sulla carta dicono i suoi punti vita, cioè quante volte può essere colpito, e anche quante carte può tenere in mano a fine turno. L\'abilità vale per tutta la partita.'),
 P('Se nella sala è attiva la «Scelta fra 2 personaggi», ognuno ne riceve due e ne tiene uno.'),
 P('Lo Sceriffo ha 1 punto vita in più del suo personaggio, e può arrivare fino a quel massimo.'),
 H('Le carte'),
 P('Si mescola il mazzo e ognuno riceve tante carte coperte quanti sono i suoi punti vita. Comincia lo Sceriffo.'),
 C('p_bart', 'p_rose', 'p_paul'))

cap('Il turno',
 P('Ogni turno ha tre fasi. Prima ancora si controllano la Dinamite e poi la Prigione, se le hai davanti.'),
 H('1. Pescare'),
 P('Peschi le prime 2 carte del mazzo. Quando il mazzo finisce si rimescolano gli scarti.'),
 H('2. Giocare'),
 P('Puoi giocare tutte le carte che vuoi, anche nessuna, con tre soli limiti:'),
 L('un solo BANG! per turno (il limite vale solo per la carta BANG!, non per le altre carte con lo stesso simbolo);', 'davanti a te non puoi avere due carte con lo stesso nome;', 'puoi avere una sola arma: se ne giochi un\'altra, scarti quella vecchia.'),
 H('3. Scartare'),
 P('Alla fine del turno puoi tenere in mano al massimo tante carte quanti sono i punti vita che hai in quel momento: le altre le scarti a tua scelta.'),
 H('I colori delle carte'),
 L('Bordo marrone: si gioca, fa il suo effetto e si scarta.', 'Bordo blu: si mette davanti a te (la Prigione davanti a un altro) e l\'effetto dura finché resta lì.', 'Bordo verde (Dodge City): si mette davanti a te e si scarta per usarla, ma mai nello stesso turno in cui l\'hai giocata.'),
 C(im('bang'), im('barile'), im('sombrero')),
 P('Le carte davanti ai giocatori si dicono «in gioco»: possono essere prese con Panico! o scartate con Cat Balou.'),
 P('Si gioca solo nel proprio turno. Fanno eccezione i Mancato! (e le carte simili) quando ti sparano, i BANG! per rispondere a Indiani! e Duello, e la Birra quando stai per morire.'))

cap('Distanza e portata',
 P('La distanza fra due giocatori è il numero minimo di posti che li separa, contando in senso orario o antiorario. Chi ti siede accanto è a distanza 1, quello dopo a 2, e così via. Gli eliminati non contano: quando qualcuno esce, gli altri si avvicinano.'),
 H('Che cosa cambia la distanza'),
 L('Mirino e Binocolo: vedi gli altri a distanza -1.', 'Mustang e Riparo: gli altri ti vedono a distanza +1.', 'Rose Doolan e Paul Regret hanno questi effetti sempre attivi, e si sommano alle carte.', 'La distanza non scende mai sotto 1.'),
 C(im('mirino'), im('mustang'), im('binocolo'), im('riparo')),
 H('Le armi'),
 P('L\'arma dice fin dove puoi sparare con un BANG!. Senza carte usi la Colt .45, che arriva a distanza 1. Le armi non cambiano la distanza, solo la portata.'),
 C(im('schofield'), im('remington'), im('carabine'), im('winchester')),
 L('Volcanic: portata 1, ma quanti BANG! vuoi per turno.', 'Schofield: portata 2.', 'Remington: portata 3.', 'Rev. Carabine: portata 4.', 'Winchester: portata 5.'),
 H('Esempio'),
 P('Anna vuole sparare a Carlo, seduto due posti più in là: le serve un\'arma di portata 2. Se ha un Mirino lo vede a distanza 1 e basta la Colt. Se però Carlo ha un Mustang torna a distanza 2.'),
 P('Panico! funziona solo a distanza 1: contano Mirino e Mustang, non le armi. Quando giochi, l\'app ti fa toccare solo i bersagli validi e scrive la distanza di ognuno.'))

cap('Sparare e salvarsi',
 C(im('bang'), im('mancato'), im('barile'), im('birra')),
 H('BANG!'),
 P('Scegli un giocatore a portata della tua arma. Se non annulla il colpo perde 1 punto vita. Il BANG! si scarta in ogni caso.'),
 H('Mancato!'),
 P('Chi è bersaglio di un colpo può giocare subito un Mancato!, anche se non è il suo turno. Si annullano solo i colpi diretti a sé.'),
 H('Barile'),
 P('Quando ti sparano, prima di decidere «estrai!»: se esce Cuori il colpo ti manca. Se no, puoi ancora giocare un Mancato!. Jourdonnais ha un Barile sempre attivo: con un Barile vero ha due tentativi.'),
 H('Birra'),
 P('Nel tuo turno ti fa recuperare 1 punto vita, senza superare quelli iniziali. Fuori turno si può giocare solo quando ricevi il colpo che ti toglie l\'ultimo punto vita. Se il danno è più grande servono abbastanza Birre da tornare almeno a 1.'),
 P('Esempio: con 2 punti vita la Dinamite te ne toglie 3. Con 2 Birre resti in vita con 1 punto, con una sola sei eliminato.'),
 P('Quando restano solo 2 giocatori la Birra non ha effetto. Il Saloon non salva mai fuori turno.'),
 H('Slab the Killer'),
 P('Contro i suoi BANG! servono due Mancato!. Un Barile riuscito vale come uno.'))

base = ['bang', 'mancato', 'birra', 'panico', 'catbalou', 'diligenza', 'wellsfargo', 'gatling', 'duello', 'indiani', 'emporio', 'saloon', 'prigione', 'dinamite', 'barile', 'mirino', 'mustang', 'volcanic', 'schofield', 'remington', 'carabine', 'winchester']
cap('Le carte base',
 P('Il mazzo base ha 80 carte. Fra parentesi, quante ce ne sono di ogni tipo.'), carte(base, 'base'),
 H('Per essere precisi'),
 L('Gatling, Indiani! e Duello non sono carte BANG!: non contano per il limite di uno per turno.', 'Nel Duello non si possono usare Mancato! e Barile. I BANG! scartati nel Duello non contano nel limite.', 'Contro la Gatling valgono Mancato! e Barile, contro gli Indiani! no.',
   'Con Panico! e Cat Balou scegli: una carta a caso dalla mano, oppure una precisa fra quelle in gioco.', 'La Prigione non si può giocare sullo Sceriffo. Chi è in Prigione può ancora essere colpito e può difendersi.', 'La Dinamite non è colpa di nessuno: se elimina un Fuorilegge non c\'è ricompensa.'))

cap('Estrarre!',
 P('Alcune carte (Barile, Prigione, Dinamite) mostrano un seme e un effetto. Chi le usa deve «estrarre!»: scopre la prima carta del mazzo, la scarta e guarda il seme e il valore in basso a sinistra.'),
 C(im('barile'), im('prigione'), im('dinamite')),
 L('Barile: con Cuori il colpo ti manca.', 'Prigione: con Cuori scappi e giochi normalmente, altrimenti salti il turno. La Prigione si scarta comunque.', 'Dinamite: con Picche da 2 a 9 esplode e perdi 3 punti vita, altrimenti passa al giocatore alla tua sinistra.'),
 P('I valori vanno da 2 a 10, poi J, Q, K e A.'),
 P('Se hai davanti sia la Dinamite sia la Prigione, controlli prima la Dinamite.'),
 H('Chi cambia le estrazioni'),
 L('Lucky Duke scopre due carte e sceglie quella che preferisce.', 'Il Ferro di cavallo (Gold Rush) fa scoprire una carta in più.', 'John Pain (Wild West Show) si prende in mano la carta estratta da chiunque, se ha meno di 6 carte.'),
 P('Nell\'app l\'estrazione è automatica: la carta si gira al centro del tavolo, con la cornice verde se va bene e rossa se va male.'))

cap('Eliminare e vincere',
 H('Quando qualcuno è eliminato'),
 P('Chi perde l\'ultimo punto vita, se non si salva con una Birra, è eliminato: mostra il suo ruolo e scarta tutte le carte, in mano e in gioco.'),
 L('Chi elimina un Fuorilegge pesca 3 carte dal mazzo, anche se è Fuorilegge anche lui.', 'Se lo Sceriffo elimina un Vice, scarta tutte le carte che ha in mano e in gioco.'),
 H('Fine della partita'),
 L('Se muore lo Sceriffo: vince il Rinnegato se è l\'unico rimasto in gioco, altrimenti vincono i Fuorilegge.', 'Se muoiono tutti i Fuorilegge e il Rinnegato: vincono lo Sceriffo e i suoi Vice.'),
 H('Due casi da ricordare'),
 P('I Fuorilegge sono tutti morti ma il Rinnegato è vivo: si continua, e adesso è lui il nemico della Legge.'),
 P('Lo Sceriffo muore quando i Fuorilegge sono già tutti eliminati, ma sono vivi sia un Vice sia il Rinnegato: vincono i Fuorilegge, a costo della vita. Per questo il Rinnegato deve lasciare lo Sceriffo per ultimo.'),
 C('r_fuorilegge', 'r_rinnegato'))

cap('Personaggi base', P('Il numero fra parentesi sono i punti vita.'),
 pers('base', {'bart': 'Vale per ogni punto vita perso.', 'gringo': 'Una carta per ogni punto vita. La Dinamite non vale.', 'janet': 'Un Mancato! usato come BANG! conta per il limite di uno per turno.', 'jourdonnais': 'Si somma a un Barile vero.',
  'kit': 'La terza torna in cima al mazzo.', 'paul': 'Si somma al Mustang.', 'rose': 'Si somma al Mirino.', 'sid': 'Anche più volte di fila, e anche per salvarsi quando sta morendo.', 'slab': 'Vale solo per le carte BANG!.', 'sam': 'Quelle in mano e quelle in gioco.', 'pedro': 'La seconda viene sempre dal mazzo.', 'jesse': 'A caso; la seconda viene dal mazzo.'}))

dodge = ['schivata', 'pugno', 'springfield', 'ragtime', 'rissa', 'whisky', 'tequila', 'binocolo', 'riparo', 'placca', 'sombrero', 'cappello', 'bibbia', 'borraccia', 'cancan', 'conestoga', 'ponyexpress', 'howitzer', 'pepperbox', 'derringer', 'pugnale', 'fucile']
cap('Dodge City',
 P('Aggiunge 40 carte e 15 personaggi, da mescolare a quelli base, e permette di giocare in 3 e in 8.'),
 H('Le carte verdi'),
 P('Si mettono davanti a te e si scartano per usarle, a partire dal turno di chi gioca dopo di te. Solo quelle con il simbolo Mancato! si usano fuori turno. Contano come carte in gioco.'),
 C(im('derringer'), im('ponyexpress'), im('bibbia')),
 H('Scartare un\'altra carta'),
 P('Springfield, Rag Time, Rissa, Whisky e Tequila si giocano scartando anche un\'altra carta a scelta dalla mano.'),
 H('Le carte nuove'), carte(dodge, 'dodge'),
 P('Il mazzo ha anche altre copie di carte base. Se la Dinamite non esplode passa al primo giocatore a sinistra che non ne ha già una davanti.'),
 H('In 3 giocatori'),
 P('Ruoli scoperti: il Vice deve uccidere il Rinnegato, il Rinnegato il Fuorilegge, il Fuorilegge il Vice. Comincia il Vice. Vinci subito se elimini di persona la tua preda; se lo fa un altro, vince l\'ultimo che resta. Chi elimina qualcuno pesca sempre 3 carte. La Prigione si può giocare su chiunque.'),
 H('In 8 giocatori'),
 P('Ci sono 2 Rinnegati, ognuno per conto suo: vince solo quello che resta l\'ultimo in gioco.'),
 H('I personaggi'),
 pers('dodge', {'apache': 'Nei Duelli non vale.', 'molly': 'Vale per Mancato!, Birra e BANG!. Nel Duello pesca solo alla fine.', 'chuck': 'Mai l\'ultimo punto vita.', 'doc': 'Non conta come il BANG! del turno.', 'bill': 'Le ferite sono i punti vita persi.', 'joe': 'Con le altre carte recupera 1 come tutti.', 'pat': 'In quel caso non pesca altro.', 'vera': 'Sceglie all\'inizio di ogni suo turno.'}))

cap('Eventi: il mazzo',
 P('Mezzogiorno di fuoco e Per un pugno di carte aggiungono un mazzo di eventi. A partire dal suo secondo turno, prima di giocare, lo Sceriffo scopre un nuovo evento: vale per tutti finché non viene coperto dal successivo.'),
 C('e_mezzogiorno', 'e_pugnodicarte'),
 P('L\'ultima carta del mazzo è sempre Mezzogiorno di fuoco oppure Per un pugno di carte, e resta fino alla fine della partita.'),
 P('Con entrambe le espansioni si mescolano tutti gli eventi, se ne prendono 12 a caso e in fondo si mette una delle due carte finali. In 3 giocatori gli eventi li scopre il Vice.'),
 P('Se lo Sceriffo non c\'è più (Wild West Show), gli eventi li scopre il giocatore dopo di lui.'),
 P('«All\'inizio del suo turno» vuol dire prima di ogni altra cosa, Dinamite e Prigione comprese.'),
 H('Mezzogiorno di fuoco'), [{'l': '%s: %s' % (v[1], v[4])} for k, v in d.E.items() if v[2] == 'noon' and k not in ('manette', 'identita')],
 H('Per un pugno di carte'), [{'l': '%s: %s' % (v[1], v[4])} for k, v in d.E.items() if v[2] == 'pugno'],
 P('Per Rimbalzo e Roulette russa vale qualsiasi carta con il simbolo Mancato!.'))

cap('Wild West Show',
 P('Aggiunge 10 eventi e 8 personaggi. Il mazzo resta coperto al centro: quando qualcuno gioca una Diligenza o una Wells Fargo scopre la prima carta, che vale finché non ne esce un\'altra. L\'ultima carta è sempre Wild West Show e resta fino alla fine.'),
 C('e_wildwest', 'e_sacagawea', 'e_resa'),
 H('Gli eventi'), [{'l': '%s: %s' % (v[1], v[4])} for k, v in d.E.items() if v[2] == 'wws'],
 H('Per essere precisi'),
 L('Camposanto: chi torna in gioco ci resta anche quando l\'evento cambia.', 'Dorothy Rage: si nomina una carta. Se l\'altro ce l\'ha la gioca come se fosse il suo turno, ma i bersagli li scegli tu. Se non ce l\'ha, mostra la mano a tutti.', 'Miss Susanna non vale per chi salta il turno in Prigione.', 'Wild West Show: i ruoli restano gli stessi (niente Prigione allo Sceriffo, 3 carte per ogni Fuorilegge), ma vince solo l\'ultimo rimasto.',
   'Gag: chi è di turno può segnalare un giocatore che ha parlato. Vale solo per le persone, non per il computer.'),
 H('I personaggi'), pers('wws', {'deck': 'I personaggi sono sempre del gioco base. All\'inizio di ogni turno può cambiarli tutti e due.', 'spencer': 'Può però usare le altre carte che valgono come Mancato!.', 'teren': 'Prima può provare con le Birre.', 'lee': 'Una volta sola per ogni carta.'}))

cap('Gold Rush',
 P('Aggiunge le pepite d\'oro, 24 equipaggiamenti e 8 personaggi.'),
 C('g_setaccio', 'g_ferro', 'g_bottiglia', 'g_rhum'),
 H('Le pepite'),
 P('Ogni volta che fai perdere punti vita a un altro giocatore, in qualunque modo, prendi 1 pepita per ogni punto. Le pepite si tengono da un turno all\'altro e tutti le vedono.'),
 H('Nel tuo turno puoi anche'),
 L('comprare uno o più equipaggiamenti fra i tre scoperti, pagando il costo in pepite;', 'far scartare un equipaggiamento a un altro giocatore, pagando il suo costo più 1 pepita;', 'giocare una Birra per prendere 1 pepita invece di recuperare un punto vita, anche se siete rimasti in due.'),
 P('Gli equipaggiamenti a bordo marrone hanno effetto subito e si scartano. Quelli a bordo nero restano davanti a te: non puoi averne due uguali, e non si possono toccare con Panico!, Cat Balou o carte simili. Un equipaggiamento comprato è subito sostituito da un altro.'),
 H('Gli equipaggiamenti'), [{'l': '%s (costa %d): %s' % (v[1], v[2], v[6] or d.G_DESC[k])} for k, v in d.G.items()],
 P('Stivali e Talismano non valgono per l\'ultimo punto vita. Lo Zaino si può usare anche fuori turno, quando stai morendo.'),
 H('I personaggi'), pers('gold', {'jacky': 'Anche più volte, se ha le pepite.', 'don': 'Alla fine del turno in più non «estrae!» di nuovo.', 'dutch': 'Sceglie lui quale scartare.', 'yto': 'Anche quando la gioca lei.', 'josh': 'Se non può usarlo, lo scarta.'}),
 H('Pistoleri ombra (variante)'),
 P('Si attiva a parte nella sala, anche senza Gold Rush. Chi è eliminato scarta tutto e mostra il ruolo come sempre, ma tiene le pepite. In ogni suo turno torna in gioco come pistolero ombra.'),
 L('Non ha punti vita: non può perderne né guadagnarne.', 'Pesca 2 carte e gioca normalmente, con la sua abilità e le sue pepite.', 'A fine turno scarta tutto quello che ha, in mano e in gioco, ed esce di nuovo.', 'Fuori dal suo turno non conta: niente distanze, niente Emporio, e la Dinamite lo salta.', 'Il Rinnegato ombra all\'inizio di ogni suo turno guarda i ruoli scoperti degli altri: se quelli della Legge sono più dei Fuorilegge sta con la Legge, altrimenti (anche in parità) sta con i Fuorilegge. Vince con la parte in cui si trova.'),
 C('r_ombra_v', 'r_ombra_f'),
 P('In 3 giocatori la variante non si usa.'))

valle = ['banditi', 'fuga', 'fantasma', 'lemat', 'mira', 'poker', 'ritorno', 'salvo', 'serpente', 'shotgun', 'sventagliata', 'taglia', 'tomahawk', 'tornado', 'ultimogiro']
cap('La valle delle ombre',
 P('Aggiunge 16 carte e 8 personaggi, da mescolare agli altri.'),
 C(im('fantasma'), im('salvo'), im('poker'), im('mira')),
 H('Le carte'), carte(valle, 'valle'),
 H('Per essere precisi'),
 L('Fantasma: chi torna conta come giocatore in gioco a tutti gli effetti, ma non ha punti vita. A fine turno scarta tutta la mano. Se perde la carta Fantasma esce di nuovo.', 'Il controllo a inizio turno è: Dinamite, Prigione, Serpente a sonagli.', 'Sventagliata: il secondo colpo parte anche se il primo è annullato, ed è obbligatorio.', 'Mira: basta sempre un solo Mancato!.', 'Fuga funziona anche contro le carte che colpiscono tutti, come Gatling e Indiani!, ma protegge solo te.'),
 H('I personaggi'), pers('valle', {'henry': 'La carta è presa o scartata solo dopo il colpo.', 'evelyn': 'Decide prima di pescare.', 'flower': 'In più rispetto al BANG! del turno.', 'ringer': 'Non conta come il BANG! del turno.', 'mick': 'Protegge solo lui, non gli altri bersagli.'}))

armed = ['frusta', 'grimaldello', 'fusto', 'asso', 'bandoliera', 'campanile', 'rotolacampo', 'cassa', 'bomba', 'doppietta', 'buntline', 'thunderer', 'bigfifty']
armedm = ['squaw', 'giulatesta', 'freccia', 'colporapido', 'flintlock', 'carovana', 'goccetto', 'ricarica', 'ruggine']
cap('Armed & Dangerous',
 P('Aggiunge 28 carte, 8 personaggi e le cariche: si spendono per usare le carte arancioni, per potenziare alcune carte marroni e per certi personaggi.'),
 C(im('asso'), im('thunderer'), im('squaw'), 'p_ringo'),
 H('Le carte arancioni'),
 P('Si mettono in gioco come quelle blu, con 3 cariche sopra. Il numero di cubetti disegnati sulla carta dice quante cariche costa usarla. Si possono usare più volte, anche nello stesso turno. Quando finiscono le cariche, la carta si scarta subito.'),
 P('Panico!, Cat Balou e carte simili le toccano come le altre: le cariche che avevano sopra vanno perse.'),
 H('Ricaricare'),
 L('Ogni volta che giochi una carta blu puoi aggiungere 1 carica.', 'Alla fine del turno puoi aggiungere 1 carica per ogni carta in eccesso che scarti.', 'Le cariche si mettono su una tua carta arancione o sul tuo personaggio, mai più di 4 per ognuno.', 'Ce ne sono 32 in tutto: se nella riserva ne restano meno di 3 non si possono giocare carte arancioni.'),
 H('Potenziare le carte marroni'),
 P('Alcune carte marroni hanno un riquadro con dei cubetti: pagando quelle cariche si aggiunge l\'effetto scritto dentro. Le cariche si prendono dal personaggio o dalle carte arancioni, come si vuole. Si decide prima di vedere come va. L\'app usa prima quelle del personaggio.'),
 H('Carte arancioni'), carte(armed, 'armed'),
 H('Carte marroni'), carte(armedm, 'armed'),
 H('Per essere precisi'),
 L('Gli effetti delle armi arancioni valgono solo quando giochi una carta BANG!.', 'La Bomba si controlla dopo la Dinamite e prima della Prigione. Se le toglie l\'ultima carica la Ruggine, esplode lo stesso. Se invece viene scartata, non esplode.', 'Le cariche della Bomba non si possono spendere per altro.', 'Colpo rapido e Freccia: i bersagli devono essere tutti diversi.', 'Il Fusto di birra non è una Birra: non salva fuori turno.'),
 H('I personaggi'), pers('armed', {'preacher': 'Le cariche possono venire dal personaggio o dalle carte.', 'mexicali': 'Non conta come il BANG! del turno.', 'bass': 'Solo su una carta arancione.', 'julie': 'Vale anche per Duello e Indiani!.'}))

rap = ['prossima', 'ricercatissimi', 'scambio', 'saccosoldi', 'rapinatreno', 'coltello', 'tuttovapore', 'serbatoio', 'scansato', 'cactus', 'mappa', 'cassaforte', 'rimborso', 'dragoon']
cap('La grande rapina al treno',
 P('Un treno attraversa il tavolo: chi paga il biglietto si prende un Vagone. In più ci sono 16 carte e 8 personaggi.'),
 C('o_ironhorse', im('vletto'), 's_boomtown', im('rapinatreno')),
 H('Il binario'),
 P('Si mettono in fila tante stazioni quanti sono i giocatori. La Locomotiva parte sotto la prima, con 3 Vagoni attaccati dietro.'),
 H('Il treno avanza'),
 L('All\'inizio di ogni turno dello Sceriffo il treno va avanti di 1 stazione.', 'Una volta nel tuo turno puoi farlo avanzare di 1 stazione gratis, ma solo se subito dopo prendi un Vagone.', 'Avanza anche con Prossima fermata, A tutto vapore e Zippy Roy.'),
 H('Prendere un Vagone'),
 P('Una volta nel tuo turno puoi prendere un Vagone che si trova davanti a una stazione, pagando quello che chiede la stazione. Puoi pagare con carte della mano o in gioco davanti a te. Gli altri Vagoni scorrono avanti e se ne aggancia uno nuovo in coda.'),
 H('Che cosa chiedono le stazioni'), [{'l': '%s: %s' % (v[1], v[2])} for v in d.ST.values()],
 P('Se la stazione chiede una carta precisa serve proprio quella: una Schivata non vale come Mancato!.'),
 H('I Vagoni'),
 P('Contano come carte blu in gioco: si possono prendere e scartare. Non vanno mai in mano: chi ne ruba uno lo mette davanti a sé. Alcuni hanno un effetto continuo, altri si scartano per usarli.'),
 [{'l': '%s: %s' % (d.T[t][0], d.T[t][2])} for _, t in d.VAGONI],
 H('Capolinea'),
 P('Quando la Locomotiva supera l\'ultima stazione, chi è di turno può ancora prendere un Vagone. Poi vale l\'effetto della Locomotiva, a partire da chi è di turno. Infine si mescola tutto e parte un treno nuovo con l\'altra Locomotiva.'),
 L('Ironhorse: ogni giocatore è bersaglio di un BANG!, che non è colpa di nessuno.', 'Leland: vale come un Emporio.'),
 H('Le carte'), carte(rap, 'rapina'),
 H('Per essere precisi'),
 L('Vagone fantasma: chi è eliminato resta in gioco senza punti vita e senza mostrare il ruolo, e nessuno prende la ricompensa. Se lo perde, esce. Lo Sceriffo non può averlo: deve darlo a un altro.', 'Vagone privato: non protegge da Gatling e Revolver a coltello, che non sono carte BANG!.', 'Serbatoio: quel Vagone non conta per il limite di uno per turno.', 'Rapina al treno: ogni BANG! si può annullare a parte.', 'Scambio: nessuno può ritrovarsi con due carte uguali, e i Fantasmi non si scambiano.', 'Rimborso non vale per la Rapina al treno.', 'Mappa: si guarda dopo Dinamite e Prigione, prima di pescare.'),
 H('I personaggi'), pers('rapina', {'benny': 'Li paga tutti, uno per uno.', 'evan': 'Mai su chi ha sparato.', 'sancho': 'Vale come il Vagone del turno.', 'blaze': 'Con l\'Emporio chi è risparmiato non pesca.', 'jimmy': 'Dopo aver scartato.'}))

cap('Leggende',
 P('I 16 personaggi del gioco base in versione doppia: compiendo Imprese si gira la carta e si passa al lato leggendario, molto più forte. Con questa espansione si usano solo loro.'),
 C('p_willy', 'l_willy', 'i_banda', 'i_oregon'),
 H('Preparazione'),
 P('Ognuno ha 5 segnalini Fama del suo colore. Si scopre 1 Impresa. Tutti cominciano con 4 carte in mano, qualunque sia il personaggio, Sceriffo compreso.'),
 H('Compiere un\'Impresa'),
 P('Una volta nel tuo turno puoi compiere un\'Impresa scoperta, facendo quello che chiede: metti sopra 2 dei tuoi segnalini (1 se ne hai uno solo). Ogni Impresa la puoi usare una volta sola.'),
 P('Per alcune Imprese puoi fare apposta quello che c\'è scritto, anche se di solito non si può: scartare una carta, perdere un punto vita, rinunciare a pescare.'),
 H('Vantarsi'),
 P('Se nel turno non hai compiuto Imprese, alla fine puoi vantarti: si scopre un\'Impresa nuova, se sono più di 4 si toglie quella con più segnalini, poi metti 1 segnalino su un\'Impresa che non ha ancora i tuoi. Non importa se non l\'hai fatta davvero.'),
 H('Diventare una Leggenda'),
 P('Appena resti senza segnalini giri il personaggio: da quel momento vale l\'abilità leggendaria al posto di quella normale.'),
 H('Rivendicare'),
 P('Una Leggenda non compie più Imprese e non si vanta. Una volta nel suo turno può però rivendicare un\'Impresa: fa quello che chiede e un\'altra Leggenda perde 1 punto vita, mai l\'ultimo. Non c\'è modo di evitarlo.'),
 H('Due regole che cambiano'),
 L('Con 1 solo punto vita puoi tenere in mano 2 carte.', 'In Prigione puoi scartare una carta di Cuori per uscire, invece di «estrarre!».'),
 H('Le Imprese'), [{'l': '%s: %s' % (v[1], v[2])} for v in d.IMP.values()],
 H('Il lato leggendario'), [{'l': '%s: %s' % (d.P[k][1], v[1])} for k, v in d.LEG.items()],
 P('Per Black Jack le figure valgono 10 e l\'Asso 11.'))

cap('Carte promo',
 P('Cinque personaggi speciali, più due eventi che entrano nel mazzo di Mezzogiorno di fuoco.'),
 C('p_johnny', 'p_will', 'p_emiliano', 'p_annie'), H('I personaggi'), pers('promo'),
 H('Gli eventi'), [{'l': '%s: %s' % (d.E[k][1], d.E[k][4])} for k in ('manette', 'identita')],
 P('Per Nuova identità ogni giocatore riceve in segreto un secondo personaggio, che vede solo quando l\'evento entra in gioco.'))

cap('Come funziona l\'app',
 H('Da soli'),
 P('Nel menu scegli «Gioca da solo», quanti giocatori muove il computer e con quali espansioni. La tua mano è in basso: tocca una carta per sceglierla, poi il bersaglio evidenziato in rosso. Se la carta non ha bersagli, toccala una seconda volta o usa il pulsante.'),
 P('Le carte scure in quel momento non si possono giocare: toccandole si ingrandiscono. Si ingrandiscono anche i ritratti, i ruoli scoperti, gli eventi e le carte in gioco.'),
 H('TV e telefoni'),
 P('Apri il gioco sulla TV, o su un iPad o computer collegato, e scegli «TV e telefoni, online». Ognuno inquadra il codice QR, scrive il suo nome e si siede. Sul telefono si vedono il ruolo segreto e la mano. Il primo che entra può scegliere le espansioni e dare il via anche dal telefono.'),
 H('Online'),
 P('Chi è lontano apre lo stesso indirizzo, o scrive il codice della stanza: sul suo schermo vede anche il tavolo in piccolo. Chi ospita può giocare anche dallo schermo del tavolo, attivando «Gioco anche da questo schermo».'),
 P('I posti liberi li può riempire il computer. Se qualcuno si allontana, dal tavolo si tocca il suo nome e il computer gioca al suo posto finché non torna.'),
 H('Salvataggio'),
 P('La partita si salva da sola dopo ogni mossa, anche in rete. Dal menu la riprendi con «Riprendi la partita», e i telefoni rientrano con lo stesso codice.'),
 H('Il computer gioca pulito'),
 P('I giocatori mossi dal computer non conoscono i ruoli nascosti né le mani degli altri: si fanno un\'idea guardando chi spara a chi.'))

cap('Consigli da saloon',
 H('Sceriffo'), L('Metti in gioco presto Barile e Mustang: sei il bersaglio di tutti.', 'Non sparare a caso nel primo giro: colpire un Vice è un regalo ai Fuorilegge.', 'Prima del colpo di grazia pensaci: se era un Vice perdi tutto.'),
 H('Vice'), L('Fatti riconoscere con i fatti: spara a chi spara allo Sceriffo.', 'Un Saloon o una Tequila al momento giusto valgono più di un colpo.'),
 H('Fuorilegge'), L('Chi è vicino allo Sceriffo spara, chi è lontano cerca un\'arma o un Mirino.', 'Colpite insieme: lo Sceriffo ha più vite di voi, ma un turno solo.', 'Un compagno quasi morto vale 3 carte per chi lo elimina: meglio tu che lo Sceriffo.'),
 H('Rinnegato'), L('All\'inizio comportati da Vice: se lo Sceriffo muore presto, hai perso.', 'Tieni in equilibrio le due parti e conserva le carte migliori per il duello finale.', 'In due la Birra non serve più: tieni Mancato! e armi, non Birre.'),
 H('Per tutti'), L('Non finire il turno con una mano di soli BANG!: il prossimo colpo è per te.', 'Panico! e Cat Balou tolgono Barili e armi: usali prima di sparare.', 'Con 1 punto vita tieni sempre una Birra o un Mancato!.', 'La Dinamite è di tutti: giocala quando hai vita da vendere.'))
json.dump(R, open(os.path.join(q, 'dati/regolamento.json'), 'w'), ensure_ascii=False, indent=0)
print(len(R), 'capitoli', sum(len(json.dumps(x, ensure_ascii=False)) for x in R))
