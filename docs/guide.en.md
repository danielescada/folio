# Folio user guide

[Português](guide.pt-BR.md) · [Sync](sync.md) · [Development](development.en.md) · [Project home](../README.md)

Folio organizes your writing into **books**. Inside each book, create a **note** for each chapter, scene, or fragment. You can write and revise offline on Linux and on Android phones and tablets.

**Already installed Folio?** Start with [Your first chapter](#your-first-chapter).

[Installation](#installation-and-updates) · [Writing](#writing) · [Revision](#revision-and-rhythm) · [Counts and readability](#counts-and-readability) · [Import and export](#import-and-export) · [Archive](#archive-and-deletion) · [Storage and sync](#storage-and-sync) · [Shortcuts](#shortcuts)

## Installation and updates

### Linux

Download the [Linux x86-64 AppImage](https://github.com/danielescada/folio/releases/download/0.0.2/Folio-x86_64.AppImage). Folio uses GTK 3. Open a terminal in the download folder and run both commands.

```sh
chmod +x Folio-x86_64.AppImage
./Folio-x86_64.AppImage
```

If you get a FUSE error, run `./Folio-x86_64.AppImage --appimage-extract-and-run`.

### Android

Download the [APK for Android 8 or later](https://github.com/danielescada/folio/releases/download/0.0.2/Folio-Android.apk) on your phone or tablet. Open the file and follow the installation prompts. The same APK supports 32-bit and 64-bit ARM and x86-64.

### How to update

Wait for Folio to finish saving, [export your books](#import-and-export), and close the app. On Linux, open the new AppImage. On Android, open the APK and choose **Update**.

> **Uninstalling Folio on Android erases your local library.** [Version 0.0.2](https://github.com/danielescada/folio/releases/tag/0.0.2) uses the same signing certificate as the previous build and has version code 12.

## Your first chapter

1. Open the library using the icon in the upper left. On wide screens, the library is already visible on the left.
2. If Folio opens in Portuguese, choose **Configurações → English** and close the settings panel.
3. Select **+** beside **My books**, enter the book’s name, and choose **Confirm**.
4. Folio opens your first note. Give it a title such as *The Crossing* and start writing in the field below.
5. Folio saves as you write. Press `Ctrl+S` to save immediately. If you see a save error, choose **Retry saving** before closing the app.
6. To start another chapter, select **New note** under the book’s name.

The first time you open Folio, you’ll see a sample story in Portuguese. To put it away, open the book’s **…** menu and choose **Archive book**.

When you switch chapters while Folio is open, it remembers your reading position. It also restores the cursor or selection if you return to the same revision of the note.

## Writing

- **Format a passage** — Select the text and use the top toolbar. On a phone, swipe the toolbar sideways to reach the other commands.
- **Write without distractions** — Select the full-screen icon to enter **Focus mode**. Use the same button or press `Esc` to leave.
- **Change the theme** — In **Settings**, choose **Light**, **Dark**, or **OLED**. The OLED theme uses a pure black background.
- **Change the language** — Choose **English** or **Português** in **Settings**. This sets the interface and review language on this device. Your writing stays in its original language.
- **Change the font** — Open **Settings → Editor Font**. Each name appears in its own typeface. Your choice applies to the title and body of every note on this device. All six fonts work offline and Markdown exports stay the same. To restore the original font, choose **Source Serif 4 (Default)**.

On phones and tablets, the layout becomes more compact when the on-screen keyboard leaves little room. With an external keyboard, you can also use [shortcuts](#shortcuts).

### Show or hide Markdown

Turn off **Show Markdown** in **Settings**. Folio now displays `**river**` as **river**. Turn it back on to edit the markers or a link’s destination. Both modes preserve the Markdown when you export.

With markers hidden, arrow keys, selection, copying, and deletion work on the visible text. To type a word in bold, press `Ctrl+B`, type the word, then press `Ctrl+B` again before continuing. The toolbar button stays highlighted while the style is active.

With text selected, the same command applies or removes bold on that selection. Italic (`Ctrl+I`) and the strikethrough button work the same way. To create a link, select the text, choose **Link**, and enter the address.

| Format | What to type |
| --- | --- |
| Heading or subheading | `# The Crossing` or `## The Far Bank` |
| Bold or italic | `**river**` or `*bell*` |
| Strikethrough | `~~yesterday~~` |
| Quotation | `> Night fell.` |
| List | `- First item` or `1. First item` |

Press `Enter` at the end of an item to continue the list. Press `Enter` on an empty item to leave the list. To turn several paragraphs into a list, select them and use the list button. Select the same button again to remove the formatting.

## Revision and rhythm

Choose a tool on the bottom bar. On a phone, press and hold an icon to see its name. Scroll through the results horizontally and select one to find the passage. Close the tool with **×**. The highlights are temporary.

The most frequent words and phrases appear first. Ties follow the order of first appearance in the note. **Sentence length** keeps sentences in reading order. In long notes, counts and review results update after a brief pause in typing.

### Spelling and grammar

A **red** underline marks a possible spelling mistake. **Blue** marks potential problems with agreement, punctuation, or phrasing.

Select a result and choose a suggestion to apply it. Close the dialog to keep the original. Check the suggestions carefully, especially in dialogue and around proper names.

### Repetitions

In the scene below, *bell* appears three times and *river* twice. Select **bell × 3** to highlight only that word. Select it again to move to the next occurrence. **Show all** brings back the other colors.

![The Crossing with three instances of “bell” in blue and two of “river” in pink](screenshots/repetitions.png)

- **Hide common words** filters out frequent words and words of up to two letters. Turn it off to include them.
- **Group word forms** brings forms such as *walk*, *walks*, and *walked* together under *walk*. By default, Folio counts each form separately.

### Word classes

Open **All classes**, check the categories you want to see, and choose **Apply**. To see verbs alone, choose **Clear** and check **Verbs**.

You can combine nouns, pronouns, verbs, adverbs, adjectives, conjunctions, and articles. Each class has a color. A second color under a word indicates another possible classification.

### Potential Issues

The tool opens with **Clichés** selected. Choose the filter name to switch to another check.

Select a phrase in the list to highlight only its occurrences. Select it again to move to the next one. Choose **Show all** to restore the other highlights.

| Filter | What to look for |
| --- | --- |
| Clichés | Look for familiar phrases such as *in the blink of an eye*. When two phrases start at the same word, Folio counts only the longer one, as in *time flies when you’re having fun*. |
| Filler Words | Try reading the sentence without words such as *really*. |
| Passive Voice | In *the letter was written*, consider whether the reader needs to know who wrote it. |
| Loose Pronouns | In *Alice saw Mary. She smiled.*, can the reader tell who smiled? The filter looks for missing references or more than one plausible person. |
| Commonly Misused | Select a word to compare uses such as *its* and *it’s*. |
| Lexical Illusions | Look for repeated strings of one to four words, such as *the river the river*. |
| SVO | Check how often your sentences follow subject, verb, object order. |

In **SVO**, turn on **Sentence openings only** in the results bar. The filter includes *The little boy reads a book* and skips *Yesterday, the little boy read a book*. On a phone, press and hold the icon beside **SVO** to see its name. Folio remembers this setting on your device.

### Sentence length

Each result shows the sentence number and word count. For example, **#2 · 4 words** means the second sentence has four words. Read the passage aloud to check the pace.

| Filter | What Folio highlights |
| --- | --- |
| Short | Sentences of up to 5 words. |
| Long | Sentences of 30 words or more. |
| Shortest or Longest | The shortest or longest sentences in the note, including ties. |
| Same length | Consecutive sentences with equal word counts. |
| Even rhythm | Three sentences in a row whose word counts differ by at most two. |

If you see **Basic review**, the language model is unavailable. Local rules still work with fewer features. [Learn how offline review works](development.en.md#offline-review).

## Counts and readability

Review and word counts cover the body of the current note. They exclude the note title. Folio counts visible link text and skips HTTP and HTTPS addresses, Markdown link destinations, inline code in backticks, and code blocks fenced with backticks or tildes.

Select the word count or page estimate to change the format.

| Format | Words per page |
| --- | ---: |
| A4 | 450 |
| A5 | 300 |
| 14 × 21 cm book | 250 |
| Manuscript | 275 |

Folio rounds up. A 600-word note comes to about 2 A4 pages or 3 book pages. The final layout may differ.

Select **Flesch** to see the reading ease score. The scale runs from 0 to 100. Higher scores suggest easier reading. The estimate uses sentence length and syllables per word. Small edits can change the score considerably in short passages.

## Import and export

| I want to… | Where to go |
| --- | --- |
| Open a file as a new note | Choose **… → Import Markdown** beside the destination book, even if it’s empty. You can also use the note menu. |
| Save a copy of one note | In the upper right, choose **… → Export Markdown**. |
| Save a whole book | In the library, choose **… → Export book** beside the book’s name. |

Choose a UTF-8 text file. If it starts with `# Title`, Folio uses that heading as the note title. Otherwise, it uses the filename without the extension. If adding the file would exceed the 16 MiB library limit, Folio leaves your library unchanged.

A book export combines all active notes in one `.md` file, separated by `---`. It excludes archived notes. Importing that file creates **one note**.

## Archive and deletion

Choose **Archive note** or **Archive book** from the item’s **…** menu. If you archive the last book, the library stays empty until you create or restore a book.

In the sidebar, open **Archive** below **Sync**.

- **Restore** returns the item to your library. Restoring a note also restores its book if needed.
- To remove an item for good, select the trash icon and confirm **Delete permanently**.

> **Deleting a book deletes all its notes, including archived ones.** Deletion takes precedence over offline edits and reaches other devices when you sync. Files you exported stay where you saved them.

## Storage and sync

Folio saves your work on the device. To share changes with another device, open **Sync**. Sync is manual and includes **all books and archived items**.

- [Bluetooth](sync.md#bluetooth) works offline between Linux and Android or between two Linux computers.
- [Local folder on Linux](sync.md#local-folder-on-linux) uses your existing cloud client.
- [Direct cloud sync](sync.md#direct-cloud-sync-on-linux-and-android) connects Folio to OneDrive, MEGA, Dropbox, or Google Drive on Linux and Android.

**Keep separate backups.** Sync also carries deletions. On Android, export your work before uninstalling. On Linux, close Folio and copy the `~/.local/share/folio/` folder. Your library is in `library.json`. Folio regenerates the files in `Markdown/` and can overwrite changes made there.

If Folio says the library was saved but the copies in `Markdown/` may be out of date, check free space and folder permissions. Reopen Folio to retry generating the copies.

## Shortcuts

Open **Settings → Shortcuts** for a quick reference. Your system may reserve some combinations.

| Action | Keys |
| --- | --- |
| Bold or italic | `Ctrl+B` or `Ctrl+I` |
| Insert a link | `Ctrl+K` |
| Undo or redo | `Ctrl+Z` or `Ctrl+Shift+Z` |
| Open Settings | `Ctrl+,` |
| Save | `Ctrl+S` |
| Create a note or, in an empty library, your first book | `Ctrl+Shift+N` |
| Import or export a note | `Ctrl+O` or `Ctrl+Shift+S` |
| Show or hide the library | `Ctrl+Shift+L` |
| Toggle focus mode | `Ctrl+Shift+F` |
| Go back or close the current tool | `Esc` |
| Save and quit on Linux | `Ctrl+Q` or `Ctrl+W` |

[Back to top](#folio-user-guide) · [Build and test](development.en.md) · [Licenses and credits](development.en.md#licenses-and-credits)
