# BUILD: TEHRAN 2077

| Item | Value | Date |
|---|---|---|
| Server build (`package-manifest.json`) | `2.50.0+op77.248` (linux-x64) | 2026-11-28 |
| Required client build | `2.50.0+op77.248` | 2026-11-28 |
| Devkit MCP index (`open77_build`) | `2.50.0+op77.208`, package `@open2077/mcp` 0.1.4 (remote) / 0.1.2 (npm) | 2026-11-28 |
| Game | Cyberpunk 2077 2.5 + Phantom Liberty (`expectedGameBuild: 25000`) | |
| Database | MariaDB, database `open77` | |
| Host | AWS Lightsail `parastoo`, eu-north-1, `small_3_0` (2 vCPU, 2GB), static IP 13.61.241.221 | |

> The server build (op77.248) is newer than the MCP index (op77.208), so a native that is new after 208 may be missing from the index. After every update, run `open77_build` and `open77_changes`.

## Change log

### 2026-11-28: Phase 0
- Added `nc_core` 0.1.0 and `nc_hello` 0.1.0 under `resources/gamemodes/`, at the end of `resources.load`.
- `open77_validate`: both have no errors and no warnings (against op77.208). `--check-config`: valid.
- After restart: both `started generation=1`, `nc_logs` table created.
- Config backup: `/opt/open77/server.jsonc.bak-20261128-215946`.
- No extra mods (`requiredMods.packages` is empty).
- Note: the old process didn't stop with SIGTERM within 90s and was killed with SIGKILL (behaviour that predates this change).

