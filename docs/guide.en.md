# Folio user guide

[Português](guide.pt-BR.md) · [Home](../README.md) · **Writing** · [Review](review.en.md) · [Sync](sync.md) · [Development](development.en.md)

**Folio 0.0.9** is a minimalist writing space for novels, short stories and essays. Hide the library and toolbars while drafting. Review a scene or a whole manuscript when you are ready.

Create a **book** for your story and a **note** for each chapter or scene. Folio saves your work on this device as you type. You can write and revise without an account or an internet connection.

**Already installed?** [Write your first chapter](#your-first-chapter) or [review a draft](review.en.md).

[Installation](#installation-and-updates) · [Chapters and search](#organize-your-book) · [Markdown](#show-or-hide-markdown) · [Settings](#settings) · [Export](#import-and-export) · [Archive](#archive-and-deletion) · [Shortcuts](#shortcuts)

## Installation and updates

### Linux

1. Download the [AppImage for Linux x86-64](https://github.com/danielescada/folio/releases/download/0.0.9/Folio-x86_64.AppImage). Folio uses GTK 3.
2. Open a terminal in the download folder and run both commands.

```sh
chmod +x Folio-x86_64.AppImage
./Folio-x86_64.AppImage
```

If you see a FUSE error, run `./Folio-x86_64.AppImage --appimage-extract-and-run`.

### Android

Download the [APK for Android 8 or later](https://github.com/danielescada/folio/releases/download/0.0.9/Folio-Android.apk) on your phone or tablet. Open the file and follow the installation prompts. The same APK supports 32-bit and 64-bit ARM and x86-64.

### How to update

Wait for Folio to finish saving, [export your books](#import-and-export), and close the app.

- **Linux** — Open the new AppImage.
- **Android** — Open the new APK and choose **Update**. **Uninstalling Folio erases your local library.**

<details>
<summary>Verify a download on Linux</summary>

Save [SHA256SUMS.txt](https://github.com/danielescada/folio/releases/download/0.0.9/SHA256SUMS.txt) in the same folder as your AppImage or APK. Open a terminal there and run the command below. Check that your file is listed with `OK`.

```sh
sha256sum --check --ignore-missing SHA256SUMS.txt
```

</details>

## Your first chapter

Folio opens with a sample story in Portuguese. Create another book to start your own story.

1. Open **Library** using the icon in the upper left. On wide screens, it’s already visible on the left.
2. If Folio opens in Portuguese, choose **Configurações → English** and close the dialog.
3. Select **+** beside **My books**. Name your book and choose **Confirm**.
4. The first note opens automatically. Give it a title, such as *The Last Ferry*, and start writing below it.
5. To begin another chapter, select **New note** under the book’s name.

<picture>
  <source media="(max-width: 600px)" srcset="screenshots/mobile-library.png">
  <img src="screenshots/library.png" alt="The Island of Hours in the library. The Last Ferry is selected and New note appears below the chapters.">
</picture>

To put away the sample story, open **…** beside its book title and choose **Archive book**. You can [restore it](#archive-and-deletion) later.

Folio saves automatically. On larger screens, **Saved** appears at the top. Press `Ctrl+S` to save immediately.

If you see **Retry saving**, keep the app open and try again. If the error persists, [export a copy of your note](#import-and-export) before closing Folio.

## Organize your book

Each note is a chapter or scene. Open **…** next to a book to change its chapter order and review language. Both settings travel with the book. Choose **Use app language** to follow the menus.

- **Organize chapters** appears when the book has at least two active notes. Drag a handle or tap an arrow. You can also choose **Move up** or **Move down** from the note menu.
- Press `Ctrl+P` or use the search icon in the library to jump to a chapter by title or book name.
- Press `Ctrl+F` or choose **Find and replace** from the note menu. Select **Book** to search all active chapters. **Aa** matches case.

<p align="center">
  <img src="screenshots/order.png" width="320" alt="Drag handles and arrows next to the chapter titles.">
  <img src="screenshots/find.png" width="320" alt="Two occurrences of bell highlighted in search results.">
</p>

Expand **Replace** to change one match or preview **Replace all**. The search skips code and link addresses. A match crossing a link boundary is protected. Use **Undo** immediately to revert the group.

## Writing

Select a passage and use the top toolbar to format it. On a phone, swipe the toolbar sideways for more buttons. If you have an external keyboard, try the [shortcuts](#shortcuts).

To hide the toolbars, select the full-screen icon in the upper right. To leave **Focus mode**, select the same icon or press `Esc`.

<p align="center">
  <a href="screenshots/phone.png"><img src="screenshots/phone.png" width="270" alt="The phone editor in dark mode, with formatting above the chapter and review tools below it."></a>
  <a href="screenshots/focus.png"><img src="screenshots/focus.png" width="270" alt="The same chapter in Focus mode with the exit button in the upper right."></a>
</p>

### Show or hide Markdown

Turn off **Settings → Show Markdown** to see `**three times**` as **three times**. You can turn the symbols back on at any time. Markdown exports keep the original symbols. Other formats render the styles.

<p align="center">
  <a href="screenshots/markdown-source.png"><img src="screenshots/markdown-source.png" width="386" alt="With Show Markdown on, two asterisks appear on each side of three times."></a>
  <a href="screenshots/markdown.png"><img src="screenshots/markdown.png" width="386" alt="With the markers hidden, three times appears in bold and the second paragraph in italics."></a>
</p>

- **Markers visible** — Edit the formatting symbols and link addresses directly.
- **Markers hidden** — Arrow keys, selection, copying, and deletion act on the visible text. Press `Ctrl+B`, type in bold, then press `Ctrl+B` again to continue in plain text. Use `Ctrl+I` the same way for italics.

| Style | What to type |
| --- | --- |
| Heading and subheading | `# The Last Ferry` and `## On the Pier` |
| Bold and italic | `**three times**` and `*midnight*` |
| Strikethrough | `~~yesterday~~` |
| Quotation | `> The bell rang.` |
| Bulleted or numbered list | `- First item` or `1. First item` |

**Lists** — Press `Enter` at the end of an item to add another. Press `Enter` on an empty item to end the list. To format several lines at once, select them and use the list button.

**Links** — With markers hidden, select the text, choose **Link**, and enter the address. With markers visible, type `[Map](https://example.org)`.

## Settings

Open **Settings** at the bottom of the library. Your choices stay on this device.

- **Language** — Choose English or Portuguese for the menus. To review a draft in the other language, choose **… → Review language** beside the book.
- **Theme** — Choose Light, Dark, or OLED. OLED uses a black background.
- **Editor Font** — Choose one of six fonts. Each name appears in its own typeface. Your choice applies to note titles and body text. To switch back, choose **Source Serif 4 (Default)**.

<p align="center">
  <a href="screenshots/settings.png"><img src="screenshots/settings.png" width="338" alt="Settings with theme, language, font, Markdown, and keyboard shortcuts."></a>
  <a href="screenshots/fonts.png"><img src="screenshots/fonts.png" width="338" alt="The six editor fonts, including Atkinson Hyperlegible Next and Literata."></a>
</p>

### Write comfortably

Go to **Settings → Writing** to adjust width and spacing. Choose **Paragraph** or **Sentence**, then enter Focus with `Ctrl+Shift+F` to dim surrounding text. Typewriter scrolling follows the active line as you type. You can still scroll back to read. Folio remembers the position on this device while the chapter revision matches.

**Smart punctuation** is optional. Try typing two hyphens in a sentence. In a Portuguese book, type two hyphens and a space at the start of a line for dialogue. Undo once to restore what you typed.

<p align="center">
  <a href="screenshots/writing.png"><img src="screenshots/writing.png" width="344" alt="Focus, scrolling, spacing and punctuation settings."></a>
</p>

## Revision and rhythm

Choose a tool on the bottom bar, then select a result to jump to the passage. On a phone, press and hold an icon to see its name.

For the whole manuscript, open **… → Review book** beside the book. Choose a check and jump to any matching chapter. [Try the ten Potential Issues filters](review.en.md#potential-issues).

[Check grammar](review.en.md#spelling-and-grammar) · [Find repetitions](review.en.md#repetitions) · [Explore sentence rhythm](review.en.md#sentence-length) · [All review tools](review.en.md)

<details>
<summary>See the editor on a phone and a tablet</summary>

<p align="center">
  <a href="screenshots/mobile-editor.png"><img src="screenshots/mobile-editor.png" width="220" alt="Chapter open in the phone editor."></a>
  <a href="screenshots/tablet.png"><img src="screenshots/tablet.png" width="530" alt="Repeated words highlighted on a tablet in dark mode."></a>
</p>

</details>

## Counts and readability

Select **Word count** to see reading time, chapter and book totals, the page estimate and an optional word target. Select **Flesch** for reading ease. [Learn how the estimates work](review.en.md#counts-and-readability).

## Import and export

Choose **… → Import Markdown** beside the destination book.

Choose a UTF-8 text file. If the first line is `# Title`, Folio uses it as the note title. Otherwise, it uses the filename. Folio cancels the import if it would push the library over 16 MiB.

Choose **… → Export…** beside the note or book. Use `Ctrl+Shift+S` for the open note. Folio remembers the last successful format separately for notes and books.

<p align="center">
  <a href="screenshots/export.png"><img src="screenshots/export.png" width="344" alt="The five export formats for an entire book."></a>
</p>

- **Markdown** preserves source formatting. An exported book becomes one file with `---` between chapters.
- **DOCX** and **ODT** create editable manuscripts with chapter breaks and paragraph styles.
- **EPUB** provides reflowable chapters and a table of contents.
- **PDF** embeds fonts and includes page numbers. Choose A4, A5 or 14 × 21 cm. Actual pagination may differ from the word count estimate.

EPUB and PDF accept an optional author. Exports omit archived chapters. Import still accepts Markdown and UTF-8 text.

If you import a Markdown book again, it becomes a single note.

## Archive and deletion

Open the item’s **…** menu and choose **Archive note** or **Archive book**. To find it again, open **Archive** below **Sync** in the sidebar.

<p align="center">
  <a href="screenshots/book.png"><img src="screenshots/book.png" width="376" alt="The book menu includes import, export, and archive actions."></a>
  <a href="screenshots/archive.png"><img src="screenshots/archive.png" width="376" alt="An archived note and book, each with a restore button and a trash icon."></a>
</p>

- Choose **Restore** to bring an item back. Restoring a note also restores its book if necessary.
- To delete an item, select the trash icon and confirm **Delete permanently**.

> **Deletion is permanent.** Deleting a book removes all its notes, including archived ones. Deletion takes precedence over offline edits and reaches your other devices the next time you sync.

## Storage and sync

Folio saves on this device. To share changes with another device, open **Sync** and follow the [Bluetooth and cloud guide](sync.md).

**Keep a separate backup.** Sync also carries deletions.

- **Android** — Export your books outside the app. Restore any archived notes you want to keep and export them separately.
- **Linux** — Close Folio and copy `~/.local/share/folio/`. The library lives in `library.json`. Folio can overwrite edits made in `Markdown/` when it regenerates those files.

If Folio says the library was saved but the Markdown copies may be out of date, check free space and folder permissions. Reopen Folio to try generating the copies again.

## Shortcuts

You can also find these in **Settings → Shortcuts**. Your system may reserve some key combinations.

| Action | Shortcut |
| --- | --- |
| Bold or italic | `Ctrl+B` or `Ctrl+I` |
| Insert a link | `Ctrl+K` |
| Undo or redo | `Ctrl+Z` or `Ctrl+Shift+Z` |
| Find and replace | `Ctrl+F` |
| Go to chapter | `Ctrl+P` |
| Save | `Ctrl+S` |
| Create a note or, in an empty library, your first book | `Ctrl+Shift+N` |
| Import or export a note | `Ctrl+O` or `Ctrl+Shift+S` |
| Show or hide the library | `Ctrl+Shift+L` |
| Toggle Focus mode | `Ctrl+Shift+F` |
| Open Settings | `Ctrl+,` |
| Go back or close the current tool | `Esc` |
| Save and quit on Linux | `Ctrl+Q` or `Ctrl+W` |

[Back to top](#folio-user-guide) · [Review a chapter](review.en.md) · [Sync two devices](sync.md)
