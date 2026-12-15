local _, AP = ...

-- Rows right under Auctionator's own Vendor line on item tooltips, which stays as Auctionator writes it. A section per
-- source that has figures, its name followed by the age of its data:
-- Simple Auction Value, from the hourly prices of the player's own Auction House: the lowest price of the latest
-- snapshot, the Avg Min Buyout of the hourly lowest prices, and that lowest price against it.
-- Auctionator: its Auction line, moved in from above with its stack count, the Avg Min Buyout of its daily lowest
-- prices, and Auctionator's last minimum buyout against it.
-- TSM, from the TSM desktop app: TSM's Market Value of the player's own Auction House and the same minimum buyout
-- against it; the region sale average, what items actually sell for, and the minimum buyout against that; the region
-- sale rate; on request every other figure TSM has, of the player's own Auction House and of the region. The sections
-- follow the order picked on the Tooltip settings page. The region rows say so in their
-- labels, since they mix every ruleset and both factions. Every percentage, Now vs ..., starts from its section's own
-- latest price, Auctionator's being the price its Auction line shows, and each label names the figure it measures
-- against. Each
-- row shows only with its figure and while its box on the Tooltip settings page is ticked, and a heading only over a
-- row that shows. Prices are for one item

-- Only the two player-facing tooltips get the block
local PLAYER_TOOLTIPS = { [GameTooltip] = true, [ItemRefTooltip] = true }

local function money(amount)
    return amount and GetMoneyString(amount, true)
end

-- A count of auctions with thousands separators
local function count(amount)
    return amount and BreakUpLargeNumbers(amount)
end

-- Units sold per day: whole units with thousands separators from 10, one decimal from 1, three below, as finely as TSM
-- records it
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

-- When Auctionator last got a price for the key: to the minute once the addon saw it, otherwise in Auctionator's
-- whole scan days, "<1d" for a price from today
local function auctionatorAge(dbKey)
    if dbKey == nil then return nil end
    local seen = AP.Bridge.SeenTime(dbKey)
    if seen then return AP.Age(seen) end
    local days = AP.Bridge.PriceAge(dbKey)
    if days then return days == 0 and "<1d" or ("%dd"):format(days) end
    return nil
end

-- A source's sub-heading in gold, the colour of Auctionator's Vendor and Auction labels above it, the age of its data
-- after it in grey brackets: "Auctionator (13m)"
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

-- Whether a tooltip gets the block: a player tooltip that shows one item. Auctionator also prices every item of a mail
-- with several, on a tooltip that is no item tooltip
local function takes(tooltip)
    return PLAYER_TOOLTIPS[tooltip] and tooltip:IsTooltipType(Enum.TooltipDataType.Item)
end

-- Auctionator's Auction line of the tooltip being built, { price, countString }, until the block takes it
local auctionLines = {}

AP.Bridge.TakeAuctionLine(takes, function(tooltip, price, countString)
    auctionLines[tooltip] = { price, countString }
end)

local function addBlock(tooltip, itemLink)
    local auctionLine = auctionLines[tooltip] or {}
    auctionLines[tooltip] = nil
    local hourlyPrice, hourlyAverage, hourlyDays = AP.Prices.Latest(itemLink), AP.Trend.HourlyAverage(itemLink)
    local lastPrice, priceKey = AP.Bridge.AuctionPrice(itemLink)
    local average, days, averageKey = AP.Trend.AverageFor(itemLink)
    local tsm = AP.TSM.Value
    local marketValue, saleAverage = tsm("marketValue", itemLink), tsm("regionSale", itemLink)
    local mode = AP.Trend.Mode()

    local sections = {
        sav = function()
            return hourlyAverage and addSection(tooltip, AP.title, AP.Age(AP.Prices.Time()), {
                { "Auction", "tooltipHourlyAuction", money(hourlyPrice) },
                { "Avg Min Buyout", "tooltipHourlyAverage", money(hourlyAverage) },
                { "Now vs Avg Min Buyout", "tooltipHourlyTrend", AP.Trend.Colorize(AP.Trend.Percent(hourlyPrice, hourlyAverage), mode, hourlyDays, itemLink) },
            })
        end,
        auctionator = function()
            return (auctionLine[1] or average) and addSection(tooltip, "Auctionator", auctionatorAge(priceKey or averageKey), {
                { "Auction" .. (auctionLine[2] or ""), "tooltipAuctionatorAuction", money(auctionLine[1]) },
                { "Avg Min Buyout", "tooltipAverage", money(average) },
                { "Now vs Avg Min Buyout", "tooltipAverageTrend", AP.Trend.Colorize(AP.Trend.Percent(lastPrice, average), mode, days, itemLink) },
            })
        end,
        -- The heading goes in only over a ticked row with a figure, so items TSM lacks get none
        tsm = function()
            local built = AP.TSM.BuiltTime()
            return addSection(tooltip, "TSM", built and AP.Age(built), {
                { "Min Buyout", "tooltipMinBuyout", money(tsm("minBuyout", itemLink)) },
                { "Market Value", "tooltipMarketValue", money(marketValue) },
                { "Now vs Market Value", "tooltipMarketTrend", AP.Trend.Colorize(AP.Trend.Percent(lastPrice, marketValue), mode, nil, itemLink) },
                { "Recent Value", "tooltipRecent", money(tsm("marketValueRecent", itemLink)) },
                { "60-Day Historical", "tooltipHistorical", money(tsm("historical", itemLink)) },
                { "Auctions", "tooltipNumAuctions", count(tsm("numAuctions", itemLink)) },
                { "Region Market Avg", "tooltipRegionMarket", money(tsm("regionMarketValue", itemLink)) },
                { "Region Historical", "tooltipRegionHistorical", money(tsm("regionHistorical", itemLink)) },
                { "Region Sale Avg", "tooltipRegionSale", money(saleAverage) },
                { "Now vs Region Sale Avg", "tooltipRegionSaleTrend", AP.Trend.Colorize(AP.Trend.Percent(lastPrice, saleAverage), mode, nil, itemLink) },
                { "Region Sale Rate", "tooltipSaleRate", share(AP.TSM.SaleRate(itemLink)) },
                { "Region Sold per Day", "tooltipSoldPerDay", units(AP.TSM.SoldPerDay(itemLink)) },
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

-- Right after Auctionator's own price lines, in the same call that adds them, so other addons' tooltip lines, such as
-- Questie's or RestedXP's, never come between; also when Auctionator adds its lines later, once an item's data has
-- loaded
AP.Bridge.AfterPriceLines(function(tooltip, itemLink)
    if takes(tooltip) then
        pcall(addBlock, tooltip, itemLink)
    end
end)
