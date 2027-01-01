local addonName, AP = ...

-- Blizzard sends every click on an addon link to all addons through SetItemRef, so nothing is hooked.
local LINK = LinkTypes.AddOn .. ":" .. addonName

local function PrintWelcome()
    local settings = NORMAL_FONT_COLOR:WrapTextInColorCode(LinkUtil.FormatLink(LinkTypes.AddOn, "[" .. SETTINGS .. "]", addonName))
    AP.Print("Shows whether an auction price is good or poor, in item tooltips and the Auction House. Open the " .. settings
        .. " or type /sav to choose what shows.")
end

-- The welcome line now, and the Full Scan help tip at once while Full Scan shows, otherwise at its next show
function AP.ReplayIntro()
    PrintWelcome()
    AP.DB().tipSeen = nil
    AP.FullScanButton.ShowTip()
end

-- A link from restricted content can be secret, so it is checked before the comparison
EventRegistry:RegisterCallback("SetItemRef", function(_, link)
    if AP.CanAccess(link) and link == LINK then AP.OpenSettings() end
end, AP)

-- Once per account. guideSeen is the key an account that saw the older guide already has
EventUtil.ContinueOnPlayerLogin(function()
    if AP.DB().guideSeen then return end
    AP.DB().guideSeen = true
    PrintWelcome()
end)
