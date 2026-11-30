-- nc_map2d: بعد از آماده شدن op77_map3d، زاویه‌ی دوربین نقشه و مینی‌مپ را صفر می‌کند.
local MAP = NcMap2dConfig.mapResource

local function running()
    local ok, state = pcall(GetResourceState, MAP)
    return ok and state == "running"
end

local function apply()
    if not running() then return end
    local ok, err = pcall(function()
        exports[MAP]:setConfig(NcMap2dConfig.page)
    end)
    if not ok then print("[nc_map2d] setConfig failed: " .. tostring(err)) end
end

-- با هر بار بالا آمدن صفحه‌ی نقشه (و ری‌استارت op77_map3d) دوباره اعمال شود
AddEventHandler("op77_map3d:ready", apply)
AddEventHandler("onClientResourceStart", function(name)
    if name == GetCurrentResourceName() then apply() end
end)
