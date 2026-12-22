local _, AP = ...

-- "Full Scan" on Blizzard's Buy tab and (when installed) Auctionator's Shopping tab: runs our own standalone browse
-- scan (AP.Scan) to capture live spot prices for every item on the Auction House and shows scan progress in its label.
AP.FullScanButton = {}

local BUTTON_LABEL = "Full Scan"

-- Fixed, so the progress label never resizes the button or moves the checkbox after it
local BUTTON_WIDTH = 112

-- How long the final percentage stays before the label returns to Full Scan
local RESULT_SECONDS = 2

local TIP_TEXT = "Click Full Scan to load live spot prices for every item on the Auction House."

local blizzardButton, auctionatorButton
local tips = {}
local resetTimer
local lastPercent = 0
local scanLabel

local function forEachButton(fn)
    if blizzardButton then fn(blizzardButton) end
    if auctionatorButton then fn(auctionatorButton) end
end

local function setLabel(text)
    scanLabel = text
    forEachButton(function(button) button:SetText(text or BUTTON_LABEL) end)
end

local function cancelReset()
    if resetTimer then
        resetTimer:Cancel()
        resetTimer = nil
    end
end

local function percentLabel(percent)
    return ("%s %d%%"):format(BUTTON_LABEL, percent)
end

local function showProgress(percent)
    cancelReset()
    lastPercent = percent
    setLabel(percentLabel(percent))
end

-- Green at 100% after a finished scan, red at the reached percentage after a failed one, then back to Full Scan
local function showResult(percent, color)
    cancelReset()
    setLabel(color:WrapTextInColorCode(percentLabel(percent)))
    resetTimer = C_Timer.NewTimer(RESULT_SECONDS, function()
        resetTimer = nil
        setLabel(nil)
    end)
end

AP.Scan.OnEvent(function(step, progress)
    if step == "start" then
        showProgress(0)
    elseif step == "progress" then
        showProgress(math.min(99, math.floor((progress or 0) * 100)))
    elseif step == "complete" then
        showResult(100, GREEN_FONT_COLOR)
    elseif step == "failed" then
        showResult(lastPercent, RED_FONT_COLOR)
    end
end)

-- Full Scan Button decides whether both buttons show
AP.OnSettingsChanged(function()
    local shown = AP.DB().fullScanButton
    forEachButton(function(button) button:SetShown(shown) end)
end)

-- Blizzard's yellow glowing callout as an own HelpTipTemplate frame, never HelpTip:Show's shared pool
local function AttachTip(target, text, targetPoint, relativeRegion)
    local tip
    local info = {
        text = text,
        buttonStyle = HelpTip.ButtonStyle.Close,
        targetPoint = targetPoint,
        onAcknowledgeCallback = function() AP.DB().tipSeen = true end,
    }
    local function ShowTip()
        if AP.DB().tipSeen or (tip and tip:IsShown()) then return end
        if not tip then
            tip = CreateFrame("Frame", nil, target, "HelpTipTemplate")
            tip.width = HelpTip.width
            tip:SetWidth(tip.width)
        end
        tip:Reset()
        tip:Init(target, info, relativeRegion or target)
        tip:Show()
    end
    target:HookScript("OnShow", ShowTip)
    if target:IsVisible() then ShowTip() end

    local function Retire()
        if tip and tip.info then tip:Acknowledge() else AP.DB().tipSeen = true end
    end
    tips[#tips + 1] = { target = target, show = ShowTip, retire = Retire }
end

local function retireAllTips()
    for _, entry in ipairs(tips) do entry.retire() end
end

local function fillTooltip(tooltip)
    GameTooltip_SetTitle(tooltip, BUTTON_LABEL)
    GameTooltip_AddNormalLine(tooltip, "Reads the lowest price of every item on the Auction House so tooltips and bag glows use live spot prices.")
    if AP.Scan.IsRunning() then
        GameTooltip_AddNormalLine(tooltip, "Click again to cancel.")
    else
        local last = AP.Scan.LastFullScan()
        GameTooltip_AddNormalLine(tooltip, last and ("Last full scan: %s ago."):format(AP.Age(last))
            or "No full scan on this Auction House yet.")
    end
    if AP.Bridge.BlockedBySearch() then
        GameTooltip_AddErrorLine(tooltip, "Wait for the shopping search to finish first.")
    end
end

local function onClick()
    retireAllTips()
    if AP.Scan.IsRunning() then
        AP.Scan.StopFullScan()
    elseif not AP.Bridge.BlockedBySearch() then
        AP.Scan.StartFullScan()
    end
end

local function makeButton(parent)
    local button = AP.CreateButton(parent, scanLabel or BUTTON_LABEL, BUTTON_WIDTH)
    AP.AttachTooltip(button, fillTooltip)
    button:SetScript("OnClick", onClick)
    button:SetShown(AP.DB().fullScanButton)
    return button
end

function AP.FullScanButton.Button()
    return auctionatorButton
end

function AP.FullScanButton.BlizzardButton()
    return blizzardButton
end

-- /sav intro brings the tip back now while a Full Scan button shows, otherwise at its next show
function AP.FullScanButton.ShowTip()
    for _, entry in ipairs(tips) do
        if entry.target:IsVisible() then entry.show() end
    end
end

-- Places Full Scan on Blizzard's Buy tab (bottom strip right of MoneyFrameInset) and on Auctionator's Shopping tab
function AP.FullScanButton.Ensure()
    if not blizzardButton then
        local browse = AuctionHouseFrame and AuctionHouseFrame.BrowseResultsFrame
        if browse then
            local button = makeButton(browse)
            -- Flush with BrowseResultsFrame's bottom-left, filling the 24 px bottom strip beside MoneyFrameInset
            button:SetPoint("TOPLEFT", browse, "BOTTOMLEFT", 0, 0)
            AttachTip(button, TIP_TEXT, HelpTip.Point.TopEdgeCenter)
            blizzardButton = button
        end
    end

    if not AP.Bridge.Available() then return blizzardButton ~= nil end

    if not auctionatorButton then
        local shoppingFrame = AuctionatorShoppingFrame
        local inset = shoppingFrame and shoppingFrame.ShoppingResultsInset
        local exportButton = shoppingFrame and shoppingFrame.ExportCSV
        if inset and exportButton then
            local button = makeButton(exportButton)
            button:SetPoint("LEFT", inset, "LEFT", 0, 0)
            button:SetPoint("BOTTOM", exportButton, "BOTTOM", 0, 0)
            AttachTip(button, TIP_TEXT, HelpTip.Point.TopEdgeCenter)
            auctionatorButton = button
        end
    end
    return blizzardButton ~= nil and auctionatorButton ~= nil
end
