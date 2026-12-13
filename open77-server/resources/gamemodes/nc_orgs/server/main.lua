-- nc_orgs: راه‌اندازی، چرخه‌ی بازیکن، حقوق و exportها
local O = NcOrgs
local C = NcOrgsConfig
local S = NcOrgsStore
local T = NcOrgsT

---------------------------------------------------------------------------
-- بارگذاری
---------------------------------------------------------------------------

local function loadPlayer(playerId)
    local subject = O.subjectOf(playerId)
    if not subject then
        print(("[nc_orgs] player %d has no durable subject; not loaded"):format(playerId))
        return
    end
    local rows, err = S.loadMember(subject)
    if not rows then
        print(("[nc_orgs] load player %d failed: %s"):format(playerId, err))
        return
    end
    local p = { subject = subject, name = O.rpName(playerId) }
    for _, row in ipairs(rows) do
        if O.orgs[row.org_id] and O.kind(row.kind) then
            p[row.kind] = { org = row.org_id, rank = math.tointeger(row.rank) or 0 }
        end
    end
    O.players[playerId] = p
    if p.business or p.gang then S.setName(subject, p.name) end
    O.pushBases(playerId)
    O.pushMapPins(playerId)
    print(("[nc_orgs] player %d loaded business=%s gang=%s"):format(playerId,
        p.business and p.business.org or "-", p.gang and p.gang.org or "-"))
end

