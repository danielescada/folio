# Folio development

[User guide](guide.en.md) · [Sync](sync.md) · [Português](development.pt-BR.md)

Folio uses Dart and Flutter. The interface and text editor run without a WebView, Python, or a local server. To use the app without building it, download [version 0.0.2](https://github.com/danielescada/folio/releases/tag/0.0.2).

[Setup](#setup) · [Linux and native tests](#linux-and-native-tests) · [Android](#android) · [Project structure](#project-structure) · [Offline review](#offline-review) · [Data](#data) · [Licenses](#licenses-and-credits)

## Setup

These commands assume a local checkout on Linux x86-64. Use Flutter 3.50.3 as specified in [app/.fvmrc](../app/.fvmrc). To build the MEGA client, put Go 1.24 or later on your `PATH`. The repository includes the Go dependencies.

From the repository root, change into `app/`. Run the remaining commands in this guide from that directory.

```sh
cd app
flutter pub get
flutter analyze
flutter test
```

The standard suite covers editing, shortcuts, layouts, basic review, and storage. You can run it before building the native libraries. The [integration test](../app/test/sync_integration_test.dart) uses three temporary libraries and combines the Bluetooth protocol over a local connection, a shared folder, and an in-memory cloud service. It checks conflicts, deletions, and repeated exchanges.

## Linux and native tests

Install the Flutter Linux desktop toolchain, Bash, CMake, Ninja, C and C++ compilers, and GTK 3 development files. Build the app before running the native tests.

```sh
flutter build linux --release
lib="$PWD/build/linux/x64/release/bundle/lib"
flutter test --no-pub \
  --dart-define=FOLIO_UDPIPE_LIB="$lib/libfolio_udpipe.so" \
  --dart-define=FOLIO_MEGA_LIB="$lib/libfolio_mega.so" \
  test test_native
```

This command repeats the standard suite with the compiled libraries and includes the UDPipe and MEGA tests. To run the native tests alone, use `test_native` as the only directory at the end of the command.

To test the interface without opening your own books, close Folio and start a separate library in a temporary directory. The terminal prints the path so you can find the library later.

```sh
test_home="$(mktemp -d)"
printf '%s\n' "$test_home"
FOLIO_HOME="$test_home" ./build/linux/x64/release/bundle/writer
```

### Build the AppImage

Install `rsvg-convert`. Set `APPIMAGETOOL` to the path of the packaging tool and `APPIMAGE_RUNTIME` to the path of the x86-64 runtime. After building for Linux, run the [packaging script](../app/linux/appimage/build.sh).

```sh
./linux/appimage/build.sh
```

The script reads the version from [pubspec.yaml](../app/pubspec.yaml) and writes `../releases/Folio-x86_64.AppImage`. It replaces any existing file with that name.

## Android

We tested the 0.0.2 build with JDK 25, Android SDK 36, Build Tools 36.0.0, and NDK 28.2.13676358. Gradle includes Google Play services for Drive authorization.

```sh
flutter build apk --release
```

The APK is in `build/app/outputs/flutter-apk/app-release.apk`. To make a local copy with the distribution filename, run the following commands. The `-n` option preserves an existing APK in that folder.

```sh
mkdir -p ../releases
cp -n build/app/outputs/flutter-apk/app-release.apk ../releases/Folio-Android.apk
```

### Signing

Without `../signing/local.p12`, Gradle uses the debug key even for release builds. That APK cannot update the installation distributed by the project.

To sign your own distribution, use `../signing/local.p12` and `../signing/local.properties`. The second file contains `storePassword`, `keyAlias`, and `keyPassword`. Keep a secure backup of both files outside Git. Updates need a signature compatible with the installed app.

## Project structure

| Path | What lives here |
| --- | --- |
| [lib/main.dart](../app/lib/main.dart) and [lib/editor](../app/lib/editor/) | Startup, Markdown editor, menus, themes, and highlights. |
| [lib/library](../app/lib/library/) | Books, notes, local files, revisions, and conflicts. |
| [lib/review](../app/lib/review/) | Dictionaries, grammar, sentence analysis, and statistics. |
| [lib/sync](../app/lib/sync/) | Bluetooth, authorization, and cloud services. |
| [assets](../app/assets/) and [native](../app/native/) | Fonts, dictionaries, models, UDPipe, and the MEGA client. |
| [linux](../app/linux/) and [android](../app/android/) | Platform integration, file pickers, and build configuration. |
| [test](../app/test/) and [test_native](../app/test_native/) | Standard tests and tests that use compiled libraries. |

## Offline review

Both packages include the VERO and SCOWL dictionaries and the Portuguese and English models. Dart calls the UDPipe C++ library through FFI. Linux uses CMake and Android uses `ndk-build`.

The language in **Settings** determines which model to use. The first analysis may take longer. Folio loads the model in the background, reuses results for unchanged paragraphs, and releases the model after three minutes of inactivity.

| Tool | What the model does |
| --- | --- |
| Sentence length | Splits text into sentences. |
| Word classes and Group word forms | Identifies parts of speech and dictionary forms. |
| Grammar, passive voice, loose pronouns, and SVO | Finds relationships between words to help the review rules evaluate the sentence. |

For sentences with more than 160 syntactic words, the model still tags words but skips dependency parsing. If the model fails, **Basic review** uses local rules and disables word form grouping.

The Flesch score uses its own sentence and syllable estimates. Its counts can differ from UDPipe’s. See the [English and Brazilian Portuguese formulas](https://www.ufsm.br/app/uploads/sites/341/2024/10/guia-de-linguagem-simples.pdf#page=56) and the [English scale](https://assets.publishing.service.gov.uk/media/5a82217fe5274a2e8ab57a73/0305_SimonAllan_et_al_using_readability_formulae_for_examination_questions.pdf#page=5).

## Data

- **Library** — Linux uses `~/.local/share/folio/` or `FOLIO_HOME`. Android uses the app’s private directory. The main files are `library.json` and `settings.json`.
- **Linux recovery** — Folio saves `library.json` before updating the generated files in `Markdown/`. A `markdown.pending` marker indicates an unfinished update. On the next launch or save, Folio tries to rebuild the copies from `library.json`.
- **Settings** — If `settings.json` contains invalid JSON, Folio can open the library with default settings. Before writing a new preference, it preserves the invalid file as `settings.invalid-<id>.json`. If the library itself fails to load, Folio shows a recovery screen and keeps the original file.
- **Deletion** — Folio removes the generated Markdown copy on Linux and keeps identifiers and revisions without the title or body. This prevents old copies from restoring deleted content during sync.
- **Bluetooth** — Android advertises the service over SDP. Linux uses BlueZ over D-Bus and L2CAP and RFCOMM sockets. Linux computers connect to one another on RFCOMM channel 19. FOL1 tests cover partial reads, disconnections, conflicts, and confirmation after saving.
- **Cloud** — Builds accept public identifiers through `--dart-define=DROPBOX_APP_KEY=...` and `--dart-define=ONEDRIVE_CLIENT_ID=...`. On Linux, Google Drive sign-in returns to a temporary port on `127.0.0.1`.
- **Authorization** — Folio stores renewable grants using the Linux keyring through `secret-tool` or encryption backed by Android Keystore. MEGA keeps its session in memory.

## Licenses and credits

Folio’s own code uses the [MIT license](../LICENSE). Authors retain ownership of their writing.

- [UDPipe 1.4.0](https://github.com/ufal/udpipe/tree/v1.4.0) uses MPL 2.0. The BNOSAC UD 2.1 models dated January 11, 2018 use CC BY-SA 4.0. See the [model credits and checksums](../app/assets/udpipe/NOTICE.txt).
- Adobe supplies [Source Serif 4](https://github.com/adobe-fonts/source-serif) and [Source Sans 3](https://github.com/adobe-fonts/source-sans). The other fonts come from Google Fonts ([Atkinson Hyperlegible Next](https://github.com/google/fonts/tree/main/ofl/atkinsonhyperlegiblenext), [EB Garamond](https://github.com/google/fonts/tree/main/ofl/ebgaramond), [IBM Plex Mono](https://github.com/google/fonts/tree/main/ofl/ibmplexmono), and [Literata](https://github.com/google/fonts/tree/main/ofl/literata)). Folio includes the [font files and their SIL OFL 1.1 licenses](../app/assets/fonts/).
- The [dictionaries](../app/assets/dictionaries/) and the [MEGA client](../app/assets/cloud/NOTICE.txt) have their own licenses.
- Visual references for service icons come from [Dropbox](https://commons.wikimedia.org/wiki/File:Dropbox_Icon.svg), [Google Drive](https://commons.wikimedia.org/wiki/File:Google_Drive_icon_%282020%29.svg), [MEGA](https://commons.wikimedia.org/wiki/File:Mega_logo.svg), and [OneDrive](https://commons.wikimedia.org/wiki/File:Microsoft_Office_OneDrive_%282019%E2%80%932025%29.svg).

[Back to the user guide](guide.en.md)
