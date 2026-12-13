# BUILD: TEHRAN 2077

| Item | Value | Date |
|---|---|---|
| Server build (`package-manifest.json`) | `2.51.0+op77.276` (linux-x64) | 2026-12-13 |
| Required client build | `2.51.0+op77.275` | 2026-12-13 |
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

### 2026-12-13: Server update to op77.276
- Symptom: client (launcher runtime 0.0.1, protocol 1.52) stopped at "Loading Night City" with `pristine_load_failed`. The server logs showed no error; the client closed the connection about 3s after the character restore.
- Real cause (found after the update): Phantom Liberty isn't installed on the owner's PC (no `archive\pc\ep1`). The template save `NCMP-Template-M` needs `EP1`, so the game drops back to the main menu (`shell remounted with a load still in flight`). The server side was fine the whole time.
- The server update was still needed because it was behind the client (the README says a newer client can't join an older server).
- Update: official linux-x64 archive from open2077.net/host (released Dec 10), SHA-256 verified. Stop, then rsync without `--delete`.
- Backups: `/opt/open77-backup-20261213-095345.tar.gz` (all files) and `/opt/open77-db-20261213-095345.sql`. Old .NET runtime files were moved to `/opt/open77-oldruntime-20261213-095345/`.
- Kept untouched: server.jsonc, acl.jsonc, tunables.json, `.open77/`, banner and icon, all custom resources, and our `resources/gamemodes/freeroam/open77.lua` (without the `open77_cyberware_lab` dependency).
- New system resources `open77_preflight` and `open77_ragdoll` are not in `resources.load`.
- After start: 57/58 resources started (`open77_scenes` didn't start, same as before). The only ERR is the known open77_transactions 1062 self-test. Registered with the master.
- Rollback: stop, restore `/opt/open77` from the tar, start.
- TODO: run `open77_build` and `open77_changes` against the new build.

## Mods and packages
| Package | Size | License | Status |
|---|---|---|---|
| (none) | | | |
