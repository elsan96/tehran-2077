# Official resources (vendor)

The `rp/` and `platform/` folders are copies of `github.com/Open2077/open77-resources` (MIT, see `LICENSE`).

- Source commit: `51e226ed630c5cd0fcfea1bd3b354148ec299ef0` (2026-11-08)
- `platform/` = the repo's `system/` resources that weren't on our server. `resources/system/` on the server is untouched.
- Don't edit these files directly; any change has to be recorded below so it can be redone on an update.

## Our patches
| File | Change | Reason |
|---|---|---|
| `rp/rp_inventory/open77.lua` | added `players.damage.apply` | `Open77.players.heal` needs `players.damage.apply` + `players.stats.apply` (`open77_api`); without it, healing items are refused |

## validate notes (op77.208)
`open77_validate` reports these errors, which are false positives:
- `Open77.database.*.await` and `MySQL.ready`: the platform's own documented forms (API card `Open77.database.query` and guide `server-api#waiting-for-the-database`).
- `WebUI.create` (open77_uikit): Freeroam on this same server uses it.
- `setmetatable` in `rp_inventory/shared/schema.lua`: it's only called on the server (`server/main.lua:31`).
- Missing `players.life.read` for `Open77.players.get` (rp_economy, rp_jobs): per the API card, without it only the life fields are absent; position still comes through.
