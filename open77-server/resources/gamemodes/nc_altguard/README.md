# nc_altguard

Fixes the camera not turning with the mouse after ALT (ALT+Tab).

- `open77_contextmenu` (system resource, not edited) takes the mouse while ALT is held. After ALT+Tab the platform suspends that focus and gives it back when the game is in front again, even though the menu is closed. The camera then stops following the mouse.
- This resource watches the game window. When it comes back to the front and ALT is not held, it calls the menu's public `close` export (at 250 ms, 1 s and 2.5 s). `close` only releases the menu's own focus and control blocks.
- `/camfix`: releases it by hand.
- `DisableAltMenu = true` in `client/config.lua` turns the ALT+click menu off completely (`setTargetingEnabled(false)`). Its actions still work as commands (`/give`, `/montrercarte`, `/embaucher`).

Client only. Permission: `input.actions` (read only). Load it after `open77_contextmenu`.
