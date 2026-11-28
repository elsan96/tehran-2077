-- لاگ رویدادهای حساس (مالی، ادمین، خرید) در جدول nc_logs. همیشه با پارامتر.
local dbReady = false

local function createSchema()
    -- نام جدول از config است و فقط حروف/عدد/زیرخط مجاز است (پارامتر برای نام جدول ممکن نیست)
    local tableName = NcConfig.Logs.Table
    assert(tableName:match("^[%a_][%w_]*$"), "invalid log table name")
    local ok, err = pcall(Open77.database.query.await, ([[
        CREATE TABLE IF NOT EXISTS `%s` (
            id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
            created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            resource    VARCHAR(64) NOT NULL,
            kind        VARCHAR(64) NOT NULL,
            actor       VARCHAR(80) NULL,
            actor_name  VARCHAR(80) NULL,
            amount      BIGINT NULL,
            data        TEXT NULL,
            INDEX idx_kind_time (kind, created_at),
            INDEX idx_actor_time (actor, created_at)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]]):format(tableName))
    if ok then
        dbReady = true
        print(NcT("db_ready"))
    else
        Open77.log.error(NcT("db_failed", tostring(err)))
    end
end

-- اجرای ساخت جدول بعد از آماده شدن دیتابیس
local registered, reason = Open77.database.ready(function()
    CreateThread(createSchema)
end)
if not registered then
    Open77.log.error(NcT("db_failed", tostring(reason)))
end

-- NcLog(resource, kind, playerId|nil, amount|nil, data|nil)
function NcLog(resourceName, kind, playerId, amount, data)
    if type(kind) ~= "string" or kind == "" or #kind > NcConfig.Logs.MaxKindLength then
        return false, "invalid_kind"
    end
    local actor, actorName
    if type(playerId) == "number" and playerId >= 1 and playerId % 1 == 0 then
        actor = Open77.players.identifier(playerId)
        actorName = Open77.players.name(playerId)
    end
    if amount ~= nil and (type(amount) ~= "number" or amount % 1 ~= 0) then
        return false, "invalid_amount"
    end
    local encoded = data ~= nil and json.encode(data) or nil
    if encoded and #encoded > NcConfig.Logs.MaxDataBytes then
        return false, "data_too_large"
    end
    if not dbReady then
        -- دیتابیس آماده نیست: حداقل در لاگ سرور بماند
        print(("[nc_logs] %s %s %s %s %s"):format(resourceName, kind, tostring(actor), tostring(amount), tostring(encoded)))
        return false, "database_not_ready"
    end
    -- جدول پارامتر نباید nil داشته باشد؛ مقدار خالی فرستاده و با NULLIF در SQL به NULL تبدیل می‌شود
    Open77.database.insert(
        ("INSERT INTO `%s` (resource, kind, actor, actor_name, amount, data) VALUES (?, ?, NULLIF(?, ''), NULLIF(?, ''), NULLIF(?, 'null'), NULLIF(?, ''))")
            :format(NcConfig.Logs.Table),
        { resourceName, kind, actor or "", actorName or "", amount ~= nil and tostring(amount) or "null", encoded or "" },
        function(_, err)
            if err then Open77.log.warn("[nc_logs] insert failed: " .. tostring(err)) end
        end
    )
    return true
end
