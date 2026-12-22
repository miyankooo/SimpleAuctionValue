local addonName, AP = ...

-- TSM's figures for an item, read straight from the TSM desktop app's data file, so the TradeSkillMaster addon can be
-- disabled or load in any order. Every figure TSM's AuctionDB offers for the player's own Auction House and region
-- (LibTSMApp Config/AuctionDBConfig.lua), from six of the app's blocks:
-- - The Market Value of the player's own Auction House, filed by ruleset and faction, such as PvP-Alliance: TSM's
--   weighted 14-day average of the cheapest listings there (DBMarket). It is the TSM counterpart of Auctionator's
--   Avg Min Buyout, and the market value the list percentages measure against wherever it exists.
-- - The 60-day average of that Market Value, filed the same way (DBHistorical).
-- - The latest scan of that Auction House, filed the same way: its minimum buyout, its own market value and its
--   number of auctions (DBMinBuyout, DBRecent, DBNumAuctions).
-- - The region's averages of the Market Value and its 60-day average (DBRegionMarketAvg, DBRegionHistorical).
-- - The region's sale figures, from the sales and purchases TSM users record (DBRegionSaleAvg, DBRegionSaleRate,
--   DBRegionSoldPerDay). The region is Forever in the player's region, every ruleset and both factions, hardcore
--   apart: TSM publishes sales per region only, so every sale figure is the region's, and says so in its label.
-- The app's commodity blocks stay unread: Forever files every item in the blocks above.
-- Never a single auction's price: that comes from Auctionator, which holds what the player saw in the Auction House.
-- AppData.lua hands each block to SimpleAuctionValue_LoadTSMData, as TradeSkillMaster_AppHelper's own load of the same
-- file hands it to TSM (see Loading below). Each figure is nil without its block. Tags, keys, fields and packing as
-- TSM v4.15.12 reads them (LibTSMService AppHelper/AppHelper.lua and AuctionDB/AuctionDB.lua, LibTSMApp
-- Config/AuctionDBConfig.lua, LibTSMWoW Util/SessionInfo.lua)
AP.TSM = {}

-- ===== The blocks =====
local MARKET_TAG, HISTORICAL_TAG = "AUCTIONDB_NON_COMMODITY_SCAN_STAT", "AUCTIONDB_NON_COMMODITY_HISTORICAL"
local SCAN_TAG = "AUCTIONDB_NON_COMMODITY_DATA"
local SALE_TAG, REGION_MARKET_TAG, REGION_HISTORICAL_TAG = "AUCTIONDB_REGION_SALE", "AUCTIONDB_REGION_STAT", "AUCTIONDB_REGION_HISTORICAL"

local function regionKey()
    local hardcore = C_GameRules.IsGameRuleActive(Enum.GameRule.HardcoreRuleset)
    return (hardcore and "Forever-HC-" or "Forever-") .. GetCurrentRegionName()
end

-- The key the app files each block under for this character, as TSM matches it (AppHelper.lua): the realm blocks by
-- ruleset and faction, the region blocks by Forever-<region> or Forever-HC-<region>
local KEYS = {
    [MARKET_TAG] = AP.HouseKey,
    [HISTORICAL_TAG] = AP.HouseKey,
    [SCAN_TAG] = AP.HouseKey,
    [SALE_TAG] = regionKey,
    [REGION_MARKET_TAG] = regionKey,
    [REGION_HISTORICAL_TAG] = regionKey,
}

-- The block each field comes in, by TSM's field names
local FIELD_TAGS = {
    marketValue = MARKET_TAG,
    historical = HISTORICAL_TAG,
    minBuyout = SCAN_TAG,
    marketValueRecent = SCAN_TAG,
    numAuctions = SCAN_TAG,
    regionMarketValue = REGION_MARKET_TAG,
    regionHistorical = REGION_HISTORICAL_TAG,
    regionSale = SALE_TAG,
    regionSalePercent = SALE_TAG,
    regionSoldPerDay = SALE_TAG,
}

-- Each tag's key in lower case, false where the client cannot say; and the blocks by tag, each { fields = field to
-- column, built = time(), body = its rows as text until the first lookup parses them into rows }
local keys, blocks = {}, {}

-- AppData.lua calls this once per block as select(2, ...).LoadData(tag, realmOrRegion, data), through the helper's
-- first file, so it is a global: add-ons share no tables. A block is kept as text and parsed at its first lookup, so
-- login pays only for a few string matches
function SimpleAuctionValue_LoadTSMData(tag, realmOrRegion, data)
    local keyFor = KEYS[tag]
    if not keyFor or type(realmOrRegion) ~= "string" or type(data) ~= "string" then return end
    -- An error here would stop the rest of the file, so an unknown key only means no block matches
    if keys[tag] == nil then
        local ok, key = pcall(keyFor)
        keys[tag] = ok and type(key) == "string" and key:lower() or false
    end
    if realmOrRegion:lower() ~= keys[tag] then return end

    -- The payload reads return {downloadTime=...,fields={"itemString",...},data={{item,value,...},...}}
    local _, dataStart = data:find(",data={", 1, true)
    local fieldList = dataStart and data:sub(1, dataStart):match("fields={(.-)}")
    if not fieldList then return end
    -- itemString is the first field and the key of each row, so the nth field is the row's (n - 1)th value
    local fields, column = {}, 0
    for field in fieldList:gmatch('"([^"]+)"') do
        if column > 0 then fields[field] = column end
        column = column + 1
    end
    -- downloadTime is when TSM built the block, the time TSM's own "last updated" goes by (AuctionDB.lua)
    local built = tonumber(data:sub(1, dataStart):match("downloadTime=(%d+)"))
    local body = data:sub(dataStart + 1, -3)
    if body == "" then return end
    blocks[tag] = { fields = fields, built = built, body = body }
