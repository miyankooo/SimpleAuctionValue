local _, AP = ...

-- The addon's pages in Blizzard's Settings window, under Options > AddOns: the main page with the guide and under it
-- Auction House and Tooltip

local function plusPercent(value) return ("+%d%%"):format(value) end
local function minusPercent(value) return ("-%d%%"):format(value) end

local AUCTIONATOR_MISSING = "Needs the Auctionator addon."
local DB_MISSING = "Needs the Simple Auction DB addon."

-- The worked examples under the sliders' help, on an item with a market value of 10 gold, at the slider's current value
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
-- a row marked checkbox is a checkbox instead, one with a dropdown a dropdown. Every row's tooltip has two lines: the
-- help, what the row does, and either hint, when to use it, or example, a worked example at the row's current value. A
-- row marked tsm, with the TSM field it shows, only applies while TSM has that field's data and greys out
-- without it. Labels say what a row sets in the player's words, so the page reads without its tooltips

-- The Auction House page: what the lists' percentages measure against, how far from it a price counts as good, and
-- each feature the addon adds there. Each option of the dropdown is a value, its label, its help, a hint on when it
-- suits and, for a figure that can be missing, whether its data is loaded and why it is not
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
local AUCTIONATOR_LIST_MISSING = AUCTIONATOR_MISSING .. STAND_IN
local AUCTION_SECTIONS = {
    { "Relative Column", {
        { "averageDays", "Average Over", "How many days of lowest prices the List Average and Auctionator List Average average, in item tooltips and the auction lists.",
            available = hasAverageSource, missing = "Needs Simple Auction DB or Auctionator.",
            hint = "Hover each option to compare them.",
            dropdown = {
                { 7, "7 Days", "The last 7 days of lowest prices.",
                    hint = "Follows a changing market faster." },
                { 14, "14 Days", "The last 14 days of lowest prices, the span of TSM's Market Value.",
                    hint = "Steadier: a few odd days move it less." },
            } },
        { "measureAgainst", "Measure Against", "The market value every percentage in the auction lists measures against. Deals and items worth selling highlight by the same percentage.",
            available = hasAnyMarketSource, missing = "Needs Simple Auction DB, Auctionator or TSM data.",
            hint = "Hover each option to compare them. Where the chosen figure is missing for an item, the List Average stands in.",
            dropdown = {
                { "average", "List Average", "The trimmed average of hourly lowest prices on your faction's Auction House from Simple Auction DB, or Auctionator scans for gear variants and unlisted items.", loaded = AP.Prices.HasData, missing = DB_MISSING,
                    hint = "Works standalone without Auctionator or TSM, and follows your own Auction House hour by hour." },
                { "auctionator", "Auctionator List Average", "The trimmed average of daily lowest prices from your own Auctionator scans over the chosen window.", loaded = AP.Bridge.Available, missing = AUCTIONATOR_LIST_MISSING,
                    hint = "Uses your own Auctionator scan history first, falling back to List Average where scans are missing." },
                { "market", "TSM Market Value", "TSM's 14-day average of the cheapest listings on your faction's Auction House.", loaded = AP.TSM.HasMarketValues, missing = function() return AP.TSM.Missing("marketValue") .. STAND_IN end,
                    hint = "Best for everyday pricing: it sits closest to what listings go up at." },
                { "sale", "TSM Region Sale Avg", "What items actually sold for across your region, every ruleset and both factions.", loaded = AP.TSM.HasSaleAverage, missing = function() return AP.TSM.Missing("regionSale") .. STAND_IN end,
                    hint = "Best for judging what buyers pay. It often sits below listing prices, so more items show as worth selling and fewer as deals." },
            }, fallback = "average" },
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
            note = "Scans live Auction House prices for every item in your bags on Auctionator's Selling tab so tooltips and selling highlights use current prices.",
            hint = "Click it before you sell, so the highlights go by live prices." },
        { "bagGlow", "Highlight Items Worth Selling", "Items whose price sits at least the Good Selling Price above the market value glow green in Auctionator's Selling tab.", checkbox = true, auctionator = true,
            hint = "Good Selling Price below sets how far above." },
        { "sellThresholdPct", "Good Selling Price", "While you sell, a price at least this far above the market value shows green, and the item glows green in Auctionator's Selling tab. As far below shows red, anything between yellow.", 5, 100, 1, plusPercent,
            example = sellExample },
    } },
}

