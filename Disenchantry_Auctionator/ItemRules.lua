-- Item rules are shared by scanning, queue policy and the settings panel.
local _, ns = ...
local App, Rules = ns.App, {}
ns.ItemRules = Rules

local refusalPhrases = {"cannot be disenchanted", "can not be disenchanted", "nicht entzauberbar", "kann nicht entzaubert"}
local function append(list, text)
    if ns.Client.IsPublicString(text) then list[#list + 1] = text end
end
function Rules.Tooltip(item)
    local text = {}
    if not item then return text end
    if C_TooltipInfo and C_TooltipInfo.GetBagItem and item.bag ~= nil and item.slot ~= nil then
        local payload = C_TooltipInfo.GetBagItem(item.bag, item.slot)
        for _, line in ipairs(payload and payload.lines or {}) do
            for _, field in ipairs({"leftText", "rightText", "text"}) do append(text, line[field]) end
        end
    end
    if #text > 0 then return text end
    if not App.scanTooltip then
        App.scanTooltip = CreateFrame("GameTooltip", "DisenchantryAuctionator_ScanTooltip", UIParent, "GameTooltipTemplate")
    end
    local tip = App.scanTooltip
    tip:SetOwner(UIParent, "ANCHOR_NONE")
    tip:ClearLines()
    if item.bag ~= nil and item.slot ~= nil then tip:SetBagItem(item.bag, item.slot)
    elseif item.link then tip:SetHyperlink(item.link)
    else tip:Hide(); return text end
    for number = 1, tip:NumLines() or 0 do
        local region = _G[tip:GetName() .. "TextLeft" .. number]
        append(text, region and region:GetText())
    end
    tip:Hide()
    return text
end
function Rules.Refuses(item)
    if ns.DisenchantResults.IsExcluded(item) then return true end
    local exact = {}
    for _, global in ipairs({"ERR_CANT_BE_DISENCHANTED", "ITEM_DISENCHANT_NOT_DISENCHANTABLE"}) do
        local value = _G[global]
        if ns.Client.IsPublicString(value) then exact[App.StripColorCodes(value):lower()] = true end
    end
    for _, text in ipairs(Rules.Tooltip(item)) do
        local plain = App.StripColorCodes(text):lower()
        if exact[plain] then return true end
        for _, phrase in ipairs(refusalPhrases) do if plain:find(phrase, 1, true) then return true end end
    end
    return false
end
