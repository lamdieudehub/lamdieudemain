return function(Link)
    local Services, Core, World = Link.Services, Link.Core, Link.World
    local i = { ByName = {}, EnemyList = {}, EnemyLookup = {}, NameByObject = {}, NameConnections = {} }
    local function ReindexName(Object)
        local NewKey = Object.Name:lower()
        local OldKey = i.NameByObject[Object]
        if OldKey == NewKey then return end
        if OldKey then
            local OldSet = i.ByName[OldKey]
            if OldSet then
                OldSet[Object] = nil
                if next(OldSet) == nil then i.ByName[OldKey] = nil end
            end
        end
        local NewSet = i.ByName[NewKey]
        if not NewSet then NewSet = {}; i.ByName[NewKey] = NewSet end
        NewSet[Object] = true
        i.NameByObject[Object] = NewKey
    end
    local function Add(Object, WatchName)
        if not Object:IsA("Model") then return end
        ReindexName(Object)
        if WatchName and not i.NameConnections[Object] then
            i.NameConnections[Object] = Object:GetPropertyChangedSignal("Name"):Connect(function()
                if Object.Parent == World.Enemies then ReindexName(Object) end
            end)
        end
    end
    local function Remove(Object)
        local Key = i.NameByObject[Object]
        local Set = Key and i.ByName[Key]
        if Set then
            Set[Object] = nil
            if next(Set) == nil then i.ByName[Key] = nil end
        end
        i.NameByObject[Object] = nil
        local Connection = i.NameConnections[Object]
        if Connection then Connection:Disconnect(); i.NameConnections[Object] = nil end
    end
    for _, Child in ipairs(World.Enemies:GetChildren()) do
        Add(Child, true)
        i.EnemyList[#i.EnemyList + 1] = Child
        i.EnemyLookup[Child] = #i.EnemyList
    end
    for _, Child in ipairs(Services.ReplicatedStorage:GetChildren()) do if Child:IsA("Model") then Add(Child, false) end end
    Core.Connect(Services.ReplicatedStorage.ChildAdded, function(Child) if Child:IsA("Model") then Add(Child, false) end end)
    Core.Connect(Services.ReplicatedStorage.ChildRemoved, Remove)
    Core.Connect(World.Enemies.ChildAdded, function(Child)
        Add(Child, true)
        if not i.EnemyLookup[Child] then
            i.EnemyList[#i.EnemyList + 1] = Child
            i.EnemyLookup[Child] = #i.EnemyList
        end
    end)
    Core.Connect(World.Enemies.ChildRemoved, function(Child)
        Remove(Child)
        local Position = i.EnemyLookup[Child]
        if not Position then return end
        local LastPosition = #i.EnemyList
        local LastChild = i.EnemyList[LastPosition]
        i.EnemyList[Position] = LastChild
        i.EnemyList[LastPosition] = nil
        i.EnemyLookup[Child] = nil
        if LastChild and LastChild ~= Child then i.EnemyLookup[LastChild] = Position end
    end)
    Core.OnUnload(function()
        for Object, Connection in pairs(i.NameConnections) do Connection:Disconnect(); i.NameConnections[Object] = nil end
        table.clear(i.ByName)
        table.clear(i.EnemyList)
        table.clear(i.EnemyLookup)
        table.clear(i.NameByObject)
    end)
    function i.Enemies() return i.EnemyList end

    function i.Candidates(Single)
        local Out, Marked = {}, {}
        local function Take(Name)
            local Set = i.ByName[Name:lower()]
            if Set then for Object in pairs(Set) do if not Marked[Object] then Marked[Object] = true; Out[#Out + 1] = Object end end end
        end
        if type(Single) == "string" then
            Take(Single)
        elseif type(Single) == "table" then
            for Key, Item in next, Single do
                if Item == true and type(Key) == "string" then
                    Take(Key)
                elseif type(Item) == "string" then
                    Take(Item)
                end
            end
        end
        return Out
    end

    return i
end
