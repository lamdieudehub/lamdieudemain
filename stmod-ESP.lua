return function(Link)
    local Services, LocalPlayer, Core, Jobs, Use, Settings, Module, World, Sea_2, Sea_3, GameMods, Preload = Link.Services, Link.LocalPlayer, Link.Core, Link.Jobs, Link.Use, Link.Settings, Link.Module, Link.World, Link.Sea_2, Link.Sea_3, Link.GameMods, Link.Preload
    local ESP = { Entries = {}, Count = 0 }
    local DynList, StaticList = {}, {}
    local StaticCursor, StaticGen = 0, 1
    local Color = Color3.fromRGB
    local UDim2New, UDim2Offset, V3New = UDim2.new, UDim2.fromOffset, Vector3.new
    local Clamp, Floor, Sqrt, Abs = math.clamp, math.floor, math.sqrt, math.abs
    local WHITE, BLACK, DARKBG, GRAYTXT = Color(255, 255, 255), Color(0, 0, 0), Color(20, 20, 25), Color(210, 210, 210)
    local FontBold = Enum.Font.GothamBold
    local Corner3, CornerFull = UDim.new(0, 3), UDim.new(1, 0)
    local LastPlrX, LastPlrY, LastPlrZ = 1e9, 1e9, 1e9
    local function RgbTag(C) return "rgb(" .. Floor(C.R * 255) .. "," .. Floor(C.G * 255) .. "," .. Floor(C.B * 255) .. ")" end
    local function MakeBaseBB(H)
        local BB = Instance.new("BillboardGui")
        BB.Name = "QESP_BB"
        BB.Size = UDim2Offset(260, H)
        BB.AlwaysOnTop = true
        BB.LightInfluence = 0
        BB.MaxDistance = 100000
        BB.ClipsDescendants = false
        BB.ResetOnSpawn = false
        BB.Active = false
        BB.AutoLocalize = false
        return BB
    end
    local function MakeLabel(Name, Rich, Size, Pos, Align, TextSize, TextCol, StrokeTrans)
        local L = Instance.new("TextLabel")
        L.Name = Name
        L.BackgroundTransparency = 1
        L.AutoLocalize = false
        L.RichText = Rich
        L.Size = Size
        L.Position = Pos
        L.TextXAlignment = Align
        L.TextSize = TextSize
        L.Font = FontBold
        L.TextStrokeTransparency = StrokeTrans
        L.TextStrokeColor3 = BLACK
        L.TextColor3 = TextCol
        L.Text = ""
        return L
    end
    local function MakeBarTpl(Name, OffsetX, Tint)
        local Frame = Instance.new("Frame")
        Frame.Name = Name
        Frame.Size = UDim2Offset(76, 13)
        Frame.Position = UDim2Offset(OffsetX, 19)
        Frame.BackgroundColor3 = DARKBG
        Frame.BackgroundTransparency = 0.3
        Frame.BorderSizePixel = 0
        Frame.ClipsDescendants = true
        local Fc = Instance.new("UICorner")
        Fc.CornerRadius = Corner3
        Fc.Parent = Frame
        local Stroke = Instance.new("UIStroke")
        Stroke.Name = "S"
        Stroke.Color, Stroke.Thickness, Stroke.Transparency = Tint, 0.8, 0.4
        Stroke.Parent = Frame
        local Fill = Instance.new("Frame")
        Fill.Name = "F"
        Fill.Size = UDim2New(1, 0, 1, 0)
        Fill.BackgroundColor3 = Tint
        Fill.BackgroundTransparency = 0.35
        Fill.BorderSizePixel = 0
        local Flc = Instance.new("UICorner")
        Flc.CornerRadius = Corner3
        Flc.Parent = Fill
        Fill.Parent = Frame
        local Text = MakeLabel("L", false, UDim2New(1, 0, 1, 0), UDim2Offset(0, 0), Enum.TextXAlignment.Center, 9, WHITE, 0.15)
        Text.Parent = Frame
        return Frame
    end
    local TplStatic = MakeBaseBB(26)
    MakeLabel("T", true, UDim2New(1, 0, 0, 14), UDim2Offset(0, 0), Enum.TextXAlignment.Center, 12, WHITE, 0.2).Parent = TplStatic
    MakeLabel("D", false, UDim2New(1, 0, 0, 12), UDim2Offset(0, 14), Enum.TextXAlignment.Center, 11, GRAYTXT, 0.2).Parent = TplStatic
    local TplIcon = MakeBaseBB(26)
    local IconFrame = Instance.new("Frame")
    IconFrame.Name = "I"
    IconFrame.Size = UDim2Offset(28, 28)
    IconFrame.Position = UDim2New(0, 0, 0.5, -14)
    IconFrame.BackgroundTransparency = 0.25
    IconFrame.BackgroundColor3 = Color(15, 15, 20)
    local Ic1 = Instance.new("UICorner")
    Ic1.CornerRadius = CornerFull
    Ic1.Parent = IconFrame
    local Is = Instance.new("UIStroke")
    Is.Name = "S"
    Is.Color, Is.Thickness = WHITE, 1.2
    Is.Parent = IconFrame
    local Icon = Instance.new("ImageLabel")
    Icon.Name = "Img"
    Icon.BackgroundTransparency = 1
    Icon.Size = UDim2New(1, 0, 1, 0)
    local Ic2 = Instance.new("UICorner")
    Ic2.CornerRadius = CornerFull
    Ic2.Parent = Icon
    Icon.Parent = IconFrame
    IconFrame.Parent = TplIcon
    MakeLabel("T", true, UDim2New(1, -34, 0, 14), UDim2Offset(34, 0), Enum.TextXAlignment.Left, 12, WHITE, 0.2).Parent = TplIcon
    MakeLabel("D", false, UDim2New(1, -34, 0, 12), UDim2Offset(34, 14), Enum.TextXAlignment.Left, 11, GRAYTXT, 0.2).Parent = TplIcon
    local TplPlayer = MakeBaseBB(42)
    MakeLabel("T", true, UDim2New(1, 0, 0, 16), UDim2Offset(0, 1), Enum.TextXAlignment.Left, 12, WHITE, 0.2).Parent = TplPlayer
    MakeBarTpl("H", 0, Color(50, 255, 100)).Parent = TplPlayer
    MakeBarTpl("E", 80, Color(70, 180, 255)).Parent = TplPlayer
    local TplBoat = MakeBaseBB(26)
    MakeLabel("T", false, UDim2New(1, 0, 1, 0), UDim2Offset(0, 0), Enum.TextXAlignment.Center, 12, WHITE, 0.2).Parent = TplBoat
    local function PlrPosition()
        local RootPart = (Link.HumanoidRootPart and Link.HumanoidRootPart.Parent) and Link.HumanoidRootPart
        if not RootPart then
            local Char = LocalPlayer.Character
            RootPart = Char and (Char:FindFirstChild("HumanoidRootPart") or Char:FindFirstChild("Head") or Char.PrimaryPart)
        end
        return RootPart and RootPart.Position
    end
    local function Drop(Part)
        local Entry = ESP.Entries[Part]
        if not Entry then return end
        ESP.Entries[Part] = nil
        local List = Entry.StaticFlag and StaticList or DynList
        local Idx, Last = Entry.Idx, #List
        if Idx and Idx <= Last then
            local Tail = List[Last]
            List[Idx] = Tail
            List[Last] = nil
            if Tail and Tail ~= Entry then Tail.Idx = Idx end
        end
        ESP.Count = #DynList + #StaticList
        if Entry.Billboard and Entry.Billboard.Parent then Entry.Billboard:Destroy() end
        if ESP.Count == 0 then Jobs.Stop("ESPUpdate"); LastPlrX, StaticCursor = 1e9, 0 end
    end
    local function UpdateESP()
        local Pos = PlrPosition()
        if not Pos then return end
        local PlrX, PlrY, PlrZ = Pos.X, Pos.Y, Pos.Z
        local Moved = (Abs(PlrX - LastPlrX) + Abs(PlrY - LastPlrY) + Abs(PlrZ - LastPlrZ)) >= 2
        if Moved then LastPlrX, LastPlrY, LastPlrZ = PlrX, PlrY, PlrZ; StaticGen = StaticGen + 1 end
        for i = #DynList, 1, -1 do
            local Entry = DynList[i]
            local Part = Entry.Part
            if not Part.Parent or not Entry.Billboard.Parent then
                Drop(Part)
            else
                local Kind = Entry.Kind
                if Kind == 2 then
                    local Humanoid = Entry.Humanoid
                    if not Humanoid or not Humanoid.Parent or Humanoid.Health <= 0 then
                        Drop(Part)
                    else
                        local P = Part.Position
                        local dx, dy, dz = PlrX - P.X, PlrY - P.Y, PlrZ - P.Z
                        local Dist = Floor(Sqrt(dx * dx + dy * dy + dz * dz))
                        local DistanceThreshold = Dist > 400 and 5 or 2
                        local Lvl = (Entry.LevelVal and Entry.LevelVal.Parent) and Entry.LevelVal.Value or "?"
                        if Lvl ~= Entry.LastLvl or Abs(Dist - Entry.LastDist) >= DistanceThreshold then
                            Entry.LastLvl, Entry.LastDist = Lvl, Dist
                            Entry.Name.Text = Entry.Prefix .. Lvl .. "]</font> - <font color='rgb(210,210,210)'>" .. Dist .. "m</font>"
                        end
                        local Hp, MaxHp = Floor(Humanoid.Health), Floor(Humanoid.MaxHealth)
                        if MaxHp < 1 then MaxHp = 1 end
                        if Hp ~= Entry.LastHp or MaxHp ~= Entry.LastMaxHp then
                            Entry.LastHp, Entry.LastMaxHp = Hp, MaxHp
                            local Pct = Clamp(Hp / MaxHp, 0, 1)
                            if Abs(Pct - Entry.LastHpPct) >= 0.01 then
                                Entry.LastHpPct = Pct
                                Entry.HealthFill.Size = UDim2New(Pct, 0, 1, 0)
                            end
                            Entry.HealthText.Text = Hp .. "/" .. MaxHp .. " HP"
                        end
                        local EV = Entry.EnergyVal
                        local En, MaxEn = Entry.MaxEn, Entry.MaxEn
                        if EV and EV.Parent then
                            En = Floor(tonumber(EV.Value) or 0)
                            MaxEn = Floor(tonumber(EV.MaxValue) or 100)
                            if MaxEn < 1 then MaxEn = 1 end
                        end
                        if En ~= Entry.LastEn or MaxEn ~= Entry.LastMaxEn then
                            Entry.LastEn, Entry.LastMaxEn = En, MaxEn
                            local Pct = Clamp(En / MaxEn, 0, 1)
                            if Abs(Pct - Entry.LastEnPct) >= 0.01 then
                                Entry.LastEnPct = Pct
                                Entry.EnergyFill.Size = UDim2New(Pct, 0, 1, 0)
                            end
                            Entry.EnergyText.Text = En .. "/" .. MaxEn .. " EN"
                        end
                    end
                elseif Kind == 3 then
                    local P = Part.Position
                    local dx, dy, dz = PlrX - P.X, PlrY - P.Y, PlrZ - P.Z
                    local Dist = Floor(Sqrt(dx * dx + dy * dy + dz * dz))
                    local HpVal = Entry.HpVal
                    local Hp = -1
                    if HpVal and HpVal.Parent then Hp = Floor(tonumber(Entry.HpHumanoid and HpVal.Health or HpVal.Value) or 0) end
                    if Entry.EnemyFlag and Hp == 0 then
                        Drop(Part)
                    elseif Hp ~= Entry.LastHp or Abs(Dist - Entry.LastDist) >= (Dist > 500 and 5 or 2) then
                        Entry.LastHp, Entry.LastDist = Hp, Dist
                        Entry.Name.Text = (Hp >= 0 and (Entry.Prefix .. " [" .. Hp .. " HP]\n") or (Entry.Prefix .. "\n")) .. Dist .. " studs away"
                    end
                else
                    local P = Part.Position
                    local dx, dy, dz = PlrX - P.X, PlrY - P.Y, PlrZ - P.Z
                    local Dist = Floor(Sqrt(dx * dx + dy * dy + dz * dz))
                    if Abs(Dist - Entry.LastDist) >= (Dist > 500 and 5 or 2) then
                        Entry.LastDist = Dist
                        Entry.DistLabel.Text = Dist .. Entry.Suffix
                    end
                end
            end
        end
        local StaticN = #StaticList
        if StaticN > 0 then
            for _ = 1, StaticN < 30 and StaticN or 30 do
                StaticN = #StaticList
                if StaticN == 0 then break end
                StaticCursor = StaticCursor + 1
                if StaticCursor > StaticN then StaticCursor = 1 end
                local Entry = StaticList[StaticCursor]
                local Part = Entry.Part
                if not Part.Parent or not Entry.Billboard.Parent then
                    Drop(Part)
                    StaticCursor = StaticCursor - 1
                elseif Entry.Gen ~= StaticGen or Entry.LastDist < 0 then
                    Entry.Gen = StaticGen
                    local dx, dy, dz = PlrX - Entry.X, PlrY - Entry.Y, PlrZ - Entry.Z
                    local Dist = Floor(Sqrt(dx * dx + dy * dy + dz * dz))
                    local DistanceThreshold = Dist >= 1000 and 15 or (Dist >= 250 and 5 or 2)
                    if Entry.LastDist < 0 or Abs(Dist - Entry.LastDist) >= DistanceThreshold then
                        Entry.LastDist = Dist
                        Entry.DistLabel.Text = Dist .. Entry.Suffix
                    end
                end
            end
        end
    end
    local function AddEntry(Part, EspColor, Category, Kind, Prefix, Suffix, IconImg, Extra)
        if not Part or not Part.Parent or ESP.Entries[Part] then return nil end
        local StaticFlag, PlayerFlag, BoatFlag = Kind == 1, Kind == 2, Kind == 3
        local OffsetY = PlayerFlag and 2.4 or (Part:IsA("BasePart") and Clamp((Part.Size.Y * 0.5) + 2.2, 2.6, 40) or 2.5)
        local OldBB = Part:FindFirstChild("QESP_BB")
        if OldBB then OldBB:Destroy() end
        local Billboard
        if PlayerFlag then
            Billboard = TplPlayer:Clone()
        elseif BoatFlag then
            Billboard = TplBoat:Clone()
        elseif IconImg ~= nil then
            Billboard = TplIcon:Clone()
            Billboard.I.S.Color = EspColor or WHITE
            local ImgLabel = Billboard.I.Img
            if type(IconImg) == "table" then
                ImgLabel.Image = IconImg.Image
                if IconImg.Offset then ImgLabel.ImageRectOffset = IconImg.Offset end
                if IconImg.Size then ImgLabel.ImageRectSize = IconImg.Size end
                ImgLabel.ScaleType = Enum.ScaleType.Fit
            else
                ImgLabel.Image = IconImg
            end
        else
            Billboard = TplStatic:Clone()
        end
        Billboard.Adornee = Part
        Billboard.StudsOffset = V3New(0, OffsetY, 0)
        local Name = Billboard.T
        local DistLabel = (not PlayerFlag and not BoatFlag) and Billboard.D or nil
        Name.Text = PlayerFlag and (Prefix .. "?]</font>") or Prefix
        local Entry = {
            Part = Part,
            Billboard = Billboard,
            Name = Name,
            DistLabel = DistLabel,
            Category = Category,
            Kind = Kind,
            StaticFlag = StaticFlag,
            Prefix = Prefix,
            Suffix = Suffix or "",
            LastDist = -9999,
        }
        if Extra then for K, V in pairs(Extra) do Entry[K] = V end end
        if PlayerFlag then
            local H, E = Billboard.H, Billboard.E
            local HpCol = Entry.HpCol or Color(50, 255, 100)
            H.F.BackgroundColor3 = HpCol
            H.S.Color = HpCol
            Entry.HealthFill, Entry.HealthText = H.F, H.L
            Entry.EnergyFill, Entry.EnergyText = E.F, E.L
            Entry.LastHpPct, Entry.LastEnPct = -1, -1
        elseif DistLabel then
            local Pos = PlrPosition()
            if Pos then
                local P = StaticFlag and Entry or Part.Position
                local dx, dy, dz = Pos.X - P.X, Pos.Y - P.Y, Pos.Z - P.Z
                local Dist = Floor(Sqrt(dx * dx + dy * dy + dz * dz))
                Entry.LastDist = Dist
                Entry.Gen = StaticGen
                DistLabel.Text = Dist .. Entry.Suffix
            end
        end
        Billboard.Parent = Part
        local List = StaticFlag and StaticList or DynList
        local Idx = #List + 1
        Entry.Idx = Idx
        List[Idx] = Entry
        ESP.Entries[Part] = Entry
        ESP.Count = #DynList + #StaticList
        Jobs.Set("ESPUpdate", true, 0.35, UpdateESP)
        return Entry
    end
    local BerryAnchors, BerryFolder = {}, nil
    function ESP.Clear(Category)
        for _, List in ipairs({ DynList, StaticList }) do
            for i = #List, 1, -1 do
                local Entry = List[i]
                if not Category or Entry.Category == Category then Drop(Entry.Part) end
            end
        end
        if not Category or Category == "Berry" then
            for Key, Anchor in pairs(BerryAnchors) do
                if Anchor and Anchor.Parent then Anchor:Destroy() end
                BerryAnchors[Key] = nil
            end
            if BerryFolder and BerryFolder.Parent then BerryFolder:Destroy() end
            BerryFolder = nil
        end
    end

    function ESP.Player()
        if not Settings.ESPPlayer then return end
        for _, Plr in ipairs(Services.Players:GetPlayers()) do
            if Plr ~= LocalPlayer then
                local Char = Plr.Character
                if Char and Char.Parent then
                    local Head = Char:FindFirstChild("Head") or Char:FindFirstChild("HumanoidRootPart")
                    local Humanoid = Char:FindFirstChildOfClass("Humanoid")
                    if Head and Humanoid and Humanoid.Health > 0 and not ESP.Entries[Head] then
                        local Ally = LocalPlayer.Team ~= nil and Plr.Team ~= nil and Plr.Team == LocalPlayer.Team
                        local Tint = Ally and Color(0, 255, 140) or Color(255, 60, 60)
                        local Data = Plr:FindFirstChild("Data")
                        local LevelVal = Data and Data:FindFirstChild("Level")
                        local EnergyVal = Char:FindFirstChild("Energy")
                        local MaxEn = 100
                        if not EnergyVal and Data then
                            local Stats = Data:FindFirstChild("Stats")
                            local Melee = Stats and Stats:FindFirstChild("Melee")
                            local ML = Melee and Melee:FindFirstChild("Level")
                            if ML then MaxEn = 100 + ((tonumber(ML.Value) or 1) * 5) end
                        end
                        AddEntry(Head, Tint, "Player", 2,
                            "<b>" .. (Plr.DisplayName or Plr.Name) .. "</b> <font color='rgb(255,215,0)'>[Lv. ", "", nil,
                            {
                                Humanoid = Humanoid,
                                LevelVal = LevelVal,
                                EnergyVal = EnergyVal,
                                MaxEn = MaxEn,
                                HpCol = Ally and Color(0, 255, 140) or Color(50, 255, 100),
                                LastLvl = nil,
                                LastHp = -1,
                                LastMaxHp = -1,
                                LastEn = -1,
                                LastMaxEn = -1,
                            })
                    end
                end
            end
        end
    end

    local EspUtil = Use("Util")
    local Icons = { Cache = Core.Cache(), Built = false }
    function Icons:Key(Name)
        local S = string.lower(tostring(Name or ""))
        S = S:gsub("^%s*permanent%s+", ""):gsub("%s*%(%s*perm%s*%)%s*$", "")
        S = S:gsub("%s+fruits?%s*$", ""):gsub("%s*$", "")
        local Dup = S:match("^(.-)%-%1$")
        return Dup and Dup ~= "" and Dup or S
    end

    function Icons:Sprite(Table)
        if type(Table) ~= "table" or type(Table.Image) ~= "string" or Table.Image == "" then return nil end
        local Offset, CellSize = Table.ImageRectOffset, Table.ImageRectSize
        if not (typeof(Offset) == "Vector2" and typeof(CellSize) == "Vector2") then return { Image = Table.Image } end
        return { Image = Table.Image, Offset = Offset, Size = CellSize }
    end

    function Icons:FromModel(Inst)
        if not Inst or Inst == Services.Workspace then return nil end
        local Ok, List = pcall(function() return Inst:GetDescendants() end)
        if not Ok or type(List) ~= "table" then return nil end
        for _, D in ipairs(List) do
            local Img = (D:IsA("Decal") or D:IsA("Texture")) and D.Texture or D:IsA("MeshPart") and D.TextureID
                or D:IsA("SpecialMesh") and D.TextureId or (D:IsA("ImageLabel") or D:IsA("ImageButton")) and D.Image
            if type(Img) == "string" and Img ~= "" then return { Image = Img } end
        end
        return nil
    end

    function Icons:Add(Name, Sprite)
        local Key = self:Key(Name)
        if Key ~= "" and Sprite and not self.Cache[Key] then self.Cache[Key] = Sprite end
    end

    function Icons:Build()
        if self.Built then return end
        self.Built = true
        local Query = GameMods and GameMods.ItemConfig and GameMods.ItemConfig.Query
        if type(Query) == "table" and Query.select then
            local Cats, OkAll, All = { "Blox Fruit", "Material" }, pcall(Query.select, {})
            All = OkAll and All or nil
            if type(All) == "table" then
                local Seen = { ["Blox Fruit"] = true, Material = true }
                for _, Row in ipairs(All) do
                    local Cat = type(Row) == "table" and Row.Display and Row.Display.Category
                    if type(Cat) == "string" and Cat ~= "" and not Seen[Cat] then
                        Seen[Cat] = true
                        Cats[#Cats + 1] = Cat
                    end
                end
            end
            for _, Cat in ipairs(Cats) do
                local OkRows, Rows = pcall(Query.select, { Display = { Category = Cat } })
                for _, Row in ipairs(OkRows and type(Rows) == "table" and Rows or {}) do
                    local Data = type(Row) == "table" and Row.Display and Row or EspUtil:UnwrapItem(Row)
                    local Display = type(Data) == "table" and Data.Display
                    local Sprite = Display and self:Sprite(Display.Sprite)
                    self:Add(Display and Display.Name, Sprite)
                    self:Add(Display and Display.Title, Sprite)
                end
            end
        end
        for _, Name in ipairs({ "Flower1", "Flower2", "Chest1", "Chest2", "Chest3" }) do
            self:Add(Name, self:FromModel(Services.Workspace:FindFirstChild(Name)))
        end
        local OkParsed, Parsed = pcall(function() return EspUtil:GetParsedInventory(true) end)
        for _, Item in ipairs(OkParsed and type(Parsed) == "table" and Parsed or {}) do
            if Item.Category == "Blox Fruit" or tostring(Item.Name):lower():find("berry", 1, true) then
                local Data = EspUtil:UnwrapItem(Item.ItemId)
                self:Add(Item.Name, type(Data) == "table" and Data.Display and self:Sprite(Data.Display.Sprite))
            end
        end
    end

    function Icons:Get(Name, Holder)
        local Key = self:Key(Name)
        if Key == "" then return nil end
        if self.Cache[Key] then return self.Cache[Key] end
        self:Build()
        if self.Cache[Key] then return self.Cache[Key] end
        local Sprite = self:FromModel(Holder)
        if Sprite then self.Cache[Key] = Sprite end
        return Sprite
    end

    local FruitCol = Color(255, 170, 0)
    local SeaMarks = {}
    Core.OnUnload(function() for _, Mark in pairs(SeaMarks) do Mark:Destroy() end end)
    function ESP.Island()
        if not Settings.ESPIsland then return end
        do
            for Item, Mark in pairs(SeaMarks) do
                if not Item.Parent then
                    Mark:Destroy()
                    SeaMarks[Item] = nil
                end
            end
            for _, Source in ipairs({ "SeaIslandMasses", "SeaImposters" }) do
                local Folder = Services.ReplicatedStorage:FindFirstChild(Source)
                for _, Item in ipairs(Folder and Folder:GetChildren() or {}) do
                    local Frame, Kind = Item:GetAttribute("Frame") or Item:GetAttribute("Pivot"), Item:GetAttribute("RiftKind")
                    if typeof(Frame) == "CFrame" then
                        local Mark = SeaMarks[Item]
                        if not Mark then
                            Mark = Instance.new("Part")
                            Mark.Anchored, Mark.CanCollide, Mark.CanQuery, Mark.CanTouch, Mark.Transparency = true, false, false, false, 1
                            Mark.Position = Frame.Position + Vector3.new(0, 60, 0)
                            Mark.Parent = Services.Workspace.CurrentCamera
                            SeaMarks[Item] = Mark
                        end
                        if not ESP.Entries[Mark] then
                            local Title = Kind and Kind:gsub("(%l)(%u)", "%1 %2") .. " Lair" or Item.Name:gsub("^WildIsland", ""):gsub("%d+$", ""):gsub("(%l)(%u)", "%1 %2")
                            AddEntry(Mark, Color(255, 200, 90), "Island", 1, "<b><font color='rgb(255,200,90)'>" .. Title .. "</font></b>", " studs", nil, { X = Mark.Position.X, Y = Mark.Position.Y, Z = Mark.Position.Z })
                        end
                    end
                end
            end
        end
        local Locations = World.WorldOrigin:FindFirstChild("Locations")
        if not Locations then return end
        local IslandCol = Color(100, 200, 255)
        local Added = 0
        for _, Loc in ipairs(Locations:GetChildren()) do
            if Loc:IsA("BasePart") and Loc.Name ~= "Sea" and not ESP.Entries[Loc] then
                local P = Loc.Position
                AddEntry(Loc, IslandCol, "Island", 1, "<b><font color='rgb(100,200,255)'>" .. Loc.Name .. "</font></b>", " studs", nil, { X = P.X, Y = P.Y, Z = P.Z })
                Added = Added + 1
                if Added % 15 == 0 then task.wait() end
            end
        end
    end

    local RetiredFruits = { ["love2"] = true, ["rogue"] = true }
    local RealFruitNames = (Preload.PreData.FruitsList and #Preload.PreData.FruitsList > 0 and Preload.PreData.FruitsList) or Preload.PreData.DealerFruitList or {}
    Module.RealFruitNames = RealFruitNames

    local function TrackSpawnedFruit(Obj)
        if not Settings.DevilFruitESP or not Obj or not Obj.Parent then return end
        if Obj:IsA("Model") and string.find(Obj.Name, "Fruit", 1, true) and not string.find(Obj.Name, "Fruit1", 1, true) then
            local Handle = Obj:FindFirstChild("Handle") or Obj.PrimaryPart or Obj:FindFirstChildWhichIsA("BasePart")
            if Handle and not ESP.Entries[Handle] then
                local FruitName = Module:GetSpawnedFruitName(Obj)
                if not RetiredFruits[Icons:Key(FruitName)] then
                    AddEntry(Handle, FruitCol, "Fruit", 4, "Fruit: <b><font color='rgb(255,170,0)'>" .. FruitName .. "</font></b>", " studs away", Icons:Get(FruitName, Obj), nil)
                end
            end
        end
    end
    function ESP.Fruit()
        if not Settings.DevilFruitESP then return end
        for _, Obj in ipairs(Services.Workspace:GetChildren()) do TrackSpawnedFruit(Obj) end
    end

    local ChestRootMap = Core.Cache()
    local ChestDiamondCol, ChestGoldCol, ChestSilverCol = Color(0, 230, 255), Color(255, 215, 0), Color(210, 210, 220)
    local ChestDiamondTitle = "<b><font color='" .. RgbTag(ChestDiamondCol) .. "'>Diamond Chest</font></b>"
    local ChestGoldTitle = "<b><font color='" .. RgbTag(ChestGoldCol) .. "'>Gold Chest</font></b>"
    local ChestSilverTitle = "<b><font color='" .. RgbTag(ChestSilverCol) .. "'>Silver Chest</font></b>"
    function ESP.Chest()
        if not Settings.ESPChest then return end
        local CurrentRoots, Candidates, ChestSet = {}, {}, {}
        local function AddChest(Instance, RequireTag)
            if not Instance or not Instance.Parent or not Instance:IsDescendantOf(Services.Workspace) or (not Instance:IsA("Model") and not Instance:IsA("BasePart")) then return end
            local Chest = Instance
            if Instance:IsA("BasePart") then
                local ParentModel = Instance:FindFirstAncestorOfClass("Model")
                if ParentModel and ParentModel:IsDescendantOf(Services.Workspace) then Chest = ParentModel end
            end
            if Chest:GetAttribute("IsDisabled") == true or Instance:GetAttribute("IsDisabled") == true or Chest:GetAttribute("Collected") == true or Instance:GetAttribute("Collected") == true or (RequireTag and not Services.CollectionService:HasTag(Instance, "_ChestTagged")) then return end
            if ChestSet[Chest] then return end
            local RootPart = ChestRootMap[Chest]
            if not (RootPart and RootPart.Parent and ESP.Entries[RootPart]) then
                RootPart = Chest:FindFirstChild("RootPart", true)
                if not (RootPart and RootPart:IsA("BasePart")) then
                    RootPart = Chest:IsA("BasePart") and Chest or Chest.PrimaryPart or Chest:FindFirstChildWhichIsA("BasePart", true)
                end
                if RootPart and RootPart:IsA("BasePart") then ChestRootMap[Chest] = RootPart end
            end
            if not (RootPart and RootPart:IsA("BasePart")) then return end
            ChestSet[Chest] = true
            CurrentRoots[RootPart] = true
            local Existing = Candidates[RootPart]
            if not Existing or (Chest:IsA("Model") and Existing.Chest:IsA("BasePart")) then Candidates[RootPart] = { Chest = Chest } end
        end
        local Folder = Services.Workspace:FindFirstChild("ChestModels")
        if Folder then for _, Chest in ipairs(Folder:GetChildren()) do AddChest(Chest, false) end end
        for _, TaggedChest in ipairs(Services.CollectionService:GetTagged("_ChestTagged")) do AddChest(TaggedChest, true) end
        local Added = 0
        for RootPart, Candidate in pairs(Candidates) do
            if not ESP.Entries[RootPart] then
                local Chest = Candidate.Chest
                local Name = string.lower(Chest.Name)
                local Col, Img, Title, FallbackImg
                if Name == "chest3" or Name:find("diamond") then
                    Col, FallbackImg, Title = ChestDiamondCol, "rbxassetid://101774616593808", ChestDiamondTitle
                elseif Name == "chest2" or Name:find("gold") then
                    Col, FallbackImg, Title = ChestGoldCol, "rbxassetid://101774616593808", ChestGoldTitle
                elseif Name == "chest1" or Name:find("silver") or Name:find("bronze") or Name:find("wood") or Name:find("normal") then
                    Col, FallbackImg, Title = ChestSilverCol, "rbxassetid://101774616593808", ChestSilverTitle
                end
                if Col then
                    Img = Icons:Get(Chest.Name) or FallbackImg
                    local P = RootPart.Position
                    AddEntry(RootPart, Col, "Chest", 1, Title, " studs", Img, { X = P.X, Y = P.Y, Z = P.Z })
                    Added = Added + 1
                    if Added % 15 == 0 then task.wait() end
                else
                    CurrentRoots[RootPart] = nil
                end
            end
        end
        for i = #StaticList, 1, -1 do
            local Entry = StaticList[i]
            if Entry.Category == "Chest" and not CurrentRoots[Entry.Part] then Drop(Entry.Part) end
        end
    end

    local GiftBoxRootMap = Core.Cache()
    local GiftBoxCol = Color(255, 85, 115)
    local GiftBoxTitle = "<b><font color='" .. RgbTag(GiftBoxCol) .. "'>Gift Box</font></b>"
    local function ResolveGiftBoxPart(Gift)
        local Cached = GiftBoxRootMap[Gift]
        if Cached and Cached.Parent and Cached:IsDescendantOf(Gift) then return Cached end
        local Rig = Gift:FindFirstChild("GiftBox")
        local Part = (Rig and (Rig:FindFirstChild("BoxBody", true) or Rig:FindFirstChild("RootPart", true))) or Gift:FindFirstChild("Core")
            or Gift:FindFirstChild("RootPart", true) or Gift.PrimaryPart or Gift:FindFirstChildWhichIsA("BasePart", true)
        if Part and Part:IsA("BasePart") then
            GiftBoxRootMap[Gift] = Part
            return Part
        end
        return nil
    end
    ESP.ResolveGiftBoxPart = ResolveGiftBoxPart
    function ESP.GiftBox()
        if not Settings.ESPGiftBox then return end
        local CurrentRoots, Seen = {}, {}
        local Folder = Services.Workspace:FindFirstChild("ChristmasGiftBoxes")
        if Folder then
            for _, Gift in ipairs(Folder:GetChildren()) do
                if Gift:IsA("Model") and Gift.Name == "ChristmasGiftBox" and Gift:GetAttribute("GiftBoxState") ~= "Broken"
                    and (tonumber(Gift:GetAttribute("GiftBoxHits")) or 0) < 3 then
                    local Part = ResolveGiftBoxPart(Gift)
                    if Part and Part:IsDescendantOf(Services.Workspace) and not Seen[Part] then
                        Seen[Part] = true
                        CurrentRoots[Part] = true
                        if not ESP.Entries[Part] then
                            local P = Part.Position
                            AddEntry(Part, GiftBoxCol, "GiftBox", 1, GiftBoxTitle, " studs", nil, { X = P.X, Y = P.Y, Z = P.Z })
                        end
                    end
                end
            end
        end
        for i = #StaticList, 1, -1 do
            local Entry = StaticList[i]
            if Entry.Category == "GiftBox" and not CurrentRoots[Entry.Part] then Drop(Entry.Part) end
        end
    end

    local BerryColors = {
        ["Yellow Star Berry"] = Color(255, 220, 50),
        ["Red Cherry Berry"] = Color(255, 65, 65),
        ["Purple Jelly Berry"] = Color(190, 80, 255),
        ["Pink Pig Berry"] = Color(255, 130, 180),
        ["Blue Icicle Berry"] = Color(80, 210, 255),
        ["Green Toad Berry"] = Color(65, 235, 95),
        ["Orange Berry"] = Color(255, 145, 35),
        ["White Cloud Berry"] = Color(240, 240, 255),
    }
    local BerryTitleCache = {}
    local function BerryTitle(Name, Col)
        local T = BerryTitleCache[Name]
        if not T then
            T = "Berry: <b><font color='" .. RgbTag(Col) .. "'>" .. Name .. "</font></b>"
            BerryTitleCache[Name] = T
        end
        return T
    end
    function ESP.Berry()
        if not Settings.ESP_Berries then return ESP.Clear("Berry") end
        if not BerryFolder or not BerryFolder.Parent then
            BerryFolder = Instance.new("Folder")
            BerryFolder.Name = "QESP_Berries"
            BerryFolder.Parent = Services.Workspace
        end
        local Current, Scanned = {}, 0
        for _, Conf in ipairs(Services.CollectionService:GetTagged("BerryBush")) do
            Scanned = Scanned + 1
            if Scanned % 30 == 0 then
                task.wait()
                if not Settings.ESP_Berries then return end
            end
            local Bush = Conf.Parent
            if Bush then
                local BushCF
                for Slot, BerryName in pairs(Conf:GetAttributes()) do
                    if type(BerryName) == "string" and #BerryName > 0 and Slot:sub(1, 12) == "_BerryCFrame" then
                        local Key = Bush.Name .. "_" .. Slot
                        Current[Key] = true
                        local Anchor = BerryAnchors[Key]
                        if not Anchor or not Anchor.Parent then
                            BushCF = BushCF or Bush:GetAttribute("CFrame") or (Bush:IsA("Model") and Bush:GetPivot())
                            local Rel = Bush:GetAttribute(Slot)
                            local WorldCF = BushCF and Rel and BushCF:ToWorldSpace(Rel)
                            if WorldCF then
                                Anchor = Instance.new("Part")
                                Anchor.Name = Key
                                Anchor.Size = Vector3.one
                                Anchor.Transparency = 1
                                Anchor.Anchored = true
                                Anchor.CanCollide = false
                                Anchor.CanTouch = false
                                Anchor.CanQuery = false
                                Anchor.CFrame = WorldCF
                                Anchor.Parent = BerryFolder
                                BerryAnchors[Key] = Anchor
                                local Col = BerryColors[BerryName] or Color(255, 105, 180)
                                AddEntry(Anchor, Col, "Berry", 1, BerryTitle(BerryName, Col), " studs",
                                    Icons:Get(BerryName, Bush), { X = WorldCF.X, Y = WorldCF.Y, Z = WorldCF.Z, })
                            end
                        elseif not ESP.Entries[Anchor] then
                            local P = Anchor.Position
                            local Col = BerryColors[BerryName] or Color(255, 105, 180)
                            AddEntry(Anchor, Col, "Berry", 1, BerryTitle(BerryName, Col), " studs", Icons:Get(BerryName, Bush), { X = P.X, Y = P.Y, Z = P.Z, })
                        end
                    end
                end
            end
        end
        for Key, Anchor in pairs(BerryAnchors) do
            if not Current[Key] then
                Drop(Anchor)
                if Anchor and Anchor.Parent then Anchor:Destroy() end
                BerryAnchors[Key] = nil
            end
        end
    end

    function ESP.Flower()
        if not Sea_2 or not Settings.ESP_Flowers then return ESP.Clear("Flower") end
        local Active = {}
        for i, Name in ipairs({ "Blue", "Red" }) do
            local Part = Services.Workspace:FindFirstChild("Flower" .. i)
            if Part and Part:IsA("BasePart") and Part.Parent and Part.Transparency < 1 then
                Active[Part] = true
                if not ESP.Entries[Part] then
                    local Col = i == 1 and Color(80, 160, 255) or Color(255, 80, 80)
                    local Img = Icons:Get(Name .. " Flower") or Icons:FromModel(Part)
                    AddEntry(Part, Col, "Flower", 0, "<b><font color='" .. RgbTag(Col) .. "'>" .. Name .. " Flower</font></b>", " studs", Img)
                end
            end
        end
        for i = #DynList, 1, -1 do
            local Entry = DynList[i]
            if Entry.Category == "Flower" and not Active[Entry.Part] then Drop(Entry.Part) end
        end
    end

    local FruitNames = { Pineapple = true, Apple = true, Banana = true }
    local SpawnerNames = { PineappleSpawner = true, AppleSpawner = true, BananaSpawner = true }
    local RealFruitCol = Color(50, 205, 50)
    local function TrackRealFruit(Tool, Active)
        if not Sea_3 or not Settings.ESP_RealFruits or not Tool or not Tool:IsA("Tool") then return end
        local Handle = Tool:FindFirstChild("Handle") or Tool:FindFirstChildWhichIsA("BasePart")
        if not (Handle and Handle:IsA("BasePart")) then return end
        if Active then Active[Handle] = true end
        if not ESP.Entries[Handle] then
            local P = Handle.Position
            AddEntry(Handle, RealFruitCol, "RealFruit", 1,
                "Natural Fruit: <b><font color='rgb(50,205,50)'>" .. Tool.Name .. "</font></b>", " studs", nil, { X = P.X, Y = P.Y, Z = P.Z })
        end
    end
    function ESP.RealFruit()
        if not Sea_3 or not Settings.ESP_RealFruits then return ESP.Clear("RealFruit") end
        local Active = {}
        for _, Obj in ipairs(Services.Workspace:GetChildren()) do
            if SpawnerNames[Obj.Name] then
                for _, Child in ipairs(Obj:GetChildren()) do TrackRealFruit(Child, Active) end
            elseif FruitNames[Obj.Name] then
                TrackRealFruit(Obj, Active)
            end
        end
        for i = #StaticList, 1, -1 do
            local Entry = StaticList[i]
            if Entry.Category == "RealFruit" and not Active[Entry.Part] then Drop(Entry.Part) end
        end
    end

    local WsAddConn = Services.Workspace.ChildAdded:Connect(function(Obj)
        if Settings.DevilFruitESP and Obj:IsA("Model") and Obj.Name:find("Fruit", 1, true) then
            task.delay(0.1, TrackSpawnedFruit, Obj)
        elseif Sea_3 and Settings.ESP_RealFruits and FruitNames[Obj.Name] then
            task.delay(0.1, TrackRealFruit, Obj)
        end
    end)
    local function BoatOwner(Boat)
        local Owner = Boat:FindFirstChild("Owner")
        if not Owner then return false, "" end
        local Name = typeof(Owner.Value) == "Instance" and Owner.Value.Name or tostring(Owner.Value or "")
        return (Name == LocalPlayer.Name or Owner.Value == LocalPlayer), Name
    end
    local function BoatHealthObject(Boat)
        local HV = Boat:FindFirstChild("Health")
        if HV and HV:IsA("ValueBase") then return HV, false end
        local Humanoid = Boat:FindFirstChild("Humanoid")
        if Humanoid and Humanoid:IsA("ValueBase") then return Humanoid, false end
        if Humanoid and Humanoid:IsA("Humanoid") then return Humanoid, true end
        return nil, false
    end
    local function BoatTarget(Boat)
        return Boat.PrimaryPart or Boat:FindFirstChildWhichIsA("VehicleSeat") or Boat:FindFirstChildOfClass("MeshPart") or Boat:FindFirstChildWhichIsA("BasePart")
    end
    local function AddBoatEsp(Target, Boat, Tint, Prefix, Category, EnemyFlag)
        local HpVal, HumFlag = BoatHealthObject(Boat)
        AddEntry(Target, Tint, Category, 3, Prefix, "", nil, { HpVal = HpVal, HpHumanoid = HumFlag, EnemyFlag = EnemyFlag == true, LastHp = -2 })
    end
    function ESP.OwnedBoat()
        if not Settings.ESPMyBoat then return ESP.Clear("MyBoat") end
        for _, Boat in ipairs(World.Boats:GetChildren()) do
            if BoatOwner(Boat) then
                local Target = BoatTarget(Boat)
                if Target then
                    local Existing = ESP.Entries[Target]
                    if Existing and Existing.Category == "Boat" then Drop(Target) end
                    if not ESP.Entries[Target] then AddBoatEsp(Target, Boat, Color(0, 255, 180), "My Boat (" .. Boat.Name .. ")", "MyBoat", false) end
                end
            end
        end
    end

    function ESP.Boat()
        if not Settings.ESPBoat then return ESP.Clear("Boat") end
        for _, Boat in ipairs(World.Boats:GetChildren()) do
            local Owned, OwnerName = BoatOwner(Boat)
            local Target = BoatTarget(Boat)
            if Target then
                if Settings.ESPMyBoat and Owned then
                    local Existing = ESP.Entries[Target]
                    if Existing and Existing.Category == "Boat" then Drop(Target) end
                elseif not ESP.Entries[Target] then
                    local Tint = Owned and Color(0, 255, 180) or Color(255, 210, 70)
                    local Prefix = Owned and ("My Boat (" .. Boat.Name .. ")") or (OwnerName ~= "" and (Boat.Name .. " [" .. OwnerName .. "]") or Boat.Name)
                    AddBoatEsp(Target, Boat, Tint, Prefix, "Boat", false)
                end
            end
        end
        for _, Boat in ipairs(World.Enemies:GetChildren()) do
            if Boat:GetAttribute("IsBoat") == true or Boat:FindFirstChild("Engine") ~= nil then
                local Target = BoatTarget(Boat)
                if Target and not ESP.Entries[Target] then
                    local HpVal, HumFlag = BoatHealthObject(Boat)
                    local Alive = not HpVal or (tonumber(HumFlag and HpVal.Health or HpVal.Value) or 0) > 0
                    if Alive then AddBoatEsp(Target, Boat, Color(255, 110, 80), Boat.Name .. " [Enemy]", "Boat", true) end
                end
            end
        end
    end

    function ESP.Rescan()
        for _, Scan in ipairs({ "Player", "Island", "Fruit", "Chest", "GiftBox", "Berry", "Flower", "RealFruit", "OwnedBoat", "Boat" }) do
            Core.Try("ESP" .. Scan, ESP[Scan])
        end
    end

    Core.OnUnload(function()
        pcall(WsAddConn.Disconnect, WsAddConn)
        ESP.Clear()
        TplStatic:Destroy()
        TplIcon:Destroy()
        TplPlayer:Destroy()
        TplBoat:Destroy()
    end)
    return ESP
end
