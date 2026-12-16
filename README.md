# D&D Sheet Archive

Archivio Flutter per schede personaggio D&D 5e, disponibile su Android, Linux,
Windows e Web.
I dati vengono salvati localmente e possono essere sincronizzati manualmente
con Google Drive dal menu cloud nella schermata principale.

Dopo il primo accesso Google, le modifiche in sospeso vengono sincronizzate
automaticamente ogni cinque minuti, quando l'app passa in background e quando
si chiude una scheda. Sui target che supportano l'accesso silenzioso, la
sessione viene ripristinata agli avvii successivi e il sync riparte anche per le
modifiche rimaste in sospeso.

La cronologia conserva al massimo 10 versioni per personaggio. Le chiusure e i
blocchi avvenuti entro 24 ore dal primo snapshot automatico aggiornano quello
stesso snapshot invece di crearne uno nuovo; passata la finestra si riparte con
una versione nuova.

Il pulsante **Visualizzazione scheda**, in alto, permette di scegliere **A pagine**,
**A scorrimento**, **Verticale**, **Verticale a pagine** e, per D&D, **Picco**.
La scelta viene ricordata sul dispositivo. La
vista a pagine usa tutto lo spazio disponibile, senza zoom né barra inferiore:
uno swipe orizzontale gira il foglio. La vista a scorrimento mostra i tre fogli
in una colonna continua e offre zoom, adattamento alla larghezza e barre di
scorrimento. La vista verticale riorganizza l'intera scheda in sezioni impilate
pensate per lo smartphone, con barra di salto rapido e incantesimi raggruppati
per livello. In **Verticale a pagine** ogni sezione occupa una pagina che si
può scorrere in verticale. Per cambiare sezione, tocca il titolo nella barra
o scorri lateralmente. In entrambe le viste verticali, tieni premuto il titolo
nella barra per disattivare o riattivare la sezione. La scelta vale finché
la scheda resta aperta e conserva tutti i dati.

**Picco** riprende le nove sezioni del lettore e usa gli stessi dati delle
altre viste. Tocca il titolo in basso per aprire l’indice, scorri lateralmente
per cambiare sezione o usa le frecce. In **Magia** le frecce passano anche
dai livelli compilati. Tocca **T** per i trucchetti o un numero per il livello.
Tocca un campo per aprirlo. Tieni premuto un campo o una casella per
aggiungere, modificare o rimuovere un commento. Un puntino segnala i commenti
presenti, che puoi leggere anche a scheda bloccata. Il d20 apre i
dadi nella barra inferiore. Ogni risultato resta visibile per 20 secondi e
i tiri ancora visibili si sommano. Se hai scelto Picco, le schede Daggerheart
si aprono in **Verticale a pagine**.

Nelle modalità a pagine, il tachimetro imposta la velocità di transizione
da istantanea a lenta. Con **Istantanea** il foglio resta fermo durante lo
swipe e cambia al rilascio, senza fotogrammi intermedi. La preferenza resta
sul dispositivo. Il menu **Aspetto**
include **E-Ink** e **E-Ink a colori**. Il pulsante **Schermo intero** nasconde
le barre di sistema fino alla disattivazione o alla chiusura della scheda.

In Daggerheart, tocca **HOPE** nelle viste verticali per leggere l’abilità
della classe. Dopo **Salute e Tratti** trovi **Card**, con le carte una sotto
l’altra. **Equip e Zaino** riunisce equipaggiamento, oro e inventario.
Le carte si adattano
all’altezza del testo. Nell’anteprima, **Carta originale** mostra anche
il logo e i simboli della versione da stampa. Il catalogo filtra le carte Dominio per livello del personaggio
e tiene conto delle scelte extra segnate nei Tier. Le prime cinque carte
Dominio entrano nel Loadout e le successive nel Vault. Dall’anteprima puoi
richiamare una carta, scegliere quale sostituire e segnare automaticamente
lo Stress. Se sei in riposo o hai appena acquisito la carta al passaggio
di livello, scegli il richiamo gratuito.

Cambiare modalità conserva le modifiche ai campi, che vengono
salvate automaticamente.

La seconda pagina ospita due riquadri per immagini: il ritratto del personaggio
e il simbolo in “Allies & Organizations”. Si riempiono con un tocco e si
svuotano con una pressione prolungata.

