local _, AP = ...

-- The addon's pages in Blizzard's Settings window, under Options > AddOns: the main page with the guide and under it
-- Auction House and Tooltip

local function plusPercent(value) return ("+%d%%"):format(value) end
local function minusPercent(value) return ("-%d%%"):format(value) end
local function percent(value) return ("%d%%"):format(value) end

-- The red line under a row or option that needs TSM's data for the player's own Auction House. The TSM app downloads
-- realm data only for the realms on the player's TSM account, which its Add Realm button extends
local TSM_REALM_MISSING = "Needs the TSM desktop app's data for your ruleset and faction. Add it with Add Realm in the TSM app."

-- The worked examples under the sliders' help, on an item with a market value of 10 gold, at the slider's current value
local EXAMPLE_VALUE = 100000

local function money(copper)
    return GetMoneyString(math.floor(copper + 0.5), true)
end

local function sellExample(value)
    return ("At +%d%%, an item with a market value of %s shows green from %s."):format(value,
        money(EXAMPLE_VALUE), money(EXAMPLE_VALUE * (100 + value) / 100))
end

local function buyExample(items)
    return function(value)
        return ("At -%d%%, %s with a market value of %s is a deal at %s or less."):format(value, items,
            money(EXAMPLE_VALUE), money(EXAMPLE_VALUE * (100 - value) / 100))
    end
end

local function rateExample(value)
    return ("At %d%%, at least %d of every 100 of its auctions must sell."):format(value, value)
end

-- Sections in display order; a row is key, label, help, then for a slider its min, max, step and value formatter, and
-- a row marked checkbox is a checkbox instead, one with a dropdown a dropdown. Every row's tooltip has two lines: the
-- help, what the row does, and either hint, when to use it, or example, a worked example at the row's current value. A
-- row marked tsm, with the TSM field it shows, only applies with that field in the TSM app's data and greys out
-- without it; a sale rate slider also greys out while its
-- kind's Ignore TSM Sale Rate, the key in ignore, is ticked. Labels say what a row sets in the player's words, so the
-- page reads without its tooltips

