local _, AP = ...

-- Calls into Auctionator's functions, pcalled wherever Auctionator can raise on bad input; frames, mixins and event names are read in place by the modules. Item references are either an item link or an auction item key table
AP.Bridge = {}

function AP.Bridge.IsEquipment(classID)
    return Auctionator.Utilities.IsEquipment(classID)
end

-- Bare item key for a gear search, the same key Auctionator's own sell search uses
function AP.Bridge.BaseItemKey(itemID)
    return { itemID = itemID, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 }
end

function AP.Bridge.ItemKeyString(itemKey)
    return Auctionator.Utilities.ItemKeyString(itemKey)
end

function AP.Bridge.SameItemKey(a, b)
    return AP.Bridge.ItemKeyString(a) == AP.Bridge.ItemKeyString(b)
end

-- ===== Price database =====
-- Auctionator answers through a callback that runs at once for cached items; an uncached link yields nil instead of waiting
local function keysForLink(itemLink)
    local keys
    pcall(Auctionator.Utilities.DBKeyFromLink, itemLink, function(result) keys = result end)
    if type(keys) == "table" and #keys > 0 then return keys end
    return nil
end

local function keysForItemKey(itemKey)
    local ok, keys = pcall(Auctionator.Utilities.DBKeyFromBrowseResult, { itemKey = itemKey })
    if ok and type(keys) == "table" and #keys > 0 then return keys end
    return nil
end

-- Price-database keys, most specific first; nil when the reference is unusable
function AP.Bridge.DBKeys(itemRef)
    if type(itemRef) == "table" and itemRef.itemID ~= nil then return keysForItemKey(itemRef) end
    if type(itemRef) == "string" then return keysForLink(itemRef) end
    return nil
end

-- Last recorded minimum price and the key that holds it, the first key with a price as Auctionator's own lookup
-- (GetFirstPrice, Source/Database/Mixin.lua); nil when unknown or before Auctionator opened its database
function AP.Bridge.AuctionPrice(itemRef)
    local db = Auctionator.Database
    local keys = db and AP.Bridge.DBKeys(itemRef)
    if not keys then return nil end
    for _, dbKey in ipairs(keys) do
        local ok, price = pcall(db.GetPrice, db, dbKey)
        if ok and type(price) == "number" and price > 0 then return price, dbKey end
    end
    return nil
end

-- Auctionator's daily rows for one database key, newest first, each with the day's lowest buyout as minSeen; empty
-- without history
function AP.Bridge.PriceHistory(dbKey)
    local db = Auctionator.Database
    if not db then return {} end
    local ok, history = pcall(db.GetPriceHistory, db, dbKey)
    return ok and type(history) == "table" and history or {}
end

-- Auctionator's scan day of now, the rawDay its rows carry: days since its SCAN_DAY_0
function AP.Bridge.Today()
    return math.floor((time() - Auctionator.Constants.SCAN_DAY_0) / 86400)
end

-- Whole scan days since the key's newest price, the age Auctionator's own tooltip shows; nil without history
function AP.Bridge.PriceAge(dbKey)
    local db = Auctionator.Database
    if not db then return nil end
    local ok, days = pcall(db.GetPriceAge, db, dbKey)
    return ok and type(days) == "number" and days or nil
end

-- ===== Realm =====
-- The key Auctionator files its price database under, which the addon's own per-realm tables follow. On Forever it is
-- the ruleset and the faction, such as "PvP Alliance" (GetConnectedRealmRoot, Source_ModernAH/Variables/Main.lua), so
-- each faction's Auction House keeps its own figures. nil until Auctionator opens its database, in its login handler
-- (InitializeDatabase, Source/Variables/Main.lua)
function AP.Bridge.Realm()
    local realm = Auctionator.State and Auctionator.State.CurrentRealm
    return type(realm) == "string" and realm ~= "" and realm or nil
end

-- This realm's table in one of the addon's saved per-realm stores, db[name][realm], made at its first use; nil before
-- Auctionator has named the realm. The first use in a session also tidies the store: expire(entries) drops what has
-- aged out of every realm's table, and a table left empty goes
local realmTables = {}

function AP.Bridge.RealmTable(name, expire)
    if realmTables[name] then return realmTables[name] end
    local realm = AP.Bridge.Realm()
    if not realm then return nil end

    local db = AP.DB()
    if type(db[name]) ~= "table" then db[name] = {} end
    local store = db[name]
    for key, entries in pairs(store) do
        if type(entries) == "table" then expire(entries) end
        if type(entries) ~= "table" or (key ~= realm and next(entries) == nil) then store[key] = nil end
    end
    if type(store[realm]) ~= "table" then store[realm] = {} end
    realmTables[name] = store[realm]
    return realmTables[name]
end

-- Runs fn once Auctionator has opened its database. Its login handler can run after this addon's, so a frame later
function AP.Bridge.AfterDatabaseOpens(fn)
    EventUtil.ContinueOnPlayerLogin(function() C_Timer.After(0, fn) end)
end

