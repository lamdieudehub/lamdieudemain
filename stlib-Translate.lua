local Library = ...
local Services = Library.Services
local Theme = Library.Theme
local Helpers = Library.Helpers
local RequestUtils = Library.Shared.RequestUtils

local Translate = {}

local Themes = Theme.Themes
local ActiveTheme = Themes.Purple
local LivePalette = setmetatable({}, { __index = function(_, Key) return ActiveTheme[Key] end })

function Translate:CurrentTheme() return ActiveTheme end

function Translate:SetActiveTheme(Name: string)
    if Themes[Name] then ActiveTheme = Themes[Name] end
end

local TranslationData = {
    Languages = {
        ["English"] = "en", ["Filipino"] = "fil", ["Indonesian"] = "id", ["Spanish"] = "es",
        ["French"] = "fr", ["German"] = "de", ["Japanese"] = "ja", ["Korean"] = "ko",
        ["Vietnamese"] = "vi", ["Thai"] = "th", ["Russian"] = "ru", ["Portuguese"] = "pt",
        ["Turkish"] = "tr", ["Hindi"] = "hi", ["Chinese Simplified"] = "zh-cn",
        ["Chinese Traditional"] = "zh-tw", ["Arabic"] = "ar", ["Italian"] = "it",
        ["Polish"] = "pl", ["Dutch"] = "nl", ["Ukrainian"] = "uk", ["Malay"] = "ms",
        ["Bengali"] = "bn", ["Urdu"] = "ur", ["Persian"] = "fa", ["Romanian"] = "ro",
        ["Czech"] = "cs", ["Greek"] = "el", ["Swedish"] = "sv", ["Hungarian"] = "hu",
        ["Danish"] = "da", ["Finnish"] = "fi", ["Norwegian"] = "no", ["Hebrew"] = "he",
        ["Slovak"] = "sk", ["Bulgarian"] = "bg", ["Croatian"] = "hr", ["Serbian"] = "sr",
        ["Lithuanian"] = "lt", ["Latvian"] = "lv", ["Slovenian"] = "sl",
    },
    RegisteredElements = setmetatable({}, { __mode = "k" }),
    ObservedElements = setmetatable({}, { __mode = "k" }),
    Cache = {},
    Current = "en",
    Waiting = {},
    Queued = {},
    Working = false,
}

local TranslateUrl = "https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=%s&dt=t&q=%s"
local BatchLines, BatchChars = 12, 900
local Coalesce, BatchGap = 0.05, 0.01
local RetryFirst, RetryLongest, RetryLimit = 2, 30, 6

