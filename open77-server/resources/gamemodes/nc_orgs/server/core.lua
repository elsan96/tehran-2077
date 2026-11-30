-- هسته‌ی nc_orgs: وضعیت در حافظه و همه‌ی کارها. دستورهای چت و پنل هر دو از اینجا استفاده می‌کنند.
-- هر کار (ok, متن) برمی‌گرداند؛ همه‌ی چک‌ها اینجا و سمت سرور است.
NcOrgs = {
    orgs = {},       -- [orgId] = { id, kind, label, owner, base = {x,y,z}|nil, createdAt }
    players = {},    -- [playerId] = { subject, name, business = { org, rank }?, gang = { org, rank }? }
    duty = {},       -- [playerId] = true (فقط بیزینس؛ در دیتابیس ذخیره نمی‌شود)
    menus = {},      -- [orgId] = { { id, label, price }, ... }
    storeReady = false,
    bootTag = "0",
    opSeq = 0,
}
local O = NcOrgs
local C = NcOrgsConfig
local S = NcOrgsStore
local T = NcOrgsT

---------------------------------------------------------------------------
-- ابزارها
---------------------------------------------------------------------------

function O.now()
    return math.floor(tonumber(Open77.time.unix()) or 0)
end

function O.nextOpId(kind, subject)
    O.opSeq = O.opSeq + 1
    local tail = tostring(subject or "x"):gsub("[^%w_.:@-]", ""):sub(1, 40)
    return ("nc_orgs.%s.%s.%d.%s"):format(kind, O.bootTag, O.opSeq, tail)
end

function O.log(kind, playerId, amount, data)
    pcall(function() exports.nc_core:log(kind, playerId, amount, data) end)
end

-- اگر nc_core نبود، rate limit را رد نکن
function O.allowed(playerId, action)
    local rule = C.RateLimits[action]
    if not rule then return true end
    local ok, result = pcall(function() return exports.nc_core:ratelimit(playerId, action, rule.max, rule.window) end)
    if not ok then return true end
    return result == true
end

function O.kind(kind) return C.Kinds[kind] end
function O.rankLabel(kind, rank) return T(("rank_%s_%d"):format(kind, rank)) end
function O.kindLabel(kind) return T("kind_" .. kind) end
function O.societyOf(orgId) return C.SocietyPrefix .. orgId end
function O.stashOf(orgId) return C.Stash.prefix .. ":" .. orgId end

function O.toPlayerId(value)
    local n = tonumber(value)
    if not n or n < 1 or n % 1 ~= 0 or n > 2147483647 then return nil end
    return math.floor(n)
end

function O.toAmount(value, max)
    local n = tonumber(value)
    if not n or n < 1 or n % 1 ~= 0 or n > (max or C.MaxAmount) then return nil end
    return math.floor(n)
end

-- همان قانون rp_jobs: اول provider تراکنش‌ها، بعد شناسه‌ی حساب
function O.subjectOf(playerId)
    local p = C.Subject or {}
    local api = Open77.exports
    if type(p.resource) == "string" and type(api) == "table" and type(api.callSync) == "function" then
        local ok, key = pcall(api.callSync, p.resource, p.export or "subjectOf", playerId)
        if ok and type(key) == "string" and key ~= "" and #key <= 64 then return key end
    end
    local key = Open77.players.identifier(playerId)
    if type(key) == "string" and key ~= "" and #key <= 64 and not key:match("^session") then return key end
    return nil
end

function O.rpName(playerId)
    local ok, name = pcall(function() return exports.rp_identity:fullName(playerId) end)
    if ok and type(name) == "string" and name ~= "" then return name end
    return Open77.players.name(playerId) or ("#" .. tostring(playerId))
end

function O.govJobOf(playerId)
    local ok, job = pcall(function() return exports.rp_jobs:getJob(playerId) end)
    if ok and type(job) == "string" then return job end
    return nil
end

function O.membership(playerId, kind)
    local p = O.players[playerId]
    return p and p[kind] or nil
end

function O.onlineBySubject(subject)
    for pid, p in pairs(O.players) do
        if p.subject == subject then return pid end
    end
    return nil
end

function O.salaryFor(orgId, kind, rank)
    local override = C.SalaryOverrides[orgId]
    if type(override) == "table" and type(override[rank]) == "number" then return override[rank] end
    local kc = O.kind(kind)
    return (kc.salary and kc.salary[rank]) or 0
end

function O.can(kind, m, action)
    local need = O.kind(kind).minRank[action]
    return need ~= nil and m.rank >= need
end

