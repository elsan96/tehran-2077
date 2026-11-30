# nc_creator_undress

While the character creator (`open77_creator`) is open, the character's clothing is removed so the hat and clothes don't block customization. When the creator closes, the same clothes come back.

- Install: add `"nc_creator_undress"` to `resources.load` after `open77_creator`, then restart.
- Settings: `client/config.lua`. Slots, `ClearUnderwear` (fully naked or not), the re-undress delays after a body switch, `RestoreClothes`.
- Client only. Permissions: `player.equipment.read` and `player.equipment.edit` (the local player's worn set only).
- How it works: on `open77_creator:visibility(true)` it saves `Open77.equipment.registry()` and empties the slots with `Open77.equipment.apply`. After each `open77:body:changed` (switched/redressed) it empties them again. On `visibility(false)` it restores the saved worn set.
- Limit: if the player leaves the game while the creator is open, the clothes may not come back. Fix it with `/wardrobe`.
