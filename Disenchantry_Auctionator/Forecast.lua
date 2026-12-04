local _, ns = ...
-- Pre-squish item levels only. Forever uses the mainline project ID, but
-- has its own 1.60.x client version and original-era item levels.
-- Reference: https://warcraft.wiki.gg/wiki/Disenchanting_tables
-- Uncommon: min/max ilvl, dust/essence/shard IDs, armor/weapon chances,
-- dust min/max quantity, essence min/max quantity. Shards always yield one.
local uncommon = {
    {5,15,10940,10938,nil,80,20,20,80,1,2,1,2},
    {16,20,10940,10939,10978,75,20,20,75,2,3,1,2},
    {21,25,10940,10998,10978,75,15,15,75,4,6,1,2},
    {26,30,11083,11082,11084,75,20,20,75,1,2,1,2},
    {31,35,11083,11134,11138,75,20,20,75,2,5,1,2},
    {36,40,11137,11135,11139,75,20,20,75,1,2,1,2},
    {41,45,11137,11174,11177,75,20,20,75,2,5,1,2},
    {46,50,11176,11175,11178,75,20,20,75,1,2,1,2},
    {51,55,11176,16202,14343,75,20,22,75,2,5,1,2},
    {56,60,16204,16203,14344,75,20,22,75,1,2,1,2},
    {61,65,16204,16203,14344,75,20,22,75,2,5,2,3},
}
local outland = {
    {79,79,22445,22447,22448,75,22,22,75,1,2,1,2},
    {80,99,22445,22447,22448,75,22,22,75,2,3,2,3},
    {100,120,22445,22446,22449,75,22,22,75,2,5,1,2},
}
local northrend = {
    {130,151,34054,34056,34053,75,22,22,75,2,3,1,2},
    {152,200,34054,34055,34052,75,22,22,75,4,7,1,2},
}
local rare = {
    {1,25,10978}, {26,30,11084}, {31,35,11138}, {36,40,11139},
    {41,45,11177}, {46,50,11178}, {51,55,14343}, {56,80,14344,20725},
}
local function outcome(id, chance, minQuantity, maxQuantity)
    return {itemID = id, chance = chance, minQuantity = minQuantity or 1, maxQuantity = maxQuantity or minQuantity or 1}
end
local function find(rows, level)
    for _, row in ipairs(rows) do
        if level >= row[1] and level <= row[2] then return row end
    end
end

ns.DisenchantResults = {}
-- Enchanter-crafted wands are exceptions to the quality/item-level tables.
-- Sources and scope: Docs/DisenchantExclusions.md. Use IDs, never localized names.
local noDisenchant = {
    [11287]=true, -- Lesser Magic Wand
    [11288]=true, -- Greater Magic Wand
    [11289]=true, -- Lesser Mystic Wand
    [11290]=true, -- Greater Mystic Wand
}
local foreverNoDisenchant = {
    [247789]=true, -- Novice's Practice Wand
    [249144]=true, -- Twisted Nether Wand
    [249234]=true, -- Dreambough Wand
    [249232]=true, -- Lesser Eternal Wand
    [249237]=true, -- Greater Eternal Wand
    [249385]=true, -- Brilliant Wand
}
local function IsForever()
    local version = GetBuildInfo and GetBuildInfo()
    return type(version) == "string" and version:match("^1%.60%.") ~= nil
end
function ns.DisenchantResults.IsExcluded(reference)
    if type(reference) == "table" then reference = reference.itemID or reference.link end
    local id = type(reference) == "number" and reference
        or type(reference) == "string" and tonumber(reference:match("item:(%d+)") or reference)
    return id ~= nil and (noDisenchant[id] == true or IsForever() and foreverNoDisenchant[id] == true) or false
end
function ns.DisenchantResults.IsRetail()
    return WOW_PROJECT_MAINLINE ~= nil and WOW_PROJECT_ID == WOW_PROJECT_MAINLINE and not IsForever()
end
function ns.DisenchantResults.IsSupported()
    return IsForever() or WOW_PROJECT_ID ~= nil
