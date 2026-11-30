-- nc_diag: فقط می‌خواند و لاگ می‌کند؛ هیچ چیزی را تغییر نمی‌دهد.
local TAG = "[nc_diag] "
local running = false

local function fmt(v)
    if type(v) ~= "table" then return tostring(v) end
    local parts = {}
    for k, x in pairs(v) do
        parts[#parts + 1] = tostring(k) .. "=" .. (type(x) == "table" and "{...}" or tostring(x))
    end
    return "{" .. table.concat(parts, " ") .. "}"
end

-- چه کسی ورودی را بلاک کرده
local function blocksLine()
    local b, why = Open77.input.blocks()
    if not b then return "blocks=nil(" .. tostring(why) .. ")" end
    local out = {}
    for _, row in ipairs(b.actions or {}) do
        out[#out + 1] = tostring(row.action) .. ":" .. table.concat(row.owners or {}, ",")
    end
    for _, row in ipairs(b.blockAll or {}) do
        out[#out + 1] = "ALL:" .. tostring(row.owner)
    end
    return "blocks=[" .. table.concat(out, " ") .. "]"
end

local function sample(label)
    local okC, captured = pcall(Open77.input.isCaptured)
    local okV, view = pcall(Open77.camera.view)
    local okS, cams = pcall(Open77.camera.cameras)
    local okT, tpp = pcall(Open77.camera.thirdPersonState)
    local fwd = "nil"
    if okV and type(view) == "table" and view.forward then
        fwd = ("%.3f,%.3f,%.3f"):format(view.forward.x or 0, view.forward.y or 0, view.forward.z or 0)
    end
    local camLine = "nil"
    if okS and type(cams) == "table" then
        camLine = ("held=%s holder=%s phase=%s"):format(tostring(cams.held), tostring(cams.holder), tostring(cams.phase))
    end
    local tppLine = "nil"
    if okT and type(tpp) == "table" then
        tppLine = ("style=%s active=%s owned=%s"):format(tostring(tpp.style), tostring(tpp.active), tostring(tpp.owned))
    end
    print(TAG .. label .. " captured=" .. tostring(okC and captured) .. " fwd=" .. fwd
        .. " cam={" .. camLine .. "} tpp={" .. tppLine .. "} " .. blocksLine())
end

local function run(reason)
    if running then return end
    running = true
    CreateThread(function()
        print(TAG .. "start reason=" .. reason .. " (move the mouse now)")
        Wait(Config.StartDelayMs)
        for i = 1, Config.Samples do
            local ok, err = pcall(sample, "#" .. i)
            if not ok then print(TAG .. "sample error: " .. tostring(err)) end
            Wait(Config.SampleEveryMs)
        end
        print(TAG .. "done")
        running = false
    end)
end

AddEventHandler("open77_creator:visibility", function(open)
    if open == true then
        pcall(sample, "creator_open")
    else
        run("creator_closed")
    end
end)

RegisterCommand(Config.Command, function() run("command") end, false)
