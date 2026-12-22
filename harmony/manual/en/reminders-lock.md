# Reminders, pinning, and locking

These three features keep a note on time, keep it visible in the notification shade, or keep its content from being viewed directly.

![FlowInk editor with callouts for Add reminder and the more menu](/manual/editor-en.png)

*Callouts: ③ is Add reminder; ⑧ is the more menu, which contains Lock and Pin note. For the other callouts, see [Notes and checklists](notes.md).*

## Add a reminder

1. Open a note and tap `Add reminder` below the body.
2. Pick a date and time. A reminder must be in the future; a past time is not saved.
3. Optionally choose a repeat rule so the reminder returns daily, weekly, or at another fixed interval.
4. Confirm and save. When the time arrives, FlowInk sends a system notification.

Reminders need notification permission. FlowInk asks the first time; if you decline, the reminder stays on the note but no notification appears. You can grant notification permission to FlowInk again in system settings.

The delay used by `Remind me later` can be set under **Settings → Notifications → Second reminder delay**. The Reminders section lists only notes with reminders, and its overflow menu can hide past reminders. Changing the reminder time changes the next firing time. Moving a note to trash or deleting it also removes its reminder; other state changes may cancel or restore related notifications.

## Pin a note to the notification shade

In the note editor's overflow menu, choose `Pin note`. FlowInk asks for notification permission and puts the note's title and summary into the notification shade. Choose the same item again to unpin.

Pinning is a notification, not a favorite marker at the top of the list. If the note is moved to trash, deleted, or its lock state changes, its pinned notification is cancelled. A locked note never exposes unverified body text or attachment thumbnails in that notification.

## Set a password and lock a note

1. Open **Settings → Data → Password**.
2. Enter and confirm a password, then fill in a security question and answer and save. Until a password exists, `Request password on access` cannot be turned on.
3. Open the note you want to protect, choose `Lock` in the overflow menu, then save and leave the editor.

Once locked, the body and attachment thumbnails are hidden in lists, search, home-screen cards, and notifications; the title remains visible. Opening the locked note, including it in multi-select actions, or sharing it requires the password first.

To require one verification whenever FlowInk starts, turn on **Settings → Data → Request password on access**. FlowInk verifies the current password before turning it on. Afterward, starting the app requires verification once, and notes are not challenged one by one during that session.

## Change, remove, or forget the password

- **Change**: in **Settings → Data → Password**, enter the current password, then a new one and its confirmation, and fill in the security question and answer again.
- **Remove**: removing the password first verifies it. All locked notes are then unlocked and saved as ordinary notes, and the password, security question, and answer are cleared.
- **Forgot password**: the Password page offers `Forgot password`, which asks for the security answer. If the data key is not unlocked in this session, the security answer alone cannot recover locked content: you still need the original password to unlock it. Remember the password and back up important notes before setting one.

::: warning Back up first
This build is still in development. Before setting a password or locking an important note, confirm that a usable backup exists under **Settings → Data → Sync and Backups**, and keep the password safe.
:::