-- The Auction House page: what the lists' percentages measure against, how far from it a price counts as good, and
-- each feature the addon adds there. Each option of the dropdown is a value, its label, its help, a hint on when it
-- suits and, for a TSM figure, whether its data is loaded and what a missing one means
local TSM_MISSING = TSM_REALM_MISSING .. " The Avg Min Buyout stands in."
local AUCTION_SECTIONS = {
    { "Relative Column", {
        { "averageDays", "Average Over", "How many days of lowest prices the Avg Min Buyout averages, in item tooltips and the auction lists, for the hourly prices and your Auctionator scans alike.",
            hint = "Hover each option to compare them.",
            dropdown = {
                { 7, "7 Days", "The last 7 days of lowest prices.",
                    hint = "Follows a changing market faster." },
                { 14, "14 Days", "The last 14 days of lowest prices, the span of TSM's Market Value.",
                    hint = "Steadier: a few odd days move it less." },
            } },
        { "measureAgainst", "Measure Against", "The price every percentage in the auction lists measures against. Deals and items worth selling glow by the same percentage.",
            hint = "Hover each option to compare them. Where the chosen TSM figure is missing for an item, the Avg Min Buyout stands in.",
            dropdown = {
                { "average", "Avg Min Buyout", "The Avg Min Buyout of the hourly prices of your faction's Auction House, or of your Auctionator scans for an item they lack.",
                    hint = "Works without TSM, and follows your own Auction House hour by hour." },
                { "market", "TSM Market Value", "TSM's 14-day average of the cheapest listings on your faction's Auction House.", loaded = AP.TSM.HasMarketValues, missing = TSM_MISSING,
                    hint = "Best for everyday pricing: it sits closest to Auctionator's prices and to what you list at." },
                { "sale", "TSM Region Sale Avg", "What items actually sold for across your region, every ruleset and both factions.", loaded = AP.TSM.HasSaleRates, missing = "Needs the TSM desktop app's data. The Avg Min Buyout stands in.",
                    hint = "Best for judging what buyers pay. It often sits below listing prices, so more items show as worth selling and fewer as deals." },
            }, fallback = "average" },
        { "columnAuctionator", "Show in Auctionator", "Shows the Relative column, each listing's price against the market value, in Auctionator's Shopping and Selling tabs and its buy screens.", checkbox = true,
            hint = "Auctionator's own right-click menu on the column headers can still hide it in one list." },
        { "columnBlizzard", "Show in Blizzard's Lists", "Shows the Relative column in Blizzard's own auction lists.", checkbox = true,
            hint = "Deals still glow there while it is hidden." },
    } },
    { "Selling", {
        { "sellThresholdPct", "Good Selling Price", "While you sell, a price at least this far above the market value shows green, and the item glows green in Auctionator's Selling tab. As far below shows red, anything between yellow.", 5, 100, 1, plusPercent,
            example = sellExample },
    } },
    { "Buying Gear", {
        { "gearDealPct", "Good Buying Price", "While you buy weapons, armor or profession tools, a price at least this far below the market value shows green and counts as a deal, which glows green while Highlight Deals is ticked. As far above shows red.", 5, 100, 1, minusPercent,
            example = buyExample("gear") },
        { "gearSaleRatePct", "Minimum TSM Sale Rate", "With the TSM desktop app, gear only counts as a deal when enough of its auctions sell across your region, so cheap gear nobody buys never glows. Gear sells less often than goods sold in stacks, so it starts lower.", 0, 100, 1, percent, tsm = "regionSalePercent", ignore = "gearIgnoreSaleRate",
            example = rateExample },
        { "gearIgnoreSaleRate", "Ignore TSM Sale Rate", "Ticked, gear counts as a deal by its price alone, however rarely it sells.", checkbox = true, tsm = "regionSalePercent",
            hint = "Tick it when you buy gear to wear rather than to sell again." },
    } },
    { "Buying Other Items", {
        { "otherDealPct", "Good Buying Price", "While you buy anything but gear, such as cloth, herbs and potions, a price at least this far below the market value shows green and counts as a deal, which glows green while Highlight Deals is ticked. As far above shows red.", 5, 100, 1, minusPercent,
            example = buyExample("an item") },
        { "otherSaleRatePct", "Minimum TSM Sale Rate", "With the TSM desktop app, anything but gear only counts as a deal when enough of its auctions sell across your region, so a cheap item nobody buys never glows.", 0, 100, 1, percent, tsm = "regionSalePercent", ignore = "otherIgnoreSaleRate",
            example = rateExample },
        { "otherIgnoreSaleRate", "Ignore TSM Sale Rate", "Ticked, anything but gear counts as a deal by its price alone, however rarely it sells.", checkbox = true, tsm = "regionSalePercent",
            hint = "Tick it to see every cheap listing, also of items that sell slowly." },
    } },
    { "Glows and Buttons", {
        { "highlightDeals", "Highlight Deals", "Deals glow green in every buy list, Blizzard's and Auctionator's, by the Good Buying Prices above.", checkbox = true,
            hint = "The Highlight Deals checkbox beside Full Scan on Auctionator's Shopping tab is the same switch." },
        { "bagGlow", "Glow Items Worth Selling", "Items whose price sits at least the Good Selling Price above the market value glow green in Auctionator's Selling tab.", checkbox = true,
            hint = "Good Selling Price under Selling sets how far above." },
        { "fullScanButton", "Full Scan Button", "Shows Full Scan on Auctionator's Shopping tab, which reads today's prices for every item in one go.", checkbox = true,
            hint = "Hidden, prices still come from your searches in Auctionator." },
        { "saleScanButton", "Sale Scan Button", "Shows Sale Scan on Auctionator's Selling tab, which refreshes the prices of everything in your bags.", checkbox = true,
            hint = "Click it before you sell, so the glows go by today's prices." },
    } },
}

local AUCTION_INTRO = "Choose what the Relative column in Auctionator's tabs and Blizzard's auction lists measures against, "
    .. "how far from it a price counts as good, and which of the addon's features show in the Auction House.\n\n"
    .. "Not sure what to measure against? Avg Min Buyout follows your own Auction House and works without TSM."

