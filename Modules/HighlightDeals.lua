local _, AP = ...

-- "Highlight Deals", a checkbox beside Full Scan on Blizzard's Buy tab and (when installed) Auctionator's Shopping tab.
-- While ticked, deals glow green in every buy list; unticked, no row glows. A deal is at least 20% under the market
-- value, and with TradeSkillMaster enabled sells at least its kind's rate (AP.Trend.IsDeal). The label counts deals in the list.
AP.HighlightDeals = {}

local LABEL = "Highlight Deals"

-- Space between the checkbox and Full Scan, the gap between related controls
local GAP = 8

-- Blizzard's own row highlight, the glow deal rows take in every buy list, in the green of a deal's percentage
local GLOW_ATLAS = "auctionhouse-ui-row-highlight"
AP.HighlightDeals.DEAL_COLOR = GREEN_FONT_COLOR

-- Auctionator's buy lists, by the global name of the frame holding each
local LISTING_HOLDERS = { "AuctionatorShoppingFrame", "AuctionatorBuyItemFrame", "AuctionatorBuyCommodityFrame" }
local COUNTED_HOLDER = "AuctionatorShoppingFrame"

local blizzardCheckbox, auctionatorCheckbox
local blizzardHooked = false
local attached = {}

function AP.HighlightDeals.IsOn()
    return AP.DB().highlightDeals ~= false
end

local function setCheckboxLabel(box, deals)
    if not box then return end
    local label = deals and ("%s (%d)"):format(LABEL, deals) or LABEL
    box.Text:SetText(label)
    box:SetHitRectInsets(0, -(4 + box.Text:GetStringWidth()), 0, 0)
end

-- ===== Auctionator's rows =====
local glows = setmetatable({}, { __mode = "k" })

local function paintRow(_, row)
    local rowData = row.rowData
    if AP.HighlightDeals.IsOn() and type(rowData) == "table" and rowData.apDeal then
        local glow = glows[row]
        if not glow then
            -- Over the row stripe Auctionator draws in OVERLAY at sublevel 0
            glow = row:CreateTexture(nil, "OVERLAY", nil, 1)
            glow:SetAtlas(GLOW_ATLAS)
            glow:SetAllPoints()
            glow:SetBlendMode("ADD")
            glow:SetVertexColor(AP.HighlightDeals.DEAL_COLOR:GetRGB())
            glows[row] = glow
        end
        glow:Show()
    elseif glows[row] then
        glows[row]:Hide()
    end
end

local function updateAuctionatorCount()
    if not auctionatorCheckbox then return end
    local provider = _G[COUNTED_HOLDER] and _G[COUNTED_HOLDER].DataProvider
    local results = provider and provider.results
    local size = type(results) == "table" and #results or 0
    if size == 0 then
        setCheckboxLabel(auctionatorCheckbox, nil)
        return
    end
    local deals = 0
    for index = 1, size do
        if results[index].apDeal then deals = deals + 1 end
    end
    setCheckboxLabel(auctionatorCheckbox, deals)
end

local function updateBlizzardCount()
    if not blizzardCheckbox then return end
    local browse = AuctionHouseFrame and AuctionHouseFrame.BrowseResultsFrame
    local results = browse and browse.browseResults
    local size = type(results) == "table" and #results or 0
    if size == 0 then
        setCheckboxLabel(blizzardCheckbox, nil)
        return
    end
    local deals = 0
    for index = 1, size do
        local entry = results[index]
        local itemRef = entry and AP.Trend.RefFor(entry)
        if itemRef then
            local _, pct, trusted = AP.Trend.Relative(entry.minPrice, itemRef, AP.Trend.UP_RED)
            if AP.Trend.IsDeal(pct, trusted, itemRef) then deals = deals + 1 end
        end
    end
    setCheckboxLabel(blizzardCheckbox, deals)
end

