-- nc_outfit: puts the default outfit on empty clothing slots after character creation.
-- The server decides; the change goes through open77_equipment's relay (Open77.clothing.set).
resource "nc_outfit"
version "0.1.0"
auto_start true

-- network.events: client->server request, plus Open77.clothing.* (relay)
permissions { "network.events" }

dependency "open77_creator"

server_script "server/config.lua"
server_script "server/main.lua"
client_script "client/main.lua"
