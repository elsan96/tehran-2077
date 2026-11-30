# nc_outfit

After the character creator closes, puts a default outfit on the character's **empty** slots (t-shirt, jacket, pants, shoes). Clothes a player chose themselves aren't replaced. Underwear isn't touched.

- Install: add `"nc_outfit"` to `resources.load` after `open77_creator`, then restart.
- Settings: `server/config.lua`: `Default` (slot → record), `OutfitSlot`, `RateLimit`.
- How it works:
  1. The client sends `nc_outfit:check` when the creator closes (`open77_creator:visibility(false)`, 3 seconds later), or once 45 seconds after joining if the creator never opened.
  2. The server reads the real worn set with `Open77.clothing.requestSnapshot` (via the `open77_equipment` relay).
  3. Only empty slots are filled, with `Open77.clothing.set`. If a full outfit (`outfit`) is on, nothing changes.
- Security: the client only asks for a "check"; the clothes and slots are decided by the server. Rate limited (4 per minute).
- Expected log: `[nc_outfit] player N: default outfit applied to K empty slot(s)`
