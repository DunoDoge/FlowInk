# Settings and troubleshooting

Settings has two levels: six preference groups, plus Help and About directly on the root page. The beta group does not appear until AppTest is genuinely available.

![FlowInk Settings root with callouts for preference groups, Help, and About](/manual/settings-en.png)

*Callouts: ① The six preference groups; ② Help: Online manual and App tour; ③ About: What's new, Statistics, and About FlowInk. This build does not show a beta group.*

## Where to find common settings

- **Data**: Sync and Backups, Password, Request password on access, Erase all data.
- **Interface**: Language, Application color scheme, Floating action button, Attachments on bottom, Prettified dates.
- **Navigation**: Dynamic menu, Note count, Group not categorized, Navigation menu on exit.
- **Behaviors**: Checklists (checked-item behavior), Instant search, Swipe notes, Swipe to trash, Automatic location, Video attachments.
- **Notifications**: Vibration, Ringtone, Second reminder delay, Enable notifications persistence.
- **Privacy**: Error reporting and `Save logs to file`.

In this build the rows `Application color scheme`, `Checklists`, `Video attachments`, `Ringtone`, and `Second reminder delay` are shown but not adjustable yet; the other switches, the language list, and the backup entries all work. The preference groups keep the upstream Omni-Notes meaning. FlowInk's own Language, Help, About, and App tour entries live directly on the Settings page and do not use old product links.

## Change the language

Open **Settings → Interface → Language**, then choose `Follow system`, Simplified Chinese, or English.

![FlowInk Language page with callouts for Follow system, English, and Simplified Chinese](/manual/language-en.png)

*Callouts: ① Follow system (falls back to English for an unsupported system language); ② English; ③ 简体中文. The check mark follows the current choice.*

- The Settings page refreshes immediately; no restart is needed.
- This build enables only languages that pass its completeness check. An unsupported system language falls back to English instead of showing partial translations.
- Traditional Chinese and other languages with some migrated strings are not listed until translation and review are complete.

## The app tour and manual

**Settings → Help → App tour** reopens the five-page FlowInk tour at any time. It is the same tour shown to new users on first launch. Replaying it clears neither notes nor settings.

**Settings → Help → Online manual** opens this manual in the current interface language. If the official manual address has not been configured or is unavailable, FlowInk says `The online manual is not available yet. Please try again later.` and does not fall back to an old manual. This first version keeps the manual entry in Help only, rather than adding a help link beside every setting.

## About and licenses

**Settings → About → About FlowInk** shows the FlowInk name, icon, version, changelog entry, upstream attribution, actual third-party content, and project links. FlowInk's own copyright line is “FlowInk contributors”, separate from the Omni-Notes upstream copyright. The full GPL license can be read offline.

![FlowInk About page with callouts for name and version, copyright, upstream attribution, and third-party content](/manual/about-en.png)

*Callouts: ① FlowInk mark, app name, and version; ② FlowInk contributors copyright line; ③ upstream attribution, GPL license, and project link; ④ actual third-party content. The “View full licenses and sources” entry is further down the page.*

The About page currently offers only the source repository link. Issues are not enabled on the repository, so no dead feedback link is shown. The GitHub repository itself is public.

## Why is some content still in English?

This build enables only Simplified Chinese and English. Resources for other languages still exist in the repository, but they have not passed the checks for complete FlowInk-owned copy, interface review, and placeholders, so they are not listed and are not selected automatically by the system. A language is added only after it meets the whole gate and has its manual.

## Common questions

**Why did I get no reminder notification?** Check that FlowInk has notification permission in system settings, then confirm the reminder is still in the future. A note moved to Trash or deleted no longer reminds you.

**Why did a tap and a long press on the new-note button swap actions?** Adjust `Floating action button` under **Settings → Interface**. When off, a tap opens the menu and a long press creates a text note; when on, the two actions are swapped.

**How can I help diagnose a problem?** Turn on **Settings → Privacy → Save logs to file**, restart FlowInk, and it writes logs to `logs/flowink.log` in app storage. Review the file and remove private content before sending it.

**Are notes uploaded to the cloud?** This build has no cloud sync or account system. Notes and attachments live on this device. Backups also stay in app storage unless you share or save them elsewhere yourself.
