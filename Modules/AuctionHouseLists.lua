local _, AP = ...

-- The relative value on Blizzard's own auction lists: a coloured percentage column beside each row's price, and buy
-- list rows that are deals (AP.Trend.IsDeal) glow green while Highlight Deals is ticked. A frame of the addon's own
-- repaints the visible rows while the Auction House shows, so no addon code ever runs inside Blizzard's list updates,
-- whose row data later feeds the restricted purchase calls.

-- Each list by its keys under AuctionHouseFrame, the row field with its price, whether the player buys from it, and
-- where its column sits: the row cell it hangs on (that cell's money with money = true), the point of the percentage
-- (also its justification), the point on the cell, the offset, and whether a header labels it.
-- Places come from Blizzard_AuctionHouseTableBuilder.lua: money sits left in its cell at the width of the list's
-- widest price, with the owned checkmark 6 px right of it and 16 wide, so each column takes space no text of
-- Blizzard's reaches.
local LISTS = {
    -- Price first and right-aligned, so wide prices leave no room before the money: the end of the name column that
    -- follows, which item names rarely reach, under its own header
    { "BrowseResultsFrame", "ItemList", price = "minPrice", buy = true, cell = 2, point = "RIGHT", to = "RIGHT", x = -4, header = true },
    -- No headers and a narrow quantity column: right after the price and its checkmark
    { "CommoditiesBuyFrame", "ItemList", price = "unitPrice", buy = true, cell = 1, money = true, point = "LEFT", to = "RIGHT", x = 28 },
    -- Quantity left-aligned in a wide column: the end of that column, before the socket icon
    { "ItemBuyFrame", "ItemList", price = "buyoutAmount", buy = true, cell = 3, point = "RIGHT", to = "RIGHT", x = -4, header = true },
    -- Quantity keeps 80 px blank before the seller: the end of that blank
    { "CommoditiesSellList", price = "unitPrice", cell = 3, point = "RIGHT", to = "LEFT", x = -16, header = true },
    -- Buyout fills the row: the end of the buyout column
    { "ItemSellList", price = "buyoutAmount", cell = 2, point = "RIGHT", to = "RIGHT", x = -4, header = true },
}

-- Blizzard's own row highlight, tinted in the deal colour, so a deal reads as part of the list
local DEAL_ATLAS = "auctionhouse-ui-row-highlight"

-- Per-row state lives here, keyed by Blizzard's rows, never on their frames
local WEAK = { __mode = "k" }
local texts, glows = setmetatable({}, WEAK), setmetatable({}, WEAK)
local paintedData, paintedRevision, anchoredTo = setmetatable({}, WEAK), setmetatable({}, WEAK), setmetatable({}, WEAK)

-- The settings revision, Highlight Deals and Show in Blizzard's Lists of the pass under way, read once per frame instead
-- of once per row; a row repaints when the revision changes, as the glows follow the thresholds and the checkboxes
local passRevision, passOn, passColumn

local function listFrame(list)
    local frame = AuctionHouseFrame
    for _, key in ipairs(list) do
        frame = frame and frame[key]
    end
    return frame
end

-- The frame the column hangs on in this row. Blizzard hands cells between rows when it lays a list out again,
-- so it is looked up every pass
local function anchorFor(row, list)
    local cell = row.cells and row.cells[list.cell]
    if cell and list.money then return cell.MoneyDisplay end
    return cell
end

-- The percentage belongs to the row, so it moves and clips with it whichever cells Blizzard gives the row
local function textFor(row, list)
    local text = texts[row]
    if not text then
        text = AP.CreateText(row, nil, "OVERLAY")
        text:SetJustifyH(list.point)
        texts[row] = text
    end
    return text
end

local function dealGlowFor(row)
    local glow = glows[row]
    if not glow then
        glow = row:CreateTexture(nil, "BACKGROUND", nil, 2)
        glow:SetAtlas(DEAL_ATLAS)
        glow:SetAllPoints()
        glow:SetBlendMode("ADD")
        glow:SetVertexColor(AP.HighlightDeals.DEAL_COLOR:GetRGB())
        glows[row] = glow
    end
    return glow
end

-- The header's tooltip: what the percentage measures against, its colours, and where it sorts
local function fillHeaderTooltip(tooltip)
    GameTooltip_SetTitle(tooltip, AP.Trend.HEADER)
    GameTooltip_AddNormalLine(tooltip, ("Each price against %s, in percent. Green marks a good price for this list, "
        .. "red a poor one, and grey rests on under %d days of prices."):format(AP.Trend.ReferenceName(),
        AP.Trend.MIN_DAYS))
    GameTooltip_AddNormalLine(tooltip, "Blizzard's lists sort only by their own columns. Auctionator's Shopping tab "
        .. "sorts by this one. Type /sav and pick Measure Against on the Auction House page to change what it measures "
        .. "against.")
end

-- The header sits over the column in the list's own header row, at the column's offset from that row. It is a frame of
-- the addon's own above Blizzard's header buttons, so a click on it sorts nothing and a hover explains the column
local function placeHeader(list, frame, anchor)
    local container = frame.HeaderContainer
    local edge = list.to == "LEFT" and anchor:GetLeft() or anchor:GetRight()
    local left = container and container:GetLeft()
    if not (edge and left) then return end

    local x = edge + list.x - left
    if list.headerX == x then return end
    list.headerX = x

    if not list.headerFrame then
        local header = CreateFrame("Frame", nil, container)
        -- Blizzard's header buttons are children of the container, a level above it
        header:SetFrameLevel(container:GetFrameLevel() + 2)
        header:EnableMouse(true)
        AP.AttachTooltip(header, fillHeaderTooltip)
        local text = AP.CreateText(header, nil, "OVERLAY")
        text:SetText(AP.Trend.HEADER)
        text:SetAllPoints()
        text:SetJustifyH(list.point)
        header:SetWidth(math.ceil(text:GetUnboundedStringWidth()))
        list.headerFrame = header
    end
    list.headerFrame:ClearAllPoints()
    list.headerFrame:SetHeight(container:GetHeight())
    list.headerFrame:SetPoint(list.point, container, "LEFT", x, 0)
end

-- Rows keep the same result table until Blizzard hands them another, so a row is only worked out again on a change of
-- its result or of the deal rule
local function paintRow(row, list)
    local anchor = anchorFor(row, list)
    if not anchor then return end
    list.sample = anchor

    local text = textFor(row, list)
    if anchoredTo[row] ~= anchor then
        text:ClearAllPoints()
        text:SetPoint(list.point, anchor, list.to, list.x, 0)
        anchoredTo[row] = anchor
    end

    local rowData = row.rowData
    if paintedData[row] == rowData and paintedRevision[row] == passRevision then return end
    paintedData[row], paintedRevision[row] = rowData, passRevision

    local value, pct, trusted, itemRef
    if rowData then
        itemRef = AP.Trend.RefFor(rowData)
        value, pct, trusted = AP.Trend.Relative(rowData[list.price], itemRef, list.buy and AP.Trend.UP_RED or AP.Trend.UP_GREEN)
    end
    -- Hidden, the column shows nothing, while the deal glow below still follows the percentage
    text:SetText(passColumn and value or "")

    if passOn and list.buy and rowData and AP.Trend.IsDeal(pct, trusted, itemRef) then
        dealGlowFor(row):Show()
    elseif glows[row] then
        glows[row]:Hide()
    end
end

-- One painter per list, made once, so the per-frame walk allocates nothing
for _, list in ipairs(LISTS) do
    list.paint = function(row) paintRow(row, list) end
end

local function paint()
    passRevision, passOn, passColumn = AP.settingsRevision, AP.HighlightDeals.IsOn(), AP.DB().columnBlizzard
    for _, list in ipairs(LISTS) do
        local frame = listFrame(list)
        if frame and frame:IsVisible() and frame.ScrollBox then
            list.sample = nil
            frame.ScrollBox:ForEachFrame(list.paint)
            if list.header and list.sample then placeHeader(list, frame, list.sample) end
            if list.headerFrame then list.headerFrame:SetShown(passColumn) end
        end
    end
end

-- Children of the Auction House only update while it shows, so the painter costs nothing elsewhere
EventUtil.ContinueOnAddOnLoaded("Blizzard_AuctionHouseUI", function()
    local painter = CreateFrame("Frame", nil, AuctionHouseFrame)
    painter:SetScript("OnUpdate", paint)
end)
