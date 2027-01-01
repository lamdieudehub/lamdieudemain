local Library = ...
local Services = Library.Services

local Ayaha = {}
local Family = "Ayaha"
local Url = "https://raw.githubusercontent.com/lamdieudehub/LamDieuDemain/refs/heads/main/st-Ayaha.ttf"
local Letters = "^[A-Za-z ]+$"
local Cache = {}

local function Environment()
    return getgenv and getgenv() or nil
end

local function AssetCallback()
    local Globals = Environment()
    return getcustomasset or (Globals and Globals.getcustomasset) or getsynasset or (Globals and Globals.getsynasset)
end

local function EnsureFolder(Path: string): boolean
    if type(isfolder) ~= "function" or type(makefolder) ~= "function" then return false end
    local Current = ""
    for k in string.gmatch(Path, "[^/\\]+") do
        Current = Current == "" and k or (Current .. "/" .. k)
        if not isfolder(Current) then
            local Passed = pcall(makefolder, Current)
            if not Passed and not isfolder(Current) then return false end
        end
    end
    return Current ~= ""
end

local function ValidFont(Data: any): boolean
    if type(Data) ~= "string" or #Data < 1000 then return false end
    local Signature = Data:sub(1, 4)
    return Signature == "\0\1\0\0" or Signature == "OTTO" or Signature == "true"
end

local function FetchFont()
    local Passed, Data = pcall(function() return game:HttpGet(Url) end)
    if not Passed or not ValidFont(Data) then
        local Globals = getgenv and getgenv() or nil
        local RequestCallback = (syn and syn.request) or http_request or (http and http.request) or request or httprequest
            or (Globals and Globals.request) or (Globals and Globals.http_request) or (Globals and Globals.httprequest)
        if type(RequestCallback) == "function" then
            local RequestOk, Response = pcall(RequestCallback, { Url = Url, Method = "GET" })
            if RequestOk and type(Response) == "table" and (not Response.StatusCode or Response.StatusCode == 200) then
                Data = Response.Body
            else
                Data = nil
            end
        else
            Data = nil
        end
    end
    return ValidFont(Data) and Data or nil
end

function Ayaha.Fits(Text: any): boolean
    return type(Text) == "string" and Text:match(Letters) ~= nil
end

function Ayaha.Data()
    return FetchFont()
end

function Ayaha.Face(Folder: any)
    Folder = type(Folder) == "string" and Folder ~= "" and Folder or "Sở Tân Điếu"
    local Resolve = AssetCallback()
    if type(writefile) ~= "function" or type(Resolve) ~= "function" or type(Font) == "nil" then return nil end
    local Direction = Folder .. "/Assets"
    local FontData = Direction .. "/Ayaha.ttf"
    local Json = Direction .. "/Ayaha.json"
    local Kept = Cache[Folder]
    if Kept and (type(isfile) ~= "function" or isfile(FontData)) then return Kept end
    local Passed, Face = pcall(function()
        if not EnsureFolder(Direction) then return nil end
        local Current = false
        if type(isfile) == "function" and type(readfile) == "function" and isfile(FontData) then
            local Read, Content = pcall(readfile, FontData)
            Current = Read and ValidFont(Content)
        end
        if not Current then
            local Data = FetchFont()
            if not Data then return nil end
            writefile(FontData, Data)
        end
        local Asset = Resolve(FontData)
        writefile(Json, Services.HttpService:JSONEncode({
            name = Family,
            faces = { { name = "Regular", weight = 400, style = "normal", assetId = Asset } },
        }))
        return Font.new(Resolve(Json))
    end)
    if Passed and Face then
        Cache[Folder] = Face
        return Face
    end
    return nil
end

return Ayaha
