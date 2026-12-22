local _, AP = ...

-- "Sale Scan": one live price search per distinct bag item on Auctionator's Selling tab, sequentially through
-- Blizzard's throttled AH API, recording each cheapest buyout into our spot-price database (and Auctionator's database)
-- so the Relative column and bag glow reflect current prices.
AP.SaleScan = {}

if not AP.Bridge.Available() then
    function AP.SaleScan.Ensure() return true end
    return
end

local BUTTON_LABEL = "Sale Scan"

-- Fixed, so the counting label never resizes the button
local BUTTON_WIDTH = 112

-- A search the server never answers is skipped after this
local QUERY_TIMEOUT_SECONDS = 8

local scanButton

-- queue holds the bag items still to scan (nil while idle), expected the item key of the in-flight search
local state = {
    queue = nil,
    total = 0,
    expected = nil,
    timeout = nil,
}

-- Auctionator runs one item search at a time, so a scan would cancel the slotted item's own price search
local function hasSaleItem()
    local saleItem = AuctionatorSellingFrame and AuctionatorSellingFrame.SaleItemFrame
    return saleItem ~= nil and saleItem.itemInfo ~= nil
end

local function cancelTimeout()
    if state.timeout then
        state.timeout:Cancel()
        state.timeout = nil
    end
end

local function stop()
    if not state.queue then return end
    cancelTimeout()
    state.queue = nil
    state.expected = nil
    if scanButton then scanButton:SetText(BUTTON_LABEL) end
end

local nextQuery

-- Gear searches with the bare key so every suffix variant answers
local function runQuery(item)
    local isGear = AP.IsEquipment(item.classID)
    local itemKey = isGear and AP.BaseItemKey(item.itemID) or C_AuctionHouse.MakeItemKey(item.itemID)
    state.expected = itemKey
    scanButton:SetText(("%s %d/%d"):format(BUTTON_LABEL, state.total - #state.queue, state.total))
    if not AP.Scan.SearchItem(itemKey, isGear) then
        nextQuery()
        return
    end
    state.timeout = C_Timer.NewTimer(QUERY_TIMEOUT_SECONDS, nextQuery)
end

nextQuery = function()
    if not state.queue then return end
    cancelTimeout()
    local item = table.remove(state.queue, 1)
    if not item then
        stop()
        return
    end
    runQuery(item)
end

-- Cheapest listing with a buyout; bid-only listings say nothing about the price an item sells for at once
local function cheapestBuyout(itemKey)
    local best
    for index = 1, C_AuctionHouse.GetNumItemSearchResults(itemKey) do
        local result = C_AuctionHouse.GetItemSearchResultInfo(itemKey, index)
        local buyout = result and result.buyoutAmount
        if buyout and buyout > 0 and (not best or buyout < best.buyoutAmount) then
            best = result
        end
    end
    return best
end

local function recordItemResult(itemKey)
    local result = cheapestBuyout(itemKey)
    if result then
        AP.Scan.Record(itemKey.itemID, result.buyoutAmount)
        AP.Bridge.RecordPrice(result.itemKey, result.buyoutAmount)
    end
end

local function recordCommodityResult(itemID)
    if C_AuctionHouse.GetCommoditySearchResultsQuantity(itemID) == 0 then return end
    local result = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, 1)
    if result and result.unitPrice and result.unitPrice > 0 then
        AP.Scan.Record(itemID, result.unitPrice)
        AP.Bridge.RecordPrice(C_AuctionHouse.MakeItemKey(itemID), result.unitPrice)
    end
end

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED")
watcher:RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED")
watcher:RegisterEvent("AUCTION_HOUSE_CLOSED")
watcher:SetScript("OnEvent", function(_, event, payload)
    local expected = state.expected
    if not state.queue or not expected then return end
    if event == "AUCTION_HOUSE_CLOSED" then
        stop()
        return
    elseif event == "ITEM_SEARCH_RESULTS_UPDATED" then
        if type(payload) ~= "table" or not AP.SameItemKey(payload, expected) then return end
        recordItemResult(payload)
    elseif event == "COMMODITY_SEARCH_RESULTS_UPDATED" then
        if payload ~= expected.itemID then return end
        recordCommodityResult(payload)
    else
        return
    end

    AP.BagGlow.Repaint()
    nextQuery()
end)

-- Stop cleanly if the player selects an item in Auctionator's Selling tab mid-scan
if AP.Bridge.Available() and Auctionator.Selling and Auctionator.Selling.Events then
    AP.Bridge.Listen({ Auctionator.Selling.Events.SellSearchStart }, stop)
end

-- Distinct auctionable items shown in the bag panel
local function bagItems()
    local seen, items = {}, {}
    AP.BagGlow.EachButton(function(_, info)
        if info.itemID and not seen[info.itemID] then
            seen[info.itemID] = true
            items[#items + 1] = info
        end
    end)
    return items
end

local function start()
    if state.queue or hasSaleItem() then return end
    local items = bagItems()
    if #items == 0 then return end

    state.queue = items
    state.total = #items
    nextQuery()
end

local function addSlottedWarning(tooltip)
    if hasSaleItem() then
        GameTooltip_AddErrorLine(tooltip, "Clear the item in the sale slot first.")
    end
end

-- Greyed out while an item is slotted; the tooltip still shows and says why
local function updateEnabled()
    if scanButton then scanButton:SetEnabled(not hasSaleItem()) end
end

-- Sale Scan Button on the settings page shows or hides it; hidden, a scan under way stops
AP.OnSettingsChanged(function()
    if not scanButton then return end
    local shown = AP.DB().saleScanButton
    if not shown then stop() end
    scanButton:SetShown(shown)
end)

-- Under the prices inset on Auctionator's Selling tab; nothing to place when Auctionator is not loaded
function AP.SaleScan.Ensure()
    if not AP.Bridge.Available() then return true end
    if scanButton then return true end
    local sellingFrame = AuctionatorSellingFrame
    local inset = sellingFrame and sellingFrame.HistoricalPriceInset
    local saleItem = sellingFrame and sellingFrame.SaleItemFrame
    if not inset or not saleItem then return false end

    local button = AP.CreateButton(sellingFrame, BUTTON_LABEL, BUTTON_WIDTH)
    AP.AttachTooltip(button, function(tooltip)
        GameTooltip_SetTitle(tooltip, BUTTON_LABEL)
        GameTooltip_AddNormalLine(tooltip, "Runs one live price search for every item in the bag panel, so tooltips and the bag glow use live prices. Click again to cancel. Needs an empty sale slot.")
        addSlottedWarning(tooltip)
    end)
    button:SetPoint("TOPRIGHT", inset, "BOTTOMRIGHT", 0, -4)
    button:SetMotionScriptsWhileDisabled(true)
    button:SetScript("OnClick", function()
        if state.queue then stop() else start() end
    end)

    sellingFrame:HookScript("OnHide", stop)

    -- Auctionator calls Update after every change of the slotted item, including resets after posting
    hooksecurefunc(saleItem, "Update", updateEnabled)

    scanButton = button
    button:SetShown(AP.DB().saleScanButton)
    updateEnabled()
    return true
end
