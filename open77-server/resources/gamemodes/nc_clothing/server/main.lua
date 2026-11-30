-- nc_clothing سرور: پنل، پیش‌نمایش موقت، خرید و پوشیدن. کلاینت فقط نشان می‌دهد؛ همه‌ی چک‌ها اینجاست.
NcClothLocales = NcClothLocales or {}
local C = NcClothConfig
local S = NcClothStore
local RESOURCE = GetCurrentResourceName()

local ready = false
local bootTag, seq = "0", 0
local shops = {}       -- [id] = { id, label, pos = {x,y,z} }
local cats = {}        -- [slot] = دسته از config
local owned = {}       -- [subject] = { [record] = slot }  (کش، از دیتابیس)
local subjects = {}    -- [playerId] = subject
local sessions = {}    -- [playerId] = { shop, preview = { [slot] = record | false }, busy }
local requests = {}    -- [requestId] = playerId (Open77.clothing.set در انتظار جواب)
local snapshots = {}   -- [requestId] = { pid, subject } (خواندن لباس تن برای کمد)
local imported = {}    -- [subject] = true وقتی لباس تن او در این بوت به کمد اضافه شد

for _, s in ipairs(NcClothShops or {}) do
    if type(s.id) == "string" and (s.x ~= 0 or s.y ~= 0) then
        shops[s.id] = { id = s.id, label = s.label, pos = { x = s.x, y = s.y, z = s.z } }
    end
end
for _, c in ipairs(C.Categories) do cats[c.slot] = c end

---------------------------------------------------------------------------
-- ابزار
---------------------------------------------------------------------------

local function T(key, ...)
    local active = NcClothLocales[C.Locale] or {}
    local fallback = NcClothLocales[C.FallbackLocale] or {}
    local text = active[key] or fallback[key] or key
    if select("#", ...) > 0 then
        local ok, formatted = pcall(string.format, text, ...)
        if ok then return formatted end
    end
    return text
end

local function money(amount)
    local ok, text = pcall(function() return exports.nc_core:money(amount) end)
    if ok and type(text) == "string" then return text end
    return "€$" .. tostring(math.floor(tonumber(amount) or 0))
end

local function tell(pid, text)
    Open77.chat.send(pid, { author = C.ChatAuthor, text = text, color = C.ChatColor })
end

local function log(kind, pid, amount, data)
    pcall(function() exports.nc_core:log(kind, pid, amount, data) end)
end

local function allowed(pid, action)
    local rule = C.RateLimits[action]
    if not rule then return true end
    -- پیشوند تا با کلیدهای ریسورس‌های دیگر (مثلا open در nc_vehicles) قاطی نشود
    local ok, result = pcall(function() return exports.nc_core:ratelimit(pid, "cloth_" .. action, rule.max, rule.window) end)
    if not ok then return true end
    return result == true
end

local function now() return math.floor(tonumber(Open77.time.unix()) or 0) end

local function toPlayerId(value)
    local n = tonumber(value)
    if not n or n < 1 or n % 1 ~= 0 or n > 2147483647 then return nil end
    return math.floor(n)
end

local function subjectOf(pid)
    if subjects[pid] then return subjects[pid] end
    local p = C.Subject or {}
    local key
    if type(p.resource) == "string" and type(Open77.exports) == "table" and type(Open77.exports.callSync) == "function" then
        local ok, k = pcall(Open77.exports.callSync, p.resource, p.export or "subjectOf", pid)
        if ok and type(k) == "string" and k ~= "" and #k <= 64 then key = k end
    end
    if not key then
        local k = Open77.players.identifier(pid)
        if type(k) == "string" and k ~= "" and #k <= 64 and not k:match("^session") then key = k end
    end
    subjects[pid] = key
    return key
end

local function near(pid, shop, reach)
    if not shop then return false end
    local metres = Open77.players.distance(pid, shop.pos)
    return metres ~= nil and metres <= reach
end

local function validRecord(r)
    return type(r) == "string" and #r <= C.RecordMaxLength and r:match(C.RecordPattern) ~= nil
end

local function priceOf(record, cat)
    local p = math.tointeger(C.Prices[record])
    if p and p >= 0 then return p end
    return cat.price
end

