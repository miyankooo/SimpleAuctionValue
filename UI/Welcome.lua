local _, AP = ...

-- A guide dialog on how the addon gets and shows its prices, once per account at login after an install or an update
-- that changed how it works, and again with /sav intro. Blizzard's dialog chrome as its channel popup uses it
-- (Blizzard_Channels/Mainline/CreateChannelPopup.xml)

-- Raised whenever the guide's message changes, so every account sees the new one once
local GUIDE_VERSION = 3

local SECTIONS = {
    { "Standalone Prices", AP.title .. " runs on its own without Auctionator or TradeSkillMaster. Simple Auction DB "
        .. "brings 14 days of hourly Auction House history once a day after 17:00 UTC." },
    { "Live Spot Scans", "Browse the Auction House or click Full Scan on Blizzard's Buy tab to record live spot prices "
        .. "in the addon's own scan database. Newer in-game scans automatically replace the daily snapshot price." },
    { "Where It Shows", "Item tooltips show the latest spot price, the 7- or 14-day Avg Min Buyout and how they compare. "
        .. "In the Auction House, the Relative column and Highlight Deals use the same market value." },
    { "Optional Auctionator", "With Auctionator installed, its scans get their own Avg Min Buyout section in "
        .. "tooltips and variant market values for gear alongside its tab features." },
    { "TSM Now Needs Its Addon", "The TSM desktop app no longer shares its data with other addons. To see TSM figures "
        .. "and region sale rates, enable TradeSkillMaster under AddOns in the game menu." },
}

-- Dialog metrics from the design rules: width 440, content 24 in from the sides and 40 from the top, sections 24
-- apart, a heading 8 above its body, a 24 px button row a section break under the text and 24 above the bottom
local WIDTH, SIDE, TOP, SECTION, GAP, BUTTON = 440, 24, 40, 24, 8, 24

local dialog

local function build()
    dialog = CreateFrame("Frame", "SimpleAuctionValueGuide", UIParent)
    dialog:SetFrameStrata("DIALOG")
    dialog:SetToplevel(true)
    dialog:SetClampedToScreen(true)
    dialog:SetMovable(true)
    dialog:EnableMouse(true)
    dialog:RegisterForDrag("LeftButton")
    dialog:SetScript("OnDragStart", dialog.StartMoving)
    dialog:SetScript("OnDragStop", dialog.StopMovingOrSizing)
    dialog:SetPoint("CENTER")
    dialog:Hide()
    tinsert(UISpecialFrames, dialog:GetName())

    CreateFrame("Frame", nil, dialog, "DialogBorderTemplate")
    CreateFrame("Frame", nil, dialog, "DialogHeaderTemplate"):Setup(AP.title)
    local close = CreateFrame("Button", nil, dialog, "UIPanelCloseButton")
    -- 2 px in from the corner, as the channel popup's close button (CreateChannelPopup.xml:73-75)
    close:SetPoint("TOPRIGHT", -2, -2)
    close:SetScript("OnClick", function() dialog:Hide() end)

    local column, y = WIDTH - 2 * SIDE, TOP
    for index, section in ipairs(SECTIONS) do
        if index > 1 then y = y + SECTION end
        local heading = dialog:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        heading:SetPoint("TOPLEFT", SIDE, -y)
        heading:SetText(section[1])
        y = y + math.ceil(heading:GetStringHeight() / 4) * 4 + GAP
        local body = dialog:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        body:SetPoint("TOPLEFT", SIDE, -y)
        body:SetWidth(column)
        body:SetJustifyH("LEFT")
        body:SetSpacing(4)
        body:SetText(section[2])
        y = y + math.ceil(body:GetStringHeight() / 4) * 4
    end

    -- Each button fits its text with a dialog's padding on both sides, rounded up to the 8 px grid
    local function fit(button)
        button:SetSize(math.ceil((button:GetFontString():GetStringWidth() + 2 * SIDE) / 8) * 8, BUTTON)
    end
    local okay = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
    okay:SetText(OKAY)
    fit(okay)
    okay:SetPoint("BOTTOMRIGHT", -SIDE, SIDE)
    okay:SetScript("OnClick", function() dialog:Hide() end)
    local settings = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
    settings:SetText(SETTINGS)
    fit(settings)
    settings:SetPoint("RIGHT", okay, "LEFT", -GAP, 0)
    settings:SetScript("OnClick", function()
        dialog:Hide()
        AP.OpenSettings()
    end)

    dialog:SetSize(WIDTH, math.ceil((y + SECTION + BUTTON + SIDE) / 8) * 8)
end

function AP.ShowGuide()
    if not dialog then build() end
    dialog:Show()
    AP.DB().guideSeen = GUIDE_VERSION
end

-- The guide now, and the Full Scan help tip again: at once while Full Scan shows, otherwise at its next show
function AP.ReplayIntro()
    AP.ShowGuide()
    AP.DB().tipSeen = nil
    AP.FullScanButton.ShowTip()
end

EventUtil.ContinueOnPlayerLogin(function()
    if AP.DB().guideSeen ~= GUIDE_VERSION then AP.ShowGuide() end
end)