local function Templatize(Text: string)
    local Values, Parts, Point = {}, {}, 1
    while Point <= #Text do
        local First, Last = Text:find("%d+", Point)
        if not First then
            Parts[#Parts + 1] = Text:sub(Point)
            break
        end
        while Text:sub(Last + 1, Last + 1):match("[,%.]") and Text:sub(Last + 2, Last + 2):match("%d") do
            local _, Longer = Text:find("%d+", Last + 2)
            Last = Longer
        end
        Parts[#Parts + 1] = Text:sub(Point, First - 1)
        Values[#Values + 1] = Text:sub(First, Last)
        Parts[#Parts + 1] = "QONXNUM" .. (#Values - 1) .. "XQ"
        Point = Last + 1
    end
    return table.concat(Parts), Values
end

local function PlaceholderCount(Text: string)
    local Count = 0
    for _ in Text:gmatch("QONXNUM%d+XQ") do Count +=  1 end
    return Count
end

local function Fill(Template: string, Values: any)
    local Used = 0
    local Filled = Template:gsub("QONXNUM(%d+)XQ", function(Index)
        local Value = Values[tonumber(Index) + 1]
        if Value then Used +=  1 end
        return Value
    end)
    if Used ~= #Values then return nil end
    return Filled
end

local function CacheKey(Lang: string, Template: string): string
    return Lang .. ":" .. Template
end

local function Store(Lang: string, Template: string, Translated: any): boolean
    local Good = type(Translated) == "string" and Translated ~= "" and PlaceholderCount(Translated) == PlaceholderCount(Template)
    if Good then
        TranslationData.Cache[CacheKey(Lang, Template)] = Translated
        return true
    end
    TranslationData.Cache[CacheKey(Lang, Template)] = nil
    return false
end

local Pump

local function Enqueue(Template: string?)
    local Data = TranslationData
    if Data.Queued[Template] then return end
    if not Template:find("%a%a") or Template:match("^%s*QONXNUM%d+XQ%s*[mM][sS]%s*$") then
        Data.Cache[CacheKey(Data.Current, Template)] = false
        return
    end
    Data.Queued[Template] = true
    Data.Waiting[#Data.Waiting + 1] = Template
    Pump()
end

local function Sync(Object: Instance, Entry: any)
    local Data = TranslationData
    local Now = Object.Text
    if Now ~= Entry.shown and Now ~= Entry.original then
        if Now == "" or Now:find("<%a[^>]*>") then
            Entry.original, Entry.shown, Entry.template = Now, Now, nil
            return
        end
        Entry.original, Entry.template = Now, nil
    end
    local Goal = Entry.original
    if Goal == "" or Goal:find("<%a[^>]*>") then Entry.shown = Goal; return end
    if Data.Current ~= "en" then
        if not Entry.template then Entry.template, Entry.values = Templatize(Goal) end
        local Hit = Data.Cache[CacheKey(Data.Current, Entry.template)]
        if Hit then
            Goal = Fill(Hit, Entry.values) or Entry.original
        elseif Hit == nil then
            Enqueue(Entry.template)
        end
    end
    Entry.shown = Goal
    if Goal ~= Now then
        Entry.writing = true
        pcall(function() Object.Text = Goal end)
        Entry.writing = false
    end
end

local function RegisterTranslatable(Object: Instance?, Text: any)
    if not Object then return end
    if type(Text) ~= "string" or Text == "" or Text:find("<%a[^>]*>") then
        TranslationData.RegisteredElements[Object] = nil
        return
    end
    local Entry = { original = Text, shown = Text }
    TranslationData.RegisteredElements[Object] = Entry
    if not TranslationData.ObservedElements[Object] then
        TranslationData.ObservedElements[Object] = true
        Object:GetPropertyChangedSignal("Text"):Connect(function()
            local Current = TranslationData.RegisteredElements[Object]
            if Current and not Current.writing then Sync(Object, Current) end
        end)
    end
    if TranslationData.Current ~= "en" then Sync(Object, Entry) end
end

local function Tlabel(Text: string, Options: { [string]: any })
    local Label = Helpers.Label(Text, Options)
    RegisterTranslatable(Label, Text)
    return Label
end

local function TranslatedText(Label: TextLabel, Text: string)
    local Entry = TranslationData.RegisteredElements[Label]
    if Entry and Entry.original == Text then return end
    if Entry then Entry.writing = true end
    Label.Text = Text
    if Entry then Entry.writing = false end
    RegisterTranslatable(Label, Text)
end

local function SplitLines(Text: string)
    local Lines = {}
    for k in (Text .. "\n"):gmatch("(.-)\n") do Lines[#Lines + 1] = k end
    return Lines
end

local function DecodeTranslation(Body: any)
    if type(Body) ~= "string" or Body == "" then return nil end
    local Passed, Decoded = pcall(function() return Services.HttpService:JSONDecode(Body) end)
    if not Passed or type(Decoded) ~= "table" or type(Decoded[1]) ~= "table" then return nil end
    local Pieces = {}
    for _, v in ipairs(Decoded[1]) do
        if type(v) == "table" and type(v[1]) == "string" then Pieces[#Pieces + 1] = v[1] end
    end
    local Joined = table.concat(Pieces)
    return Joined ~= "" and Joined or nil
end

local function Request(Lang: string, Lines: { string })
    local Environment = getgenv and getgenv() or nil
    local Requesters, Seen = {}, {}
    local RealHttp = (syn and syn.request) or http_request
        or (type(http) == "table" and http.request) or request or httprequest
    RequestUtils:AddUnique(Requesters, Seen, RealHttp)
    RequestUtils:AddUnique(Requesters, Seen, Environment and Environment.request)
    RequestUtils:AddUnique(Requesters, Seen, Environment and Environment.http_request)
    RequestUtils:AddUnique(Requesters, Seen, Environment and Environment.httprequest)
    local function ReadUrl(Url: string)
        local Fetchers = {}
        for _, v in ipairs(Requesters) do
            local Send, RequestUrl = v, Url
            Fetchers[#Fetchers + 1] = function()
                local Response = Send({ Url = RequestUrl, Method = "GET", Headers = { ["Accept"] = "application/json" } })
                if type(Response) == "string" then return Response end
                if type(Response) ~= "table" then return nil end
                local Status = tonumber(Response.StatusCode or Response.Status or Response.status_code)
                if Status and (Status < 200 or Status >= 300) then return nil end
                return Response.Body or Response.body
            end
        end
        Fetchers[#Fetchers + 1] = function() return game:HttpGet(Url) end
        Fetchers[#Fetchers + 1] = function() return Services.HttpService:GetAsync(Url) end
        Fetchers[#Fetchers + 1] = function()
            local Response = Services.HttpService:RequestAsync({ Url = Url, Method = "GET", Headers = { ["Accept"] = "application/json" } })
            if type(Response) == "table" and Response.Success then return Response.Body end
            return nil
        end
        for _, v in ipairs(Fetchers) do
            local Passed, Body = pcall(v)
            if Passed and type(Body) == "string" and Body ~= "" then return Body end
        end
        return nil
    end
    local Query = Services.HttpService:UrlEncode(table.concat(Lines, "\n"))
    local Urls = {
        string.format(TranslateUrl, Lang, Query),
        string.format("https://translate.google.com/translate_a/single?client=gtx&sl=auto&tl=%s&dt=t&q=%s", Lang, Query),
    }
    for _, v in ipairs(Urls) do
        local Translated = DecodeTranslation(ReadUrl(v))
        if Translated then return Translated end
    end
    local MemoryLang = ({ fil = "tl", ["zh-cn"] = "zh-CN", ["zh-tw"] = "zh-TW" })[Lang] or Lang
    local LinesTranslated = {}
    for k, v in ipairs(Lines) do
        local MemoryUrl = "https://api.mymemory.translated.net/get?q=" .. Services.HttpService:UrlEncode(v)
            .. "&langpair=en%7C" .. Services.HttpService:UrlEncode(MemoryLang)
        local Body = ReadUrl(MemoryUrl)
        local Passed, Decoded = pcall(function() return Services.HttpService:JSONDecode(Body or "") end)
        local Translated = Passed and Decoded and Decoded.responseData and Decoded.responseData.translatedText
        if type(Translated) ~= "string" or Translated == "" then return nil end
        Translated = Translated:gsub("&quot;", '"'):gsub("&#39;", "'"):gsub("&#x27;", "'")
            :gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&amp;", "&")
        LinesTranslated[k] = Translated
    end
    return #LinesTranslated > 0 and table.concat(LinesTranslated, "\n") or nil
end

local function TranslateItem(Lang: string, Lines: { string }?)
    local Joined = Request(Lang, Lines)
    if not Joined then
        if #Lines <= 1 then return false end
        local Middle = math.floor(#Lines / 2)
        local Left = TranslateItem(Lang, { table.unpack(Lines, 1, Middle) })
        local Right = TranslateItem(Lang, { table.unpack(Lines, Middle + 1) })
        return Left and Right
    end
    if #Lines == 1 then
        return Store(Lang, Lines[1], (Joined:gsub("\n$", "")))
    end
    local Result = SplitLines(Joined)
    if #Result > #Lines and Result[#Result] == "" then Result[#Result] = nil end
    if #Result == #Lines then
        local Valid = true
        for k, v in ipairs(Lines) do
            if not Store(Lang, v, Result[k]) then Valid = false end
        end
        if Valid then return true end
    end
    local Middle = math.floor(#Lines / 2)
    return TranslateItem(Lang, { table.unpack(Lines, 1, Middle) }) and TranslateItem(Lang, { table.unpack(Lines, Middle + 1) })
end

local function TakeBatch(Lang: string)
    local Data = TranslationData
    local Batch, Chars = {}, 0
    for _, v in ipairs(Data.Waiting) do
        if Data.Cache[CacheKey(Lang, v)] == nil then
            if #Batch > 0 and (v:find("\n", 1, true)
                or #Batch >= BatchLines or Chars + #v + 1 > BatchChars) then
                break
            end
            Batch[#Batch + 1] = v
            Chars = Chars + #v + 1
            if v:find("\n", 1, true) then break end
        end
    end
    return Batch
end

local function Prune(Lang: string)
    local Data = TranslationData
    local Keep = {}
    Data.Queued = {}
    for _, v in ipairs(Data.Waiting) do
        if Data.Cache[CacheKey(Lang, v)] == nil then
            Keep[#Keep + 1] = v
            Data.Queued[v] = true
        end
    end
    Data.Waiting = Keep
end

local function Refresh()
    for k, v in pairs(TranslationData.RegisteredElements) do Sync(k, v) end
end

Pump = function()
    local Data = TranslationData
    if Data.Working or Data.Current == "en" or #Data.Waiting == 0 then return end
    Data.Working = true
    task.delay(Coalesce, function()
        local Failures, Pause, GaveUp = 0, RetryFirst, false
        while Data.Current ~= "en" and #Data.Waiting > 0 do
            local Lang = Data.Current
            local Batch = TakeBatch(Lang)
            if #Batch == 0 then
                Prune(Lang)
                break
            end
            if TranslateItem(Lang, Batch) then
                Failures, Pause = 0, RetryFirst
                if Data.Current == Lang then Prune(Lang) end
                Refresh()
                task.wait(BatchGap)
            else
                Failures +=  1
                if Failures >= RetryLimit then
                    GaveUp = true
                    break
                end
                task.wait(Pause)
                Pause = math.min(Pause * 2, RetryLongest)
            end
        end
        Data.Working = false
        if GaveUp then
            local RetryLanguage = Data.Current
            if Data.Notify then Data.Notify("Translation requests failed. Check that your executor allows HTTP requests, then the library will retry automatically.") end
            task.delay(RetryLongest, function()
                if Data.Current ~= RetryLanguage or Data.Working or #Data.Waiting == 0 then return end
                Data.Waiting, Data.Queued = {}, {}
                Refresh()
                Pump()
            end)
        else
            if Data.Current ~= "en" and #Data.Waiting == 0 and Data.Notify then
                Data.Notify("Interface translation applied.")
            end
            Pump()
        end
    end)
end

local function OnScreen(Object: Instance): boolean
    local Node = Object
    while Node and Node:IsA("GuiObject") do
        if not Node.Visible then return false end
        Node = Node.Parent
    end
    return Node ~= nil
end

function Translate:ApplyTranslation(LangCode: string)
    local Data = TranslationData
    Data.Current = LangCode
    Data.Waiting, Data.Queued = {}, {}
    local Shown, Hidden = {}, {}
    for k, v in pairs(Data.RegisteredElements) do
        local List = OnScreen(k) and Shown or Hidden
        List[#List + 1] = { k, v }
    end
    for _, v in ipairs({ Shown, Hidden }) do
        for _, n in ipairs(v) do Sync(n[1], n[2]) end
    end
end

Translate.LivePalette = LivePalette
Translate.RegisterTranslatable = RegisterTranslatable
Translate.Themes = Themes
Translate.TranslatedText = TranslatedText
Translate.TranslationData = TranslationData
Translate.Tlabel = Tlabel

return Translate
