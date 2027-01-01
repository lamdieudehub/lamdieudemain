local Library = ...
local Services = Library.Services

local SaveSystem = {}
SaveSystem.__index = SaveSystem

local function JsonEncode(Table: any) return Services.HttpService:JSONEncode(Table) end

local function JsonDecode(Text: any) return Services.HttpService:JSONDecode(Text) end

local function CopyValue(Value: any, Seen: any)
    if type(Value) ~= "table" then return Value end
    Seen = Seen or {}
    if Seen[Value] then return Seen[Value] end
    local Copy = {}
    Seen[Value] = Copy
    for k, v in pairs(Value) do Copy[k] = CopyValue(v, Seen) end
    return Copy
end

function SaveSystem.new(FolderName: string?, LocalPlayer: any)
    local self = setmetatable({}, SaveSystem)
    self.FolderName = FolderName or "Sở Tân Điếu"
    self.Settings = {}
    self.Keys = {}
    self.Controls = {}
    self.ActiveProfile = "[Auto]"
    self.LocalPlayer = LocalPlayer
    self._fileName = nil
    return self
end

function SaveSystem:RegisterKey(Key: any)
    if Key then self.Keys[Key] = true end
end

function SaveSystem:RegisterControl(Key: any, Control: any)
    if not Key then return end
    self.Keys[Key] = true
    self.Controls[Key] = Control
end

function SaveSystem:GetPlayerName()
    local LocalPlayer = self.LocalPlayer or Services.Players.LocalPlayer
    local Name = LocalPlayer and LocalPlayer.Name
    if not Name or Name == "" then
        Name = "User_" .. tostring(LocalPlayer and LocalPlayer.UserId or "0")
    end
    return Name:gsub("[^%w]", "")
end

function SaveSystem:GetGameId(): string
    local Gid = 0
    pcall(function() Gid = game.GameId end)
    if not Gid or Gid == 0 then
        pcall(function() Gid = game.PlaceId end)
    end
    return tostring(Gid or 0)
end

function SaveSystem:GetFileName(CustomName: any)
    local PlayerName = self:GetPlayerName()
    local GameId = self:GetGameId()
    if CustomName and type(CustomName) == "string" and CustomName ~= "" then
        local Base = CustomName:gsub("[^%w%s]", ""):gsub("%s+", "_")
        return PlayerName .. "-" .. Base .. "-" .. GameId .. ".json"
    end
    if not self._fileName then
        local GameName
        local Passed, Name = pcall(function() return game.Name end)
        if Passed and type(Name) == "string" and Name ~= "" then GameName = Name end
        GameName = (GameName and GameName:gsub("[^%w%s]", ""):gsub("%s+", "_"))
        if not GameName or GameName == "" then GameName = GameId end
        self._fileName = PlayerName .. "-" .. GameName .. "-" .. GameId .. ".json"
    end
    return self._fileName
end

local WriteDelay = 0.35

local function EnsureFolder(Name: any): boolean
    if type(isfolder) ~= "function" or type(Name) ~= "string" or Name == "" then return false end
    local Path = ""
    for k in string.gmatch(Name, "[^/\\]+") do
        Path = Path == "" and k or (Path .. "/" .. k)
        if not isfolder(Path) then
            if type(makefolder) ~= "function" then return false end
            local Passed = pcall(makefolder, Path)
            if not Passed and not isfolder(Path) then return false end
        end
    end
    return Path ~= ""
end

function SaveSystem:ResolveWriter()
    local Environment = (type(getgenv) == "function" and getgenv()) or nil
    if type(writefile) == "function" then return writefile end
    if Environment and type(Environment.writefile) == "function" then return Environment.writefile end
    if type(WriteFile) == "function" then return WriteFile end
    return nil
end