Le immagini non vengono salvate dentro la scheda: l'archivio le tiene a parte,
indirizzate per contenuto, e la scheda ne conserva soltanto il riferimento. Una
stessa immagine occupa quindi un posto solo, per quante versioni della scheda la
mostrino. Ognuna viene ridotta al proprio riquadro al doppio della risoluzione —
quanto basta a disegnarla nitida — e ricodificata in JPEG, tranne quando ha
trasparenze da conservare, come il fondo ritagliato di un simbolo: in quel caso
resta PNG. Viene rifiutato soltanto un file sorgente oltre i 32 MB. Un'immagine
che nessuna scheda e nessuna versione cita più lascia l'archivio da sola.

Il backup completo su Drive ha un limite di 20 MB, uguale per caricamento e
download. Se l'archivio lo supera, il caricamento viene interrotto con un
messaggio: le schede locali e il backup già presente su Drive restano
conservati. Riduci le immagini o il numero di schede prima di riprovare.

Il nome nell'elenco e i campi nome nelle due pagine della scheda restano
sincronizzati, anche quando si usa il comando **Rinomina**.

Nell'elenco, il pulsante **Esporta schede in PDF** permette di selezionare una
o più schede, oppure tutte. Il PDF contiene tre pagine per personaggio e
mantiene i campi di testo e le caselle compilabili, con valori indipendenti
fra le schede. Include anche ritratto, simbolo, competenze e note dei campi;
anche le schede bloccate nell'app vengono esportate come moduli editabili.
Il menu della singola scheda offre **Esporta PDF** per esportarla direttamente.
Su desktop e Android si sceglie dove salvare; sul Web parte il download.

Il menu **Aspetto**, disponibile nell'elenco e nella scheda, permette di scegliere
**Chiaro**, **Scuro** o **Sistema**. La scelta viene ricordata sul dispositivo.
Il tema scuro adatta anche la carta, le cornici, le etichette, i campi e gli
indicatori della scheda: ritratto e simbolo mantengono i colori originali. La
versione scura dell'artwork è un asset a parte, generato in anticipo da
`scripts/generate_dark_artwork.py` (serve Pillow, NumPy e PyMuPDF): filtrarla a
ogni fotogramma costava due passaggi fuori schermo per pagina. Se cambiano la
palette scura o le pagine di partenza, i PNG vanno rigenerati con quello
script.

## BOOX Picco via Bluetooth LE (sperimentale)

Servono Android e la patch privata CrossPoint. Prima di migrare sincronizza
con la versione precedente e conserva entrambe le copie SD.
Elimina il vecchio file di accesso `/picco.txt` dopo l’ultimo scambio.
Per la prima prova usa una scheda fittizia. L’abbinamento non richiede una rete o un cavo.

1. Sul Picco apri **File Transfer → D&D / Daggerheart → Sync Bluetooth**.
2. In **Impostazioni** del selettore Android scegli la scheda. Abilita
   **Consenti modifiche dal Picco** per lo scambio bidirezionale.
   Tocca **Associa via Bluetooth**. Autorizza i dispositivi nelle vicinanze
   (posizione fino ad Android 11). Inserisci il PIN entro 90 secondi.
3. Conferma solo se il secondo codice, preceduto da #, coincide sui due
   schermi. Per rivederlo tocca **Sync Bluetooth**. Se una vecchia associazione
   impedisce il collegamento, dimentica il Picco nelle impostazioni Android e
   ripeti l’abbinamento. Il lettore riconosce un telefono alla volta.
4. Con il selettore aperto Android tenta la riconnessione automatica.
   Il lettore verifica le modifiche dopo sette secondi di inattività.
   Durante la modifica classica sul telefono lo scambio viene sospeso.
   Puoi chiudere l’app e giocare sul Picco. Per riprendere la sincronizzazione
   riapri il selettore e lascia aperta la scheda sul Picco.
   L’asterisco indica modifiche in attesa.

La patch gestisce un personaggio alla volta. D&D include i tre fogli,
i commenti e due miniature monocromatiche. Il collegamento GATT usa
autenticazione e cifratura Bluetooth. I file SD sono in chiaro.
Disattivare la sincronizzazione lascia intatti i file e l’abbinamento di sistema.
Il voltapagina Bluetooth è sospeso durante l’uso della scheda.

Sfoglia con le frecce o un gesto laterale. Il tasto centrale apre l’indice.
Tocca un campo per scrivere, tieni premuta una vocale e tocca l’accento.
Per i testi lunghi apri la lettura e usa **Aa** per modificare. Oltre 4096
byte UTF-8 il testo è consultabile. La risposta completa deve rientrare
in 96 KiB. Sincronizza prima di superare 128 modifiche o 23 KiB in coda.
I dati restano sulla SD dopo la revoca. Non usare il vecchio firmware
con file SD del nuovo formato. In Daggerheart sono disponibili PF segnati,
Stress, Hope e armatura usata. Le schede bloccate restano in sola lettura.