end
function ns.DisenchantResults.Get(item)
    if not item or not ns.DisenchantResults.IsSupported() then return nil end
    if ns.DisenchantResults.IsExcluded(item) then return nil end
    if ns.ForecastPolicy then
        local observed=ns.ForecastPolicy.Observed(item)
        if observed then return observed end
        local override=ns.ForecastPolicy.overrides[ns.ForecastPolicy.ItemID(item)]
        if ns.ForecastPolicy.IsForever() and override then return override end
        local estimate=ns.ForecastPolicy.Estimate(item)
        if estimate then return estimate end
        if ns.ForecastPolicy.IsUnverified(item) then return nil end
    end
    local forever = IsForever()
    local level, quality, expansion = item.baseItemLevel, item.quality, item.expansionID
    if not level or level <= 0 then return nil end
    -- Classic clients may return a sentinel (254) rather than an expansion.
    -- Era has only original materials. Elsewhere infer only the unambiguous
    -- low-level original range; do not guess across expansion overlaps.
    if forever or (WOW_PROJECT_CLASSIC and WOW_PROJECT_ID == WOW_PROJECT_CLASSIC) then
        expansion = 0
    elseif expansion == nil or expansion == 254 or expansion < 0 then
        if level <= 65 then expansion = 0 else return nil end
    end
    if item.classID ~= 2 and item.classID ~= 4 then return nil end
    if quality == 2 then
        local rows = expansion == 0 and uncommon or expansion == 1 and outland or expansion == 2 and northrend
        local row = rows and find(rows, level)
        if not row then return nil end
        local weapon = item.classID == 2
        local dust, essence = row[weapon and 8 or 6], row[weapon and 9 or 7]
        local essenceID = row[4]
        -- Forever: uncommon weapons ilvl 16-30 all yield Greater Magic Essence
        -- (Wowhead Forever disenchant data); armor keeps the classic essences.
        if forever and weapon and level >= 21 and level <= 30 then essenceID = 10939 end
        local results = {outcome(row[3], dust, row[10], row[11]), outcome(essenceID, essence, row[12], row[13])}
        if row[5] then results[#results + 1] = outcome(row[5], 100 - dust - essence) end
        return results
    elseif quality == 3 then
        local rows = expansion == 0 and rare
            or expansion == 1 and {{66,99,22448,20725},{100,115,22449,22450}}
            or expansion == 2 and {{130,166,34053},{167,200,34052}}
        local row = rows and find(rows, level)
        if not row then return nil end
        if row[4] then return {outcome(row[3],99.5),outcome(row[4],0.5)} end
        return {outcome(row[3],100)}
    elseif quality == 4 then
        local rows = expansion == 0 and {{40,45,11177,2,4},{46,50,11178,2,4},{51,55,14343,2,4},{56,60,20725,1,1},{61,88,20725,1,2}}
            or expansion == 1 and {{90,100,22450,1,2},{101,164,22450,1,2}}
            or expansion == 2 and {{185,199,34057,1,2},{200,284,34057,1,1}}
        local row = rows and find(rows, level)
        if row then return {outcome(row[3],100,row[4],row[5])} end
    end
end

local function materialPrice(id)
    return ns.Prices.GetAuctionatorValue(id)
end

-- Quantity ranges have no individual probabilities: use their midpoint.
function ns.DisenchantResults.ExpectedValue(item)
    local results = ns.DisenchantResults.Get(item)
    local prices = ns.Prices
    if not results or not prices then return nil end
    local total, common = 0, 0
    for _, result in ipairs(results) do
        if result.chance > 0 then
            local copper = materialPrice(result.itemID)
            if not copper then return nil end
            local quantity = result.meanQuantity or (result.minQuantity + result.maxQuantity) / 2
            local contribution = result.chance / 100 * quantity * copper
            total = total + contribution
            if result.chance > 1 then common = common + contribution end
        end
    end
    local multiplier = 1 + (not results.empirical and ns.ForecastPolicy and ns.ForecastPolicy.BonusPercent() or 0)/100
    return total * multiplier, common * multiplier
end

