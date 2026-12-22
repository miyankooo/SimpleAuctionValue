local _, AP = ...

-- Standalone in-game spot-price database and Auction House scanner. Passively records lowest buyouts from every browse,
-- commodity and item search in Blizzard's Auction House, and drives the Full Scan button through C_AuctionHouse browse
-- paging. Stored per house in SimpleAuctionValueScans so spot prices survive /reload without Auctionator or TSM.
AP.Scan = {}

local KEEP_SECONDS = 14 * 86400
local PAGE_TIMEOUT_SECONDS = 15
local DEFAULT_EXPECTED_ITEMS = 5000

local COMMODITY_SORTS = { { sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false } }
local ITEM_SORTS = { { sortOrder = Enum.AuctionHouseSortOrder.Buyout, reverseSort = false } }
local FULL_BROWSE_QUERY = { searchString = "", sorts = {}, filters = {}, itemClassFilters = {} }

local houseStore
local listeners = {}
local fullScan
local pendingSends = {}

local function fire(step, progress)
    for _, fn in ipairs(listeners) do fn(step, progress) end
end

function AP.Scan.OnEvent(fn)
    listeners[#listeners + 1] = fn
end

-- Per-house key combining region and ruleset-faction, independent of Auctionator's realm naming
local function storeKey()
    local ok, house = pcall(AP.HouseKey)
    local region = GetCurrentRegionName and GetCurrentRegionName()
    if not (ok and type(house) == "string" and type(region) == "string") then return nil end
    return region .. ":" .. house
end

local function expireHouse(entry, cutoff)
    if type(entry.prices) ~= "table" then entry.prices = {} end
    if type(entry.times) ~= "table" then entry.times = {} end
    for itemID, seen in pairs(entry.times) do
        if type(seen) ~= "number" or seen < cutoff or type(entry.prices[itemID]) ~= "number" then
            entry.times[itemID] = nil
            entry.prices[itemID] = nil
        end
    end
end

-- Initializes SimpleAuctionValueScans and prunes stale entries once per session
local function store()
    if houseStore then return houseStore end
    local key = storeKey()
    if not key then return nil end
    if type(SimpleAuctionValueScans) ~= "table" then SimpleAuctionValueScans = {} end
    local cutoff = time() - KEEP_SECONDS
    for house, entry in pairs(SimpleAuctionValueScans) do
        if type(entry) == "table" then expireHouse(entry, cutoff) end
        if type(entry) ~= "table" or (house ~= key and next(entry.prices) == nil and not entry.lastFullScan) then
            SimpleAuctionValueScans[house] = nil
        end
    end
    if type(SimpleAuctionValueScans[key]) ~= "table" then
        SimpleAuctionValueScans[key] = { prices = {}, times = {} }
    end
    houseStore = SimpleAuctionValueScans[key]
    return houseStore
end

EventUtil.ContinueOnPlayerLogin(store)

-- The item's latest in-game scanned price and timestamp; nil when not scanned
function AP.Scan.Price(itemRef)
    local data = store()
    local itemID = data and AP.ItemID(itemRef)
    local price = itemID and data.prices[itemID]
    if type(price) == "number" and price > 0 then
        return price, data.times[itemID]
    end
    return nil, nil
end

function AP.Scan.Record(itemID, price, when)
    local data = store()
    if not (data and type(itemID) == "number" and type(price) == "number" and price > 0) then return end
    data.prices[itemID] = price
    data.times[itemID] = when or time()
end

function AP.Scan.LastFullScan()
    local data = store()
    return data and data.lastFullScan or nil
end

function AP.Scan.IsRunning()
    return fullScan ~= nil
end

-- Runs fn immediately when Blizzard's AH throttle allows, or queues it for AUCTION_HOUSE_THROTTLED_SYSTEM_READY
local function sendThrottled(fn)
    if #pendingSends == 0 and C_AuctionHouse.IsThrottledMessageSystemReady() then
        fn()
    else
        pendingSends[#pendingSends + 1] = fn
    end
end

local function flushPending()
    if #pendingSends > 0 and C_AuctionHouse.IsThrottledMessageSystemReady() then
        local fn = table.remove(pendingSends, 1)
        fn()
    end
end

-- Sends a single-item or commodity search through Blizzard's throttled AH API
function AP.Scan.SearchItem(itemKey, isGear)
    if type(itemKey) ~= "table" or not itemKey.itemID then return false end
    sendThrottled(function()
        if isGear then
            pcall(C_AuctionHouse.SendSellSearchQuery, itemKey, ITEM_SORTS, true)
        else
            pcall(C_AuctionHouse.SendSearchQuery, itemKey, COMMODITY_SORTS, true)
        end
    end)
    return true
end

local function cancelTimeout()
    if fullScan and fullScan.timeout then
        fullScan.timeout:Cancel()
        fullScan.timeout = nil
    end
end

local function failFullScan()
    if not fullScan then return end
    cancelTimeout()
    fullScan = nil
    fire("failed")
end

local function armTimeout()
    cancelTimeout()
    if fullScan then
        fullScan.timeout = C_Timer.NewTimer(PAGE_TIMEOUT_SECONDS, failFullScan)
    end
end

-- Records lowest minPrice per itemID from a batch of BrowseResultInfo entries into target
local function collectBrowse(results, target)
    local count = 0
    for _, result in ipairs(results or {}) do
        local itemID = result.itemKey and result.itemKey.itemID
        local price = result.minPrice
        if itemID and result.totalQuantity and result.totalQuantity > 0 and price and price > 0 then
            if not target[itemID] then count = count + 1 end
            if not target[itemID] or price < target[itemID] then target[itemID] = price end
        end
    end
    return count
end

local function recordPassiveBrowse(results)
    local batch = {}
    if collectBrowse(results, batch) == 0 then return end
    local now = time()
    for itemID, price in pairs(batch) do
        AP.Scan.Record(itemID, price, now)
    end
    fire("updated")
end

local function expectedItems()
    local data = store()
    local best = math.max(AP.Prices.Count(), data and data.lastScanCount or 0)
    return best > 0 and best or DEFAULT_EXPECTED_ITEMS
end

local function reportProgress()
    if not fullScan then return end
    local progress = math.min(0.99, 0.05 + 0.94 * fullScan.count / fullScan.expected)
    fire("progress", progress)
end

local function finishFullScan()
    local scan = fullScan
    cancelTimeout()
    fullScan = nil

    local data = store()
    local now = time()
    if data then
        for itemID, price in pairs(scan.buffer) do
            data.prices[itemID] = price
            data.times[itemID] = now
        end
        data.lastFullScan = now
        data.lastScanCount = scan.count
    end
    fire("complete", 1)
    fire("updated")
end

local function requestNextPage()
    if not fullScan then return end
    fullScan.waitingFor = "page"
    armTimeout()
    sendThrottled(function()
        if fullScan then C_AuctionHouse.RequestMoreBrowseResults() end
    end)
end

local function nextBrowseStep()
    if not fullScan then return end
    if C_AuctionHouse.HasFullBrowseResults() then
        finishFullScan()
    else
        reportProgress()
        requestNextPage()
    end
end

function AP.Scan.StartFullScan()
    if fullScan then return false end
    fullScan = {
        buffer = {},
        count = 0,
        expected = expectedItems(),
        started = false,
        waitingFor = "start",
        timeout = nil,
    }
    fire("start", 0)
    armTimeout()
    sendThrottled(function()
        if fullScan then C_AuctionHouse.SendBrowseQuery(FULL_BROWSE_QUERY) end
    end)
    return true
end

function AP.Scan.StopFullScan()
    if fullScan then failFullScan() end
end

local function recordCommodity(itemID)
    if type(itemID) ~= "number" or C_AuctionHouse.GetCommoditySearchResultsQuantity(itemID) == 0 then return end
    local result = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, 1)
    if result and result.unitPrice and result.unitPrice > 0 then
        AP.Scan.Record(itemID, result.unitPrice)
        fire("updated")
    end
end

-- Base-item searches only, so viewing a single suffix variant never overwrites the pooled item's spot price
local function recordItem(itemKey)
    if type(itemKey) ~= "table" or not itemKey.itemID or (itemKey.itemSuffix or 0) ~= 0 then return end
    local cheapest
    for index = 1, C_AuctionHouse.GetNumItemSearchResults(itemKey) do
        local result = C_AuctionHouse.GetItemSearchResultInfo(itemKey, index)
        local buyout = result and result.buyoutAmount
        if buyout and buyout > 0 and (not cheapest or buyout < cheapest) then
            cheapest = buyout
        end
    end
    if cheapest then
        AP.Scan.Record(itemKey.itemID, cheapest)
        fire("updated")
    end
end

local scanner = CreateFrame("Frame")
scanner:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
scanner:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED")
scanner:RegisterEvent("AUCTION_HOUSE_BROWSE_FAILURE")
scanner:RegisterEvent("AUCTION_HOUSE_CLOSED")
scanner:RegisterEvent("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
scanner:RegisterEvent("AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED")
scanner:RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED")
scanner:RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED")

scanner:SetScript("OnEvent", function(_, event, arg1)
    if event == "AUCTION_HOUSE_THROTTLED_SYSTEM_READY" then
        flushPending()
    elseif event == "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED" then
        if fullScan and #pendingSends == 0 then
            if fullScan.waitingFor == "page" then
                requestNextPage()
            elseif fullScan.waitingFor == "start" then
                sendThrottled(function()
                    if fullScan then
                        C_AuctionHouse.SendBrowseQuery({ searchString = "", sorts = {}, filters = {}, itemClassFilters = {} })
                    end
                end)
            end
        end
    elseif event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" then
        local results = C_AuctionHouse.GetBrowseResults()
        if fullScan then
            if fullScan.started then
                -- Another search started mid-scan; stop cleanly and still keep its prices passively
                failFullScan()
                recordPassiveBrowse(results)
            else
                fullScan.started = true
                fullScan.count = fullScan.count + collectBrowse(results, fullScan.buffer)
                nextBrowseStep()
            end
        else
            recordPassiveBrowse(results)
        end
    elseif event == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then
        if fullScan and fullScan.started then
            fullScan.count = fullScan.count + collectBrowse(arg1, fullScan.buffer)
            nextBrowseStep()
        else
            recordPassiveBrowse(arg1)
        end
    elseif event == "COMMODITY_SEARCH_RESULTS_UPDATED" then
        recordCommodity(arg1)
    elseif event == "ITEM_SEARCH_RESULTS_UPDATED" then
        recordItem(arg1)
    elseif event == "AUCTION_HOUSE_BROWSE_FAILURE" then
        failFullScan()
    elseif event == "AUCTION_HOUSE_CLOSED" then
        pendingSends = {}
        failFullScan()
    end
end)
