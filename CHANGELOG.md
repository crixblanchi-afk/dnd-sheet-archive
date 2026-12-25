# Changelog

## Modifiche non ancora rilasciate

- Rimossa la sincronizzazione sperimentale con BOOX Picco. Al primo avvio
  l’app elimina i dati locali di abbinamento e le ricevute degli scambi.
  Le schede e la cronologia restano in archivio.
- La vista D&D a nove sezioni ora si chiama **Compatta**. Mantiene i commenti,
  il lanciadadi, la gittata e le munizioni. Se era già selezionata, resta attiva.
- Rimossi i temi **E-Ink** ed **E-Ink a colori**. Chi li usava passa a
  **Sistema** e può scegliere un altro tema dal menu **Aspetto**.

## 1.6.0-rc.10 — 2026-12-16

- In **Visualizzazione scheda** trovi la nuova vista **Picco** per D&D 5e. Le nove sezioni usano gli stessi dati delle altre viste. Puoi provarla anche senza il lettore.
- Tocca il titolo in basso per aprire l’indice. In **Magia** puoi scegliere il livello o usare le frecce per passare tra i livelli compilati.
- Tieni premuto un campo o una casella per aggiungere, modificare o rimuovere un commento. Un puntino segnala i commenti, leggibili anche a scheda bloccata.
- Tocca il **d20** nella barra inferiore per lanciare i dadi. Ogni risultato resta visibile per 20 secondi e il totale si aggiorna a ogni tiro e alla scadenza.
- In **Attacchi** puoi inserire gittata e munizioni. Questi dati si sincronizzano anche con il lettore. Su Android la connessione Bluetooth LE usa una priorità ridotta durante le pause tra i trasferimenti.

La sincronizzazione con il BOOX Picco resta sperimentale e richiede un firmware compatibile. Le prove sul dispositivo fisico sono ancora da completare.

## 1.6.0-rc.9 — 2026-12-13

- Su **Android** puoi associare un **BOOX Picco** via Bluetooth LE dalle impostazioni del selettore e scegliere la scheda da sincronizzare.
- Puoi modificare la scheda sul Picco anche con l’app chiusa. Per sincronizzare le modifiche riapri il selettore sul telefono e la scheda sul Picco.
- Se modifichi lo stesso campo sui due dispositivi, puoi scegliere quale valore conservare. Sul telefono puoi annullare l’ultimo invio se i campi interessati non sono cambiati nel frattempo.

Il supporto Picco è sperimentale e richiede il firmware CrossPoint privato compatibile. Le prove sul dispositivo sono ancora da completare. Per la prima prova usa una scheda di esempio. I dati sulla SD sono in chiaro.

## 1.6.0-rc.8 — 2026-12-12

- Nelle viste verticali di **Daggerheart** le carte selezionate si leggono
  una sotto l’altra, anche nella gestione delle carte. Il catalogo resta a griglia.
- **Equip e Zaino** riunisce equipaggiamento, oro e inventario in una sola sezione.
- In **E-Ink** ed **E-Ink a colori** i pannelli hanno sfondi grigi più marcati
  e bordi neri. Aumenta anche il contrasto dei campi ombreggiati e degli sfondi
  delle pagine originali.

## 1.6.0-rc.7 — 2026-12-12

- **Istantanea** mantiene il foglio fermo durante lo swipe e cambia pagina
  al rilascio, senza animazione, in entrambe le viste a pagine.
- Nelle viste verticali di **D&D** gli incantesimi seguono le abilità.
- In **Daggerheart**, Salute e Tratti formano un’unica sezione seguita
  dalle carte. L’oro si trova in cima allo Zaino, sopra l’inventario.
- Le 269 carte si adattano alla lunghezza del testo. L’anteprima permette
  di tornare alla carta originale e la stampa PDF rimane invariata.