local AUCTION_INTRO = "Choose what prices are measured against and when they count as a good deal. Hover a setting to see how it works."

-- The main page: what the addon does and where its settings are, then the first steps in sections of text, for a player
-- who has not used the addon yet. Each section is a heading and its text
local INTRO = "Shows every auction price as a percentage above or below its market value, in item tooltips and the Auction "
    .. "House. The settings are under " .. AP.title .. " in the list on the left."

local HELP_SECTIONS = {
    { "Where the Prices Come From", AP.title .. " reads every item's lowest price on your faction's Auction House "
        .. "from Blizzard each hour and keeps 14 days of it. The market value is the Avg Min Buyout of the last 7 or 14 days. Simple "
        .. "Auction DB, which the CurseForge app installs with it, brings fresh averages once a day after 17:00 UTC. For live spot "
        .. "prices between updates, " .. AP.title .. " keeps its own in-game scan database, updated passively as you browse and on "
        .. "demand with Full Scan." },
    { "Reading Prices", "Hover an item to see its latest spot price, its Avg Min Buyout and how the two compare. In the auction "
        .. "lists, the Relative column shows each listing against the market value. Green is a good price for what you "
        .. "are doing, red a poor one and yellow one in between: cheaper is green while you buy, dearer while you sell. Gray means under 3 days of prices." },
    { "Buying and Selling", "Deals glow green in the buy lists while Highlight Deals, the checkbox beside Full Scan, is "
        .. "ticked. Click Full Scan on Blizzard's Buy tab to refresh live spot prices for the whole Auction House. The Auction "
        .. "House page sets your Good Deal Threshold for buying and your Good Selling Price for selling." },
    { "Optional Auctionator and TSM", "Neither Auctionator nor TradeSkillMaster is required. With Auctionator installed, "
        .. AP.title .. " adds an Auctionator tooltip section with its own Avg Min Buyout, uses Auctionator's variant history "
        .. "for gear suffixes and adds the Relative column, bag glow and Sale Scan to its tabs. With TradeSkillMaster enabled "
        .. "and the TSM desktop app running, " .. AP.title .. " reads TSM figures and region sale rates through TSM_API." },
}

-- The Tooltip page: the order of the tooltip's sections, then a checkbox per row the addon adds to item tooltips,
-- headed by the source each row's tooltip heading names. A row marked tsm greys out without TSM's data, and its
-- section says why under the title. Each order option names the sources short, so it fits the dropdown
local SOURCE_NAMES = { sav = { AP.title, "SAV" }, auctionator = { "Auctionator", "Auctionator" }, tsm = { "TSM", "TSM" } }
local function orderOption(value)
    local long, short = {}, {}
    for source in value:gmatch("%a+") do
        long[#long + 1], short[#short + 1] = unpack(SOURCE_NAMES[source])
    end
    return { value, table.concat(short, ", "), ("%s first, then %s, then %s."):format(unpack(long)) }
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
    }, function() return AP.TSM.Missing("regionSale") or AP.TSM.Missing("marketValue") end },
}

local TOOLTIP_INTRO = "Pick the order of the sections and tick each line to show in item tooltips. Hover a line to see what it shows."

-- The pages in the Settings window's addon list: the main page with the guide first, then the settings by where they
-- show. The main page takes the toc Title, a subpage its own name, as Blizzard titles a page by its category's name
-- (Blizzard_SettingsPanel.lua:880)
local PAGES = {
    { intro = INTRO, help = HELP_SECTIONS },
    { name = "Auction House", intro = AUCTION_INTRO, sections = AUCTION_SECTIONS },
    { name = "Tooltip", intro = TOOLTIP_INTRO, sections = TOOLTIP_SECTIONS },
}

-- The addon's page in Blizzard's Settings window, as its own canvas, copying the settings list's look
-- (Blizzard_SettingsList.xml:14-30, Blizzard_SettingControls.xml, Blizzard_SettingControls.lua). Never a settings
-- list: a pick in a list dropdown runs addon code in Blizzard's pooled controls and taints its settings until /reload.
-- The intro sits 64 under the page's top, 12 into the scroll frame that starts 52 down
local ROW_HEIGHT, ROW_SPACING, LABEL_X, INTRO_Y, INTRO_GAP = 26, 9, 37, -12, 16
local categoryID

