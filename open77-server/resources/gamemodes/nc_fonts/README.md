# nc_fonts

Loads the Persian font **Vazirmatn** as a fallback for every NativeUI page (chat, menus, ...). Persian letters the platform fonts lack (Rajdhani, Lato, ...) are drawn from this font.

- Install: add `"nc_fonts"` to `resources.load` (as early as possible), then restart.
- Settings: `client/config.lua`.
- Font: Vazirmatn v33.003, © The Vazirmatn Project Authors, license SIL OFL 1.1 (`fonts/OFL.txt`). Downloaded from `github.com/rastikerdar/vazirmatn` (via jsDelivr).
- Only covers NativeUI pages; the game's own notifications have separate fonts.
- Expected log: `[nc_fonts] loaded fonts/Vazirmatn-Regular.ttf as fallback`
