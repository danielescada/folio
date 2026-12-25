# Folio 0.0.9 · Preview guide

[Português](preview.pt-BR.md) · [Published version](guide.en.md) · [Development plan](roadmap.md)

This guide covers the local development build. The GitHub download links still point to 0.0.3.

## Organize your book

Each note is a chapter or scene. Open **…** next to a book to change its chapter order and review language. Both settings travel with the book. Choose **Use app language** to follow the menus.

- **Organize chapters** appears when the book has at least two active notes. Drag a handle or tap an arrow. You can also choose **Move up** or **Move down** from the note menu.
- Press `Ctrl+P` or use the search icon in the library to jump to a chapter by title or book name.
- Press `Ctrl+F` or choose **Find and replace** from the note menu. Select **Book** to search all active chapters. **Aa** matches case.

<p align="center">
  <img src="screenshots/preview/order.png" width="320" alt="Drag handles and arrows next to the chapter titles.">
  <img src="screenshots/preview/find.png" width="320" alt="Two occurrences of bell highlighted in search results.">
</p>

Expand **Replace** to change one match or preview **Replace all**. The search skips code and link addresses. A match crossing a link boundary is protected. Use **Undo** immediately to revert the group.

## Write comfortably

Go to **Settings → Writing** to adjust width and spacing. Choose **Paragraph** or **Sentence**, then enter Focus with `Ctrl+Shift+F` to dim surrounding text. Typewriter scrolling follows the active line as you type. You can still scroll back to read. Folio remembers the position on this device while the chapter revision matches.

**Smart punctuation** is optional. Try typing two hyphens in a sentence. In a Portuguese book, type two hyphens and a space at the start of a line for dialogue. Undo once to restore what you typed.

## Review a draft

| Open | Try |
| --- | --- |
| **Repetitions → Repetition distance** | Look within a paragraph, 50, 100 or 250 words, or the whole chapter. Common words count toward the distance even when hidden. |
| **Potential Issues** | Check viewpoint filters, redundancies and three consecutive sentences starting with the same word. Keep intentional repetition or emphasis. |
| **Sentence length** | Check paragraphs of up to 10 words, at least 120 words, or three similar lengths in a row. Separate paragraphs with a blank line. |
| **Word count** | Compare chapter and book totals, set a local book target, or change the page estimate. Reading time assumes 220 words per minute. |
| **Book menu → Review book** | Pick a check. Tap a chapter and then a passage. Close or cancel at any time. Running the same check again reuses unchanged chapters during this session. |

## Export offline

Choose **… → Export…** beside the note or book. Use `Ctrl+Shift+S` for the open note. Folio remembers the last successful format separately for notes and books.

<p align="center">
  <img src="screenshots/preview/writing.png" width="320" alt="Focus, typewriter, spacing and punctuation options.">
  <img src="screenshots/preview/export.png" width="320" alt="Five formats in the book export menu.">
</p>

- **Markdown** preserves source formatting. An exported book becomes one file with `---` between chapters.
- **DOCX** and **ODT** create editable manuscripts with chapter breaks and paragraph styles.
- **EPUB** provides reflowable chapters and a table of contents.
- **PDF** embeds fonts and includes page numbers. Choose A4, A5 or 14 × 21 cm. Actual pagination may differ from the word count estimate.

EPUB and PDF accept an optional author. Exports omit archived chapters. Import still accepts Markdown and UTF-8 text.

## Sync deliberately

Open **Sync**, select the provider, authorize and confirm the exchange. **The entire library syncs, including archived items and deletions.** Use the same provider registration and account on both devices. Custom registrations remain available. See the [provider instructions](sync.md#first-connection) if your build needs credentials.

After the first successful sync, use **Sync now**. Check the last successful exchange and pending edits here. Before switching destinations, you can sync the previous one or save a local JSON copy. Keep this copy private. It contains the library and is intended for recovery, outside Markdown import.

Automatic cloud sync is **off by default**. When enabled, Folio checks on open, on resume and after an idle pause. It can pause after a conflict, expired grant, missing device copy or incomplete listing. Review conflict copies and confirm the account before resuming. MEGA requires a new login after you quit. Bluetooth and Linux folder sync stay manual.
