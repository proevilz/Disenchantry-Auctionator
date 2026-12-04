-- Usage: lua tests/standalone.lua [addon directory] [path/to/LibAHTab.lua]
local root = arg[1] or "Disenchantry_Auctionator"
local now, requests, summaries, listings, full = 0, {}, {}, {}, true
local frames = {}
local noop = function() end
unpack = unpack or table.unpack
GetTime = function() return now end
GetLocale = function() return "enUS" end
C_Timer = {After = function(_, callback) callback() end}

local methods = {}
function methods:SetScript(event, callback) self.scripts[event] = callback end
function methods:GetScript(event) return self.scripts[event] end
function methods:SetText(value) self.text = value end
function methods:Show()
    self.shown = true
    if self.scripts.OnShow then self.scripts.OnShow(self) end
end
function methods:Hide()
    if not self.shown then return end
    self.shown = false
    if self.scripts.OnHide then self.scripts.OnHide(self) end
end
function methods:IsShown() return self.shown end
function methods:IsObjectType(kind) return self.kind == kind end
function methods:GetHeight() return 550 end
function methods:GetFrameLevel() return 1 end
function methods:CreateFontString() return CreateFrame("FontString", nil, self) end
function methods:CreateTexture() return CreateFrame("Texture", nil, self) end
function CreateFrame(kind, name, parent)
    local frame = setmetatable({frameName=name, kind=kind, parent=parent, scripts={}, shown=true}, {
        __index = function(_, key)
            return methods[key] or (key:match("^[A-Z]") and noop or nil)
        end,
    })
    frames[#frames+1] = frame
    if name then _G[name] = frame end
    return frame
end
function hooksecurefunc(object, key, callback)
    local original = object[key]
    object[key] = function(...)
        original(...)
        callback(...)
    end
end
PanelTemplates_TabResize, PanelTemplates_SelectTab, PanelTemplates_DeselectTab = noop, noop, noop
AuctionHouseFrame = CreateFrame("Frame")
AuctionHouseFrame.Tabs = {CreateFrame("Button")}
AuctionHouseFrame.SetDisplayMode = noop
if arg[2] then
    local library = {}
    LibStub = setmetatable({NewLibrary=function() return library end}, {
        __call = function() return library end,
    })
    dofile(arg[2])
end
InCombatLockdown = function() return false end

local function record(name)
    return function(key) requests[#requests+1] = {name, key and key.itemID} end
end
C_AuctionHouse = {
    SendBrowseQuery=record("browse"), RequestMoreBrowseResults=record("more browse"),
    GetBrowseResults=function() return summaries end, HasFullBrowseResults=function() return full end,
    SendSearchQuery=record("search"), RequestMoreItemSearchResults=record("more search"),
    GetNumItemSearchResults=function() return #listings end,
    GetItemSearchResultInfo=function(_, index) return listings[index] end,
    HasFullItemSearchResults=function() return full end,
}
local ns = {}
GetBuildInfo = function() return "1.60.1","test" end
GetRealmName = function() return "Test" end
UnitFactionGroup = function() return "Horde" end
GetServerTime = GetTime
GetItemInfo = function(item)
    return tostring(item), nil, 2, 20, nil, nil, nil, 1, nil, 123, nil, 2
end
Auctionator = {API={v1={GetAuctionPriceByItemID=function(_, id) return 100 end}}}
function methods:GetName() return self.frameName end
function methods:NumLines() return 0 end
GameTooltip = {IsOwned=function() return false end}
DEFAULT_CHAT_FRAME = {AddMessage=noop}
local name = "Disenchantry_Auctionator"
for line in io.lines(root .. "/" .. name .. ".toc") do
    local file = line:match("^(.-%.lua)%s*$")
    if file then assert(loadfile(root .. "/" .. file:gsub("\\", "/")))(name,ns) end
end
for _,frame in ipairs(frames) do
    local handler=frame.scripts.OnEvent
    if handler then handler(frame,"ADDON_LOADED",name) end
end
assert(DisenchantryDB == nil and ns.App.db and ns.Prices.GetAuctionatorValue(10940)==100)
local Scan, events = ns.AuctionScan, frames[#frames]
local function event(name, ...)
    events:GetScript("OnEvent")(events, name, ...)
end
local function tick(expect, itemID)
    local count = #requests
    events:GetScript("OnUpdate")(events, 0.2)
    if expect then
        local request = requests[count+1]
        assert(#requests == count+1 and request[1] == expect and request[2] == itemID,
            "Expected request " .. expect .. " for " .. tostring(itemID))
    else
        assert(#requests == count, "Unexpected auction request")
    end
end
local function click(frame)
    frame:GetScript("OnClick")(frame)
end
local stockPanel
local function registerStockTab()
    stockPanel = CreateFrame("Frame")
    LibStub():CreateTab("Disenchantry", stockPanel, "Disenchantry", "Disenchantry")
end
if arg[3] then
    C_AddOns = {IsAddOnLoaded=function(name) return name == "Disenchantry" end}
    if arg[3] == "stock-first" then registerStockTab() end
end
local function showTab()
    if stockPanel then
        local lib = LibStub()
        assert(#lib.internalState.Tabs == 1)
        local tab = lib:GetButton("Disenchantry")
        assert(tab.frameRef ~= stockPanel and tab.text == "Disenchantry")
        click(tab)
        assert(tab.frameRef:IsShown() and not stockPanel:IsShown())
        return
    end
    click(DisenchantryAuctionatorScanTab or _G["LibAHFrame-1.0-DisenchantryAuctionator"])
end
local function button(label)
    for _, frame in ipairs(frames) do
        if frame.kind == "Button" and frame.text == label and frame:IsShown() then return frame end
    end
    error("Missing button: " .. label)
end
local function lot(id)
    return {auctionID=id, itemLink="item:" .. id, buyoutAmount=50}
end

local first, second = {itemID=101}, {itemID=102}
event("AUCTION_HOUSE_SHOW")
if arg[3] == "companion-first" then registerStockTab() end
showTab()
click(button("Scan"))
tick("browse")
summaries = {{itemKey=first}, {itemKey=second}}
event("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
tick("search", first.itemID)
listings = {lot(1)}
event("ITEM_SEARCH_RESULTS_UPDATED", first)
tick("search", second.itemID)
listings, full = {lot(2)}, false
event("ITEM_SEARCH_RESULTS_UPDATED", second)
assert(#Scan.rows == 2 and Scan.checked == 2 and Scan.index == 2)

AuctionHouseFrame:SetDisplayMode({"Browse"})
now = now + 60
event("ITEM_SEARCH_RESULTS_UPDATED", second)
tick()
showTab()
click(button("Resume"))
assert(#Scan.rows == 2 and Scan.checked == 2 and Scan.index == 2)
tick("search", second.itemID)
event("ITEM_SEARCH_RESULTS_UPDATED", second)
assert(#Scan.rows == 2 and Scan.checked == 2, "Replayed page duplicated an auction")
tick("more search", second.itemID)

event("AUCTION_HOUSE_CLOSED")
AuctionHouseFrame:SetDisplayMode({"Browse"})
tick()
event("AUCTION_HOUSE_SHOW")
showTab()
click(button("Resume"))
tick("search", second.itemID)
listings, full = {lot(2), lot(3)}, true
event("ITEM_SEARCH_RESULTS_UPDATED", second)
assert(#Scan.rows == 3 and Scan.checked == 3 and Scan.state == "monitoring")

-- An outside query may arrive before the tab is hidden.
C_AuctionHouse.SendBrowseQuery({})
assert(not Scan.running)
click(button("Resume"))
assert(#Scan.rows == 3 and Scan.state == "monitoring")
now = now + Scan.interval
tick()
tick("browse")
summaries, full = {{itemKey=first}}, false
event("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
AuctionHouseFrame:SetDisplayMode({"Browse"})
showTab()
click(button("Resume"))
assert(#Scan.rows == 3 and Scan.round == 2)
tick("browse")

-- A forecast change invalidates the candidate list, leaving a fresh scan available.
AuctionHouseFrame:SetDisplayMode({"Browse"})
showTab()
ns.App.ForecastPreferencesChanged()
assert(#Scan.rows == 3 and not Scan.running)
click(button("Scan"))
assert(#Scan.rows == 0 and Scan.round == 1)
tick("browse")

-- Close after hiding the tab and choose to restart on return.
AuctionHouseFrame:SetDisplayMode({"Browse"})
event("AUCTION_HOUSE_CLOSED")
event("AUCTION_HOUSE_SHOW")
showTab()
click(button("Restart"))
tick("browse")

-- Explicit Stop still ends the scan and Scan starts from scratch.
click(button("Stop"))
click(button("Scan"))
assert(#Scan.rows == 0 and Scan.round == 1)
tick("browse")
-- A cached candidate has no auctionID and cannot initiate a transaction.
local buy, bids = ns.AuctionPurchase, 0
C_AuctionHouse.PlaceBid = function(id, amount)
    assert(id == 1 and amount == 50)
    bids = bids + 1
end
buy.Prepare({itemKey=first})
assert(not buy.active and bids == 0)
local row = {auctionID=1, itemKey=first, buyout=50, quantity=1, link="item:1"}
buy.Prepare(row)
buy.Tick()
listings, full = {lot(1)}, true
buy.OnEvent("ITEM_SEARCH_RESULTS_UPDATED", first)
assert(buy.state == "ready" and bids == 0)
listings[1].buyoutAmount = 75
buy.Confirm()
assert(buy.state == "stale" and bids == 0)
listings[1].buyoutAmount = 50
buy.Prepare(row)
buy.Tick()
buy.OnEvent("ITEM_SEARCH_RESULTS_UPDATED", first)
assert(buy.state == "ready" and bids == 0)
C_Timer.After = function() end
buy.Confirm()
assert(bids == 1)
print("Standalone tab, pricing, live results and scan resume checks passed")
