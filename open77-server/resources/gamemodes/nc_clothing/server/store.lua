-- دیتابیس nc_clothing (MariaDB). مقادیر همیشه با پارامتر؛ فقط نام جدول از config.
-- هر ردیف = یک لباس که یک نفر دارد. state: pending (در حال پرداخت) یا owned.
NcClothStore = {}
local S = NcClothStore
local OWNED

local function tableName(key)
    local name = NcClothConfig.Tables[key]
    assert(type(name) == "string" and name:match("^[%a_][%w_]*$"), "invalid table name: " .. tostring(key))
    return name
end

local function run(sql, params)
    local ok, result = pcall(Open77.database.query.await, sql, params or {})
    if not ok then return nil, tostring(result) end
    return result or {}
end

function S.createSchema()
    OWNED = tableName("Owned")
    local _, err = run(([[
        CREATE TABLE IF NOT EXISTS `%s` (
            subject     VARCHAR(64)  NOT NULL,
            record      VARCHAR(160) NOT NULL,
            slot        VARCHAR(16)  NOT NULL,
            price       BIGINT       NOT NULL DEFAULT 0,
            state       VARCHAR(8)   NOT NULL DEFAULT 'pending',
            op_id       VARCHAR(96)  NOT NULL DEFAULT '',
            created_at  BIGINT       NOT NULL DEFAULT 0,
            PRIMARY KEY (subject, record),
            INDEX idx_op (op_id),
            INDEX idx_state (state)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]]):format(OWNED))
    if err then return false, err end
    return true
end

-- لباس‌های یک نفر: { { record, slot }, ... }
function S.ownedOf(subject)
    return run(("SELECT record, slot FROM `%s` WHERE subject = ? AND state = 'owned'"):format(OWNED), { subject })
end

-- قبل از پرداخت: ردیف pending برای هر لباس. ردیف تکراری = خطای کلید (همه برگردانده می‌شوند).
function S.insertPending(subject, items, opId, now)
    for i, it in ipairs(items) do
        local _, err = run(("INSERT INTO `%s` (subject, record, slot, price, state, op_id, created_at) VALUES (?, ?, ?, ?, 'pending', ?, ?)"):format(OWNED),
            { subject, it.record, it.slot, it.price, opId, now })
        if err then
            S.deleteOp(opId)
            return false, err
        end
    end
    return true
end

-- لباسی که بازیکن از قبل تن داشت (پیش‌فرض یا قبلی): رایگان و مستقیم owned. تکراری = بی‌اثر
function S.grant(subject, record, slot, now)
    local _, err = run(("INSERT IGNORE INTO `%s` (subject, record, slot, price, state, op_id, created_at) VALUES (?, ?, ?, 0, 'owned', 'worn', ?)"):format(OWNED),
        { subject, record, slot, now })
    return err == nil, err
end

function S.markOwned(opId)
    local _, err = run(("UPDATE `%s` SET state = 'owned' WHERE op_id = ? AND state = 'pending'"):format(OWNED), { opId })
    return err == nil, err
end

function S.deleteOp(opId)
    local _, err = run(("DELETE FROM `%s` WHERE op_id = ? AND state = 'pending'"):format(OWNED), { opId })
    return err == nil, err
end

-- شناسه‌ی پرداخت‌های نیمه‌کاره
function S.pendingOps()
    return run(("SELECT DISTINCT op_id FROM `%s` WHERE state = 'pending'"):format(OWNED))
end