local function economy(name, spec)
    local pending, why = Open77.exports.call("rp_economy", name, spec)
    if not pending then return nil, why end
    local ok, receipt, reason = pcall(pending.await, pending)
    if not ok then return nil, tostring(receipt) end
    return receipt, reason
end

local function nextOpId(subject)
    seq = seq + 1
    local tail = tostring(subject or "x"):gsub("[^%w_.:@-]", ""):sub(1, 40)
    return ("nc_cloth.%s.%d.%s"):format(bootTag, seq, tail)
end

-- لباس‌های یک نفر از کش یا دیتابیس
local function ownedSet(subject)
    if owned[subject] then return owned[subject] end
    local rows, err = S.ownedOf(subject)
    if not rows then return nil, err end
    local set = {}
    for _, row in ipairs(rows) do set[row.record] = row.slot end
    owned[subject] = set
    return set
end

---------------------------------------------------------------------------
-- پیش‌نمایش موقت (open77_appearance؛ ذخیره نمی‌شود، بقیه هم می‌بینند)
---------------------------------------------------------------------------

local function setPreview(pid, preview)
    if next(preview) == nil then
        local ok, res, why = pcall(function() return exports.open77_appearance:clearTemporaryOutfit(pid) end)
        if not ok then return false, tostring(res) end
        return res == true, why
    end
    local ok, res, why = pcall(function() return exports.open77_appearance:setTemporaryOutfit(pid, preview) end)
    if not ok then return false, tostring(res) end
    return res == true, why
end

local function clearPreview(pid)
    pcall(function() return exports.open77_appearance:clearTemporaryOutfit(pid) end)
end

---------------------------------------------------------------------------
-- پنل
---------------------------------------------------------------------------

local function uiStrings()
    local ui = {}
    for key in pairs(NcClothLocales[C.FallbackLocale] or {}) do
        if key:sub(1, 3) == "ui_" then ui[key:sub(4)] = T(key) end
    end
    return ui
end

