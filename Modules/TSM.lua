local _, AP = ...

-- TSM's figures for an item, read through TradeSkillMaster's official public TSM_API when the TradeSkillMaster addon
-- is enabled. TSM Desktop App v1.0.18 added an addon-name guard to AppData.lua, so TSM_API is the supported path.
AP.TSM = {}

-- Official TSM_API price sources for every TSM field the addon displays (LibTSMApp Config/AuctionDBConfig.lua).
-- Decimal sources multiply by 1000 inside the custom string because CustomString.GetValue rounds to whole integers
-- (LibTSMApp Tooltip/Internal/AuctionDB.lua:132,137).
local FIELD_SOURCES = {
    marketValue = "DBMarket",
    historical = "DBHistorical",
    minBuyout = "DBMinBuyout",
    marketValueRecent = "DBRecent",
    numAuctions = "DBNumAuctions",
    regionMarketValue = "DBRegionMarketAvg",
    regionHistorical = "DBRegionHistorical",
    regionSale = "DBRegionSaleAvg",
    regionSalePercent = "DBRegionSaleRate * 1000",
    regionSoldPerDay = "DBRegionSoldPerDay * 1000",
}

local function available()
    return type(TSM_API) == "table" and type(TSM_API.GetCustomPriceValue) == "function"
end

-- Item link via TSM_API.ToItemString so gear variants keep their suffix, else "i:<itemID>"
local function itemStringFor(itemRef)
    if type(itemRef) == "string" and not itemRef:find("^i:%d+") and type(TSM_API.ToItemString) == "function" then
        local ok, converted = pcall(TSM_API.ToItemString, itemRef)
        if ok and type(converted) == "string" and converted:find("^[ip]:%d+") then return converted end
    end
    local itemID = AP.ItemID(itemRef)
    return itemID and ("i:" .. itemID) or nil
end

-- Any TSM figure by field name: copper for prices, count for numAuctions, thousandths for decimal rates
local function value(field, itemRef)
    if not available() then return nil end
    local source = FIELD_SOURCES[field]
    local itemString = source and itemStringFor(itemRef)
    if not itemString then return nil end
    local ok, amount = pcall(TSM_API.GetCustomPriceValue, source, itemString)
    return ok and type(amount) == "number" and amount > 0 and amount or nil
end

AP.TSM.Value = value

function AP.TSM.MarketValue(itemRef)
    return value("marketValue", itemRef)
end

function AP.TSM.SaleAverage(itemRef)
    return value("regionSale", itemRef)
end

function AP.TSM.SaleRate(itemRef)
    local permille = value("regionSalePercent", itemRef)
    return permille and permille / 1000
end

function AP.TSM.SoldPerDay(itemRef)
    local thousandths = value("regionSoldPerDay", itemRef)
    return thousandths and thousandths / 1000
end

-- ===== Data age =====
-- TSM_API tells no data age, so note the time in each block TradeSkillMaster_AppHelper hands to TSM after this addon loads
local blockTimes = {}
local builtTime

if TSM_APPHELPER_LOAD_DATA then
    hooksecurefunc("TSM_APPHELPER_LOAD_DATA", function(tag, realmOrRegion, data)
        local built = type(data) == "string" and tonumber(data:match("^return {downloadTime=(%d+)"))
        if built then blockTimes[(tag .. ":" .. realmOrRegion):lower()] = built end
    end)
end

-- The ruleset and faction that name the player's blocks are known at login
EventUtil.ContinueOnPlayerLogin(function()
    local hardcore = C_GameRules.IsGameRuleActive(Enum.GameRule.HardcoreRuleset)
    local region = (hardcore and "Forever-HC-" or "Forever-") .. GetCurrentRegionName()
    builtTime = blockTimes[("AUCTIONDB_NON_COMMODITY_SCAN_STAT:" .. AP.HouseKey()):lower()]
        or blockTimes[("AUCTIONDB_REGION_SALE:" .. region):lower()]
end)

-- When TSM built its Market Values, else its region sale figures, as time(); nil without either
function AP.TSM.BuiltTime()
    return builtTime
end

-- ===== Availability =====
-- Linen Cloth, Copper Ore and Silverleaf trade on every Auction House, so a price for one shows TSM has its data
local PROBE_ITEMS = { "i:2589", "i:2770", "i:765" }
local loadedProbes = {}

-- Whether TSM holds the realm or region data a field comes from, as TradeSkillMaster also runs without the app's data
function AP.TSM.Has(field)
    local probe = field:find("^region") and "regionSale" or "marketValue"
    for _, item in ipairs(PROBE_ITEMS) do
        loadedProbes[probe] = loadedProbes[probe] or value(probe, item) ~= nil
    end
    return loadedProbes[probe]
end

function AP.TSM.HasMarketValues() return AP.TSM.Has("marketValue") end
function AP.TSM.HasSaleAverage() return AP.TSM.Has("regionSale") end
function AP.TSM.HasSaleRates() return AP.TSM.Has("regionSalePercent") end
function AP.TSM.HasAny() return AP.TSM.HasMarketValues() or AP.TSM.HasSaleAverage() end

local ADDON, APP_HELPER = "TradeSkillMaster", "TradeSkillMaster_AppHelper"

function AP.TSM.IsDisabled()
    return C_AddOns.DoesAddOnExist(ADDON) and not C_AddOns.IsAddOnLoaded(ADDON)
end

-- The one step that brings a field's missing data, nil while the data is there
function AP.TSM.Missing(field)
    if AP.TSM.Has(field) then return nil end
    if not C_AddOns.DoesAddOnExist(ADDON) then return "Needs the TradeSkillMaster addon and the TSM desktop app." end
    if AP.TSM.IsDisabled() then return "TradeSkillMaster is disabled. Enable it under AddOns in the game menu." end
    if not C_AddOns.IsAddOnLoaded(APP_HELPER) then return "Needs the TradeSkillMaster_AppHelper addon enabled." end
    if field:find("^region") then return "Needs data from the TSM desktop app. Run the app, then type /reload." end
    return "Needs your ruleset and faction in the TSM desktop app. Use Add Realm there, then type /reload."
end