-- The main page: what the addon does, where it works and what the colours mean, then the first steps in sections of
-- text, for a player who has not used the addon yet. Each section is a heading and its text
local INTRO = "Shows every auction price as a percentage above or below its market value, the Avg Min Buyout of the "
    .. "last 7 or 14 days of your Auction House, in item tooltips, Auctionator's tabs and Blizzard's auction lists. Green marks "
    .. "a good price, red a poor one, yellow one in between and gray one with under 3 days of prices.\n\n"
    .. "Auction House and Tooltip, under " .. AP.title .. " in the list on the left, hold the settings. Hover any "
    .. "setting to see what it does."

local HELP_SECTIONS = {
    { "Where the Prices Come From", AP.title .. " reads every item's lowest price on your faction's Auction House "
        .. "from Blizzard each hour and keeps 14 days of it. The market value is the Avg Min Buyout of the last 7 or 14 days. Simple "
        .. "Auction DB, which the CurseForge app installs with it, brings new prices once a day. They show after your next "
        .. "login or /reload. Full Scan on "
        .. "Auctionator's Shopping tab adds today's prices of your own scans." },
    { "Reading Prices", "Hover an item to see its Avg Min Buyout and how its latest price compares. In the auction "
        .. "lists, the Relative column shows each listing against the market value. Green is a good price for what you "
        .. "are doing, red a poor one and yellow one in between: cheaper is green while you buy, dearer while you sell." },
    { "Buying and Selling", "Deals glow green in the buy lists while Highlight Deals, the checkbox beside Full Scan, is "
        .. "ticked. In Auctionator's Selling tab, items worth selling glow green; click Sale Scan there first, so they "
        .. "go by today's prices. The Auction House page sets how far from the market value a price counts as good." },
    { "With the TSM Desktop App", "Optional. In the TSM desktop app, add your ruleset and faction with Add Realm, "
        .. "such as EU - PvP (A), and keep the app running. " .. AP.title .. " reads its data even with the "
        .. "TradeSkillMaster addon disabled, from your next login or /reload, adds TSM's figures to the tooltips, and "
        .. "the Auction House page chooses which market value the lists use." },
}

