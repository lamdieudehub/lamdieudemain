return function(Link)
    local SetUIIdentity, Core, Jobs, Use, Settings, Module = Link.SetUIIdentity, Link.Core, Link.Jobs, Link.Use, Link.Settings, Link.Module
    local Features = Use("Features")
    local UI = { Handles = {}, Labels = {}, LabelTitles = {}, Building = true }
    local Pending, PendingOrder = {}, {}
    function UI.Apply(Key, Callback, Value)
        if type(Callback) ~= "function" then return end
        if UI.Building then
            if not Pending[Key] then PendingOrder[#PendingOrder + 1] = Key end
            Pending[Key] = { Callback = Callback, Value = Value }
        else
            Core.Try("cb:" .. Key, Callback, Value)
        end
    end

    function UI.Resume()
        UI.Building = false
        for _, Key in ipairs(PendingOrder) do
            local Item = Pending[Key]
            if Item then
                task.spawn(function() if not Core.Dead and Settings[Key] == Item.Value then Core.Try("cb:" .. Key, Item.Callback, Item.Value) end end)
            end
        end
        table.clear(Pending)
        table.clear(PendingOrder)
    end

    local Window
    local LabelDescriptions = {}
    local VisiblePages, VisibleJobs, WindowConnections = {}, {}, {}
    local function Toggle(Title, Key, Default, Options)
        return { Kind = "Toggle", Title = Title, Key = Key, Default = Default or false, Options = Options or {} }
    end
    local function Dropdown(Title, Key, Default, List, Options)
        return { Kind = "Dropdown", Title = Title, Key = Key, Default = Default, List = List or {}, Options = Options or {} }
    end
    local function Multi(Title, Key, Default, List, Options)
        return { Kind = "Multi", Title = Title, Key = Key, Default = Default, List = List or {}, Options = Options or {} }
    end
    local function Slider(Title, Key, Min, Max, Default, Options)
        return { Kind = "Slider", Title = Title, Key = Key, Min = Min, Max = Max, Default = Default, Options = Options or {} }
    end
    local function Textbox(Title, Key, Options) return { Kind = "Textbox", Title = Title, Key = Key, Options = Options or {} } end
    local function Button(Title, Callback, ...)
        return { Kind = "Button", Title = Title, Callback = Callback, Args = select("#", ...) > 0 and table.pack(...) or nil }
    end
    local function Label(Title, Text, Id) return { Kind = "Label", Title = Title, Text = Text, Id = Id } end
    UI.Toggle, UI.Dropdown, UI.Multi, UI.Slider, UI.Textbox, UI.Button, UI.Label = Toggle, Dropdown, Multi, Slider, Textbox, Button, Label
    local function ResolveDefault(Item)
        local List, Default = Item.List, Item.Default
        if Item.Kind == "Multi" then
            if type(Default) == "table" then return Default end
            if type(Default) == "number" then Default = List[math.clamp(Default, 1, math.max(#List, 1))] end
            return Default ~= nil and { Default } or {}
        end
        if type(Default) == "number" then
            if #List == 0 then return "None" end
            return List[math.clamp(Default, 1, #List)]
        end
        if Default == nil then return List[1] or "None" end
        return Default
    end
    function UI.Seed(Item)
        local Key = Item.Key
        if not Key then return end
        local Saved
        if Item.Options.Save ~= false then Saved = Link.Library.Save:Get(Key, nil) end
        local Value = Saved
        if Value ~= nil and Item.Kind == "Slider" and Key ~= nil then
            local Floor = ({ HealthMob = 0, GunMasteryHP = 0 })[Key]
            if Floor and tonumber(Value) and tonumber(Value) < Floor then Value = Floor end
        end
        if Value == nil then
            if Item.Kind == "Dropdown" or Item.Kind == "Multi" then
                Value = ResolveDefault(Item)
            elseif Item.Kind == "Textbox" then
                Value = Item.Options.Default or ""
            else
                Value = Item.Default
            end
        end
        Settings[Key] = Value
        for _, Sub in ipairs(Item.Options.SubToggles or {}) do
            local SubKey = Sub.Flag
            if SubKey then
                local SubValue = Link.Library.Save:Get(SubKey, nil)
                if SubValue == nil then SubValue = Sub.Default == true end
                Settings[SubKey] = SubValue
            end
        end
    end

    function UI.Set(Key, Value) Link.SetToggle(Key, Value) end

    local Builders = {}
    Builders.Toggle = function(Menu, Item)
        local Key, Options = Item.Key, Item.Options
        local Booting = true
        local SubToggles
        if type(Options.SubToggles) == "table" then
            SubToggles = {}
            for _, Sub in ipairs(Options.SubToggles) do
                local Copy = table.clone(Sub)
                local SubKey, Callback = Copy.Flag, Copy.Callback or Copy[3]
                if SubKey and type(Callback) == "function" then
                    Copy.Callback = function(Value)
                        if UI.Building then Settings[SubKey] = Value end
                        UI.Apply(SubKey, Callback, Value)
                    end
                end
                SubToggles[#SubToggles + 1] = Copy
            end
        end
        local Handle = Menu:AddToggle(Item.Title, Item.Default, function(Value)
            Settings[Key] = Value
            if not UI.Building then
                if not Booting and Options.StopTween and not Value then Link.Tween:StopTween(); Link.Tween:StopBoatTween() end
                if not (Booting and not Value) then Features.Toggled(Key, Value) end
            end
            if Options.Callback and (not Booting or Value) then UI.Apply(Key, Options.Callback, Value) end
        end, {
            Flag = (Options.Save ~= false) and Key or nil,
            Description = Options.Description,
            SubToggles = SubToggles,
            BulkOff = Options.StopTween == true and (Features.List[Key] ~= nil or Features.Loops[Key] ~= nil)
        })
        Booting = false
        if Handle then
            Module.Toggles[Key] = Handle
            if Options.Alias then UI.Handles[Options.Alias] = Handle end
        end
        return Handle
    end
    local function BuildDropdown(Menu, Item)
        local Key, Options = Item.Key, Item.Options
        local InitialSelection = Item.Kind == "Multi" and Options.AllowEmpty and Settings[Key]
        local Booting, Last, Handle = true, nil, nil
        local function OnValue(Value)
            if Options.AtLeastOne and Item.Kind == "Multi" and type(Value) == "table" and #Value == 0 then
                Value = (type(Last) == "table" and #Last > 0) and Last or ResolveDefault(Item)
                task.defer(function() if Handle and Handle.Set then Handle.Set(Value, false) end end)
            else
                Last = Value
            end
            Settings[Key] = Value
            if not Booting and Options.Callback then UI.Apply(Key, Options.Callback, Value) end
        end
        local List = Item.List
        if type(List) == "table" and #List <= 1 and Options.Refresh then
            local ok, Fresh = pcall(Options.Refresh)
            if ok and type(Fresh) == "table" and #Fresh > 1 then List = Fresh end
        end
        Handle = Menu:AddDropdown(Item.Title, Item.Kind == "Multi" and ResolveDefault(Item) or Item.Default, List,
            OnValue, { Flag = (Options.Save ~= false) and Key or nil, Multi = Item.Kind == "Multi" })
        if Handle and Handle.Set and type(InitialSelection) == "table" then Handle.Set(InitialSelection) end
        Booting = false
        if Handle and Options.Alias then UI.Handles[Options.Alias] = Handle end
        return Handle
    end
    Builders.Dropdown = BuildDropdown
    Builders.Multi = BuildDropdown
    Builders.Slider = function(Menu, Item)
        local Key, Options = Item.Key, Item.Options
        if not Options.DynamicMax then
            local Booting = true
            local Handle = Menu:AddSlider(Item.Title, Item.Min, Item.Max, Item.Default, function(Value)
                Settings[Key] = Value
                if Options.Callback and (not Booting or Value ~= Item.Default) then UI.Apply(Key, Options.Callback, Value) end
            end, { Flag = (Options.Save ~= false) and Key or nil, Step = Options.Step })
            Booting = false
            return Handle
        end
        local Handle, CurrentMax
        local function Build()
            local Max = Options.DynamicMax()
            CurrentMax = Max
            local Value = math.clamp(tonumber(Settings[Key]) or Item.Default, Item.Min, Max)
            Settings[Key] = Value
            local Booting = true
            Handle = Menu:AddSlider(Item.Title, Item.Min, Max, Value, function(NewValue)
                Settings[Key] = NewValue
                if Options.Callback and (not Booting or NewValue ~= Value) then UI.Apply(Key, Options.Callback, NewValue) end
            end, { Flag = (Options.Save ~= false) and Key or nil, Step = Options.Step })
            Booting = false
        end
        Build()
        UI.DynamicSliderRefreshers = UI.DynamicSliderRefreshers or {}
        UI.DynamicSliderRefreshers[Key] = function()
            if Options.DynamicMax() == CurrentMax then return end
            local Parent, Order, Marker = Handle and Handle.Frame and Handle.Frame.Parent, {}, {}
            if Parent then
                for Index, Child in ipairs(Parent:GetChildren()) do
                    if Child:IsA("GuiObject") then Order[#Order + 1] = { Object = Child == Handle.Frame and Marker or
                        Child, Y = Child.AbsolutePosition.Y, Index = Index, Layout = Child.LayoutOrder } end
                end
                table.sort(Order, function(A, B) return math.abs(A.Y - B.Y) > 0.5 and A.Y < B.Y or (A.Layout == B.Layout and A.Index < B.Index or A.Layout < B.Layout) end)
            end
            if Handle and Handle.Frame then Handle.Frame:Destroy() end
            Build()
            if Parent then
                for i, Entry in ipairs(Order) do
                    local Child = Entry.Object == Marker and Handle.Frame or Entry.Object
                    if Child and Child.Parent == Parent then Child.LayoutOrder = i end
                end
            end
        end
        return Handle
    end
    function UI.RefreshDynamicSlider(Key)
        local Refresh = UI.DynamicSliderRefreshers and UI.DynamicSliderRefreshers[Key]
        if Refresh then Refresh() end
    end

    Builders.Textbox = function(Menu, Item)
        local Key, Options = Item.Key, Item.Options
        return Menu:AddTextbox(Item.Title, function(Value)
            Settings[Key] = Value
            if Options.Callback then UI.Apply(Key, Options.Callback, Value) end
        end, Options.ConfirmText, { Flag = (Options.Save ~= false) and Key or nil })
    end
    Builders.Button = function(Menu, Item)
        return Menu:AddButton(Item.Title, function()
            if Item.Args then
                Core.Try("button:" .. Item.Title, Item.Callback, table.unpack(Item.Args, 1, Item.Args.n))
            else
                Core.Try("button:" .. Item.Title, Item.Callback)
            end
        end)
    end
    Builders.ServerBrowser = function(Menu, Item)
        local Browser = Menu:AddServerBrowser(Item.Config or {})
        if Browser and Item.Alias then UI.Handles[Item.Alias] = Browser end
        if Browser and Browser.Refresh then Browser:Refresh() end
        return Browser
    end
    Builders.Label = function(Menu, Item)
        local Text = Item.Text or ""
        local Handle = Menu:AddLabel(Item.Title, Text)
        if Item.Id then
            UI.Labels[Item.Id] = Handle; UI.LabelTitles[Item.Id] = Item.Title; LabelDescriptions[Item.Id] = { Handle = Handle, Text = Text }
        end
        return Handle
    end
    function UI.RefreshLabel(Id, Description)
        if Core.Dead then return false end
        local Handle = UI.Labels[Id]
        if not Handle then return false end
        local Text = Description or ""
        local Previous = LabelDescriptions[Id]
        if Previous and Previous.Handle == Handle and Previous.Text == Text then return false end
        SetUIIdentity()
        Handle:RefreshDesc(Description)
        if Previous then Previous.Handle, Previous.Text = Handle, Text else LabelDescriptions[Id] = { Handle = Handle, Text = Text } end
        return true
    end

    function UI.RefreshLabelTitle(Id, Title)
        local Handle = UI.Labels[Id]
        if Core.Dead or not Handle or UI.LabelTitles[Id] == Title then return false end
        SetUIIdentity()
        local Ok = pcall(function() Handle:RefreshTitle(Title) end)
        if Ok then UI.LabelTitles[Id] = Title end
        return Ok
    end

    function UI.BuildItem(Menu, Item)
        local Build = Builders[Item.Kind]
        if Build then
            local o, r = pcall(Build, Menu, Item)
            if not o then Core.LogFault("ui:" .. tostring(Item.Title), r) end
        end
    end

    local function CheckWindowVisible() return Window ~= nil and not Core.Dead and Window.Body.Visible and Window.MainContainer.Visible end
    local function SyncPage(Page, Group, WindowVisible)
        local Enabled = WindowVisible and Page.Visible and true or false
        for Name, Job in pairs(Group.Jobs) do Jobs.Set(Name, Enabled, Job.Interval, Job.Callback) end
    end
    local function SyncVisibleJobs()
        local WindowVisible = CheckWindowVisible()
        for Page, Group in pairs(VisiblePages) do SyncPage(Page, Group, WindowVisible) end
    end
    function UI.VisibleJob(Tab, Id, Interval, Callback)
        if Core.Dead then return end
        local Page, Name = Tab.ScrollFrame, "ui:" .. Id
        local Previous = VisibleJobs[Name]
        if Previous then
            Jobs.Stop(Name)
            local OldGroup = VisiblePages[Previous.Page]
            OldGroup.Jobs[Name] = nil
            if Previous.Page ~= Page and next(OldGroup.Jobs) == nil then
                OldGroup.Connection:Disconnect()
                VisiblePages[Previous.Page] = nil
            end
        end
        local Group = VisiblePages[Page]
        if not Group then
            Group = { Jobs = {} }
            VisiblePages[Page] = Group
            Group.Connection = Core.Connect(Page:GetPropertyChangedSignal("Visible"), function() SyncPage(Page, Group, CheckWindowVisible()) end)
        end
        local Job = { Page = Page, Interval = Interval, Callback = Callback }
        Group.Jobs[Name], VisibleJobs[Name] = Job, Job
        SyncPage(Page, Group, CheckWindowVisible())
    end

    function UI.SetWindow(NewWindow)
        if Window == NewWindow then return SyncVisibleJobs() end
        for _, Connection in ipairs(WindowConnections) do Connection:Disconnect() end
        table.clear(WindowConnections)
        Window = NewWindow
        Module.Library = NewWindow and NewWindow.Library
        if Window and not Core.Dead then
            WindowConnections[1] = Core.Connect(Window.Body:GetPropertyChangedSignal("Visible"), SyncVisibleJobs)
            WindowConnections[2] = Core.Connect(Window.MainContainer:GetPropertyChangedSignal("Visible"), SyncVisibleJobs)
        end
        SyncVisibleJobs()
    end

    Core.OnUnload(function()
        for Name in pairs(VisibleJobs) do Jobs.Stop(Name) end
        for _, Group in pairs(VisiblePages) do Group.Connection:Disconnect() end
        for _, Connection in ipairs(WindowConnections) do Connection:Disconnect() end
        table.clear(VisiblePages)
        table.clear(VisibleJobs)
        table.clear(WindowConnections)
        table.clear(LabelDescriptions)
        Window = nil
    end)
    function UI.Window() return Window end

    return UI
end
