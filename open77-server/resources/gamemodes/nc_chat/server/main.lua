-- nc_chat سرور: مرجع چت. همان eventهای open77_chat را می‌شنود و می‌فرستد.
local C = ChatConfig
local function t(key, ...)
    local s = (ChatLocales[C.Locale] or ChatLocales.en)[key] or ChatLocales.en[key] or key
    return select("#", ...) > 0 and s:format(...) or s
end

local enabled = true
local readyRequests, sent = {}, {}

local SUGGESTIONS = {
    { command = "/help", help = t("sg_help"), parameters = {} },
    { command = "/clear", help = t("sg_clear"), parameters = {} },
    { command = "/id", help = t("sg_id"), parameters = {} },
}

-- متن را تمیز می‌کند: بدون کاراکتر کنترلی، بدون فاصله‌ی دو طرف، بریده در مرز UTF-8
local function clean(text)
    text = tostring(text or ""):gsub("[%c]", " ")
    text = text:match("^%s*(.-)%s*$") or ""
    if not utf8.len(text) then return "" end -- UTF-8 نامعتبر
    if #text > C.MaxMessageBytes then
        local ok, boundary = pcall(utf8.offset, text, 0, C.MaxMessageBytes + 1)
        text = (ok and boundary) and text:sub(1, boundary - 1) or ""
    end
    return text
end

local function targetId(value)
    local target = tonumber(value)
    return (target == nil or target == 0) and -1 or target
end

local function push(target, message)
    if type(message) == "string" then message = { text = message } end
    if type(message) ~= "table" then return false end
    return TriggerClientEvent("chat:addMessage", targetId(target), message)
end

-- rate limit: پنجره‌ی لغزان برای هر بازیکن
local function allowed(player)
    local now = Open77.time.monotonic()
    local list = sent[player] or {}
    local keep = {}
    for _, at in ipairs(list) do
        if now - at < C.RateLimit.seconds then keep[#keep + 1] = at end
    end
    if #keep >= C.RateLimit.count then sent[player] = keep return false end
    keep[#keep + 1] = now
    sent[player] = keep
    return true
end

RegisterNetEvent("chat:submit", function(raw)
    local player = source
    if not enabled then return end
    local text = clean(raw)
    if text == "" then return end
    if not allowed(player) then
        push(player, { type = "error", author = t("rate_author"), text = t("rate_text"), color = C.ErrorColor })
        return
    end
    local name = GetPlayerName(player) or t("player_fallback", tostring(player))

    -- نقطه‌ی وتوی سازگار با FiveM: هر ریسورسی می‌تواند با CancelEvent پیام را رد کند
    local verdict = TriggerCancellableEvent("chatMessage", player, name, text)
    if verdict ~= nil and verdict:await() then return end

    TriggerEvent("chat:message", player, name, text)
    push(-1, { type = "player", author = name, text = text, playerId = tostring(player), color = C.PlayerColor })
end)

-- فهرست دستورهایی که این بازیکن اجازه‌ی اجرایشان را دارد (برای لیست پیشنهادی چت)
local ADMIN_ONLY, HIDDEN = {}, {}
for _, name in ipairs(C.AdminOnlyCommands) do ADMIN_ONLY[name] = true end
for _, name in ipairs(C.HiddenCommands) do HIDDEN[name] = true end

local function allowedCommands(player)
    local all = Open77.runtime.commands()
    if type(all) ~= "table" then return {} end
    local isAdmin = Open77.acl.isAllowed(player, C.AdminRight) == true
    local names, seen = {}, {}
    for _, e in ipairs(all) do
        local name = type(e) == "table" and e.name
        if type(name) == "string" and e.source ~= "console" and not seen[name] and not HIDDEN[name]
            and not name:find("%.$") then
            local ok
            if e.restricted then
                ok = Open77.acl.isAllowed(player, "command." .. name) == true
            else
                ok = not ADMIN_ONLY[name] or isAdmin
            end
            if ok then
                seen[name] = true
                names[#names + 1] = name
            end
        end
    end
    table.sort(names)
    return names
end

RegisterNetEvent("chat:ready", function()
    local player = source
    local now = Open77.time.monotonic()
    if readyRequests[player] ~= nil and now - readyRequests[player] < C.ReadyCooldownSeconds then return end
    readyRequests[player] = now
    TriggerClientEvent("chat:addSuggestions", player, SUGGESTIONS)
    TriggerClientEvent("nc_chat:commands", player, allowedCommands(player))
end)

AddEventHandler("onPlayerDisconnected", function(playerId)
    local id = tonumber(playerId)
    if id then readyRequests[id], sent[id] = nil, nil end
end)

RegisterCommand("help", function(player)
    push(player, { type = "system", author = t("help_author"), text = t("help_text"), color = C.SystemColor })
end, false)

RegisterCommand("clear", function(player)
    TriggerClientEvent("chat:clear", player)
end, false)

RegisterCommand("id", function(player)
    if player == nil or player <= 0 then return end
    push(player, { type = "system", author = t("id_author"), text = t("id_text", tostring(player)), color = C.SystemColor })
end, false)

-- API سمت سرور برای ریسورس‌های دیگر (همان چیزی که Open77.chat.* منتشر می‌کند)
AddEventHandler("chat:addMessage", function(target, message) push(target, message) end)
AddEventHandler("chat:broadcast", function(message) push(-1, message) end)
AddEventHandler("chat:clear", function(target) TriggerClientEvent("chat:clear", targetId(target)) end)
AddEventHandler("chat:setEnabled", function(value, target)
    TriggerClientEvent("chat:setEnabled", targetId(target), value ~= false)
end)
AddEventHandler("chat:setServerEnabled", function(value) enabled = value ~= false end)
AddEventHandler("chat:addSuggestion", function(target, command, help, parameters)
    TriggerClientEvent("chat:addSuggestion", targetId(target), tostring(command or ""), tostring(help or ""), parameters or {})
end)
AddEventHandler("chat:addSuggestions", function(target, suggestions)
    TriggerClientEvent("chat:addSuggestions", targetId(target), suggestions or {})
end)
AddEventHandler("chat:removeSuggestion", function(target, command)
    TriggerClientEvent("chat:removeSuggestion", targetId(target), tostring(command or ""))
end)

AddEventHandler("onResourceStart", function(name)
    if name == GetCurrentResourceName() then print(t("started")) end
end)
