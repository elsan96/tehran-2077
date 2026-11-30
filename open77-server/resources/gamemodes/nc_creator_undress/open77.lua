-- nc_creator_undress: the character is undressed while the character creator is open
-- so clothes and a hat don't block the choices. Clothes come back when it closes.
resource "nc_creator_undress"
version "0.1.0"
auto_start true

-- client only: reading and changing the local player's worn set
permissions { "player.equipment.read", "player.equipment.edit" }

dependency "open77_creator"

client_script "client/config.lua"
client_script "client/main.lua"
