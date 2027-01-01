local Library = ...
local Services = Library.Services
local Helpers = Library.Helpers

local Shared = {}

local CoreGui = (gethui and gethui()) or Services.CoreGui
local New, Rgb = Helpers.New, Helpers.Rgb
local Corner, Stroke = Helpers.Corner, Helpers.Stroke
local White = Color3.new(1, 1, 1)
local Dummy
Dummy = setmetatable({}, { __index = function() return function() return Dummy end end })

function Shared:LookupEnum(EnumType: any, Name: string)
    local Passed, Item = pcall(function() return EnumType[Name] end)
    return Passed and Item or nil
end

function Shared:ToInput(Value: any)
    if typeof(Value) == "EnumItem" then return Value end
    if type(Value) ~= "string" then return nil end
    return Shared:LookupEnum(Enum.KeyCode, Value) or Shared:LookupEnum(Enum.UserInputType, Value)
end

function Shared:CheckCondition(Cond: any)
    if Cond == nil then return true end
    if type(Cond) == "function" then
        local Passed, Result = pcall(Cond)
        return Passed and Result
    end
    if type(Cond) == "table" and type(Cond.fn) == "function" then
        local Passed, Result = pcall(Cond.fn)
        return Passed and Result
    end
    return not not Cond
end

local IconMapping = {
    ["cat-quantum"] = "rbxassetid://101774616593808",
    ["home-quantum"] = "rbxassetid://101774616593808",
    ["swords-quantum"] = "rbxassetid://101774616593808",
    ["rabbit-quantum"] = "rbxassetid://101774616593808",
    ["ship-quantum"] = "rbxassetid://101774616593808",
    ["visual-quantum"] = "rbxassetid://101774616593808",
    ["info-quantum"] = "rbxassetid://101774616593808",
    ["misc-quantum"] = "rbxassetid://101774616593808",
    ["cart-quantum"] = "rbxassetid://101774616593808",
    ["cherry-quantum"] = "rbxassetid://101774616593808",
    ["map-quantum"] = "rbxassetid://101774616593808",
    ["raid-quantum"] = "rbxassetid://101774616593808",
    ["user-quantum"] = "rbxassetid://101774616593808",
    ["settings-quantum"] = "rbxassetid://101774616593808",
    ["bio-quantum"] = "rbxassetid://101774616593808",
    ["craft-quantum"] = "rbxassetid://101774616593808",
}

local RemoteIconMapping, PendingSectionIcons = {}, {}
local IconJsonUrl = "https://raw.githubusercontent.com/lamdieudehub/LamDieuDemain/refs/heads/main/st-icons.json"
local RemoteIconsLoaded, RemoteIconsLoading = false, false
local RequestUtils = {}

function RequestUtils:AddUnique(Requesters: any, Seen: any, Requester: any)
    if type(Requester) == "function" and not Seen[Requester] then
        Seen[Requester] = true
        Requesters[#Requesters + 1] = Requester
    end
end

local function FetchIconJson()
    local Environment
    pcall(function() Environment = getgenv and getgenv() or nil end)
    local Requesters, Seen = {}, {}
    RequestUtils:AddUnique(Requesters, Seen, syn and syn.request)
    RequestUtils:AddUnique(Requesters, Seen, http_request)
    RequestUtils:AddUnique(Requesters, Seen, type(http) == "table" and http.request)
    RequestUtils:AddUnique(Requesters, Seen, request)
    RequestUtils:AddUnique(Requesters, Seen, httprequest)
    RequestUtils:AddUnique(Requesters, Seen, Environment and Environment.request)
    RequestUtils:AddUnique(Requesters, Seen, Environment and Environment.http_request)
    RequestUtils:AddUnique(Requesters, Seen, Environment and Environment.httprequest)
    for _, v in ipairs(Requesters) do
        local Passed, Response = pcall(v, {
            Url = IconJsonUrl, Method = "GET", Headers = { ["Accept"] = "application/json" },
        })
        if Passed then
            if type(Response) == "string" and Response ~= "" then return Response end
            if type(Response) == "table" then
                local Status = tonumber(Response.StatusCode or Response.Status or Response.status_code)
                local Body = Response.Body or Response.body
                if (not Status or (Status >= 200 and Status < 300)) and type(Body) == "string" and Body ~= "" then
                    return Body
                end
            end
        end
    end
    local Fetchers = {
        function() return game:HttpGet(IconJsonUrl) end,
        function() return Services.HttpService:GetAsync(IconJsonUrl) end,
        function()
            local Response = Services.HttpService:RequestAsync({
                Url = IconJsonUrl, Method = "GET", Headers = { ["Accept"] = "application/json" },
            })
            return type(Response) == "table" and Response.Success and Response.Body or nil
        end,
    }
    for _, v in ipairs(Fetchers) do
        local Passed, Body = pcall(v)
        if Passed and type(Body) == "string" and Body ~= "" then return Body end
    end
    return nil
end

function Shared:LoadRemoteIcons()
    if RemoteIconsLoaded or RemoteIconsLoading then return end
    RemoteIconsLoading = true
    task.spawn(function()
        local Body = FetchIconJson()
        local Passed, Decoded = pcall(function() return Services.HttpService:JSONDecode(Body or "") end)
        local Icons = Passed and type(Decoded) == "table" and (Decoded.icons or Decoded) or nil
        local Loaded = false
        if type(Icons) == "table" then
            for k, v in pairs(Icons) do
                local Key = type(k) == "string" and string.lower(k) or nil
                local Id = type(v) == "number" and ("rbxassetid://" .. tostring(v)) or v
                if Key and type(Id) == "string" and Id:match("^rbxassetid://%d+$") then
                    RemoteIconMapping[Key] = Id
                    Loaded = true
                end
            end
        end
        if Loaded then
            RemoteIconsLoaded = true
            for _, v in ipairs(PendingSectionIcons) do
                local Image = v.Image
                local Remote = RemoteIconMapping[v.Name]
                if Remote and Image and Image.Parent then Image.Image = Remote end
            end
            table.clear(PendingSectionIcons)
        end
        RemoteIconsLoading = false
    end)
end

Shared.Rgb = Rgb
Shared.CoreGui = CoreGui
Shared.Dummy = Dummy
Shared.IconMapping = IconMapping
Shared.PendingSectionIcons = PendingSectionIcons
Shared.RemoteIconMapping = RemoteIconMapping
Shared.RequestUtils = RequestUtils
Shared.White = White
Shared.Corner = Corner
Shared.New = New
Shared.Stroke = Stroke

return Shared
