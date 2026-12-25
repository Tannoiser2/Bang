"""Scrive dati/dadi.json (personaggi, facce, ruoli del Gioco di dadi) e dati/regolamento_dadi.json"""
import json, os
q = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
PERS = {
 'bart': ['Bart Cassidy', 8, 'Puoi prendere una freccia invece di perdere un punto vita (ad eccezione di Indiani e Dinamite).', 'Vale per i colpi di 1 e 2 e per la Gatling. Non puoi farlo se nel mucchio è rimasta una freccia sola.'],
 'willy': ['Willy the Kid', 8, 'Ti bastano due simboli Gatling per attivare la Gatling Gun.', 'La Gatling Gun spara una volta sola per turno, anche se tiri più simboli.'],
 'gringo': ['El Gringo', 7, 'Quando un giocatore ti fa perdere uno o più punti vita, prende una freccia.', 'Non vale per i punti persi per Indiani e Dinamite.'],
 'jack': ['Black Jack', 8, 'Puoi ritirare le Dinamiti (non se ne tiri tre o più!).', 'Con tre o più Dinamiti insieme il turno finisce come per tutti.'],
 'janet': ['Calamity Janet', 8, 'Puoi usare un 1 come 2 e viceversa.', 'Con ogni mirino scegli tra i giocatori a uno o a due posti da te.'],
 'jesse': ['Jesse Jones', 9, 'Se hai quattro punti vita o meno, ne guadagni due per ogni Birra che usi per te stesso.', 'Si guarda quanti punti vita hai prima di bere: con 4 punti e due Birre ne guadagni 4.'],
 'jourdonnais': ['Jourdonnais', 7, 'Non perdi mai più di un punto vita a causa degli Indiani.', 'Anche con molte frecce davanti, un attacco ti costa un punto solo.'],
 'kit': ['Kit Carlson', 7, 'Per ogni simbolo Gatling puoi scartare una freccia di qualunque giocatore.', 'Con tre Gatling scarti tutte le tue frecce e in più tre frecce di chi vuoi.'],
 'lucky': ['Lucky Duke', 8, 'Puoi tirare i dadi una volta in più.', 'In tutto quattro lanci invece di tre.'],
 'paul': ['Paul Regret', 9, 'Non perdi mai punti vita a causa della Gatling Gun.', ''],
 'pedro': ['Pedro Ramirez', 8, 'Ogni volta che perdi un punto vita, puoi scartare una tua freccia.', 'Il punto vita lo perdi comunque. La freccia si scarta da sola.'],
 'rose': ['Rose Doolan', 9, 'Puoi usare 1 o 2 per giocatori seduti un posto più avanti.', 'Con 1 colpisci a uno o due posti, con 2 a due o tre posti.'],
 'sam': ['Vulture Sam', 9, 'Ogni volta che un altro giocatore viene eliminato, guadagni due punti vita.', ''],
 'sid': ['Sid Ketchum', 8, "All'inizio del tuo turno, un giocatore a tua scelta guadagna un punto vita.", 'Puoi scegliere anche te stesso.'],
 'slab': ['Slab the Killer', 8, 'Una volta per turno puoi usare una Birra per raddoppiare un 1 o un 2.', 'Il bersaglio perde due punti vita; quella Birra non cura nessuno.'],
 'suzy': ['Suzy Lafayette', 8, 'Se non hai tirato 1 o 2, guadagni due punti vita.', "Conta il risultato finale, non i lanci intermedi."]}
FACCE = {'freccia': ['Freccia', "Prendi subito una freccia. Se prendi l'ultima freccia, gli Indiani attaccano. Puoi ritirare il dado."],
 'dinamite': ['Dinamite', 'Non si ritira! Se ne tiri tre o più, il tuo turno finisce e perdi un punto vita. Applica normalmente gli altri dadi.'],
 '1': ['Mirino 1', 'Il tuo vicino di destra o di sinistra perde un punto vita.'], '2': ['Mirino 2', 'Il giocatore a due posti da te, verso destra o sinistra, perde un punto vita.'],
 'birra': ['Birra', 'Tu o un altro giocatore guadagnate un punto vita.'], 'gatling': ['Gatling', 'Se ne tiri tre o più, tutti gli altri perdono un punto vita e tu scarti tutte le tue frecce.']}