function SaveSystem:Flush(): boolean
    if not self._dirty then return true end
    self:SyncAuto()
    local Writer = self:ResolveWriter()
    if not Writer then
        self.LastError = "executor exposes no writefile"
        warn("[Save Manager] " .. self.LastError .. " - settings cannot be stored at all")
        return false
    end
    local Encoded
    local EncOk, EncodeErr = pcall(function() Encoded = JsonEncode(self.Settings) end)
    if not EncOk or type(Encoded) ~= "string" then
        self.LastError = "encode failed: " .. tostring(EncodeErr or Encoded)
        self._dirty = true
        warn("[Save Manager] " .. self.LastError)
        return false
    end
    local Name = self:GetFileName()
    local Target = self.FolderName .. "/" .. Name
    if not EnsureFolder(self.FolderName) then Target = Name end
    self._dirty = false
    local Passed, Reason = pcall(Writer, Target, Encoded)
    if not Passed and Target ~= Name then
        local Worked, Err2 = pcall(Writer, Name, Encoded)
        if Worked then Passed, Reason, Target = true, nil, Name end
        Reason = Err2 or Reason
    end
    if not Passed then
        self._dirty = true
        self.LastError = "write failed: " .. tostring(Reason)
        warn("[Save Manager] " .. self.LastError .. " (path " .. tostring(Target) .. ")")
        return false
    end
    self.Path = Target
    self.LastError = nil
    self.LastWriteSize = #Encoded
    return true
end

function SaveSystem:ReadBack()
    local Reader = (type(readfile) == "function" and readfile) or nil
    if not Reader then return nil end
    for _, v in ipairs({ self.Path or "", self.FolderName .. "/" .. self:GetFileName(), self:GetFileName() }) do
        if v ~= "" then
            local Passed, Content = pcall(Reader, v)
            if Passed and type(Content) == "string" and #Content > 0 then return Content, v end
        end
    end
    return nil
end

function SaveSystem:DebugInfo()
    local Content, Path = self:ReadBack()
    if not Content and self.AdoptedFile then
        local Passed, Raw = pcall(readfile, self.AdoptedFile)
        if Passed and type(Raw) == "string" then Content, Path = Raw, self.AdoptedFile end
    end
    return {
        Folder = self.FolderName,
        File = self:GetFileName(),
        Path = Path or self.Path or "not written yet",
        Exists = Content ~= nil,
        Bytes = Content and #Content or 0,
        UIScale = self.Settings and self.Settings._opt_UIScale,
        Dirty = self._dirty and true or false,
        LastError = self.LastError,
        Writer = self:ResolveWriter() ~= nil,
    }
end

function SaveSystem:Save(Key: any, Value: any)
    if Key ~= nil then self.Settings[Key] = Value end
    self._dirty = true
    if self._queued then return end
    self._queued = true
    task.delay(WriteDelay, function()
        self._queued = false
        self:Flush()
    end)
end

function SaveSystem:Remove(Key: any)
    if Key == nil then return end
    self.Settings[Key] = nil
    self._dirty = true
    self:Save()
    self:Flush()
end

function SaveSystem:ListFiles()
    if type(listfiles) ~= "function" or type(isfolder) ~= "function" or not isfolder(self.FolderName) then return {} end
    local Passed, Files = pcall(listfiles, self.FolderName)
    if not Passed or type(Files) ~= "table" then return {} end
    return Files
end