In **Attacchi** ogni riga mostra nome e bonus sopra, danni e tipo, gittata e
munizioni sotto. Tocca un valore per vedere il nome del campo nell’editor.
Gittata e munizioni sono campi aggiuntivi dell’archivio, assenti nel PDF. **Note su attacchi e incantesimi** è lo
stesso campo di testo libero sotto le tre righe nella prima pagina del PDF.
Con versioni dell’app prive dei sei campi aggiuntivi, il Picco li conserva
sulla SD fino alla prima sincronizzazione in scrittura con l’app aggiornata.

Ogni invio conserva un identificativo fino alla conferma. Se cambiano risorse
diverse, i valori vengono uniti. Se cambia la stessa risorsa il lettore chiede
quale valore conservare. Tocca due volte la scelta per confermarla. Se manca
una risorsa, ripristina sul telefono anche il relativo limite prima di
riprovare. **Annulla ultimo invio dal Picco** ripristina i campi interessati
solo se le rispettive revisioni sono ancora quelle dell’invio.

Prima di cambiare personaggio verifica che il Picco non mostri l’asterisco.
Archivia insieme `/.picco-a.json` e `/.picco-b.json` fuori dalla SD prima di
associare una nuova scheda. Se la verifica di scrittura fallisce, esci e
riapri la schermata per rileggere i file. Prima di recuperare una copia
precedente conserva entrambi i file. Il recupero può perdere l’ultima modifica.

### Prove locali

Apri `tools/picco/index.html` in Chromium per simulare telefono e lettore
con dati fittizi. La prova nel browser usa la memoria locale del profilo.
La scelta di sommare le variazioni è disponibile solo nella simulazione.

Sul Picco e nel simulatore, l’icona del **d20** permette di tirare d4, d6, d8, d10,
d12, d20 e d100. In Daggerheart, **Dualità** tira insieme i due d12 di
Speranza e Paura. Il selettore sostituisce la barra di navigazione. Tocca
più dadi per sommarli, fino a 12. Ogni risultato scade dopo 20 secondi.
Tocca × per chiudere la barra o un risultato per azzerare i tiri. I tiri
restano locali e non modificano la scheda.

Nel simulatore D&D, sfoglia le pagine in orizzontale con un gesto o con
← e →. **☰** apre l’indice. Tocca un campo per scrivere con la tastiera
a schermo e un cerchio per cambiare la spunta. Tieni premuta una vocale
per mostrare gli accenti. Rilascia sul tasto per la variante principale
oppure sulla lettera desiderata. Tocca due volte ⇧ per bloccare le maiuscole.
Le modifiche all’esempio
restano nella cronologia locale. Solo PF, PF temporanei e slot dei primi
due livelli si sincronizzano con la scheda classica simulata.

Con **Apri JSON** puoi modificare una copia temporanea di una scheda o
di un archivio. Usa **Scarica copia** prima di uscire. Le schede bloccate
restano in sola lettura. Il prototipo completo gira nel browser e non
cambia il firmware del Picco.

Dopo una modifica a `vertical_sheet_schema.dart`, rigenera lo schema con
`dart tools/picco/generate_schema.dart` dalla radice del progetto.
Per eseguire i test usa `node --test tools/picco/*.test.js` e
`flutter test test/picco_test.dart`.

Per la prova tra l’attività C++ e il codice Flutter, prepara la patch
privata nella cartella accanto al progetto. Con Flutter e un compilatore C++20
nel PATH esegui `./tools/picco/bridge.sh`. Lo script accetta anche tre
percorsi opzionali, in ordine, per il repository della patch, la cartella
CrossPoint con la patch applicata e i sorgenti di ArduinoJson 7.4.2.
Usa un database in memoria, un canale simulato e una SD simulata. Verifica
il recupero dopo la perdita di una conferma e la risoluzione di un conflitto.

## Sincronizzazione Google Drive

