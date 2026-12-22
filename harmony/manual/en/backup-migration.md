# Backup, restore, and Android migration

## Where backup lives

Open **Settings → Data → Sync and Backups**. This build provides backup, restore or delete backups, and an explanation of the backup location. Backups are stored in the app's own storage directory; they are not automatically synchronized to a cloud service.

![FlowInk Sync and Backups page with callouts for Backup, the backup location, and Restore or delete backups](/manual/backup-en.png)

*Callouts: ① Backup (creates a backup and warns before overwriting a name that already exists); ② Restore or delete backups. When no password is set, the restore row warns that protected notes will not be restored from a backup.*

## Create a backup

1. Open **Settings → Data → Sync and Backups** and tap `Backup`.
2. In the `Insert backup name` dialog, change the name or keep the default date-and-time name. If the name is already used, the dialog warns that it will be overwritten.
3. Tap `Confirm`. When it finishes, the page reports the number of notes and attachments processed, along with anything skipped or failed.

Create a backup before upgrading, setting a password, or cleaning up important notes. Names, dates, and status messages appear in the backup list.

## Restore or delete a backup

1. On the same page tap `Restore or delete backups`.
2. Pick a backup in the radio list: `Restore` opens the restore confirmation and `Delete` opens the delete confirmation; without a selection FlowInk asks you to choose one first.
3. Restoring asks for another confirmation (warning that protected notes are skipped while no password is set). The confirmation only offers `Confirm`; tapping the mask or Back cancels. Notes and attachments from the backup are imported; existing notes with the same identity can be overwritten, so create a fresh backup first.

Whether a locked note restores depends on the correct password. Without a password, locked notes in the backup are skipped for security; a forgotten password can also leave some locked notes unrecoverable. The result lists missing attachments, failed files, and locked notes that could not be decrypted. Read those messages before continuing.

## About migration from the Android app

This test build does not yet expose an entry in the interface for directly choosing an Android backup directory, importing an external backup file, or one-tap migration from the Android app. It can restore backups created by this app, but that does not mean it can read data from an old Android device. Do not follow old Omni-Notes backup paths or third-party scripts.

When a later version offers an official migration entry, use that version's release notes and this manual. This page will not turn a planned entry into steps that do not exist yet.

## Before clearing data

**Settings → Data → Clear all data** removes notes, categories, attachments, and related data inside the app and makes reminders invalid. Content lost here cannot be recovered unless a backup exists; confirm that a backup is present and can be restored in FlowInk first. Backups stay in app storage until you delete them from the restore or delete backups page.
