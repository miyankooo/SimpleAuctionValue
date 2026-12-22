local _, AP = ...

-- Hourly prices of the player's own Auction House, from Blizzard's WoW Forever auction API. The repo's Prices
-- workflow (.github/prices.py) picks up each house's hourly snapshot within minutes and uploads the prices of every
-- house once a day as the addon SimpleAuctionDB, its own CurseForge project, which the CurseForge app installs with
-- this one. The game reads it at login and /reload. Per item ID, all variants together:
-- the lowest price of the latest snapshot, missing when none is listed; then for the last 7 and 14 days the average of
-- the hourly lowest prices without the cheapest and dearest 20% of hours, and the hours with a listing behind it
AP.Prices = {}

-- The player's house as SimpleAuctionDB hands it: { time = the snapshot's time(), body = its items as text until the first
-- lookup parses them into latest and, per window of days, averages and hours }
local house

-- The player's house key, false where the client cannot say
local ownKey

-- SimpleAuctionDB's Prices.lua calls this once per house of both regions, so it is a global: add-ons share no tables.
-- Only the player's own house is kept. An error here would stop the rest of the file, so the key is pcalled
function SimpleAuctionValue_LoadPrices(region, key, snapshotTime, items)
    if ownKey == nil then
        local ok, value = pcall(AP.HouseKey)
        ownKey = ok and value or false
    end
    if region == GetCurrentRegionName() and key == ownKey and type(items) == "string" then
        house = { time = snapshotTime, body = items }
    end
end

-- The house with its items parsed, at the first lookup, so login pays only for keeping the text
local function parsed()
    if house and house.body then
        local latest, windows, count = {}, { [7] = { average = {}, hours = {} }, [14] = { average = {}, hours = {} } }, 0
        for id, now, mean7, listed7, mean14, listed14 in house.body:gmatch("(%d+):(%d*):(%d*):(%d+):(%d*):(%d+)") do
            local itemID = tonumber(id)
            latest[itemID] = tonumber(now)
            windows[7].average[itemID], windows[7].hours[itemID] = tonumber(mean7), tonumber(listed7)
            windows[14].average[itemID], windows[14].hours[itemID] = tonumber(mean14), tonumber(listed14)
            count = count + 1
        end
        house.latest, house.windows, house.count, house.body = latest, windows, count, nil
    end
    return house
end

-- The lowest price of the latest snapshot, in copper; nil when none is listed
function AP.Prices.Latest(itemRef)
    local data = parsed()
    return data and data.latest[AP.ItemID(itemRef)]
end

-- The trimmed average of the hourly lowest prices over the last 7 or 14 days, in copper, and the hours with a listing
-- behind it
function AP.Prices.Average(itemRef, days)
    local data = parsed()
    local itemID = data and AP.ItemID(itemRef)
    local window = data and data.windows[days]
    if not (itemID and window) then return nil end
    return window.average[itemID], window.hours[itemID]
end

-- When Blizzard took the latest snapshot, as time(); nil without SimpleAuctionDB's data
function AP.Prices.Time()
    return house and house.time
end

-- Whether SimpleAuctionDB loaded data for the player's own Auction House
function AP.Prices.HasData()
    return house ~= nil
end

-- How many items the loaded snapshot knows, for estimating full scan progress
function AP.Prices.Count()
    local data = parsed()
    return data and data.count or 0
end

-- SimpleAuctionDB loads on demand, so its prices cost nothing while this addon is off. Loaded at login, once the
-- ruleset and faction that pick the player's house are known
local PRICES_ADDON = "SimpleAuctionDB"

EventUtil.ContinueOnPlayerLogin(function()
    if C_AddOns.DoesAddOnExist(PRICES_ADDON) then C_AddOns.LoadAddOn(PRICES_ADDON) end
end)
