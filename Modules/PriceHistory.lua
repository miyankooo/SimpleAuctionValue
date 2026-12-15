local _, AP = ...

-- The relative value: a price against the item's market value. That is the Avg Min Buyout of its lowest prices, from
-- the hourly prices of the player's own Auction House (Modules/Prices.lua), else from Auctionator's own history; on
-- request TSM's Market Value of their own Auction House or its region sale average wherever TSM has one
AP.Trend = {}

-- ===== Avg Min Buyout =====
-- One logic for every source of lowest prices: each snapshot's lowest price over the last 7 or 14 days, as the player
-- picks, averaged without the cheapest and dearest fifth of the snapshots, as .github/prices.py does for the hourly
-- prices. Auctionator keeps one snapshot per day, its day's lowest buyout, for 21 days by default, so its days count as
-- they are and the hourly prices' hours as days of 24. In a backtest on 7 days of hourly lowest prices (2026-12-14)
-- this trimmed average beat the plain average, with fewer false alarms, and the median, with a bigger rebound after a
-- deal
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

-- The Avg Min Buyout of one price-database key from Auctionator's lowest buyout of each day inside the window, and the
-- days it rests on; nil without any
local function averageFor(dbKey)
    local today, lowest, days = AP.Bridge.Today(), {}, windowDays()
    for _, entry in ipairs(AP.Bridge.PriceHistory(dbKey)) do
        local day, price = tonumber(entry.rawDay), tonumber(entry.minSeen)
        if day and today - day < days and price and price > 0 then lowest[#lowest + 1] = price end
    end
    if #lowest == 0 then return nil end
    return { trimmedAverage(lowest), #lowest }
end

-- Averages of this frame, false for keys without history. A listing decorates every row of one item in one pass, so they share one history build. Shortcut: cleared next frame, so prices recorded later never read stale, but distinct items still build their history each time; a cache cleared when a scan price comes in would cover that
local frameAverages

-- Keyed by window too, so a changed Average Over never reads the other window's figure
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

-- First key with usable history, so a suffix or item-level key measures against its own market before the pooled
-- base item, matching Auctionator's price lookups, the days of history behind it and that key
function AP.Trend.AverageFor(itemRef)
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
    if entry.itemID then return AP.Bridge.BaseItemKey(entry.itemID) end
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
-- The settings of each kind a buyer's deal goes by, by their keys: gear, meaning weapons, armor and profession tools,
-- and all other items
AP.Trend.GEAR = { deal = "gearDealPct", rate = "gearSaleRatePct", ignore = "gearIgnoreSaleRate" }
AP.Trend.OTHER = { deal = "otherDealPct", rate = "otherSaleRatePct", ignore = "otherIgnoreSaleRate" }

-- The item's kind by Auctionator's own rule for gear, from the item's class, which the client knows without loading
-- the item; an item key or a link, anything else counting as another item
local function kindOf(itemRef)
    local itemID = AP.ItemID(itemRef)
    local gear = itemID and AP.Bridge.IsEquipment(select(6, C_Item.GetItemInfoInstant(itemID)))
    return gear and AP.Trend.GEAR or AP.Trend.OTHER
end

-- "+N%" / "-N%" / "0%" in the colour of its distance from the market value: green from the threshold the glows use on
-- the good side of mode (the Good Selling Price for a seller, the Good Buying Price of the item's kind for a buyer), red as
-- far on the bad side, yellow in between, so green figures match the price a deal needs. Grey when fewer than MIN_DAYS
-- of history back it; nil pct yields nil so callers can skip an empty trend
function AP.Trend.Colorize(pct, mode, days, itemRef)
    if type(pct) ~= "number" then return nil end

    -- %.0f, since %d raises on a figure past 32 bits, which one listing priced at the gold cap reaches
    local text = pct == 0 and "0%" or ("%+.0f%%"):format(pct)
    if days and days < AP.Trend.MIN_DAYS then return GRAY_FONT_COLOR:WrapTextInColorCode(text) end
    local db = AP.DB()
    local seller = mode == AP.Trend.UP_GREEN
    local threshold = seller and db.sellThresholdPct or db[kindOf(itemRef).deal]
    local gain = seller and pct or -pct
    local color = gain >= threshold and GREEN_FONT_COLOR or gain <= -threshold and RED_FONT_COLOR or YELLOW_FONT_COLOR
    return color:WrapTextInColorCode(text)
end

-- Whether Auctionator's figure rests on a key of the item's own suffix or item level rather than its base item. The
-- hourly prices pool every variant of an item ID, so such a variant keeps its own figure
local function ownVariant(itemRef, dbKey)
    local keys = dbKey and AP.Bridge.DBKeys(itemRef)
    return keys ~= nil and #keys > 1 and dbKey ~= keys[#keys]
end

-- The TSM figures the auction lists can measure against, by the value of Measure Against on the Auction House page:
-- each with its lookup, whether its data is loaded and its name in the player's words. The Avg Min Buyout needs no
-- entry: it is what every choice falls back to
local TSM_REFERENCES = {
    market = { value = AP.TSM.MarketValue, loaded = AP.TSM.HasMarketValues, name = "TSM's market value" },
    sale = { value = AP.TSM.SaleAverage, loaded = AP.TSM.HasSaleRates, name = "TSM's region sale average" },
}

-- The item's market value, which every percentage in the auction lists measures against: the TSM figure Measure Against
-- picks, where the TSM app has one for the item, with no days, since TSM scans every day itself; otherwise the Avg Min
-- Buyout of the hourly prices, else of Auctionator's history, and the days behind it
function AP.Trend.MarketValue(itemRef)
    local reference = TSM_REFERENCES[AP.DB().measureAgainst]
    local value = reference and reference.value(itemRef)
    if value then return value, nil end
    local average, days, dbKey = AP.Trend.AverageFor(itemRef)
    if average and ownVariant(itemRef, dbKey) then return average, days end
    local hourly, hourlyDays = AP.Trend.HourlyAverage(itemRef)
    if hourly then return hourly, hourlyDays end
    return average, days
end

-- The item's latest lowest price by the same rule: a variant's own Auctionator price or one Auctionator saw after the
-- latest hourly snapshot, else the snapshot's, else Auctionator's older one
function AP.Trend.LatestPrice(itemRef)
    local price, dbKey = AP.Bridge.AuctionPrice(itemRef)
    if price and (ownVariant(itemRef, dbKey) or (AP.Bridge.SeenTime(dbKey) or 0) > (AP.Prices.Time() or 0)) then
        return price
    end
    return AP.Prices.Latest(itemRef) or price
end

-- The name of what the lists measure against, for texts such as the Highlight Deals tooltip
function AP.Trend.ReferenceName()
    local reference = TSM_REFERENCES[AP.DB().measureAgainst]
    return reference and reference.loaded() and reference.name or "the Avg Min Buyout"
end

-- A price against the item's market value, in the colours of mode. Returns the coloured text, the percentage and
-- whether enough data backs it for a glow, which a thin Auctionator history does not; nil text without a market value
function AP.Trend.Relative(price, itemRef, mode)
    local value, days = AP.Trend.MarketValue(itemRef)
    local pct = AP.Trend.Percent(price, value)
    return AP.Trend.Colorize(pct, mode, days, itemRef), pct, pct ~= nil and (days == nil or days >= AP.Trend.MIN_DAYS)
end

-- ===== Deals =====
-- A sale rate of 0.779 as the whole percent 78, the figure the tooltip shows and colours and deals go by
function AP.Trend.SalePercent(rate)
    return rate and math.floor(rate * 100 + 0.5)
end

-- Whether a buyer's percentage from AP.Trend.Relative makes a deal, the rows Highlight Deals lights, by the settings
-- of the item's kind: trusted, and at least the kind's Good Buying Price under the market value. With the TSM app's sale
-- rates loaded, TSM must also see the item sell at least the kind's Minimum TSM Sale Rate across the region, the only
-- sale rate TSM publishes, unless the kind ignores it, so an item
-- that rarely sells is no deal however cheap. Auctionator alone knows no sale rate, so it asks for none
function AP.Trend.IsDeal(pct, trusted, itemRef)
    if not trusted then return false end
    local db, kind = AP.DB(), kindOf(itemRef)
    if pct > -db[kind.deal] then return false end
    if db[kind.ignore] or not AP.TSM.HasSaleRates() then return true end
    local salePercent = AP.Trend.SalePercent(AP.TSM.SaleRate(itemRef))
    return salePercent ~= nil and salePercent >= db[kind.rate]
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
