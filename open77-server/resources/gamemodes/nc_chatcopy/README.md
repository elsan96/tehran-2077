# nc_chatcopy

The `/copychat [count]` command copies the last chat messages to the clipboard (default 10). Then paste them anywhere with Ctrl+V.

- Client only; the clipboard is the player's own machine's. It doesn't touch the platform chat (`open77_chat`): it keeps its own copy of the messages that arrive with `chat:addMessage`.
- Settings: `client/config.lua` (`Command`, `DefaultCount`, `MaxStored`, `MaxTextLength`, `Locale`). Text: `client/locales.lua`.
- Only messages that arrived after the resource started are kept. Local command answers (like the output of `/pos`) aren't in the list.
- Permissions: `network.events`, `clipboard.write`.
