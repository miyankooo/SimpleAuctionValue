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

function AP.TSM.Has(field)
    return available() and FIELD_SOURCES[field] ~= nil
end

function AP.TSM.HasMarketValues() return available() end
function AP.TSM.HasSaleAverage() return available() end
function AP.TSM.HasSaleRates() return available() end
function AP.TSM.HasAny() return available() end