- Il catalogo conserva la posizione della scheda e lascia spazio alle carte
  anche con la tastiera aperta. Il filtro **Tutte** azzera dominio e livello
  specifico. I contatori richiedono un solo passaggio sul catalogo.
- Il Vault e la scheda verticale conteggiano gli stessi slot Stress anche
  quando si segna uno slot aggiuntivo dalla vista PDF.

## 1.6.0-rc.6 — 2026-12-12

- Nuova vista **Verticale a pagine** per D&D e Daggerheart. Scorri
  lateralmente per cambiare sezione o tocca il titolo nella barra compatta.
  In entrambe le viste verticali, tieni premuto un titolo per nascondere o
  ripristinare la sezione senza perdere i dati. La scelta dura fino alla
  chiusura della scheda.
- Nuovi temi **E-Ink** e **E-Ink a colori**, pulsante per lo schermo intero
  e quattro velocità di cambio pagina, inclusa la transizione istantanea.
- **D&D 5e** mostra gli slot totali e usati sulla riga del livello degli
  incantesimi anche quando l’elenco è chiuso.
- **Daggerheart** filtra le carte Dominio per livello e conta le scelte extra
  dei Tier. Dopo cinque carte nel Loadout, le successive entrano nel Vault.
  Il richiamo consente di scambiare carte e segnare lo Stress automaticamente,
  con un’opzione gratuita per il riposo o una carta appena acquisita.
- Carte più compatte e suggerimenti sull’uso di Hope per ciascuna classe
  nelle due viste verticali di Daggerheart.

## 1.6.0-rc.5 — 2026-11-26

- Supporto completo alle schede **Daggerheart**: alla creazione di un nuovo
  personaggio è possibile scegliere tra **D&D 5e** e **Daggerheart** con tutte
  le 9 classi ufficiali (più scheda generica, schede Druid Beastform e Ranger
  Companion) e compilare i campi su tutte le viste (**A pagine**,
  **A scorrimento** e **Verticale**), inclusi i checkbox mano sinistra/destra
  sulle armi e l'export PDF con le card selezionate.
- Pagina dedicata **Card** per Daggerheart con catalogo completo di 269 card
  (Ancestry, Community, Subclass, Domain) ricercabile e filtrabile per classe,
  categoria, dominio e livello, gestione Loadout/Vault e anteprima ingrandibile.
- Vista **Verticale** rifinita per Daggerheart: HP/Stress iniziali per classe
  con slot massimi regolabili (`− / +`), `Evasion` + `Armor Score` + `Armor
  Slots` su una riga, barra Gold compatta, inventario multiriga, sezioni
  collassabili, card selezionate sopra lo zaino con zoom al tocco e pulsante
  `Modifica`.
- **Tiro duale (2d12 · Hope + Fear)** nel selettore dadi per le schede
  Daggerheart, con esito automatico (`con Hope`, `con Fear`, `Critico!`) e
  supporto all'aggiunta di dadi extra (es. `d6` di Vantaggio).

## 1.6.0-rc.4 — 2026-11-25