function SaveSystem:AdoptAnyFile()
    local PlayerName = self:GetPlayerName()
    local Best, BestPath, BestTime = nil, nil, -1
    for _, v in ipairs(self:ListFiles()) do
        local Name = tostring(v):match("[^/\\]+$") or ""
        if Name:sub(-5) == ".json" and Name:sub(1, #PlayerName + 1) == PlayerName .. "-" then
            local ReadOk, Raw = pcall(readfile, v)
            if ReadOk and type(Raw) == "string" and #Raw > 2 then
                local Decoded
                pcall(function() Decoded = JsonDecode(Raw) end)
                if type(Decoded) == "table" then
                    local Scale = tonumber(Decoded._opt_UIScale)
                    local Score = (Scale and 100 or 0) + math.min(#Raw / 1000, 50)
                    if Score > BestTime then
                        Best, BestPath, BestTime = Decoded, v, Score
                    end
                end
            end
        end
    end
    return Best, BestPath
end

function SaveSystem:Load()
    self._queued = false
    self._dirty = false
    self.AutoPending = false
    EnsureFolder(self.FolderName)
    local Primary = self.FolderName .. "/" .. self:GetFileName()
    local Passed, Content
    local Reader = (type(readfile) == "function" and readfile) or nil
    if Reader then
        Passed, Content = pcall(Reader, Primary)
        if not Passed or not Content then
            Passed, Content = pcall(Reader, self:GetFileName())
        end
    end
    if not Passed or not Content then
        local PName, GId = self:GetPlayerName(), self:GetGameId()
        for _, v in ipairs({
            self.FolderName .. "/" .. PName .. "-" .. GId .. ".json",
            self.FolderName .. "/" .. PName .. ".json",
        }) do
            local LegOk, LegContent = pcall(readfile, v)
            if LegOk and LegContent then Content, Passed = LegContent, true break end
        end
    end
    if Passed and Content then
        local Decoded
        pcall(function() Decoded = JsonDecode(Content) end)
        if type(Decoded) == "table" then
            self.Settings = Decoded
            self._dirty = false
            self.LoadedFromDisk = true
            self.AdoptedFile = nil
            return Decoded
        end
    end
    local Adopted, AdoptedPath = self:AdoptAnyFile()
    if Adopted and type(Adopted) == "table" then
        self.Settings = Adopted
        self._dirty = false
        self.LoadedFromDisk = true
        self.AdoptedFile = AdoptedPath
        return Adopted
    end
    self.LoadedFromDisk = false
    return self.Settings
end

function SaveSystem:Get(Key: any, Default: any)
    if Key == "_saveSlots" then self:SyncAuto() end
    local Value = self.Settings[Key]
    if Value == nil then return Default end
    return Value
end

function SaveSystem:GetSnapshot()
    local Snapshot = {}
    for k, v in pairs(self.Settings) do
        if k:sub(1, 1) ~= "_" and self.Keys[k] then Snapshot[k] = CopyValue(v) end
    end
    for k, v in pairs(self.Controls) do
        if Snapshot[k] == nil and v.Get then
            local Passed, Value = pcall(v.Get)
            if Passed and Value ~= nil then Snapshot[k] = CopyValue(Value) end
        end
    end
    return Snapshot
end

function SaveSystem:ApplySnapshot(Data: any, FireCallbacks: boolean): boolean
    if type(Data) ~= "table" then return false end
    FireCallbacks = FireCallbacks ~= false
    for k, v in pairs(Data) do
        if k:sub(1, 1) ~= "_" then
            self.Settings[k] = CopyValue(v)
            local Control = self.Controls[k]
            if Control and Control.Set then
                pcall(Control.Set, CopyValue(v), FireCallbacks)
            end
        end
    end
    self:Save()
    return true
end

function SaveSystem:ResetToDefaults(FireCallbacks: boolean)
    FireCallbacks = FireCallbacks ~= false
    for k, v in pairs(self.Controls) do
        if v.Default ~= nil and v.Set then
            pcall(v.Set, v.Default, FireCallbacks)
        end
    end
    self:Save()
end

function SaveSystem:ElementSave(Key: any, Value: any)
    local Auto = true
    if self.IsAutoSave then
        Auto = self:IsAutoSave()
    else
        Auto = self:Get("_opt_AutoSave", true)
    end
    if not Auto then return end
    self:Save(Key, Value)
    self.AutoPending = true
end

function SaveSystem:SyncAuto()
    if not self.AutoPending then return end
    self.AutoPending = false
    local Slots = self:Get("_saveSlots", {})
    local AutoIndex
    for k, v in ipairs(Slots) do
        if v.name == "[Auto]" then AutoIndex = k break end
    end
    local Snapshot = self:GetSnapshot()
    if AutoIndex then
        Slots[AutoIndex].data = Snapshot
        Slots[AutoIndex].updated = os.date("%Y-%m-%d %H:%M")
    else
        table.insert(Slots, 1, {
            name = "[Auto]", data = Snapshot,
            created = os.date("%Y-%m-%d %H:%M"), updated = os.date("%Y-%m-%d %H:%M"),
        })
    end
    self.Settings._saveSlots = Slots
end

function SaveSystem:ClearAll()
    self.Settings = {}
    self._dirty = false
    self.AutoPending = false
    if EnsureFolder(self.FolderName) then
        pcall(writefile, self.FolderName .. "/" .. self:GetFileName(), "{}")
    end
end

function SaveSystem:PruneStaleKeys()
    if not next(self.Keys) then return end
    local Changed = false
    for k in pairs(self.Settings) do
        if k:sub(1, 1) ~= "_" and not self.Keys[k] then
            self.Settings[k] = nil
            Changed = true
        end
    end
    if Changed then self:Save() end
end

function SaveSystem:GetSaves()
    local Slots = self:Get("_saveSlots", {})
    local Out = {}
    for _, v in ipairs(Slots) do
        if type(v) == "table" and v.name then
            local Count = 0
            for _ in pairs(v.data or {}) do Count +=  1 end
            table.insert(Out, {
                Name = v.name,
                Date = v.updated or v.created or "Unknown",
                Data = CopyValue(v.data or {}),
                Count = Count,
            })
        end
    end
    return Out
end

function SaveSystem:NextName(Base: any)
    local Taken = {}
    for _, v in ipairs(self:Get("_saveSlots", {})) do Taken[v.name] = true end
    if type(Base) ~= "string" or Base == "" then Base = "Save" end
    if Base ~= "Save" and not Taken[Base] then return Base end
    local Count = Base == "Save" and 1 or 2
    local Name = Base == "Save" and "Save 1" or Base .. " (2)"
    while Taken[Name] do
        Count +=  1
        Name = Base == "Save" and "Save " .. Count or Base .. " (" .. Count .. ")"
    end
    return Name
end

function SaveSystem:CreateSave(Name: any)
    local Slots = self:Get("_saveSlots", {})
    if type(Name) ~= "string" or Name == "" then Name = self:NextName("Save") end
    local Now = os.date("%Y-%m-%d %H:%M")
    for _, v in ipairs(Slots) do
        if v.name == Name then
            v.data = self:GetSnapshot()
            v.updated = Now
            self:Save("_saveSlots", Slots)
            return Name
        end
    end
    table.insert(Slots, 1, { name = Name, data = self:GetSnapshot(), created = Now, updated = Now })
    self:Save("_saveSlots", Slots)
    return Name
end

function SaveSystem:LoadSlot(Name: string)
    for _, v in ipairs(self:Get("_saveSlots", {})) do
        if v.name == Name then
            self.ActiveProfile = Name
            return self:ApplySnapshot(v.data or {}, true)
        end
    end
    return false
end

function SaveSystem:DeleteSlot(Name: string): boolean
    local Slots = self:Get("_saveSlots", {})
    local Kept = {}
    for _, v in ipairs(Slots) do
        if v.name ~= Name then table.insert(Kept, v) end
    end
    if self.ActiveProfile == Name then self.ActiveProfile = "[Auto]" end
    self:Save("_saveSlots", Kept)
    return #Kept ~= #Slots
end

local CodePrefix = "QH-Config:"
local LegacyPrefix = "QOCFG1:"

function SaveSystem:ExportSave(Name: string)
    for _, v in ipairs(self:Get("_saveSlots", {})) do
        if v.name == Name then
            return CodePrefix .. '{"name":' .. JsonEncode(Name) .. ',"data":' .. JsonEncode(v.data or {}) .. "}"
        end
    end
    return nil
end

function SaveSystem:ImportSave(Code: any)
    if type(Code) ~= "string" then return nil, "empty" end
    Code = Code:gsub("^%s+", ""):gsub("%s+$", "")
    if Code == "" then return nil, "empty" end
    local Body = Code:match("^" .. CodePrefix .. "(.+)$")
    if not Body then
        Body = Code:match("^" .. LegacyPrefix .. "(.+)$")
    end
    if not Body then return nil, "unrecognised" end
    local Passed, Decoded = pcall(JsonDecode, Body)
    if not Passed or type(Decoded) ~= "table" then return nil, "invalid" end
    local Payload = Decoded.data or Decoded.d
    if type(Payload) ~= "table" then return nil, "invalid" end
    local Data = {}
    for k, v in pairs(Payload) do
        if type(k) == "string" and k:sub(1, 1) ~= "_" then Data[k] = v end
    end
    local Slots = self:Get("_saveSlots", {})
    local DecodedName = Decoded.name or Decoded.n
    local Base = type(DecodedName) == "string" and DecodedName or ""
    local Cut = utf8.offset(Base, 33)
    if Cut then Base = Base:sub(1, Cut - 1) end
    if Base == "" or Base == "[Auto]" then Base = "Imported" end
    local Name = self:NextName(Base)
    local Now = os.date("%Y-%m-%d %H:%M")
    table.insert(Slots, 1, { name = Name, data = Data, created = Now, updated = Now })
    self:Save("_saveSlots", Slots)
    return Name
end

SaveSystem.Set = SaveSystem.ElementSave
SaveSystem.set = SaveSystem.ElementSave

return SaveSystem
