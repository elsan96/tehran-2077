-- rate limit با پنجره‌ی ثابت و زمان monotonic (به ساعت دیواری وابسته نیست)
local buckets = {}   -- [namespace][playerId][action] = { start, count }

-- true اگر مجاز باشد، false اگر از سقف گذشته باشد
function NcRateLimit(namespace, playerId, action, maxCount, windowSeconds)
    local now = Open77.time.monotonic()
    local ns = buckets[namespace]
    if not ns then ns = {}; buckets[namespace] = ns end
    local perPlayer = ns[playerId]
    if not perPlayer then perPlayer = {}; ns[playerId] = perPlayer end
    local b = perPlayer[action]
    if not b or now - b.start >= windowSeconds then
        perPlayer[action] = { start = now, count = 1 }
        return true
    end
    if b.count >= maxCount then return false end
    b.count = b.count + 1
    return true
end

-- پاک‌سازی هنگام خروج بازیکن
function NcRateLimitForget(playerId)
    for _, ns in pairs(buckets) do ns[playerId] = nil end
end
