local _, AP = ...

-- The relative value: a price against the item's market value. That is the Avg Min Buyout of the hourly prices of the
-- player's own Auction House (Modules/Prices.lua), or Auctionator's own history for gear variants or items the hourly
-- feed lacks; on request TSM's Market Value or region sale average wherever TSM has one. Spot prices come from the
-- newer of our own in-game scans (Modules/Scan.lua) and the latest hourly snapshot.
AP.Trend = {}

-- ===== Avg Min Buyout =====
local function windowDays()
    return AP.DB().averageDays == 14 and 14 or 7
end

-- An average built from fewer days of prices says little, so its percentage shows in grey and moves no glow
AP.Trend.MIN_DAYS = 3

-- The hourly prices' Avg Min Buyout and the days of hours behind it; nil where they lack the item
function AP.Trend.HourlyAverage(itemRef)
    local average, hours = AP.Prices.Average(itemRef, windowDays())
    if average and average > 0 then return average, hours / 24 end
    return nil
end

-- The mean of prices without the cheapest and dearest fifth, rounded half up to the copper; sorts prices in place
local function trimmedAverage(prices)
    table.sort(prices)
    local cut = math.floor(#prices / 5)
    local total = 0
    for index = cut + 1, #prices - cut do total = total + prices[index] end
    return math.floor(total / (#prices - 2 * cut) + 0.5)
end

-- The Avg Min Buyout of one Auctionator database key from its daily lowest buyouts inside the window, and the days it rests on
local function averageFor(dbKey)
    local today = AP.Bridge.Today()
    if not today then return nil end
    local lowest, days = {}, windowDays()
    for _, entry in ipairs(AP.Bridge.PriceHistory(dbKey)) do
        local day, price = tonumber(entry.rawDay), tonumber(entry.minSeen)
        if day and today - day < days and price and price > 0 then lowest[#lowest + 1] = price end
    end
    if #lowest == 0 then return nil end
    return { trimmedAverage(lowest), #lowest }
end

-- Averages of this frame, false for keys without history, cleared next frame so newly recorded scans never read stale
local frameAverages

local function cachedAverage(dbKey)
    if not frameAverages then
        frameAverages = {}
        C_Timer.After(0, function() frameAverages = nil end)
    end
    local cacheKey = dbKey .. ":" .. windowDays()
    if frameAverages[cacheKey] == nil then
        frameAverages[cacheKey] = averageFor(dbKey) or false
    end
    return frameAverages[cacheKey] or nil
end

-- First Auctionator key with usable history, so a suffix or item-level key measures against its own market before the pooled base item
function AP.Trend.AverageFor(itemRef)
    if not AP.Bridge.Available() then return nil end
    for _, dbKey in ipairs(AP.Bridge.DBKeys(itemRef) or {}) do
        local average = cachedAverage(dbKey)
        if average and average[1] > 0 then return average[1], average[2], dbKey end
    end
    return nil
end

-- Browse rows carry an item key, item rows a link and commodity rows only an item id
function AP.Trend.RefFor(entry)
    if entry.itemLink then return entry.itemLink end
    if entry.itemKey then return entry.itemKey end
    if entry.itemID then return AP.BaseItemKey(entry.itemID) end
    return nil
end

-- ===== Relative value =====
-- Colour modes: UP_GREEN for selling (an increase is good), UP_RED for buying
AP.Trend.UP_GREEN = "upGreen"
AP.Trend.UP_RED = "upRed"

-- Header of the percentage column in Auctionator's and Blizzard's lists
AP.Trend.HEADER = "Relative"

-- Whole-percent deviation of currentPrice from average; nil when either input is unusable
function AP.Trend.Percent(currentPrice, average)
    if type(currentPrice) ~= "number" or currentPrice <= 0 then return nil end
    if type(average) ~= "number" or average <= 0 then return nil end
    return math.floor((currentPrice - average) / average * 100 + 0.5)
end

-- ===== Kinds =====
-- Default deal threshold (configurable via dealThresholdPct), with TSM sale rates by item kind: 60% for gear
-- (weapons, armor and profession tools) and 80% for all other items
AP.Trend.DEAL_PCT = 20
AP.Trend.GEAR = { rate = 60 }
AP.Trend.OTHER = { rate = 80 }

function AP.Trend.DealThreshold()
    return AP.DB().dealThresholdPct or AP.Trend.DEAL_PCT
end

-- The item's kind from the item's class, which the client knows without loading the item
local function kindOf(itemRef)
    local itemID = AP.ItemID(itemRef)
    local gear = itemID and AP.IsEquipment(select(6, C_Item.GetItemInfoInstant(itemID)))
    return gear and AP.Trend.GEAR or AP.Trend.OTHER
end

-- "+N%" / "-N%" / "0%" in the colour of its distance from the market value: green from the threshold the glows use on
-- the good side of mode (the Good Selling Price for a seller, DEAL_PCT for a buyer), red as far on the bad side,
-- yellow in between, so green figures match the price a deal needs. Grey when fewer than MIN_DAYS of history back it;
-- nil pct yields nil so callers can skip an empty trend
function AP.Trend.Colorize(pct, mode, days)
    if type(pct) ~= "number" then return nil end

    -- %.0f, since %d raises on a figure past 32 bits, which one listing priced at the gold cap reaches
    local text = pct == 0 and "0%" or ("%+.0f%%"):format(pct)
    if days and days < AP.Trend.MIN_DAYS then return GRAY_FONT_COLOR:WrapTextInColorCode(text) end
    local seller = mode == AP.Trend.UP_GREEN
    local threshold = seller and AP.DB().sellThresholdPct or AP.Trend.DealThreshold()
    local gain = seller and pct or -pct
    local color = gain >= threshold and GREEN_FONT_COLOR or gain <= -threshold and RED_FONT_COLOR or YELLOW_FONT_COLOR
    return color:WrapTextInColorCode(text)
end

-- Whether Auctionator's figure rests on a key of the item's own suffix or item level rather than its base item
local function ownVariant(itemRef, dbKey)
    local keys = dbKey and AP.Bridge.DBKeys(itemRef)
    return keys ~= nil and #keys > 1 and dbKey ~= keys[#keys]
end

-- Optional market value sources picked by Measure Against on the Auction House page; List Average is the fallback
local REFERENCES = {
    auctionator = { value = AP.Trend.AverageFor, loaded = AP.Bridge.Available, name = "Auctionator's list average" },
    market = { value = AP.TSM.MarketValue, loaded = AP.TSM.HasMarketValues, name = "TSM's market value" },
    sale = { value = AP.TSM.SaleAverage, loaded = AP.TSM.HasSaleAverage, name = "TSM's region sale average" },
}

-- The item's market value, which every percentage in the auction lists measures against: the chosen Measure Against
-- source where available, else a variant's own Auctionator average, else the hourly API List Average, else Auctionator
function AP.Trend.MarketValue(itemRef)
    local reference = REFERENCES[AP.DB().measureAgainst]
    if reference then
        local value, days = reference.value(itemRef)
        if value then return value, days end
    end
    local average, days, dbKey = AP.Trend.AverageFor(itemRef)
    if average and ownVariant(itemRef, dbKey) then return average, days end
    local hourly, hourlyDays = AP.Trend.HourlyAverage(itemRef)
    if hourly then return hourly, hourlyDays end
    return average, days
end

-- Hybrid spot price and its timestamp: a gear variant's own Auctionator price when present, otherwise the newest of
-- our in-game scan, Auctionator's scan and SimpleAuctionDB's latest snapshot
function AP.Trend.LatestPrice(itemRef)
    local scanPrice, scanTime = AP.Scan.Price(itemRef)
    local apiTime = AP.Prices.Time()
    local atrPrice, dbKey = AP.Bridge.AuctionPrice(itemRef)
    local atrTime = dbKey and AP.Bridge.SeenTime(dbKey) or nil
    if atrPrice and ownVariant(itemRef, dbKey) then
        return atrPrice, atrTime
    end
    local bestPrice, bestTime = scanPrice, scanTime
    if atrPrice and atrTime and (not bestTime or atrTime > bestTime) then
        bestPrice, bestTime = atrPrice, atrTime
    end
    if bestPrice and (not apiTime or (bestTime or 0) > apiTime) then
        return bestPrice, bestTime
    end
    local apiPrice = AP.Prices.Latest(itemRef)
    if apiPrice then return apiPrice, apiTime end
    if atrPrice and not apiTime then return atrPrice, atrTime end
    return nil, nil
end

-- The name of what the lists measure against, for texts such as the Highlight Deals tooltip
function AP.Trend.ReferenceName()
    local reference = REFERENCES[AP.DB().measureAgainst]
    return reference and reference.loaded() and reference.name or "the List Average"
end

-- A price against the item's market value, in the colours of mode. Returns the coloured text, the percentage and
-- whether enough data backs it for a glow; nil text without a market value
function AP.Trend.Relative(price, itemRef, mode)
    local value, days = AP.Trend.MarketValue(itemRef)
    local pct = AP.Trend.Percent(price, value)
    return AP.Trend.Colorize(pct, mode, days), pct, pct ~= nil and (days == nil or days >= AP.Trend.MIN_DAYS)
end

-- ===== Deals =====
-- A sale rate of 0.779 as the whole percent 78, the figure the tooltip shows and colours and deals go by
function AP.Trend.SalePercent(rate)
    return rate and math.floor(rate * 100 + 0.5)
end

-- Whether a buyer's percentage from AP.Trend.Relative makes a deal, the rows Highlight Deals lights: trusted, and at
-- least DEAL_PCT under the market value. With the TSM app's sale rates loaded, TSM must also see the item sell at least
-- its kind's rate across the region, so an item that rarely sells is no deal however cheap
function AP.Trend.IsDeal(pct, trusted, itemRef)
    if not trusted then return false end
    if pct > -AP.Trend.DealThreshold() then return false end
    if not AP.TSM.HasSaleRates() then return true end
    local salePercent = AP.Trend.SalePercent(AP.TSM.SaleRate(itemRef))
    return salePercent ~= nil and salePercent >= kindOf(itemRef).rate
end

-- ===== The player's side =====
local function shown(frame)
    return frame and frame:IsVisible()
end

-- The player's side in the view that shows, the same rule as the lists: a seller outside the Auction House, while
-- posting and among their own auctions, a buyer while browsing, buying and among their bids
function AP.Trend.Mode()
    local ah = AuctionHouseFrame
    if not shown(ah) then return AP.Trend.UP_GREEN end
    local auctions = ah.AuctionsFrame
    if shown(AuctionatorSellingFrame) or shown(AuctionatorCancellingFrame) or shown(ah.ItemSellFrame) or shown(ah.CommoditiesSellFrame)
        or (shown(auctions) and not auctions:IsDisplayingBids()) then
        return AP.Trend.UP_GREEN
    end
    return AP.Trend.UP_RED
end