-- فاصله‌ی بازیکن تا بیس سازمان (nil اگر بیس ندارد)
function O.distanceToBase(playerId, orgId)
    local org = O.orgs[orgId]
    if not org or not org.base then return nil end
    return Open77.players.distance(playerId, org.base)
end

function O.validLabel(text, maxLen)
    if type(text) ~= "string" then return nil end
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    if text:find("[%c<>]") then return nil end
    local len = utf8.len(text)
    if not len or len < 1 or len > maxLen then return nil end
    return text
end

---------------------------------------------------------------------------
-- پول: API اتمیک rp_economy (همه‌ی خط‌ها با هم یا هیچ‌کدام)
---------------------------------------------------------------------------

function O.economy(name, spec)
    local pending, why = Open77.exports.call("rp_economy", name, spec)
    if not pending then return nil, why end
    local ok, receipt, reason = pcall(pending.await, pending)
    if not ok then return nil, tostring(receipt) end
    return receipt, reason
end

function O.balance(orgId)
    local info, why = O.economy("balanceOf", { society = O.societyOf(orgId) })
    if type(info) ~= "table" then return nil, why end
    return tonumber(info.balance) or 0
end

function O.moneyError(reason)
    if reason == "insufficient_funds" then return T("money_insufficient") end
    return T("money_failed", tostring(reason))
end

---------------------------------------------------------------------------
-- تغییر وضعیت در حافظه + اطلاع به بقیه
---------------------------------------------------------------------------

function O.setDuty(playerId, on, why)
    local was = O.duty[playerId] == true
    if was == on then return end
    O.duty[playerId] = on or nil
    local m = O.membership(playerId, "business")
    TriggerEvent("nc_orgs:duty", playerId, m and m.org or nil, on)
    print(("[nc_orgs] player %d duty=%s (%s)"):format(playerId, on and "on" or "off", why))
end

-- بعد از هر تغییر عضویت: رویداد سرور + لیست بیس‌های کلاینت
function O.applyMembership(playerId, kind, orgId, rank)
    local p = O.players[playerId]
    if not p then return end
    if kind == "business" and orgId == nil then O.setDuty(playerId, false, "left") end
    p[kind] = orgId and { org = orgId, rank = rank } or nil
    TriggerEvent("nc_orgs:changed", playerId, kind, orgId, rank)
    if O.pushBases then O.pushBases(playerId) end
end

-- عضویت (آنلاین یا آفلاین) کسی در سازمان actor
local function targetIn(kind, m, subject)
    local pid = O.onlineBySubject(subject)
    if pid then
        local tm = O.membership(pid, kind)
        if not tm or tm.org ~= m.org then return nil end
        return { subject = subject, pid = pid, rank = tm.rank, name = O.players[pid].name }
    end
    local row = S.getMember(subject, kind)
    if not row or row.org_id ~= m.org then return nil end
    return { subject = subject, rank = math.tointeger(row.rank) or 0, name = row.name }
end

---------------------------------------------------------------------------
-- کارها
---------------------------------------------------------------------------

-- استخدام کسی که در فاصله‌ی HireDistance است
function O.hire(actor, kind, m, target)
    local kc = O.kind(kind)
    if not O.can(kind, m, "hire") then return false, T("rank_too_low") end
    if target == actor then return false, T("not_yourself") end
    local t = O.players[target]
    if not t then return false, T("player_not_loaded") end
    local metres = Open77.players.distance(actor, target)
    if not metres or metres > C.HireDistance then return false, T("too_far", C.HireDistance) end
    if O.membership(target, kind) then return false, T("already_member", O.kindLabel(kind)) end
    if kc.isJob then
        local job = O.govJobOf(target)
        if job then return false, T("target_has_gov_job", job) end
    end
    local ok, err = S.upsertMember(t.subject, kind, m.org, 0, t.name, O.now(), O.players[actor].subject)
    if not ok then return false, T("store_error", err) end
    O.applyMembership(target, kind, m.org, 0)
    local label = O.orgs[m.org].label
    NcOrgsTell(target, T("hired_target", label, O.rankLabel(kind, 0), kc.command))
    O.log("org_hire", actor, nil, { org = m.org, target = t.subject })
    return true, T("hired_actor", t.name, label)
end

function O.fire(actor, kind, m, subject)
    if not O.can(kind, m, "fire") then return false, T("rank_too_low") end
    if subject == O.players[actor].subject then return false, T("not_yourself") end
    local t = targetIn(kind, m, subject)
    if not t then return false, T("not_in_your_org") end
    if t.rank >= m.rank then return false, T("rank_not_below") end
    local ok, err = S.removeMember(subject, kind)
    if not ok then return false, T("store_error", err) end
    local label = O.orgs[m.org].label
    if t.pid then
        O.applyMembership(t.pid, kind, nil, nil)
        NcOrgsTell(t.pid, T("fired_target", label))
    end
    O.log("org_fire", actor, nil, { org = m.org, target = subject })
    return true, T("fired_actor", t.name, label)
