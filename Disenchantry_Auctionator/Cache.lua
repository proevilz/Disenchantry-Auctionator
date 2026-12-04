local _, ns = ...
local Cache = {}
ns.Cache = Cache
local maxAge = 20 * 60

local function market()
    local realm, faction = GetRealmName(), UnitFactionGroup("player")
    if realm and realm ~= "" and faction then return realm .. "/" .. faction end
end

local function finiteInteger(value)
    return type(value) == "number" and value >= 0 and value < math.huge and value == math.floor(value)
end

function Cache.Save(rows)
    local scope = market()
    if not scope or type(rows) ~= "table" then return end
    local itemInfo = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    local items, indices = {}, {}
    for _, row in ipairs(rows) do
        local key = row.itemKey
        if key and finiteInteger(key.itemID) and key.itemID > 0 and finiteInteger(row.minPrice)
            and finiteInteger(row.totalQuantity) and row.totalQuantity > 0 then
            local class
            if itemInfo then class = select(6, itemInfo(key.itemID)) end
            if not class or class == 2 or class == 4 then
                local id = {key.itemID, key.itemLevel or 0, key.itemSuffix or 0, key.battlePetSpeciesID or 0}
                local name = table.concat(id, ":")
                local index = indices[name] or (#items + 1)
                indices[name] = index
                id[5], id[6] = row.minPrice, row.totalQuantity
                items[index] = id
            end
        end
    end
    DisenchantryAuctionatorDB = DisenchantryAuctionatorDB or {}
    DisenchantryAuctionatorDB[scope] = {version=1, saved=GetServerTime(), items=items}
end

function Cache.Read()
    local snapshot = DisenchantryAuctionatorDB and DisenchantryAuctionatorDB[market()]
    if type(snapshot) ~= "table" or snapshot.version ~= 1 or not finiteInteger(snapshot.saved)
        or type(snapshot.items) ~= "table" then return end
    local age = GetServerTime() - snapshot.saved
    if age < 0 or age > maxAge then return end
    local rows = {}
    for _, item in ipairs(snapshot.items) do
        if type(item) == "table" and finiteInteger(item[1]) and finiteInteger(item[2])
            and type(item[3]) == "number" and finiteInteger(item[4]) and finiteInteger(item[5])
            and finiteInteger(item[6]) then
            rows[#rows+1] = {itemKey={itemID=item[1], itemLevel=item[2], itemSuffix=item[3],
                battlePetSpeciesID=item[4]}, minPrice=item[5], totalQuantity=item[6]}
        end
    end
    if #rows > 0 then return rows, age end
end

local events = Auctionator.IncrementalScan and Auctionator.IncrementalScan.Events
if events and events.ScanComplete and Auctionator.EventBus then
    Auctionator.EventBus:Register({ReceiveEvent=function(_, _, rows) Cache.Save(rows) end}, {events.ScanComplete})
end