-- Below its header the page scrolls as Blizzard's settings list does: from 2 under the 50 px header to 20 short of the
-- right edge (Blizzard_SettingsList.lua:79-82), the bar at the list's own offsets (Blizzard_SettingsList.xml:48-53) and
-- hidden while the page fits, 10 left free under the last row (Blizzard_SettingsList.lua:51)
local function AddScroll(panel)
    local scroll = CreateFrame("ScrollFrame", nil, panel, "ScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 0, -52)
    scroll:SetPoint("BOTTOMRIGHT", -20, -2)
    scroll.ScrollBar:ClearAllPoints()
    scroll.ScrollBar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 0, -4)
    scroll.ScrollBar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", -1, 7)
    scroll.ScrollBar:SetHideIfUnscrollable(true)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    scroll:SetScrollChild(content)
    -- Wrapped text sets the height, so it is measured once the page has its width and again on each show
    local function fit()
        local top, bottom = content:GetTop(), content.last and content.last:GetBottom()
        if top and bottom then content:SetHeight(top - bottom + 10) end
    end
    scroll:SetScript("OnSizeChanged", function(_, width)
        content:SetWidth(width)
        fit()
    end)
    panel:HookScript("OnShow", fit)
    content.Fit = fit
    return content
end

-- A page without settings, such as the main page, passes no restoreDefaults and gets no Defaults button. Rows go on the
-- returned content frame, which scrolls
local function BuildPanel(titleText, introText, restoreDefaults)
    local panel = CreateFrame("Frame")
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge")
    title:SetJustifyH("LEFT")
    title:SetPoint("TOPLEFT", 7, -22)
    title:SetText(titleText)
    local divider = panel:CreateTexture(nil, "ARTWORK")
    divider:SetAtlas("Options_HorizontalDivider", true)
    divider:SetPoint("TOP", 0, -50)
    if restoreDefaults then
        local defaults = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        defaults:SetSize(96, 22)
        defaults:SetPoint("TOPRIGHT", -36, -16)
        defaults:SetText(SETTINGS_DEFAULTS)
        defaults:SetScript("OnClick", restoreDefaults)
    end
    local content = AddScroll(panel)
    content.intro = AP.CreateText(content, GameFontHighlight)
    content.intro:SetPoint("TOPLEFT", LABEL_X, INTRO_Y)
    content.intro:SetPoint("TOPRIGHT", -LABEL_X, INTRO_Y)
    content.intro:SetSpacing(4)
    content.intro:SetText(introText)
    return panel, content
end

-- Blizzard's row highlight while the row or its control is hovered. A checkbox brings its own.
local function HighlightRow(row, hovered)
    hovered:HookScript("OnEnter", function() row.highlight:Show() end)
    hovered:HookScript("OnLeave", function() row.highlight:Hide() end)
end

-- One row below the previous one, its label in GameFontNormal from x 37 to the row's centre less 85. Its slider, a
-- MinimalSliderWithSteppersTemplate 250 wide, starts at the row's CENTER -40, 3 up. `above` is panel.intro for the
-- first row.
local CONTROL_X, SLIDER_WIDTH = -40, 250
local function AddRow(panel, above, label, fillTooltip)
    local gap = above == panel.intro and INTRO_GAP or ROW_SPACING
    local row = CreateFrame("Frame", nil, panel)
    row:SetHeight(ROW_HEIGHT)
    row:SetPoint("TOPLEFT", above, "BOTTOMLEFT", above == panel.intro and -LABEL_X or 0, -gap)
    row:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", above == panel.intro and LABEL_X or 0, -gap)
    row:EnableMouse(true)
    AP.AttachTooltip(row, fillTooltip)
    -- HoverBackgroundTemplate's own colour and edges (Blizzard_SettingControls.xml:4-10).
    row.highlight = row:CreateTexture(nil, "BACKGROUND")
    row.highlight:SetColorTexture(1, 1, 1, 0.1)
    row.highlight:SetPoint("TOPLEFT", -10, 0)
    row.highlight:SetPoint("BOTTOMRIGHT", -5, 0)
    row.highlight:Hide()
    HighlightRow(row, row)
    row.label = AP.CreateText(row, GameFontNormal)
    row.label:SetPoint("LEFT", LABEL_X, 0)
    row.label:SetPoint("RIGHT", row, "CENTER", -85, 0)
    row.label:SetText(label)
    return row
end

