-- پنل بیس (WebUI) و نقطه‌های بیس روی کلاینت. کلاینت فقط نمایش می‌دهد؛ هر کار اینجا دوباره چک می‌شود.
local O = NcOrgs
local C = NcOrgsConfig
local S = NcOrgsStore
local T = NcOrgsT

O.panels = {}   -- [playerId] = { org, keys = { [n] = subject } }

local MAX_MEMBERS_SHOWN = 100

---------------------------------------------------------------------------
-- بیس‌ها روی کلاینت: فقط بیس سازمان‌های خود بازیکن
---------------------------------------------------------------------------

function O.pushBases(playerId)
    local p = O.players[playerId]
    if not p then return end
    local list = {}
    for kind in pairs(C.Kinds) do
        local m = p[kind]
        local org = m and O.orgs[m.org]
        if org and org.base then
            list[#list + 1] = { org = org.id, kind = kind, x = org.base.x, y = org.base.y, z = org.base.z }
        end
    end
    TriggerClientEvent("nc_orgs:bases", playerId, list)
end

-- آیکون نقشه: بیس همه‌ی سازمان‌ها برای همه‌ی بازیکن‌ها (کلاینت بر اساس config فیلتر می‌کند)
function O.mapPins()
    local list = {}
    for id, org in pairs(O.orgs) do
        if org.base and C.MapPinKinds[org.kind] then
            list[#list + 1] = { org = id, kind = org.kind, label = org.label, x = org.base.x, y = org.base.y, z = org.base.z }
        end
    end
    return list
end

function O.pushMapPins(target)
    local list = O.mapPins()
    if target == -1 then
        for _, pid in ipairs(Open77.players.all()) do TriggerClientEvent("nc_orgs:mapPins", pid, list) end
    else
        TriggerClientEvent("nc_orgs:mapPins", target, list)
    end
end

function O.pushBasesForOrg(orgId)
    O.pushMapPins(-1)
    for pid, p in pairs(O.players) do
        for kind in pairs(C.Kinds) do
            if p[kind] and p[kind].org == orgId then O.pushBases(pid) break end
        end
    end
end

RegisterNetEvent("nc_orgs:clientReady", function()
    local pid = O.toPlayerId(source)
    if pid and O.players[pid] then O.pushBases(pid) end
    if pid and O.storeReady then O.pushMapPins(pid) end
end)

---------------------------------------------------------------------------
-- داده‌ی پنل
---------------------------------------------------------------------------

local function uiStrings()
    local ui = {}
    for key, _ in pairs(NcOrgsLocales[C.FallbackLocale] or {}) do
        if key:sub(1, 3) == "ui_" then ui[key:sub(4)] = T(key) end
    end
    return ui
end

local function snapshot(playerId, orgId)
    local org = O.orgs[orgId]
    local kind = org.kind
    local kc = O.kind(kind)
    local m = O.membership(playerId, kind)
    local sess = { org = orgId, keys = {} }

    local data = {
        org = { id = org.id, label = org.label, kind = kind, kindLabel = O.kindLabel(kind), isJob = kc.isJob == true },
        me = {
            rank = m.rank, rankLabel = O.rankLabel(kind, m.rank),
            isOwner = m.rank >= kc.ownerRank,
            onDuty = O.duty[playerId] == true,
            salary = kc.isJob and NcOrgsMoney(O.salaryFor(orgId, kind, m.rank)) or nil,
            payMinutes = C.Payroll.intervalMinutes,
        },
        perms = {
            hire = O.can(kind, m, "hire"), fire = O.can(kind, m, "fire"),
            promote = O.can(kind, m, "promote"), members = O.can(kind, m, "members"),
            balance = O.can(kind, m, "balance"), menu = kc.isJob and O.can(kind, m, "menu") or false,
            stash = O.can(kind, m, "stash"), withdraw = m.rank >= kc.ownerRank,
        },
        ui = uiStrings(),
    }

    if data.perms.balance then
        local balance = O.balance(orgId)
        data.balance = balance and NcOrgsMoney(balance) or T("ui_unknown")
    end

    if data.perms.members then
        local rows = S.listMembers(orgId) or {}
        local list = {}
        for i, row in ipairs(rows) do
            if i > MAX_MEMBERS_SHOWN then break end
            local rank = math.tointeger(row.rank) or 0
            local online = O.onlineBySubject(row.identifier)
            sess.keys[i] = row.identifier
            list[#list + 1] = {
                key = i, name = row.name ~= "" and row.name or "?",
                rank = rank, rankLabel = O.rankLabel(kind, rank),
                online = online ~= nil, onDuty = online ~= nil and O.duty[online] == true,
                self = row.identifier == O.players[playerId].subject,
                below = rank < m.rank,
            }
        end
        data.members = list
        data.memberCount = #rows
    end

    if data.perms.hire then
        local near = {}
        for _, e in ipairs(Open77.players.nearby(playerId, C.HireDistance) or {}) do
            local p = O.players[e.playerId]
            if p and not p[kind] then
                near[#near + 1] = { id = e.playerId, name = p.name, distance = math.floor((e.distance or 0) * 10) / 10 }
            end
        end
        data.nearby = near
    end

    if kc.isJob then
        local items = {}
        for _, item in ipairs(O.menus[orgId] or {}) do
            items[#items + 1] = { id = item.id, label = item.label, price = item.price, priceText = NcOrgsMoney(item.price) }
        end
        data.menu = items
        data.menuLimits = { maxItems = C.Menu.maxItems, labelMax = C.Menu.labelMaxLength, maxPrice = C.Menu.maxPrice }
    end

    O.panels[playerId] = sess
    return data
end

local function sendPanel(playerId, orgId, toast, ok)
    local data = snapshot(playerId, orgId)
    data.toast = toast
    data.toastOk = ok
    TriggerClientEvent("nc_orgs:panel", playerId, data)
end

local function closePanel(playerId, text)
    O.panels[playerId] = nil
    TriggerClientEvent("nc_orgs:panelClose", playerId)
    if text then NcOrgsTell(playerId, text) end
end

-- عضو همین سازمان و نزدیک بیس؟
local function checkAccess(playerId, orgId, reach)
    local org = type(orgId) == "string" and O.orgs[orgId]
    if not org then return nil end
    local m = O.membership(playerId, org.kind)
    if not m or m.org ~= orgId then return nil end
    local metres = O.distanceToBase(playerId, orgId)
    if not metres or metres > reach then return nil, T("base_too_far") end
    return m, org
end

RegisterNetEvent("nc_orgs:openBase", function(orgId)
    local pid = O.toPlayerId(source)
    if not pid or not O.players[pid] or not O.storeReady then return end
    CreateThread(function()
        if not O.allowed(pid, "panel") then return NcOrgsTell(pid, T("rate_limited")) end
        local m, why = checkAccess(pid, orgId, C.Base.openReach)
        if not m then
            if why then NcOrgsTell(pid, why) end
            return
        end
        sendPanel(pid, orgId)
    end)
end)

RegisterNetEvent("nc_orgs:panelClosed", function()
    local pid = O.toPlayerId(source)
    if pid then O.panels[pid] = nil end
end)

---------------------------------------------------------------------------
-- کارهای پنل
---------------------------------------------------------------------------

local function memberKey(sess, value)
    local n = math.tointeger(tonumber(value))
    return n and sess.keys[n] or nil
end

local handlers = {
    duty     = { rate = "duty",   fn = function(pid, kind, m) return O.toggleDuty(pid, kind, m) end },
    deposit  = { rate = "money",  fn = function(pid, kind, m, a) return O.deposit(pid, kind, m, a.amount, a.wallet) end },
    withdraw = { rate = "money",  fn = function(pid, kind, m, a) return O.withdraw(pid, kind, m, a.amount, a.wallet) end },
    hire     = { rate = "manage", fn = function(pid, kind, m, a) return O.hire(pid, kind, m, O.toPlayerId(a.target) or -1) end },
    fire     = { rate = "manage", member = true, fn = function(pid, kind, m, a, s) return O.fire(pid, kind, m, s) end },
    promote  = { rate = "manage", member = true, fn = function(pid, kind, m, a, s) return O.changeRank(pid, kind, m, s, 1) end },
    demote   = { rate = "manage", member = true, fn = function(pid, kind, m, a, s) return O.changeRank(pid, kind, m, s, -1) end },
    menuAdd  = { rate = "menu",   fn = function(pid, kind, m, a) return O.menuAdd(pid, kind, m, a.label, a.price) end },
    menuEdit = { rate = "menu",   fn = function(pid, kind, m, a) return O.menuUpdate(pid, kind, m, a.id, a.label, a.price) end },
    menuDel  = { rate = "menu",   fn = function(pid, kind, m, a) return O.menuDelete(pid, kind, m, a.id) end },
    refresh  = { rate = "info",   fn = function() return true, nil end },
}

RegisterNetEvent("nc_orgs:action", function(payload)
    local pid = O.toPlayerId(source)
    if not pid or not O.players[pid] or type(payload) ~= "table" then return end
    local sess = O.panels[pid]
    if not sess then return end
    local name = payload.action
    CreateThread(function()
        -- انبار جدا: پنل بسته و پنل rp_inventory باز می‌شود
        if name == "stash" then
            if not O.allowed(pid, "stash") then return NcOrgsTell(pid, T("rate_limited")) end
            local m, why = checkAccess(pid, sess.org, C.Base.actionReach)
            if not m then return closePanel(pid, why or T("not_in_your_org")) end
            closePanel(pid)
            local ok, text = O.openStash(pid, O.orgs[sess.org].kind, m)
            if not ok and text then NcOrgsTell(pid, text) end
            return
        end
        local h = type(name) == "string" and handlers[name]
        if not h then return end
        if not O.allowed(pid, h.rate) then
            return sendPanel(pid, sess.org, T("rate_limited"), false)
        end
        local m, why = checkAccess(pid, sess.org, C.Base.actionReach)
        if not m then return closePanel(pid, why or T("not_in_your_org")) end
        local subject
        if h.member then
            subject = memberKey(sess, payload.key)
            if not subject then return sendPanel(pid, sess.org, T("not_in_your_org"), false) end
        end
        local ok, text = h.fn(pid, O.orgs[sess.org].kind, m, payload, subject)
        -- ممکن است بازیکن دیگر عضو نباشد (leave/transfer)
        local still = O.membership(pid, O.orgs[sess.org] and O.orgs[sess.org].kind or "")
        if not still or still.org ~= sess.org then return closePanel(pid, text) end
        sendPanel(pid, sess.org, text, ok)
    end)
end)

---------------------------------------------------------------------------
-- authorizer انبار در rp_inventory (backend تراکنش‌ها هر جابه‌جایی را از ما می‌پرسد)
---------------------------------------------------------------------------

exports("authorizeStash", function(request)
    if type(request) ~= "table" then return false, "invalid_request" end
    local pid = O.toPlayerId(request.playerId)
    local orgId = type(request.stashId) == "string" and request.stashId:match("^" .. C.Stash.prefix .. ":(.+)$")
    if not pid or not orgId then return false, "invalid_request" end
    return O.stashAllowed(pid, orgId)
end)

function O.registerStashAuthorizer()
    local ok, result, why = pcall(function()
        return exports.rp_inventory:registerAuthorizer("stash:" .. C.Stash.prefix, "authorizeStash")
    end)
    if ok and result then
        print("[nc_orgs] stash authorizer registered (stash:" .. C.Stash.prefix .. ")")
    else
        print("[nc_orgs] stash authorizer not registered: " .. tostring(ok and why or result))
    end
end