-- سبد = لباس‌های پیش‌نمایش که مال این نفر نیست
local function cart(set, preview)
    local items, total = {}, 0
    for slot, record in pairs(preview) do
        local cat = cats[slot]
        if cat and record and not set[record] then
            local price = priceOf(record, cat)
            items[#items + 1] = { record = record, slot = slot, price = price }
            total = total + price
        end
    end
    return items, total
end

local function send(pid, toast, ok)
    local sess = sessions[pid]
    local shop = sess and shops[sess.shop]
    if not shop then return end
    local subject = subjectOf(pid)
    local set = subject and ownedSet(subject) or {}
    local categories = {}
    for i, c in ipairs(C.Categories) do
        categories[i] = { id = c.id, slot = c.slot, label = T("cat_" .. c.id), price = c.price, priceText = money(c.price) }
    end
    local ownedList = {}
    for record, slot in pairs(set) do ownedList[#ownedList + 1] = { record = record, slot = slot } end
    local preview = {}
    for slot, record in pairs(sess.preview) do
        local cat = cats[slot]
        if cat then
            local price = record and not set[record] and priceOf(record, cat) or 0
            preview[#preview + 1] = { slot = slot, record = record or false, owned = record and set[record] ~= nil or false,
                price = price, priceText = money(price) }
        end
    end
    local _, total = cart(set, sess.preview)
    local prices = {}
    for record, price in pairs(C.Prices) do prices[record] = { price = price, text = money(price) } end
    local payers = {}
    for i, p in ipairs(C.Payers) do payers[i] = { id = p, label = T("ui_pay_" .. p) } end
    local invalid, applied = sess.invalid, sess.applied
    sess.invalid, sess.applied = nil, nil
    TriggerClientEvent("nc_clothing:panel", pid, {
        shop = shop.label, shopId = shop.id, categories = categories, prices = prices, owned = ownedList,
        preview = preview, total = total, totalText = money(total), payers = payers,
        busy = sess.busy == true, importing = sess.importing == true, invalid = invalid, applied = applied,
        ui = uiStrings(), toast = toast, toastOk = ok,
    })
end

local function close(pid, text)
    if sessions[pid] then clearPreview(pid) end
    sessions[pid] = nil
    TriggerClientEvent("nc_clothing:panelClose", pid)
    if text then tell(pid, text) end
end

---------------------------------------------------------------------------
-- کارهای پنل
---------------------------------------------------------------------------

-- امتحان کردن: record = رکورد (پوشیدن)، false (درآوردن) یا nil/"" (برگشت به لباس خود)
local function try(pid, sess, payload)
    local cat = type(payload.slot) == "string" and cats[payload.slot]
    if not cat then return false, T("bad_category") end
    local value = payload.record
    if value == "" then value = nil end
    if value ~= nil and value ~= false and not validRecord(value) then return false, T("bad_record") end
    if sess.importing then return false, T("closet_loading") end
    local nextPreview = {}
    for k, v in pairs(sess.preview) do nextPreview[k] = v end
    nextPreview[cat.slot] = value
    -- لباس یکسره با تکه‌ها ترکیب نشود: یکسره = بقیه درآورده؛ تکه = یکسره درآورده
    if value then
        if cat.slot == C.OutfitSlot then
            for _, c in ipairs(C.Categories) do
                if c.slot ~= C.OutfitSlot then nextPreview[c.slot] = false end
            end
        else
            nextPreview[C.OutfitSlot] = false
        end
    end
    local ok, why = setPreview(pid, nextPreview)
    if not ok then
        -- رکوردی که با بدن یا کاتالوگ سرور جور نیست رد می‌شود و از فهرست کلاینت هم حذف می‌شود
        if why == "invalid_outfit_items" then
            sess.invalid = value or nil
            return false, T("try_incompatible")
        end
        if why == "owned_by_other_resource" then return false, T("try_busy") end
        return false, T("try_failed", tostring(why))
    end
    sess.preview = nextPreview
    return true
end

local function reset(pid, sess)
    sess.preview = {}
    clearPreview(pid)
    return true, T("reset_done")
end

-- خرید لباس‌های پیش‌نمایشی که مال او نیست + پوشیدن همه‌ی پیش‌نمایش (ذخیره با شخصیت)
local function checkout(pid, sess, payload)
    if sess.importing then return false, T("closet_loading") end
    local subject = subjectOf(pid)
    if not subject then return false, T("not_ready") end
    local set, err = ownedSet(subject)
    if not set then return false, T("store_error", tostring(err)) end

    local wardrobe, count = {}, 0
    for slot, record in pairs(sess.preview) do
        local cat = cats[slot]
        if cat then
            wardrobe[cat.setKey] = record or false
            count = count + 1
        end
    end
    if count == 0 then return false, T("nothing_to_wear") end

    local items, total = cart(set, sess.preview)
    local payer
    if total > 0 then
        for _, p in ipairs(C.Payers) do if p == payload.payer then payer = p end end
        if not payer then return false, T("bad_payer") end

        -- اول ردیف pending، بعد پرداخت؛ اگر پرداخت نشد ردیف‌ها پاک می‌شوند
        local opId = nextOpId(subject)
        local inserted, insErr = S.insertPending(subject, items, opId, now())
        if not inserted then return false, T("store_error", tostring(insErr)) end
        local receipt, why = economy("charge", {
            opId = opId,
            from = { player = pid },
            instrument = payer,
            amount = total,
            to = { society = C.Society },
            reason = "nc_clothing:buy",
        })
        if not receipt then
            if why == "in_doubt" then
                -- معلوم نیست پول رفت یا نه؛ ردیف pending می‌ماند و بعدا با status تطبیق داده می‌شود
                print(("[nc_clothing] payment in doubt op=%s player=%d"):format(opId, pid))
                return false, T("money_in_doubt")
            end
            S.deleteOp(opId)
            if why == "insufficient_funds" then return false, T("money_insufficient", money(total)) end
            return false, T("money_failed", tostring(why))
        end
        local saved, markErr = S.markOwned(opId)
        if not saved then print(("[nc_clothing] PAID but not marked owned op=%s: %s"):format(opId, tostring(markErr))) end
        for _, it in ipairs(items) do set[it.record] = it.slot end
        log("cloth_buy", pid, total, { op = opId, count = #items, payer = payer })
        print(("[nc_clothing] player %d bought %d item(s) for %d (%s) op=%s"):format(pid, #items, total, payer, opId))
    end

    -- پیش‌نمایش پاک، بعد پوشاندن واقعی (open77_equipment آن را با شخصیت ذخیره می‌کند)
    local applied = {}
    for slot, record in pairs(sess.preview) do applied[slot] = record or false end
    sess.preview = {}
    clearPreview(pid)
    local requestId, why = Open77.clothing.set(pid, wardrobe)
    if not requestId then
        print(("[nc_clothing] clothing.set refused for player %d: %s"):format(pid, tostring(why)))
        return false, T("wear_failed", tostring(why))
    end
    requests[requestId] = pid
    sess.applied = applied   -- مانکن اتاق پرو لباس پایه‌اش را به‌روز می‌کند
    if total > 0 then return true, T("bought_worn", #items, money(total)) end
    return true, T("worn")
end

---------------------------------------------------------------------------
-- لباس‌های تن بازیکن (پیش‌فرض و قبلی) به کمد او اضافه می‌شوند، یک بار در هر بوت
---------------------------------------------------------------------------

-- "OuterChest"، "outer_chest" و "AttachmentSlots.Torso" یکسان مقایسه شوند
local function norm(name)
    return tostring(name or ""):lower():gsub("[^%a]", "")
end

local function catOfSnapshotSlot(slot)
    local n = norm(slot)
    for _, c in ipairs(C.Categories) do
        if norm(c.slot) == n or norm(c.setKey) == n then return c end
    end
    return nil
end

-- قبل از هر پیش‌نمایش (تا لباس امتحانی وارد کمد نشود)
local function requestImport(pid, sess, subject)
    if imported[subject] then return end
    local requestId, why = Open77.clothing.requestSnapshot(pid)
    if not requestId then
        print(("[nc_clothing] snapshot refused for player %d: %s"):format(pid, tostring(why)))
        return
    end
    sess.importing = true
    snapshots[requestId] = { pid = pid, subject = subject }
end

local function finishImport(job, operation, accepted, reason, result)
    local sess = sessions[job.pid]
    if sess then sess.importing = false end
    if (operation ~= "snapshot" and operation ~= "all") or not accepted or type(result) ~= "table" then
        print(("[nc_clothing] snapshot failed for player %d: %s"):format(job.pid, tostring(reason)))
        if sess then send(job.pid) end
        return
    end
    local set = ownedSet(job.subject) or {}
    local added = 0
    for _, row in pairs(result.rows or result) do
        local cat = type(row) == "table" and row.equipped and catOfSnapshotSlot(row.slot)
        if cat and validRecord(row.record) and not set[row.record] then
            local ok, err = S.grant(job.subject, row.record, cat.slot, now())
            if ok then
                set[row.record] = cat.slot
                added = added + 1
            else
                print("[nc_clothing] closet import failed: " .. tostring(err))
            end
        end
    end
    imported[job.subject] = true
    if added > 0 then print(("[nc_clothing] player %d: %d worn item(s) added to the closet"):format(job.pid, added)) end
    if sess then send(job.pid) end
end

AddEventHandler("open77:clothing:completed", function(playerId, requestId, operation, accepted, reason, result)
    local job = snapshots[requestId]
    if job then
        snapshots[requestId] = nil
        return CreateThread(function() finishImport(job, operation, accepted, reason, result) end)
    end
    local pid = requests[requestId]
    if not pid then return end
    requests[requestId] = nil
    if accepted then return end
    print(("[nc_clothing] clothing.set not accepted for player %d: %s"):format(pid, tostring(reason)))
    if sessions[pid] then send(pid, T("wear_failed", tostring(reason)), false)
    else tell(pid, T("wear_failed", tostring(reason))) end
end)

---------------------------------------------------------------------------
-- eventهای شبکه
---------------------------------------------------------------------------

RegisterNetEvent("nc_clothing:open", function(shopId)
    local pid = toPlayerId(source)
    if not pid then return end
    CreateThread(function()
        if not ready then return tell(pid, T("not_ready")) end
        if not allowed(pid, "open") then return tell(pid, T("rate_limited")) end
        local shop = type(shopId) == "string" and shops[shopId]
        if not shop then return end
        if not near(pid, shop, C.Reach.open) then return tell(pid, T("too_far")) end
        local subject = subjectOf(pid)
        if not subject then return tell(pid, T("not_ready")) end
        local set, err = ownedSet(subject)
        if not set then return tell(pid, T("store_error", tostring(err))) end
        local sess = sessions[pid]
        if not sess or sess.shop ~= shop.id then
            if sess then clearPreview(pid) end
            sess = { shop = shop.id, preview = {} }
            sessions[pid] = sess
            requestImport(pid, sess, subject)
        end
        send(pid)
    end)
end)

RegisterNetEvent("nc_clothing:panelClosed", function()
    local pid = toPlayerId(source)
    if not pid or not sessions[pid] then return end
    clearPreview(pid)
    sessions[pid] = nil
end)

RegisterNetEvent("nc_clothing:action", function(payload)
    local pid = toPlayerId(source)
    if not pid or type(payload) ~= "table" then return end
    local sess = sessions[pid]
    local shop = sess and shops[sess.shop]
    if not shop then return end
    CreateThread(function()
        if not near(pid, shop, C.Reach.action) then return close(pid, T("too_far")) end
        if sess.busy then return send(pid, T("busy"), false) end
        local ok, text
        if payload.action == "try" then
            if not allowed(pid, "try") then return send(pid, T("rate_limited"), false) end
            ok, text = try(pid, sess, payload)
        elseif payload.action == "reset" then
            if not allowed(pid, "try") then return send(pid, T("rate_limited"), false) end
            ok, text = reset(pid, sess)
        elseif payload.action == "checkout" then
            if not allowed(pid, "checkout") then return send(pid, T("rate_limited"), false) end
            sess.busy = true
            local done, res, msg = pcall(checkout, pid, sess, payload)
            sess.busy = false
            if not done then
                print("[nc_clothing] checkout error: " .. tostring(res))
                ok, text = false, T("internal_error")
            else
                ok, text = res, msg
            end
        else
            return
        end
        if sessions[pid] == sess then send(pid, text, ok) end
    end)
end)

---------------------------------------------------------------------------
-- بوت و چرخه‌ی بازیکن
---------------------------------------------------------------------------

-- پرداخت‌های نیمه‌کاره‌ی بوت قبلی: committed = مال او، شکست‌خورده = پاک
local function reconcile()
    local rows = S.pendingOps()
    if not rows then return end
    for _, row in ipairs(rows) do
        local st, why = economy("status", row.op_id)
        local state = type(st) == "table" and st.state or nil
        if state == "committed" then
            S.markOwned(row.op_id)
            print("[nc_clothing] reconciled op " .. row.op_id .. " -> owned")
        elseif state == "failed" or state == "aborted" or state == "unknown" then
            S.deleteOp(row.op_id)
            print("[nc_clothing] reconciled op " .. row.op_id .. " -> removed (" .. state .. ")")
        else
            print(("[nc_clothing] op %s still pending (%s)"):format(row.op_id, tostring(state or why)))
        end
    end
    owned = {}
end

local function boot()
    local ok, err = S.createSchema()
    if not ok then return Open77.log.error("[nc_clothing] schema failed: " .. tostring(err)) end
    ready = true
    local count = 0
    for _ in pairs(shops) do count = count + 1 end
    print(T("started", count))
    SetTimeout(C.ReconcileDelayMs, function() CreateThread(reconcile) end)
end

AddEventHandler("onResourceStart", function(name)
    if name ~= RESOURCE then return end
    bootTag = tostring(math.floor((tonumber(Open77.time.unix()) or 0) * 1000))
    local registered, reason = Open77.database.ready(function() CreateThread(boot) end)
    if not registered then Open77.log.error("[nc_clothing] database unavailable: " .. tostring(reason)) end
end)

-- کسی که پنلش باز است و دور شد: پنل بسته و پیش‌نمایش پاک
CreateThread(function()
    while true do
        Wait(C.WatchMs)
        for pid, sess in pairs(sessions) do
            if not sess.busy and not near(pid, shops[sess.shop], C.Reach.action) then close(pid, T("too_far")) end
        end
    end
end)

AddEventHandler("onPlayerDisconnected", function(playerId)
    local pid = toPlayerId(playerId)
    if not pid then return end
    local subject = subjects[pid]
    sessions[pid], subjects[pid] = nil, nil
    if subject then owned[subject] = nil end
end)

---------------------------------------------------------------------------
-- exports (برای کمد خانه یا ادمین در مرحله‌های بعد)
---------------------------------------------------------------------------

-- آیا این نفر این لباس را دارد؟
exports("owns", function(playerId, record)
    local pid = toPlayerId(playerId)
    local subject = pid and subjectOf(pid)
    local set = subject and ownedSet(subject)
    return set ~= nil and set[record] ~= nil
end)