RUOLI = {'sceriffo': ['Sceriffo', 'Elimina tutti i Fuorilegge e i Rinnegati. Gioca scoperto e ha due punti vita in più.'], 'vice': ['Vice', 'Aiuta e protegge lo Sceriffo: vince insieme a lui, anche da eliminato.'],
 'fuorilegge': ['Fuorilegge', 'Eliminano lo Sceriffo. Vincono tutti insieme, anche chi è già stato eliminato.'], 'rinnegato': ['Rinnegato', "Deve restare l'ultimo in gioco: prima tutti gli altri, poi lo Sceriffo."]}
D = {'pers': {k: {'n': v[0], 'v': v[1], 'd': v[2], 'nota': v[3]} for k, v in PERS.items()}, 'facce': {k: {'n': v[0], 'd': v[1]} for k, v in FACCE.items()}, 'ruoli': {k: {'n': v[0], 'd': v[1]} for k, v in RUOLI.items()}}
json.dump(D, open(os.path.join(q, 'dati/dadi.json'), 'w'), ensure_ascii=False, separators=(',', ':'))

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
 P('La sparatoria di BANG! giocata con cinque dadi, per 3-8 giocatori. Niente carte in mano e niente distanze da calcolare: si tira, si tiene quello che serve, si ritira il resto e si spera che non arrivi la Dinamite.'),
 C('q_sceriffo', 'q_vice', 'q_fuorilegge', 'q_rinnegato'),
 H('Che cosa devi fare'),
 L('Sceriffo: deve eliminare tutti i Fuorilegge e i Rinnegati. È l\'unico a ruolo scoperto.', 'Vice: aiuta e protegge lo Sceriffo. Vince con lui.', 'Fuorilegge: devono eliminare lo Sceriffo.', 'Rinnegato: deve restare l\'ultimo personaggio in gioco.'),
 H('Come si gioca'),
 P('Nel tuo turno tiri i cinque dadi fino a tre volte, tenendo ogni volta quelli che vuoi. Poi applichi tutti i risultati, che ti piacciano o no, e passi i dadi a sinistra. Chi perde l\'ultimo punto vita è eliminato e mostra il suo ruolo.'))
cap('Preparazione',
 H('I ruoli'), P('Si distribuiscono coperti. Lo Sceriffo si scopre subito, gli altri tengono segreto il proprio.'),
 L('3 giocatori: Vice, Fuorilegge e Rinnegato, tutti scoperti (vedi il capitolo «In tre»).', '4 giocatori: Sceriffo, Rinnegato, 2 Fuorilegge.', '5 giocatori: Sceriffo, Rinnegato, 2 Fuorilegge, 1 Vice.', '6 giocatori: Sceriffo, Rinnegato, 3 Fuorilegge, 1 Vice.', '7 giocatori: Sceriffo, Rinnegato, 3 Fuorilegge, 2 Vice.', '8 giocatori: Sceriffo, 2 Rinnegati, 3 Fuorilegge, 2 Vice.'),
 H('I personaggi'), P('Ognuno riceve un personaggio scoperto con un\'abilità e i suoi punti vita, da 7 a 9. Lo Sceriffo ne ha due in più. Quelli iniziali sono anche il massimo che si può avere.'),
 C('x_bart', 'x_rose', 'x_jesse'),
 P('Se nella sala è attiva la «Scelta fra 2 personaggi», ognuno ne riceve due e ne tiene uno.'),
 H('Le frecce'), P('Nove frecce formano il mucchio al centro del tavolo. Comincia lo Sceriffo, poi si va in senso orario.'))
