# nc_opendoors

Keeps every door in the world open. Server only.

- `open77_doors` discovers doors as players get near them. This resource claims each unowned door (`register`), then sets `locked=false, sealed=false, automatic=false, autoClose=false, open=true`.
- If a player closes a door, it opens again (`ReopenWhenClosed`).
- It never touches lift doors, doors owned by another resource (for example `rp_housing`), `ExcludeIds` or `ExcludeZones`.
- Doors with no player within `ReleaseRadius` for `ReleaseAfterSec` are released, so the 4096-door registry does not fill up. They are claimed again when a player comes back.
- Only doors the game syncs over the network are covered. Doors that `open77_doors` never discovers stay as the game has them.

## Install
1. Copy the folder to `resources/gamemodes/nc_opendoors`.
2. Add `"nc_opendoors"` to `resources.load` after `open77_doors`.
3. Restart. Console: `[nc_opendoors] ready: N doors opened.`

## Turn it off
Set `Enabled = false` in `server/config.lua`, or remove it from `resources.load`. When the resource stops, `open77_doors` drops its doors and they go back to normal.

## Later: businesses and houses
Put their doors in `ExcludeZones` before any lock system goes live. Otherwise this resource owns those doors and the other resource gets `owned_by_other_resource`.
