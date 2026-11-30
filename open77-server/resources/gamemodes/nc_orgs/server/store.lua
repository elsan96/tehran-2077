-- دیتابیس nc_orgs (MariaDB). همه‌ی مقادیر با پارامتر؛ فقط نام جدول از config در متن SQL می‌آید.
NcOrgsStore = {}
local S = NcOrgsStore

local function tableName(key)
    local name = NcOrgsConfig.Tables[key]
    assert(type(name) == "string" and name:match("^[%a_][%w_]*$"), "invalid table name: " .. tostring(key))
    return name
end

local ORGS, MEMBERS, MENU

-- اجرای یک دستور؛ await در صورت خطا raise می‌کند، پس با pcall
local function run(sql, params)
    local ok, result = pcall(Open77.database.query.await, sql, params or {})
    if not ok then return nil, tostring(result) end
    return result or {}
end

local function transaction(statements)
    local ok, committed, reason = pcall(Open77.database.transaction.await, statements)
    if not ok then return false, tostring(committed) end
    if not committed then return false, tostring(reason) end
    return true
end

function S.createSchema()
    ORGS, MEMBERS, MENU = tableName("Orgs"), tableName("Members"), tableName("Menu")
    local _, err = run(([[
        CREATE TABLE IF NOT EXISTS `%s` (
            id          VARCHAR(32)  NOT NULL PRIMARY KEY,
            kind        VARCHAR(16)  NOT NULL,
            label       VARCHAR(160) NOT NULL,
            owner       VARCHAR(64)  NULL,
            base_x      DOUBLE NULL,
            base_y      DOUBLE NULL,
            base_z      DOUBLE NULL,
            base_yaw    DOUBLE NULL,
            created_at  BIGINT NOT NULL DEFAULT 0,
            INDEX idx_kind (kind)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]]):format(ORGS))
    if err then return false, err end
    _, err = run(([[
        CREATE TABLE IF NOT EXISTS `%s` (
            identifier  VARCHAR(64)  NOT NULL,
            kind        VARCHAR(16)  NOT NULL,
            org_id      VARCHAR(32)  NOT NULL,
            `rank`      TINYINT      NOT NULL DEFAULT 0,
            name        VARCHAR(80)  NOT NULL DEFAULT '',
            joined_at   BIGINT       NOT NULL DEFAULT 0,
            hired_by    VARCHAR(80)  NOT NULL DEFAULT '',
            PRIMARY KEY (identifier, kind),
            INDEX idx_org (org_id, `rank`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]]):format(MEMBERS))
    if err then return false, err end
    _, err = run(([[
        CREATE TABLE IF NOT EXISTS `%s` (
            id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
            org_id      VARCHAR(32)  NOT NULL,
            label       VARCHAR(160) NOT NULL,
            price       BIGINT       NOT NULL,
            created_at  BIGINT       NOT NULL DEFAULT 0,
            INDEX idx_org (org_id)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]]):format(MENU))
    if err then return false, err end
    return true
end

function S.loadOrgs()
    return run(("SELECT id, kind, label, owner, base_x, base_y, base_z, created_at FROM `%s`"):format(ORGS))
end

function S.setBase(id, x, y, z)
    local _, err = run(("UPDATE `%s` SET base_x = ?, base_y = ?, base_z = ? WHERE id = ?"):format(ORGS), { x, y, z, id })
    return err == nil, err
end

function S.clearBase(id)
    local _, err = run(("UPDATE `%s` SET base_x = NULL, base_y = NULL, base_z = NULL WHERE id = ?"):format(ORGS), { id })
    return err == nil, err
end

-- عضویت یک نفر در یک kind (برای عضو آفلاین)
function S.getMember(identifier, kind)
    local rows, err = run(("SELECT org_id, `rank`, name FROM `%s` WHERE identifier = ? AND kind = ?"):format(MEMBERS), { identifier, kind })
    if not rows then return nil, err end
    return rows[1] or false
end

function S.loadMenus()
    return run(("SELECT id, org_id, label, price FROM `%s` ORDER BY id ASC"):format(MENU))
end

-- افزودن کالا؛ شناسه‌ی جدید را برمی‌گرداند
function S.menuAdd(orgId, label, price, now)
    local ok, result = pcall(Open77.database.insert.await,
        ("INSERT INTO `%s` (org_id, label, price, created_at) VALUES (?, ?, ?, ?)"):format(MENU),
        { orgId, label, price, now })
    if not ok then return nil, tostring(result) end
    return math.tointeger(result)
end

function S.menuUpdate(id, orgId, label, price)
    local _, err = run(("UPDATE `%s` SET label = ?, price = ? WHERE id = ? AND org_id = ?"):format(MENU), { label, price, id, orgId })
    return err == nil, err
end

function S.menuDelete(id, orgId)
    local _, err = run(("DELETE FROM `%s` WHERE id = ? AND org_id = ?"):format(MENU), { id, orgId })
    return err == nil, err
end

function S.loadMember(identifier)
    return run(("SELECT kind, org_id, `rank` FROM `%s` WHERE identifier = ?"):format(MEMBERS), { identifier })
end

function S.listMembers(orgId)
    return run(("SELECT identifier, `rank`, name FROM `%s` WHERE org_id = ? ORDER BY `rank` DESC, name ASC"):format(MEMBERS), { orgId })
end

function S.countMembers()
    return run(("SELECT org_id, COUNT(*) AS n FROM `%s` GROUP BY org_id"):format(MEMBERS))
end

function S.createOrg(id, kind, label, now)
    local _, err = run(("INSERT INTO `%s` (id, kind, label, created_at) VALUES (?, ?, ?, ?)"):format(ORGS), { id, kind, label, now })
    return err == nil, err
end

-- حذف سازمان، اعضا و منو با هم
function S.deleteOrg(id)
    return transaction({
        { query = ("DELETE FROM `%s` WHERE org_id = ?"):format(MEMBERS), values = { id } },
        { query = ("DELETE FROM `%s` WHERE org_id = ?"):format(MENU), values = { id } },
        { query = ("DELETE FROM `%s` WHERE id = ?"):format(ORGS), values = { id } },
    })
end

-- افزودن یا جایگزینی عضویت (یک نفر در هر kind فقط یک ردیف دارد)
function S.upsertMember(identifier, kind, orgId, rank, name, now, by)
    local _, err = run(([[
        INSERT INTO `%s` (identifier, kind, org_id, `rank`, name, joined_at, hired_by)
        VALUES (?, ?, ?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE org_id = VALUES(org_id), `rank` = VALUES(`rank`), name = VALUES(name),
            joined_at = VALUES(joined_at), hired_by = VALUES(hired_by)
    ]]):format(MEMBERS), { identifier, kind, orgId, rank, name, now, by })
    return err == nil, err
end

function S.setRank(identifier, kind, rank)
    local _, err = run(("UPDATE `%s` SET `rank` = ? WHERE identifier = ? AND kind = ?"):format(MEMBERS), { rank, identifier, kind })
    return err == nil, err
end

function S.setName(identifier, name)
    run(("UPDATE `%s` SET name = ? WHERE identifier = ?"):format(MEMBERS), { name, identifier })
end

function S.removeMember(identifier, kind)
    local _, err = run(("DELETE FROM `%s` WHERE identifier = ? AND kind = ?"):format(MEMBERS), { identifier, kind })
    return err == nil, err
end

-- مالک جدید: اونر قبلی (هرکه باشد) یک رتبه پایین، نفر جدید اونر، و ستون owner در یک تراکنش
function S.setOwner(orgId, kind, ownerRank, identifier, name, now, by)
    return transaction({
        { query = ("UPDATE `%s` SET `rank` = ? WHERE org_id = ? AND `rank` = ?"):format(MEMBERS),
          values = { ownerRank - 1, orgId, ownerRank } },
        { query = ([[
            INSERT INTO `%s` (identifier, kind, org_id, `rank`, name, joined_at, hired_by)
            VALUES (?, ?, ?, ?, ?, ?, ?)
            ON DUPLICATE KEY UPDATE org_id = VALUES(org_id), `rank` = VALUES(`rank`), name = VALUES(name)
          ]]):format(MEMBERS), values = { identifier, kind, orgId, ownerRank, name, now, by } },
        { query = ("UPDATE `%s` SET owner = ? WHERE id = ?"):format(ORGS), values = { identifier, orgId } },
    })
end
