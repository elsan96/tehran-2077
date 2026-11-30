-- دیتابیس nc_vehicles (MariaDB). مقادیر همیشه با پارامتر؛ فقط نام جدول از config.
NcVehStore = {}
local S = NcVehStore
local VEH, PTS

local function tableName(key)
    local name = NcVehConfig.Tables[key]
    assert(type(name) == "string" and name:match("^[%a_][%w_]*$"), "invalid table name: " .. tostring(key))
    return name
end

local function run(sql, params)
    local ok, result = pcall(Open77.database.query.await, sql, params or {})
    if not ok then return nil, tostring(result) end
    return result or {}
end

function S.createSchema()
    VEH, PTS = tableName("Vehicles"), tableName("Points")
    local _, err = run(([[
        CREATE TABLE IF NOT EXISTS `%s` (
            plate       VARCHAR(12)  NOT NULL PRIMARY KEY,
            record      VARCHAR(96)  NOT NULL,
            label       VARCHAR(80)  NOT NULL,
            owner_kind  VARCHAR(8)   NOT NULL,
            owner_id    VARCHAR(64)  NOT NULL,
            min_rank    TINYINT      NOT NULL DEFAULT 0,
            props       LONGTEXT     NULL,
            state       VARCHAR(12)  NOT NULL DEFAULT 'stored',
            price       BIGINT       NOT NULL DEFAULT 0,
            created_at  BIGINT       NOT NULL DEFAULT 0,
            updated_at  BIGINT       NOT NULL DEFAULT 0,
            INDEX idx_owner (owner_kind, owner_id)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]]):format(VEH))
    if err then return false, err end
    _, err = run(([[
        CREATE TABLE IF NOT EXISTS `%s` (
            id        VARCHAR(48) NOT NULL PRIMARY KEY,
            kind      VARCHAR(16) NOT NULL,
            ref       VARCHAR(32) NOT NULL DEFAULT '',
            x DOUBLE NOT NULL, y DOUBLE NOT NULL, z DOUBLE NOT NULL,
            spawn_x DOUBLE NULL, spawn_y DOUBLE NULL, spawn_z DOUBLE NULL, spawn_yaw DOUBLE NULL
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]]):format(PTS))
    if err then return false, err end
    return true
end

-- بعد از ری‌استارت، ماشینی که بیرون مانده به پارکینگ پلیس می‌رود (تصمیم مالک)
function S.impoundAllOut(now)
    return run(("UPDATE `%s` SET state = 'impound', updated_at = ? WHERE state = 'out'"):format(VEH), { now })
end

function S.loadVehicles()
    return run(("SELECT plate, record, label, owner_kind, owner_id, min_rank, state FROM `%s`"):format(VEH))
end

function S.props(plate)
    local rows, err = run(("SELECT props FROM `%s` WHERE plate = ?"):format(VEH), { plate })
    if not rows then return nil, err end
    return rows[1] and rows[1].props or false
end

-- ردیف جدید با وضعیت pending (قبل از پرداخت)؛ پلاک تکراری = خطای کلید
function S.insertPending(plate, record, label, ownerKind, ownerId, price, now)
    local _, err = run(("INSERT INTO `%s` (plate, record, label, owner_kind, owner_id, state, price, created_at, updated_at) VALUES (?, ?, ?, ?, ?, 'pending', ?, ?, ?)"):format(VEH),
        { plate, record, label, ownerKind, ownerId, price, now, now })
    return err == nil, err
end

function S.delete(plate)
    local _, err = run(("DELETE FROM `%s` WHERE plate = ?"):format(VEH), { plate })
    return err == nil, err
end

function S.setState(plate, state, now)
    local _, err = run(("UPDATE `%s` SET state = ?, updated_at = ? WHERE plate = ?"):format(VEH), { state, now, plate })
    return err == nil, err
end

function S.storeWithProps(plate, propsJson, now)
    local _, err = run(("UPDATE `%s` SET state = 'stored', props = ?, updated_at = ? WHERE plate = ?"):format(VEH), { propsJson, now, plate })
    return err == nil, err
end

function S.saveProps(plate, propsJson, now)
    local _, err = run(("UPDATE `%s` SET props = ?, updated_at = ? WHERE plate = ?"):format(VEH), { propsJson, now, plate })
    return err == nil, err
end

function S.setMinRank(plate, rank, now)
    local _, err = run(("UPDATE `%s` SET min_rank = ?, updated_at = ? WHERE plate = ?"):format(VEH), { rank, now, plate })
    return err == nil, err
end

function S.setLabel(plate, label, now)
    local _, err = run(("UPDATE `%s` SET label = ?, updated_at = ? WHERE plate = ?"):format(VEH), { label, now, plate })
    return err == nil, err
end

function S.loadPoints()
    return run(("SELECT id, kind, ref, x, y, z, spawn_x, spawn_y, spawn_z, spawn_yaw FROM `%s`"):format(PTS))
end

function S.upsertPoint(id, kind, ref, x, y, z)
    local _, err = run(([[
        INSERT INTO `%s` (id, kind, ref, x, y, z) VALUES (?, ?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE kind = VALUES(kind), ref = VALUES(ref), x = VALUES(x), y = VALUES(y), z = VALUES(z)
    ]]):format(PTS), { id, kind, ref, x, y, z })
    return err == nil, err
end

function S.setSpawn(id, x, y, z, yaw)
    local _, err = run(("UPDATE `%s` SET spawn_x = ?, spawn_y = ?, spawn_z = ?, spawn_yaw = ? WHERE id = ?"):format(PTS), { x, y, z, yaw, id })
    return err == nil, err
end

function S.deletePoint(id)
    local _, err = run(("DELETE FROM `%s` WHERE id = ?"):format(PTS), { id })
    return err == nil, err
end
