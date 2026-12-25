# Folio development plan

The six milestones below are implemented in the local 0.0.9 preview. These numbers describe the development sequence. Public releases have their own tags.

[Preview guide](preview.en.md) · [Guia da prévia](preview.pt-BR.md)

### Verification status

- Local checks cover Flutter analysis, both test suites, simulated transfers, a Linux startup with a temporary 0.0.3 library, Android signing continuity and four offline export formats. LibreOffice, EPUBCheck, Calibre and PDF text extraction read a 50,000-word test manuscript.
- Provider registrations, live-account approval flows, Bluetooth radio transfers, Android installation and in-device keyboard tests still need real devices and accounts. Automatic sync stays off by default.
- Style checks stay optional. In the bilingual examples, repeated first words in dialogue and ordinary direct observations are negative cases. Deliberate anaphora, emphasis and narrative distance can still trigger suggestions. No extra checks for weak verbs or lexical diversity were enabled.

A writer should be able to draft a chapter offline, continue on another device, revise it, and export the book. Keep the current editor layout, native Flutter text field, Markdown source, and Linux and Android support. Keep English and Brazilian Portuguese at parity.

## Interface rules

- Add no permanent buttons, panels, counters, or badges to the writing screen. Keep the existing Focus shortcut and word count.
- Put an action where it applies. The book menu handles the manuscript. The note menu handles the current chapter. The review bar holds temporary tools. Closing a tool restores the selection and scroll position.
- Show only settings relevant to the current action. Remember choices on this device. Preserve the current defaults for existing users.
- Keep every action accessible by touch, including on small phones. Offer keyboard shortcuts on desktop and tablets. Avoid gestures or long presses as the only way to find an action.
- Save locally first. Writing, revision, Bluetooth, and all exports must work without an account or internet access. Never require a Folio server to handle manuscripts.

## 0.0.4 · Make sync easier

**First use** — Open **Sync**, choose a provider, authorize access, review what will be exchanged, and confirm. Show that syncing includes the entire library, archived items, and deletions.

**Next use** — Put **Sync now** at the top of the existing Sync menu, alongside the destination and last successful exchange. Keep **Change connection**, **Disconnect**, and Linux folder sync available. Keep Bluetooth manual and available offline.

### Start provider registration early

Folio already reads Dropbox and OneDrive identifiers at build time. The main work is registering Folio for distribution, simplifying the return from sign-in, and testing real accounts. The maintainer owns the registrations. No writer should need a developer console in a supported official build.

