<div align="center">

<img src="assets/icons/logo_splash.png" alt="Optical Recognition Pro" width="140" />

# Optical Recognition Pro

**Scansiona · Traduci · Riassumi · Esporta in Kiwix ZIM**

Un'applicazione desktop Windows per trasformare documenti cartacei in enciclopedie digitali offline, con OCR multi-lingua, traduzione automatica e generazione di archivi Kiwix ZIM.

[![Platform](https://img.shields.io/badge/platform-Windows%2010%2F11-blue?logo=windows)](https://www.microsoft.com/windows)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)](https://flutter.dev)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![Version](https://img.shields.io/badge/version-1.0.0-orange)](https://github.com/TUO_USERNAME/optical-recognition-pro/releases)
[![Kiwix](https://img.shields.io/badge/Kiwix-ZIM%20ready-4B9CD3)](https://www.kiwix.org)

[Download](#-download) ·
[Funzionalità](#-funzionalità) ·
[Installazione](#-installazione) ·
[Come si usa](#-come-si-usa) ·
[Compilare da sorgente](#-compilare-da-sorgente)

</div>

---

## 📖 Panoramica

**Optical Recognition Pro** è un'applicazione desktop **completamente offline** per Windows che trasforma fotografie di documenti cartacei in contenuti digitali strutturati in PDF, HTML, file di testo (TXT) e pronti per essere fruiti in Kiwix.

Nato come strumento per la costruzione di enciclopedie personali offline (per dispositivi come Raspberry Pi o dispositivi mobili senza connessione), combina:

- **OCR multi-lingua offline** (italiano, inglese, cinese, russo, arabo)
- **Traduzione automatica offline** tra 8+ lingue
- **Riassunto automatico** dei contenuti
- **Esportazione multi-formato**: HTML, PDF, TXT, **Kiwix ZIM**
- **Apprendimento parole**: l'utente può insegnare all'app nuove parole
- **Multi-pagina**: fino a 50 pagine per documento

Tutto **senza mai richiedere connessione a Internet** durante l'uso (solo al primo avvio per scaricare i modelli OCR).

---

## ✨ Funzionalità

### 📸 Acquisizione e OCR

- **Import multi-pagina**: carica immagini da file, drag & drop sulla finestra, o acquisizione singola
- **Riconoscimento testo offline** con modelli ONNX (PP-OCRv6 + PP-OCRv5 mobile)
- **5 lingue operative**: Italiano, Inglese, Cinese, Russo (cirillico), Arabo
- **Rilevamento automatico colonne** (1, 2 o 3 colonne)
- **Rilevamento immagini** integrate nella pagina (via OpenCV)
- **Selezione manuale** di regioni immagine personalizzate

### 🌐 Traduzione

- **Traduzione offline** tramite [Argos Translate](https://www.argosopentech.com/) (motore Neurale Open Source)
- **Pivot via inglese** per le coppie non dirette (es. IT → ZH via EN)
- **8+ lingue supportate**: IT, EN, ZH, RU, AR, FR, DE, ES
- **Multi-pagina**: la traduzione si applica all'intero documento

### 📝 Riassunto

- **Riassunto automatico offline** tramite [sumy](https://miso-belica.github.io/sumy/) (LexRank)
- Rigenerato automaticamente dopo ogni traduzione
- Integrato in tutti gli export (HTML/TXT/PDF/ZIM)

### 🎨 Impaginazione ed editoriale

- **Layout**: singola colonna, 2 colonne, 3 colonne, o originale (rilevato)
- **Font**: Inter (UI), Lora / Source Serif 4 (documento), con fallback per CJK/arabo/cirillico
- **Bordi pagina** opzionali
- **Margini** configurabili
- **Tema** chiaro/scuro (default scuro)
- **Titolo libro** editabile

### 📦 Esportazione

- **HTML** multi-pagina con indice navigabile
- **PDF** unico (via Microsoft Edge headless su Windows, WeasyPrint su Linux)
- **TXT** multi-pagina con riassunti
- **Kiwix ZIM** multi-articolo (pronto per `kiwix-serve`, `kiwix-desktop`, `kiwix-android`, ecc.)

Ogni export crea una cartella denominata `{Titolo}_{YYYY-MM-DD}_{lang}` con tutti i file coerenti.

### ⚙️ Altre funzionalità

- **Multi-pagina** fino a 50 pagine con sidebar miniature
- **Shortcut tastiera**: `Ctrl+O` (apri), `Ctrl+E` (esporta), `Ctrl+R`/`F5` (riscansiona)
- **Drag & drop** immagini su tutta la finestra
- **Progress bar con ETA** stimata
- **Log collassabile** con filtro livello (Tutto / Avvisi+Errori / Solo errori)
- **Ricerca nel documento** con navigazione match
- **Impara parola**: doppio click su una parola → aggiunta al dizionario personalizzato
- **Auto-update** tramite GitHub Releases
- **Download automatico modelli OCR** al primo avvio (da HuggingFace)

---

## 📸 Screenshot

<!--
  Sostituisci i percorsi qui sotto con i tuoi screenshot reali,
  ad esempio: docs/screenshots/main.png
-->

<div align="center">

| Home (dark) | Home (light) |
|:---:|:---:|
| ![Home dark](docs/screenshots/home_dark.png) | ![Home light](docs/screenshots/home_light.png) |

| Anteprima OCR | Export |
|:---:|:---:|
| ![Preview](docs/screenshots/preview.png) | ![Export](docs/screenshots/export.png) |

</div>

---

## 💻 Requisiti di sistema

| Componente | Requisito |
|---|---|
| **Sistema operativo** | Windows 10 (1809+) o Windows 11, 64-bit |
| **RAM** | 4 GB minimo (8 GB consigliati) |
| **Spazio disco** | 500 MB (installer + modelli OCR) |
| **Connessione Internet** | Solo per il primo avvio (download modelli) e per gli aggiornamenti |
| **Python** | 3.10+ (solo per la traduzione Argos, sumy, ZIM) |
| **GPU** | Non richiesta (OCR gira su CPU) |

---

## 📥 Download

L'installer è **diviso in parti** (file multipli `.7z.00N`, ciascuno da 24 MB) a causa dei limiti di upload di GitHub Releases.

### Passaggi

1. Vai su [**Releases**](https://github.com/TUO_USERNAME/optical-recognition-pro/releases/latest)
2. Scarica **tutti** i file `OpticalRecognitionPro_Setup_1.0.0.7z.001`, `.002`, `.003`, ... **nella stessa cartella**
3. Apri il **primo file** con [7-Zip](https://www.7-zip.org/) (o WinRAR):
   - Tasto destro → `7-Zip` → `Estrai qui`
   - Oppure: `7z x OpticalRecognitionPro_Setup_1.0.0.7z.001`
4. Esegui `OpticalRecognitionPro_Setup_1.0.0.exe`
5. Segui il wizard di installazione

> ⚠️ **Importante**: devi scaricare **tutti** i file `.7z.00N` nella stessa cartella. Se ne manca anche uno solo, l'estrazione fallirà. L'apertura del `.001` ricompone automaticamente l'archivio completo.

---

## 🚀 Installazione

### Metodo 1 — Installer (consigliato)

1. Scarica ed esegui `OpticalRecognitionPro_Setup_1.0.0.exe` (vedi [Download](#-download))
2. Scegli la cartella di installazione (default: `C:\Program Files\Optical Recognition Pro`)
3. (Opzionale) Crea una scorciatoia sul desktop
4. Al termine, l'app si avvia automaticamente

### Metodo 2 — Build da sorgente

Vedi [Compilare da sorgente](#-compilare-da-sorgente).

---

## 🎬 Primo avvio

Al primo avvio, l'applicazione:

1. **Verifica** la presenza dei modelli OCR nella cartella di supporto (`%APPDATA%\optical_recognition_pro\models\`)
2. **Scarica automaticamente** i modelli obbligatori:
   - `det.onnx` (5 MB) — rilevamento testo
   - `ppocrv6_medium_rec.onnx` (76 MB) — riconoscimento IT/EN/ZH/cyrillico
3. **Copia** i dizionari inclusi nell'app
4. **Inizializza** l'engine OCR

Mostra una barra di progresso con ETA. Al termine, si passa automaticamente alla schermata principale.

> 💡 **Suggerimento**: la prima esecuzione richiede una connessione Internet attiva. Dalle esecuzioni successive, l'app funziona completamente offline.

### Modelli opzionali

Per arabo e cirillico, i modelli dedicati (~8 MB ciascuno) **non** vengono scaricati all'avvio. Verranno proposti al primo utilizzo: nel selettore del modello OCR, l'icona `⬇` segnala un modello non ancora scaricato → click → dialog di conferma → download automatico.

---

## 🖱 Come si usa

### Flusso tipico

1. **Apri** un'immagine (`Ctrl+O` o drag & drop)
2. **Seleziona il modello OCR** (auto/arabo/cirillico)
3. **Avvia** la scansione (`Ctrl+R` o pulsante "Avvia")
4. **Rivedi** il risultato nell'anteprima (immagini rilevate, box manuali, testo)
5. (Opzionale) **Aggiungi pagine** (`+ Pagina` nella sidebar) e ripeti
6. (Opzionale) **Traduci** in un'altra lingua (dropdown "Traduci in")
7. **Esporta tutto** (`Ctrl+E`) → cartella con HTML, PDF, TXT, ZIM

### Scorciatoie da tastiera

| Comando | Azione |
|---|---|
| `Ctrl + O` | Apri immagine |
| `Ctrl + E` | Esporta documento |
| `Ctrl + R` / `F5` | Ripeti scansione |
| `Doppio click` su parola | "Impara parola" (aggiunge al dizionario) |
| `Long press` su miniatura | Rimuovi pagina |

### Layout dell'interfaccia

```
┌─────────────────────────────────────────────────────────────────────┐
│ TopMenuBar: [Logo] Titolo | Apri | Avvia | Aggiorna | v1.0.0 | ☾    │
├─────────────────────────────────────────────────────────────────────┤
│ OcrModelSelector: Modello OCR: [Auto (Medium) ▾]                    │
├──────┬──────────────────────┬───────────────────────────────────────┤
│      │                      │                                       │
│ Side │  LeftPane            │  RightPane                            │
│ bar  │  - Anteprima         │  - Ricerca                            │
│      │  - Immagini rilevate │  - Stats (Pag. N/M · X par. · Y)      │
│ [ ]  │  - Opzioni layout    │  - Riassunto                          │
│ [ ]  │  - Log               │  - Anteprima documento                │
│ [ ]  │                      │  - Esporta tutto / Traduci in         │
│      │                      │                                       │
└──────┴──────────────────────┴───────────────────────────────────────┘
```

---

## 🌍 Lingue supportate

| Lingua | OCR | Traduzione | Riassunto |
|---|:---:|:---:|:---:|
| Italiano | ✅ | ✅ | ✅ |
| English | ✅ | ✅ | ✅ |
| 中文 (Cinese) | ✅ | ✅ | ⚠️ (parziale) |
| Русский (Russo) | ✅ | ✅ | ✅ |
| العربية (Arabo) | ✅ | ✅ | ⚠️ (fallback EN) |
| Français | — | ✅ | ✅ |
| Deutsch | — | ✅ | ✅ |
| Español | — | ✅ | ✅ |

**Legenda**: ✅ completo · ⚠️ parziale / con fallback · — non supportato

> ℹ️ **Nota**: la traduzione via Argos usa il pivot inglese per le coppie non dirette (es. IT→ZH passa per EN). Il riassunto via sumy usa il tokenizer NLTK; per arabo e cinese utilizza il fallback inglese.

---

## 🧱 Stack tecnologico

| Componente | Tecnologia |
|---|---|
| **Framework** | [Flutter](https://flutter.dev) 3.x (Dart 3.x) |
| **OCR** | [pp_ocr](https://pub.dev/packages/pp_ocr) (ONNX Runtime, PP-OCRv6/v5) |
| **Rilevamento lingua** | [flutter_langdetect](https://pub.dev/packages/flutter_langdetect) + override Unicode |
| **Traduzione** | [Argos Translate](https://www.argosopentech.com/) (Python) |
| **Riassunto** | [sumy](https://miso-belica.github.io/sumy/) (LexRank, Python) |
| **ZIM** | [libzim](https://github.com/openzim/libzim) (Python) |
| **Rilevamento immagini** | [OpenCV](https://opencv.org/) 4.10 (C++ nativo) |
| **PDF** | Microsoft Edge headless (Windows) / WeasyPrint (Linux) |
| **Font** | [google_fonts](https://pub.dev/packages/google_fonts) (Inter, Lora, Source Serif 4) |
| **Updater** | [desktop_updater](https://pub.dev/packages/desktop_updater) + GitHub Releases API |
| **Drag & Drop** | [desktop_drop](https://pub.dev/packages/desktop_drop) |

---

## 🛠 Compilare da sorgente

### Prerequisiti

- [Flutter SDK](https://docs.flutter.dev/get-started/install/windows) 3.x (canale stable)
- [Visual Studio 2022](https://visualstudio.microsoft.com/) con "Desktop development with C++"
- [Python 3.10+](https://www.python.org/downloads/) (per Argos, sumy, ZIM)
- [OpenCV 4.10](https://opencv.org/releases/) in `C:\dipendenze\opencv\` (percorso configurabile in `windows/CMakeLists.txt`)
- [Inno Setup 6](https://jrsoftware.org/isinfo.php) (solo per creare l'installer)

### 1. Clona il repository

```powershell
git clone https://github.com/TUO_USERNAME/optical-recognition-pro.git
cd optical-recognition-pro
```

### 2. Installa le dipendenze Python

```powershell
pip install argostranslate libzim sumy
python -c "import nltk; nltk.download('punkt_tab')"
```

Installa i pacchetti Argos (esempio IT↔EN, EN↔ZH):

```powershell
argospm install translate-it_en
argospm install translate-en_it
argospm install translate-en_zh
argospm install translate-zh_en
argospm install translate-en_ar
argospm install translate-ar_en
argospm install translate-en_ru
argospm install translate-ru_en
```

### 3. Scarica i modelli OCR

I modelli `.onnx` **non** sono versionati (sono esclusi via `.gitignore`). Scaricali nella cartella `assets/models/`:

- `det.onnx` → [HuggingFace](https://huggingface.co/Astronautdesk/optical-recognition-pro-models/resolve/main/det.onnx)
- `ppocrv6_medium_rec.onnx` → [nile-academy/pp-ocrv6-medium-onnx](https://huggingface.co/nile-academy/pp-ocrv6-medium-onnx)
- `arabic_mobile_rec.onnx` → [HuggingFace](https://huggingface.co/Astronautdesk/optical-recognition-pro-models/resolve/main/arabic_mobile_rec.onnx)
- `cyrillic_mobile_rec.onnx` → [HuggingFace](https://huggingface.co/Astronautdesk/optical-recognition-pro-models/resolve/main/cyrillic_mobile_rec.onnx)

> ℹ️ Se non li scarichi, l'app li scaricherà al primo avvio dagli URL configurati in `lib/model_urls.dart`.

### 4. Compila ed esegui

```powershell
flutter clean
flutter pub get
flutter run
```

### 5. Build Release

```powershell
flutter build windows --release
```

Output: `build\windows\x64\runner\Release\`.

### 6. (Opzionale) Crea l'installer con Inno Setup

```powershell
iscc installer.iss
```

Output: `installer_output\OpticalRecognitionPro_Setup_1.0.0.exe`.

---

## 📁 Struttura del progetto

```
optical-recognition-pro/
├── lib/                          # Codice Dart
│   ├── main.dart                 # Entry point
│   ├── splash_screen.dart        # Splash + download modelli + init OCR
│   ├── home_screen.dart          # Layout principale
│   ├── app_state.dart            # Facade per i 4 controller
│   ├── pipeline.dart             # Orchestrazione scan/export
│   ├── ocr_service.dart          # Wrapper pp_ocr (singola istanza + re-init)
│   ├── model_manager.dart        # Download/verifica modelli OCR
│   ├── model_download_service.dart
│   ├── model_urls.dart           # URL modelli (HuggingFace)
│   ├── update_service.dart       # Check aggiornamenti GitHub
│   ├── translation_service.dart  # Argos
│   ├── summarization_service.dart# sumy
│   ├── export_service.dart       # ZIM
│   ├── pdf_export_service.dart   # Edge/WeasyPrint
│   ├── word_splitter.dart        # DP split IT/EN
│   ├── layout_analyzer.dart      # Colonne, grouping, merge
│   ├── html_builder.dart         # HTML/CSS generator
│   ├── txt_builder.dart          # TXT generator
│   ├── image_detector_service.dart# MethodChannel OpenCV
│   ├── document_model.dart       # ScanPage, GroupedLine, ...
│   ├── controllers/              # 4 controller (UI, Scan, Export, Translation)
│   └── widgets/                  # Componenti UI riutilizzabili
├── windows/                      # Runner Windows nativo
│   ├── CMakeLists.txt
│   └── runner/
├── assets/
│   ├── models/                   # Modelli OCR (.onnx esclusi via .gitignore)
│   ├── dictionaries/             # Dizionari parole IT/EN
│   ├── icons/                    # Icone app
│   └── tools/                    # Script Python (translate, zim_creator, summarize)
├── Installer_assets/             # Banner e small logo per Inno Setup
├── installer.iss                 # Script Inno Setup
├── .gitignore
├── pubspec.yaml
└── README.md
```

---

## 🗺 Roadmap

- [x] **FASE 0** — Fix critici (ZIM lang, word count, match stale)
- [x] **FASE 1** — PDF cross-platform, sumy, learn word
- [x] **FASE 2** — Multi-pagina (modello + sidebar + export)
- [x] **FASE 3** — UX polish (DnD, shortcut, ETA, log filter)
- [x] **FASE 4** — Refactoring (4 controller + 3 builder), OCR selector
- [x] **FASE 5.1** — Bug singleton `pp_ocr` (fix re-init engine)
- [x] **FASE 5.2** — Separazione numeri/lettere, bullets, break dopo punto
- [x] **FASE 5.3** — Rebranding, icone, installer, updater GitHub, download modelli on-demand
- [ ] **FASE 5.4** — Dizionari RU/AR per WordSplitter
- [ ] **FASE 5.5** — Camera capture, batch scan
- [ ] **FASE 5.6** — Porting Linux / Raspberry Pi
- [ ] **FASE 6** — Test unitari, LLM locale per traduzione senza pivot

---

## 🤝 Contribuire

Contributi, issue e suggerimenti sono benvenuti!

### Segnalare un bug

Apri una [issue](https://github.com/astronautdevelop/optical-recognition-pro/issues) con:

- Descrizione del problema
- Passi per riprodurlo
- Screenshot / log (se possibile)
- Versione dell'app (`v1.0.0`), OS e versione Windows

### Proporre una funzionalità

Apri una [discussion](https://github.com/astronautdevelop/optical-recognition-pro/discussions) o una issue con label `enhancement`.

### Sviluppo

```powershell
git checkout -b feature/nome-feature
# ... modifiche ...
git commit -m "feat: descrizione"
git push origin feature/nome-feature
```

Poi apri una Pull Request.

---

## 📄 Licenza

Distribuito sotto licenza **MIT**. Vedi il file [LICENSE](LICENSE) per i dettagli.

---

## 🙏 Attribuzione

Questo progetto si basa su eccellenti strumenti open source:

- **[PaddleOCR](https://github.com/PaddlePaddle/PaddleOCR)** — Modelli OCR (Apache 2.0)
- **[pp_ocr](https://pub.dev/packages/pp_ocr)** — Flutter FFI wrapper
- **[Argos Translate](https://www.argosopentech.com/)** — Traduzione neurale offline (MIT)
- **[sumy](https://miso-belica.github.io/sumy/)** — Riassunto automatico (Apache 2.0)
- **[libzim](https://github.com/openzim/libzim)** — Creazione ZIM (GPLv2)
- **[Kiwix](https://www.kiwix.org/)** — Lettore ZIM offline
- **[Flutter](https://flutter.dev/)** — Framework UI (BSD-3-Clause)
- **[OpenCV](https://opencv.org/)** — Elaborazione immagini (Apache 2.0)

Modelli `.onnx` redistribuiti per uso personale/educativo. Ogni modello mantiene la propria licenza originale.

---

## 📞 Contatti

- **Autore**: [Astronaut](https://github.com/astronautdevelop)
- **Issue**: [github.com/astronautdevelop/optical-recognition-pro/issues](https://github.com/astronautdevelop/optical-recognition-pro/issues)
- **Releases**: [github.com/astronautdevelop/optical-recognition-pro/releases](https://github.com/astronautdevelop/optical-recognition-pro/releases)

---

<div align="center">

**Fatto con ❤️ per la community offline-first**

[⬆ Torna su](#optical-recognition-pro)

</div>