local function boot()
    local ok, err = S.createSchema()
    if not ok then return Open77.log.error("[nc_orgs] schema failed: " .. tostring(err)) end
    local rows, loadErr = S.loadOrgs()
    if not rows then return Open77.log.error("[nc_orgs] loading orgs failed: " .. tostring(loadErr)) end
    local count = 0
    for _, row in ipairs(rows) do
        if O.kind(row.kind) then
            local base = nil
            if type(row.base_x) == "number" and type(row.base_y) == "number" and type(row.base_z) == "number" then
                base = { x = row.base_x, y = row.base_y, z = row.base_z }
            end
            O.orgs[row.id] = { id = row.id, kind = row.kind, label = row.label, owner = row.owner,
                base = base, createdAt = math.tointeger(row.created_at) or 0 }
            O.menus[row.id] = {}
            count = count + 1
        end
    end
    local menuRows, menuErr = S.loadMenus()
    if not menuRows then return Open77.log.error("[nc_orgs] loading menus failed: " .. tostring(menuErr)) end
    for _, row in ipairs(menuRows) do
        local list = O.menus[row.org_id]
        if list then
            list[#list + 1] = { id = math.tointeger(row.id), label = row.label, price = math.tointeger(row.price) or 0 }
        end
    end
    O.storeReady = true
    print(T("started", count))
    O.registerStashAuthorizer()
    for _, playerId in ipairs(Open77.players.all()) do loadPlayer(playerId) end
end

AddEventHandler("onResourceStart", function(name)
    if name == "rp_inventory" and O.storeReady then
        -- authorizer با ری‌استارت rp_inventory پاک می‌شود
        CreateThread(O.registerStashAuthorizer)
        return
    end
    if name ~= GetCurrentResourceName() then return end
    O.bootTag = tostring(math.floor((tonumber(Open77.time.unix()) or 0) * 1000))
    local registered, reason = Open77.database.ready(function() CreateThread(boot) end)
    if not registered then Open77.log.error("[nc_orgs] database unavailable: " .. tostring(reason)) end
end)

AddEventHandler("onPlayerReady", function(playerId)
    local id = O.toPlayerId(playerId)
    if not id or not O.storeReady then return end
    CreateThread(function() loadPlayer(id) end)
end)

AddEventHandler("onPlayerDisconnected", function(playerId)
    local id = O.toPlayerId(playerId)
    if not id then return end
    O.setDuty(id, false, "disconnected")
    O.players[id] = nil
    O.panels[id] = nil
end)

-- شغل دولتی و بیزینس با هم نمی‌شود
AddEventHandler("rp_jobs:changed", function(playerId, jobName)
    local id = O.toPlayerId(playerId)
    if not id or not jobName or not C.DropBusinessOnGovJob then return end
    local m = O.membership(id, "business")
    if not m then return end
    local p = O.players[id]
    CreateThread(function()
        if not S.removeMember(p.subject, "business") then return end
        local label = O.orgs[m.org] and O.orgs[m.org].label or m.org
        O.applyMembership(id, "business", nil, nil)
        NcOrgsTell(id, T("dropped_for_gov", label))
        O.log("org_drop_gov", id, nil, { org = m.org, job = jobName })
    end)
end)

---------------------------------------------------------------------------
-- حقوق: فقط اعضای on duty بیزینس، از حساب همان بیزینس
---------------------------------------------------------------------------

local function payroll()
    for playerId in pairs(O.duty) do
        local p = O.players[playerId]
        local m = p and p.business
        local org = m and O.orgs[m.org]
        if org then
            local salary = O.salaryFor(m.org, "business", m.rank)
            if salary > 0 then
                local receipt, why = O.economy("pay", {
                    opId = O.nextOpId("sal", p.subject),
                    from = { society = O.societyOf(m.org) },
                    to = { player = playerId, wallet = C.Payroll.wallet },
                    amount = salary,
                    reason = "nc_orgs:salary:" .. m.org,
                })
                if receipt then
                    NcOrgsTell(playerId, T("salary_paid", NcOrgsMoney(salary), org.label))
                    print(("[nc_orgs] payroll player %d %s rank=%d +%d"):format(playerId, m.org, m.rank, salary))
                elseif why == "insufficient_funds" then
                    NcOrgsTell(playerId, T("salary_dry", org.label))
                else
                    print(("[nc_orgs] payroll player %d failed: %s"):format(playerId, tostring(why)))
                end
            end
        end
    end
end

CreateThread(function()
    local interval = math.max(1, tonumber(C.Payroll.intervalMinutes) or 10) * 60 * 1000
    while true do
        Wait(interval)
        if O.storeReady then payroll() end
    end
end)

---------------------------------------------------------------------------
-- exports برای ریسورس‌های دیگر (nc_invoice، گاراژ)
---------------------------------------------------------------------------

-- { id, kind, label, rank, rankLabel, isOwner, society } | nil
exports("getOrg", function(playerId, kind)
    local id = O.toPlayerId(playerId)
    if not id or type(kind) ~= "string" or not O.kind(kind) then return nil end
    local m = O.membership(id, kind)
    local org = m and O.orgs[m.org]
    if not org then return nil end
    return {
        id = org.id, kind = kind, label = org.label, rank = m.rank,
        rankLabel = O.rankLabel(kind, m.rank),
        isOwner = m.rank >= O.kind(kind).ownerRank,
        society = O.societyOf(org.id),
    }
end)

exports("onDuty", function(playerId)
    local id = O.toPlayerId(playerId)
    return id ~= nil and O.duty[id] == true
end)

-- { id, kind, label, society, ownerRank, hasBase } | nil
exports("orgInfo", function(orgId)
    local org = type(orgId) == "string" and O.orgs[orgId]
    if not org then return nil end
    return { id = org.id, kind = org.kind, label = org.label, society = O.societyOf(org.id),
        ownerRank = O.kind(org.kind).ownerRank, hasBase = org.base ~= nil }
end)

-- آیا بازیکن عضو این سازمان با حداقل این رتبه است؟
exports("hasRank", function(playerId, orgId, minRank)
    local id = O.toPlayerId(playerId)
    local org = id and type(orgId) == "string" and O.orgs[orgId]
    if not org then return false end
    local m = O.membership(id, org.kind)
    return m ~= nil and m.org == orgId and m.rank >= (tonumber(minRank) or 0)
end)

-- اسم رتبه‌های یک نوع سازمان، از پایین به بالا: { { rank = 0, label = "..." }, ... }
exports("rankLabels", function(kind)
    local kc = type(kind) == "string" and O.kind(kind)
    if not kc then return {} end
    local list = {}
    for r = 0, kc.ownerRank do list[#list + 1] = { rank = r, label = O.rankLabel(kind, r) } end
    return list
end)

-- منوی بیزینس (کپی): { { id, label, price }, ... }
exports("menuOf", function(orgId)
    local list = type(orgId) == "string" and O.menus[orgId]
    if not list then return {} end
    local copy = {}
    for i, item in ipairs(list) do copy[i] = { id = item.id, label = item.label, price = item.price } end
    return copy
end)