cap('Il turno',
 H('1. Tirare'), P('Tiri tutti e cinque i dadi. Poi, fino a due volte, puoi ritirarne quanti ne vuoi. Al terzo lancio puoi ritirare anche un dado che avevi tenuto al secondo. L\'ultimo lancio si accetta com\'è.'),
 L('Le Frecce si applicano subito, dopo ogni lancio.', 'Le Dinamiti non si possono ritirare.', 'Puoi fermarti quando vuoi.'),
 H('2. Applicare i dadi'), P('Quando ti fermi, tutti i dadi hanno effetto, in quest\'ordine. Non puoi rinunciare a nessun risultato.'),
 L('Dinamite, se sono tre o più.', 'Mirini 1 e 2, tutti nello stesso momento: prima si scelgono i bersagli, poi si spara.', 'Birre.', 'Gatling.'),
 H('3. Passare i dadi'), P('Il turno finisce e tocca al giocatore alla tua sinistra.'),
 H('Sullo schermo'), P('I dadi sono i comandi: tocca quelli che vuoi tenere, poi premi «Ritira» per gli altri, oppure «Basta così». I giocatori che puoi colpire o curare si accendono di rosso: basta toccarli.'))
cap('Le facce dei dadi', C('y_freccia', 'y_dinamite', 'y_1', 'y_2', 'y_birra', 'y_gatling'),
 H('Freccia'), P('Prendi subito una freccia dal mucchio e tienila davanti a te, una per ogni Freccia tirata. Il dado si può ritirare, ma la freccia resta. Se prendi l\'ultima, gli Indiani attaccano.'),
 H('Dinamite'), P('Il dado si blocca. Con tre o più Dinamiti il turno finisce subito e perdi un punto vita, ma gli altri dadi si applicano lo stesso.'),
 H('Mirino 1'), P('Scegli il giocatore subito alla tua destra o alla tua sinistra: perde un punto vita.'),
 H('Mirino 2'), P('Come sopra, ma per chi siede esattamente a due posti da te. Gli eliminati non si contano. Quando restano due o tre giocatori vale come un 1.'),
 H('Birra'), P('Scegli un giocatore, anche te stesso: guadagna un punto vita, senza superare quelli iniziali. Su chi è già al massimo va sprecata.'),
 H('Gatling'), P('Con tre o più simboli parte la Gatling Gun: tutti gli altri perdono un punto vita e tu scarti tutte le tue frecce. Con uno o due simboli non succede nulla. Spara una volta sola per turno.'))
cap('Gli Indiani',
 P('Quando qualcuno prende l\'ultima freccia del mucchio, gli Indiani attaccano tutti: ogni giocatore perde un punto vita per ogni freccia che ha davanti.'),
 P('Poi tutti scartano le loro frecce, il mucchio torna a nove e il turno riprende. Se chi tirava aveva altre Frecce da prendere, le prende dal mucchio appena rifatto.'),
 H('Esempio'), P('Lo Sceriffo ha 6 punti vita e 1 freccia, e tira due Frecce. Nel mucchio ne resta una sola: la prende e gli Indiani attaccano. Ne perde 2, perché ha 2 frecce; anche gli altri pagano le loro. Tutti scartano le frecce e lo Sceriffo prende la seconda: ora ha 4 punti vita e 1 freccia.'),
 H('Liberarsi delle frecce'), L('Attivare la Gatling Gun.', 'L\'abilità di Kit Carlson, che ne toglie a chi vuole.', 'L\'abilità di Pedro Ramirez, ogni volta che viene colpito.', 'Aspettare l\'attacco degli Indiani e pagarne il prezzo.'))
cap('Eliminati e vittoria',
 P('Chi perde l\'ultimo punto vita è fuori: mostra il ruolo a tutti e scarta le frecce. Se vince la sua parte, vince anche lui.'),
 H('La partita finisce subito se'),
 L('Lo Sceriffo è eliminato: se è rimasto in gioco soltanto un Rinnegato vince lui, altrimenti vincono i Fuorilegge, anche se sono già tutti eliminati.', 'Tutti i Fuorilegge e i Rinnegati sono eliminati: vincono lo Sceriffo e i Vice.'),
 P('Se tutti vengono eliminati nello stesso momento, vincono i Fuorilegge.'),
 H('In otto'), P('I due Rinnegati giocano ognuno per sé: ciascuno vince solo se resta l\'ultimo. Se lo Sceriffo cade mentre sono in gioco tutti e due, vincono i Fuorilegge.'))
