return function(Link)
    local Services, LocalPlayer, SafeInvoke, SafeMethod, Settings, Module, World, HopApi, CheckPlayerAlly, QuestsManager, RootOf, CheckRaidTimerVisible, CheckSafeZone = Link.Services, Link.LocalPlayer, Link.SafeInvoke, Link.SafeMethod, Link.Settings, Link.Module, Link.World, Link.HopApi, Link.CheckPlayerAlly, Link.QuestsManager, Link.RootOf, Link.CheckRaidTimerVisible, Link.CheckSafeZone
    local GameData = { CurrentQuest = nil, CachedChest = nil, ChestDebounce = 0, CurrentChest = nil }
    function GameData:GetNearest(Range)
        local Nearest, Minimum = nil, Range or math.huge
        local LocalRootPart = RootOf(LocalPlayer.Character)
        if not LocalRootPart then return nil end
        local PlrWorldPos = LocalRootPart.Position
        local Limit = Settings.checknearestdist or 500
        for _, Enemy in ipairs(World.Enemies:GetChildren()) do
            if Module:MobCheck(Enemy) then
                local RootPart = Enemy:FindFirstChild("HumanoidRootPart") or Enemy.PrimaryPart
                if RootPart then
                    local Distance = (PlrWorldPos - RootPart.Position).Magnitude
                    if Distance <= Limit and Distance < Minimum then Minimum = Distance; Nearest = Enemy end
                end
            end
        end
        return Nearest
    end

    function GameData:GetNearestPlayer()
        local NearestPlayer, MinDistance = nil, math.huge
        local LocalRootPart = RootOf(LocalPlayer.Character)
        if not LocalRootPart then return nil end
        local PlrWorldPos = LocalRootPart.Position
        for _, Target in ipairs(Services.Players:GetPlayers()) do
            if Target ~= LocalPlayer and CheckPlayerAlly(Target) and Target.Character and Target.Character.Parent then
                local TargetHum = Target.Character:FindFirstChildOfClass("Humanoid")
                local TargetHRP = Target.Character:FindFirstChild("HumanoidRootPart") or Target.Character.PrimaryPart
                if TargetHum and TargetHum.Health > 0 and TargetHRP and not CheckSafeZone(Target) then
                    local Distance = (TargetHRP.Position - PlrWorldPos).Magnitude
                    if Distance < MinDistance then MinDistance = Distance; NearestPlayer = Target end
                end
            end
        end
        return NearestPlayer
    end

    function GameData:PlatesBartilo()
        local Plates = World.Map.Dressrosa.BartiloPlates
        local SandYellow = BrickColor.new("Sand yellow")
        for i = 1, 8 do if Plates["Plate" .. i].BrickColor == SandYellow then return "Plate" .. i end end
    end

    GameData.ChestTypeOf, GameData.ChestIslandOf = function(Name)
        Name = string.lower(Name)
        return (Name == "chest3" or Name:find("diamond")) and "Diamond" or (Name == "chest2" or Name:find("gold")) and "Gold" or
        (Name == "chest1" or Name:find("silver") or Name:find("bronze") or Name:find("wood") or Name:find("normal")) and "Silver" or Name:find("frag") and "Fragment" or "Unknown"
    end, function(Position)
        local BestName, BestDistance = nil, math.huge
        for Name, Point in pairs(Module._ActiveIslands or {}) do
            local X, Z = tonumber(Point.X), tonumber(Point.Z)
            if X and Z then
                local DX, DZ = Position.X - X, Position.Z - Z
                local Distance = DX * DX + DZ * DZ
                if Distance < BestDistance then BestName, BestDistance = Name, Distance end
            end
        end
        return BestDistance <= 5000 * 5000 and BestName or nil
    end
    function GameData:DetectChest(OnlyIsland)
        local Time = tick()
        local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
        local Position = Character:GetPivot().Position
        local Range = Settings.ChestFarmRange or "Current Island"
        local MaxDistance = (Range == "All Islands" or Range == "All Streamed Chests") and math.huge or 2200
        local Wanted = Settings.ChestType or "Any"
        local function IsAllowed(Chest)
            if not (Chest and Chest.Parent and Chest:IsDescendantOf(Services.Workspace) and not Chest:GetAttribute("IsDisabled")) then return false end
            local Ok, Pivot = pcall(Chest.GetPivot, Chest)
            if not Ok or (Pivot.Position - Position).Magnitude > MaxDistance then return false end
            if (Wanted ~= "Any" and GameData.ChestTypeOf(Chest.Name) ~= Wanted) or (OnlyIsland and GameData.ChestIslandOf(Pivot.Position) ~= OnlyIsland) then return false end
            return true
        end
        if IsAllowed(self.CachedChest) then return self.CachedChest end
        if not OnlyIsland and self.ChestDebounce and Time - self.ChestDebounce < 0.5 then return nil end
        local Nearest, Distance = nil, math.huge
        for _, v in ipairs(Services.CollectionService:GetTagged("_ChestTagged")) do
            if IsAllowed(v) then
                local Dist = (v:GetPivot().Position - Position).Magnitude
                if Dist < Distance then Nearest, Distance = v, Dist end
            end
        end
        self.ChestDebounce, self.CachedChest = Time, Nearest
        return Nearest
    end

    local Raid = {}
    function GameData:GetRaidIslands()
        local Char = LocalPlayer.Character or Link.Character
        local RootPart = RootOf(Char)
        local Now = tick()
        if not CheckRaidTimerVisible() and LocalPlayer:GetAttribute("IslandRaiding") ~= true then
            if Raid.Island and Now - Raid.LastDetected >= 12 then Raid.Island = nil end
            return nil
        end
        if not RootPart then return nil end
        if Raid.Island and Raid.Character ~= Char then Raid.Island = nil end
        local Map = World.Map:FindFirstChild("RaidMap")
        if not Map then return nil end
        local Entries, Current = {}, nil
        for _, v in ipairs(Map:GetChildren()) do
            local i = v:IsA("Model") and tonumber(v.Name:match("^RaidIsland([1-5])$"))
            if i then
                local x, CF, Size = pcall(v.GetBoundingBox, v)
                if x and CF and Size and Size.X > 0 and Size.Z > 0 then
                    local Entry = { Model = v, i = i, CF = CF }
                    Entries[#Entries + 1] = Entry
                    if v == Raid.Island then Current = Entry end
                end
            end
        end
        if not Raid.Island then
            local Nearest, Distance, Second = nil, math.huge, math.huge
            for _, Entry in ipairs(Entries) do
                local Dist = (RootPart.Position - Entry.CF.Position).Magnitude
                if Dist < Distance then
                    Nearest, Distance, Second = Entry, Dist, Distance
                elseif Dist < Second then
                    Second = Dist
                end
            end
            if not Nearest or Distance > 1500 or Second - Distance < 150 then return nil end
            Raid.Character, Raid.Island, Raid.i, Raid.Center = Char, Nearest.Model, Nearest.i, Nearest.CF.Position
            Raid.HadEnemies, Raid.EmptySince = false, nil
            Current = Nearest
        end
        Raid.LastDetected = Now
        if Current then Raid.Center = Current.CF.Position end
        local Occupied = {}
        for _, v in ipairs(World.Enemies:GetChildren()) do
            if Module:MobCheck(v) then
                local MobRoot = v:FindFirstChild("HumanoidRootPart") or v.PrimaryPart
                if MobRoot then
                    local Nearest, Distance = nil, math.huge
                    for _, Entry in ipairs(Entries) do
                        local Dist = (MobRoot.Position - Entry.CF.Position).Magnitude
                        if Dist < Distance then Nearest, Distance = Entry, Dist end
                    end
                    if Nearest and Distance <= 3500 then Occupied[Nearest] = true end
                end
            end
        end
        if Current and Occupied[Current] then
            Raid.HadEnemies, Raid.EmptySince = true, nil
        else
            Raid.EmptySince = Raid.EmptySince or Now
            if Now - Raid.EmptySince >= (Current and 0.5 or 0) then
                local Next, Best, Second = nil, math.huge, math.huge
                for _, Entry in ipairs(Entries) do
                    if Entry.i == Raid.i + 1 and (Raid.HadEnemies or not Current or Occupied[Entry]) then
                        local Dist = (Entry.CF.Position - Raid.Center).Magnitude
                        local Own = true
                        for _, Other in ipairs(Entries) do
                            if Other.i == Raid.i and Other.Model ~= Raid.Island and (Other.CF.Position - Entry.CF.Position).Magnitude <= Dist + 150 then
                                Own = false
                                break
                            end
                        end
                        if Own and Dist < Best then
                            Next, Best, Second = Entry, Dist, Best
                        elseif Own and Dist < Second then
                            Second = Dist
                        end
                    end
                end
                if Next and Second - Best >= 150 and (RootPart.Position - Raid.Center).Magnitude <= 3500 then
                    Current = Next
                    Raid.Island, Raid.i, Raid.Center = Next.Model, Next.i, Next.CF.Position
                    Raid.HadEnemies, Raid.EmptySince = Occupied[Next] or false, nil
                end
            end
        end
        return Current and Current.Model or nil, Current and Current.CF.Position or nil
    end

    local EliteNames = { "Urban", "Deandre", "Diablo" }
    function GameData:Checkelites()
        for _, v in ipairs(EliteNames) do if Link.UtilQ:CheckMon(v) then return v end end
        for _, v in ipairs(EliteNames) do if QuestsManager.Matches(v) then return v end end
        return nil
    end

    local CastlePos = Vector3.new(-5542, 314, -2971)
    function GameData:DetectPirateRaid()
        local PlrRootPart = Link.Character and Link.Character:FindFirstChild("HumanoidRootPart")
        local PlrPosition = PlrRootPart and PlrRootPart.Position or CastlePos
        local Best, BestDist, RaidSignal = nil, math.huge, false
        local Now = tick()
        for _, Entry in ipairs({ { World.Enemies, true }, { Services.ReplicatedStorage, false } }) do
            local Folder, LiveFolder = Entry[1], Entry[2]
            for _, Enemy in ipairs(Folder:GetChildren()) do
                local RootPart = Enemy:IsA("Model") and (Enemy:FindFirstChild("HumanoidRootPart") or Enemy.PrimaryPart)
                local Humanoid = Enemy:IsA("Model") and Enemy:FindFirstChildOfClass("Humanoid")
                local Alive = LiveFolder and Humanoid and Humanoid.Health > 0 or (not LiveFolder and RootPart and (not Humanoid or Humanoid.Health > 0))
                if RootPart and Alive and not Services.Players:GetPlayerFromCharacter(Enemy) and (RootPart.Position - CastlePos).Magnitude <= 1600 and not Enemy.Name:lower():find("indra", 1, true) and not Enemy.Name:lower():find("boss", 1, true) and Enemy.Name ~= "Blank Buddy" then
                    RaidSignal = true
                    if LiveFolder then
                        local Distance = (RootPart.Position - PlrPosition).Magnitude
                        if Distance < BestDist then BestDist, Best = Distance, Enemy end
                    end
                end
            end
        end
        if RaidSignal then self.PirateRaidLastActiveAt = Now end
        if Best then return Best end
        if RaidSignal or (self.PirateRaidLastActiveAt and Now - self.PirateRaidLastActiveAt < 90) then return true end
        return nil
    end

    function GameData:HazePosition()
        local QuestHaze = LocalPlayer:FindFirstChild("QuestHaze")
        if not QuestHaze then return nil end
        local Nearest, NearestDistance = nil, math.huge
        for _, Haze in ipairs(QuestHaze:GetChildren()) do
            if Haze.Value > 0 then
                for _, Enemy in pairs(World.Enemies:GetChildren()) do
                    if Enemy:IsA("Model") and Module:MobCheck(Enemy) and string.find(Enemy.Name, Haze.Name) and Enemy:FindFirstChild("HumanoidRootPart") and Enemy:FindFirstChild("HazeESP") then
                        local Distance = LocalPlayer:DistanceFromCharacter(Enemy.HumanoidRootPart.Position)
                        if Distance < NearestDistance then NearestDistance = Distance; Nearest = Enemy.HumanoidRootPart.Position end
                    end
                end
                if not Nearest then
                    local NearestPart = nil
                    for _, EnemySpawn in pairs(World.WorldOrigin.EnemySpawns:GetChildren()) do
                        if string.find(EnemySpawn.Name, Haze.Name) and not EnemySpawn:FindFirstChild("Ignored") then
                            local Distance = LocalPlayer:DistanceFromCharacter(EnemySpawn.Position)
                            if Distance < NearestDistance then
                                NearestDistance = Distance
                                Nearest = EnemySpawn.Position
                                NearestPart = EnemySpawn
                            end
                        end
                    end
                    if NearestPart and NearestDistance <= 100 then
                        Instance.new("IntValue", NearestPart).Name = "Ignored"
                    elseif not NearestPart then
                        for _, EnemySpawn in pairs(World.WorldOrigin.EnemySpawns:GetChildren()) do
                            if string.find(EnemySpawn.Name, Haze.Name) and EnemySpawn:FindFirstChild("Ignored") then
                                EnemySpawn.Ignored:Destroy() end
                        end
                    end
                end
            end
        end
        return Nearest
    end

    function GameData:HazeMobs()
        local QuestHaze = LocalPlayer:FindFirstChild("QuestHaze")
        if not QuestHaze then return nil end
        local Nearest, NearestDistance = nil, math.huge
        for _, Haze in ipairs(QuestHaze:GetChildren()) do
            if Haze.Value > 0 then
                for _, Enemy in pairs(World.Enemies:GetChildren()) do
                    if Enemy:IsA("Model") and string.find(Enemy.Name, Haze.Name) and Enemy:FindFirstChild("HumanoidRootPart") and Enemy:FindFirstChild("Humanoid") and Enemy.Humanoid.Health > 0 and Enemy:FindFirstChild("HazeESP") and Module:MobCheck(Enemy) then
                        local Distance = LocalPlayer:DistanceFromCharacter(Enemy.HumanoidRootPart.Position)
                        if Distance < NearestDistance then NearestDistance = Distance; Nearest = Enemy end
                    end
                end
            end
        end
        return Nearest
    end

    GameData.AuraPads = { ["Really red"] = { Name = "Pure Red", Id = 287 }, ["Oyster"] = { Name = "Snow White", Id = 277 }, ["Hot pink"] = { Name = "Winter Sky", Id = 292 } }
    local LastColorCheck, CachedLegacyColors = 0, {}
    function GameData:GetAuraColors()
        local Unlocked, CheckedLive = {}, false
        local IrsInst = Services.ReplicatedStorage:FindFirstChild("ItemReplicationService")
        if IrsInst then
            local o, r = pcall(require, IrsInst)
            if o and r and r.KEYS and r.KEYS.IS_OWNED and r.IsInitialized then
                CheckedLive = true
                for _, PadInfo in pairs(self.AuraPads) do
                    if r:ReadItem(r.KEYS.IS_OWNED, PadInfo.Id) == true then Unlocked[PadInfo.Name] = true end
                end
            end
        end
        if not next(Unlocked) then
            local UtilFolder = Services.ReplicatedStorage:FindFirstChild("Util")
            local ModInst = UtilFolder and UtilFolder:FindFirstChild("Modification")
            if ModInst then
                local o, r = pcall(require, ModInst)
                if o and r and r.Data then
                    CheckedLive = true
                    local MData = r.Data.Modification.fromItemReplication(LocalPlayer)
                    local AData = r.Data.Adornee.fromItemReplication(LocalPlayer)
                    for _, PadInfo in pairs(self.AuraPads) do
                        if r.getIfUnlocked(PadInfo.Id, MData, AData) == true then Unlocked[PadInfo.Name] = true end
                    end
                end
            end
        end
        if not CheckedLive and not next(Unlocked) then
            if tick() - LastColorCheck >= 5 then
                LastColorCheck = tick()
                local Data_GetColors, Result_GetColors = SafeInvoke(World.CommF_, "getColors")
                if Data_GetColors and type(Result_GetColors) == "table" then
                    CachedLegacyColors = {}
                    for _, Entry in pairs(Result_GetColors) do
                        if type(Entry) == "table" and Entry.HiddenName and Entry.Unlocked then CachedLegacyColors[Entry.HiddenName] = true end
                    end
                end
            end
            Unlocked = CachedLegacyColors
        end
        local ThreeFound = (Unlocked["Pure Red"] and Unlocked["Snow White"] and Unlocked["Winter Sky"]) == true
        local FoundAny = (Unlocked["Pure Red"] or Unlocked["Snow White"] or Unlocked["Winter Sky"]) == true
        return ThreeFound, Unlocked, FoundAny
    end

    function GameData:GetPathButton(UnlockedMap)
        local BoatCastle = World.Map:FindFirstChild("Boat Castle")
        local Summoner = BoatCastle and BoatCastle:FindFirstChild("Summoner")
        local Circle = Summoner and Summoner:FindFirstChild("Circle")
        if not Circle then return nil, nil, false, nil end
        for _, Pad in ipairs(Circle:GetChildren()) do
            if Pad:IsA("BasePart") then
                local Btn = Pad:FindFirstChild("Part")
                if Btn and Btn:IsA("BasePart") and Btn.BrickColor.Name ~= "Lime green" then
                    local PadInfo = self.AuraPads[Pad.BrickColor.Name] or self.AuraPads[Btn.BrickColor.Name]
                    if not UnlockedMap or (PadInfo and UnlockedMap[PadInfo.Name]) then return Btn, Pad, true, PadInfo end
                end
            end
        end
        return nil, nil, true, nil
    end

    function GameData:IgnoredFruit(Fruit)
        if not Settings.IgnoreFruits then return false end
        local Mode = Settings.FruitDropFilter or "All Dropped Fruits"
        if Mode ~= "All Dropped Fruits" and Mode ~= "Dropped By Me" then return false end
        local DroppedAt = Fruit:GetAttribute("DroppedAt")
        local DroppedBy = Fruit:GetAttribute("DroppedBy")
        local DroppedByUserId = tonumber(Fruit:GetAttribute("DroppedByUserId"))
        local HasDropper = type(DroppedBy) == "string" and DroppedBy ~= ""
        local HasUserId = DroppedByUserId and DroppedByUserId > 0
        if Mode == "All Dropped Fruits" and (DroppedAt ~= nil or HasDropper or HasUserId) then return true end
        if Mode == "Dropped By Me" then
            if HasUserId then return DroppedByUserId == LocalPlayer.UserId end
            return HasDropper and DroppedBy:lower() == LocalPlayer.Name:lower() or false
        end
        return false
    end

    function GameData:GetNearestFruit(PlrRootPart)
        local ClosestFruit, MinDist = nil, math.huge
        for _, Obj in ipairs(Services.Workspace:GetChildren()) do
            local ToolFruit = Obj:IsA("Tool") and Obj.Name:find("Fruit")
            local ModelFruit = Obj:IsA("Model") and Obj.Name:find("Fruit") and Obj.Name ~= "Fruit1" and not Obj.Name:find("Dealer") and not Obj.Name:find("Shop")
            if (ToolFruit or ModelFruit) and not self:IgnoredFruit(Obj) then
                local Handle = Obj:FindFirstChild("Handle") or Obj:FindFirstChildWhichIsA("BasePart")
                if Handle then
                    local Dist = PlrRootPart and (Handle.Position - PlrRootPart.Position).Magnitude or 0
                    if Dist < MinDist then ClosestFruit, MinDist = Handle, Dist end
                end
            end
        end
        return ClosestFruit
    end

    function GameData:GetPathFruit()
        for _, Child in next, Services.Workspace:GetChildren() do
            if Child:IsA("Tool") and Child.Name:find("Fruit") and not self:IgnoredFruit(Child) then
                return Child
            elseif Child:IsA("Model") and Child.Name:find("Fruit") and Child.Name ~= "Fruit1" and not Child.Name:find("Dealer") and not Child.Name:find("Shop") and not self:IgnoredFruit(Child) then
                if Child:FindFirstChild("Handle") or Child:FindFirstChildWhichIsA("BasePart") then return Child end
            end
        end
        return nil
    end

    local function DragonText(Result)
        local Raw = (type(Result) == "table" and Result.Text) or (type(Result) == "string" and Result) or nil
        local Clean = Raw and tostring(Raw):gsub("<[^>]+>", ""):gsub("{[^}]*}", "") or ""
        return Clean, Clean:lower()
    end
    function GameData:CheckQuestStatus()
        local DragonRemote = World.Net:FindFirstChild("RF/DragonHunter")
        if not DragonRemote then return false, nil, nil, nil, "Dragon Hunter remote unavailable." end
        local o, r = pcall(DragonRemote.InvokeServer, DragonRemote, { Context = "Check" })
        if not o or type(r) ~= "table" then return false, nil, nil, nil, "Hunter check unavailable; move closer and retry." end
        local CleanText, LowerText = DragonText(r)
        if CleanText == "" and r.Text == nil then
            if r.CancelQuest then return false, nil, nil, nil, "Another quest would be abandoned; complete it manually first." end
            local Data_DragonRemoteInvokeServer2 = pcall(DragonRemote.InvokeServer, DragonRemote, { Context = "RequestQuest" })
            if not Data_DragonRemoteInvokeServer2 then return false, nil, nil, nil, "Quest request failed; retrying." end
            o, r = pcall(DragonRemote.InvokeServer, DragonRemote, { Context = "Check" })
            if not o or type(r) ~= "table" then return false, nil, nil, nil, "Could not confirm the requested quest; retrying." end
            CleanText, LowerText = DragonText(r)
        end
        local Goal = tonumber(CleanText:match("%d+"))
        if LowerText:find("destroy", 1, true) and LowerText:find("tree", 1, true) then
            return true, "Tree", Goal, 2
        elseif LowerText:find("defeat", 1, true) then
            if LowerText:find("venomous", 1, true) or LowerText:find("assailant", 1, true) then
                return true, "Venomous Assailant", Goal, 1
            elseif LowerText:find("enforcer", 1, true) then
                return true, "Hydra Enforcer", Goal, 1
            end
        end
        return false, nil, nil, nil, "Hunter did not return a supported quest; check the dialogue."
    end

    function GameData:DodgeSeabeast()
        for _, Child in ipairs(World.WorldOrigin:GetChildren()) do
            if Child:IsA("Part") and (Child.BrickColor == BrickColor.new("Toothpaste") or Child.BrickColor == BrickColor.new("Institutional white") or Child.Name:find("LightBullet")) then
                return true
            end
        end
        return false
    end

    function GameData:TerrorDodge()
        for _, Child in ipairs(World.WorldOrigin:GetChildren()) do
            local Name = Child.Name:lower()
            if Name:find("sharkslam") or Name:find("spin") or Name:find("chargemodel") then return true end
        end
        return false
    end

    local SeaTargetNames = {
        ["Sea Beast"] = "SeaBeast",
        ["Terror Shark"] = "Terrorshark",
        ["Shark"] = "Shark",
        ["Piranha"] = "Piranha",
        ["Fish Crew Member"] = "Fish Crew Member",
        ["Pirate Brigade"] = "PirateBrigade",
        ["Pirate Grand Brigade"] = "PirateGrandBrigade",
        ["Ghost Ship"] = "FishBoat",
    }
    function GameData:GetSeaEventTargets()
        local Selected = Settings.SeaEventTargets
        if not Selected or #Selected == 0 then return {} end
        local Targets = {}
        for _, Choice in ipairs(Selected) do if SeaTargetNames[Choice] then Targets[#Targets + 1] = SeaTargetNames[Choice] end end
        return Targets
    end

    function GameData:TyrantEyes()
        local Model = World.Map:FindFirstChild("TikiOutpost") and World.Map.TikiOutpost:FindFirstChild("IslandModel")
        if not Model then return 0 end
        local ChucksE = Model:FindFirstChild("IslandChunks") and Model.IslandChunks:FindFirstChild("E")
        local Count = 0
        for _, Eye in ipairs({
            Model:FindFirstChild("Eye1"),
            Model:FindFirstChild("Eye2"),
            ChucksE and ChucksE:FindFirstChild("Eye3"),
            ChucksE and ChucksE:FindFirstChild("Eye4")
        }) do
            if Eye and Eye.Transparency == 0 then Count = Count + 1 end
        end
        return Count
    end

    local SeaZones = {
        ["Level 1"] = CFrame.new(-21998.375, 30.0006, -682.309),
        ["Level 2"] = CFrame.new(-26779.5215, 30.0005, -822.858),
        ["Level 3"] = CFrame.new(-31171.957, 30.0001, -2256.9377),
        ["Level 4"] = CFrame.new(-34054.6875, 30.2187, -2560.1201),
        ["Level 5"] = CFrame.new(-38887.5547, 30.0004, -2162.9902),
        ["Level 6"] = CFrame.new(-44541.7617, 30.0003, -1244.8584),
        ["Infinite"] = CFrame.new(-58500, 31, -2538),
    }
    function GameData:CheckSeaLevel() return SeaZones[Settings.SeaLevelSelected] or SeaZones["Level 1"] end

    function GameData:CheckBerries(TargetBerry, Collect)
        local WantList
        if type(TargetBerry) == "table" and #TargetBerry > 0 then
            WantList = {}
            for _, Name in ipairs(TargetBerry) do
                local N = string.lower(tostring(Name):match("^%s*(.-)%s*$"))
                if N ~= "" and N ~= "any" then WantList[N] = true end
            end
            if not next(WantList) then WantList = nil end
        end
        local Resolved, MatchAny = HopApi.ResolveOpt(type(TargetBerry) == "table" and nil or TargetBerry, nil, "Any")
        local WantNorm = (not WantList and TargetBerry ~= nil and not MatchAny) and tostring(Resolved):lower():match("^%s*(.-)%s*$") or nil
        local TargetBush, TargetSlot, TargetCF = nil, nil, nil
        local ClosestDist, AnyMatch = math.huge, false
        for _, v in ipairs(Services.CollectionService:GetTagged("BerryBush")) do
            local ParentBush = v.Parent
            local BushCF = ParentBush and ParentBush:IsDescendantOf(Services.Workspace) and
            (ParentBush:GetAttribute("CFrame") or (ParentBush:IsA("Model") and ParentBush:GetPivot()))
            for i, k in pairs(v:GetAttributes()) do
                local AttrName = k:lower():match("^%s*(.-)%s*$")
                if i:sub(1, 12) == "_BerryCFrame" and type(k) == "string" and #k > 0 and (WantList and WantList[AttrName] or (not WantList and (not WantNorm or AttrName == WantNorm))) then
                    AnyMatch = true
                    local RelCF = ParentBush and ParentBush:GetAttribute(i)
                    local WorldCF = BushCF and RelCF and BushCF:ToWorldSpace(RelCF)
                    if WorldCF then
                        local Dist = Link.HumanoidRootPart and (WorldCF.Position - Link.HumanoidRootPart.Position).Magnitude or 0
                        if Dist < ClosestDist then
                            ClosestDist = Dist
                            TargetBush, TargetSlot, TargetCF = ParentBush, i, WorldCF
                        end
                    end
                end
            end
            if not AnyMatch then
                for _, i in ipairs(v:GetChildren()) do
                    if (i:IsA("Model") or i:IsA("BasePart")) and (i.Name:find("Berry") or i.Name:find("Fruit")) then
                        if WantList and WantList[i.Name:lower()] then
                            AnyMatch = true
                        elseif not WantList and (not WantNorm or i.Name:lower():find(WantNorm, 1, true)) then
                            AnyMatch = true
                        end
                    end
                end
            end
        end
        if Collect and TargetBush and TargetSlot and TargetCF then
            Link.Tween:ToPos(TargetCF)
            if Link.HumanoidRootPart and (TargetCF.Position - Link.HumanoidRootPart.Position).Magnitude <= 60 then
                task.spawn(function()
                    local Claim = World.Net:FindFirstChild("RF/ClaimBerry")
                    if Claim then Claim:InvokeServer(TargetBush.Name, TargetSlot) end
                end)
            end
            return true
        end
        return AnyMatch
    end

    return GameData
end