end

function O.changeRank(actor, kind, m, subject, delta)
    local kc = O.kind(kind)
    if not O.can(kind, m, "promote") then return false, T("rank_too_low") end
    if subject == O.players[actor].subject then return false, T("not_yourself") end
    local t = targetIn(kind, m, subject)
    if not t then return false, T("not_in_your_org") end
    if t.rank >= m.rank then return false, T("rank_not_below") end
    local newRank = t.rank + delta
    if newRank < 0 then return false, T("rank_lowest") end
    if newRank >= m.rank or newRank >= kc.ownerRank then return false, T("rank_cap") end
    local ok, err = S.setRank(subject, kind, newRank)
    if not ok then return false, T("store_error", err) end
    local label = O.rankLabel(kind, newRank)
    if t.pid then
        O.applyMembership(t.pid, kind, m.org, newRank)
        NcOrgsTell(t.pid, T("rank_changed_target", O.orgs[m.org].label, label))
    end
    O.log("org_rank", actor, nil, { org = m.org, target = subject, rank = newRank })
    return true, T("rank_changed_actor", t.name, label)
end

function O.leave(actor, kind, m)
    if m.rank >= O.kind(kind).ownerRank then return false, T("owner_cannot_leave", O.kind(kind).command) end
    local ok, err = S.removeMember(O.players[actor].subject, kind)
    if not ok then return false, T("store_error", err) end
    local label = O.orgs[m.org].label
    O.applyMembership(actor, kind, nil, nil)
    O.log("org_leave", actor, nil, { org = m.org })
    return true, T("left", label)
end

function O.transfer(actor, kind, m, target)
    local kc = O.kind(kind)
    if m.rank < kc.ownerRank then return false, T("owner_only") end
    if target == actor then return false, T("not_yourself") end
    local tm = O.membership(target, kind)
    if not tm or tm.org ~= m.org then return false, T("not_in_your_org") end
    local metres = Open77.players.distance(actor, target)
    if not metres or metres > C.HireDistance then return false, T("too_far", C.HireDistance) end
    local t = O.players[target]
    local ok, err = S.setOwner(m.org, kind, kc.ownerRank, t.subject, t.name, O.now(), O.players[actor].subject)
    if not ok then return false, T("store_error", err) end
    O.orgs[m.org].owner = t.subject
    O.applyMembership(actor, kind, m.org, kc.ownerRank - 1)
    O.applyMembership(target, kind, m.org, kc.ownerRank)
    local label = O.orgs[m.org].label
    NcOrgsTell(target, T("transfer_target", label))
    O.log("org_transfer", actor, nil, { org = m.org, target = t.subject })
    return true, T("transfer_actor", label, t.name)
end

function O.toggleDuty(actor, kind, m)
    if not O.kind(kind).isJob then return false, T("no_duty_for_kind") end
    local on = not O.duty[actor]
    O.setDuty(actor, on, "player_request")
    return true, on and T("duty_on", O.orgs[m.org].label) or T("duty_off", O.orgs[m.org].label)
end

local function wallet(value)
    local w = type(value) == "string" and string.lower(value) or "bank"
    if w == "bank" or w == "cash" then return w end
    return nil
end

function O.deposit(actor, kind, m, amountArg, walletArg)
    local amount, w = O.toAmount(amountArg), wallet(walletArg)
    if not amount or not w then return false, T("usage_money", O.kind(kind).command, "deposit") end
    local receipt, why = O.economy("pay", {
        opId = O.nextOpId("dep", O.players[actor].subject),
        from = { player = actor, wallet = w },
        to = { society = O.societyOf(m.org) },
        amount = amount,
        reason = "nc_orgs:deposit:" .. m.org,
    })
    if not receipt then return false, O.moneyError(why) end
    O.log("org_deposit", actor, amount, { org = m.org, wallet = w })
    return true, T("deposited", NcOrgsMoney(amount), O.orgs[m.org].label)
end