end

-- A block's rows by item string, "i:<itemID>" for a plain item. A variant such as i:259891::i1 also answers for its
-- base item, since the addon looks items up by item ID and TSM falls back to the base item
local function rows(block)
    if not block.rows then
        local parsed = {}
        for item, values in block.body:gmatch('{"?([^,"]+)"?,([^}]+)}') do
            local key = tonumber(item) and ("i:" .. item) or item
            local base = key:match("^i:%d+")
            if base and base ~= key and not parsed[base] then parsed[base] = values end
            parsed[key] = values
        end
        block.rows, block.body = parsed, nil
    end
    return block.rows
end

-- TSM packs each value in base 32 and cuts values over 6 digits in two, since tonumber only holds 32 bits
local function unpack32(packed)
    if #packed > 6 then
        local low, high = tonumber(packed:sub(-6), 32), tonumber(packed:sub(1, -7), 32)
        return low and high and low + high * 2 ^ 30 or 0
    end
    return tonumber(packed, 32) or 0
end

-- An item's field in a block; nil when missing or zero, as TSM's own lookup. A row is unpacked at its first lookup and
-- kept unpacked, as TSM does. Takes a link, an item string or an auction item key
local function value(field, itemRef)
    local block = blocks[FIELD_TAGS[field]]
    local column = block and block.fields[field]
    local itemID = column and AP.ItemID(itemRef)
    if not itemID then return nil end
    local all, key = rows(block), "i:" .. itemID
    local row = all[key]
    if type(row) == "string" then
        local values = { strsplit(",", row) }
        for index, packed in ipairs(values) do values[index] = unpack32(packed) end
        all[key], row = values, values
    end
    local amount = row and row[column]
    return amount and amount > 0 and amount or nil
end

-- ===== Figures =====
-- Any field as the app writes it: copper for prices, a count for numAuctions
AP.TSM.Value = value

-- What the item lists for on the player's own Auction House, in copper (DBMarket)
function AP.TSM.MarketValue(itemRef)
    return value("marketValue", itemRef)
end

-- What TSM users paid and received for the item across the region, in copper (DBRegionSaleAvg)
function AP.TSM.SaleAverage(itemRef)
    return value("regionSale", itemRef)
end

-- The share of the item's auctions that sell across the region, from 0 to 1; the app writes it in thousandths
-- (DBRegionSaleRate)
function AP.TSM.SaleRate(itemRef)
    local permille = value("regionSalePercent", itemRef)
    return permille and permille / 1000
end

-- Units of the item sold per day on an average Auction House of the region; the app writes it in thousandths
-- (DBRegionSoldPerDay, which TSM's own tooltip shows with three decimals)
function AP.TSM.SoldPerDay(itemRef)
    local thousandths = value("regionSoldPerDay", itemRef)
    return thousandths and thousandths / 1000
end

-- Whether the app's data carries a field for this character
function AP.TSM.Has(field)
    local block = blocks[FIELD_TAGS[field]]
    return block ~= nil and block.fields[field] ~= nil
end

-- Whether TSM's Market Value, region sale average, sale rates or any TSM block is loaded
function AP.TSM.HasMarketValues() return AP.TSM.Has("marketValue") end
function AP.TSM.HasSaleAverage() return AP.TSM.Has("regionSale") end
function AP.TSM.HasSaleRates() return AP.TSM.Has("regionSalePercent") end
function AP.TSM.HasAny() return next(blocks) ~= nil end

-- When TSM built its Market Values, else its region sale figures, as time(), every few hours or about daily. Not when
-- the app last synced, which says only that the app looked for news. nil without either
function AP.TSM.BuiltTime()
    local block = blocks[MARKET_TAG] or blocks[SALE_TAG]
    return block and block.built
end

-- ===== Parsing ahead =====
-- A block takes a few milliseconds to parse, so the first tooltip would pay for every block it reads at once. A few
-- seconds after login, once the login rush is over, each loaded block is parsed on a frame of its own; a lookup before
-- then parses its block itself
local PARSE_DELAY_SECONDS = 5

EventUtil.ContinueOnPlayerLogin(function()
    local pending = {}
    for _, block in pairs(blocks) do pending[#pending + 1] = block end
    local function parseNext()
        local block = table.remove(pending)
        if not block then return end
        rows(block)
        C_Timer.After(0, parseNext)
    end
    C_Timer.After(PARSE_DELAY_SECONDS, parseNext)
end)

-- ===== Loading =====
-- AppData.lua lives in TSM's AppHelper folder, which players without TSM do not have, and a toc line naming a missing
-- file raises a Lua warning at every login (seen in game on 2026-11-12). So the file is listed by a load-on-demand
-- helper shipped with the addon, SimpleAuctionValue_TSM, loaded only where the AppHelper folder exists, enabled or not
local HELPER, APP_HELPER = "SimpleAuctionValue_TSM", "TradeSkillMaster_AppHelper"

-- At this addon's own load, before login, so the data is there for the first tooltip; once, as
-- the client loads an add-on
EventUtil.ContinueOnAddOnLoaded(addonName, function()
    if C_AddOns.DoesAddOnExist(APP_HELPER) and C_AddOns.DoesAddOnExist(HELPER) then
        C_AddOns.LoadAddOn(HELPER)
    end
end)
