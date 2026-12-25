# Folio development

[Português](development.pt-BR.md) · [Home](../README.md) · [Writing](guide.en.md) · [Review](review.en.md) · [Sync](sync.md) · **Development**

This guide builds [Folio 0.0.9](https://github.com/danielescada/folio/releases/tag/0.0.9) on Linux x86-64. To install a release, see the [user guide](guide.en.md#installation-and-updates).

[Setup](#setup) · [Linux](#linux-and-native-tests) · [AppImage](#build-the-appimage) · [Android](#android) · [Code](#project-structure) · [Data](#data) · [Licenses](#licenses-and-credits)

## Cloud registration

Registration is optional. You can build and use the editor, offline review, all five exports and Bluetooth without cloud credentials. The published binaries use manual provider setup.

To supply app registrations at build time, pass `--dart-define-from-file=/path/outside/folio.json` to each Flutter build. Use the same registration on devices that share drafts. The file is optional. Values are embedded in the app, so include only credentials intended for installed public clients.

| Service | Build configuration |
| --- | --- |
| Dropbox | `DROPBOX_APP_KEY`. To enable browser return on Linux, register `http://127.0.0.1:PORT/` and set `DROPBOX_LOOPBACK_PORT` to that port. Manual code entry remains available. |
| OneDrive | `ONEDRIVE_CLIENT_ID`. Set `ONEDRIVE_LOOPBACK` to `true` for a Linux public client configured for loopback redirects. The default is device code with automatic polling. |
| Google Drive | Linux uses `GOOGLE_DESKTOP_CLIENT_ID` and `GOOGLE_DESKTOP_CLIENT_SECRET` for the installed desktop client. Android uses the package and signing certificate registered in the same Google project. |
| MEGA | No build options. The session stays in memory. |

See [provider setup](sync.md#first-connection). Never include account passwords, refresh tokens or confidential web client credentials.

## Setup

Flutter builds the editor. The native build compiles UDPipe in C++ and the MEGA client in Go.

1. Install Git, Go 1.24 or later, and the [Flutter version specified by the project](../app/.fvmrc), currently 3.50.3. Make sure `flutter` and `go` are on your `PATH`. The repository includes the Go dependencies.
2. Get the code and enter the app directory. If you already have a checkout, run `cd app` from the repository root.

```sh
git clone --branch 0.0.9 https://github.com/danielescada/folio.git
cd folio/app
```

**Run every command below from `app/`.** Start with the standard checks.

```sh
flutter pub get
flutter analyze
flutter test
```

These tests cover editing, layouts, storage, basic review, and simulated sync. They can run before the native libraries are built.

## Linux and native tests

Install the Flutter Linux desktop toolchain, including Bash, CMake, Ninja, C and C++ compilers, and GTK 3 development files.

```sh
flutter build linux --release
```

### Run with a temporary library

Close any running copy of Folio first. This starts the built app with an empty data directory. The terminal prints the directory so you can inspect it afterwards.

```sh
test_home="$(mktemp -d)"
printf '%s\n' "$test_home"
FOLIO_HOME="$test_home" ./build/linux/x64/release/bundle/writer
```

### Test the compiled libraries

```sh
lib="$PWD/build/linux/x64/release/bundle/lib"
flutter test --no-pub \
  --dart-define=FOLIO_UDPIPE_LIB="$lib/libfolio_udpipe.so" \
  --dart-define=FOLIO_MEGA_LIB="$lib/libfolio_mega.so" \
  test test_native
```

This runs both suites. For the native tests alone, replace `test test_native` with `test_native`.

The [sync integration test](../app/test/sync_integration_test.dart) connects three temporary libraries. It exercises the Bluetooth protocol over local sockets, a shared folder, and an in-memory cloud service. Radio transfers and live cloud accounts need separate testing.

### Build the AppImage

Install `rsvg-convert`. Set `APPIMAGETOOL` to the packager executable and `APPIMAGE_RUNTIME` to the x86-64 runtime file. Build Linux first, then run the [packaging script](../app/linux/appimage/build.sh).

```sh
./linux/appimage/build.sh
```

The script takes the version from [pubspec.yaml](../app/pubspec.yaml) and replaces `../releases/Folio-x86_64.AppImage` if it already exists.

## Android

We built 0.0.9 with JDK 25, Android SDK 36, Build Tools 36.0.0, and NDK 28.2.13676358. Gradle runs `ndk-build` from `app/native/` using relative paths, so the project folder can contain spaces.

```sh
flutter build apk --release
```

The APK is at `build/app/outputs/flutter-apk/app-release.apk`. The command below copies it to `releases/` only if the destination file does not already exist.

```sh
mkdir -p ../releases
cp -n build/app/outputs/flutter-apk/app-release.apk ../releases/Folio-Android.apk
```

### Signing

**Without a local signing key, even a release build uses the debug key.** It cannot update an installation signed with the project’s official key.

For your own distribution, keep these files outside Git and back them up securely.

- `../signing/local.p12` holds your signing key.
- `../signing/local.properties` defines `storePassword`, `keyAlias`, and `keyPassword`.

## Project structure

| To work on… | Start here |
| --- | --- |
| Startup, editing, menus, and highlights | [main.dart](../app/lib/main.dart) and [editor](../app/lib/editor/) |
| Books, notes, storage, and conflicts | [library](../app/lib/library/) |
| Grammar, word classes, and counts | [review](../app/lib/review/) |
| Bluetooth and cloud authorization | [sync](../app/lib/sync/) |
| Fonts, dictionaries, models, and native code | [assets](../app/assets/) and [native](../app/native/) |
| Offline DOCX, ODT, EPUB and PDF generation | [Exporters](../app/lib/export/) and [format tests](../app/test/publication_test.dart) |
| File pickers and platform builds | [linux](../app/linux/) and [android](../app/android/) |
| Documentation and screenshots | [docs](./) and [screenshots](screenshots/) |
| Regression tests | [test](../app/test/) and [test_native](../app/test_native/) |

### Export checks

The app generates files in Dart. LibreOffice, Calibre and EPUBCheck are only used for validation. To write samples, create a temporary directory and run the following command from `app/`.

```sh
samples=$(mktemp -d)
flutter test --dart-define=FOLIO_EXPORT_CHECK="$samples" test/publication_test.dart
ls "$samples"
```

## Offline review

Both packages include VERO and SCOWL dictionaries and Portuguese and English UDPipe models. Dart calls the [C++ adapter](../app/native/folio_udpipe.cpp) through FFI. Linux builds it with CMake and Android with `ndk-build`.

| Tool | How it uses UDPipe |
| --- | --- |
| Sentence length | Finds sentence boundaries. |
| Word classes and Group word forms | Finds parts of speech and dictionary forms. |
| Grammar, passive voice, loose pronouns, and SVO | Uses relationships between words to check the sentence. |

The book’s **Review language** determines the model and defaults to the language in Settings. The [worker](../app/lib/review/udpipe.dart) loads one model at a time, reuses unchanged paragraphs, and releases the model after three idle minutes. For sentences over 160 syntactic words, UDPipe still tags words but skips dependency parsing.

If the model fails, **Basic review** uses local rules and disables word form grouping. [Reading ease](../app/lib/review/reading.dart) estimates sentences and syllables independently. See the [English and Brazilian Portuguese formulas](https://www.ufsm.br/app/uploads/sites/341/2024/10/guia-de-linguagem-simples.pdf#page=56) and the [English scale](https://assets.publishing.service.gov.uk/media/5a82217fe5274a2e8ab57a73/0305_SimonAllan_et_al_using_readability_formulae_for_examination_questions.pdf#page=5).

## Data

Linux uses `~/.local/share/folio/` or `FOLIO_HOME`. Android uses the app’s private directory.

- **Library** — `library.json` holds books and notes. If loading fails, Folio preserves the file and offers a retry. Chapter order and review language use independent revision counters.
- **Preferences** — If `settings.json` contains invalid JSON, Folio opens with the defaults. Before writing new preferences, it keeps a copy of the original as `settings.invalid-<id>.json`.
- **Linux copies** — Folio generates the files in `Markdown/`. If it finds `markdown.pending`, it retries the update on the next launch or save. Edit notes in the app to keep your changes.

Permanent deletion removes the text from the library and generated files. Folio keeps the item and revision IDs without the title or text. This prevents old copies from restoring deleted content during sync.

### Sync implementation

- **Bluetooth** — Android advertises the service through SDP. Linux uses BlueZ over D-Bus and L2CAP and RFCOMM sockets. Two Linux computers use RFCOMM channel 19. See the [FOL1 tests](../app/test/protocol_test.dart).
- **Cloud** — Automatic and quick sync check for a previous snapshot of this device before uploading. Missing snapshots require the writer to confirm the destination again. See [cloud registration](#cloud-registration).
- **Credentials** — Folio stores renewable grants in the Linux keyring with `secret-tool` or encrypts them using Android Keystore. The MEGA session stays in memory.

## Licenses and credits

PDF export embeds EB Garamond and uses IBM Plex Mono for code. The two static EB Garamond bold files are weight 700 instances of the bundled variable fonts. The [EB Garamond license](../app/assets/fonts/EBGaramond-OFL.txt) accompanies the app.

Folio’s own code uses the [MIT license](../LICENSE). Authors retain ownership of their writing.

- [UDPipe 1.4.0](https://github.com/ufal/udpipe/tree/v1.4.0) uses MPL 2.0. The BNOSAC UD 2.1 models dated January 11, 2018 use CC BY-SA 4.0. See the [model credits and checksums](../app/assets/udpipe/NOTICE.txt).
- Adobe supplies [Source Serif 4](https://github.com/adobe-fonts/source-serif) and [Source Sans 3](https://github.com/adobe-fonts/source-sans). The other fonts come from Google Fonts ([Atkinson Hyperlegible Next](https://github.com/google/fonts/tree/main/ofl/atkinsonhyperlegiblenext), [EB Garamond](https://github.com/google/fonts/tree/main/ofl/ebgaramond), [IBM Plex Mono](https://github.com/google/fonts/tree/main/ofl/ibmplexmono), and [Literata](https://github.com/google/fonts/tree/main/ofl/literata)). Folio includes the [font files and their SIL OFL 1.1 licenses](../app/assets/fonts/).
- The [dictionaries](../app/assets/dictionaries/), [MEGA client, and Android sign-in libraries](../app/assets/cloud/NOTICE.txt) have their own licenses.
- Visual references for service icons come from [Dropbox](https://commons.wikimedia.org/wiki/File:Dropbox_Icon.svg), [Google Drive](https://commons.wikimedia.org/wiki/File:Google_Drive_icon_%282020%29.svg), [MEGA](https://commons.wikimedia.org/wiki/File:Mega_logo.svg), and [OneDrive](https://commons.wikimedia.org/wiki/File:Microsoft_Office_OneDrive_%282019%E2%80%932025%29.svg).

[Back to top](#folio-development) · [User guide](guide.en.md)