-- Blizzard's section header for a group of rows: a 45 px slot, the title in GameFontHighlightLarge at 7, -16
-- (Blizzard_SettingControls.xml:12-20). The next row anchors below it with `above` set to the header. noteText returns
-- why the section's rows are greyed out, shown under the title, or nil; the returned refresh reads it again
local function AddSectionHeader(panel, above, title, noteText)
    local header = CreateFrame("Frame", nil, panel)
    header:SetHeight(45)
    header:SetPoint("TOPLEFT", above, "BOTTOMLEFT", above == panel.intro and -LABEL_X or 0, 0)
    header:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", above == panel.intro and LABEL_X or 0, 0)
    local text = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    text:SetJustifyH("LEFT")
    text:SetPoint("TOPLEFT", 7, -16)
    text:SetText(title)
    if not noteText then return header end
    local note = AP.CreateText(header, GameFontHighlight)
    note:SetPoint("TOPLEFT", LABEL_X, -45)
    note:SetPoint("TOPRIGHT", -LABEL_X, -45)
    note:SetSpacing(4)
    local function refresh()
        local reason = noteText()
        note:SetText(reason or "")
        header:SetHeight(45 + (reason and math.ceil(note:GetStringHeight() / 4) * 4 or 0))
    end
    header:SetScript("OnSizeChanged", refresh)
    refresh()
    return header, refresh
end

-- A section of a help page: Blizzard's section header, its text in GameFontHighlight under the 45 px slot, where the
-- rows' labels start. `above` is panel.intro or the section before, both texts at the labels' edge
local function AddHelpSection(panel, above, title, body)
    local header = CreateFrame("Frame", nil, panel)
    header:SetHeight(45)
    header:SetPoint("TOPLEFT", above, "BOTTOMLEFT", -LABEL_X, 0)
    header:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", LABEL_X, 0)
    local heading = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    heading:SetJustifyH("LEFT")
    heading:SetPoint("TOPLEFT", 7, -16)
    heading:SetText(title)
    local text = AP.CreateText(panel, GameFontHighlight)
    text:SetPoint("TOPLEFT", header, "BOTTOMLEFT", LABEL_X, 0)
    text:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", -LABEL_X, 0)
    text:SetSpacing(4)
    text:SetText(body)
    return text
end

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

-- The slider Blizzard's own settings use. Its Init takes a step count, not a step size.
local function CreateSlider(parent, width, name)
    local slider = CreateFrame("Frame", name, parent, "MinimalSliderWithSteppersTemplate")
    slider:SetWidth(width)
    return slider
end

-- Blizzard's settings slider row lifts the slider 3 px (SettingsSliderControlMixin:OnLoad, Blizzard_SettingControls.lua:715)
local SLIDER_Y = 3

-- Each control by its setting key
local controls = {}

local function setValue(key, value)
    AP.DB()[key] = value
    -- Painted glows and colours depend on the thresholds and the market value
    AP.SettingsChanged()
    if key == "sellThresholdPct" or key == "measureAgainst" or key == "averageDays" or key == "bagGlow" then
        AP.BagGlow.Repaint()
    end
end

-- Whether a row's underlying addon or data source is currently available, plus the red tooltip reason when not
local function rowAvailability(def)
    if def.tsm then
        local reason = AP.TSM.Missing(def.tsm)
        return reason == nil, reason
    elseif def.auctionator then
        if AP.Bridge.Available() then return true end
        return false, AUCTIONATOR_MISSING
    elseif def.db then
        if AP.Prices.HasData() then return true end
        return false, DB_MISSING
    elseif def.available then
        if def.available() then return true end
        return false, def.missing
    end
    return true
end

-- A greyed row says why it is off in a red line, as Blizzard's dungeon finder does
local function fillFor(def)
    return function(tooltip)
        GameTooltip_SetTitle(tooltip, def[2])
        GameTooltip_AddNormalLine(tooltip, def[3])
        if def.example then
            GameTooltip_AddNormalLine(tooltip, def.example(AP.DB()[def[1]]))
        elseif def.hint then
            GameTooltip_AddNormalLine(tooltip, def.hint)
        end
        local available, reason = rowAvailability(def)
        if not available and reason then
            GameTooltip_AddErrorLine(tooltip, reason)
        end
    end
end

-- A row that does not apply greys out, as Blizzard's settings list does: label in GRAY_FONT_COLOR, control disabled
local function SetRowEnabled(row, control, enabled)
    row.label:SetTextColor((enabled and NORMAL_FONT_COLOR or GRAY_FONT_COLOR):GetRGB())
    if row.note then row.note:SetTextColor((enabled and HIGHLIGHT_FONT_COLOR or GRAY_FONT_COLOR):GetRGB()) end
    control:SetEnabled(enabled)
