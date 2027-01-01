local _, AP = ...

-- Item tooltip sections for each enabled source with data, headed by its name and data age:
-- Simple Auction Value: hybrid latest price (newer of our in-game scan and SimpleAuctionDB), the API Avg Min Buyout
-- over 7 or 14 days, and Now vs Avg Min Buyout.
-- Auctionator (optional): Auctionator's Auction line, Avg Min Buyout of Auctionator's daily lowest prices, and Now vs Avg Min Buyout.
-- TSM (optional): TradeSkillMaster's figures via TSM_API, with Now vs lines comparing Simple Auction Value's latest price.
-- Works standalone via TooltipDataProcessor.AddTooltipPostCall, and right after Auctionator's price lines when loaded.

-- Only the two player-facing tooltips get the block
local PLAYER_TOOLTIPS = { [GameTooltip] = true, [ItemRefTooltip] = true }

local function money(amount)
    return amount and GetMoneyString(amount, true)
end

-- A count of auctions with thousands separators
local function count(amount)
    return amount and BreakUpLargeNumbers(amount)
end

-- Units sold per day: whole units with thousands separators from 10, one decimal from 1, three below
local function units(amount)
    if not amount then return nil end
    if amount >= 10 then return BreakUpLargeNumbers(math.floor(amount + 0.5)) end
    return (amount >= 1 and "%.1f" or "%.3f"):format(amount)
end

-- How easily an item sells by TSM's sale rate: the lowest whole percent of each colour, best first; red below the last
local SALE_RATE_COLORS = {
    { 80, GREEN_FONT_COLOR },
    { 60, YELLOW_FONT_COLOR },
    { 40, ORANGE_FONT_COLOR },
}

-- "78%" for a sale rate of 0.779, green from 80%, yellow from 60%, orange from 40%, red below
local function share(rate)
    local pct = AP.Trend.SalePercent(rate)
    if not pct then return nil end
    local color = RED_FONT_COLOR
    for _, band in ipairs(SALE_RATE_COLORS) do
        if pct >= band[1] then
            color = band[2]
            break
        end
    end
    return color:WrapTextInColorCode(("%d%%"):format(pct))
end

-- When Auctionator last got a price for the key: to the minute once seen, otherwise whole scan days
local function auctionatorAge(dbKey)
    if dbKey == nil then return nil end
    local seen = AP.Bridge.SeenTime(dbKey)
    if seen then return AP.Age(seen) end
    local days = AP.Bridge.PriceAge(dbKey)
    if days then return days == 0 and "<1d" or ("%dd"):format(days) end
    return nil
end

-- The age of Simple Auction Value's price; one borrowed from Auctionator without a noted time has Auctionator's age
local function savAge(itemRef, latestPrice, latestTime)
    if latestPrice and not latestTime then
        local _, dbKey = AP.Bridge.AuctionPrice(itemRef)
        return auctionatorAge(dbKey)
    end
    local priceTime = latestTime or AP.Prices.Time()
    return priceTime and AP.Age(priceTime)
end

-- A source's sub-heading in gold, the colour of Auctionator's Vendor and Auction labels above it, the age of its data
-- after it in grey brackets: "Simple Auction Value (13m)"
local function addHeading(tooltip, title, dataAge)
    if dataAge then title = title .. " " .. GRAY_FONT_COLOR:WrapTextInColorCode("(" .. dataAge .. ")") end
    GameTooltip_AddNormalLine(tooltip, title)
end

-- Rows sit one grid step in from their sub-heading, through the helpers' own leftOffset (SharedTooltipTemplates.lua)
local ROW_INDENT = 8

