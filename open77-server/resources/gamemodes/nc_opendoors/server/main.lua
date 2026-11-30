-- nc_opendoors: هر دری که open77_doors پیدا می‌کند را می‌گیرد و باز نگه می‌دارد.
-- درِ آسانسور، درِ ریسورس دیگر، ExcludeIds و ExcludeZones دست نمی‌خورند.
local C = NcOpenDoorsConfig
local SELF = GetCurrentResourceName()

local function t(key, ...)
    local pack = NcOpenDoorsLocales[C.Locale] or {}
    local text = pack[key] or (NcOpenDoorsLocales[C.FallbackLocale] or {})[key] or key
    if select("#", ...) > 0 then return string.format(text, ...) end
    return text
end

-- صدا زدن امن export درها
local function doors(name, ...)
    local args = table.pack(...)
    local ok, a, b = pcall(function() return exports.open77_doors[name](exports.open77_doors, table.unpack(args, 1, args.n)) end)
    if not ok then return nil, tostring(a) end
    return a, b
end

local mine, count = {}, 0         -- key -> { id, bucket, position, nearAt }
local stats = { released = 0, refused = 0 }
local capWarned = false

local function key(id, bucket) return tostring(bucket) .. ":" .. id end

local function excluded(d)
    if d.lift then return true end
    if C.Buckets and not C.Buckets[d.bucket] then return true end
    if C.ExcludeIds[d.id] then return true end
    local p = d.position
    for _, z in ipairs(C.ExcludeZones) do
        if (z.bucket or 0) == d.bucket then
            local dx, dy, dz = p.x - z.x, p.y - z.y, p.z - z.z
            if dx * dx + dy * dy + dz * dz <= z.radius * z.radius then return true end
        end
    end
    return false
end

local OPEN_PATCH = { locked = false, sealed = false, automatic = false, autoClose = false, open = true }

local function openDoor(id, bucket)
    local ok, why = doors("configure", id, bucket, OPEN_PATCH)
    if not ok then print(t("configure_failed", id, tostring(why))) end
    return ok
end

-- گرفتن یک در (فقط درِ بدون مالک)
local function claim(d)
    if d.owner ~= nil and d.owner ~= SELF then return end
    local k = key(d.id, d.bucket)
    if mine[k] then
        if not d.open and C.ReopenWhenClosed then openDoor(d.id, d.bucket) end
        return
    end
    if excluded(d) then return end
    if count >= C.MaxDoors then
        if not capWarned then capWarned = true; print(t("cap_reached", C.MaxDoors)) end
        return
    end
    local r, why = doors("register", { id = d.id, bucket = d.bucket, position = d.position })
    if not r then
        stats.refused = stats.refused + 1
        if why ~= "owned_by_other_resource" then print(t("claim_failed", d.id, tostring(why))) end
        return
    end
    mine[k] = { id = d.id, bucket = d.bucket, position = d.position, nearAt = Open77.time.monotonic() }
    count = count + 1
    openDoor(d.id, d.bucket)
end

local function forget(d)
    local k = key(d.id, d.bucket)
    if mine[k] then mine[k] = nil; count = count - 1; capWarned = false end
end

-- اسکن کامل همه‌ی درهای ثبت‌شده
local function scan()
    local offset = 0
    while offset do
        local page = doors("list", nil, offset, 16)
        if type(page) ~= "table" then return end
        for _, d in ipairs(page.doors) do claim(d) end
        offset = page.nextOffset
        Wait(0)
    end
end

-- آزاد کردن درهایی که مدتی هیچ بازیکنی نزدیکشان نبوده
local function release()
    local now = Open77.time.monotonic()
    local players = {}
    for _, pid in ipairs(GetPlayers()) do
        local ok, p = pcall(Open77.players.position, tonumber(pid))
        if ok and type(p) == "table" and p.x then players[#players + 1] = p end
    end
    local r2 = C.ReleaseRadius * C.ReleaseRadius
    for k, m in pairs(mine) do
        for _, p in ipairs(players) do
            local dx, dy, dz = p.x - m.position.x, p.y - m.position.y, p.z - m.position.z
            if (p.bucket or 0) == m.bucket and dx * dx + dy * dy + dz * dz <= r2 then m.nearAt = now; break end
        end
        if now - m.nearAt > C.ReleaseAfterSec then
            if doors("remove", m.id, m.bucket) then stats.released = stats.released + 1 end
            mine[k] = nil; count = count - 1; capWarned = false
        end
    end
end

if not C.Enabled then
    print(t("disabled"))
    return
end

CreateThread(function()
    -- مکان‌نمای تاریخچه را قبل از اسکن بگیر تا چیزی جا نماند
    local head = doors("changes", 0)
    local cursor = type(head) == "table" and head.cursor or 0
    scan()
    print(t("started", count))

    local releaseAt = Open77.time.monotonic() + C.ReleaseCheckSec
    local statusAt = Open77.time.monotonic() + C.StatusLogSec
    while true do
        for _ = 1, C.MaxPagesPerPoll do
            local res = doors("changes", cursor)
            if type(res) ~= "table" then break end
            if res.reset then
                print(t("rescan"))
                cursor = res.cursor
                scan()
                break
            end
            for _, e in ipairs(res.events) do
                if e.kind == "changed" and type(e.door) == "table" then claim(e.door)
                elseif e.kind == "removed" and type(e.door) == "table" then forget(e.door) end
            end
            cursor = res.cursor
            if #res.events < 8 then break end
        end

        local now = Open77.time.monotonic()
        if now >= releaseAt then releaseAt = now + C.ReleaseCheckSec; release() end
        if C.StatusLogSec > 0 and now >= statusAt then
            statusAt = now + C.StatusLogSec
            print(t("status", count, stats.released, stats.refused))
        end
        Wait(C.PollMs)
    end
end)