-- ===== Price times =====
-- Auctionator keeps one row per day and no time of day, so the addon notes when each key last got a price: every
-- SetPrice, from Auctionator's scans, its sell searches and Sale Scan alike. Kept per realm, like Auctionator's own
-- database, and for the 14 days the average looks back at most
local SEEN_KEEP_SECONDS = 14 * 86400

local function expireSeen(times)
    local cutoff = time() - SEEN_KEEP_SECONDS
    for dbKey, seen in pairs(times) do
        if type(seen) ~= "number" or seen < cutoff then times[dbKey] = nil end
    end
end

-- This realm's price-database key to time(); nil before Auctionator has named the realm
local function seenTimes()
    return AP.Bridge.RealmTable("seenTimes", expireSeen)
end

-- Tidied at login, so the first tooltip does not pay for it
AP.Bridge.AfterDatabaseOpens(seenTimes)

-- Auctionator builds its database from this mixin at login, after this file has run, so the database it builds
-- carries the hook (CreateAndInitFromMixin, Source/Variables/Main.lua). Auctionator's table, not Blizzard's, so no taint
hooksecurefunc(Auctionator.DatabaseMixin, "SetPrice", function(_, dbKey)
    local times = seenTimes()
    if times and dbKey ~= nil then times[dbKey] = time() end
end)

-- When a key last got a price on this realm, as time(); nil when the addon never saw it
function AP.Bridge.SeenTime(dbKey)
    local times = seenTimes()
    return times and times[dbKey]
end

-- Record a live minimum price under every key of the item, the way Auctionator's own sell search does
function AP.Bridge.RecordPrice(itemKey, price)
    local db = Auctionator.Database
    if not db or type(price) ~= "number" or price <= 0 then return end
    for _, dbKey in ipairs(keysForItemKey(itemKey) or {}) do
        pcall(db.SetPrice, db, dbKey, price)
    end
end

-- ===== Item tooltips =====
-- Calls fn(tooltip, itemLink) right after Auctionator has added its price lines for an item, whenever it does
-- (ShowTipWithPricingDBKey, Source/Tooltips/Main.lua). Auctionator looks the function up in its Tooltip table at every
-- call, so the hook takes. Its table, not Blizzard's, so no taint
function AP.Bridge.AfterPriceLines(fn)
    if not (Auctionator.Tooltip and Auctionator.Tooltip.ShowTipWithPricingDBKey) then return end
    hooksecurefunc(Auctionator.Tooltip, "ShowTipWithPricingDBKey", function(tooltip, _, itemLink)
        if itemLink then fn(tooltip, itemLink) end
    end)
end

-- Hands Auctionator's Auction line to fn(tooltip, price, countString) on each tooltip takes(tooltip) accepts, instead of
-- letting Auctionator add it, so the line can stand in the addon's own Auctionator section; other tooltips keep it.
-- Bound items get no line, as in Auctionator. Auctionator looks the function up at every call, so the swap takes
function AP.Bridge.TakeAuctionLine(takes, fn)
    local addAuctionTip = Auctionator.Tooltip and Auctionator.Tooltip.AddAuctionTip
    if not addAuctionTip then return end
    Auctionator.Tooltip.AddAuctionTip = function(tooltip, price, countString, cannotAuction, ...)
        if not takes(tooltip) then return addAuctionTip(tooltip, price, countString, cannotAuction, ...) end
        if not cannotAuction then fn(tooltip, price, countString) end
    end
end

-- ===== Event bus =====
-- Subscribe a handler for the whole session; listeners are tables with a ReceiveEvent method, called as (listener, eventName, ...)
function AP.Bridge.Listen(events, handler)
    local listener = { ReceiveEvent = handler }
    Auctionator.EventBus:Register(listener, events)
    return listener
end

-- ===== Auction house =====
-- Start Auctionator's incremental scan, which reads each item's lowest price through the browse list, whatever
-- Auctionator's own "Alternate Scan Mode" says. Its scan frame exists once the Auction House has opened
function AP.Bridge.StartFullScan()
    local scanFrame = Auctionator.State.IncrementalScanFrameRef
    if scanFrame then scanFrame:InitiateScan() end
end

-- The incremental scan pages the client's one browse list, as a shopping search does, so it waits for a running search.
-- Auctionator's own scan button never meets a running search, since leaving the Shopping tab stops it
-- (AuctionatorShoppingTabFrameMixin:OnHide)
function AP.Bridge.BlockedBySearch()
    local shoppingFrame = AuctionatorShoppingFrame
    return shoppingFrame ~= nil and shoppingFrame.searchRunning == true
end

-- Single-item search through Auctionator's retrying scanner, with owned auctions split out as Auctionator's own searches do; gear uses the sell search so every suffix variant answers
function AP.Bridge.SearchItem(itemKey, isGear)
    if isGear then
        return pcall(Auctionator.AH.SendSellSearchQueryByItemKey, itemKey, { Auctionator.Constants.ItemResultsSorts }, true)
    end
    return pcall(Auctionator.AH.SendSearchQueryByItemKey, itemKey, { Auctionator.Constants.CommodityResultsSorts }, true)
end
