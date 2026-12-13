-- nc_outfit: اولین ورود هر کاراکتر، تی‌شرت و شلوار ساده روی اسلات‌های خالی (فقط سرور).
-- The change goes through open77_equipment's relay (Open77.clothing.set).
resource "nc_outfit"
version "0.2.1"
auto_start true

-- network.events: Open77.clothing.* (relay to the client)
permissions { "network.events" }

dependency "open77_appearance >=0.2.0"

server_script "server/config.lua"
server_script "server/main.lua"
