-- دستورهای چت nc_orgs: /biz، /gang و /orgadmin
local O = NcOrgs
local C = NcOrgsConfig
local S = NcOrgsStore
local T = NcOrgsT
local tell = NcOrgsTell

local function reply(source, ok, text)
    if text then tell(source, text) end
end

---------------------------------------------------------------------------
-- /biz و /gang
---------------------------------------------------------------------------

local actions = {}

function actions.info(source, kind, m)
    local org = O.orgs[m.org]
    tell(source, T("info_line", O.kindLabel(kind), org.label, O.rankLabel(kind, m.rank)))
    if O.kind(kind).isJob then
        tell(source, T("info_duty", O.duty[source] and T("on") or T("off"),
            NcOrgsMoney(O.salaryFor(m.org, kind, m.rank)), C.Payroll.intervalMinutes))
    end
    tell(source, org.base and T("info_base") or T("info_no_base"))
    tell(source, T("help_" .. kind, O.kind(kind).command))
end

function actions.members(source, kind, m)
    if not O.can(kind, m, "members") then return tell(source, T("rank_too_low")) end
    local rows, err = S.listMembers(m.org)
    if not rows then return tell(source, T("store_error", err)) end
    tell(source, T("members_header", O.orgs[m.org].label, #rows))
    for _, row in ipairs(rows) do
        local online = O.onlineBySubject(row.identifier)
        local status = online and T("online", online) or T("offline")
        if online and O.duty[online] then status = status .. " " .. T("on_duty_tag") end
        tell(source, T("members_line", row.name ~= "" and row.name or "?",
            O.rankLabel(kind, math.tointeger(row.rank) or 0), status))
    end
end

-- عضو آنلاین با شناسه‌ی پلیر -> subject
local function subjectArg(source, arg)
    local target = O.toPlayerId(arg)
    if not target then return nil, T("bad_player_id") end
    local p = O.players[target]
    if not p then return nil, T("player_not_loaded") end
    return p.subject
end

function actions.hire(source, kind, m, args)
    local target = O.toPlayerId(args[2])
    if not target then return tell(source, T("bad_player_id")) end
    reply(source, O.hire(source, kind, m, target))
end

function actions.fire(source, kind, m, args)
    local subject, why = subjectArg(source, args[2])
    if not subject then return tell(source, why) end
    reply(source, O.fire(source, kind, m, subject))
end

function actions.promote(source, kind, m, args)
    local subject, why = subjectArg(source, args[2])
    if not subject then return tell(source, why) end
    reply(source, O.changeRank(source, kind, m, subject, 1))
end

function actions.demote(source, kind, m, args)
    local subject, why = subjectArg(source, args[2])
    if not subject then return tell(source, why) end
    reply(source, O.changeRank(source, kind, m, subject, -1))
end

function actions.leave(source, kind, m) reply(source, O.leave(source, kind, m)) end
function actions.duty(source, kind, m) reply(source, O.toggleDuty(source, kind, m)) end

function actions.transfer(source, kind, m, args)
    local target = O.toPlayerId(args[2])
    if not target then return tell(source, T("bad_player_id")) end
    reply(source, O.transfer(source, kind, m, target))
end

function actions.balance(source, kind, m)
    if not O.can(kind, m, "balance") then return tell(source, T("rank_too_low")) end
    local balance, why = O.balance(m.org)
    if not balance then return tell(source, O.moneyError(why)) end
    tell(source, T("balance", O.orgs[m.org].label, NcOrgsMoney(balance)))
end

function actions.deposit(source, kind, m, args) reply(source, O.deposit(source, kind, m, args[2], args[3])) end
function actions.withdraw(source, kind, m, args) reply(source, O.withdraw(source, kind, m, args[2], args[3])) end

local rateClass = {
    info = "info", members = "info",
    hire = "manage", fire = "manage", promote = "manage", demote = "manage", leave = "manage", transfer = "manage",
    duty = "duty",
    balance = "money", deposit = "money", withdraw = "money",
}

local function playerCommand(kind, source, args)
    if source == 0 then return print(T("run_from_game")) end
    local sub = string.lower(args[1] or "info")
    local action = actions[sub]
    if not action then return tell(source, T("help_" .. kind, O.kind(kind).command)) end
    if not O.storeReady or not O.players[source] then return tell(source, T("not_ready")) end
    if not O.allowed(source, rateClass[sub] or "info") then return tell(source, T("rate_limited")) end
    local m = O.membership(source, kind)
    if not m or not O.orgs[m.org] then return tell(source, T("no_membership", O.kindLabel(kind))) end
    action(source, kind, m, args)
end

for kind, kc in pairs(C.Kinds) do
    RegisterCommand(kc.command, function(source, args)
        CreateThread(function() playerCommand(kind, source, args) end)
    end, false)
end

---------------------------------------------------------------------------
-- /orgadmin (ACL command.orgadmin؛ کنسول همیشه مجاز)
---------------------------------------------------------------------------

local admin = {}

local function actorId(source) return source > 0 and source or nil end
local function adminTag(source)
    if source > 0 and O.players[source] then return "admin:" .. O.players[source].subject end
    return "console"
end

local function joinLabel(args, from)
    local parts = {}
    for i = from, args.n or #args do parts[#parts + 1] = args[i] end
    return (table.concat(parts, " "):gsub('^"', ""):gsub('"$', ""))
end

local function orgArg(source, value)
    local id = value and string.lower(value)
    local org = id and O.orgs[id]
    if not org then tell(source, T("admin_unknown", tostring(id))) end
    return org
end

function admin.create(source, args)
    local kind = args[2] and string.lower(args[2])
    local id = args[3] and string.lower(args[3])
    if not kind or not O.kind(kind) or not id then return tell(source, T("admin_usage")) end
    if #id > C.IdMaxLength or not id:match(C.IdPattern) then return tell(source, T("admin_bad_id", C.IdMaxLength)) end
    local label = O.validLabel(joinLabel(args, 4), C.LabelMaxLength)
    if not label then return tell(source, T("admin_bad_label", C.LabelMaxLength)) end
    if O.orgs[id] then return tell(source, T("admin_exists", id)) end
    local ok, err = S.createOrg(id, kind, label, O.now())
    if not ok then return tell(source, T("store_error", err)) end
    O.orgs[id] = { id = id, kind = kind, label = label, createdAt = O.now() }
    O.menus[id] = {}
    tell(source, T("admin_created", O.kindLabel(kind), label, id))
    O.log("org_create", actorId(source), nil, { org = id, kind = kind })
end

function admin.delete(source, args)
    local org = orgArg(source, args[2])
    if not org then return end
    local balance = O.balance(org.id)
    local ok, err = S.deleteOrg(org.id)
    if not ok then return tell(source, T("store_error", err)) end
    O.orgs[org.id] = nil
    O.menus[org.id] = nil
    O.pushMapPins(-1)
    for pid, p in pairs(O.players) do
        if p[org.kind] and p[org.kind].org == org.id then
            O.applyMembership(pid, org.kind, nil, nil)
            tell(pid, T("org_deleted", org.label))
        end
    end
    tell(source, T("admin_deleted", org.label, NcOrgsMoney(balance or 0), O.societyOf(org.id)))
    O.log("org_delete", actorId(source), balance, { org = org.id })
end

function admin.setowner(source, args)
    local org = orgArg(source, args[2])
    if not org then return end
    local target = O.toPlayerId(args[3])
    local t = target and O.players[target]
    if not t then return tell(source, T("player_not_loaded")) end
    local kc = O.kind(org.kind)
    local current = t[org.kind]
    if current and current.org ~= org.id then return tell(source, T("already_member", O.kindLabel(org.kind))) end
    local job = kc.isJob and O.govJobOf(target)
    if job then return tell(source, T("target_has_gov_job", job)) end
    local ok, err = S.setOwner(org.id, org.kind, kc.ownerRank, t.subject, t.name, O.now(), adminTag(source))
    if not ok then return tell(source, T("store_error", err)) end
    org.owner = t.subject
    for pid, p in pairs(O.players) do
        local m = p[org.kind]
        if pid ~= target and m and m.org == org.id and m.rank >= kc.ownerRank then
            O.applyMembership(pid, org.kind, org.id, kc.ownerRank - 1)
        end
    end
    O.applyMembership(target, org.kind, org.id, kc.ownerRank)
    tell(source, T("admin_owner_set", org.label, t.name))
    tell(target, T("transfer_target", org.label))
    O.log("org_setowner", actorId(source), nil, { org = org.id, target = t.subject })
end

function admin.setmember(source, args)
    local target = O.toPlayerId(args[2])
    local t = target and O.players[target]
    if not t then return tell(source, T("player_not_loaded")) end
    local id = args[3] and string.lower(args[3])
    if id == "none" then
        local kind = args[4] and string.lower(args[4])
        if not kind or not O.kind(kind) then return tell(source, T("admin_usage")) end
        local m = t[kind]
        if not m then return tell(source, T("no_membership", O.kindLabel(kind))) end
        if m.rank >= O.kind(kind).ownerRank then return tell(source, T("admin_owner_first")) end
        local ok, err = S.removeMember(t.subject, kind)
        if not ok then return tell(source, T("store_error", err)) end
        O.applyMembership(target, kind, nil, nil)
        tell(source, T("admin_member_removed", t.name, O.kindLabel(kind)))
        tell(target, T("fired_target", O.orgs[m.org] and O.orgs[m.org].label or m.org))
        return
    end
    local org = orgArg(source, id)
    if not org then return end
    local kc = O.kind(org.kind)
    local rank = math.tointeger(tonumber(args[4] or "0"))
    if not rank or rank < 0 or rank >= kc.ownerRank then return tell(source, T("admin_bad_rank", kc.ownerRank - 1)) end
    local current = t[org.kind]
    if current and current.rank >= kc.ownerRank then return tell(source, T("admin_owner_first")) end
    local job = kc.isJob and O.govJobOf(target)
    if job then return tell(source, T("target_has_gov_job", job)) end
    local ok, err = S.upsertMember(t.subject, org.kind, org.id, rank, t.name, O.now(), adminTag(source))
    if not ok then return tell(source, T("store_error", err)) end
    O.applyMembership(target, org.kind, org.id, rank)
    tell(source, T("admin_member_set", t.name, org.label, O.rankLabel(org.kind, rank)))
    tell(target, T("hired_target", org.label, O.rankLabel(org.kind, rank), kc.command))
    O.log("org_setmember", actorId(source), nil, { org = org.id, target = t.subject, rank = rank })
end

-- بیس = جایی که ادمین ایستاده
function admin.setbase(source, args)
    if source == 0 then return tell(source, T("run_from_game")) end
    local org = orgArg(source, args[2])
    if not org then return end
    local pos = Open77.players.position(source)
    if type(pos) ~= "table" or type(pos.x) ~= "number" then return tell(source, T("position_unavailable")) end
    local base = { x = pos.x, y = pos.y, z = pos.z }
    local ok, err = S.setBase(org.id, base.x, base.y, base.z)
    if not ok then return tell(source, T("store_error", err)) end
    org.base = base
    O.pushBasesForOrg(org.id)
    tell(source, T("admin_base_set", org.label, base.x, base.y, base.z))
    O.log("org_setbase", actorId(source), nil, { org = org.id, x = base.x, y = base.y, z = base.z })
end

function admin.clearbase(source, args)
    local org = orgArg(source, args[2])
    if not org then return end
    local ok, err = S.clearBase(org.id)
    if not ok then return tell(source, T("store_error", err)) end
    org.base = nil
    O.pushBasesForOrg(org.id)
    tell(source, T("admin_base_cleared", org.label))
end

function admin.list(source)
    local counts = {}
    for _, row in ipairs(S.countMembers() or {}) do counts[row.org_id] = math.tointeger(row.n) or 0 end
    local any = false
    for id, org in pairs(O.orgs) do
        any = true
        tell(source, T("admin_list_line", id, O.kindLabel(org.kind), org.label, counts[id] or 0,
            org.base and T("admin_has_base") or T("admin_no_base")))
    end
    if not any then tell(source, T("admin_list_empty")) end
end

RegisterCommand("orgadmin", function(source, args)
    CreateThread(function()
        if not O.storeReady then return tell(source, T("not_ready")) end
        local fn = admin[string.lower(args[1] or "")]
        if not fn then return tell(source, T("admin_usage")) end
        fn(source, args)
    end)
end, true)
