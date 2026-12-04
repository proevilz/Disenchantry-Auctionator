local addonName, ns = ...
local App = {}
ns.App = App
ns.Client = {}
function App.Print(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cff7dd3fcDE Scan:|r " .. message)
end

-- Keep this tab's controls separate. Read optional forecast history and blacklist
-- from the original addon when present, without writing to its SavedVariables.
local init = CreateFrame("Frame")
init:RegisterEvent("ADDON_LOADED")
init:SetScript("OnEvent", function(self, _, name)
    if name ~= addonName then return end
    local source = DisenchantryDB or {}
    if not DisenchantryAuctionatorSettings then
        DisenchantryAuctionatorSettings = {}
        for _, key in ipairs({"auctionMinProfitCopper", "auctionAllowLoss", "auctionMaxLossCopper", "auctionMaterialID"}) do
            DisenchantryAuctionatorSettings[key] = source[key]
        end
    end
    App.db = setmetatable({}, {
        __index = function(_, key)
            if key == "blacklist" or key == "disenchantSamples" or key == "salvagerMode"
                or key == "salvagerBonusPercent" or key == "auctionatorSource" then
                return source[key]
            end
            return DisenchantryAuctionatorSettings[key]
        end,
        __newindex = function(_, key, value) DisenchantryAuctionatorSettings[key] = value end,
    })
    self:UnregisterEvent("ADDON_LOADED")
end)

function App.ForecastPreferencesChanged()
    ns.Prices.ClearCache()
    local scan = ns.AuctionScan
    if scan.running then scan.Stop(); scan.Start()
    elseif scan.pausedState then scan.Stop()
    elseif scan.OnChanged then scan.OnChanged() end
end

function App.GetItemInfoSafe(item)
    return (C_Item and C_Item.GetItemInfo or GetItemInfo)(item)
end
function App.StripColorCodes(text)
    if type(text) ~= "string" then
        return ""
    end
    return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1"))
end
function ns.Client.IsPublicString(value)
    if type(value) ~= "string" then
        return false
    end
    if issecretvalue and issecretvalue(value) then
        return false
    end
    local ok, valid = pcall(function()
        return value ~= ""
    end)
    return ok and valid == true
end
App.BACKDROP_WINDOW = {
    bgFile="Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",
    tile=true, tileSize=32, edgeSize=24, insets={left=6,right=6,top=6,bottom=6},
}
App.BACKDROP_PANEL = {
    bgFile="Interface\\Tooltips\\UI-Tooltip-Background", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",
    tile=true, tileSize=16, edgeSize=16, insets={left=4,right=4,top=4,bottom=4},
}
local UI = {}
ns.UI = UI
function UI.Surface(parent)
    local region = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    region:SetBackdrop(App.BACKDROP_WINDOW)
    return region
end
function UI.DismissTooltip(owner)
    if owner and GameTooltip:IsOwned(owner) then
        GameTooltip:Hide()
    end
end
function UI.BindTooltip(control, enter)
    control:SetScript("OnEnter", enter)
    control:SetScript("OnLeave", UI.DismissTooltip)
    -- Hook instead of replacing the control's own cleanup.
    control:HookScript("OnHide", UI.DismissTooltip)
end