cap('In tre',
 P('Si usano solo Vice, Fuorilegge e Rinnegato, tutti scoperti. Comincia il Vice.'),
 L('Il Vice deve eliminare il Rinnegato.', 'Il Rinnegato deve eliminare il Fuorilegge.', 'Il Fuorilegge deve eliminare il Vice.'),
 P('Vinci appena togli tu stesso l\'ultimo punto vita alla tua preda. Se a eliminarla è stato un altro, oppure gli Indiani o la Dinamite, i due rimasti si sfidano: vince l\'ultimo in gioco.'),
 P('Con tre giocatori il Mirino 2 vale sempre come un 1.'))
cap('I personaggi', *[L('%s (%d): %s%s' % (v[0], v[1], v[2], ' '+v[3] if v[3] else '')) for k, v in PERS.items()])
cap('Precisazioni',
 P('Come si comporta questa versione nei casi meno chiari.'),
 L('Bart Cassidy sceglie per ogni punto vita se prendere una freccia. Non può prendere l\'ultima del mucchio.', 'El Gringo fa prendere una sola freccia per volta: una per tutti i Mirini del turno, una per la Gatling Gun. Se è l\'ultima del mucchio, gli Indiani attaccano.', 'Rose Doolan conta i posti dalla parte più corta: in quattro, con il 2 colpisce solo chi le sta di fronte.', 'Slab the Killer decide prima di scegliere i bersagli se usare una Birra per raddoppiare un colpo.', 'Vulture Sam guadagna due punti vita per ogni eliminato, se lui stesso resta in gioco.', 'Suzy Lafayette guadagna i due punti vita anche quando il turno finisce per la Dinamite, se tra i dadi non ci sono Mirini.', 'Chi viene eliminato dalla propria Dinamite non applica gli altri dadi.', 'Se con un Mirino c\'è un solo bersaglio possibile, il colpo parte da solo.'))
cap('Sullo schermo e online',
 H('TV e telefoni'), P('Scegli «TV e telefoni, online» e inquadra il codice QR: ognuno vede sul telefono il suo ruolo segreto, i dadi e i pulsanti. La TV fa da tavolo. Chi è lontano entra con lo stesso codice.'),
 H('Salvataggio'), P('La partita si salva da sola a ogni mossa, sul dispositivo e in rete: dal menu si riprende dove era rimasta.'),
 H('Il computer'), P('I giocatori del computer non conoscono i ruoli nascosti: si fanno un\'idea guardando chi spara a chi e chi offre da bere a chi.'))
cap('Consigli',
 H('Sceriffo'), L('Hai due punti vita in più, ma non sprecarli: le Birre dei Vice arrivano solo se qualcuno le tira.', 'Guarda chi, potendo scegliere, spara a te.'),
 H('Vice'), L('Una Birra allo Sceriffo dice chi sei meglio di qualunque discorso.'),
 H('Fuorilegge'), L('Chi siede lontano dallo Sceriffo cerchi la Gatling Gun: colpisce a ogni posto.', 'Poche frecce nel mucchio e tante davanti allo Sceriffo? Tira ancora.'),
 H('Rinnegato'), L('Cura lo Sceriffo all\'inizio e tienilo in vita fino al duello finale.'),
 H('Per tutti'), L('Con due Dinamiti fermarsi è spesso la scelta giusta.', 'Conta le frecce rimaste nel mucchio prima di ritirare.', 'Due Gatling e tante frecce davanti: vale la pena di rischiare la terza.'))
json.dump(R, open(os.path.join(q, 'dati/regolamento_dadi.json'), 'w'), ensure_ascii=False, indent=0)
print(len(R), 'capitoli')