Il sync usa un file JSON nello spazio privato `appDataFolder` e richiede
soltanto lo scope OAuth `drive.appdata`. Il backup è nel formato 2, che porta le
immagini in un elenco a parte invece di ripeterle dentro ogni scheda e ogni
versione; i backup nel formato 1 vengono letti e convertiti al primo sync. Una
versione dell'app che non conosce il formato 2 si fermerà con un messaggio senza
toccare i dati, quindi i dispositivi vanno aggiornati tutti. Le schede e le
versioni vengono unite per UUID. Le cancellazioni vengono sincronizzate e non
fanno ricomparire dati provenienti da un dispositivo non aggiornato; la traccia
di una cancellazione resta nel backup per 90 giorni, così l'elenco non cresce
all'infinito.

Le copie della stessa scheda si uniscono campo per campo: ogni campo, commento,
nome e blocco ricorda quando è cambiato l'ultima volta, e prevale la modifica
più recente di ciascuno. Due dispositivi che modificano campi diversi della
stessa scheda, anche offline, ritrovano entrambe le modifiche; sullo stesso
campo vince l'ultima. Una modifica fatta dopo aver ricevuto quella di un altro
dispositivo resta la più recente anche se l'orologio locale è indietro. Le
schede salvate da versioni precedenti, senza orologi per campo, si uniscono
come prima, sull'intera scheda, finché non vengono modificate.

Drive non permette scritture condizionate, quindi il sync non sovrascrive mai
un backup: scarica e unisce tutti quelli presenti, carica il risultato come
file nuovo e poi cancella quelli che ha unito. Due dispositivi che
sincronizzano nello stesso momento lasciano due file, che il sync successivo
riunisce senza perdere niente. Un backup aggiornato sul posto da una versione
precedente dell'app dopo il download non viene cancellato. Un backup che
contiene già tutto non viene ricaricato.

Il sync automatico riceve anche le modifiche fatte altrove, non solo invia le
proprie: gira ogni cinque minuti, quando l'app torna in primo piano e quando si
apre una scheda. Se la versione del backup non è cambiata dall'ultimo sync si
ferma dopo una sola richiesta leggera. Su desktop, chiudere la finestra salva
la scheda aperta e spedisce le modifiche in sospeso prima di uscire.

Una scheda aperta riceve gli aggiornamenti da Drive conservando le modifiche
locali ancora da salvare. Il salvataggio applica solo i campi modificati nella
sessione: se lo stesso campo viene cambiato anche da remoto, prevale la
modifica locale esplicita. Un personaggio eliminato da remoto non viene
ricreato da un editor rimasto aperto.

Su Linux e Windows l'archivio locale vive nella cartella dei dati dell'app
(`~/.local/share/…` su Linux, `%APPDATA%\…` su Windows), non più in Documenti,
dove OneDrive o altri client di sync potevano toccarlo durante la scrittura:
al primo avvio viene spostato. Una seconda finestra dell'app sullo stesso
archivio viene rifiutata, perché le due si sovrascriverebbero le modifiche.

Su desktop il token di refresh viene affidato al portachiavi del sistema —
libsecret su Linux, Credential Manager su Windows. Dove non c'è un servizio di
portachiavi raggiungibile resta la riserva su file, nella cartella di supporto
dell'app, leggibile soltanto dal proprietario; un token lasciato lì da una
versione precedente viene spostato nel portachiavi al primo avvio utile.

Su Linux e Windows il consenso Google scade dopo due minuti se non viene
completato nel browser. Il tentativo viene chiuso e si può riprovare dal menu
cloud senza riavviare l'applicazione.

Configurazione Google Cloud:

