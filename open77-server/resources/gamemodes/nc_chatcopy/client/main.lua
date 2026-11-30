-- nc_chatcopy: پیام‌های رسیده به چت را نگه می‌دارد و با /copychat کپی می‌کند.
local L = ChatCopyLocales[Config.Locale] or ChatCopyLocales.en
local history = {}

local function cut(s)
    s = tostring(s or "")
    if #s > Config.MaxTextLength then s = s:sub(1, Config.MaxTextLength) end
    return s
end

-- همان شکل‌هایی که open77_chat می‌پذیرد: رشته، {author,text}، {args={author, ...}}، segments
local function toLine(raw)
    if type(raw) == "string" then return cut(raw) end
    if type(raw) ~= "table" then return nil end
    local args = type(raw.args) == "table" and raw.args or {}
    local author = raw.author or (#args > 1 and args[1]) or ""
    local text = raw.text or raw.message
    if text == nil then
        if #args > 1 then
            local rest = {}
            for i = 2, #args do rest[#rest + 1] = tostring(args[i]) end
            text = table.concat(rest, " ")
        else
            text = args[1]
        end
    end
    if (text == nil or text == "") and type(raw.segments) == "table" then
        local parts = {}
        for _, s in ipairs(raw.segments) do
            if type(s) == "table" and s.text then parts[#parts + 1] = tostring(s.text) end
        end
        text = table.concat(parts)
    end
    text = cut(text)
    if text == "" then return nil end
    author = cut(author)
    return author ~= "" and (author .. ": " .. text) or text
end

RegisterNetEvent("chat:addMessage", function(raw)
    local line = toLine(raw)
    if not line then return end
    history[#history + 1] = line
    while #history > Config.MaxStored do table.remove(history, 1) end
end)

RegisterNetEvent("chat:clear", function() history = {} end)

-- جواب دستور در خود چت (همان مسیری که open77_admin برای /pos استفاده می‌کند)
local function reply(ok, text)
    print("[nc_chatcopy] " .. text)
    TriggerEvent("open77:command:result", Config.Command, ok, text)
end

RegisterCommand(Config.Command, function(_, args)
    if #history == 0 then return reply(false, L.empty) end
    local n = math.floor(tonumber(args and args[1]) or Config.DefaultCount)
    n = math.max(1, math.min(n, #history))
    local lines = {}
    for i = #history - n + 1, #history do lines[#lines + 1] = history[i] end
    local ok, why = Open77.clipboard.setText(table.concat(lines, "\n"))
    if ok then
        reply(true, L.copied:format(n))
    else
        reply(false, L.failed:format(tostring(why)))
    end
end, false)
