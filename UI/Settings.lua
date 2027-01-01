local _, AP = ...

-- The addon's pages in Blizzard's Settings window, under Options > AddOns: the Auction House settings and under them
-- Tooltip

local function plusPercent(value) return ("+%d%%"):format(value) end
local function minusPercent(value) return ("-%d%%"):format(value) end

local AUCTIONATOR_MISSING = "Needs the Auctionator addon."
local DB_MISSING = "Needs the Simple Auction DB addon."

-- The worked examples in the sliders' tooltips, on an item with a market value of 10 gold, at the current value
local EXAMPLE_VALUE = 100000

local function money(copper)
    return GetMoneyString(math.floor(copper + 0.5), true)
end

local function dealExample(value)
    return ("At -%d%%, an item with a market value of %s counts as a deal up to %s."):format(value,
        money(EXAMPLE_VALUE), money(EXAMPLE_VALUE * (100 - value) / 100))
end

local function sellExample(value)
    return ("At +%d%%, an item with a market value of %s shows green from %s."):format(value,
        money(EXAMPLE_VALUE), money(EXAMPLE_VALUE * (100 + value) / 100))
end

-- Sections in display order; a row is key, label, help, then for a slider its min, max, step and value formatter, and
-- a row marked checkbox is a checkbox instead, one with a dropdown a dropdown. Every row's tooltip has the help, what
-- the row does, then hint, when to use it, or example, a worked example at the row's current value. A row marked tsm,
-- with the TSM field it shows, greys out while TSM lacks that field's data

-- The Auction House page: what the lists' percentages measure against, how far from it a price counts as good, and
-- each feature the addon adds there. Each option of a dropdown is a value, its label, its help and, for a figure that
-- can be missing, whether its data is loaded and why it is not. A missing one can still be picked, as the List Average
-- stands in until its data returns
local function hasAverageSource()
    return AP.Prices.HasData() or AP.Bridge.Available()
end

local function hasAnyMarketSource()
    return AP.Prices.HasData() or AP.Bridge.Available() or AP.TSM.HasMarketValues() or AP.TSM.HasSaleAverage()
end

local function hasMultipleTooltipSources()
    return AP.Bridge.Available() or AP.TSM.HasAny()
end

local STAND_IN = " The List Average stands in."
local AUCTION_SECTIONS = {
    { "Relative Column", {
        { "averageDays", "Average Over", "How many days of lowest prices the List Average and Auctionator List Average average, in item tooltips and the auction lists.",
            available = hasAverageSource, missing = "Needs Simple Auction DB or Auctionator.",
            dropdown = {
                { 7, "7 Days", "Follows a changing market faster." },
                { 14, "14 Days", "Steadier: a few odd days move it less." },
            } },
        { "measureAgainst", "Measure Against", "The market value every percentage in the auction lists measures against. Deals and items worth selling highlight by the same percentage.",
            available = hasAnyMarketSource, missing = "Needs Simple Auction DB, Auctionator or TSM data.",
            hint = "Where the chosen figure is missing for an item, the List Average stands in.",
            dropdown = {
                { "average", "List Average", "The average of hourly lowest prices on your faction's Auction House. Works without Auctionator or TSM.",
                    loaded = AP.Prices.HasData, missing = function() return DB_MISSING end },
                { "auctionator", "Auctionator List Average", "The average of daily lowest prices from your own Auctionator scans.",
                    loaded = AP.Bridge.Available, missing = function() return AUCTIONATOR_MISSING .. STAND_IN end },
                { "market", "TSM Market Value", "TSM's 14-day average of the cheapest listings, closest to what listings go up at.",
                    loaded = AP.TSM.HasMarketValues, missing = function() return AP.TSM.Missing("marketValue") .. STAND_IN end },
                { "sale", "TSM Region Sale Avg", "What items actually sold for across your region, often below listing prices.",
                    loaded = AP.TSM.HasSaleAverage, missing = function() return AP.TSM.Missing("regionSale") .. STAND_IN end },
            } },
        { "columnBlizzard", "Show in Blizzard AH", "Shows the Relative column in Blizzard's native Auction House lists.", checkbox = true,
            hint = "Deals still highlight there while it is hidden." },
        { "columnAuctionator", "Show in Auctionator", "Shows the Relative column, each listing's price against the market value, in Auctionator's Shopping and Selling tabs and its buy screens.", checkbox = true, auctionator = true,
            hint = "Auctionator's own right-click menu on the column headers can still hide it in one list." },
    } },
    { "Buying", {
        { "dealThresholdPct", "Good Deal Threshold", "While you buy, a price at least this far below the market value shows green and counts as a deal. As far above shows red, anything between yellow.", 5, 90, 1, minusPercent,
            example = dealExample },
        { "highlightDeals", "Highlight Deals", "Deals glow green in every buy list: items at least the Good Deal Threshold below the market value, and with TradeSkillMaster enabled only items that sell often in your region.", checkbox = true,
            hint = "The Highlight Deals checkbox beside Full Scan is the same switch." },
        { "fullScanButton", "Show Full Scan Button", "Shows Full Scan on Blizzard's Buy tab and Auctionator's Shopping tab, which reads live spot prices for every item in one go.", checkbox = true,
            hint = "Hidden, spot prices still refresh whenever you browse or search the Auction House." },
    } },
    { "Selling", {
        { "saleScanButton", "Show Sale Scan Button", "Shows Sale Scan on Auctionator's Selling tab, which refreshes live prices for everything in your bags.", checkbox = true, auctionator = true,
            hint = "Click it before you sell, so the highlights go by live prices." },
        { "bagGlow", "Highlight Items Worth Selling", "Items whose price sits at least the Good Selling Price above the market value glow green in Auctionator's Selling tab.", checkbox = true, auctionator = true,
            hint = "Good Selling Price below sets how far above." },
        { "sellThresholdPct", "Good Selling Price", "While you sell, a price at least this far above the market value shows green, and the item glows green in Auctionator's Selling tab. As far below shows red, anything between yellow.", 5, 100, 1, plusPercent,
            example = sellExample },
    } },
}