end

local function addSlider(panel, above, def)
    local key, label, _, minValue, maxValue, step, formatter = unpack(def)
    local fill = fillFor(def)
    local row = AddRow(panel, above, label, fill)
    local slider = CreateSlider(row, SLIDER_WIDTH)
    slider:SetPoint("LEFT", row, "CENTER", CONTROL_X, SLIDER_Y)
    slider:Init(AP.DB()[key], minValue, maxValue, (maxValue - minValue) / step, {
        [MinimalSliderWithSteppersMixin.Label.Right] = formatter,
    })
    slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, value)
        -- Whole steps, whatever fraction the step division leaves
        setValue(key, math.floor(value + 0.5))
    end, row)
    -- The template's slider sets its own OnEnter, so the tooltip hooks it
    slider.Slider:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        fill(GameTooltip)
        GameTooltip:Show()
    end)
    slider.Slider:HookScript("OnLeave", GameTooltip_Hide)
    HighlightRow(row, slider.Slider)
    controls[key] = slider
    return row, slider
end

-- Blizzard's settings checkbox at the controls' edge. A click on the row ticks it too, as SettingsCheckboxControlMixin
-- has it (Blizzard_SettingControls.lua:616-620); the template plays no sound, so a change plays the checkbox sounds
-- Blizzard's options use. Its tooltip fills SettingsTooltip, the one the template shows
local function addCheckbox(panel, above, def)
    local key, label = def[1], def[2]
    local fill = fillFor(def)
    local row = AddRow(panel, above, label, fill)
    local checkbox = CreateFrame("CheckButton", nil, row, "SettingsCheckboxTemplate")
    checkbox:SetPoint("LEFT", row, "CENTER", CONTROL_X, 0)
    checkbox:Init(AP.DB()[key], function() fill(SettingsTooltip) end)
    checkbox:RegisterCallback(SettingsCheckboxMixin.Event.OnValueChanged, function(_, checked)
        PlaySound(checked and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
        setValue(key, checked)
    end, row)
    row:SetScript("OnMouseUp", function()
        if checkbox:IsEnabled() then checkbox:Click() end
    end)
    if def.note then
        local note = AP.CreateText(row, GameFontHighlight)
        note:SetPoint("TOPLEFT", checkbox, "BOTTOMLEFT", 0, -4)
        note:SetPoint("RIGHT", row, "RIGHT", -LABEL_X, 0)
        note:SetSpacing(4)
        note:SetText(def.note)
        row.note = note
        -- Keep the label and checkbox centred on the top 26 px band while the row grows under the helper line
        row.label:ClearAllPoints()
        row.label:SetPoint("LEFT", row, "TOPLEFT", LABEL_X, -ROW_HEIGHT / 2)
        row.label:SetPoint("RIGHT", row, "TOP", -85, -ROW_HEIGHT / 2)
        checkbox:ClearAllPoints()
        checkbox:SetPoint("LEFT", row, "TOP", CONTROL_X, -ROW_HEIGHT / 2)
        local function fitNote()
            local height = math.ceil(note:GetStringHeight() / 4) * 4
            if height > 0 then row:SetHeight(ROW_HEIGHT + 4 + height) end
        end
        row:SetScript("OnSizeChanged", fitNote)
        fitNote()
    end
    local function refresh()
        SetRowEnabled(row, checkbox, rowAvailability(def))
    end
    refresh()
    controls[key] = checkbox
    return row, checkbox, refresh
end

-- Blizzard's settings dropdown, WowStyle1DropdownTemplate 220 wide (Blizzard_SettingControls.lua:839), its frame at the
-- controls' edge like every control on the canvas, centred on the row. Each option is a radio entry with its own
-- tooltip; a TSM option whose data is missing greys out and says why in a red line, as the dungeon finder's menu does.
-- An own dropdown on the addon's canvas, never a settings list's pooled control
local DROPDOWN_WIDTH = 220
local function addDropdown(panel, above, def)
    local key, label = def[1], def[2]
    local fill = fillFor(def)
    local row = AddRow(panel, above, label, fill)
    local dropdown = CreateFrame("DropdownButton", nil, row, "WowStyle1DropdownTemplate")
    dropdown:SetWidth(DROPDOWN_WIDTH)
    dropdown:SetPoint("LEFT", row, "CENTER", CONTROL_X, 0)
    -- A choice whose data is missing falls back to def.fallback if loaded, else the first loaded option, while keeping
    -- the saved choice intact for when its data returns
    local function isSelected(value)
        local chosen = AP.DB()[key]
        local chosenLoaded, fallbackLoaded, firstLoaded = false, false, nil
        for _, option in ipairs(def.dropdown) do
            local loaded = not option.loaded or option.loaded()
            if loaded and firstLoaded == nil then firstLoaded = option[1] end
            if option[1] == chosen and loaded then chosenLoaded = true end
            if option[1] == def.fallback and loaded then fallbackLoaded = true end
        end
        if not chosenLoaded then
            chosen = fallbackLoaded and def.fallback or firstLoaded or def.fallback
        end
        return chosen == value
    end
    local function setSelected(value) setValue(key, value) end
    dropdown:SetupMenu(function(_, rootDescription)
        for _, option in ipairs(def.dropdown) do
            local value, optionLabel, help = option[1], option[2], option[3]
            local loaded = not option.loaded or option.loaded()
            local radio = rootDescription:CreateRadio(optionLabel, isSelected, setSelected, value)
            radio:SetEnabled(loaded)
            radio:SetTooltip(function(tooltip)
                GameTooltip_SetTitle(tooltip, optionLabel)
                GameTooltip_AddNormalLine(tooltip, help)
                if option.hint then GameTooltip_AddNormalLine(tooltip, option.hint) end
                if not loaded then
                    local missing = option.missing
                    GameTooltip_AddErrorLine(tooltip, type(missing) == "function" and missing() or missing)
                end
            end)
        end
    end)
    -- The template sets its own OnEnter for its highlight, so the row's help hooks it
    dropdown:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        fill(GameTooltip)
        GameTooltip:Show()
    end)
    dropdown:HookScript("OnLeave", GameTooltip_Hide)
    HighlightRow(row, dropdown)
    local function refresh()
        SetRowEnabled(row, dropdown, rowAvailability(def))
        dropdown:GenerateMenu()
    end
    refresh()
    -- Defaults sets the value itself; the dropdown only reads it again
    controls[key] = { SetValue = function() dropdown:GenerateMenu() end }
    return row, dropdown, refresh