### 2026-11-28: Phase 1, batch 1 (official RP core)
- Source: `open77-resources` commit `51e226e` (MIT); details and patches in `open77-server/resources/rp/VENDOR.md`.
- `resources/platform/`: `open77_uikit`, `open77_loot`, `open77_transactions` (`resources/system/` untouched).
- `resources/rp/`: `rp_config`, `rp_logs`, `rp_economy`, `rp_bank`, `rp_identity`, `rp_inventory` (legacy backend), `rp_jobs`, `rp_admin`.
- `startup.commands` in `server.jsonc`:
  - `ensure open77_transactions` (it's auto_start false)
  - `tunable.set open77_transactions writers rp_economy:cash+bank+soc`
  - `tunable.set open77_transactions mint1 rp_economy sys:* money 2000000`
- `rp_selftest` was not installed (it depends on `rp_needs`, which isn't in this batch).
- Result after restart: all `started`, `rp_economy coordinator ready (store=sql)`, `rp_jobs 16 jobs`, `rp_bank 5 ATMs`.
- The only `ERR` (SQL 1062 in open77_transactions) is the coordinator's deliberate boot self-test, followed by `ready`.
- Config backup: `/opt/open77/server.jsonc.bak-20261128-221132`.
- Loaded resources: 48 before, 59 now (watch the client Lua budget).

### 2026-11-28: Shorter restarts
- The server didn't respond to SIGTERM and systemd waited 90s every time before SIGKILL.
- Drop-in `/etc/systemd/system/open77.service.d/stop-timeout.conf` sets `TimeoutStopSec=15`. Applied with `daemon-reload`, no restart.
- Tested: restart takes 15–16 seconds (was 90+).

### 2026-11-28: Owner access, creator fix, no NPCs
- `acl.jsonc`: owner principal (userId `49a803a0-…`, account F95OD5DFLEV4P) with `command.*`. Backup `acl.jsonc.bak-20261128-224717`.
- `rp_identity` patch: the ID form doesn't open over the character creator (see `rp/VENDOR.md`).
- Client log diagnosis (`D:\Cyberpunk 2077\red4ext\logs`): the game ran at 9–15 FPS, the NPC module took 17–23 ms per frame, and the creator stuck on "REBUILDING BODY" after a successful switch (491 camera refusals).
- At the owner's request, **all ambient NPCs are off**: `open77_traffic` and `open77_pedestrians` were removed from `resources.load` (backup `server.jsonc.bak-20261128-230039`). Load count is 59.
- Freeroam still makes NPCs only for deathmatch bots (`world.npcs`). `rp_shops` vendors need a decision in batch 2.

### 2026-11-28: nc_creator_undress
- New client resource: removes all clothing (including underwear, per the owner's request) while the character creator is open, removes it again after each body switch, and restores the previous clothes when the creator closes.
- `open77_validate`: no errors. In `resources.load` right after `open77_creator` (count 60). Backup `server.jsonc.bak-20261128-231047`.
- After restart: `nc_creator_undress started`.
- **Rolled back (23:14 UTC):** in-game the character didn't load. The client log showed `open77_equipment` repeatedly trying to put the underwear back (`stating UnderwearBottom failed: item_unavailable`) and `open77_cyberware` timing out (`native_equipment_timeout stage=legs`) while the body kept rebuilding. Removed from `resources.load` (backup `server.jsonc.bak-20261128-231419`). The folder stays in the repo but isn't loaded. Doing this needs a different approach (at least don't touch underwear, and coordinate with `open77_equipment`).

### 2026-11-28: nc_outfit (default outfit after creation)
- After the character creator closes, fills only empty slots (t-shirt, jacket, pants, shoes; records checked with `open77_data`). The server decides, via `Open77.clothing.requestSnapshot` / `Open77.clothing.set` (the `open77_equipment` relay). Underwear isn't touched.
- Chest size not changing: a client limitation, not the server's. The client log has `Skinning capacity unchanged: unsupported executable; requires verified Cyberpunk 2077 2.31 layout` (game 2.5); to report to OPEN//77.
- `open77_validate`: no errors. At the end of `resources.load` (count 60). Backup `server.jsonc.bak-20261128-233104`. After restart: `nc_outfit started`.
- First in-game test failed: the server log showed `snapshot failed` because the `open77_equipment` relay sends `requestSnapshot` with operation `all` (the API card example says `snapshot`). Fixed to accept both, validated, deployed, restarted at 23:35 UTC. **Not tested again yet.**

### 2026-11-29: camera doesn't turn with the mouse after the creator
- Owner: after the creator closes, the camera doesn't turn with the mouse; no cursor on screen (so it's not a page holding focus).
- Client log `open77-2026-11-29-08-35-04.log`: the creator closed normally (`Look saved`, `Scripted camera hold ended: camera_destroyed`, `movement.hold:released`). The first open failed with `open77_creator/client/main.lua:812: script execution budget exceeded` (FPS ~20). Nothing in the log explains the camera.
- New temporary resource `nc_diag` (client, read-only): after the creator closes it logs 15 samples of `input.blocks`, `isCaptured`, `camera.view` forward, `camera.cameras` and `thirdPersonState`; `/ncdiag` runs it manually. `open77_validate`: no errors. Added after `nc_outfit` (backup `server.jsonc.bak-20261129-075415`), `--check-config` valid, restarted 07:54 UTC: `nc_diag started`.
- Note: the server reports `2.50.0+op77.248`; the Devkit answers for `op77.208`.
- Test 09:00 (client time): the creator opened with no error, and after it closed the camera turned with the mouse (`fwd` changed in every sample, `held=false`, `captured=false`, only normal blocks `Map`/`WeaponWheel`). The owner confirmed it worked.
- Guess: the problem happens when the creator's first open crashes on `script execution budget exceeded` (low FPS) and it's opened again. `nc_diag` stays loaded so the next time it happens, the samples are in the log.

- Owner (later): the camera lock happens **after Alt+Tab of more than 2-3 seconds**. It's in the OPEN//77 client (nativeui `game deactivated`); to report upstream.

### 2026-11-29: nc_chatcopy
- `open77_chat` (system) opens without a cursor and its message text isn't selectable. The owner asked for a copy command instead.
- Client resource: `/copychat [count]` copies the last messages (default 10, up to 100 kept, from `chat:addMessage`) to the clipboard. Permissions `network.events`, `clipboard.write`.
- `open77_validate`: no errors. Added after `nc_diag` (backup `server.jsonc.bak-20261129-081454`), `--check-config` valid, restarted 08:19 UTC: `nc_chatcopy started`. In-game test: it worked (7 messages copied, including server messages and `/coords` output).
- Seen in the test: the `nc_hello` welcome shows the account id (`F95OD5DFLEV4P`) instead of the character name, because `Open77.players.name` returns the account name.

### 2026-11-29: Server logo
- The owner's image (Azadi Tower + Milad Tower, neon) as the launcher/site icon: `open77-server/branding/server-icon.png`, 256×256 PNG, 191 KiB (rules: PNG, 64–512 px, square, ≤256 KiB).
- On the server, `/opt/open77/server-icon.png` and `identity.icon = "server-icon.png"` (backup `server.jsonc.bak-20261129-082107`). Restarted 08:24 UTC.
- The Master accepted it: `iconUrl=/api/v1/icons/ceef6841…`. The served file's hash matches the local file.
- Banner: `open77-server/branding/server-banner.jpg`, 1200×400 JPEG, 58 KiB (the full image in the center, blurred sides with a neon edge line). Icon + banner = 249 KiB of the ~378 KiB budget. `identity.banner = "server-banner.jpg"` (backup `server.jsonc.bak-20261129-082802`), restarted 08:28 UTC, Master `bannerUrl=/api/v1/banners/b133d118…`.
- 08:50 UTC: banner replaced with the owner's dedicated design (Azadi Tower + Milad Tower + neon "TEHRAN 2077" text, 3:1). 1200×400 JPEG, 72 KiB; pair 264 KiB. Same filename, config unchanged; previous file backed up as `server-banner.jpg.bak-20261129-084936`. Master `bannerUrl=/api/v1/banners/0b38dfd9…`; served hash matches the local file.
- The launcher's REGION column shows a globe + "IR" instead of Iran's flag: the country comes from the `fa-IR` locale and is correct, but the launcher's flag table (its own code, not the server's) has no image for IR. Can't be changed from the server.

### 2026-11-29: nc_fonts (Persian font)
- The platform's NativeUI fonts (Lato, Rajdhani, Chakra Petch, Roboto Mono, ...) have no Persian letters, so Persian text in chat doesn't show.
- Client resource: loads Vazirmatn v33.003 (Regular, Bold; SIL OFL 1.1, `fonts/OFL.txt`) with `Open77.ui.loadFont(path, "Vazirmatn", true)` as a fallback. Downloaded with the owner's permission from `rastikerdar/vazirmatn` (jsDelivr).
- `open77_validate`: 1 error, `Open77.ui.loadFont is not in the catalogue for op77.208`. A catalogue lag: the `native-ui-documents` guide documents it, `open77_shell` calls it, and the server/client is op77.248. The code checks for the function before calling it.
- Added before `nc_core` (backup `server.jsonc.bak-20261129-082717`), `--check-config` valid, restarted 08:27 UTC: `nc_fonts started`.
- In-game test (09:36 client time): the client log has `Loaded font face 'Vazirmatn' [regular|bold]` and the Persian letters show, but **the word order and letters are reversed (drawn left-to-right)**: `سلام` shows as `مالس`. NativeUI has no bidi/RTL support, and the guides document no `dir`/`direction`. To report to OPEN//77.

### 2026-11-29: nc_chat (our own chat in place of open77_chat)
- At the owner's request: full Persian, a cursor when chat opens, selecting text and Ctrl+C. NativeUI (RmlUi) can't do RTL or selection, so the page is **WebUI** (browser engine): every message containing a Persian letter is fully `rtl`, otherwise `ltr`; Vazirmatn font in `web/fonts`; `setFocus(true, true)`; Ctrl+C → `Open77.clipboard.setText`.
- The `open77_chat` event contract unchanged (`chat:submit`, `chat:addMessage`, `chatMessage` veto, `chat:message`, suggestions, `open77:command:result`, the host's `open77:chat:open` (T key, from `Open77.dll`)). Plus: server rate limit (5 messages / 5 seconds) and invalid UTF-8 rejected.
- Browser preview with a simulated bridge: Persian joined and RTL, English LTR, command list, and selection + Ctrl+C sends `chat:copy` with the right text.
- `open77_validate`: no errors. `resources.load`: `open77_chat` and `nc_chatcopy` removed, `nc_chat` after `nc_fonts` (62 resources; backup `server.jsonc.bak-20261129-085412`). `--check-config` valid, restarted 08:54 UTC: `nc_chat started`. The `resources/system/open77_chat` files untouched. **Not tested in game yet.**
- Going back: put `"open77_chat"` back in `resources.load` instead of `"nc_chat"`.
- Owner in-game test: worked ("great").
- Persian command equivalents: `client/aliases.lua` with 79 aliases (chat, identity and money, pockets, jobs, freeroam, race/PvP, admin). The chat translates `/فارسی` to the original command before `ExecuteCommand` / `open77:command:execute`; the ACL stays on the original command. Engine dev/test commands have no equivalent. `open77_validate`: no errors. Uploaded to the server; **waiting for a restart** (the owner was online).
- The owner didn't want Persian commands: `aliases.lua` was removed; commands stay in English.
- Translating chat messages to Persian, in `nc_chat` at display time (no other resource is changed; system resources aren't allowed anyway): `client/translations.lua` with about 330 patterns in the source's format-string shape (`%s`/`%d` → capture; `{n}` in the Persian text), `terms` (jobs, ranks, items, freeroam locations), `authors` and `helps` (descriptions in the `/` list). Player messages (`type = "player"`) aren't touched. Translated: all of rp_bank/economy/identity/inventory/jobs/admin, freeroam main/race/camera, appearance, wardrobe. Not yet: pvp/arena (mostly admin editor text), rp_config/rp_logs (admin), open77_admin menu. Untranslated text is logged once in the client log as `[nc_chat] untranslated: author | text` (up to 300) so it can be added.
- `open77_validate`: no errors (no Lua runtime on this machine; the engine is only tested in game). Restarted 09:25 UTC: `nc_chat started`. **Not tested in game yet.**
- Command suggestion list (owner's request): opens with the chat, shows all of the player's **allowed** commands; filters by prefix as you type (with or without `/`); after a space it shows only that same command as a parameter hint; click / Tab / Enter (after choosing with the arrows) writes the command into the field. Access: the server builds the per-player list with `Open77.runtime.commands()` + `Open77.acl.isAllowed(p, "command.<name>")` for restricted ones; `rp_admin`'s non-restricted admin commands come from `AdminOnlyCommands` with `command.rpadmin` (new `acl.read` permission). Parameters: `client/params.lua` (113 commands, Persian, generated from the sources' usage text and suggestions; `<required>` `[optional]`), shown left to right in typing order. Browser preview: filtering and click verified. `open77_validate`: no errors. Restarted 10:42 UTC: `nc_chat started`. **Not tested in game yet.**
- Bug (client log 15:17, client time): `nc_chat/client/main.lua: script execution budget exceeded` in `addSuggestion` → `translateLine`. The arrival of about 200 suggestion descriptions, each run through about 330 patterns, ran over the script time budget (the earlier cache + `queueSuggestions` didn't fix it). Fix: descriptions only from the `HELPS` table / exact `TERMS`, no pattern pass. Only `client/main.lua` was uploaded to the server; `open77_validate` didn't respond (the Devkit was unavailable). Restarted at 18:00 UTC with the owner's OK: `nc_chat started` (the only ERR is the known SQL 1062 from open77_transactions). **Not tested in game yet.**
- Third-person camera tilt (owner screenshot): our resources don't touch the camera. The log shows several failed F7 switches at low FPS (`the incoming view did not become ready; restoring first person`), then `third-person momentum on`. This is the OPEN//77 third-person camera.

### 2026-11-29: nc_map2d
- At the owner's request, the map is 2D. The `op77_map3d` files are untouched: the client resource `nc_map2d` calls `exports.op77_map3d:setConfig` on `op77_map3d:ready` with `map.initialPitch = 0`, `map.maxPitch = 0` (tilting locked) and `minimap.tilt = vehicleTilt = 0`. No permissions needed.
- `open77_validate`: no errors. In `resources.load` right after `op77_map3d` (backup `server.jsonc.bak-20261129-092651`), `--check-config` valid, restarted 09:27 UTC: `nc_map2d started`. **Not tested in game yet.**
- Going back to 3D: remove `"nc_map2d"` from `resources.load`.

### 2026-11-29: Back to the game's own map (owner: "the map should look like offline")
- Removed `op77_map3d` and `nc_map2d` from `resources.load` (backup `server.jsonc.bak-20261129-204607`). Per op77_map3d's README, the game's map key/menu, the pause menu's CITY MAP and the HUD minimap come back when it is not running.
- Checked first: nothing depends on op77_map3d. `freeroam/client/map3d.lua` only calls it while it runs. No `nc_` resource uses it.
- `--check-config` valid, restarted 20:46 UTC (1 player was online): 53 resources started, `chunks=498`, freeroam `gamemode ready`, only the known SQL 1062 self-test. **Not tested in game yet.** Devkit MCP was down (500), so this was not checked against the platform docs.
- To undo: put `"op77_map3d"` (and `"nc_map2d"` for 2D) back into `resources.load` right after `open77_zones`. The `nc_map2d` folder stays in the repo.

### 2026-11-29: nc_blips (vanilla map icons, owner: "add the offline blips")
- No source has the offline game's shop and fast-travel coordinates (op77_map3d's data is only buildings and roads), and the docs don't say whether the game shows its own pins in multiplayer. So we pin our own places with the game's own icons (`Open77.blips.create`, client, `ui.vanilla.map`).
- New `nc_blips` (client only): `Places` and `Types` (type -> sprite alias, range) in `client/config.lua`. The 13 businesses from `businesses.json` are in it with placeholder coordinates (0 = skipped) until they get `/coords`. Descriptions in `client/locales/{en,fa}.lua`. `Locale = "en"` until it's confirmed that the vanilla map draws Persian right-to-left.
- `nc_vehicles` 0.2.0: each dealer/garage point also gets a `vehicle` blip (`NcVehClient.Blip`, `enabled` switch), removed with its POI. Manifest: added `ui.vanilla.map`.
- ATMs (rp_bank, `drop_point`) and the job agency (rp_jobs) already have their own pins.
- Devkit's HTTP MCP returned 500, so `open77_validate` ran through the local stdio devkit (`npx -y @open2077/mcp`, build 2.50.0+op77.208): no errors on nc_blips or nc_vehicles. Uploaded (backup `/root/nc_vehicles-client-20261129-212015.tgz`), `nc_blips` added after `nc_vehicles` in `resources.load` (backup `server.jsonc.bak-20261129-212015`), `--check-config` valid, restarted 21:20 UTC (1 player was online): 55 resources started, `nc_blips started`, `nc_vehicles` ready with 1 point. **Not tested in game yet.**

## Where we stopped (2026-11-29)
- Next: test `nc_outfit` in-game (`/creator` → Confirm → after 3s the default outfit should go on); look for the line `[nc_outfit] player N: default outfit applied` in the server log.
- Local changes since commit `8c047c7` (nc_creator_undress, nc_outfit, BUILD.md) are **not committed**.
- Still pending: in-game tests of RP batch 1, installing batch 2, a domain for HTTPS, the owner's IP for SSH, Warden login (the `96ellsan@gmail.com` username was rejected).

### 2026-12-13: Phase 2: offline-style character creator and Persian registration
- Owner: character creation must be like offline (the game's own creator in its separate main-menu scene), the registration form in Persian, last name optional, Gregorian birth date.
- Cause of the in-world creator: `freeroam/server/creator.lua` calls `exports.open77_appearance:setCreationMode("runtime")` at boot (log: `[open77_appearance] character creation: runtime`). The platform default is `vanilla` (native main-menu creator for a player with no saved character).
- Repo: `rp_identity` 1.0.1 patched (see `rp/VENDOR.md`), new `nc_register` 0.1.0 (Persian WebUI form).
- Deploy 13:03-13:06 UTC: `freeroam/server/creator.lua` now calls `setCreationMode("vanilla")` (log `character creation: vanilla`); `open77_creator` stays loaded (freeroam depends on it) and only opens in runtime mode or with `/creator`. Owner's test character (user 8c5a952d, made 09:20 in the runtime creator) deleted: 1 row in `open77_characters`, 1 in `open77_character_bodies`. "ell san" (49a803a0) untouched. Backups `/opt/open77/backups/20261213-phase2/` (old files + `db_character_tables.sql`). That restart ran with the owner online.
- Owner test: the native creator opened; the new character had no clothes.
- 14:03 UTC: `acl.jsonc` gives user 8c5a952d ("E", the owner's current account) role owner with `command.*` + `command.rpadmin` (backup `acl.jsonc.bak-20261213-140254`). No ACL reload command; restarted with 0 players (`ACL loaded (3 principal(s))`).
- 14:06 UTC: installed `rp_identity` 1.0.1 (repo version, replacing an interim in-place Persian patch), `nc_register` 0.1.0 (after `rp_identity` in `resources.load`), `nc_outfit` 0.2.0 (server only, white tee + plain pants on first entry, once per identity via kvp; `Items.TShirt_01_basic_01`, `Items.Pants_01_basic_01`, colour not confirmed, catalogue flags=7 = both bodies). Backups `/opt/open77/backups/20261213-phase2b/`. `--check-config` valid; `open77_validate` not run (no devkit/Node on the server or PC). Restarted with 0 players: all three `started`, no ERR/WRN from them (only the known `open77_transactions` SQL 1062). **Not tested in game yet.**

## Mods and packages
| Package | Size | License | Status |
|---|---|---|---|
| Vazirmatn v33.003 font (in `nc_fonts`) | 2 × 120 KB | SIL OFL 1.1 | loaded, not tested in game |

### 2026-11-29: Businesses and gangs, batch A (nc_orgs core)
- Owner's design (businesses + gangs, F7 invoice) and answers: invoice paid by the buyer from bank or cash of their choice; 15% VAT to a government `city` account, 50/50 split on the subtotal; `rp_jobs` keeps only government jobs; salary from the business account, on duty only.
- Not installing the official `rp_gangs` (7 canon gangs, 3 ranks, job/gang exclusive) or `rp_garage` fleets (no rank gating): they contradict these rules.
- New server-only resource `nc_orgs`: tables `nc_orgs`, `nc_org_members`; 7 business ranks, 6 gang ranks; one business + one gang per player; `/biz`, `/gang` (info, members, hire, fire, promote, demote, duty, balance, deposit, withdraw owner-only, transfer, leave); admin `orgadmin` (ACL `command.orgadmin`); payroll every 10 min on duty from society `org_<id>` to the bank account; money moves through `rp_economy`'s atomic `pay`.
- `rp_jobs` patch: every job except `ncpd`/`trauma` is `reserved` (recorded in `rp/VENDOR.md`).
- `open77_validate`: `nc_orgs` no errors; `rp_jobs` only the known `players.life.read` false positive.
- Deployed with the owner's OK: `nc_orgs` after `nc_core` in `resources.load` (backup `server.jsonc.bak-20261129-103428`, old rp_jobs config `/root/rp_jobs_config.lua.bak-20261129-103428`), `--check-config` valid, restarted 10:34 UTC: `[nc_orgs] آماده است: 0 سازمان`, `rp_jobs started: 16 jobs`. The only `ERR` is the known SQL 1062 boot self-test of open77_transactions, followed by `ready`. **Not tested in game yet.**

### 2026-11-29: Businesses and gangs, batch B (base, boss panel, menu, stash)
- Owner's first test of `/orgadmin setbase test_biz` printed the usage line: the server was still on batch A (batch B written but not deployed).
- `nc_orgs` 0.2.0: server split into `core.lua` / `commands.lua` / `panel.lua` / `main.lua`; new table `nc_org_menu`; `orgadmin setbase <id>` (admin's position) / `clearbase <id>`; base POI with E (`open77_worldui`, English prompt text because NativeUI reverses Persian) shown only to that org's members; Persian WebUI boss panel (summary: rank, salary, duty, balance, deposit, owner-only withdraw, stash; members incl. offline: promote/demote/fire, hire within 5 m; business menu: add/edit/delete, manager+). Every panel action re-checked on the server (membership, 8 m from base, rank, rate limit). Stash = `rp_inventory` stash `org:<id>`, authorizer `stash:org` registered. Vazirmatn copied into `web/fonts` (OFL).
- `open77_validate`: no errors. Uploaded (backup of batch A folder `/root/nc_orgs-batchA-20261129-125227.tgz`), `--check-config` valid, restarted 12:53 UTC with 0 players: `[nc_orgs] آماده است: 1 سازمان`, `stash authorizer registered (stash:org)`. Only ERR: the known SQL 1062 self-test. **Not tested in game yet.**
- Owner test: E showed the cursor but no panel. Cause: Lua sends an empty table as `{}`, so `for…of` over `data.nearby` / `data.menu` threw in `panel.js` before the panel was shown (focus was already taken). Fix: lists normalised with `arr()`, each render part in try/catch, JS errors sent to the client log as `[nc_orgs] panel error`. Checked in a browser preview with `{}` lists. Uploaded while the owner was online; to load it without a server restart: `/refresh` then `/restart nc_orgs`.

### 2026-11-29: Client script budget (nc_chat)
- Client log: every `script execution budget exceeded` came from `nc_chat` (lines 141/160/300). Each `chat:addSuggestion` rebuilt and re-sorted the whole command list and re-ran the ~330 translation patterns, so a burst of suggestions at join blew the per-frame budget.
- Fix: rebuilds are batched (`SuggestionBatchMs = 150`, one rebuild per burst) and line translations are cached (`TranslationCacheMax = 2000`). `open77_validate`: no errors. Uploaded (backup `/root/nc_chat-client-*.tgz`); loads on `/restart nc_chat` or the next server restart. **Not tested in game yet.**
- Biggest platform costs per frame (client log): op77_map3d, freeroam, open77_dash, open77_reflex, open77_cyberware, open77_reticle, open77_interactions. Removing any of them is the owner's call.

### 2026-11-29: Trimming resources.load for RP (owner: "remove what an RP server doesn't need, add back later")
- First attempt also removed `open77_cyberware_lab`, `open77_dash`, `open77_reflex`: the server came up with **zero resources** (`Automatic resource start failed: Resource 'open77_cyberware_lab' was not found`, `chunks=0`) because `freeroam` lists `open77_cyberware_lab` in a multi-line `dependencies { }` block that my grep missed. Restored `server.jsonc.bak-20261129-132912` within ~2 min (0 players online); bad copy kept as `server.jsonc.broken-20261129-133500`.
- Applied: removed `nc_diag`, `open77_tv`, `open77_braindance`, `open77_quickhack`, `open77_watermark`, `nc_hello` (no manifest mentions any of them). Backup `server.jsonc.bak-20261129-133227`, `--check-config` valid, restarted 13:32 UTC: 57 resources started, `chunks=530`, only the known SQL 1062 self-test.
- Kept on purpose: `freeroam` (spawns new characters + creator), `open77_cyberware_lab` / `open77_dash` / `open77_reflex` (freeroam depends on them), `open77_freeroam` (server-only: player saves, kick/ban/makeadmin), `open77_vehicle_siren`, `open77_scenes`, `open77_remote_camera`, `op77_map3d`.
- Note: `open77_cyberware_lab`'s `/cyberlab` lets every player grant themselves cyberware abilities; dropping it needs freeroam's dependency removed (a gamemode edit) — owner's call.
- To add any back: put its name into `resources.load` again.
- Owner approved dropping the cyberlab: **server-side patch** of the platform gamemode `resources/gamemodes/freeroam/open77.lua` (not in this repo): removed the line `"open77_cyberware_lab >=0.1.0",` from its `dependencies { }` (backup `/root/freeroam-open77.lua.bak-20261129-133434`). Then removed `open77_cyberware_lab`, `open77_dash`, `open77_reflex` from `resources.load` (backup `server.jsonc.bak-20261129-133434`). Restarted 13:35 UTC: 54 resources started, `chunks=520`, freeroam `gamemode ready`.
- Effects: no `/cyberlab`, no free double jump / dash for everyone; freeroam menu's "OPEN CYBERLAB" button now runs an unknown command (harmless).
- **Re-apply after every platform update** (an update restores freeroam's manifest, and the server would then start with zero resources because the dependency is missing). Check: `grep cyberware_lab /opt/open77/resources/gamemodes/freeroam/open77.lua` must print nothing.

### 2026-11-29: Vehicles, batch D1 (nc_vehicles: ownership, dealer, public garages)
- Owner's decisions: org garage holds only that org's unique cars, bought by the org owner at the dealer; the buyer chooses the target (self / their business / their gang) and the payer (own bank, own cash, or the org account); owner/manager designs (paint, livery, neon, tint, plate); members spawn by per-car min rank; personal cars in public garages (any); a car not returned goes to impound (pay at the police desk, collect at the police lot). Not installing rp_garage (no org ownership or rank gating).
- New resource `nc_vehicles` 0.1.0: tables `nc_vehicles` (plate PK, record, label, owner_kind player|org, owner_id, min_rank, props JSON, state stored|out|impound|pending, price) and `nc_vehicle_points`. Admin `vehadmin dealer set|spawn`, `garage add|spawn|remove <id>`, `list` (ACL `command.vehadmin`). Persian WebUI dealer (catalog of 15 real `_player` records from open77_data, placeholder prices; target + payer; plate reserved as `pending` before payment, deleted if payment fails; money to society `cardealer`) and public garage (take out to the spawn spot if clear, store an empty owned car within 15 m with `getProperties`). Cars spawned persistent, locked for all, unlocked per player who may use them (re-applied on join and on `nc_orgs:changed`). Removed without parking -> `impound`; at boot every `out` row -> `impound`. Impound release is D3.
- `open77_validate`: no errors. Browser preview of dealer and garage views (incl. `{}` lists): OK. Deployed after `nc_orgs` (backup `server.jsonc.bak-20261129-135229`), restarted 13:52 UTC with 0 players: 55 resources, `[nc_vehicles] آماده است: 0 ماشین، 0 نقطه`. **Not tested in game yet.**

### 2026-11-29: Admin for player doomslayerrrrrrrr
- `acl.jsonc`: new principal `admin_doomslayer` (userId `afb64574-…`, character Jack Redfield) with the `rp_admin` rights only: `command.rpadmin`, `setgrade`, `setmoney`, `setbank`, `warn`, `freeze`, `spectate`, `tickets`. Backup `acl.jsonc.bak-20261129-201423`. `--check-config` valid. Restarted 20:17 UTC with the owner's OK: `ACL loaded ... (2 principal(s))`. Note: `/acl.reload` from in game is not a command (no resource registers it).

### 2026-11-29: /tp <id> admin command
- `rp_admin/server/main.lua` (patch recorded in `VENDOR.md`): restricted command `/tp <playerId>` (ACL `command.tp`) reusing the panel's "Teleport to" (`actTeleport goto`, 1.5 m offset, journaled). Persian usage/messages and help added to `nc_chat` (`params.lua`, `translations.lua`).
- `acl.jsonc`: `command.tp` added to `admin_doomslayer` (owner already has `command.*`). Backups `/root/backups-20261129-202329/`, `acl.jsonc.bak-20261129-202329`.
- Devkit MCP was down (500): `open77_validate` not run. `--check-config` valid; restarted 20:24 UTC: `ACL loaded (2 principal(s))`, `rp_admin` and `nc_chat` started with no errors. **Not tested in game yet.**

### 2026-11-30: Clothing store and personal closet (nc_clothing)
- Owner: "build it; closet per person; anything bought can be worn again in the store for free; no outfit saving for now". `clothing_1` (Chrome Threads) coordinates -1857.89, 80.32, 6.95, yaw 76.99 set in `businesses.json` and the `nc_blips` config.
- New resource `nc_clothing` 0.1.0: table `nc_clothing_owned` (PK subject+record, slot, price, state pending|owned, op_id). Persian WebUI with 7 categories (vanilla catalogue for the body family, names from TweakDB), "my closet" tab, cart and cash/bank payment. Preview via `open77_appearance:setTemporaryOutfit` (not saved); checkout charges only unowned items (`rp_economy:charge` to society `clothing`, pending row before payment, `in_doubt` reconciled via `status` after boot), then `Open77.clothing.set` (saved with the character by open77_equipment/appearance). Placeholder prices per category.
- Finding: `open77_appearance` saves any catalogue item the client equips itself (no ownership hook), and `open77_wardrobe_ui` (F2, `/wardrobe`, loaded) gives every item for free. The store only means something once `open77_wardrobe_ui` is out of `resources.load` (owner's call).
- `open77_validate`: no errors (local stdio devkit; HTTP MCP 500). Browser preview of the panel (category list, owned tag, cart, closet tab, confirm): OK.
- Owner: "Yes, do both". Deployed `nc_clothing` and the `nc_blips` config (backup `/root/nc_blips-config-20261130-070019.tgz`). `server.jsonc` (backup `server.jsonc.bak-20261130-070019`): `open77_wardrobe_ui` removed (only `preview_owner_denied` checks reference it, no manifest depends on it), `nc_clothing` added after `nc_blips`. `--check-config` valid. Restarted 07:00 UTC with 0 players: 55 resources, `[nc_clothing] آماده است: 1 فروشگاه`. Seen in the log but pre-existing: `open77_transactions` SQL 1062 at every boot (32 times since 11-28) and the systemd stop timeout. **Not tested in game yet.**

### 2026-11-30: Clothing store fixes and fitting room (nc_clothing 0.2.0, nc_blips)
- Owner's test report: clothes mix after a purchase, default clothes missing from the closet, two invalid items in the store, no map pin; wants a fitting room (rotate, focus face/body/legs, zoom). Shop moved to -1885.77, 95.8, 7.52, yaw 11.49 (`shared/shops.lua`, `nc_blips`, `businesses.json`).
- From the client log: the purchase was a full-body `Items.Q000_half_Corpo`; the pieces and the outfit slot were mixed. `table.sort` over a whole category exceeded the client script budget (`loadSlot`). The `nc_blips` pin was created 40 s before gameplay-ready and the world load dropped it.
- Fixes: choosing a full-body item empties the other slots in the preview and the saved set, and choosing a piece empties `Outfit` (`OutfitSlot` in config). On a player's first visit per boot the server reads the worn set (`Open77.clothing.requestSnapshot`) before any preview and grants those items free (`INSERT IGNORE`, op_id `worn`); try and checkout wait for it. Items refused by appearance (`invalid_outfit_items`) are hidden in the panel; template/test records filtered on the client (`Hidden`). Sorting moved to the page; catalogue pages of 200, batches of 40. `nc_blips` re-checks every 10 s (first after 5 s) and recreates any pin that no longer exists (`Open77.blips.get`).
- Fitting room: opening the panel freezes the body (`player.freeze`), locks third person (`perspective.policy`) and takes a scripted camera (`camera.script`) orbiting the player, starting in front of the shop yaw (`Fitting.frontOffset`); focus presets full/face/torso/legs, zoom 0.5-1.8, smooth movement; drag outside the panel turns, wheel zooms, buttons in a bar at the bottom left. Closing (panel, Escape, too far, server) gives the camera, body and perspective back.
- `open77_validate`: both no errors. Browser preview: sorting, invalid hiding, camera bar OK. Deployed (backup `/root/nc_clothing_blips-20261130-072249.tgz`), restarted 07:23 UTC with 0 players: 55 resources, `[nc_clothing] آماده است: 1 فروشگاه`. **Not tested in game yet** (camera direction and focus heights may need tuning).

### 2026-11-30: Fitting room on a local mannequin (nc_clothing 0.3.0)
- Owner's test (screenshot): the fitting camera showed a headless body in underwear and clicked items did not appear; still no map pin. Client log: third person never comes up on this client (`the incoming view did not become ready; restoring first person`, also 6 and 4 times in the two earlier sessions) and the scripted camera ended with `proxyDrawn=no`, so the camera was looking at the first-person body (no head, no preview clothes).
- Rebuilt without third person: on open, the body is captured (`Open77.appearance.captureBody`) with the worn set (`Open77.equipment.registry`), the player's own avatar is hidden on their screen only (`setLocalPuppetVisible(false)`), and a local mannequin (`Open77.puppets.createLocal`) stands in the same spot facing the shop yaw; the scripted camera orbits it. Each preview change recreates the mannequin with base + preview slots and swaps when ready; after checkout the server sends `applied` so the base follows. Closing removes it and restores visibility and movement. Permissions: `perspective.policy` removed; `puppets.present`, `player.appearance.read`, `player.cyberware.read`, `players.local.visibility` added. The server temporary outfit stays (validation, and what other players see).
- Map pin: `nc_blips` created the pin and `Open77.blips.get` still reports it, yet it is not on the map. `rp_bank` pins (sprite `drop_point`) were created in the same session; asked the owner whether those show, to tell a sprite problem (`clothes`) from a general one.
- `open77_validate`: no errors. Deployed (backup `/root/nc_clothing-20261130-074642.tgz`), restarted 07:46 UTC with 0 players: 56 resources, `[nc_clothing] آماده است: 1 فروشگاه`. **Not tested in game yet.**
- Owner: ATM pins (`drop_point`) do show, so `clothes` (`ServicePointClothesVariant`) is a sprite that doesn't draw on the full map. `nc_blips` types `clothing` and `barber` switched to `vendor` (backup `/root/nc_blips-config-20261130-074840.lua`), restarted 07:48 UTC with 0 players: 56 resources. **Not checked in game yet.**

### 2026-11-29: Vehicles, batch D2 (org garage, rank gating, design)
- Owner's D1 test (from the server log): bought a Makigai MaiMai for `test_biz`, paid in cash, plate `TH-4KP5`, state `stored`. Dealer point set (its spawn is unused: bought cars go straight to their garage).
- `nc_vehicles` 0.2.0: point kind `orggarage` (`vehadmin orggarage set|spawn|remove <orgId>`, id `org_<orgId>`), shown only to that org's members (pushed again on `nc_orgs:changed`). Org garage panel: members see cars whose min rank they meet and take them out; park any org car they may use within 15 m. Designers (`DesignRank`: business 5 = manager+, gang 4 = uncle+) also see all cars, rename them, set the min rank (not above their own; locks re-applied) and design a car that is out next to the garage: paint (setPaint), livery (setPaintProfile, after paint), neon (setNeon), window tint 0-3 (setWindowTint), plate text (setPlate); applied live on the car, then `getProperties` saved; refused parts are reported by name. New permission `world.vehicles.appearance`. `nc_orgs` gained export `rankLabels(kind)`.
- Devkit MCP over HTTP was down; natives checked with the local `npx @open2077/mcp` (stdio). Tint and plate text show only where the client's content pack covers the model (noted in the panel).
- `open77_validate`: both no errors. Browser preview of the org list, design view and back: OK. Deployed (backups `/root/nc_vehicles-d1-20261129-202448.tgz`, `/root/nc_orgs-main.lua.bak-20261129-202448`), restarted 20:25 UTC with 0 players: 55 resources, `[nc_vehicles] آماده است: 1 ماشین، 1 نقطه`. **Not tested in game yet.**

### 2026-11-30: Camera stuck after ALT (nc_altguard)
- Owner report: the camera stops following the mouse after using ALT. The client logs show `[nativeui] instance N (open77_contextmenu) lost input focus (game deactivated; restored when it is in front again)` many times (ALT+Tab while ALT holds the ALT+click menu). Per the NativeUI guide, a `suspended` focus comes back by itself when the game is in front again, so the closed, hidden menu can keep the mouse lease.
- New resource `nc_altguard` 0.1.0 (client only, `input.actions`, depends on `open77_contextmenu`, which is not edited): when the game window returns to the front and the menu key is not held, it calls the menu's public `close` export at 250 ms, 1 s and 2.5 s. `/camfix` does it by hand. `DisableAltMenu = true` in `client/config.lua` turns the ALT menu off (`setTargetingEnabled(false)`); its actions still exist as commands.
- `open77_validate`: no errors (local stdio devkit, build 2.50.0+op77.208). Deployed with the owner's OK: `nc_altguard` added after `nc_opendoors` in `resources.load` (backup `server.jsonc.bak-20261130-072722`), `--check-config` valid, restarted 07:28 UTC with 0 players: `nc_altguard started`. Only the known SQL 1062 boot self-test. **Not tested in game yet.** To undo: remove `"nc_altguard"` from `resources.load`.

### 2026-12-13: Park with E on the org spawn spot (nc_vehicles 0.3.0) and business map pins (nc_orgs 0.3.0)
- Owner request: park a business/gang car with E exactly where org cars spawn; every business whose base is built gets a map icon (default icon for now).
- `nc_vehicles` 0.3.0: each org garage with a spawn spot gets a second POI `park_org_<id>` (kind `park`, "Park vehicle", radius 3 m, prompt 6 m) on the spawn spot, members only; moving the spawn (`vehadmin orggarage spawn`) now re-pushes points. E sends `nc_vehicles:park`; the server checks membership, the car's min rank, player and car within `Reach.park` (6 m) of the spawn spot and rate limit `park`; picks the car the player sits in, else the nearest org car there; ejects occupants (`forcePlayerOutOfVehicle`), waits until empty plus `Park.settleMs`, then stores with props like the panel. New locale `park_none`. README added.
- `nc_orgs` 0.3.0: server sends `nc_orgs:mapPins` (all orgs with a base whose kind is in `MapPinKinds`, business only by default) to every player on load, and to all on setbase/clearbase/delete; the client keeps one `Open77.blips` pin per base (sprite `MapPin.sprite`, default `default`, title = org label) and recreates pins the world load clears. Permission `ui.vanilla.map` added.
- `open77_validate` (local stdio devkit 0.1.2, embedded index 2.31.13+op77.75, older than the server): no errors in the new code; the only errors are pre-existing ones from the old index (`local.events`, the D2 appearance natives).
- `nc_blips` 0.1.1: landmark pins (not businesses) for Embers (bar), Afterlife (bar) and Guitar room (new type `music`, sprite `bar`: the game has no music sprite), coordinates from the owner. `open77_validate`: no errors.
- Deployed with the owner's OK: all three uploaded (backups `/opt/open77/backups/20261213-garage/`), `--check-config` valid, live with the doors/elevators restart at 22:10 UTC: `nc_blips started`, `[nc_orgs] آماده است: 1 سازمان`, `[nc_vehicles] آماده است: 3 ماشین، 3 نقطه`, no ERR from them, `ui.vanilla.map` accepted. **Not tested in game yet.**
