local _, AP = ...

-- Optional bridge to Auctionator. Every call is a safe no-op or nil when Auctionator is not loaded, so the addon runs
-- standalone without it.
AP.Bridge = {}

function AP.Bridge.Available()
    return Auctionator ~= nil
end

-- ===== Price database =====
-- Auctionator answers through a callback that runs at once for cached items; an uncached link yields nil instead of waiting
local function keysForLink(itemLink)
    if not (Auctionator and Auctionator.Utilities and Auctionator.Utilities.DBKeyFromLink) then return nil end
    local keys
    pcall(Auctionator.Utilities.DBKeyFromLink, itemLink, function(result) keys = result end)
    if type(keys) == "table" and #keys > 0 then return keys end
    return nil
end

local function keysForItemKey(itemKey)
    if not (Auctionator and Auctionator.Utilities and Auctionator.Utilities.DBKeyFromBrowseResult) then return nil end
    local ok, keys = pcall(Auctionator.Utilities.DBKeyFromBrowseResult, { itemKey = itemKey })
    if ok and type(keys) == "table" and #keys > 0 then return keys end
    return nil
end

-- Price-database keys, most specific first; nil when Auctionator is absent or the reference is unusable
function AP.Bridge.DBKeys(itemRef)
    if type(itemRef) == "table" and itemRef.itemID ~= nil then return keysForItemKey(itemRef) end
    if type(itemRef) == "string" then return keysForLink(itemRef) end
    return nil
end

-- Last recorded minimum price and the key that holds it, matching Auctionator's GetFirstPrice
function AP.Bridge.AuctionPrice(itemRef)
    local db = Auctionator and Auctionator.Database
    local keys = db and AP.Bridge.DBKeys(itemRef)
    if not keys then return nil end
    for _, dbKey in ipairs(keys) do
        local ok, price = pcall(db.GetPrice, db, dbKey)
        if ok and type(price) == "number" and price > 0 then return price, dbKey end
    end
    return nil
end

-- Auctionator's daily rows for one database key, newest first, each with the day's lowest buyout as minSeen
function AP.Bridge.PriceHistory(dbKey)
    local db = Auctionator and Auctionator.Database
    if not (db and dbKey) then return {} end
    local ok, history = pcall(db.GetPriceHistory, db, dbKey)
    return ok and type(history) == "table" and history or {}
end

-- Auctionator's scan day of now, the rawDay its rows carry: days since its SCAN_DAY_0
function AP.Bridge.Today()
    if not (Auctionator and Auctionator.Constants and Auctionator.Constants.SCAN_DAY_0) then return nil end
    return math.floor((time() - Auctionator.Constants.SCAN_DAY_0) / 86400)
end

-- Whole scan days since the key's newest price, the age Auctionator's own tooltip shows
function AP.Bridge.PriceAge(dbKey)
    local db = Auctionator and Auctionator.Database
    if not (db and dbKey) then return nil end
    local ok, days = pcall(db.GetPriceAge, db, dbKey)
    return ok and type(days) == "number" and days or nil
end

-- ===== Price times =====
-- Auctionator keeps one row per day and no time of day, so when Auctionator is loaded we note when each key last got a price
local SEEN_KEEP_SECONDS = 14 * 86400
local realmSeen

local function currentRealm()
    local realm = Auctionator and Auctionator.State and Auctionator.State.CurrentRealm
    return type(realm) == "string" and realm ~= "" and realm or nil
end

local function seenTimes()
    if realmSeen then return realmSeen end
    local realm = currentRealm()
    if not realm then return nil end
    local db = AP.DB()
    if type(db.seenTimes) ~= "table" then db.seenTimes = {} end
    local cutoff = time() - SEEN_KEEP_SECONDS
    for key, entries in pairs(db.seenTimes) do
        if type(entries) == "table" then
            for dbKey, seen in pairs(entries) do
                if type(seen) ~= "number" or seen < cutoff then entries[dbKey] = nil end
            end
        end
        if type(entries) ~= "table" or (key ~= realm and next(entries) == nil) then db.seenTimes[key] = nil end
    end
    if type(db.seenTimes[realm]) ~= "table" then db.seenTimes[realm] = {} end
    realmSeen = db.seenTimes[realm]
    return realmSeen
end

if Auctionator and Auctionator.DatabaseMixin then
    EventUtil.ContinueOnPlayerLogin(function() C_Timer.After(0, seenTimes) end)
    hooksecurefunc(Auctionator.DatabaseMixin, "SetPrice", function(_, dbKey)
        local times = seenTimes()
        if times and dbKey ~= nil then times[dbKey] = time() end
    end)
end

function AP.Bridge.SeenTime(dbKey)
    local times = seenTimes()
    return times and dbKey ~= nil and times[dbKey] or nil
end

-- Mirror a scanned live minimum price into Auctionator's database when Auctionator is loaded
function AP.Bridge.RecordPrice(itemKey, price)
    local db = Auctionator and Auctionator.Database
    if not db or type(price) ~= "number" or price <= 0 then return end
    for _, dbKey in ipairs(keysForItemKey(itemKey) or {}) do
        pcall(db.SetPrice, db, dbKey, price)
    end
end

-- ===== Item tooltips =====
-- Calls fn(tooltip, itemLink) right after Auctionator adds its price lines (ShowTipWithPricingDBKey)
function AP.Bridge.AfterPriceLines(fn)
    if not (Auctionator and Auctionator.Tooltip and Auctionator.Tooltip.ShowTipWithPricingDBKey) then return end
    hooksecurefunc(Auctionator.Tooltip, "ShowTipWithPricingDBKey", function(tooltip, _, itemLink)
        if itemLink then fn(tooltip, itemLink) end
    end)
end

-- Intercepts Auctionator's native Auction line on player tooltips so it displays inside the Auctionator section
function AP.Bridge.TakeAuctionLine(takes, fn)
    local addAuctionTip = Auctionator and Auctionator.Tooltip and Auctionator.Tooltip.AddAuctionTip
    if not addAuctionTip then return end
    Auctionator.Tooltip.AddAuctionTip = function(tooltip, price, countString, cannotAuction, ...)
        if not takes(tooltip) then return addAuctionTip(tooltip, price, countString, cannotAuction, ...) end
        if not cannotAuction then fn(tooltip, price, countString) end
    end
end

-- ===== Event bus =====
function AP.Bridge.Listen(events, handler)
    if not (Auctionator and Auctionator.EventBus) then return nil end
    local listener = { ReceiveEvent = handler }
    Auctionator.EventBus:Register(listener, events)
    return listener
end

-- True while Auctionator's Shopping tab has a search running over the browse list
function AP.Bridge.BlockedBySearch()
    local shoppingFrame = AuctionatorShoppingFrame
    return shoppingFrame ~= nil and shoppingFrame.searchRunning == true
end
