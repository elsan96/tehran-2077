# nc_blips

Shows the server's places on the game's own map and minimap with the game's own icons (`Open77.blips`), the same way the offline game marks shops and ripperdocs.

- Places and icons live in `client/config.lua` (`Places`, `Types`). A place whose `x` and `y` are both 0 is skipped, so fill the coordinates in game with `/coords`.
- `Types` maps a place type to a vanilla sprite alias (`food`, `clothes`, `guns`, `meds`, `ripperdoc`, `bar`, `vehicle`, `fast_travel`, `vendor`, `tech`, `apartment`, `default`) and a view `range` in metres (0 = always visible).
- The title is the place's `label`. The description comes from `client/locales/<Locale>.lua`. `Locale = "en"` by default because it isn't confirmed yet that the vanilla map draws Persian right-to-left; switch to `"fa"` and check in game.
- Client only, one permission (`ui.vanilla.map`). Blips disappear when the resource stops. Change the config, then `/restart nc_blips` (players reconnect to get the new client files).
- ATMs (rp_bank) and the job agency (rp_jobs) already put their own pins on the map, so they aren't in this list. Car dealers and garages from `nc_vehicles` get their pins from nc_vehicles itself.
