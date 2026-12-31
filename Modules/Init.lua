local addonName, AP = ...

-- The toc Title, the addon's in-game name, for chat lines, the settings page and the addon menu
AP.title = C_AddOns.GetAddOnMetadata(addonName, "Title")

-- Setting defaults; the settings panel uses the same keys as its variable keys
AP.Defaults = {
    -- What the auction lists' percentages, the deal glows and the bag glow measure against: List Average (hourly API),
    -- Auctionator List Average, TSM Market Value or TSM Region Sale Avg (AP.Trend.MarketValue)
    measureAgainst = "average",
    -- Days of lowest prices the Avg Min Buyout averages, 7 or 14
    averageDays = 7,
    -- Each feature in the Auction House, all on by default: the Relative column in Blizzard's and Auctionator's lists,
    -- deal threshold and glows, Full Scan, Sale Scan and selling glow and threshold
    columnAuctionator = true,
    columnBlizzard = true,
    dealThresholdPct = 20,
    highlightDeals = true,
    bagGlow = true,
    fullScanButton = true,
    saleScanButton = true,
    sellThresholdPct = 15,
    -- The tooltip's sections in order, then each row the addon adds to them. The core rows show by default; TSM's
    -- other figures are extras
    tooltipOrder = "sav auctionator tsm",
    tooltipHourlyAuction = true,
    tooltipHourlyAverage = true,
    tooltipHourlyTrend = true,
    tooltipAuctionatorAuction = true,
    tooltipAverage = true,
    tooltipAverageTrend = true,
    tooltipTSMHint = true,
    tooltipMarketValue = true,
    tooltipMarketTrend = true,
    tooltipHistorical = false,
    tooltipRegionSale = true,
    tooltipRegionSaleTrend = true,
    tooltipSaleRate = true,
    tooltipSoldPerDay = false,
    tooltipMinBuyout = false,
    tooltipRecent = false,
    tooltipNumAuctions = false,
    tooltipRegionMarket = false,
    tooltipRegionHistorical = false,
}

-- The table last seeded, so the defaults are filled once per saved table instead of on every call
local seededDB

-- Account-wide store for the settings. Seeds missing defaults itself, so readers never see nil even before the settings panel registers
function AP.DB()
    if type(SimpleAuctionValueSettings) ~= "table" then
        SimpleAuctionValueSettings = {}
    end
    if seededDB ~= SimpleAuctionValueSettings then
        for key, value in pairs(AP.Defaults) do
            if SimpleAuctionValueSettings[key] == nil then SimpleAuctionValueSettings[key] = value end
        end
        seededDB = SimpleAuctionValueSettings
    end
    return SimpleAuctionValueSettings
end

-- The saved table is made at load, so readers find it filled
EventUtil.ContinueOnAddOnLoaded(addonName, function()
    AP.DB()
end)

-- ===== Setting changes =====
-- Bumped on every change of a setting, so the list painters, which keep it per row, repaint the rows it changes
AP.settingsRevision = 0
local settingsListeners = {}

