-- Run from the repository root. Optionally pass the installed addon directory.
local root = arg[1] or "Disenchantry_Auctionator"
local addon = {}
local now, faction, listener = 2000, "Horde", nil
GetRealmName = function() return "Test realm" end
UnitFactionGroup = function() return faction end
GetServerTime = function() return now end
GetTime = GetServerTime
GetItemInfoInstant = function(id) return id, nil, nil, nil, nil, id == 100 and 7 or 2 end
Auctionator = {IncrementalScan={Events={ScanComplete="complete"}},
    EventBus={Register=function(_, target, events)
        assert(events[1] == "complete")
        listener = target
    end}}
assert(loadfile(root .. "/Cache.lua"))("Disenchantry_Auctionator", addon)
local function summary(id, price, suffix)
    return {itemKey={itemID=id, itemSuffix=suffix}, minPrice=price, totalQuantity=1}
end
local rows = {summary(1, 5, -1), summary(100, 1), summary(1, 9, -1)}
for id=1,25 do rows[#rows+1] = summary(id, 100-id) end
listener:ReceiveEvent("complete", rows)
local saved = DisenchantryAuctionatorDB
local snapshot = addon.Cache.Read()
assert(#snapshot == 26 and snapshot[1].minPrice == 9 and snapshot[1].itemKey.itemSuffix == -1)
faction = "Alliance"
assert(not addon.Cache.Read())
faction = "Horde"
now = now + 1200
assert(addon.Cache.Read())
now = now + 1
assert(not addon.Cache.Read())
now = now - 1
assert(loadfile(root .. "/Cache.lua"))("Disenchantry_Auctionator", addon)
assert(DisenchantryAuctionatorDB == saved and #addon.Cache.Read() == 26)

unpack = unpack or table.unpack
local requests, liveRows = {}, {summary(60, 15)}
local function record(name)
    return function(key) requests[#requests+1] = {name, key} end
end
C_AuctionHouse = {SendBrowseQuery=record("browse"), GetBrowseResults=function() return liveRows end,
    HasFullBrowseResults=function() return true end, RequestMoreBrowseResults=record("more"),
    SendSearchQuery=record("search"), GetNumItemSearchResults=function() return 0 end,
    GetItemSearchResultInfo=function() end, HasFullItemSearchResults=function() return true end,
    RequestMoreItemSearchResults=record("more items")}
local function noop() end
local ns = {Cache=addon.Cache, App={db={}, Print=noop, GetItemInfoSafe=function()
    return "Gear", nil, 2, 20, nil, nil, nil, 1, nil, nil, nil, 2
end}, Prices={ClearCache=noop}, DisenchantResults={IsExcluded=function() return false end,
    ExpectedValue=function() return 200 end}}
assert(loadfile(root .. "/Core/AuctionScan.lua"))("Disenchantry", ns)
local scan = ns.AuctionScan
scan.OnEvent("AUCTION_HOUSE_SHOW")
scan.Start()
assert(scan.state == "filtering")
scan.Tick()
for i=1,26 do
    scan.Tick()
    local request = requests[i]
    assert(request[1] == "search")
    if i == 1 then assert(request[2].itemSuffix == -1)
    else assert(request[2].itemID == 27-i) end
    scan.OnEvent("ITEM_SEARCH_RESULTS_UPDATED", request[2])
    assert(#scan.rows == 0)
end
scan.Tick()
scan.Tick()
assert(requests[27][1] == "browse")
scan.OnEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
assert(addon.Cache.Read()[1].itemKey.itemID == 60)
scan.Stop()
now = now + 1201
scan.Start()
scan.Tick()
assert(requests[#requests][1] == "browse")
print("Passed snapshot persistence, expiry, variants, market isolation, ranking, live search and fallback.")