-- برداشت فقط با اونر (قانون ثابت، در config قابل تغییر نیست)
function O.withdraw(actor, kind, m, amountArg, walletArg)
    if m.rank < O.kind(kind).ownerRank then return false, T("owner_only") end
    local amount, w = O.toAmount(amountArg), wallet(walletArg)
    if not amount or not w then return false, T("usage_money", O.kind(kind).command, "withdraw") end
    local receipt, why = O.economy("pay", {
        opId = O.nextOpId("wd", O.players[actor].subject),
        from = { society = O.societyOf(m.org) },
        to = { player = actor, wallet = w },
        amount = amount,
        reason = "nc_orgs:withdraw:" .. m.org,
    })
    if not receipt then return false, O.moneyError(why) end
    O.log("org_withdraw", actor, amount, { org = m.org, wallet = w })
    return true, T("withdrawn", NcOrgsMoney(amount), O.orgs[m.org].label)
end

---------------------------------------------------------------------------
-- منوی بیزینس
---------------------------------------------------------------------------

local function menuCheck(kind, m)
    if not O.kind(kind).isJob then return false, T("menu_business_only") end
    if not O.can(kind, m, "menu") then return false, T("rank_too_low") end
    return true
end

local function findItem(orgId, id)
    for i, item in ipairs(O.menus[orgId] or {}) do
        if item.id == id then return item, i end
    end
    return nil
end

function O.menuAdd(actor, kind, m, labelArg, priceArg)
    local ok, why = menuCheck(kind, m)
    if not ok then return false, why end
    local list = O.menus[m.org] or {}
    if #list >= C.Menu.maxItems then return false, T("menu_full", C.Menu.maxItems) end
    local label = O.validLabel(labelArg, C.Menu.labelMaxLength)
    local price = O.toAmount(priceArg, C.Menu.maxPrice)
    if not label or not price then return false, T("menu_bad_item", C.Menu.labelMaxLength, NcOrgsMoney(C.Menu.maxPrice)) end
    local id, err = S.menuAdd(m.org, label, price, O.now())
    if not id then return false, T("store_error", err) end
    list[#list + 1] = { id = id, label = label, price = price }
    O.menus[m.org] = list
    O.log("org_menu_add", actor, price, { org = m.org, item = id, label = label })
    return true, T("menu_added", label, NcOrgsMoney(price))
end

function O.menuUpdate(actor, kind, m, idArg, labelArg, priceArg)
    local ok, why = menuCheck(kind, m)
    if not ok then return false, why end
    local item = findItem(m.org, math.tointeger(tonumber(idArg)))
    if not item then return false, T("menu_unknown") end
    local label = O.validLabel(labelArg, C.Menu.labelMaxLength)
    local price = O.toAmount(priceArg, C.Menu.maxPrice)
    if not label or not price then return false, T("menu_bad_item", C.Menu.labelMaxLength, NcOrgsMoney(C.Menu.maxPrice)) end
    local saved, err = S.menuUpdate(item.id, m.org, label, price)
    if not saved then return false, T("store_error", err) end
    item.label, item.price = label, price
    O.log("org_menu_edit", actor, price, { org = m.org, item = item.id, label = label })
    return true, T("menu_updated", label, NcOrgsMoney(price))
end

function O.menuDelete(actor, kind, m, idArg)
    local ok, why = menuCheck(kind, m)
    if not ok then return false, why end
    local item, index = findItem(m.org, math.tointeger(tonumber(idArg)))
    if not item then return false, T("menu_unknown") end
    local deleted, err = S.menuDelete(item.id, m.org)
    if not deleted then return false, T("store_error", err) end
    table.remove(O.menus[m.org], index)
    O.log("org_menu_delete", actor, nil, { org = m.org, item = item.id })
    return true, T("menu_deleted", item.label)
end

---------------------------------------------------------------------------
-- انبار: فقط نزدیک بیس و با رتبه‌ی کافی
---------------------------------------------------------------------------

function O.stashAllowed(playerId, orgId)
    local org = O.orgs[orgId]
    if not org then return false, "unknown_org" end
    local m = O.membership(playerId, org.kind)
    if not m or m.org ~= orgId then return false, "not_member" end
    if not O.can(org.kind, m, "stash") then return false, "rank_too_low" end
    local metres = O.distanceToBase(playerId, orgId)
    if not metres or metres > C.Base.actionReach then return false, "too_far" end
    return true
end

function O.openStash(actor, kind, m)
    local allowed, why = O.stashAllowed(actor, m.org)
    if not allowed then
        if why == "rank_too_low" then return false, T("rank_too_low") end
        return false, T("base_too_far")
    end
    local ok, result, reason = pcall(function()
        return exports.rp_inventory:openStash(actor, O.stashOf(m.org), C.Stash.capacityKg[kind] or 100)
    end)
    if not ok or not result then return false, T("stash_failed", tostring(ok and reason or result)) end
    O.log("org_stash_open", actor, nil, { org = m.org })
    return true, nil
end