-- fn runs after every change of a setting, such as Auctionator's lists working out their rows again
function AP.OnSettingsChanged(fn)
    settingsListeners[#settingsListeners + 1] = fn
end

function AP.SettingsChanged()
    AP.settingsRevision = AP.settingsRevision + 1
    for _, fn in ipairs(settingsListeners) do fn() end
end

-- The player's own Auction House as TSM and the hourly prices name it: the ruleset, then the faction, such as
-- PvP-Alliance (TSM's LibTSMWoW Util/SessionInfo.lua)
function AP.HouseKey()
    local isActive, rule = C_GameRules.IsGameRuleActive, Enum.GameRule
    local roleplay, pvp = isActive(rule.RPRuleset), isActive(rule.PvPRuleset)
    local ruleset = isActive(rule.HardcoreRuleset) and "Hardcore" or roleplay and pvp and "Roleplay PvP"
        or roleplay and "Roleplay" or pvp and "PvP" or "Normal"
    return ruleset .. "-" .. UnitFactionGroup("player")
end

-- The item ID of a link, an item string such as i:2589 or an auction item key; nil for anything else
function AP.ItemID(itemRef)
    if type(itemRef) == "table" then return itemRef.itemID end
    if type(itemRef) == "string" then return tonumber(itemRef:match("item:(%d+)") or itemRef:match("^i:(%d+)")) end
    if type(itemRef) == "number" then return itemRef end
    return nil
end

-- Weapons, armor and profession tools, which sell less often than stackable items
function AP.IsEquipment(classID)
    return classID == Enum.ItemClass.Weapon or classID == Enum.ItemClass.Armor or classID == Enum.ItemClass.Profession
end

-- Bare item key for a gear search or a row that carries only an item ID
function AP.BaseItemKey(itemID)
    return { itemID = itemID, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 }
end

function AP.SameItemKey(a, b)
    return a ~= nil and b ~= nil and a.itemID == b.itemID and (a.itemLevel or 0) == (b.itemLevel or 0)
        and (a.itemSuffix or 0) == (b.itemSuffix or 0) and (a.battlePetSpeciesID or 0) == (b.battlePetSpeciesID or 0)
end

-- "13m" for a time(): minutes within the hour, hours within the day, days after that
function AP.Age(when)
    local minutes = math.max(0, math.floor((time() - when) / 60))
    if minutes < 60 then return ("%dm"):format(math.max(1, minutes)) end
    if minutes < 1440 then return ("%dh"):format(math.floor(minutes / 60)) end
    return ("%dd"):format(math.floor(minutes / 1440))
end

-- Every chat line: the bracketed title in the gold of Blizzard's own chat links, the message uncoloured
function AP.Print(message)
    print(NORMAL_FONT_COLOR:WrapTextInColorCode("[" .. AP.title .. "]") .. ": " .. message)
end

-- Another addon's link may be secret. issecretvalue is declared SecretArguments = "AllowedWhenUntainted"; whether the
-- flag makes it raise for addon code is unsettled, so pcall answers right either way, because a raise means secret,
-- and nil never reaches the predicate.
function AP.CanAccess(value)
    if value == nil then return true end

    local ok, secret = pcall(issecretvalue, value)
    return ok and not secret
end

-- Text in a font role: GameFontNormal (heading, gold), GameFontHighlight (body, white), GameFontDisable (muted,
-- grey), GameFontNormalLarge (title, 16 px, a dialog's subject line only).
function AP.CreateText(parent, fontObject, layer)
    local text = parent:CreateFontString(nil, layer or "ARTWORK")
    text:SetFontObject(fontObject or GameFontHighlight)
    text:SetJustifyH("LEFT")
    return text
end

-- A GameTooltip owned by the hovered frame, filled with Blizzard's GameTooltip_* line helpers. A frame whose
-- template already sets OnEnter gets HookScript instead.
function AP.AttachTooltip(frame, fill, anchor)
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, anchor or "ANCHOR_RIGHT")
        fill(GameTooltip, self)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", GameTooltip_Hide)
end

-- A content button one row (24) tall. Without a width it fits its label the way UIPanelButtonTemplate's FitToText
-- does (text plus 40, SecureUIPanelTemplates.xml:42), at least 64, rounded up to 8 so neighbours share widths.
function AP.CreateButton(parent, label, width)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetText(label)
    width = width or math.max(64, math.ceil((button:GetTextWidth() + 40) / 8) * 8)
    button:SetSize(width, 24)
    return button
end

-- CheckboxWithLabelTemplate (Blizzard_SharedXML/Shared/Button/CheckButtonTemplates.xml:78), the minimal art Blizzard's
-- Settings use, at the 24 px AddonList gives it (Blizzard_AddOnList/AddonList.xml:73-74). The label joins the hit rect,
-- so a click on it toggles the box.
function AP.CreateCheckbox(parent, label)
    local checkbox = CreateFrame("CheckButton", nil, parent, "CheckboxWithLabelTemplate")
    checkbox:SetSize(24, 24)
    checkbox.Text:SetFontObject(GameFontHighlight)
    checkbox.Text:ClearAllPoints()
    checkbox.Text:SetPoint("LEFT", checkbox, "RIGHT", 4, 0)
    checkbox.Text:SetText(label)
    checkbox:SetHitRectInsets(0, -(4 + checkbox.Text:GetStringWidth()), 0, 0)
    return checkbox
end