| Provider | Work for the official release |
| --- | --- |
| Dropbox | Configure the existing app key option with App Folder access. Use the system browser and PKCE. Test supported return paths on Linux and Android, keeping manual code entry as a fallback. Check production approval before general rollout. [Dropbox guide](https://www.dropbox.com/developers/reference/developer-guide) |
| OneDrive | Configure the existing public client ID and request delegated [app folder access](https://learn.microsoft.com/en-us/graph/onedrive-sharepoint-appfolder). Prefer [browser sign-in with PKCE](https://learn.microsoft.com/en-us/entra/identity-platform/v2-oauth2-auth-code-flow). Retain device-code fallback, with automatic completion after approval and a cancel action. |
| Google Drive | Use one production project with separate [Android](https://developer.android.com/identity/authorization) and [desktop](https://developers.google.com/identity/protocols/oauth2/native-app) clients. Match the Android package and release certificate. Keep the private app data scope. Test Linux browser return and Android account selection. Complete applicable [production requirements](https://developers.google.com/identity/protocols/oauth2/policies). |
| MEGA | Keep email, password, and optional second factor. Continue using an in-memory session. Do not save the password. Consider persistent sessions only after checking safe storage, expiry, and revocation on both systems. |

Use a private release configuration for registrations. Public native clients cannot protect embedded secrets. Keep private server credentials out of binaries, source control, logs, and sync files. Retain custom registration under **Advanced** for self-built copies and existing accounts.

### Protect existing libraries

1. Keep working 0.0.3 connections and their original registration. A new registration can expose a different app folder even under the same account.
2. Before changing a destination, sync outstanding edits to the old destination when possible, offer a backup, and show which account will receive the library. Never treat an empty destination as a request to erase local books.
3. Preserve the current conflict copies. After sync, link directly to any conflicting chapters. Show pending changes and failed transfers inside Sync. Distinguish **Saved on this device** from **Synced**.
4. Keep automatic sync off by default. After manual sync passes real-device tests, offer **Sync when Folio opens or resumes** and **Sync after an idle pause** as one optional setting for the chosen cloud account. Coalesce edits, skip unchanged uploads, allow only one exchange at a time, and retry transient failures with backoff. Pause on expired authorization, a partial listing, or unresolved conflicts. Avoid sign-in prompts while typing. Do not depend on Android running after the app closes.

**Release check** — Use a sample library on a Linux computer and a physical Android device. Connect, sync twice, edit offline on both, reconnect, and check conflicts and deletions. Test cancellation, account changes, revoked access, and an unavailable Linux keyring. Ship each provider when ready. Keep its existing manual setup available if registration or approval is pending.

## 0.0.5 · Establish manuscript order and language

- Reorder chapters in the library by dragging or choosing **Move up** and **Move down** in the chapter menu. Keep current order when opening an existing library.
- Store order independently of prose edits. Test two devices reordering and editing the same book offline. Resolve ties consistently and preserve every chapter.
- Give each book an optional review language that defaults to the interface language. Use it for language models, readability, spelling, and export metadata. Changing it leaves menus and prose alone.
- Use the same ordered list of active chapters for the sidebar, search, statistics, and export. Keep archived chapters out of those operations.
- Add **Find** with Ctrl+F and a collapsed **Replace** field. Search the current chapter by default, with a book option. Support whole words and case matching. Preview bulk changes and allow undo. Match visible prose when Markdown is hidden and protect link destinations and formatting markers.

**Release check** — Open a copy of a 0.0.3 library, reorder chapters, sync, and verify identical order. Test accented names, rich text selections, emoji, and external and on-screen keyboards. Test mixed-version sync before enabling new shared metadata.

## 0.0.6 · Export editable manuscripts

Use one **Export…** command in the existing note and book menus. Keep Ctrl+Shift+S. Default to Markdown on the first use. Remember the last format separately for books and notes.

- Build a shared document representation of the title, chapters, headings, paragraphs, emphasis, links, quotations, lists, and scene breaks. Reuse Folio’s Markdown interpretation. Keep the existing Markdown output compatible.
- Support binary output and the correct file types in the Linux save dialog and Android document picker. Generate large files away from the typing thread. Preserve an existing file if generation fails.
- Add **DOCX** and **ODT** with editable paragraph styles, chapter headings, and page breaks. Ship one clean manuscript style. Keep review colors, spelling underlines, and editor controls out of the file.

**Release check** — Export a note and a whole book offline on each platform. Check DOCX in Word and LibreOffice and ODT in LibreOffice. Verify accents, quotes, italics, lists, links, chapter order, and successful editing after opening. Verify cancellation and insufficient storage.

## 0.0.7 · Export books for reading and print

Extend the same format picker. Use local libraries compatible with Folio’s license and both platforms. No hosted conversion service or external desktop suite should be required to export.

- **EPUB 3** — Reflowable text, one section per chapter, navigation, title, optional author, and language. Let readers choose their font size. Validate with EPUBCheck and open in two reading apps.
- **PDF** — Use existing page choices where appropriate, including A4, A5, and 14 × 21 cm. Add margins, embedded fonts with suitable licenses, page numbers, and chapter breaks. The editor’s word-based page estimate stays approximate. Check actual pagination in the exported PDF.
- Only show author or page-size options where relevant. Use reasonable defaults so the common path is **Export → format → Save**.

**Release check** — Compare the same multilingual manuscript across all five formats. Include an empty chapter, long titles, nested formatting, a scene break, and a long chapter. Test a large book on a lower-memory phone. Every format must work offline with Markdown symbols shown or hidden.

## 0.0.8 · Make long sessions more comfortable

- Keep a single tap on Focus as the existing toggle. In **Settings → Writing**, offer typewriter scrolling and a focus choice of full text, current paragraph, or current sentence. Leave both effects off by default.
- Restore reading position and cursor after reopening only when the saved revision still matches. Store positions locally. Avoid jumping when the mobile keyboard opens or the writer scrolls to reread.
- Add quick chapter navigation with Ctrl+P and a temporary search field in the library. Group text width, line spacing, and paragraph spacing with the existing font preferences.
- Trial smart quotes and em dashes as an opt-in preference. Respect the book language, composition on mobile keyboards, pasted text, code, and immediate undo.

**Release check** — Write with a software keyboard, Bluetooth keyboard, and mouse. Rotate a tablet, change text size, switch chapters, and resume after a remote edit. Keep the caret visible without forcing the reader back to it during manual scrolling.

## 0.0.9 · Improve revision without adding tools to the bar

| Existing control | First additions |
| --- | --- |
| Repetitions | Choose paragraph, 50, 100, or 250 words, or the entire chapter. Count nearby occurrences within the selected distance. Keep whole-chapter results as the default. |
| Potential Issues | Add filter words, redundancies, and repeated sentence openings. Label suggestions as optional. Test dialogue and regional wording in both languages. |
| Sentence length | Add paragraph length and runs of similar paragraph lengths. Reuse the existing color highlights. |
| Word count | Show reading time and book totals on demand. Allow an optional word target inside this panel. |
| Book menu | Run a selected review across active chapters. List matches by chapter with a jump to the passage. Support cancellation and refresh only changed chapters. |

Test each heuristic on separate English and Brazilian Portuguese samples. Record false positives and review them before enabling any new filter. Add weak verbs, dialogue tags, adverb density, and moving-average lexical diversity only if they provide useful feedback beyond existing tools. Explain when a passage is too short for a meaningful score.

## Implementation starting points

| Work | Existing code |
| --- | --- |
| Provider sign-in and saved grants | [Connection dialogs](../app/lib/editor/cloud_dialogs.dart), [authorization](../app/lib/sync/authorization.dart), [cloud transfers](../app/lib/sync/cloud.dart) |
| Chapter order and conflict handling | [Library](../app/lib/library/library.dart) and [record merge](../app/lib/library/records.dart) |
| Search and formatted text | [Markdown document](../app/lib/editor/markdown_document.dart) and [editor shortcuts](../app/lib/main.dart) |
| Export | [Export menu](../app/lib/editor/dialogs.dart), [file bridge](../app/lib/library/platform.dart), [Android file picker](../app/android/app/src/main/java/org/folio/writer/MainActivity.java), [Linux dialog](../app/linux/runner/my_application.cc) |
| Writing tools | [Review controls](../app/lib/editor/review_controls.dart) and [language analysis](../app/lib/review/) |

## Scope and release routine

- Exclude a personal dictionary, version history, and repeated-phrase detection. Nearby repetition checks apply to individual words. Repeated openings compare how consecutive sentences begin.
- Defer chapter status labels and customizable shortcuts until there is evidence they justify extra controls. Keep automatic backup separate from sync, which also propagates deletions.
- For each release, run Flutter analysis, regression tests, and native tests with UDPipe and MEGA. Verify the AppImage and the signed APK, check updates over the previous install, and test offline startup. Check the English and Portuguese UI on narrow phones, tablets, and Linux.
- Keep the README short. Add instructions and screenshots to the relevant guide only when behavior ships.
