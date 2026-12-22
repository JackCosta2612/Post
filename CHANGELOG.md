# Changelog

## 0.2.12

- Search action and label shortcuts in Settings.
- Show progress while loading more messages or search results.

## 0.2.11

- Fixed excessive blank space and scroll jumps in some emails.
- Made the draft editor fill the available space.

- Improved Gmail sync during bulk changes and added progress for queued changes.
- Moved the local mail cache to SQLite.
- Added snooze for messages and conversations.

- Fixed loading more cached messages after bulk deletion.

- Improved thread scrolling, loading, and opening animations.

## 0.2.8

- Fix embedded image resolution for duplicate, encoded and case-varied content identifiers.
- Refresh expired Gmail image references once while retaining downloaded image data.
- Paste clipboard text using the composer's current font and style.

## 0.2.7 · 5 October 2026

- Refresh Gmail label metadata when a query result conflicts with cached Inbox or Unread membership, reusing the downloaded message body.
- Apply explicit Gmail Inbox and Unread label constraints to both lists and counts.

- Explicitly exclude Spam and Trash from Primary’s Gmail query so its counts match the messages shown in the list.

## 0.2.6 · 5 October 2026

- Invalidate unread and folder counts after Gmail history changes and after completed message moves.
- Handle label-only history events and prevent in-flight count requests from restoring stale cache entries.
- Keep optimistic badge corrections when a refresh overlaps a message move. Manual refresh always requests fresh counts.

## 0.2.5 · 4 October 2026

- Learn label choices locally from manual message moves and corrections, using subject, sender and unquoted content.
- Automatically label and archive new inbox messages only after at least three strong examples agree. Uncertain messages stay in the inbox.
- Add Sorting settings to pause learning or automatic moves, choose destinations, import already organized cached mail, reset learning and undo recent automatic moves.
- Keep learned examples on the Mac, with no AI service, API key or subscription.

## 0.2.4

- Added all-mail and current-folder search, including Trash and Spam, with separate pagination and stale-result protection.
- Persisted completed conversations, separated body loading from inline media, and coalesced simultaneous thread requests.
- Cached message-list filtering and indexing to reduce repeated work during interface updates.
- Balanced mode preloads two nearby threads; faster mode preloads six.
- Refined transitions, button feedback, Settings spacing and text contrast.
- Kept selected thread messages anchored while earlier inline images load; manual scrolling releases the anchor.

## 0.2.3 · 2 October 2026

- Add signed Sparkle updates hosted on GitHub, with automatic check and installation preferences.
- Show release notes once after a version upgrade.
- Publish a universal app for Apple silicon and Intel Macs.

## 0.2.2 · 2 October 2026

- Add a subtle transition when navigating between sidebar sections, respecting Reduce Motion.
- Preserve padding inside email content with original colors in light and dark mode.
- Correct label badge counts to exclude Trash and Spam.
- Add Submerge as the default notification sound and preview selectable sounds.
- Improve hand-cursor reliability after menus, dragging and layout changes.

## 0.2.1 · 1 October 2026

- Add visible update controls to Account settings and the account menu.
- Move label reorder handles to the right of the visibility controls.
- Correct the release badge link.
- Settings closes on an outside click or Escape.
- Updated the feature video and screenshot gallery.

## 0.2.0 · 1 October 2026

First versioned release. Gmail synchronization, conversations, rich text composition, local schedules and Undo Send, section unread filters, draggable labels and mail, configurable notifications, independent fonts, appearance and cache settings. Includes manual GitHub release checks.