- Scorrimento a 120 Hz nella vista **Verticale** su Impeller (Vulkan):
  sostituito `SingleChildScrollView + Column` con `CustomScrollView` e
  `SliverList.builder` lazy a 29 blocchi (mantenendo in scena solo i blocchi
  visibili invece dell'intera scheda), convertiti i tratti interni delle
  cornici in `drawRect`/`drawRRect` con `StrokeJoin.bevel`, tracciamento della
  sezione attiva in O(1) via `layoutOffset`, uniti i `GestureDetector` annidati
  dei campi e aggiunto fast-path plain text senza parsing markdown.

## 1.6.0-rc.3 — 2026-11-25

- Prestazioni dello scorrimento nella vista **Verticale**: aggiunti
  `RepaintBoundary` per sezione, blocco e barra di navigazione, marcati
  `isComplex` i `CustomPaint` delle cornici, sostituito `InkWell` con
  `GestureDetector` nei campi (niente ripple/focus extra al tocco di drag),
  rimossi gli `IntrinsicHeight`, messe in cache le posizioni delle sezioni per
  la barra superiore e la colonna durante l'animazione della tastiera.

## 1.6.0-rc.2 — 2026-11-25

- Grafica della vista **Verticale** allineata allo stile della scheda D&D 5e:
  carta piena con vassoi ombreggiati, riquadri a doppio filo d'inchiostro con
  angoli intagliati e didascalie in basso, nastro per il nome, scudo araldico
  CA, cartigli caratteristica con ovale sporgente per il modificatore, stemmi
  per Ispirazione/Competenza/Percezione passiva, traccia collegata per i tiri
  salvezza contro morte, placche monete e intestazioni incantesimi a losanga.

## 1.6.0-rc.1 — 2026-11-25

- Preferenza di visualizzazione persistente: la scelta della modalità della scheda
  (**A pagine**, **A scorrimento**, **Verticale**) viene salvata localmente sul
  dispositivo e ripristinata ai riavvi successivi.
- Nuova vista **Verticale** per smartphone: riorganizza l'intera scheda in una
  colonna verticale a sezioni con barra di salto rapido (`Identità`,
  `Combattimento`, `Caratteristiche`, `Abilità`, `Tratti & Zaino`, `Storia`,
  `Incantesimi`), schede espandibili per i livelli di incantesimo e pieno
  supporto a temi, markdown inline, maestria, immagini, note e blocco scheda.

## 1.5.1 — 2026-11-22

- Navigazione a pulsanti nella vista «A pagine»: aggiunti in basso a destra i
  comandi «Pagina precedente» e «Pagina successiva» con indicatore di pagina
  (`1 / 3`) e cambio istantaneo senza animazione di scorrimento, pensati per
  schermi E-Ink e uso con puntatore/mouse.

## 1.5.0 — 2026-10-18

- Il menù «Aspetto» è un elenco di temi: Chiaro, Scuro, Chiaro colorato,
  Scuro colorato e Sistema. Nei temi colorati grassetto e corsivo dei campi
  sono leggermente tinti — bordeaux, blu e prugna per entrambi sulla carta
  chiara; rosa antico, celeste e lilla su quella scura — mentre carta,
  inchiostro e testo normale restano quelli del tema di base. Il tema scelto
  in precedenza viene conservato.
- Batteria: con l'app in background il sync automatico ogni cinque minuti si
  ferma, e riparte al ritorno in primo piano. Andando in background parte un
  solo sync invece di due richieste identiche a Drive.

## 1.4.0 — 2026-10-14

- Modifica contemporanea più resiliente: le copie di una scheda si uniscono
  campo per campo, con un orologio per ogni campo, commento, nome e blocco.
  Due dispositivi che modificano campi diversi conservano entrambe le
  modifiche invece di perdere quelle di chi ha salvato per primo. Gli orologi
  non tornano mai indietro rispetto all'ultima modifica ricevuta, così un
  dispositivo con l'orologio indietro non perde le proprie.
- Il sync non sovrascrive più il backup su Drive: carica un file nuovo e
  cancella soltanto quelli che ha già unito. Due dispositivi che sincronizzano
  insieme lasciano due file, riuniti al giro successivo, invece di cancellare
  l'uno le modifiche dell'altro.
- Il sync automatico riceve le modifiche fatte altrove anche senza modifiche
  locali: ogni cinque minuti, al ritorno in primo piano e all'apertura di una
  scheda, con una sola richiesta leggera quando non è cambiato niente. Un
  backup che contiene già tutto non viene ricaricato.
- Corretta la perdita di un'immagine appena scelta: se un sync cadeva prima
  dell'autosalvataggio della scheda, la raccolta delle immagini orfane la
  cancellava. Le immagini nuove ora hanno un giorno di tregua.
- Su desktop, chiudere la finestra salva la scheda aperta e spedisce le
  modifiche in sospeso prima di uscire.
- Su Linux e Windows l'archivio passa dalla cartella Documenti a quella dei
  dati dell'app, con spostamento automatico al primo avvio; una seconda
  istanza dell'app viene rifiutata invece di corrompere l'archivio.
- Un record danneggiato non blocca più l'elenco e il sync delle altre schede.
- Avvio: errore dettagliato e pulsante «Riprova» se l'archivio non si apre.
- Export PDF: un'immagine condivisa da più schede viene incorporata una volta.
- CI: una build Android di release senza chiave di firma fallisce invece di
  produrre un APK firmato con la chiave di debug.
- Scheda più fluida durante l'animazione della tastiera e il
  ridimensionamento della finestra: le pagine non vengono più ricostruite a
  ogni fotogramma — prima erano più di cento campi per fotogramma nella vista
  a pagine e più di trecento in quella a scorrimento, ora nessuno.
- Vista a pagine: le pagine già viste restano vive e quella accanto viene
  preparata a gesto fermo, quindi lo swipe non costruisce più duecento campi
  nel fotogramma in cui parte. L'artwork delle tre pagine viene precaricato.
- Digitazione più leggera nei campi lunghi: l'adattamento del carattere parte
  dalla dimensione trovata per il testo precedente e di solito si chiude con un
  solo layout invece di dodici.

Build: **9**. Verifiche: **169 test** e analisi statica. I pacchetti Android,
Linux x86_64 e ARM64, Windows e Web vengono creati da GitHub Actions.
Restano da verificare su dispositivi reali il sync contemporaneo, la chiusura
della finestra desktop e la fluidità durante l'apertura della tastiera Android.

## 1.3.1 — 2026-10-13

- Tema scuro con l'artwork della scheda precalcolato invece di filtrato a
  ogni fotogramma: via i due `ColorFiltered` annidati che imponevano due
  `saveLayer` a piena pagina — sei, con le tre pagine della vista a
  scorrimento. Ritratto e simbolo conservano i colori originali.
- Carta scura più calda e grassetto distinguibile dal testo normale, in linea
  con l'artwork precalcolato.
- Zoom sotto il 100% letto correttamente: la scala viene applicata anche
  all'asse Z, che `InteractiveViewer`, le scrollbar e il vincolo orizzontale
  leggono come massimo dei tre. Prima, rimpicciolendo, la scheda si appoggiava
  al bordo sinistro e il trascinamento le si opponeva.
- Scrollbar della scheda ridisegnate invece che ricostruite, e comandi di zoom
  che non si ricostruiscono più a ogni fotogramma di trascinamento.
- Adattamento alla larghezza che non ricostruisce le tre pagine con tutti i
  loro campi solo per cambiare l'icona di un pulsante.
- Misure del testo condivise fra le caselle: tornare su una pagina già vista o
  cambiare modalità non rimisura di nuovo tutti i campi.
- Ritratto e simbolo non vengono più ridecodificati a ogni ritorno sulla
  pagina.

Build: **8**. Verifiche: **145 test**, analisi statica e build Web e Windows
sulla pull request; anteprime delle tre pagine scure controllate prima del
rilascio. I pacchetti di release vengono creati da GitHub Actions.

## 1.3.0 — 2026-10-13

- Immagini conservate una sola volta per contenuto, fuori dalla scheda, e
  condivise fra le sue versioni e il backup: una scheda illustrata non pesa più
  dieci volte la propria immagine. Ricodifica in JPEG quando non ci sono
  trasparenze da preservare.
- Backup Drive nel formato 2, con le immagini in un elenco a parte; i backup
  nel formato 1 vengono convertiti al primo sync e le schede già salvate
  migrano al primo avvio.
- Serializzazione e lettura del backup spostate in un isolate: il sync non
  blocca più l'interfaccia mentre prepara fino a 20 MB di archivio.
- Il sync aggiorna soltanto i record cambiati invece di riscrivere l'intero
  archivio locale, riducendo la finestra in cui un'interruzione poteva lasciarlo
  incompleto.
- Token di refresh Google su desktop nel portachiavi del sistema, con riserva
  su file ristretta al proprietario e migrazione automatica.
- Archivio escluso dal backup automatico di Android, conservato nel
  trasferimento diretto verso un nuovo dispositivo.
- Avanzamento per scheda durante l'esportazione PDF di più personaggi.
- Digitare il nome non ricostruisce più tutti i campi della pagina, e
  l'artwork della scheda viene decodificato alla densità dello schermo.
- Workflow di release con action fissate al commit; rimosso il workflow di
  diagnostica che firmava con la chiave di release.

Attenzione: il formato 2 del backup non è leggibile dalle versioni precedenti,
che si fermano con un messaggio senza toccare i dati. Vanno aggiornati tutti i
dispositivi che condividono lo stesso archivio Drive.

Build: **7**. Verifiche: **141 test**, analisi statica e build Linux, Web e
Android verificate in locale; i pacchetti di release vengono creati da GitHub
Actions.

## 1.2.1 — 2026-10-11

- Ripristinata la scelta fra vista a pagine e vista a scorrimento dal menu
  Visualizzazione scheda.
- Pagine sfogliabili con swipe orizzontale, senza barra inferiore né zoom,
  adattate all'intera area disponibile mantenendo le proporzioni del foglio.
- Vista continua con pan, zoom, adattamento alla larghezza e scrollbar.
- Modifiche, blocco e ultima pagina sfogliata conservati al cambio modalità.
- Spostamento del campo sopra la tastiera corretto anche con zoom al 50% e al
  200%; eliminati i salti verso campi precedenti dopo la perdita del focus.

Build: **6**. Verifiche: **118 test**, analisi statica e build Web e Windows
sulla pull request.

## 1.2.0 — 2026-10-11

- Visualizzazione della scheda una pagina alla volta, con frecce precedente e
  successiva e indicatore del numero di pagina.
- Fogli adattati automaticamente allo spazio disponibile, senza zoom né
  scorrimento; modifiche e stato di blocco conservati al cambio pagina.
- Comandi di navigazione disponibili anche sopra la tastiera aperta.
- Margini proporzionali quando resta poca altezza, così la pagina e il campo
  attivo rimangono visibili anche in una finestra bassa con la tastiera aperta.
- Lanciadadi nascosto temporaneamente nelle viste compatte, conservando il suo
  stato e ripristinandolo quando torna disponibile lo spazio necessario.

Build: **5**. Verifiche: **114 test**, analisi statica e build Web e Windows
sulla pull request.

## 1.1.0 — 2026-10-01

- Esportazione dalla lista di una, più o tutte le schede in un PDF compilabile,
  con tre pagine per personaggio, valori indipendenti, immagini, note e competenze.
- Esportazione diretta dal menu della singola scheda, salvataggio su desktop e
  Android e download sul Web.
- Tema chiaro, scuro o di sistema, con scelta persistente e colori adattati anche
  alla scheda.
- Il comando Indietro chiude prima la tastiera, senza uscire subito dalla scheda.
- Aggiornamenti da Drive nelle schede aperte senza perdere le modifiche locali;
  le schede eliminate da remoto non vengono ricreate dall'editor.
- Nome del personaggio coerente fra elenco e campi della scheda, anche dopo una
  rinomina o un ripristino dalla cronologia.
- Consenso Google su desktop limitato a due minuti e cancellazione dei tentativi
  abbandonati, con possibilità di riprovare senza riavviare l'app.
- Backup Drive limitato a 20 MB in upload e download, con controlli sulla sessione
  di accesso prima di modificare l'archivio o pubblicare il backup.

Build: **4**. Verifiche: **112 test**, analisi statica e build Web; controllo dei
campi e dell'aspetto dei PDF esportati anche dopo una modifica.
