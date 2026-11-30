-- nc_chat کلاینت: صفحه‌ی WebUI را می‌سازد، پیام‌ها را به آن می‌دهد و ورودی را به سرور می‌فرستد.
local L = Locales[Config.Locale] or Locales.en
local page, pageReady = nil, false
local enabled, opened = true, false
local history = {}            -- پیام‌های خام، برای وقتی صفحه دوباره ساخته شود
local suggestions = {}        -- command -> { command, help, parameters }
local templates = {}
local lastSuggestionRequest = -1000
local connectedOnce = false

local function send(name, payload)
    if page and pageReady then page:send(name, payload or {}) end
end

-- ---------------------------------------------------------------- ترجمه
-- هر الگوی انگلیسی (مثل رشته‌ی format کد منبع) به یک الگوی Lua تبدیل می‌شود: %s/%d/%.1f → (.-)
local SPEC = "%%[-+ #0]*%d*%.?%d*[sdfiqxgc]"
local compiled = {}
local untranslatedSeen, untranslatedCount = {}, 0

local function escapeLiteral(s)
    return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end

local function compile(en)
    local src = en:gsub("%%%%", "\1") -- %% = یک درصد واقعی
    local parts, i, n = {}, 1, 0
    while true do
        local a, b = src:find(SPEC, i)
        if not a then break end
        parts[#parts + 1] = escapeLiteral(src:sub(i, a - 1))
        parts[#parts + 1] = "(.-)"
        n, i = n + 1, b + 1
    end
    parts[#parts + 1] = escapeLiteral(src:sub(i))
    local literal = #(src:gsub(SPEC, ""))
    return { pat = "^" .. table.concat(parts):gsub("\1", "%%%%") .. "$", n = n, literal = literal }
end

for _, entry in ipairs((Translations and Translations.patterns) or {}) do
    local c = compile(entry[1])
    c.fa = entry[2]
    compiled[#compiled + 1] = c
end
-- الگوهای دقیق‌تر (متن ثابت بیشتر) اول امتحان می‌شوند
table.sort(compiled, function(a, b) return a.literal > b.literal end)

local TERMS = (Translations and Translations.terms) or {}
local AUTHORS = (Translations and Translations.authors) or {}
local HELPS = (Translations and Translations.helps) or {}

local function hasPersian(s) return s:find("[\216-\219]") ~= nil end

-- کش ترجمه: هر متن فقط یک بار با همه‌ی الگوها مقایسه می‌شود (سقف‌دار تا حافظه بالا نرود)
local cache, cacheSize = {}, 0
local NIL = {}

local function translateLineRaw(text, depth)
    if text == "" or hasPersian(text) then return text end
    if TERMS[text] then return TERMS[text] end
    for _, p in ipairs(compiled) do
        if p.n == 0 then
            if text:match(p.pat) then return p.fa end
        else
            local caps = { text:match(p.pat) }
            if caps[1] ~= nil then
                for k, v in ipairs(caps) do
                    if depth < 2 then caps[k] = TERMS[v] or translateLineRaw(v, depth + 1) or v end
                end
                return (p.fa:gsub("{(%d)}", function(d) return caps[tonumber(d)] or "" end))
            end
        end
    end
    return depth > 0 and text or nil
end

local function translateLine(text, depth)
    if depth ~= 0 then return translateLineRaw(text, depth) end
    local hit = cache[text]
    if hit ~= nil then
        if hit == NIL then return nil end
        return hit
    end
    local result = translateLineRaw(text, 0)
    if cacheSize >= Config.TranslationCacheMax then cache, cacheSize = {}, 0 end
    cache[text] = result == nil and NIL or result
    cacheSize = cacheSize + 1
    return result
end

-- متن چندخطی خط به خط؛ متن ترجمه‌نشده یک بار در لاگ کلاینت ثبت می‌شود تا به جدول اضافه شود
local function translate(text, author)
    if type(text) ~= "string" then return text end
    local out = {}
    for line in (text .. "\n"):gmatch("(.-)\n") do
        local t = translateLine(line, 0)
        if t == nil then
            t = line
            if line:find("%a%a%a") and not untranslatedSeen[line] and untranslatedCount < Config.UntranslatedLogMax then
                untranslatedSeen[line], untranslatedCount = true, untranslatedCount + 1
                print(("[nc_chat] untranslated: %s | %s"):format(tostring(author or ""), line))
            end
        end
        out[#out + 1] = t
    end
    return table.concat(out, "\n")
end

local function translateMessage(message)
    if message.type == "player" then return message end -- پیام بازیکن‌ها دست نمی‌خورد
    local author = message.author
    if type(message.text) == "string" then
        message.text = translate(message.text, author)
    elseif type(message.args) == "table" and #message.args > 1 then
        author = message.args[1]
        for i = 2, #message.args do message.args[i] = translate(tostring(message.args[i]), author) end
        message.args[1] = AUTHORS[message.args[1]] or message.args[1]
    elseif type(message.message) == "string" then
        message.message = translate(message.message, author)
    end
    if type(message.author) == "string" then message.author = AUTHORS[message.author] or message.author end
    return message
end

local PARAMS = CommandParams or {}
local allowed = nil -- نام دستورهای مجاز از سرور (nil = هنوز نرسیده)

-- پارامترهای پیشنهاد یک ریسورس به شکل «<نام> [نام]»
local function paramsOf(s)
    local out = {}
    for _, p in ipairs(s and s.parameters or {}) do
        if type(p) == "table" and p.name then out[#out + 1] = (p.optional and "[%s]" or "<%s>"):format(p.name) end
    end
    return table.concat(out, " ")
end

-- لیست پیشنهادی: فقط دستورهای مجاز این بازیکن (سرور) + دستورهای کلاینت؛ با توضیح و پارامتر
local function sendSuggestions()
    local names, seen = {}, {}
    local function add(name)
        name = tostring(name):gsub("^/", "")
        if name ~= "" and not seen[name] then seen[name] = true names[#names + 1] = name end
    end
    if allowed then
        for _, n in ipairs(allowed) do add(n) end
    else
        for c in pairs(suggestions) do add(c) end
    end
    if type(GetRegisteredCommands) == "function" then
        for _, e in ipairs(GetRegisteredCommands() or {}) do
            if type(e) == "table" and not e.restricted and type(e.name) == "string" then add(e.name) end
        end
    end
    table.sort(names)
    local list = {}
    for _, name in ipairs(names) do
        local s = suggestions["/" .. name]
        list[#list + 1] = { command = "/" .. name, help = HELPS["/" .. name] or (s and s.help) or "",
            params = PARAMS[name] or paramsOf(s) }
    end
    send("chat:suggestions", { list = list })
end

-- چند پیشنهاد پشت سر هم = یک بار ساختن لیست (قبلا هر پیشنهاد کل لیست را از نو می‌ساخت)
local suggestionsQueued = false
local function queueSuggestions()
    if suggestionsQueued then return end
    suggestionsQueued = true
    CreateThread(function()
        Wait(Config.SuggestionBatchMs)
        suggestionsQueued = false
        sendSuggestions()
    end)
end

RegisterNetEvent("nc_chat:commands", function(list)
    if type(list) ~= "table" then return end
    allowed = {}
    for _, n in ipairs(list) do
        if type(n) == "string" then allowed[#allowed + 1] = n end
    end
    queueSuggestions()
end)

local function addSuggestion(command, help, parameters)
    command = tostring(command or "")
    if command == "" then return end
    if command:sub(1, 1) ~= "/" then command = "/" .. command end
    -- فقط جدول HELPS (سریع)؛ عبور صدها توضیح از الگوها بودجه‌ی اجرای اسکریپت را تمام می‌کرد
    help = tostring(help or "")
    help = HELPS[command] or TERMS[help] or help
    suggestions[command] = { command = command, help = help,
        parameters = type(parameters) == "table" and parameters or {} }
end

-- دستور را مثل open77_chat توکن می‌کند: /cmd "arg one" two
local function commandTokens(text)
    local src = tostring(text or ""):sub(2)
    if not utf8.len(src) then return nil, L.parse_empty end
    local tokens, token, quote, escaped, started = {}, "", nil, false, false
    for _, code in utf8.codes(src) do
        local ch = utf8.char(code)
        if escaped then
            token, escaped, started = token .. ch, false, true
        elseif ch == "\\" then
            escaped, started = true, true
        elseif quote then
            if ch == quote then quote = nil else token = token .. ch end
            started = true
        elseif ch == "\"" or ch == "'" then
            quote, started = ch, true
        elseif ch:match("^%s$") then
            if started then
                tokens[#tokens + 1], token, started = token, "", false
                if #tokens > 32 then return nil, L.parse_args end
            end
        else
            token, started = token .. ch, true
        end
    end
    if escaped then return nil, L.parse_escape end
    if quote then return nil, L.parse_quote end
    if started then
        tokens[#tokens + 1] = token
        if #tokens > 32 then return nil, L.parse_args end
    end
    if #tokens == 0 or tokens[1] == "" then return nil, L.parse_empty end
    return tokens
end

local function addMessage(message)
    if type(message) == "string" then message = { text = message } end
    if type(message) ~= "table" then return false end
    translateMessage(message)
    if message.templateId ~= nil and templates[tostring(message.templateId)] then
        message.template = templates[tostring(message.templateId)]
    end
    history[#history + 1] = message
    while #history > Config.HistoryMax do table.remove(history, 1) end
    send("chat:message", message)
    return true
end

local function notice(author, text, isError)
    addMessage({ type = isError and "error" or "system", author = author, text = text,
        color = isError and Config.ErrorColor or Config.SystemColor })
end

-- دستورهای کلاینت در سرور شناخته نیستند؛ از رجیستری میزبان اضافه می‌شوند
local function mergeClientCommands()
    if type(GetRegisteredCommands) ~= "function" then return end
    local registered = GetRegisteredCommands()
    if type(registered) ~= "table" then return end
    for _, e in ipairs(registered) do
        if type(e) == "table" and not e.restricted and type(e.name) == "string" then
            addSuggestion("/" .. e.name, e.help or "", e.parameters or {})
        end
    end
end

local function requestSuggestions()
    local now = Open77.time.monotonic()
    if now - lastSuggestionRequest < Config.SuggestionCooldownSeconds then return end
    lastSuggestionRequest = now
    mergeClientCommands()
    queueSuggestions()
    TriggerServerEvent("chat:ready")
end

local function closeChat()
    if not opened then return end
    opened = false
    if page then page:setFocus(false, false) end
    send("chat:close")
    TriggerEvent("open77:chat:visibility", false)
end

local function openChat()
    if not page or not pageReady or not enabled or opened then return end
    local ok = page:setFocus(true, true) -- کیبورد و کرسر
    if not ok then
        print("[nc_chat] open deferred: focus unavailable")
        return
    end
    opened = true
    send("chat:open", { ignoreMs = Config.OpenKeyIgnoreMs })
    TriggerEvent("open77:chat:visibility", true)
    requestSuggestions()
end

local function submit(text)
    text = tostring(text or "")
    if #text == 0 then return closeChat() end
    if text:sub(1, 1) == "/" then
        local tokens, why = commandTokens(text)
        if not tokens then
            notice(L.command_author, why, true)
            return closeChat()
        end
        TriggerEvent("chat:commandSubmitted", text, tokens)
        -- اول دستورهای کلاینت؛ unknown_command یعنی به سرور بفرست
        if type(ExecuteCommand) == "function" then
            local handled, reason = ExecuteCommand(text)
            if handled then return closeChat() end
            if reason ~= nil and reason ~= "unknown_command" then
                notice(L.command_author, reason == "command_restricted" and L.restricted:format(tokens[1])
                    or L.refused:format(tostring(reason)), true)
                return closeChat()
            end
        end
        local accepted, err = TriggerServerEvent("open77:command:execute", table.unpack(tokens))
        if not accepted then notice(L.network_author, tostring(err or L.send_failed), true) end
    else
        local accepted, err = TriggerServerEvent("chat:submit", text)
        if not accepted then notice(L.network_author, tostring(err or L.send_failed), true) end
    end
    closeChat()
end

-- eventهای شبکه، همان قرارداد open77_chat
RegisterNetEvent("chat:addMessage", addMessage)
RegisterNetEvent("chat:addSuggestion", function(command, help, parameters)
    addSuggestion(command, help, parameters)
    queueSuggestions()
end)
RegisterNetEvent("chat:addSuggestions", function(list)
    if type(list) ~= "table" then return end
    for _, s in ipairs(list) do
        if type(s) == "table" then addSuggestion(s.command or s.name, s.help, s.parameters) end
    end
    queueSuggestions()
end)
RegisterNetEvent("chat:removeSuggestion", function(command)
    command = tostring(command or "")
    if command:sub(1, 1) ~= "/" then command = "/" .. command end
    suggestions[command] = nil
    queueSuggestions()
end)
RegisterNetEvent("chat:clearSuggestions", function()
    suggestions = {}
    queueSuggestions()
end)
RegisterNetEvent("chat:addTemplate", function(id, template)
    if id ~= nil then templates[tostring(id)] = tostring(template or "") end
end)
RegisterNetEvent("chat:clear", function()
    history = {}
    send("chat:clear")
end)
RegisterNetEvent("chat:setEnabled", function(value)
    enabled = value ~= false
    if not enabled then closeChat() end
    send("chat:state", { enabled = enabled })
end)

RegisterNetEvent("open77:command:result", function(raw, accepted, message)
    raw, message = tostring(raw or ""), tostring(message or "")
    if accepted and message:match("^queued by ") then return end
    local text = message
    if not accepted and message == "unknown_command" then
        text = L.unknown:format(raw)
    elseif not accepted and message:match("^permission_denied:") then
        text = L.denied:format(raw)
    elseif text == "" then
        text = accepted and L.completed or L.failed
    end
    notice(L.command_author, text, not accepted)
end)

AddEventHandler("open77:chat:requestVisibility", function()
    TriggerEvent("open77:chat:visibility", opened == true)
end)
-- Escape بومی قبل از مرورگر گرفته می‌شود؛ مستقیم بسته می‌شود
AddEventHandler("open77:pauseKey", closeChat)
AddEventHandler("open77:chat:open", openChat)
AddEventHandler("chat:open", openChat)
AddEventHandler("chat:close", closeChat)

exports("addMessage", addMessage)
exports("clear", function()
    history = {}
    send("chat:clear")
    return true
end)
exports("addSuggestion", function(c, h, p)
    addSuggestion(c, h, p)
    queueSuggestions()
    return true
end)
exports("removeSuggestion", function(c)
    suggestions[tostring(c)] = nil
    queueSuggestions()
    return true
end)
exports("setEnabled", function(v)
    enabled = v ~= false
    if not enabled then closeChat() end
    send("chat:state", { enabled = enabled })
    return true
end)
exports("isEnabled", function() return enabled end)

AddEventHandler("onClientResourceStart", function(name)
    if name ~= GetCurrentResourceName() then return end
    local p = Config.Page
    local why
    page, why = Open77.webui.create({ entry = "web/chat.html", layer = p.layer, zIndex = p.zIndex,
        width = p.width, height = p.height, fps = p.fps, transparent = true, visible = true })
    if not page then
        print("[nc_chat] page unavailable: " .. tostring(why))
        return
    end
    page:on("chat:ready", function()
        pageReady = true
        opened = false
        send("chat:config", { ui = L.ui, feedSeconds = Config.FeedSeconds, feedMax = Config.FeedMax,
            maxInput = Config.MaxInputChars, enabled = enabled })
        for _, m in ipairs(history) do send("chat:message", m) end
        sendSuggestions()
        if not connectedOnce then
            connectedOnce = true
            notice(Config.SystemAuthor, L.connected, false)
        end
        print("[nc_chat] page ready")
        requestSuggestions()
    end)
    page:on("chat:submit", function(payload)
        submit(type(payload) == "table" and payload.text or "")
    end)
    page:on("chat:close", closeChat)
    page:on("chat:requestSuggestions", requestSuggestions)
    -- Ctrl+C در صفحه: متن انتخاب‌شده به کلیپ‌بورد ویندوز
    page:on("chat:copy", function(payload)
        local text = type(payload) == "table" and tostring(payload.text or "") or ""
        if text == "" or #text > Config.MaxCopyBytes then return end
        local ok, reason = Open77.clipboard.setText(text)
        if not ok then print("[nc_chat] copy failed: " .. tostring(reason)) end
        send("chat:copied", { ok = ok == true })
    end)
end)

AddEventHandler("onClientResourceStop", function(name)
    if name ~= GetCurrentResourceName() then return end
    opened, page, pageReady = false, nil, false
    TriggerEvent("open77:chat:visibility", false)
end)
