local addonName, ns = ...
local Market = {}
ns.Prices = Market
local quotes = {}
local function positive(value)
    if issecretvalue and issecretvalue(value) then return end
    if type(value) == "number" and value > 0 and value < math.huge then return value end
end
local function auction()
    return Auctionator and Auctionator.API and Auctionator.API.v1
end
function Market.GetAuctionatorSource()
    local db = ns.App and ns.App.db
    return db and db.auctionatorSource == "average" and "average" or "last"
end
function Market.GetAuctionatorAverageDays()
    local config = Auctionator and Auctionator.Config
    if config and type(config.Get) == "function" and config.Options and config.Options.AUCTION_MEAN_DAYS_LIMIT then
        local ok, days = pcall(config.Get, config.Options.AUCTION_MEAN_DAYS_LIMIT)
        if ok and type(days) == "number" and days >= 1 and days < math.huge then return math.floor(days) end
    end
    return 21
end
function Market.GetAuctionatorValue(id)
    local source = Market.GetAuctionatorSource()
    local days = source == "average" and Market.GetAuctionatorAverageDays()
    local now = GetTime()
    local quote = quotes[id]
    if quote and quote.expires > now and quote.source == source and quote.days == days then
        return quote.value
    end
    local ok, value
    if days then
        local db = Auctionator.Database
        if db and db.GetMeanPrice then ok, value = pcall(db.GetMeanPrice, db, tostring(id), days) end
    else
        local api = auction()
        if api and api.GetAuctionPriceByItemID then
            ok, value = pcall(api.GetAuctionPriceByItemID, addonName, id)
        elseif api and api.GetAuctionPriceByItemLink then
            ok, value = pcall(api.GetAuctionPriceByItemLink, addonName, "item:" .. id)
        end
    end
    if ok and positive(value) then
        quotes[id] = {value=value, source=source, days=days, expires=now + 60}
        return value
    end
end

function Market.ClearCache() quotes = {} end

function Market.FormatMoney(copper)
    if not positive(copper) then return "" end
    copper = math.floor(copper)
    local values = {math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100}
    local textures, parts = {"Gold", "Silver", "Copper"}, {}
    for index, value in ipairs(values) do
        if value > 0 or index == 3 and #parts == 0 then
            parts[#parts + 1] = value .. "|TInterface\\MoneyFrame\\UI-" .. textures[index] .. "Icon:0|t"
        end
    end
    return table.concat(parts, " ")
end