1. Crea un progetto nella [Google Cloud Console](https://console.cloud.google.com/).
2. Abilita la **Google Drive API** e configura la schermata consenso OAuth.
3. Per il Web crea un client OAuth “Applicazione web” e registra le origini
   JavaScript usate, ad esempio `http://localhost:7357`.
4. Per Android registra anche un client OAuth Android per il package
   `com.example.dnd_sheet_archive` e gli SHA-1 delle chiavi debug/release. Crea
   inoltre un client OAuth Web da usare come server client ID.
5. Per Linux crea un client OAuth di tipo “App desktop”. Il flusso apre il
   browser predefinito e riceve l'autorizzazione su una porta locale temporanea.

Avvio Web:

```sh
flutter run -d chrome --web-hostname localhost --web-port 7357 \
  --dart-define=GOOGLE_WEB_CLIENT_ID=CLIENT_ID_WEB.apps.googleusercontent.com
```

Avvio Android:

```sh
flutter run -d DEVICE_ID \
  --dart-define=GOOGLE_SERVER_CLIENT_ID=CLIENT_ID_WEB.apps.googleusercontent.com
```

Avvio Linux:

```sh
mkdir -p ~/.config/dnd_sheet_archive
printf '%s\n' \
  'GOOGLE_WEB_CLIENT_ID=CLIENT_ID_WEB.apps.googleusercontent.com' \
  'GOOGLE_DESKTOP_CLIENT_ID=CLIENT_ID_DESKTOP.apps.googleusercontent.com' \
  'GOOGLE_DESKTOP_CLIENT_SECRET=CLIENT_SECRET_DESKTOP' \
  > ~/.config/dnd_sheet_archive/google_oauth.env
chmod 600 ~/.config/dnd_sheet_archive/google_oauth.env
./scripts/run_linux.sh
```

Lo script seleziona il target desktop Linux e legge la configurazione OAuth da
`~/.config/dnd_sheet_archive/google_oauth.env`, che non viene salvato nel
repository. Eventuali opzioni aggiuntive di `flutter run` possono essere
passate in coda al comando.

Build AppImage:

```sh
./scripts/build_appimage.sh
```

Build AppImage ARM64 da una macchina x86_64 con Docker:

```sh
./scripts/build_appimage_arm64.sh
```

Avvio Windows da PowerShell:

```powershell
flutter run -d windows `
  --dart-define="GOOGLE_DESKTOP_CLIENT_ID=CLIENT_ID_DESKTOP.apps.googleusercontent.com" `
  --dart-define="GOOGLE_DESKTOP_CLIENT_SECRET=CLIENT_SECRET_DESKTOP"
```

Lo script crea una build release, prepara l'AppDir, include le dipendenze
native rilevate e salva il risultato eseguibile in `dist/`. Se `linuxdeploy` e
`appimagetool` non sono installati, scarica le AppImage ufficiali nella cache
utente. È possibile passare opzioni aggiuntive di `flutter build linux` in coda
al comando. Durante la build legge il client secret Desktop dal file locale
indicato sopra e lo incorpora nell'applicazione: agli utenti finali va
distribuito soltanto il file `.AppImage`. La variante ARM64 usa Docker e QEMU
per eseguire l'intera build in un ambiente Linux `aarch64`; al primo avvio deve
scaricare l'immagine Flutter e preparare il relativo toolchain.

Per le build di distribuzione va passato il `--dart-define` appropriato a
`flutter build web`, `flutter build apk/appbundle` o `flutter build linux`.
Client ID e client secret devono restare nella configurazione locale e non
vanno inseriti nel repository.

Le build Linux richiedono anche le intestazioni del portachiavi:
`libsecret-1-dev` e `libjson-glib-dev` (oltre a `libgtk-3-dev`, `clang`,
`cmake`, `ninja-build`, `pkg-config`, `liblzma-dev`).

Il client secret dei client OAuth "Desktop" non è un segreto: il flusso usa
PKCE e Google lo tratta come pubblico, ma chi lo estrae dalla AppImage può
costruire un'applicazione che, ottenuto il consenso dell'utente, legge lo
stesso `appDataFolder` — che è isolato per client ID, non per applicazione. Il
consenso resta un passaggio esplicito con il nome dell'app in chiaro, quindi
non è una porta aperta, ma vale ricordarlo prima di riusare quelle credenziali
per qualcosa di diverso da questo archivio.

Su Android l'archivio è escluso dal backup automatico di sistema
(`android/app/src/main/res/xml/`): le schede lasciano il dispositivo soltanto
dal menu Drive. Il trasferimento diretto verso un nuovo telefono, che l'utente
avvia di persona, le porta invece con sé.

## Release automatiche

Quando viene pubblicata una GitHub Release con destinazione `main`, GitHub
Actions esegue analisi e test, crea un APK Android firmato e una AppImage Linux
x86_64, una AppImage Linux ARM64, un archivio Windows x64 e un bundle Web,
quindi allega i file alla release. Credenziali OAuth e chiave di firma Android
vengono lette esclusivamente dai GitHub Actions Secrets. La AppImage ARM64
viene compilata direttamente su un runner GitHub ARM64 nativo.

## Sviluppo

```sh
flutter pub get
flutter test
flutter analyze
```

## Licenza

Il codice originale del progetto è distribuito sotto [licenza MIT](LICENSE).
Copyright (c) 2026 Cristiano Blanchi.

Le dipendenze e i materiali di terzi mantengono le rispettive licenze e i
relativi diritti. Il font Roboto Slab è distribuito sotto
[licenza Apache 2.0](assets/fonts/licenses/RobotoSlab-LICENSE.txt).
La licenza MIT del progetto non si estende a PDF, immagini, marchi o contenuti
D&D di terzi.