-- The Tooltip page: the order of the tooltip's sections, then a checkbox per row the addon adds to item tooltips,
-- headed by the source each row's tooltip heading names. Each order option names the sources short, so it fits the dropdown
local SOURCE_NAMES = { sav = "SAV", auctionator = "Auctionator", tsm = "TSM" }
local function orderOption(value)
    local short = {}
    for source in value:gmatch("%a+") do
        short[#short + 1] = SOURCE_NAMES[source]
    end
    return { value, table.concat(short, ", ") }
end

local TOOLTIP_SECTIONS = {
    { false, {
        { "tooltipOrder", "Section Order", "The order of the sections in item tooltips, each headed by its source.",
            available = hasMultipleTooltipSources, missing = "Needs Auctionator or TradeSkillMaster enabled.",
            hint = "SAV is " .. AP.title .. "'s own prices.",
            dropdown = {
                orderOption("sav auctionator tsm"),
                orderOption("sav tsm auctionator"),
                orderOption("auctionator sav tsm"),
                orderOption("auctionator tsm sav"),
                orderOption("tsm sav auctionator"),
                orderOption("tsm auctionator sav"),
            } },
    } },
    { AP.title, {
        { "tooltipHourlyAuction", "Auction", "The lowest price from your latest in-game scan or Blizzard's latest hourly snapshot, whichever is newer.", checkbox = true,
            hint = "Updates passively as you browse, on Full Scan and daily through Simple Auction DB." },
        { "tooltipHourlyAverage", "Avg Min Buyout", "The average of each hour's lowest price on your Auction House over the last 7 or 14 days, without the cheapest and dearest fifth of the hours.", checkbox = true, db = true,
            hint = "Comes from Simple Auction DB and knows every item listed in those days, scanned or not." },
        { "tooltipHourlyTrend", "Now vs Avg Min Buyout", "How far the latest spot price sits above or below its Avg Min Buyout.", checkbox = true, db = true,
            hint = "+20% means 20% above it: a good time to sell, a poor one to buy. Gray means under 3 days of listings." },
    } },
    { "Auctionator", {
        { "tooltipAuctionatorAuction", "Auction", "The lowest price Auctionator last saw for the item in your scans, moved here from Auctionator's own line.", checkbox = true, auctionator = true,
            hint = "Hold Shift for the price of the whole stack, as Auctionator sets it." },
        { "tooltipAverage", "Avg Min Buyout", "The average of each day's lowest price in your Auctionator scans over the last 7 or 14 days, without the cheapest and dearest fifth of the days.", checkbox = true, auctionator = true,
            hint = "Scan each day you play to keep it current. The heading shows how old the latest price is." },
        { "tooltipAverageTrend", "Now vs Avg Min Buyout", "How far Auctionator's latest price sits above or below its Avg Min Buyout.", checkbox = true, auctionator = true,
            hint = "+20% means 20% above it: a good time to sell, a poor one to buy. Gray means under 3 days of scans." },
    } },
    { "TSM", {
        { "tooltipTSMHint", "Hint While Disabled", "Reminds you in item tooltips to enable TradeSkillMaster while it is installed but disabled.", checkbox = true,
            hint = "Untick it if you keep TradeSkillMaster disabled on purpose." },
        { "tooltipMinBuyout", "Min Buyout", "The lowest buyout in TSM's latest scan of your faction's Auction House.", checkbox = true, tsm = "minBuyout",
            hint = "It is as old as TSM's scan, so an in-game scan is often newer." },
        { "tooltipMarketValue", "Market Value", "TSM's market value for your faction's Auction House: a weighted 14-day average of its cheapest listings.", checkbox = true, tsm = "marketValue",
            hint = "It sits closest to what listings go up at. TradeSkillMaster's own tooltip can show the same figure." },
        { "tooltipMarketTrend", "Now vs Market Value", "How far the latest spot price sits above or below TSM's market value.", checkbox = true, tsm = "marketValue",
            hint = "Above means the item lists high right now, below that it lists cheap." },
        { "tooltipRecent", "Recent Value", "TSM's market value from its latest scan of your faction's Auction House alone, rather than 14 days.", checkbox = true, tsm = "marketValueRecent",
            hint = "Well above the Market Value means prices rose lately, well below that they fell." },
        { "tooltipHistorical", "60-Day Historical", "The 60-day average of TSM's market value for your faction's Auction House.", checkbox = true, tsm = "historical",
            hint = "A market value well above it means prices are high for the season, well below that they are low." },
        { "tooltipNumAuctions", "Auctions", "How many auctions of the item TSM's latest scan of your faction's Auction House found.", checkbox = true, tsm = "numAuctions",
            hint = "Many auctions mean a crowded market, where a sale takes longer." },
        { "tooltipRegionMarket", "Region Market Avg", "The average of TSM's market value over every Auction House in your region, every ruleset and both factions.", checkbox = true, tsm = "regionMarketValue",
            hint = "Far below your own market value means your Auction House lists the item high." },
        { "tooltipRegionHistorical", "Region Historical", "The average of TSM's 60-day historical price over every Auction House in your region.", checkbox = true, tsm = "regionHistorical",
            hint = "A long-term reference that a single quiet Auction House barely moves." },
        { "tooltipRegionSale", "Region Sale Avg", "What the item actually sold for across your region, every ruleset and both factions, from the sales TSM users record.", checkbox = true, tsm = "regionSale",
            hint = "TSM publishes sales per region only, so this is not your faction alone. It often sits below listing prices." },
        { "tooltipRegionSaleTrend", "Now vs Region Sale Avg", "How far the latest spot price sits above or below TSM's region sale average.", checkbox = true, tsm = "regionSale",
            hint = "Above it, you ask more than buyers usually paid in your region." },
        { "tooltipSaleRate", "Region Sale Rate", "How often the item's auctions sell across your region, every ruleset and both factions.", checkbox = true, tsm = "regionSalePercent",
            hint = "94% means 94 of every 100 auctions sell. Green from 80%, yellow from 60%, orange from 40%, red below." },
        { "tooltipSoldPerDay", "Region Sold per Day", "How many of the item sell per day on an average Auction House in your region.", checkbox = true, tsm = "regionSoldPerDay",
            hint = "A high number means a busy market, where a sale comes quickly." },
    } },
}

local categoryID

-- Opening in combat waits for combat to end, since the settings panel's open path has restrictions.
local waitingForCombat = false
function AP.OpenSettings()
    if not categoryID then return end
    if InCombatLockdown() then
        AP.Print("Opens after combat.")
        if not waitingForCombat then
            waitingForCombat = true
            EventUtil.RegisterOnceFrameEventAndCallback("PLAYER_REGEN_ENABLED", function()
                waitingForCombat = false
                AP.OpenSettings()
            end)
        end
        return
    end
    Settings.OpenToCategory(categoryID)
end

local function setValue(key, value)
    AP.DB()[key] = value
    -- Painted glows and colours depend on the thresholds and the market value
    AP.SettingsChanged()
    if key == "sellThresholdPct" or key == "measureAgainst" or key == "averageDays" or key == "bagGlow" then
        AP.BagGlow.Repaint()
    end
end

-- Why a row's addon or data source is missing, nil while it is there
local function missingReason(def)
    if def.tsm then return AP.TSM.Missing(def.tsm) end
    if def.auctionator and not AP.Bridge.Available() then return AUCTIONATOR_MISSING end
    if def.db and not AP.Prices.HasData() then return DB_MISSING end
    if def.available and not def.available() then return def.missing end
end

-- Read at each hover, so the example follows the slider and a greyed row says in red what it needs
local function tooltipFor(def)
    return function()
        local reason = missingReason(def)
        local lines = { def[3] }
        lines[#lines + 1] = def.example and def.example(AP.DB()[def[1]]) or def.hint
        lines[#lines + 1] = reason and RED_FONT_COLOR:WrapTextInColorCode(reason)
        return table.concat(lines, "\n")
    end
end

local function createSlider(setting, def)
    local _, _, _, minValue, maxValue, step, formatter = unpack(def)
    local options = Settings.CreateSliderOptions(minValue, maxValue, step)
    options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, formatter)
    return Settings.CreateSliderInitializer(setting, options, tooltipFor(def))
end

local function createDropdown(setting, def)
    return Settings.CreateDropdownInitializer(setting, function()
        local container = Settings.CreateControlTextContainer()
        for _, option in ipairs(def.dropdown) do
            local value, label, help = unpack(option)
            local data = container:Add(value, label, help)
            -- Blizzard's tooltip prints this in red under the option
            if option.loaded and not option.loaded() then data.disabled = option.missing() end
        end
        return container:GetData()
    end, tooltipFor(def))
end

local function addRow(category, def)
    local key, label = def[1], def[2]
    local default = AP.Defaults[key]
    local setting = Settings.RegisterProxySetting(category, "SimpleAuctionValue_" .. key, type(default), label, default,
        function() return AP.DB()[key] end,
        function(value)
            -- Whole steps, whatever fraction the slider's step division leaves
            setValue(key, type(value) == "number" and math.floor(value + 0.5) or value)
        end)
    local row = def.dropdown and createDropdown(setting, def)
        or def.checkbox and Settings.CreateCheckboxInitializer(setting, nil, tooltipFor(def))
        or createSlider(setting, def)
    row:AddModifyPredicate(function() return missingReason(def) == nil end)
    -- Settings.CreateCheckbox and its siblings insert the row from addon code, which taints the game's settings search
    Settings.RegisterInitializer(category, row)
end

local function addSections(category, sections)
    for _, section in ipairs(sections) do
        local title, rows = unpack(section)
        if title then Settings.RegisterInitializer(category, CreateSettingsListSectionHeaderInitializer(title)) end
        for _, def in ipairs(rows) do addRow(category, def) end
    end
end

EventUtil.ContinueOnPlayerLogin(function()
    local category = Settings.RegisterVerticalLayoutCategory(AP.title)
    addSections(category, AUCTION_SECTIONS)
    addSections(Settings.RegisterVerticalLayoutSubcategory(category, "Tooltip"), TOOLTIP_SECTIONS)
    Settings.RegisterAddOnCategory(category)
    categoryID = category:GetID()
end)

-- One long command and the short alias /sav. The bare command opens the settings; help and intro are the shared words, and any other word prints the hint.
SLASH_SIMPLEAUCTIONVALUE1, SLASH_SIMPLEAUCTIONVALUE2 = "/simpleauctionvalue", "/sav"
SlashCmdList.SIMPLEAUCTIONVALUE = function(message)
    local command = strtrim(message or ""):lower()
    if command == "" then
        AP.OpenSettings()
    elseif command == "help" or command == "?" then
        AP.Print("Type /sav for the settings, /sav intro to see the welcome line and the tip again, or /sav help for this list.")
    elseif command == "intro" then
        AP.ReplayIntro()
    else
        AP.Print("Unknown command. Type /sav help for the list.")
    end
end

-- Addon Compartment entry points named in the toc. Blizzard calls them with the addon name first, then the menu row.
function SimpleAuctionValue_CompartmentClick()
    AP.OpenSettings()
end

function SimpleAuctionValue_CompartmentEnter(_, menuButton)
    GameTooltip:SetOwner(menuButton, "ANCHOR_LEFT")
    GameTooltip_SetTitle(GameTooltip, AP.title)
    GameTooltip_AddInstructionLine(GameTooltip, "Click to open the settings.")
    GameTooltip:Show()
end

function SimpleAuctionValue_CompartmentLeave()
    GameTooltip:Hide()
end
