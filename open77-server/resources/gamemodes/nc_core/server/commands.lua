-- دستورهای ادمین. هر دو restricted هستند: بازیکن باید در ACL حق
-- command.coords / command.addbiz را داشته باشد (کنسول همیشه مجاز است).

local function round(value)
    local factor = 10 ^ NcConfig.CoordDecimals
    return math.floor(value * factor + 0.5) / factor
end

-- هدف دستور: خود بازیکن، یا از کنسول شناسه‌ی داده‌شده
local function resolveTarget(source, idArg, commandName)
    if source ~= 0 then return source end
    local id = tonumber(idArg)
    if not id or id < 1 or id % 1 ~= 0 then
        print(NcT("console_needs_id", commandName))
        return nil
    end
    return id
end

-- موقعیت تازه‌ی بازیکن از سرور (هرگز از کلاینت)
local function readTransform(playerId)
    local read = Open77.players.get(playerId)
    if not read then return nil, "player_not_found" end
    if not read.position or (read.ageMs or math.huge) > NcConfig.MaxPositionAgeMs then
        return nil, "position_unavailable"
    end
    return {
        x = round(read.position.x),
        y = round(read.position.y),
        z = round(read.position.z),
        yaw = round(read.heading or read.yaw or 0),
    }
end

local function checkRate(source, action)
    if source == 0 then return true end
    local rule = NcConfig.RateLimits[action]
    if NcRateLimit("nc_core", source, action, rule.max, rule.window) then return true end
    NcNotify(source, NcT("rate_limited"))
    return false
end

-- /coords  (کنسول: coords <playerId>)
RegisterCommand("coords", function(source, args)
    if not checkRate(source, "coords") then return end
    local target = resolveTarget(source, args[1], "coords")
    if not target then return end

    local t, reason = readTransform(target)
    if not t then
        NcNotify(source, NcT(reason))
        return
    end
    local line = NcT("coords_result", t.x, t.y, t.z, t.yaw)
    local snippet = json.encode({ x = t.x, y = t.y, z = t.z, yaw = t.yaw })
    NcNotify(source, line)
    if source ~= 0 then NcNotify(source, snippet) end
    print(("[coords] %s (%d): %s"):format(Open77.players.name(target) or "?", target, snippet))
end, true)

local function isAllowedType(value)
    for _, t in ipairs(NcConfig.AddBiz.Types) do
        if t == value then return true end
    end
    return false
end

-- /addbiz <type> "<label>" [district]  (کنسول: addbiz <playerId> <type> <label> [district])
RegisterCommand("addbiz", function(source, args)
    if not checkRate(source, "addbiz") then return end
    local offset = source == 0 and 1 or 0
    local target = resolveTarget(source, args[1], "addbiz")
    if not target then return end

    local bizType, label = args[1 + offset], args[2 + offset]
    local district = args[3 + offset] or NcConfig.AddBiz.DefaultDistrict
    if not bizType or not label then
        NcNotify(source, NcT("addbiz_usage"))
        return
    end
    bizType = bizType:lower()
    if not isAllowedType(bizType) then
        NcNotify(source, NcT("addbiz_bad_type", table.concat(NcConfig.AddBiz.Types, ", ")))
        return
    end
    local labelLength = utf8.len(label) or #label
    if labelLength < 1 or labelLength > NcConfig.AddBiz.MaxLabelLength then
        NcNotify(source, NcT("addbiz_bad_label", NcConfig.AddBiz.MaxLabelLength))
        return
    end
    if (utf8.len(district) or #district) > NcConfig.AddBiz.MaxDistrictLength then
        NcNotify(source, NcT("addbiz_bad_district", NcConfig.AddBiz.MaxDistrictLength))
        return
    end

    local t, reason = readTransform(target)
    if not t then
        NcNotify(source, NcT(reason))
        return
    end

    -- همان شکل ورودی‌های businesses.json
    local entry = {
        id = ("%s_%d"):format(bizType, math.floor(Open77.time.unix())),
        type = bizType,
        label = label,
        district = district,
        coords = t,
        ownable = false,
        price = 0,
    }
    local line = json.encode(entry)
    print("[addbiz] " .. line)

    local ok, err = Open77.io.append(NcConfig.AddBiz.File, line .. "\n")
    if ok then
        NcNotify(source, NcT("addbiz_saved", entry.label, entry.id))
    else
        NcNotify(source, NcT("addbiz_write_failed", tostring(err)))
    end
    NcLog("nc_core", "admin:addbiz", source ~= 0 and source or nil, nil, entry)
end, true)
