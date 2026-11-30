# nc_chat

The TEHRAN 2077 chat, replacing `open77_chat`. A WebUI page (browser engine), so:

- **Full Persian:** every message picks its own direction (`dir="auto"`); Persian right-to-left, English left-to-right, mixed text correct. Font: Vazirmatn (in `web/fonts`, SIL OFL 1.1).
- **Cursor:** when chat opens (T), keyboard and mouse both go to the page (`setFocus(true, true)`).
- **Copying:** select text with the mouse and press Ctrl+C. The selection is written to the Windows clipboard with `Open77.clipboard.setText`.
- Commands `/`, suggestions, Tab, history with up/down arrows, Escape to close.

## Compatibility
Exactly the `open77_chat` event contract, so `Open77.chat.*`, freeroam, rp_* and other resources need no changes:
- Client: `chat:addMessage`, `chat:addSuggestion(s)`, `chat:removeSuggestion`, `chat:clearSuggestions`, `chat:addTemplate`, `chat:clear`, `chat:setEnabled`, `open77:command:result`, `open77:chat:open` (the host's T key), `open77:chat:visibility`.
- Server: `chat:submit`, `chat:ready`, the cancellable `chatMessage` event, `chat:message`, and the bus events `chat:addMessage`/`broadcast`/`clear`/`setEnabled`/`setServerEnabled`/`addSuggestion(s)`/`removeSuggestion`. Commands `/help`, `/clear`, `/id`.

## Install
In `resources.load`, remove `"open77_chat"` and add `"nc_chat"`. Going back is the reverse. The files in `resources/system/` aren't touched.

## Settings
- `server/config.lua`: message length, rate limit (5 messages per 5 seconds), colors.
- `client/config.lua`: language, page size, feed duration when closed, history count.
- Text: `server/locales.lua`, `client/locales.lua`.

## Security
Only the server decides: cleanup (control characters, invalid UTF-8, 256-byte limit), rate limit, then the `chatMessage` veto. The page renders text only with `textContent` (no HTML).
