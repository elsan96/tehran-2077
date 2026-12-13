-- پنل کاردیلر و گاراژ عمومی (WebUI). کلاینت فقط نشان می‌دهد؛ همه‌ی چک‌ها اینجاست.
local V = NcVeh
local C = NcVehConfig
local S = NcVehStore
local T = NcVehT

V.sessions = {}   -- [playerId] = { point = id }

local function uiStrings()
    local ui = {}
    for key in pairs(NcVehLocales[C.FallbackLocale] or {}) do
        if key:sub(1, 3) == "ui_" then ui[key:sub(4)] = T(key) end
    end
    return ui
end

---------------------------------------------------------------------------
-- داده‌ی پنل
---------------------------------------------------------------------------

local function dealerData(pid)
    local catalog = {}
    for i, item in ipairs(C.Catalog) do
        catalog[i] = { index = i, label = item.label, class = item.class, price = item.price, priceText = NcVehMoney(item.price) }
    end
    local targets = { { id = "self", label = T("ui_for_self") } }
    for _, kind in ipairs({ "business", "gang" }) do
        local org = V.orgOf(pid, kind)
        if org and org.isOwner then targets[#targets + 1] = { id = kind, label = org.label } end
    end
    return { mode = "dealer", catalog = catalog, targets = targets }
end

local function garageData(pid, point)
    local subject = V.subjectOf(pid)
    local list = {}
    for plate, veh in pairs(V.vehicles) do
        if veh.ownerKind == "player" and veh.ownerId == subject and veh.state ~= "pending" then
            list[#list + 1] = { plate = plate, label = veh.label, state = veh.state, stateLabel = T("state_" .. veh.state),
                canTakeOut = veh.state == "stored" }
        end
    end
    table.sort(list, function(a, b) return a.plate < b.plate end)
    local storable = V.storableNear(pid, point, function(v) return v.ownerKind == "player" and v.ownerId == subject end)
    return { mode = "garage", vehicles = list, canStore = storable ~= nil }
end

---------------------------------------------------------------------------
-- گاراژ سازمان
---------------------------------------------------------------------------

-- عضویت بازیکن در سازمان صاحب گاراژ: org (از nc_orgs) | nil
local function memberOf(pid, point)
    local okInfo, info = pcall(function() return exports.nc_orgs:orgInfo(point.ref) end)
    if not okInfo or type(info) ~= "table" then return nil end
    local org = V.orgOf(pid, info.kind)
    if not org or org.id ~= point.ref then return nil end
    org.kind = info.kind
    return org
end

local function isDesigner(org)
    return org.rank >= (C.DesignRank[org.kind] or math.huge)
end

local function rankLabels(kind)
    local ok, list = pcall(function() return exports.nc_orgs:rankLabels(kind) end)
    local out = {}
    for _, r in ipairs(ok and type(list) == "table" and list or {}) do out[r.rank] = r.label end
    return out
end

-- ماشین سازمان بیرون و نزدیک گاراژ (برای پارک یا طراحی)
local function orgCarNear(point, plate)
    local id = V.out[plate]
    if not id then return nil end
    local car = Open77.vehicles.get(id)
    if not car or not car.position then return nil end
    local metres = Open77.players.distance(car.position, point.pos)
    if not metres or metres > C.Reach.store then return nil end
    return id, car
end

local function hexOf(c)
    if type(c) ~= "table" then return "#000000" end
    local r, g, b = tonumber(c.r or c[1]) or 0, tonumber(c.g or c[2]) or 0, tonumber(c.b or c[3]) or 0
    return ("#%02x%02x%02x"):format(math.floor(r), math.floor(g), math.floor(b))
end

-- وضعیت فعلی ظاهر یک ماشین برای پنل طراحی
local function designOf(id)
    local props = Open77.vehicles.getProperties(id) or {}
    local paint, visual = props.paint or {}, props.visual or {}
    local profiles = {}
    for _, p in ipairs(Open77.vehicles.listPaintProfiles(id) or {}) do
        profiles[#profiles + 1] = { id = p.id, label = p.label or p.id }
    end
    local neon = visual.neon or {}
    return {
        primary = hexOf(paint.primary), secondary = hexOf(paint.secondary),
        profile = visual.profile or "", profiles = profiles,
        neonOn = neon.enabled == true, neonColor = hexOf(neon.color or { 0, 229, 255 }),
        tint = math.tointeger(visual.tint) or 0, plateText = visual.plate or "",
    }
end

local function orgGarageData(pid, point)
    local org = memberOf(pid, point)
    if not org then return nil end
    local designer = isDesigner(org)
    local labels = rankLabels(org.kind)
    local list, storable, designable = {}, false, {}
    for plate, veh in pairs(V.vehicles) do
        if veh.ownerKind == "org" and veh.ownerId == org.id and veh.state ~= "pending" then
            local allowed = org.rank >= (veh.minRank or 0)
            if allowed or designer then
                list[#list + 1] = {
                    plate = plate, label = veh.label, state = veh.state, stateLabel = T("state_" .. veh.state),
                    minRank = veh.minRank or 0, minRankLabel = labels[veh.minRank or 0] or tostring(veh.minRank),
                    canTakeOut = allowed and veh.state == "stored",
                }
            end
            if veh.state == "out" and orgCarNear(point, plate) then
                if allowed then storable = true end
                if designer then designable[#designable + 1] = { plate = plate, label = veh.label } end
            end
        end
    end
    table.sort(list, function(a, b) return a.plate < b.plate end)
    local ranks = {}
    for r = 0, #labels do if labels[r] then ranks[#ranks + 1] = { rank = r, label = labels[r] } end end
    return { mode = "orggarage", orgLabel = org.label, designer = designer, vehicles = list,
        canStore = storable, designable = designable, ranks = ranks }
end

local function send(pid, toast, ok, extra)
    local sess = V.sessions[pid]
    local point = sess and V.points[sess.point]
    if not point then return end
    local data
    if point.kind == "dealer" then data = dealerData(pid)
    elseif point.kind == "orggarage" then data = orgGarageData(pid, point)
    else data = garageData(pid, point) end
    if not data then return end
    if extra then for k, v in pairs(extra) do data[k] = v end end
    data.ui = uiStrings()
    data.toast, data.toastOk = toast, ok
    TriggerClientEvent("nc_vehicles:panel", pid, data)
end

local function close(pid, text)
    V.sessions[pid] = nil
    TriggerClientEvent("nc_vehicles:panelClose", pid)
    if text then NcVehTell(pid, text) end
end

---------------------------------------------------------------------------
-- خرید
---------------------------------------------------------------------------

local function buy(pid, payload)
    local item = C.Catalog[math.tointeger(tonumber(payload.index)) or 0]
    if not item then return false, T("buy_unknown_model") end
    local subject = V.subjectOf(pid)
    if not subject then return false, T("not_ready") end

    local ownerKind, ownerId, org = "player", subject, nil
    local target = payload.target
    if target == "business" or target == "gang" then
        org = V.orgOf(pid, target)
        if not org or not org.isOwner then
            return false, T("buy_not_owner", org and org.label or T("ui_for"))
        end
        ownerKind, ownerId = "org", org.id
    elseif target ~= "self" then
        return false, T("buy_bad_payer")
    end

    local from
    if payload.payer == "bank" or payload.payer == "cash" then
        from = { player = pid, wallet = payload.payer }
    elseif payload.payer == "org" and org then
        from = { society = org.society }
    else
        return false, T("buy_bad_payer")
    end

    -- اول پلاک رزرو، بعد پرداخت؛ اگر پرداخت نشد ردیف پاک می‌شود
    local plate
    for _ = 1, C.Plate.tries do
        local candidate = V.randomPlate()
        if not V.vehicles[candidate] and S.insertPending(candidate, item.record, item.label, ownerKind, ownerId, item.price, V.now()) then
            plate = candidate
            break
        end
    end
    if not plate then return false, T("buy_no_plate") end

    local receipt, why = V.economy("pay", {
        opId = V.nextOpId("buy", subject),
        from = from,
        to = { society = C.DealerSociety },
        amount = item.price,
        reason = "nc_vehicles:buy:" .. plate,
    })
    if not receipt then
        S.delete(plate)
        return false, V.moneyError(why)
    end
    local saved, err = S.setState(plate, "stored", V.now())
    if not saved then
        print(("[nc_vehicles] PAID but state not saved for %s: %s"):format(plate, tostring(err)))
    end
    V.vehicles[plate] = { plate = plate, record = item.record, label = item.label, ownerKind = ownerKind,
        ownerId = ownerId, minRank = 0, state = "stored" }
    V.log("veh_buy", pid, item.price, { plate = plate, record = item.record, owner = ownerKind .. ":" .. ownerId, payer = payload.payer })
    print(("[nc_vehicles] player %d bought %s plate=%s owner=%s:%s payer=%s"):format(pid, item.record, plate, ownerKind, ownerId, payload.payer))
    if org then return true, T("buy_done_org", item.label, org.label, plate, org.label) end
    return true, T("buy_done_self", item.label, plate)
end

---------------------------------------------------------------------------
-- گاراژ عمومی
---------------------------------------------------------------------------

local function takeOut(pid, point, payload)
    local veh = type(payload.plate) == "string" and V.vehicles[payload.plate]
    if not veh or veh.ownerKind ~= "player" or veh.ownerId ~= V.subjectOf(pid) then return false, T("not_your_vehicle") end
    if veh.state ~= "stored" then return false, T("veh_not_stored") end
    return V.spawnAt(pid, veh, point)
end

local function storeHere(pid, point)
    local subject = V.subjectOf(pid)
    local veh, id, car = V.storableNear(pid, point, function(v) return v.ownerKind == "player" and v.ownerId == subject end)
    if not veh then return false, T("store_none") end
    return V.store(pid, veh, id, car)
end

---------------------------------------------------------------------------
-- کارهای گاراژ سازمان
---------------------------------------------------------------------------

local function orgVehicle(org, plate)
    local veh = type(plate) == "string" and V.vehicles[plate]
    if not veh or veh.ownerKind ~= "org" or veh.ownerId ~= org.id then return nil end
    return veh
end

local function validColor(v)
    return type(v) == "string" and v:match("^#%x%x%x%x%x%x$") ~= nil
end

local orgActions = {}

function orgActions.takeOut(pid, point, org, a)
    local veh = orgVehicle(org, a.plate)
    if not veh then return false, T("not_your_vehicle") end
    if org.rank < (veh.minRank or 0) then return false, T("rank_too_low") end
    if veh.state ~= "stored" then return false, T("veh_not_stored") end
    return V.spawnAt(pid, veh, point)
end

function orgActions.store(pid, point, org)
    local veh, id, car = V.storableNear(pid, point, function(v)
        return v.ownerKind == "org" and v.ownerId == org.id and org.rank >= (v.minRank or 0)
    end)
    if not veh then return false, T("store_none") end
    return V.store(pid, veh, id, car)
end

function orgActions.setMinRank(pid, point, org, a)
    if not isDesigner(org) then return false, T("rank_too_low") end
    local veh = orgVehicle(org, a.plate)
    local rank = math.tointeger(tonumber(a.rank))
    if not veh then return false, T("not_your_vehicle") end
    if not rank or rank < 0 or rank > org.rank then return false, T("bad_rank") end
    local ok, err = S.setMinRank(veh.plate, rank, V.now())
    if not ok then return false, T("store_error", err) end
    veh.minRank = rank
    if V.out[veh.plate] then V.applyLocks(veh.plate) end
    V.log("veh_minrank", pid, nil, { plate = veh.plate, rank = rank })
    return true, T("min_rank_set", veh.label, rankLabels(org.kind)[rank] or tostring(rank))
end

function orgActions.rename(pid, point, org, a)
    if not isDesigner(org) then return false, T("rank_too_low") end
    local veh = orgVehicle(org, a.plate)
    if not veh then return false, T("not_your_vehicle") end
    local label = type(a.label) == "string" and a.label:gsub("^%s+", ""):gsub("%s+$", "") or ""
    local len = utf8.len(label)
    if not len or len < 1 or len > C.VehicleLabelMax or label:find("[%c<>]") then
        return false, T("bad_label", C.VehicleLabelMax)
    end
    local ok, err = S.setLabel(veh.plate, label, V.now())
    if not ok then return false, T("store_error", err) end
    veh.label = label
    return true, T("renamed", label)
end

-- پنل طراحی برای ماشین بیرونِ نزدیک گاراژ
function orgActions.designOpen(pid, point, org, a)
    if not isDesigner(org) then return false, T("rank_too_low") end
    local veh = orgVehicle(org, a.plate)
    local id = veh and orgCarNear(point, veh.plate)
    if not id then return false, T("design_bring_car") end
    return true, nil, { design = designOf(id), designPlate = veh.plate, designLabel = veh.label }
end

-- اعمال طراحی روی ماشین واقعی (همه می‌بینند) و ذخیره در دیتابیس
function orgActions.design(pid, point, org, a)
    if not isDesigner(org) then return false, T("rank_too_low") end
    local veh = orgVehicle(org, a.plate)
    local id = veh and orgCarNear(point, veh.plate)
    if not id then return false, T("design_bring_car") end
    if not validColor(a.primary) or not validColor(a.secondary) or not validColor(a.neonColor) then
        return false, T("design_bad_value")
    end
    local tint = math.tointeger(tonumber(a.tint))
    if not tint or tint < 0 or tint > C.Design.tintMax then return false, T("design_bad_value") end
    local plateText = type(a.plateText) == "string" and a.plateText:upper():gsub("^%s+", ""):gsub("%s+$", "") or ""
    if plateText ~= "" and (#plateText > C.Design.plateMax or not plateText:match("^[A-Z0-9 %-]+$") or plateText:find("  ")) then
        return false, T("design_bad_plate", C.Design.plateMax)
    end
    local refused = {}
    local function try(name, ok, why)
        if not ok then refused[#refused + 1] = name .. ":" .. tostring(why) end
    end
    -- اول رنگ، بعد لیوری (رنگ‌کردن لیوری را پاک می‌کند)
    try("paint", Open77.vehicles.setPaint(id, { primary = a.primary, secondary = a.secondary }))
    local profile = type(a.profile) == "string" and a.profile ~= "" and a.profile or nil
    if profile then try("livery", Open77.vehicles.setPaintProfile(id, profile)) end
    try("neon", Open77.vehicles.setNeon(id, { enabled = a.neonOn == true, color = a.neonColor, intensity = C.Design.neonIntensity }))
    try("tint", Open77.vehicles.setWindowTint(id, tint))
    try("plate", Open77.vehicles.setPlate(id, plateText ~= "" and plateText or nil))
    local props = Open77.vehicles.getProperties(id)
    local saved, err = S.saveProps(veh.plate, type(props) == "table" and json.encode(props) or "", V.now())
    if not saved then return false, T("store_error", err) end
    V.log("veh_design", pid, nil, { plate = veh.plate, refused = refused })
    print(("[nc_vehicles] %s designed by player %d%s"):format(veh.plate, pid,
        #refused > 0 and (" refused=" .. table.concat(refused, ",")) or ""))
    local extra = { design = designOf(id), designPlate = veh.plate, designLabel = veh.label }
    if #refused > 0 then return false, T("design_partial", table.concat(refused, "، ")), extra end
    return true, T("design_saved", veh.label), extra
end

local orgRate = { takeOut = "garage", store = "garage", setMinRank = "manage", rename = "manage", designOpen = "design", design = "design" }

---------------------------------------------------------------------------
-- eventهای شبکه
---------------------------------------------------------------------------

RegisterNetEvent("nc_vehicles:open", function(pointId)
    local pid = V.toPlayerId(source)
    if not pid or not V.ready then return end
    CreateThread(function()
        if not V.allowed(pid, "open") then return NcVehTell(pid, T("rate_limited")) end
        local point = type(pointId) == "string" and V.points[pointId]
        if not point or (point.kind ~= "dealer" and point.kind ~= "garage" and point.kind ~= "orggarage") then return end
        if not V.nearPoint(pid, point, C.Reach.open) then return NcVehTell(pid, T("too_far")) end
        if point.kind == "orggarage" and not memberOf(pid, point) then return NcVehTell(pid, T("not_member")) end
        V.sessions[pid] = { point = point.id }
        send(pid)
    end)
end)

RegisterNetEvent("nc_vehicles:panelClosed", function()
    local pid = V.toPlayerId(source)
    if pid then V.sessions[pid] = nil end
end)

RegisterNetEvent("nc_vehicles:action", function(payload)
    local pid = V.toPlayerId(source)
    if not pid or type(payload) ~= "table" then return end
    local sess = V.sessions[pid]
    local point = sess and V.points[sess.point]
    if not point then return end
    CreateThread(function()
        if not V.nearPoint(pid, point, C.Reach.action) then return close(pid, T("too_far")) end
        local ok, text
        if point.kind == "dealer" and payload.action == "buy" then
            if not V.allowed(pid, "buy") then return send(pid, T("rate_limited"), false) end
            ok, text = buy(pid, payload)
        elseif point.kind == "garage" and (payload.action == "takeOut" or payload.action == "store") then
            if not V.allowed(pid, "garage") then return send(pid, T("rate_limited"), false) end
            if payload.action == "takeOut" then ok, text = takeOut(pid, point, payload)
            else ok, text = storeHere(pid, point) end
            -- ماشین بیرون آمد: پنل بسته شود تا بازیکن سوار شود
            if ok and payload.action == "takeOut" then return close(pid, text) end
        elseif point.kind == "orggarage" and type(payload.action) == "string" and orgActions[payload.action] then
            local org = memberOf(pid, point)
            if not org then return close(pid, T("not_member")) end
            if not V.allowed(pid, orgRate[payload.action]) then return send(pid, T("rate_limited"), false) end
            local extra
            ok, text, extra = orgActions[payload.action](pid, point, org, payload)
            if ok and payload.action == "takeOut" then return close(pid, text) end
            return send(pid, text, ok, extra)
        else
            return
        end
        send(pid, text, ok)
    end)
end)

---------------------------------------------------------------------------
-- پارک با E روی جای خروج گاراژ سازمان (بدون پنل)
---------------------------------------------------------------------------

local parking = {}   -- [plate] = true (جلوی دو بار زدن E هم‌زمان)

local function distance(a, b)
    local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- ماشین سازمان روی جای خروج: اول ماشینی که بازیکن تویش نشسته، بعد نزدیک‌ترین
local function parkCandidate(pid, point, org)
    local spot, reach = point.spawn, C.Reach.park
    local function usable(plate)
        local veh = plate and V.vehicles[plate]
        return veh and veh.ownerKind == "org" and veh.ownerId == org.id and org.rank >= (veh.minRank or 0) and veh or nil
    end
    local seat = Open77.vehicles.getPlayerSeat(pid)
    if type(seat) == "table" and seat.vehicleId ~= nil then
        local id = math.tointeger(tonumber(seat.vehicleId))
        local veh = id and usable(V.byId[id])
        local car = veh and Open77.vehicles.get(id)
        if car and car.position and distance(car.position, spot) <= reach then return veh, id end
    end
    local best, bestId, bestMetres
    for plate, id in pairs(V.out) do
        local veh = usable(plate)
        local car = veh and Open77.vehicles.get(id)
        if car and car.position then
            local metres = distance(car.position, spot)
            if metres <= reach and (not bestMetres or metres < bestMetres) then best, bestId, bestMetres = veh, id, metres end
        end
    end
    return best, bestId
end

-- همه پیاده شوند و تا خالی شدن ماشین صبر شود
local function emptyVehicle(id)
    local car = Open77.vehicles.get(id)
    if not car then return nil end
    if not car.occupants or next(car.occupants) == nil then return car end
    for _, o in pairs(car.occupants) do
        local who = math.tointeger(tonumber(type(o) == "table" and o.playerId or o))
        if who then pcall(Open77.vehicles.forcePlayerOutOfVehicle, who, id) end
    end
    local waited = 0
    while waited < C.Park.ejectWaitMs do
        Wait(C.Park.pollMs)
        waited = waited + C.Park.pollMs
        car = Open77.vehicles.get(id)
        if not car then return nil end
        if not car.occupants or next(car.occupants) == nil then
            Wait(C.Park.settleMs)
            return Open77.vehicles.get(id)
        end
    end
    return car
end

RegisterNetEvent("nc_vehicles:park", function(pointId)
    local pid = V.toPlayerId(source)
    if not pid or not V.ready then return end
    CreateThread(function()
        if not V.allowed(pid, "park") then return NcVehTell(pid, T("rate_limited")) end
        local point = type(pointId) == "string" and V.points[pointId]
        if not point or point.kind ~= "orggarage" or not point.spawn then return end
        local org = memberOf(pid, point)
        if not org then return NcVehTell(pid, T("not_member")) end
        local metres = Open77.players.distance(pid, point.spawn)
        if not metres or metres > C.Reach.park then return NcVehTell(pid, T("too_far")) end
        local veh, id = parkCandidate(pid, point, org)
        if not veh then return NcVehTell(pid, T("park_none")) end
        if parking[veh.plate] then return end
        parking[veh.plate] = true
        local car = emptyVehicle(id)
        local ok, text
        if not car or V.out[veh.plate] ~= id then
            ok, text = false, T("park_none")
        else
            ok, text = V.store(pid, veh, id, car)
        end
        parking[veh.plate] = nil
        NcVehTell(pid, text)
        if ok then print(("[nc_vehicles] %s parked at %s by player %d"):format(veh.plate, point.id, pid)) end
    end)
end)