-- A source's rows, each a label, its setting key and its text, or nil where it has no figure. The ticked rows with a
-- figure go under the source's heading; the heading goes in only over at least one of them. True when it added any
local function addSection(tooltip, title, dataAge, rows)
    local db, shown = AP.DB(), {}
    for _, row in ipairs(rows) do
        if row[3] and db[row[2]] then shown[#shown + 1] = row end
    end
    if #shown == 0 then return false end
    addHeading(tooltip, title, dataAge)
    for _, row in ipairs(shown) do
        GameTooltip_AddColoredDoubleLine(tooltip, row[1], row[3], HIGHLIGHT_FONT_COLOR, HIGHLIGHT_FONT_COLOR, false, ROW_INDENT)
    end
    return true
end

-- Whether a tooltip gets the block: a player tooltip that shows one item
local function takes(tooltip)
    return PLAYER_TOOLTIPS[tooltip] and tooltip:IsTooltipType(Enum.TooltipDataType.Item)
end

-- Auctionator's native Auction line intercepted while building a tooltip, until addBlock consumes it
local auctionLines = {}
-- Tracks the primary tooltip data table already populated so async Auctionator callbacks and the standalone post-call never double-add
local renderedData = setmetatable({}, { __mode = "k" })

AP.Bridge.TakeAuctionLine(takes, function(tooltip, price, countString)
    auctionLines[tooltip] = { price, countString }
end)

local function addBlock(tooltip, itemRef, fromAuctionator)
    local auctionLine = auctionLines[tooltip]
    auctionLines[tooltip] = nil

    local latestPrice, latestTime = AP.Trend.LatestPrice(itemRef)
    local hourlyAverage, hourlyDays = AP.Trend.HourlyAverage(itemRef)

    local tsm = AP.TSM.Value
    local marketValue, saleAverage = tsm("marketValue", itemRef), tsm("regionSale", itemRef)
    local mode = AP.Trend.Mode()

    local sections = {
        sav = function()
            return (latestPrice or hourlyAverage) and addSection(tooltip, AP.title, savAge(itemRef, latestPrice, latestTime), {
                { "Auction", "tooltipHourlyAuction", money(latestPrice) },
                { "Avg Min Buyout", "tooltipHourlyAverage", money(hourlyAverage) },
                { "Now vs Avg Min Buyout", "tooltipHourlyTrend", AP.Trend.Colorize(AP.Trend.Percent(latestPrice, hourlyAverage), mode, hourlyDays) },
            })
        end,
        auctionator = function()
            if not AP.Bridge.Available() then return false end
            local lastPrice, priceKey = AP.Bridge.AuctionPrice(itemRef)
            local average, days, averageKey = AP.Trend.AverageFor(itemRef)
            local shownPrice = auctionLine and auctionLine[1]
            if not fromAuctionator and not shownPrice then shownPrice = lastPrice end
            local priceCount = auctionLine and auctionLine[2] or ""
            return (shownPrice or average) and addSection(tooltip, "Auctionator", auctionatorAge(priceKey or averageKey), {
                { "Auction" .. priceCount, "tooltipAuctionatorAuction", money(shownPrice) },
                { "Avg Min Buyout", "tooltipAverage", money(average) },
                { "Now vs Avg Min Buyout", "tooltipAverageTrend", AP.Trend.Colorize(AP.Trend.Percent(lastPrice, average), mode, days) },
            })
        end,
        -- The heading goes in only over a ticked row with a figure, so items TSM lacks get none. While TSM is installed
        -- but disabled, priced items say how to get the figures back
        tsm = function()
            if AP.TSM.IsDisabled() then
                if not (AP.DB().tooltipTSMHint and (latestPrice or hourlyAverage)) then return false end
                addHeading(tooltip, "TSM")
                GameTooltip_AddDisabledLine(tooltip, "Enable the TradeSkillMaster addon.", false, ROW_INDENT)
                return true
            end
            local built = AP.TSM.BuiltTime()
            return addSection(tooltip, "TSM", built and AP.Age(built), {
                { "Min Buyout", "tooltipMinBuyout", money(tsm("minBuyout", itemRef)) },
                { "Market Value", "tooltipMarketValue", money(marketValue) },
                { "Now vs Market Value", "tooltipMarketTrend", AP.Trend.Colorize(AP.Trend.Percent(latestPrice, marketValue), mode) },
                { "Recent Value", "tooltipRecent", money(tsm("marketValueRecent", itemRef)) },
                { "60-Day Historical", "tooltipHistorical", money(tsm("historical", itemRef)) },
                { "Auctions", "tooltipNumAuctions", count(tsm("numAuctions", itemRef)) },
                { "Region Market Avg", "tooltipRegionMarket", money(tsm("regionMarketValue", itemRef)) },
                { "Region Historical", "tooltipRegionHistorical", money(tsm("regionHistorical", itemRef)) },
                { "Region Sale Avg", "tooltipRegionSale", money(saleAverage) },
                { "Now vs Region Sale Avg", "tooltipRegionSaleTrend", AP.Trend.Colorize(AP.Trend.Percent(latestPrice, saleAverage), mode) },
                { "Region Sale Rate", "tooltipSaleRate", share(AP.TSM.SaleRate(itemRef)) },
                { "Region Sold per Day", "tooltipSoldPerDay", units(AP.TSM.SoldPerDay(itemRef)) },
            })
        end,
    }
    local added = false
    for source in AP.DB().tooltipOrder:gmatch("%a+") do
        if sections[source] and sections[source]() then added = true end
    end

    -- Resize so the added lines render inside the tooltip frame
    if added then tooltip:Show() end
end

-- When Auctionator is loaded, run right after Auctionator's price lines so no other addon's lines sit between
AP.Bridge.AfterPriceLines(function(tooltip, itemLink)
    if not takes(tooltip) then return end
    local data = tooltip.GetPrimaryTooltipData and tooltip:GetPrimaryTooltipData()
    if data and renderedData[tooltip] == data then return end
    if data then renderedData[tooltip] = data end
    pcall(addBlock, tooltip, itemLink, true)
end)

-- Standalone path (and fallback for items Auctionator's tooltip handlers skip)
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
        if not takes(tooltip) then return end
        if data and renderedData[tooltip] == data then return end
        if data then renderedData[tooltip] = data end
        local _, itemLink = TooltipUtil and TooltipUtil.GetDisplayedItem(tooltip)
        local itemID = data and data.id
        local itemRef = itemLink
        -- Recipes on SetItemKey can carry the crafted item's hyperlink while data.id is the recipe's item ID
        if itemID and (not itemRef or AP.ItemID(itemRef) ~= itemID) then
            itemRef = select(2, C_Item.GetItemInfo(itemID)) or ("i:" .. itemID)
        end
        if itemRef then pcall(addBlock, tooltip, itemRef, false) end
    end)
end