end

-- A page's Defaults button restores the settings on that page only
local function restoreDefaults(keys)
    local db = AP.DB()
    for _, key in ipairs(keys) do
        db[key] = AP.Defaults[key]
        controls[key]:SetValue(AP.Defaults[key])
    end
    AP.SettingsChanged()
    AP.BagGlow.Repaint()
end

-- One canvas per page. Subpages register on the main page's category before the category joins the addon list, as
-- Blizzard's own example does (Blizzard_ImplementationReadme.lua:87-97)
EventUtil.ContinueOnPlayerLogin(function()
    local category
    for _, page in ipairs(PAGES) do
        local keys, switches, refreshers = {}, {}, {}
        local panel, content = BuildPanel(page.name or AP.title, page.intro, page.sections and function() restoreDefaults(keys) end)
        local above = content.intro
        for _, section in ipairs(page.help or {}) do
            above = AddHelpSection(content, above, section[1], section[2])
        end
        for _, section in ipairs(page.sections or {}) do
            local title, rows, noteText = unpack(section)
            if title then
                local refreshNote
                above, refreshNote = AddSectionHeader(content, above, title, noteText)
                refreshers[#refreshers + 1] = refreshNote
            end
            for _, def in ipairs(rows) do
                local add = def.dropdown and addDropdown or def.checkbox and addCheckbox or addSlider
                local row, _, refresh = add(content, above, def)
                above = row
                keys[#keys + 1] = def[1]
                if def.checkbox or def.dropdown then switches[#switches + 1] = def[1] end
                if refresh then refreshers[#refreshers + 1] = refresh end
            end
        end
        content.last = above
        -- Re-read switches and dynamic addon/data availability each time the Settings window opens this page
        panel.OnRefresh = function()
            for _, key in ipairs(switches) do controls[key]:SetValue(AP.DB()[key]) end
            for _, refresh in ipairs(refreshers) do refresh() end
            content.Fit()
        end
        if category then
            Settings.RegisterCanvasLayoutSubcategory(category, panel, page.name)
        else
            category = Settings.RegisterCanvasLayoutCategory(panel, AP.title)
            categoryID = category:GetID()
        end
    end
    Settings.RegisterAddOnCategory(category)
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
