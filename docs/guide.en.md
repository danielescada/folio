# Folio user guide

[Português](guide.pt-BR.md) · [Home](../README.md) · **Writing** · [Review](review.en.md) · [Sync](sync.md) · [Development](development.en.md)

Testing the local build? See the [0.0.9 preview guide](preview.en.md) for new writing tools, export formats and sync options.

Create a **book** for your story and a **note** for each chapter or scene. Folio saves your work on this device as you type. You can write and revise without an account or an internet connection.

**Already installed?** [Write your first chapter](#your-first-chapter) or [review a draft](review.en.md).

[Installation](#installation-and-updates) · [Markdown](#show-or-hide-markdown) · [Settings](#settings) · [Export](#import-and-export) · [Archive](#archive-and-deletion) · [Shortcuts](#shortcuts)

## Installation and updates

### Linux

1. Download the [AppImage for Linux x86-64](https://github.com/danielescada/folio/releases/download/0.0.3/Folio-x86_64.AppImage). Folio uses GTK 3.
2. Open a terminal in the download folder and run both commands.

```sh
chmod +x Folio-x86_64.AppImage
./Folio-x86_64.AppImage
```

If you see a FUSE error, run `./Folio-x86_64.AppImage --appimage-extract-and-run`.

### Android

Download the [APK for Android 8 or later](https://github.com/danielescada/folio/releases/download/0.0.3/Folio-Android.apk) on your phone or tablet. Open the file and follow the installation prompts. The same APK supports 32-bit and 64-bit ARM and x86-64.

### How to update

Wait for Folio to finish saving, [export your books](#import-and-export), and close the app.

- **Linux** — Open the new AppImage.
- **Android** — Open the new APK and choose **Update**. **Uninstalling Folio erases your local library.**

<details>
<summary>Verify a download on Linux</summary>

Save [SHA256SUMS.txt](https://github.com/danielescada/folio/releases/download/0.0.3/SHA256SUMS.txt) in the same folder as your AppImage or APK. Open a terminal there and run the command below. Check that your file is listed with `OK`.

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

## Writing

Select a passage and use the top toolbar to format it. On a phone, swipe the toolbar sideways for more buttons. If you have an external keyboard, try the [shortcuts](#shortcuts).

To hide the toolbars, select the full-screen icon in the upper right. To leave **Focus mode**, select the same icon or press `Esc`.

<p align="center">
  <a href="screenshots/phone.png"><img src="screenshots/phone.png" width="270" alt="The phone editor in dark mode, with formatting above the chapter and review tools below it."></a>
  <a href="screenshots/focus.png"><img src="screenshots/focus.png" width="270" alt="The same chapter in Focus mode with the exit button in the upper right."></a>
</p>

When you return to a chapter during the same session, Folio remembers your reading position. It also restores your cursor or selection if the note is still on the same revision.

### Show or hide Markdown

Turn off **Settings → Show Markdown** to see `**three times**` as **three times**. You can turn the symbols back on at any time. Exported files keep their Markdown.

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

- **Language** — Choose English or Portuguese. This sets the language of the menus and review tools. Your text stays in its original language.
- **Theme** — Choose Light, Dark, or OLED. OLED uses a black background.
- **Editor Font** — Choose one of six fonts. Each name appears in its own typeface. Your choice applies to note titles and body text. To switch back, choose **Source Serif 4 (Default)**.

<p align="center">
  <a href="screenshots/settings.png"><img src="screenshots/settings.png" width="338" alt="Settings with theme, language, font, Markdown, and keyboard shortcuts."></a>
  <a href="screenshots/fonts.png"><img src="screenshots/fonts.png" width="338" alt="The six editor fonts, including Atkinson Hyperlegible Next and Literata."></a>
</p>

## Revision and rhythm

Choose a tool on the bottom bar, then select a result to jump to the passage. On a phone, press and hold an icon to see its name.

[Check grammar](review.en.md#spelling-and-grammar) · [Find repetitions](review.en.md#repetitions) · [Explore sentence rhythm](review.en.md#sentence-length) · [All review tools](review.en.md)

<details>
<summary>See the editor on a phone and a tablet</summary>

<p align="center">
  <a href="screenshots/mobile-editor.png"><img src="screenshots/mobile-editor.png" width="220" alt="Chapter open in the phone editor."></a>
  <a href="screenshots/tablet.png"><img src="screenshots/tablet.png" width="530" alt="Repeated words highlighted on a tablet in dark mode."></a>
</p>

</details>

## Counts and readability

Select the word count to change the page format. Select **Flesch** to check reading ease. [Learn what the numbers mean](review.en.md#counts-and-readability).

## Import and export

| I want to… | How to do it |
| --- | --- |
| Import a note | Choose **… → Import Markdown** beside the destination book. |
| Save a copy of the open note | In the upper right, choose **… → Export Markdown**. |
| Combine chapters in one file | Choose **… → Export book** beside the book’s name. |

Choose a UTF-8 text file. If the first line is `# Title`, Folio uses it as the note title. Otherwise, it uses the filename. Folio cancels the import if it would push the library over 16 MiB.

**Export book** creates one `.md` file with the active notes separated by `---`. It skips archived notes. If you import that file again, it becomes **a single note**.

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
| Save | `Ctrl+S` |
| Create a note or, in an empty library, your first book | `Ctrl+Shift+N` |
| Import or export a note | `Ctrl+O` or `Ctrl+Shift+S` |
| Show or hide the library | `Ctrl+Shift+L` |
| Toggle Focus mode | `Ctrl+Shift+F` |
| Open Settings | `Ctrl+,` |
| Go back or close the current tool | `Esc` |
| Save and quit on Linux | `Ctrl+Q` or `Ctrl+W` |

[Back to top](#folio-user-guide) · [Review a chapter](review.en.md) · [Sync two devices](sync.md)