-- The Tooltip page: the order of the tooltip's sections, then a checkbox per row the addon adds to item tooltips,
-- headed by the source each row's tooltip heading names. A row marked tsm greys out without the TSM app's data, where
-- the tooltip never shows it. Each order option names the sources short, so it fits the dropdown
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
            hint = "SAV is " .. AP.title .. "'s own hourly prices.",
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
        { "tooltipHourlyAuction", "Auction", "The lowest price on your Auction House in Blizzard's latest hourly snapshot.", checkbox = true,
            hint = "Needs Simple Auction DB. The heading shows how old the snapshot is." },
        { "tooltipHourlyAverage", "Avg Min Buyout", "The average of each hour's lowest price on your Auction House over the last 7 or 14 days, without the cheapest and dearest fifth of the hours.", checkbox = true,
            hint = "It knows every item listed in those days, scanned or not." },
        { "tooltipHourlyTrend", "Now vs Avg Min Buyout", "How far the latest hourly price sits above or below its Avg Min Buyout.", checkbox = true,
            hint = "+20% means 20% above it: a good time to sell, a poor one to buy. Gray means under 3 days of listings." },
    } },
    { "Auctionator", {
        { "tooltipAuctionatorAuction", "Auction", "The lowest price Auctionator last saw for the item in your scans, moved here from Auctionator's own line.", checkbox = true,
            hint = "Hold Shift for the price of the whole stack, as Auctionator sets it." },
        { "tooltipAverage", "Avg Min Buyout", "The average of each day's lowest price in your Auctionator scans over the last 7 or 14 days, without the cheapest and dearest fifth of the days.", checkbox = true,
            hint = "Scan each day you play to keep it current. The heading shows how old the latest price is." },
        { "tooltipAverageTrend", "Now vs Avg Min Buyout", "How far Auctionator's latest price sits above or below its Avg Min Buyout.", checkbox = true,
            hint = "+20% means 20% above it: a good time to sell, a poor one to buy. Gray means under 3 days of scans." },
    } },
    { "TSM", {
        { "tooltipMinBuyout", "Min Buyout", "The lowest buyout in TSM's latest scan of your faction's Auction House.", checkbox = true, tsm = "minBuyout",
            hint = "It is as old as TSM's scan, so Auctionator's Auction line is often newer." },
        { "tooltipMarketValue", "Market Value", "TSM's market value for your faction's Auction House: a weighted 14-day average of its cheapest listings, from the TSM desktop app.", checkbox = true, tsm = "marketValue",
            hint = "It sits closest to Auctionator's own prices. TradeSkillMaster's own tooltip can show the same figure." },
        { "tooltipMarketTrend", "Now vs Market Value", "How far Auctionator's latest price sits above or below TSM's market value.", checkbox = true, tsm = "marketValue",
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
        { "tooltipRegionSaleTrend", "Now vs Region Sale Avg", "How far Auctionator's latest price sits above or below TSM's region sale average.", checkbox = true, tsm = "regionSale",
            hint = "Above it, you ask more than buyers usually paid in your region." },
        { "tooltipSaleRate", "Region Sale Rate", "How often the item's auctions sell across your region, every ruleset and both factions.", checkbox = true, tsm = "regionSalePercent",
            hint = "94% means 94 of every 100 auctions sell. Green from 80%, yellow from 60%, orange from 40%, red below." },
        { "tooltipSoldPerDay", "Region Sold per Day", "How many of the item sell per day on an average Auction House in your region.", checkbox = true, tsm = "regionSoldPerDay",
            hint = "A high number means a busy market, where a sale comes quickly." },
    } },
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
    content.intro:SetText(introText)
    return panel, content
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
    row.label = AP.CreateText(row, GameFontNormal)
    row.label:SetPoint("LEFT", LABEL_X, 0)
    row.label:SetPoint("RIGHT", row, "CENTER", -85, 0)
    row.label:SetText(label)
    return row
end

-- Blizzard's section header for a group of rows: a 45 px slot, the title in GameFontHighlightLarge at 7, -16
-- (Blizzard_SettingControls.xml:12-20). The next row anchors below it with `above` set to the header.
local function AddSectionHeader(panel, above, title)
    local header = CreateFrame("Frame", nil, panel)
    header:SetHeight(45)
    header:SetPoint("TOPLEFT", above, "BOTTOMLEFT", above == panel.intro and -LABEL_X or 0, 0)
    header:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", above == panel.intro and LABEL_X or 0, 0)
    local text = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    text:SetJustifyH("LEFT")
    text:SetPoint("TOPLEFT", 7, -16)
    text:SetText(title)
    return header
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

-- Each control by its setting key, and each sale rate row with its slider and the Ignore TSM Sale Rate key it follows
local controls, rateRows = {}, {}

local function setValue(key, value)
    AP.DB()[key] = value
    -- Painted glows and colours depend on the thresholds and the market value
    AP.SettingsChanged()
    if key == "sellThresholdPct" or key == "measureAgainst" or key == "averageDays" or key == "bagGlow" then
        AP.BagGlow.Repaint()
    end
end

-- Whether the TSM field a row marked tsm shows is loaded
local function hasTSMData(def)
    return AP.TSM.Has(def.tsm)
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
        -- TSM names the region's fields region..., and the app downloads its own Auction House only on request
        if def.tsm and not hasTSMData(def) then
            GameTooltip_AddErrorLine(tooltip, def.tsm:find("^region") and "Needs the TSM desktop app's data." or TSM_REALM_MISSING)
        elseif def.ignore and AP.DB()[def.ignore] then
            GameTooltip_AddErrorLine(tooltip, "Off while Ignore TSM Sale Rate is ticked.")
        end
    end
end

-- A row that does not apply greys out, as Blizzard's settings list does: label in GRAY_FONT_COLOR, control disabled
local function SetRowEnabled(row, control, enabled)
    row.label:SetTextColor((enabled and NORMAL_FONT_COLOR or GRAY_FONT_COLOR):GetRGB())
    control:SetEnabled(enabled)
end

-- A sale rate row applies with the TSM app's sale rates while its kind's Ignore TSM Sale Rate is unticked. The app's data
-- loads with the addon, before the page is built, and stays for the session
local function refreshRateRows()
    local rates, db = AP.TSM.HasSaleRates(), AP.DB()
    for _, rateRow in ipairs(rateRows) do
        SetRowEnabled(rateRow.row, rateRow.slider, rates and not db[rateRow.ignore])
    end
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
    if def.ignore then rateRows[#rateRows + 1] = { row = row, slider = slider, ignore = def.ignore } end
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
        refreshRateRows()
    end, row)
    row:SetScript("OnMouseUp", function()
        if checkbox:IsEnabled() then checkbox:Click() end
    end)
    if def.tsm then SetRowEnabled(row, checkbox, hasTSMData(def)) end
    controls[key] = checkbox
    return row, checkbox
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
    -- A TSM choice whose data is missing shows the figure that stands in for it, as the lists use it, while the
    -- choice itself stays saved for when the data comes
    local function isSelected(value)
        local chosen = AP.DB()[key]
        for _, option in ipairs(def.dropdown) do
            if option[1] == chosen and option.loaded and not option.loaded() then chosen = def.fallback end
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
                if not loaded then GameTooltip_AddErrorLine(tooltip, option.missing) end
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
    -- Defaults sets the value itself; the dropdown only reads it again
    controls[key] = { SetValue = function() dropdown:GenerateMenu() end }
    return row, dropdown
end

-- A page's Defaults button restores the settings on that page only
local function restoreDefaults(keys)
    local db = AP.DB()
    for _, key in ipairs(keys) do
        db[key] = AP.Defaults[key]
        controls[key]:SetValue(AP.Defaults[key])
    end
    refreshRateRows()
    AP.SettingsChanged()
    AP.BagGlow.Repaint()
end

-- One canvas per page. Subpages register on the main page's category before the category joins the addon list, as
-- Blizzard's own example does (Blizzard_ImplementationReadme.lua:87-97)
EventUtil.ContinueOnPlayerLogin(function()
    local category
    for _, page in ipairs(PAGES) do
        local keys, switches = {}, {}
        local panel, content = BuildPanel(page.name or AP.title, page.intro, page.sections and function() restoreDefaults(keys) end)
        local above = content.intro
        for _, section in ipairs(page.help or {}) do
            above = AddHelpSection(content, above, section[1], section[2])
        end
        for _, section in ipairs(page.sections or {}) do
            local title, rows = unpack(section)
            if title then above = AddSectionHeader(content, above, title) end
            for _, def in ipairs(rows) do
                local add = def.dropdown and addDropdown or def.checkbox and addCheckbox or addSlider
                above = add(content, above, def)
                keys[#keys + 1] = def[1]
                if def.checkbox or def.dropdown then switches[#switches + 1] = def[1] end
            end
        end
        content.last = above
        -- Highlight Deals also changes from its checkbox on Auctionator's Shopping tab, so the page reads its checkboxes
        -- and dropdowns again each time the Settings window shows it (Blizzard_SettingsPanel.lua:7-11). Their SetValue
        -- only sets the control, so no change fires; sliders change only here and stay as they are
        panel.OnRefresh = function()
            for _, key in ipairs(switches) do controls[key]:SetValue(AP.DB()[key]) end
            refreshRateRows()
        end
        if category then
            Settings.RegisterCanvasLayoutSubcategory(category, panel, page.name)
        else
            category = Settings.RegisterCanvasLayoutCategory(panel, AP.title)
            categoryID = category:GetID()
        end
    end
    refreshRateRows()
    Settings.RegisterAddOnCategory(category)
end)

-- One long command and the short alias /sav. The bare command opens the settings; help and intro are the shared words, and any other word prints the hint.
SLASH_SIMPLEAUCTIONVALUE1, SLASH_SIMPLEAUCTIONVALUE2 = "/simpleauctionvalue", "/sav"
SlashCmdList.SIMPLEAUCTIONVALUE = function(message)
    local command = strtrim(message or ""):lower()
    if command == "" then
        AP.OpenSettings()
    elseif command == "help" or command == "?" then
        AP.Print("Type /sav for the settings, /sav intro to see the guide and the tip again, or /sav help for this list.")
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