local function attachListings()
    if not AP.Bridge.Available() then return true end
    local done = true
    for _, holderName in ipairs(LISTING_HOLDERS) do
        local holder = _G[holderName]
        local listing = holder and holder.ResultsListing
        local scrollBox = listing and listing.ScrollArea and listing.ScrollArea.ScrollBox
        if not attached[holderName] and scrollBox then
            ScrollUtil.AddInitializedFrameCallback(scrollBox, paintRow, AP)
            if holderName == COUNTED_HOLDER then
                hooksecurefunc(listing, "UpdateTable", updateAuctionatorCount)
            end
            attached[holderName] = true
        end
        done = done and attached[holderName] == true
    end
    return done
end

-- ===== Checkboxes =====
local function kindRule(kind, items, below, rates)
    local rule = ("%s at least %d%% below %s"):format(items, AP.Trend.DealThreshold(), below)
    if rates then
        rule = rule .. (" that TSM sees sell at least %d%% of the time in the region"):format(kind.rate)
    end
    return rule
end

local function fillTooltip(tooltip)
    GameTooltip_SetTitle(tooltip, LABEL)
    local rates = AP.TSM.HasSaleRates()
    local average = AP.Trend.ReferenceName()
    GameTooltip_AddNormalLine(tooltip, "Ticked, deals glow green in every buy list: "
        .. kindRule(AP.Trend.GEAR, "gear", average, rates) .. ", and "
        .. kindRule(AP.Trend.OTHER, "all other items", "it", rates)
        .. ". The number counts the deals in these results.")
end

local function placeCheckbox(box, scanButton)
    if not (box and scanButton) then return end
    box:ClearAllPoints()
    if AP.DB().fullScanButton then
        box:SetPoint("LEFT", scanButton, "RIGHT", GAP, 0)
    else
        box:SetPoint("LEFT", scanButton, "LEFT", 0, 0)
    end
end

local function makeCheckbox(parent, scanButton)
    local box = AP.CreateCheckbox(parent, LABEL)
    placeCheckbox(box, scanButton)
    box:SetChecked(AP.HighlightDeals.IsOn())
    AP.AttachTooltip(box, fillTooltip)
    box:SetScript("OnClick", function(self)
        local checked = self:GetChecked()
        AP.DB().highlightDeals = checked
        PlaySound(checked and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
        AP.SettingsChanged()
    end)
    return box
end

-- Sync both checkboxes and the Blizzard deal count whenever a setting changes
AP.OnSettingsChanged(function()
    local on = AP.HighlightDeals.IsOn()
    if blizzardCheckbox then
        blizzardCheckbox:SetChecked(on)
        placeCheckbox(blizzardCheckbox, AP.FullScanButton.BlizzardButton())
        updateBlizzardCount()
    end
    if auctionatorCheckbox then
        auctionatorCheckbox:SetChecked(on)
        placeCheckbox(auctionatorCheckbox, AP.FullScanButton.Button())
        updateAuctionatorCount()
    end
end)

function AP.HighlightDeals.Ensure()
    if not blizzardCheckbox then
        local browse = AuctionHouseFrame and AuctionHouseFrame.BrowseResultsFrame
        local scanButton = AP.FullScanButton.BlizzardButton()
        if browse and scanButton then
            blizzardCheckbox = makeCheckbox(browse, scanButton)
            if not blizzardHooked then
                blizzardHooked = true
                hooksecurefunc(browse, "UpdateBrowseResults", updateBlizzardCount)
                hooksecurefunc(browse, "Reset", updateBlizzardCount)
            end
            updateBlizzardCount()
        end
    end

    if not AP.Bridge.Available() then return blizzardCheckbox ~= nil end

    local listingsReady = attachListings()
    if not auctionatorCheckbox then
        local scanButton = AP.FullScanButton.Button()
        if scanButton then
            auctionatorCheckbox = makeCheckbox(scanButton:GetParent(), scanButton)
            updateAuctionatorCount()
        end
    end
    return blizzardCheckbox ~= nil and auctionatorCheckbox ~= nil and listingsReady
end
