# Official resources (vendor)

The `rp/` and `platform/` folders are copies of `github.com/Open2077/open77-resources` (MIT, see `LICENSE`).

- Source commit: `51e226ed630c5cd0fcfea1bd3b354148ec299ef0` (2026-11-08)
- `platform/` = the repo's `system/` resources that weren't on our server. `resources/system/` on the server is untouched.
- Don't edit these files directly; any change has to be recorded below so it can be redone on an update.

## Our patches
| File | Change | Reason |
|---|---|---|
| `rp/rp_inventory/open77.lua` | added `players.damage.apply` | `Open77.players.heal` needs `players.damage.apply` + `players.stats.apply` (`open77_api`); without it, healing items are refused |
| `rp/rp_jobs/shared/config.lua` | every job except `ncpd` and `trauma` set to `civil = false, reserved = true` | owner decision 2026-11-29: rp_jobs holds only government jobs; businesses live in `nc_orgs` (7 ranks). Nobody can take a reserved job, and the agency only offers "resign" |
| `rp/rp_identity/client/main.lua` | the ID form waits while the character creator is open (`open77_creator:visibility`) and opens 2s after it closes | for a new player both opened together; the form took the cursor and released it on close, leaving the creator mouse-less (reported 2026-11-28) |
| `rp/rp_identity/server/main.lua` | last name optional (stored as `""`, `fullNameOf` drops it); new origin `streetkid`; refused field codes sent to the client (`rp_identity:formRefusedFields`) and `rp_identity:registered` on success | phase 2 (2026-12-13): owner wants the last name optional and the offline life paths (Nomad / Street Kid / Corpo) |
| `rp/rp_identity/client/main.lua`, `open77.lua` | `EXTERNAL_FORM = true`: the form is `nc_register`'s Persian WebUI, linked by client-local events; permission `local.events`; version 1.0.1 | phase 2: Persian registration form |
| `rp/rp_admin/shared/config.lua`, `rp/rp_economy/server/config.lua` | `MaxMoney`, mint budgets `rp_admin` and `internal.admin` raised to 1e12 (= `maxBalance`); with `startup.commands` `mint1 rp_economy sys:* money 1000000000000` | owner 2026-12-13: admin money commands must not be capped (wanted 100 billion; the 2M/hour coordinator cap silently reverted a /setmoney) |
| `rp/rp_admin/server/main.lua` | new restricted command `/tp <id>` (ACL `command.tp`) calling the panel's `actTeleport(..., "goto")`, plus its suggestion | owner request 2026-11-29: quick teleport to a player without opening the panel |

## validate notes (op77.208)
`open77_validate` reports these errors, which are false positives:
- `Open77.database.*.await` and `MySQL.ready`: the platform's own documented forms (API card `Open77.database.query` and guide `server-api#waiting-for-the-database`).
- `WebUI.create` (open77_uikit): Freeroam on this same server uses it.
- `setmetatable` in `rp_inventory/shared/schema.lua`: it's only called on the server (`server/main.lua:31`).
- Missing `players.life.read` for `Open77.players.get` (rp_economy, rp_jobs): per the API card, without it only the life fields are absent; position still comes through.
