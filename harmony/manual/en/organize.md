# Categories, tags, search, and archive

As notes accumulate, categories answer “where does it belong”, tags connect related notes, search helps you find one, and archive keeps finished notes out of the way.

![FlowInk notes list with callouts for side navigation, search, sort, new note, and a note card](/manual/list-en.png)

*Callouts: ① Side navigation (categories, archive, trash, and other sections live here too); ② Search; ③ Sort; ④ New-note menu; ⑤ Note card, long-press for multi-select.*

## File notes in categories

A note belongs to at most one category. A category has a name, an optional description, and a color.

- **Create one**: open `Categorize as` in the editor, choose `Add category`, enter a name and color, and save. The new category is applied to the current note immediately.
- **Assign a note**: open `Categorize as` and pick an existing category. `Remove category` makes the note uncategorized.
- **Edit or delete one**: long-press a category in the navigation drawer. You can change its name, description, and color. Deleting a used category keeps its notes and makes them uncategorized; it does not delete their content.
- **Category colors**: pick the color while creating or editing a category. How it appears on cards and titles follows **Settings → Interface → Application color scheme** (`Disabled`, `Strip only`, `Notes list only`, `Complete`). In this build that row is shown but not adjustable yet; the default shows the color strip.

An empty category stays available. Names cannot be duplicated; leading and trailing spaces are removed.

## Connect notes with tags

Tags are written inside a note as `#tag` rather than kept as separate folders.

1. Type a form such as `#travel` in a title or body. After saving, `travel` is recognized as a tag.
2. You can also use the tag icon in the editor to pick an existing tag. Clearing a tag removes it from the note.
3. Long-press a note in the list to enter multi-select, then use the tag button to add or remove tags on several notes at once.

A tag starts with a letter and needs at least two characters after `#` (letters first, digits allowed afterwards); a leading digit or a single letter is not a tag. Other characters end it, so `#todo_list` gives the tag `todo`, and scripts such as Chinese work as tags too. Even when the last note stops using a tag, the tag remains available for selection until app data is cleared.

## Search and sort

- **Search**: tap the magnifying glass at the top of the list, then type text to search titles and bodies in the current section. Tap the close button in the search bar to clear the query and return to the full list.
- **Sort**: the sort menu orders the current list by `Title`, `Creation date`, `Last modification date`, or `Reminder date`. Sorting changes display order only; it never rewrites notes.
- **List density**: the list's own overflow menu switches between `Reduced view` and `Expanded view`. Cards in a section follow the selected sort order.

## Archive and trash

- **Archive**: choose `Archive` in the note menu, or swipe the note to archive it. Archived notes leave the Notes section and appear under Archive; `Restore from archive` puts one back.
- **Move to trash**: choose `Trash` in the note menu, or use swipe-to-trash when enabled. The note leaves its section and reminders; the drawer section named `Trash` is the bin, and a trashed note offers `Restore from trash` in its editor menu.
- **Delete permanently**: long-press notes in Trash to multi-select and use the restore or permanent-delete actions, or choose `Empty trash` in the Trash section's overflow menu. Permanent deletion cannot be undone.
- **Undo a recent action**: after archiving, trashing, or similar actions performed from the list (multi-select or swipe), a short undo bar appears at the bottom. Tap `Undo` before it disappears.
- **Multi-select**: long-press a note to select several, then assign categories or tags, add a reminder, archive, trash, share, or merge where available. In Trash, multi-select offers only restore and permanent delete.

With **Settings → Behaviors → Swipe notes** enabled, you can swipe list items. `Swipe to trash` controls whether a swipe may send a note to Trash. With `Navigation menu on exit` enabled, Back on the list opens the navigation drawer first.
