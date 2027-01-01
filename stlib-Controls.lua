local Library = ...
local Services = Library.Services
local Motor = Library.Motor
local Theme = Library.Theme
local Helpers = Library.Helpers
local Kit = Library.Kit
local Shared = Library.Shared
local Header = Library.Header
local Tabs = Library.Tabs
local Corner, Dummy, New, Rgb = Shared.Corner, Shared.Dummy, Shared.New, Shared.Rgb
local Stroke = Shared.Stroke
local LivePalette, RegisterTranslatable, Tlabel, TranslatedText = Library.Translate.LivePalette, Library.Translate.RegisterTranslatable, Library.Translate.Tlabel, Library.Translate.TranslatedText
local MenuMT = Library.Window.MenuMT

function MenuMT:BuildServerHeader(Config: any, Window: any)
    local Columns = Config.Columns or {
        { Key = "Event", Title = "Event" },
        { Key = "Item", Title = "Item" },
        { Key = "Players", Title = "Players" },
        { Key = "Seen", Title = "Seen" },
        { Key = "Job", Title = "Job" },
    }
    local Count = math.max(1, #Columns)
    local Height = math.max(220, tonumber(Config.Height) or 360)
    local Frame = Kit.Card(Window, self.InnerSection, { Name = "ServerBrowser", Height = Height, Clip = true })
    Window:RegisterSearchable(Frame, Config.Title or "Server Browser", self, UDim2.fromOffset(18, 19))
    Kit.Text(Window, Config.Title or "Server Browser", "Head", {
        Position = UDim2.fromOffset(40, 8), Size = UDim2.new(1, -52, 0, 22), Parent = Frame, ZIndex = 3,
    })
    local Status = Kit.Text(Window, "", "Sub", {
        Name = "ServerStatus", Position = UDim2.fromOffset(12, 33),
        Size = UDim2.new(1, -108, 0, 18), Truncate = true, Parent = Frame, ZIndex = 3,
    })
    return Columns, Count, Frame, Status
end

function MenuMT:BuildServerList(Config: any, Window: any, Palette: any, Columns: any, Count: number, Frame: GuiObject)
    local Refresh = New("TextButton", {
        Name = "Refresh", BackgroundColor3 = Palette.Tile, BorderSizePixel = 0,
        Position = UDim2.new(1, -92, 0, 27), Size = UDim2.fromOffset(80, 28),
        Text = Config.RefreshText or "Refresh", TextColor3 = Palette.Text, Font = Enum.Font.GothamBold,
        TextSize = 12, AutoButtonColor = false, ZIndex = 3, Children = { Corner(8) },
    }, Frame)
    RegisterTranslatable(Refresh, Config.RefreshText or "Refresh")
    local Search = New("TextBox", {
        Name = "ServerFilter", BackgroundColor3 = Palette.Well, BorderSizePixel = 0,
        Position = UDim2.fromOffset(12, 60), Size = UDim2.new(1, -24, 0, 36),
        Text = "", PlaceholderText = Config.Placeholder or "Filter servers...", ClearTextOnFocus = false,
        Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = Palette.Text, PlaceholderColor3 = Palette.Mute,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
        Children = { Corner(8), New("UIPadding", { PaddingLeft = UDim.new(0, 12) }) },
    }, Frame)
    local HeaderRow = New("Frame", {
        Name = "ServerHeader", BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(12, 102), Size = UDim2.new(1, -24, 0, 25), ZIndex = 2,
    }, Frame)
    local Usable = 0.78
    for k, v in ipairs(Columns) do
        Kit.Text(Window, tostring(v.Title or v.Key or ""), "Cap", {
            Position = UDim2.new((k - 1) * Usable / Count, 8, 0, 0),
            Size = UDim2.new(Usable / Count, -8, 1, 0), Truncate = true, Parent = HeaderRow, ZIndex = 3,
        })
    end
    local List = New("ScrollingFrame", {
        Name = "ServerRows", BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(12, 129), Size = UDim2.new(1, -24, 1, -141),
        CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.None,
        ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 3, ZIndex = 2,
    }, Frame)
    return Refresh, Search, Usable, List
end

function MenuMT:AddServerBrowser(Config: any)
    Config = type(Config) == "table" and Config or {}
    local Window = self.Window
    local Palette = Window:Theme()
    local Columns, Count, Frame, Status = self:BuildServerHeader(Config, Window)
    local Refresh, Search, Usable, List = self:BuildServerList(Config, Window, Palette, Columns, Count, Frame)
    local Empty = Kit.Text(Window, "", "Sub", {
        Name = "ServerEmpty", Position = UDim2.new(0, 18, 0, 150), Size = UDim2.new(1, -36, 0, 50),
        Wrapped = true, Align = Enum.TextXAlignment.Center, Parent = Frame, ZIndex = 3,
    })
    local Browser = { Frame = Frame, SearchBox = Search, Rows = {}, OnJoin = Config.OnJoin, OnRefresh = Config.OnRefresh }
    local Drawn = {}
    local Revision, Destroyed, Loading, Joining, RefreshError, JoinError = 0, false, false, nil, false, false
    local MaxRows = math.max(1, math.floor(tonumber(Config.MaxRows) or 100))
    local function Render()
        if Destroyed or not Frame.Parent then return end
        for _, v in ipairs(Drawn) do v:Destroy() end
        Drawn = {}
        local Query = string.lower(Search.Text or "")
        local Visible, Matched = 0, 0
        for _, v in ipairs(Browser.Rows) do
            if type(v) == "table" then
                local Parts = {}
                for k, n in ipairs(Columns) do
                    local Value = v[n.Key]
                    Parts[k] = Value == nil and "" or tostring(Value)
                end
                if Query == "" or string.find(string.lower(table.concat(Parts, " ")), Query, 1, true) then
                    Matched +=  1
                    if Visible < MaxRows then
                        local Index = Visible
                        Visible +=  1
                        local Row = New("Frame", {
                            Name = "ServerRow", BackgroundColor3 = Palette.Well, BorderSizePixel = 0,
                            Position = UDim2.fromOffset(0, Index * 48), Size = UDim2.new(1, -4, 0, 42), ZIndex = 2,
                            Children = { Corner(8) },
                        }, List)
                        Drawn[#Drawn + 1] = Row
                        for k, n in ipairs(Parts) do
                            Kit.Plain(Window, n, "Small", {
                                Position = UDim2.new((k - 1) * Usable / Count, 8, 0, 0),
                                Size = UDim2.new(Usable / Count, -8, 1, 0), Truncate = true, Parent = Row, ZIndex = 3,
                            })
                        end
                        local Join = New("TextButton", {
                            Name = "Join", BackgroundColor3 = Palette.Accent, BorderSizePixel = 0,
                            Position = UDim2.new(Usable, 2, 0, 5), Size = UDim2.new(1 - Usable, -8, 0, 32),
                            Text = Joining == v and "Joining..." or (Config.JoinText or "Join"), TextColor3 = Palette.OnAccent,
                            Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, ZIndex = 3,
                            Children = { Corner(7) },
                        }, Row)
                        RegisterTranslatable(Join, Join.Text)
                        Kit.Ripple(Join)
                        Join.Activated:Connect(function()
                            if Destroyed or Joining or type(Browser.OnJoin) ~= "function" then return end
                            Joining, JoinError = v, false
                            Render()
                            task.spawn(function()
                                local Passed, Result = pcall(Browser.OnJoin, v)
                                if not Passed then warn("[Server Browser Join] " .. tostring(Result)) end
                                JoinError = not Passed or Result == false
                                Joining = nil
                                if not Destroyed and Frame.Parent then Render() end
                            end)
                        end)
                    end
                end
            end
        end
        List.CanvasSize = UDim2.fromOffset(0, Visible * 48)
        local Summary = Loading and "Refreshing servers..." or (RefreshError and "Refresh failed. Try again." or (JoinError and "Join failed. Try again." or string.format("%d / %d servers", Visible, #Browser.Rows)))
        if not Loading and not RefreshError and not JoinError and Matched > Visible then Summary = string.format("%d / %d matches", Visible, Matched) end
        TranslatedText(Status, Summary)
        Empty.Visible = Visible == 0
        if Visible == 0 then
            TranslatedText(Empty, Loading and "Looking for servers..." or (RefreshError and "Could not refresh servers. Try again." or (Query ~= "" and "No servers match your search." or "No servers available yet. Refresh to check for servers.")))
        end
        TranslatedText(Refresh, Loading and "Loading..." or (Config.RefreshText or "Refresh"))
    end
    function Browser:SetRows(Rows: any)
        if Destroyed then return end
        Revision +=  1
        Loading, RefreshError, JoinError = false, false, false
        self.Rows = type(Rows) == "table" and Rows or {}
        Render()
    end
    function Browser:Refresh()
        if Destroyed or type(self.OnRefresh) ~= "function" then return end
        Revision +=  1
        local RequestRevision = Revision
        Loading, RefreshError = true, false
        Render()
        task.spawn(function()
            local Passed, Rows = pcall(self.OnRefresh, self)
            if Destroyed or not Frame.Parent or Revision ~= RequestRevision then return end
            Loading = false
            if not Passed then
                RefreshError = true
                warn("[Server Browser Refresh] " .. tostring(Rows))
                Render()
            elseif type(Rows) == "table" then self:SetRows(Rows)
            else Render() end
        end)
    end
    function Browser:Destroy()
        if Destroyed then return end
        Destroyed = true
        Revision +=  1
        Frame:Destroy()
    end
    Refresh.Activated:Connect(function() Browser:Refresh() end)
    Search:GetPropertyChangedSignal("Text"):Connect(Render)
    Browser:SetRows(Config.Rows)
    return Browser
end

MenuMT.addServerBrowser = MenuMT.AddServerBrowser

function MenuMT:addButton(Title: any, Callback: ((...any) -> ...any)?, Options: any)
    if type(Title) == "table" then
        local Config = Title
        Title = Config.Name or Config.Title or Config.Text or "Button"
        Callback = Config.Callback or Config.Function or Callback
        Options = Config
    end
    Options = Options or {}
    Callback = Callback or function() end
    if not Shared:CheckCondition(Options.Condition) then return Dummy end
    local Window = self.Window
    local Palette = Window:Theme()
    local IconId = Tabs:ResolveIcon(Options.Icon)
    local MainButton = Kit.Card(Window, self.InnerSection, {
        Button = true, Name = "Button", Height = IconId ~= "" and 58 or 48, Auto = type(Options.Description or Options.Desc) == "string" and (Options.Description or Options.Desc) ~= "",
    })
    Window:RegisterSearchable(MainButton, Title, self)
    local Left = 16
    if IconId ~= "" then
        Kit.IconTile(Window, MainButton, IconId, 36, { Anchor = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) })
        Left = 62
    end
    Kit.CardText(Window, MainButton, Title, Options.Description or Options.Desc, { Left = Left, Right = 52 })
    local Arrow = Kit.Icon(MainButton, Kit.Icons.right, 16, Palette.AccentLight, {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), ZIndex = 3,
    })
    Kit.Ripple(MainButton)
    MainButton.MouseEnter:Connect(function()
        Motor.Tween(Arrow, { Position = UDim2.new(1, -12, 0.5, 0) }, 0.2, "Quint.Out")
    end)
    MainButton.MouseLeave:Connect(function()
        Motor.Tween(Arrow, { Position = UDim2.new(1, -16, 0.5, 0) }, 0.24, "Quint.Out")
    end)
    MainButton.Activated:Connect(function()
        Window:BumpAction()
        Motor.Tween(Arrow, { Position = UDim2.new(1, -7, 0.5, 0) }, 0.08, "Quad.Out", function()
            Motor.Tween(Arrow, { Position = UDim2.new(1, -12, 0.5, 0) }, 0.2, "Back.Out")
        end)
        pcall(Callback)
    end)
    return MainButton
end

function MenuMT:addToggle(Title: any, Default: any, Callback: ((...any) -> ...any)?, Options: { [string]: any }?)
    if type(Title) == "table" then
        local Config = Title
        Title = Config.Name or Config.Title or Config.Text or "Toggle"
        Default = (Config.Default ~= nil and Config.Default) or (Config.Value ~= nil and Config.Value) or Default
        Callback = Config.Callback or Config.Function or Callback
        Options = Config
    end
    Options = Options or {}
    Callback = Callback or function() end
    Default = Default or false
    if not Shared:CheckCondition(Options.Condition) then return Dummy end
    local Window = self.Window
    local Savekey = Options.Flag or Options.SaveKey or Options.savekey
    local Saved = Tabs:ResolveSave(self, Savekey)
    if Saved ~= nil then Default = Saved end
    local ToggleState = Default
    local Description = Options.Description or Options.Desc
    local IconId = Tabs:ResolveIcon(Options.Icon)
    local Row = Kit.ToggleRow(Window, self.InnerSection, {
        Name = "Toggle", Title = Title, Description = Description, Icon = IconId ~= "" and IconId or nil, State = ToggleState,
    })
    local ToggleFrame, Switch = Row.Frame, Row.Switch
    local Entry = Window:RegisterSearchable(ToggleFrame, Title, self)
    local SubFrames = {}
    local function UpdateSubVisibility()
        for _, v in ipairs(SubFrames) do
            if v.Optional then v.Frame.Visible = ToggleState end
            if v.SetInteractable then v.SetInteractable(ToggleState) end
        end
    end
    local function UpdateToggle(FireCallback: boolean, Animate: boolean)
        Switch.Set(ToggleState, Animate)
        if Savekey then Window.Save:ElementSave(Savekey, ToggleState) end
        if FireCallback ~= false then pcall(Callback, ToggleState) end
        UpdateSubVisibility()
        Window:ActiveChanged()
    end
    Tabs:RegisterControl(self, Savekey, {
        Type = "Toggle", Default = Default,
        Set = function(State, FireCallback: boolean)
            ToggleState = State == true
            UpdateToggle(FireCallback)
        end,
        Get = function() return ToggleState end,
    })
    local SubList = Options.SubToggles or Options.subtoggles
    local SubCount = (type(SubList) == "table") and #SubList or 0
    Window:TrackActive({
        Title = Title, Entry = Entry, BulkOff = Options.BulkOff ~= false,
        Multi = SubCount > 0, SubCount = SubCount,
        Get = function() return ToggleState end,
        Set = function(Enabled: boolean)
            ToggleState = Enabled == true
            UpdateToggle()
        end,
    })
    UpdateToggle(nil, false)
    ToggleFrame.Activated:Connect(function()
        Window:BumpAction()
        ToggleState = not ToggleState
        UpdateToggle()
    end)
    local Subtoggles = Options.SubToggles or Options.subtoggles
    if type(Subtoggles) == "table" then
        local OriginName = Savekey or Title:lower():gsub("%s+", "")
        for k, v in ipairs(Subtoggles) do
            local SubTitle = v.Title or v[1] or "Sub Toggle"
            local SubDefault = v.Default or v[2] or false
            local SubCallback = v.Callback or v[3] or function() end
            local SubSaveKey = v.Flag or v.SaveKey or v.savekey or (OriginName .. "_sub" .. k)
            local IsOptional = v.Optional == true
            local SubSaved = Tabs:ResolveSave(self, SubSaveKey)
            if SubSaved ~= nil then SubDefault = SubSaved end
            local Holder = New("Frame", {
                Name = "SubToggleHolder", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y, Visible = not IsOptional or ToggleState,
                Children = { Helpers.Padding(0, 0, 4, 16) },
            }, self.InnerSection)
            local SubRow = Kit.ToggleRow(Window, Holder, {
                Name = "SubToggle", Title = SubTitle, State = SubDefault, Visible = not IsOptional or ToggleState, Height = 48,
            })
            local SubFrame, SubSwitch = SubRow.Frame, SubRow.Switch
            SubFrame:GetPropertyChangedSignal("Visible"):Connect(function() Holder.Visible = SubFrame.Visible end)
            SubFrame.Active = ToggleState
            Window:RegisterSearchable(SubFrame, SubTitle .. " (" .. Title .. ")", self)
            local SubState = SubDefault
            local function UpdateSub(FireCallback: boolean, Animate: boolean)
                SubSwitch.Set(SubState, Animate)
                Window.Save:ElementSave(SubSaveKey, SubState)
                if FireCallback ~= false then pcall(SubCallback, SubState) end
            end
            Tabs:RegisterControl(self, SubSaveKey, {
                Type = "SubToggle", Default = v.Default or v[2] or false,
                Set = function(State, FireCallback: boolean)
                    SubState = State == true
                    UpdateSub(FireCallback)
                end,
                Get = function() return SubState end,
            })
            local function SetInteractable(Enabled: any, Animate: boolean)
                SubFrame.Active = Enabled
                SubRow.SetEnabled(Enabled, Animate)
            end
            SubFrame.Activated:Connect(function()
                if not ToggleState then return end
                Window:BumpAction()
                SubState = not SubState
                UpdateSub()
            end)
            UpdateSub(nil, false)
            SetInteractable(ToggleState, false)
            table.insert(SubFrames, { Frame = SubFrame, Optional = IsOptional, SetInteractable = SetInteractable })
        end
    end
    return {
        Update = function(State) ToggleState = State UpdateToggle() end,
        Get = function() return ToggleState end,
        Frame = ToggleFrame,
    }
end

function MenuMT:addSlider(Title: any, Min: any, Max: any, Default: any, Callback: ((...any) -> ...any)?, Options: { [string]: any }?)
    if type(Title) == "table" then
        local Config = Title
        Title = Config.Name or Config.Title or Config.Text or "Slider"
        Min = Config.Min or Config.Minimum or Min
        Max = Config.Max or Config.Maximum or Max
        Default = (Config.Default ~= nil and Config.Default) or (Config.Value ~= nil and Config.Value) or Default
        Callback = Config.Callback or Config.Function or Callback
        Options = Config
    end
    Options = Options or {}
    Callback = Callback or function() end
    Min = Min or 0
    Max = Max or 100
    local Step = Options.Step or Options.Increment or Options.Precise or 1
    if not Shared:CheckCondition(Options.Condition) then return Dummy end
    local Savekey = Options.Flag or Options.SaveKey or Options.savekey
    local Saved = Tabs:ResolveSave(self, Savekey)
    if Saved ~= nil then Default = Saved end
    Default = math.clamp(Default or Min, Min, Max)
    local StepStr = tostring(Step)
    local Decimal = select(2, StepStr:find("%.")) and #StepStr - StepStr:find("%.") or 0
    local FormatString = "%." .. Decimal .. "f"
    local Span = math.max(Max - Min, 1e-9)
    local function Round(Value: any) return math.floor(Value / Step + 0.5) * Step end
    local Window = self.Window
    local Interface, Shown
    Interface = Kit.Slider(Window, self.InnerSection, {
        Name = "Slider", Title = Title, Text = string.format(FormatString, Default), Ratio = (Default - Min) / Span,
        OnInput = function(Ratio: number, Final)
            local Value = Round(Min + (Max - Min) * Ratio)
            if not Final and Value ~= Shown then Interface.Set(Value, false) end
        end,
    })
    local SliderFrame, ValueCount = Interface.Frame, Interface.Value
    Window:RegisterSearchable(SliderFrame, Title, self)
    local function SetSlider(Value: any, Animate: boolean, FireCallback: boolean)
        Shown = Value
        Interface.Show((Value - Min) / Span, Animate)
        Interface.SetValueText(string.format(FormatString, Value), true)
        if Savekey then Window.Save:ElementSave(Savekey, Value) end
        if FireCallback ~= false then pcall(Callback, Value) end
    end
    Interface.Set = SetSlider
    SetSlider(Default, false)
    ValueCount.FocusLost:Connect(function()
        local Value = tonumber(ValueCount.Text)
        if Value then SetSlider(Round(math.clamp(Value, Min, Max)), true)
        else SetSlider(Default, true) end
    end)
    Tabs:RegisterControl(self, Savekey, {
        Type = "Slider", Default = Default,
        Set = function(Value, FireCallback: boolean)
            Value = tonumber(Value) or Default
            Value = math.clamp(Value, Min, Max)
            SetSlider(Value, true, FireCallback)
        end,
        Get = function() return tonumber(ValueCount.Text) or Default end,
    })
    return {
        Set = function(Value) SetSlider(Round(math.clamp(Value, Min, Max)), true) end,
        Get = function() return tonumber(ValueCount.Text) or Default end,
        Frame = SliderFrame,
    }
end

function MenuMT:BuildRowPainter(Multimode: any, Window: any, Selected: any)
    local function PaintRow(Row: GuiObject, Animate: boolean)
        local Palette = Window:Theme()
        local Chosen = Selected(Row.Index)
        local Fill = {
            BackgroundColor3 = Chosen and Palette.AccentSoft or Palette.Tile,
            BackgroundTransparency = Chosen and (Multimode and 0.5 or 0.68) or 1,
        }
        local Text = { TextColor3 = Chosen and Palette.Text or Palette.SubText }
        local CheckBadge = Row.CheckBadge and {
            BackgroundColor3 = Palette.AccentSoft,
            BackgroundTransparency = Chosen and 0.55 or 1,
        }
        local CheckBadgeStroke = Row.CheckBadgeStroke and {
            Color = Palette.AccentLight,
            Transparency = Chosen and 0.6 or 1,
        }
        Row.Label.Font = Chosen and Enum.Font.GothamBold or Enum.Font.GothamMedium
        local BoxFill = Row.BoxFill and {
            BackgroundColor3 = Chosen and Palette.Accent or Palette.Well,
            BackgroundTransparency = Chosen and 0 or 1,
        }
        local BoxStroke = Row.BoxStroke and {
            Color = Chosen and Palette.AccentLight or Palette.Line,
            Transparency = Chosen and 0.08 or 0.24,
        }
        if Animate == false then
            Motor.Set(Row.Item, Fill)
            Motor.Set(Row.Label, Text)
            if BoxFill then Motor.Set(Row.BoxFill, BoxFill) end
            if BoxStroke then Motor.Set(Row.BoxStroke, BoxStroke) end
            if CheckBadge then Motor.Set(Row.CheckBadge, CheckBadge) end
            if CheckBadgeStroke then Motor.Set(Row.CheckBadgeStroke, CheckBadgeStroke) end
        else
            Motor.Tween(Row.Item, Fill, 0.14, "Quad.Out")
            Motor.Tween(Row.Label, Text, 0.14, "Quad.Out")
            if BoxFill then Motor.Tween(Row.BoxFill, BoxFill, 0.14, "Quad.Out") end
            if BoxStroke then Motor.Tween(Row.BoxStroke, BoxStroke, 0.14, "Quad.Out") end
            if CheckBadge then Motor.Tween(Row.CheckBadge, CheckBadge, 0.14, "Quad.Out") end
            if CheckBadgeStroke then Motor.Tween(Row.CheckBadgeStroke, CheckBadgeStroke, 0.14, "Quad.Out") end
        end
        if Row.CheckBadge then Row.CheckBadge.Visible = Chosen end
        if Row.BoxFill then Row.BoxFill.Visible = true end
        if Row.Box then Row.Check.ImageColor3 = Palette.OnAccent end
        if Row.Check.Visible ~= Chosen then
            Row.Check.Visible = Chosen
            if Chosen and Animate ~= false then
                local Full = Row.Check.Size
                Row.Check.Size = UDim2.fromOffset(6, 6)
                Motor.Tween(Row.Check, { Size = Full }, 0.22, "Back.Out")
            end
        end
    end
    return PaintRow
end

function MenuMT:addDropdown(Title: any, Default: any, Options: any, Callback: ((...any) -> ...any)?, Settings: { [string]: any }?)
    if type(Title) == "table" then
        local Config = Title
        Title = Config.Name or Config.Title or Config.Text or "Dropdown"
        Default = (Config.Default ~= nil and Config.Default) or (Config.Value ~= nil and Config.Value) or Default
        Options = Config.Options or Config.Values or Options
        Callback = Config.Callback or Config.Function or Callback
        Settings = Config
    end
    Settings = Settings or {}
    Default = Default or 1
    Options = Options or {}
    Callback = Callback or function() end
    local OptionIndex = {}
    local function RebuildOptionIndex()
        table.clear(OptionIndex)
        for k, v in ipairs(Options) do
            local ValueType = type(v)
            if ValueType == "string" or ValueType == "boolean" or (ValueType == "number" and v == v) then
                if OptionIndex[v] == nil then OptionIndex[v] = k end
            end
        end
    end
    local function FindOption(Value: any)
        local ValueType = type(Value)
        if ValueType == "string" or ValueType == "boolean" or (ValueType == "number" and Value == Value) then
            local Indexed = OptionIndex[Value]
            if Indexed and Options[Indexed] == Value then return Indexed end
        end
        local Found = table.find(Options, Value)
        if Found then RebuildOptionIndex() end
        return Found
    end
    RebuildOptionIndex()
    local Multimode = Settings.Multi or Settings.Multimode or Settings.multimode or false
    if not Shared:CheckCondition(Settings.Condition) then return Dummy end
    local Savekey = Settings.Flag or Settings.SaveKey or Settings.savekey
    local Saved = Tabs:ResolveSave(self, Savekey)
    if Saved ~= nil then Default = Saved end
    local SelectedIndices, SelectedIndexSet = {}, {}
    local function AddIndex(Index: any)
        if not SelectedIndexSet[Index] then
            SelectedIndexSet[Index] = true
            table.insert(SelectedIndices, Index)
        end
    end
    local function RemoveIndex(Index: any)
        if not SelectedIndexSet[Index] then return end
        SelectedIndexSet[Index] = nil
        for k, v in ipairs(SelectedIndices) do
            if v == Index then table.remove(SelectedIndices, k) return end
        end
    end
    local function ClearSelection()
        table.clear(SelectedIndices)
        table.clear(SelectedIndexSet)
    end
    local function SelectedValues()
        local Table = {}
        for _, v in ipairs(SelectedIndices) do Table[#Table + 1] = Options[v] end
        return Table
    end
    local function FormatSelection(Selected: any, Limit: number?)
        Limit = Limit or 2
        if #Selected == 0 then return "None"
        elseif #Selected <= Limit then return table.concat(Selected, ", ")
        else
            local Shown = {}
            for i = 1, Limit do Shown[i] = Selected[i] end
            return table.concat(Shown, ", ") .. "  +" .. (#Selected - Limit)
        end
    end
    local function SetAdd(Value: any)
        if #Options < 1 then return end
        local Index = type(Value) == "number" and math.clamp(Value, 1, #Options)
            or type(Value) == "string" and FindOption(Value)
        if Index then AddIndex(Index) end
    end
    local function InitializeSelection()
        if Multimode then
            if typeof(Default) == "table" then
                for _, v in ipairs(Default) do SetAdd(v) end
            else
                SetAdd(Default)
            end
        else
            SetAdd(Default)
        end
        if #SelectedIndices == 0 and #Options > 0 then AddIndex(1) end
    end
    InitializeSelection()
    local Window = self.Window
    local Palette = Window:Theme()
    local Head, Row, Gap, DialogWidth, DialogHeight = 50, 38, 2, 380, 460
    local DropdownFrame = Kit.Card(Window, self.InnerSection, { Name = "DropdownCard", Height = Head })
    local HeaderRow = New("TextButton", {
        Name = "Dropdown", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
        Size = UDim2.new(1, 0, 0, Head), ZIndex = 2, Children = { Corner(Theme.Radius.Card) },
    }, DropdownFrame)
    Window:RegisterSearchable(DropdownFrame, Title, self)
    local function Summary()
        if Multimode then return FormatSelection(SelectedValues(), 2) end
        return Options[SelectedIndices[1]] or "None"
    end
    Kit.Text(Window, Title, "Head", {
        Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -206, 1, 0), Truncate = true, ZIndex = 3, Parent = HeaderRow,
    })
    local SelectedBox = Kit.ChipBox(Window, HeaderRow, {
        Name = "SelectedBox", Anchor = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(158, 30),
    })
    local SelectedText = Helpers.Label(Summary(), {
        Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -38, 1, 0), Font = Enum.Font.GothamBold,
        TextSize = 13, Color = Palette.AccentLight, Truncate = true, ZIndex = 4, Parent = SelectedBox,
    })
    Kit.Icon(SelectedBox, Kit.Icons.chevrons, 14, Palette.SubText, {
        Name = "Chevron", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), ZIndex = 4,
    })
    local Searchable = Settings.Search == true or (Settings.Search ~= false and #Options > 7)
    local Rows, RowsDirty = {}, true
    local SearchBox, List, Empty
    local FilterText = ""
    local OpenDlg, CloseDlg, IsDlgOpen
    local CloseCallback = function() end
    local function Selected(Index: any): boolean return SelectedIndexSet[Index] == true end
    local function ListMax()
        local Avail = math.min(DialogHeight, math.max(Window.BaseH - 24, 240))
        return math.max(Row * 3, Avail - 111 - (Searchable and 46 or 0) - (Multimode and 42 or 0))
    end
    local PaintRow = self:BuildRowPainter(Multimode, Window, Selected)
    local function PaintAll(Animate: boolean)
        for _, v in ipairs(Rows) do PaintRow(v, Animate) end
    end
    local function ApplyFilter()
        if not List then return end
        local Query = string.lower(FilterText)
        local Shown = 0
        for _, v in ipairs(Rows) do
            local Match = Query == "" or string.find(v.Key, Query, 1, true) ~= nil
            v.Item.Visible = Match
            if Match then Shown +=  1 end
        end
        Empty.Visible = Shown == 0
        Empty.Text = #Options == 0 and "No options" or "No matches"
        local Total = Shown == 0 and 44 or Shown * (Row + Gap) - Gap
        List.CanvasSize = UDim2.fromOffset(0, Total)
        List.Size = UDim2.new(1, 0, 0, math.min(Total, ListMax()))
    end
    local function PersistAndTell(Value: any)
        if Savekey then Window.Save:ElementSave(Savekey, Value) end
        pcall(Callback, Value)
    end
    local function BuildRow(Index: any, Value: any)
        local Colors = Window:Theme()
        local Selected0 = Selected(Index)
        local ItemChildren = { Corner(10) }
        local Item = New("TextButton", {
            Name = "Item_" .. Index, BackgroundColor3 = Selected0 and Colors.AccentSoft or Colors.Tile,
            BackgroundTransparency = Selected0 and (Multimode and 0.5 or 0.68) or 1,
            BorderSizePixel = 0, AutoButtonColor = false, Text = "", Size = UDim2.new(1, -12, 0, Row), LayoutOrder = Index, ZIndex = 4,
            Children = ItemChildren,
        }, List)
        local LabelX = Multimode and 44 or 16
        local Base = UDim2.new(0, LabelX, 0, 0)
        local ItemLabel = Helpers.Label(tostring(Value), {
            Name = "Label", Position = Base, Size = UDim2.new(1, -(LabelX + 44), 1, 0),
            Font = Selected0 and Enum.Font.GothamBold or Enum.Font.GothamMedium, TextSize = 14,
            Color = Selected0 and Colors.Text or Colors.SubText, Truncate = true, ZIndex = 5, Parent = Item,
        })
        local Line = {
            Index = Index, Item = Item, Label = ItemLabel, Base = Base, Key = string.lower(tostring(Value)),
        }
        if Multimode then
            Line.BoxStroke = Stroke(Selected0 and Colors.AccentLight or Colors.Line, Selected0 and 0.08 or 0.24, 1.25)
            Line.Box = New("Frame", {
                Name = "Box", BackgroundTransparency = 1, BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.fromOffset(20, 20),
                ZIndex = 5, Children = { Corner(6), Line.BoxStroke },
            }, Item)
            Line.BoxFill = New("Frame", {
                Name = "Fill", BackgroundColor3 = Selected0 and Colors.Accent or Colors.Well,
                BackgroundTransparency = Selected0 and 0 or 1, BorderSizePixel = 0,
                Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6),
                Visible = true, ZIndex = 6, Children = { Corner(3) },
            }, Line.Box)
            Line.Check = Kit.Icon(Line.Box, Kit.Icons.check, 11, Colors.OnAccent, {
                Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
                Visible = Selected0, ZIndex = 7,
            })
        else
            Line.CheckBadgeStroke = Stroke(Colors.AccentLight, Selected0 and 0.6 or 1, 1)
            Line.CheckBadge = New("Frame", {
                Name = "CheckBadge", BackgroundColor3 = Colors.AccentSoft,
                BackgroundTransparency = Selected0 and 0.55 or 1, BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -24, 0.5, 0),
                Size = UDim2.fromOffset(20, 20), Visible = Selected0, ZIndex = 5,
                Children = { Corner(7), Line.CheckBadgeStroke },
            }, Item)
            Line.Check = Kit.Icon(Line.CheckBadge, Kit.Icons.check, 12, Colors.AccentLight, {
                Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
                Visible = true, ZIndex = 6,
            })
        end
        Item.Activated:Connect(function()
            local Spot = Line.Index
            if Multimode then
                if Selected(Spot) then RemoveIndex(Spot) else AddIndex(Spot) end
                PaintRow(Line)
                SelectedText.Text = Summary()
                PersistAndTell(SelectedValues())
            else
                ClearSelection()
                AddIndex(Spot)
                SelectedText.Text = Options[Spot]
                PaintAll(true)
                PersistAndTell(Options[Spot])
                CloseCallback()
            end
        end)
        return Line
    end
    local function RebuildRows()
        for k, v in ipairs(Options) do
            local Line = Rows[k]
            if not Line then
                Line = BuildRow(k, v)
                Rows[k] = Line
            else
                Line.Index = k
                Line.Key = string.lower(tostring(v))
                Line.Item.LayoutOrder = k
                Line.Label.Text = tostring(v)
                PaintRow(Line, false)
            end
        end
        for i = #Rows, #Options + 1, -1 do
            Rows[i].Item:Destroy()
            Rows[i] = nil
        end
        RowsDirty = false
    end
    local function RenderRows()
        if List then
            RebuildRows()
        else
            RowsDirty = true
        end
    end
    local function SyncRows()
        if not List then return end
        if RowsDirty then RebuildRows() end
        PaintAll(false)
        ApplyFilter()
    end
    local function RevealRows()
        local Count = 0
        for _, v in ipairs(Rows) do
            if v.Item.Visible then
                Count +=  1
                if Count > 9 then break end
                Motor.CancelAll(v.Label)
                v.Label.Position = UDim2.new(0, v.Base.X.Offset + 10, 0, 0)
                v.Label.TextTransparency = 1
                task.delay(0.05 + Count * 0.022, function()
                    if v.Item.Parent then
                        Motor.Tween(v.Label, { Position = v.Base, TextTransparency = 0 }, 0.26, "Quint.Out")
                    end
                end)
            end
        end
    end
    local function ScrollToSelected()
        local Index = SelectedIndices[1]
        if not Index or not Rows[Index] then return end
        if Index == 1 then
            List.CanvasPosition = Vector2.new(0, 0)
            task.defer(function()
                if List and List.Parent and IsDlgOpen() and SelectedIndices[1] == 1 then
                    List.CanvasPosition = Vector2.new(0, 0)
                end
            end)
            return
        end
        local Before = 0
        for i = 1, Index - 1 do
            if Rows[i].Item.Visible then Before +=  1 end
        end
        local View = List.Size.Y.Offset
        local Furthest = math.max(0, List.CanvasSize.Y.Offset - View)
        List.CanvasPosition = Vector2.new(0, math.clamp(Before * (Row + Gap) - (View - Row) / 2, 0, Furthest))
    end
    local function SetOpen(Want: any)
        if Want == (IsDlgOpen() == true) then return end
        if Want then
            if Window.Minimized or Window:PanelOpen() then return end
            if Window.OpenDropdown and Window.OpenDropdown ~= CloseCallback then Window.OpenDropdown() end
            Window.OpenDropdown = CloseCallback
            OpenDlg()
            FilterText = ""
            if SearchBox and SearchBox.Text ~= "" then SearchBox.Text = "" end
            SyncRows()
            ScrollToSelected()
            if not Motor.Lite then RevealRows() end
        else
            if Window.OpenDropdown == CloseCallback then Window.OpenDropdown = nil end
            CloseDlg()
        end
    end
    CloseCallback = function() SetOpen(false) end
    local function Build(Scroll: ScrollingFrame)
        local Colors = Window:Theme()
        if Searchable then
            local Ring = Stroke(Colors.Accent, 1, 1)
            Ring.Name = "Edge"
            local Wrap = New("Frame", {
                Name = "SearchWrap", BackgroundColor3 = Colors.Tile, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 36),
                LayoutOrder = 1, ZIndex = 3, Children = { Corner(10), Ring },
            }, Scroll)
            Kit.Icon(Wrap, Kit.Icons.search, 14, Colors.Mute, {
                Name = "Glass", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 13, 0.5, 0), ZIndex = 4,
            })
            SearchBox = New("TextBox", {
                Name = "DropdownSearch", Text = "", PlaceholderText = "Search options...", PlaceholderColor3 = Colors.Mute,
                Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -48, 1, 0), TextSize = 14, Font = Enum.Font.GothamMedium,
                TextColor3 = Colors.Text, TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1,
                BorderSizePixel = 0, ClearTextOnFocus = false, ZIndex = 4,
            }, Wrap)
            SearchBox.Focused:Connect(function() Motor.Tween(Ring, { Transparency = 0.3 }, 0.18, "Quad.Out") end)
            SearchBox.FocusLost:Connect(function() Motor.Tween(Ring, { Transparency = 1 }, 0.22, "Quad.Out") end)
            SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
                FilterText = SearchBox.Text
                ApplyFilter()
            end)
        end
        List = New("ScrollingFrame", {
            Name = "Options", BackgroundTransparency = 1, BorderSizePixel = 0, Active = true, ZIndex = 3,
            Size = UDim2.new(1, 0, 0, 0), LayoutOrder = 2, CanvasSize = UDim2.new(), ScrollBarThickness = 3,
            ScrollBarImageColor3 = Colors.Line, ScrollBarImageTransparency = 0.2, ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
            Children = { Helpers.ListLayout(Gap, false, Enum.HorizontalAlignment.Center) },
        }, Scroll)
        Empty = Kit.Text(Window, "No options", "Cap", {
            Name = "EmptyOptions", Size = UDim2.new(1, 0, 0, 44), Align = Enum.TextXAlignment.Center, Visible = false,
            LayoutOrder = 0, ZIndex = 4, Parent = List,
        })
        if Multimode then
            local Footer = New("Frame", {
                Name = "Footer", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = 3, ZIndex = 3,
                Children = {
                    New("UIListLayout", {
                        FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8),
                    }),
                },
            }, Scroll)
            local ClearButton = Kit.ActionButton(Window, Footer, "Clear", { Name = "ClearAll", Variant = "Soft", Order = 1, Height = 30, TextSize = 13 })
            local DoneButton = Kit.ActionButton(Window, Footer, "Done", { Name = "Done", Variant = "Strong", Order = 2, Height = 30, TextSize = 13 })
            ClearButton.Activated:Connect(function()
                ClearSelection()
                PaintAll(true)
                SelectedText.Text = Summary()
                PersistAndTell({})
            end)
            DoneButton.Activated:Connect(CloseCallback)
        end
    end
    local Estimate = 111 + (Searchable and 46 or 0) + (Multimode and 42 or 0) + math.min(math.max(#Options, 1) * (Row + Gap), ListMax())
    local Overlay = table.pack(Window:MakeLazyOverlay(
        Title, Kit.Icons.list, DialogWidth, DialogHeight,
        function() if Window.OpenDropdown == CloseCallback then Window.OpenDropdown = nil end end,
        Build, Multimode and "Choose any number of options" or "Choose one option",
        { MinH = 150, StartH = Estimate, InsideBody = true }))
    OpenDlg, CloseDlg, IsDlgOpen = Overlay[4], Overlay[5], Overlay[6]
    HeaderRow.Activated:Connect(function() SetOpen(not IsDlgOpen()) end)
    pcall(Callback, Multimode and SelectedValues() or Options[SelectedIndices[1]] or "None")
    local function Persist()
        if not Savekey then return end
        self.Window.Save:ElementSave(Savekey, Multimode and SelectedValues() or Options[SelectedIndices[1]])
    end
    local DropdownControl = {
        Type = "Dropdown", Default = Default,
        Set = function(Value, FireCallback: boolean)
            if Multimode then
                ClearSelection()
                if type(Value) == "table" then
                    for _, v in ipairs(Value) do
                        local Index = FindOption(v)
                        if Index then AddIndex(Index) end
                    end
                end
                SelectedText.Text = Summary()
                Persist()
                if FireCallback ~= false then pcall(Callback, SelectedValues()) end
            else
                local Index = (type(Value) == "string" and FindOption(Value))
                    or (type(Value) == "number" and Value)
                if Index and Options[Index] then
                    ClearSelection()
                    AddIndex(Index)
                    SelectedText.Text = Options[Index]
                    Persist()
                    if FireCallback ~= false then pcall(Callback, Options[Index]) end
                end
            end
            if IsDlgOpen() then SyncRows() end
        end,
        Get = function() return Multimode and SelectedValues() or (Options[SelectedIndices[1]] or "None") end,
    }
    Tabs:RegisterControl(self, Savekey, DropdownControl)
    local DropdownObj
    DropdownObj = {
        Frame = DropdownFrame,
        Open = function() SetOpen(true) end,
        Close = function() SetOpen(false) end,
        IsOpen = function() return IsDlgOpen() == true end,
        Set = function(First, Second, Color)
            if First == DropdownObj then DropdownControl.Set(Second, Color) else DropdownControl.Set(First, Second) end
        end,
        Get = function() return DropdownControl.Get() end,
        Clear = function()
            ClearSelection()
            SelectedText.Text = "None"
            if IsDlgOpen() then SyncRows() end
            pcall(Callback, Multimode and {} or "None")
        end,
        Refresh = function(First, Second)
            local NewOptions = First
            if First == DropdownObj then NewOptions = Second end
            local Prev = SelectedValues()
            Options = type(NewOptions) == "table" and NewOptions or {}
            RebuildOptionIndex()
            ClearSelection()
            local function ReAdd(Value: any)
                if Value then
                    local Index = FindOption(Value)
                    if Index then AddIndex(Index) end
                end
            end
            if Multimode then
                for _, v in ipairs(Prev) do ReAdd(v) end
            else
                ReAdd(Prev[1])
            end
            if #SelectedIndices == 0 and #Options > 0 then AddIndex(1) end
            SelectedText.Text = Summary()
            RenderRows()
            if IsDlgOpen() then SyncRows() end
        end,
        Rename = function(Find, Repl)
            if type(Find) ~= "string" or type(Repl) ~= "string" then return false end
            local Changed = false
            local Wanted = {}
            for k, v in ipairs(Options) do
                local Text = tostring(v)
                if string.find(Text, Find, 1, true) then
                    local Updated = string.gsub(Text, Find, Repl)
                    if Updated ~= Text then
                        Options[k] = Updated
                        Changed = true
                        if Selected(k) then Wanted[#Wanted + 1] = Updated end
                    end
                end
            end
            if not Changed then return false end
            RebuildOptionIndex()
            SelectedText.Text = Summary()
            RenderRows()
            if IsDlgOpen() then SyncRows() end
            if #Wanted > 0 then pcall(Callback, Multimode and SelectedValues() or Wanted[1]) end
            return true
        end,
    }
    return DropdownObj
end

function MenuMT:addMultiDropdown(Title: any, Default: any, Options: any, Callback: (...any) -> ...any, Settings: { [string]: any }?)
    if type(Title) == "table" then
        Title.Multi = true
        Title.Multimode = true
        Title.multimode = true
        return self:addDropdown(Title)
    end
    Settings = Settings or {}
    Settings.Multi = true
    Settings.Multimode = true
    return self:addDropdown(Title, Default, Options, Callback, Settings)
end

function MenuMT:addTextbox(Title: any, Callback: ((...any) -> ...any)?, ConfirmText: string?, Options: { [string]: any }?)
    if type(Title) == "table" then
        local Config = Title
        Title = Config.Name or Config.Title or Config.Text or "Textbox"
        Callback = Config.Callback or Config.Function or Callback
        ConfirmText = Config.Adjustable or Config.AdjustableTitle or ConfirmText
        Options = Config
    end
    Options = Options or {}
    Callback = Callback or function() end
    if not Shared:CheckCondition(Options.Condition) then return Dummy end
    local Savekey = Options.Flag or Options.SaveKey or Options.savekey
    if Savekey then self.Window.Save:RegisterKey(Savekey) end
    local SavedText = Savekey and self.Window.Save:Get(Savekey, "") or ""
    local Window = self.Window
    local Palette = Window:Theme()
    local TextBoxFrame = Kit.Card(Window, self.InnerSection, { Name = "Textbox", Height = 128 })
    Window:RegisterSearchable(TextBoxFrame, Title or "Textbox", self)
    Kit.Text(Window, Title or "Textbox", "Head", {
        Name = "Title", Position = UDim2.fromOffset(16, 11), Size = UDim2.new(1, -32, 0, 22), Truncate = true, ZIndex = 3,
        Parent = TextBoxFrame,
    })
    New("Frame", {
        Name = "Divider", BackgroundColor3 = Palette.Line, BackgroundTransparency = 0.35, BorderSizePixel = 0,
        Position = UDim2.fromOffset(16, 37), Size = UDim2.new(1, -32, 0, 1), ZIndex = 3,
    }, TextBoxFrame)
    local _, TextBox = Kit.Input(Window, TextBoxFrame, {
        Position = UDim2.fromOffset(16, 46), Size = UDim2.new(1, -32, 0, 34), Placeholder = Title or "Enter here...",
        Text = SavedText,
    })
    local ButtonHolder = New("Frame", {
        Name = "Buttons", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 90),
        Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 4,
        Children = {
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
            }),
        },
    }, TextBoxFrame)
    local ClearButton = Kit.ActionButton(Window, ButtonHolder, "Clear", { Name = "Clear", Variant = "Soft", Order = 1, Height = 28, TextSize = 13 })
    local JoinButton = Kit.ActionButton(Window, ButtonHolder, ConfirmText or "Confirm", { Name = "Join", Variant = "Strong", Order = 2, Height = 28, TextSize = 13 })
    ClearButton.Activated:Connect(function()
        TextBox.Text = ""
        if Savekey then self.Window.Save:ElementSave(Savekey, "") end
        TextBox:CaptureFocus()
    end)
    JoinButton.Activated:Connect(function()
        Window:BumpAction()
        if TextBox.Text ~= "" then
            if Savekey then self.Window.Save:ElementSave(Savekey, TextBox.Text) end
            pcall(Callback, TextBox.Text)
        end
    end)
    TextBox.FocusLost:Connect(function(EnterPressed: boolean?)
        if EnterPressed and TextBox.Text ~= "" then
            if Savekey then self.Window.Save:ElementSave(Savekey, TextBox.Text) end
            pcall(Callback, TextBox.Text)
        end
    end)
    if SavedText ~= "" then
        task.defer(function() pcall(Callback, SavedText) end)
    end
    Tabs:RegisterControl(self, Savekey, {
        Type = "Textbox", Default = "",
        Set = function(Text, FireCallback: boolean)
            Text = tostring(Text or "")
            TextBox.Text = Text
            if FireCallback ~= false then pcall(Callback, Text) end
        end,
        Get = function() return TextBox.Text end,
    })
    return {
        TextBox = TextBox, Clear = ClearButton, Join = JoinButton, Frame = TextBoxFrame,
        SetText = function(_, Text: string?) TextBox.Text = Text or "" end,
        GetText = function() return TextBox.Text end,
    }
end

function MenuMT:addLabel(Title: any, Description: any, Options: { [string]: any }?)
    if type(Title) == "table" then
        local Config = Title
        Title = Config.Name or Config.Title or Config.Text or "Label"
        Description = Config.Description or Config.Desc or Config.Content or Description
        Options = Config
    end
    Options = Options or {}
    if not Shared:CheckCondition(Options.Condition) then return Dummy end
    local Window = self.Window
    local Palette = Window:Theme()
    local LabelFrame = Kit.Card(Window, self.InnerSection, { Name = "Label", Height = 44, Auto = true })
    Window:RegisterStatic(LabelFrame)
    local TextHost = New("Frame", {
        Name = "Text", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        Children = {
            New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }),
            Helpers.Padding(14, 16, 14, 16),
        },
    }, LabelFrame)
    local Heading = Tlabel(Title or "Default Title", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1,
        Font = Enum.Font.GothamBold, TextSize = 14, Color = Palette.Text,
        Wrapped = true, Rich = true, VAlign = Enum.TextYAlignment.Top, ZIndex = 3, Parent = TextHost,
    })
    local HasDescription = Description and Description ~= ""
    local DescriptionLabel = Tlabel(Description or "", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2,
        Font = Enum.Font.Gotham, TextSize = 13, Color = Palette.SubText, Wrapped = true, Rich = true,
        VAlign = Enum.TextYAlignment.Top, Visible = HasDescription and true or false, ZIndex = 3, Parent = TextHost,
    })
    local LabelFunc = {}
    function LabelFunc:RefreshTitle(NewTitle: any)
        TranslatedText(Heading, NewTitle or "")
    end
    function LabelFunc:RefreshDesc(NewDescription: any)
        TranslatedText(DescriptionLabel, NewDescription or "")
        DescriptionLabel.Visible = NewDescription and NewDescription ~= "" and true or false
    end
    return LabelFunc
end

function MenuMT:addParagraph(Title: any, Content: any)
    if type(Title) == "table" then
        local Config = Title
        Title = Config.Title or Config.Name or "Paragraph"
        Content = Config.Content or Config.Text or Config.Description or ""
    end
    Title = Title or "Paragraph"
    Content = Content or ""
    local Window = self.Window
    local Palette = Window:Theme()
    local ParaFrame = Kit.Card(Window, self.InnerSection, { Name = "Paragraph", Height = 44, Auto = true })
    Window:RegisterStatic(ParaFrame)
    local TextHost = New("Frame", {
        Name = "Text", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        Children = {
            New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }),
            Helpers.Padding(14, 16, 14, 16),
        },
    }, ParaFrame)
    local TitleLabel = Tlabel(Title, {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Wrapped = true,
        Font = Enum.Font.GothamBold, TextSize = 14, Color = Palette.Text, VAlign = Enum.TextYAlignment.Top,
        ZIndex = 3, Parent = TextHost,
    })
    local ContentLabel = Tlabel(Content, {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Font = Enum.Font.Gotham,
        TextSize = 13, Color = Palette.SubText, Wrapped = true, VAlign = Enum.TextYAlignment.Top, ZIndex = 3, Parent = TextHost,
    })
    return {
        SetTitle = function(_, Table)
            Table = tostring(Table or "")
            TranslatedText(TitleLabel, Table)
        end,
        SetContent = function(_, Color)
            Color = tostring(Color or "")
            TranslatedText(ContentLabel, Color)
        end,
        Instance = ParaFrame,
    }
end

function MenuMT:addLine()
    return self.Window:RegisterStatic(New("Frame", {
        Name = "Line", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 12),
        Children = {
            New("Frame", {
                BackgroundColor3 = self.Window:Theme().Line, BackgroundTransparency = 0.35, BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(1, -8, 0, 1),
            }),
        },
    }, self.InnerSection))
end

function MenuMT:addButtonGrid(Title: any, Buttons: any)
    Buttons = Buttons or {}
    local Window = self.Window
    local Palette = Window:Theme()
    local Rows = math.ceil(#Buttons / 3)
    local HasTitle = Title and Title ~= ""
    local HeadHeight = HasTitle and 44 or 14
    local TotalHeight = HeadHeight + Rows * 38 + math.max(Rows - 1, 0) * 8 + 14
    local GridFrame = Kit.Card(Window, self.InnerSection, { Name = "ButtonGrid", Height = TotalHeight })
    Window:RegisterSearchable(GridFrame, Title or "ButtonGrid", self)
    if HasTitle then
        Tlabel(Title, {
            Position = UDim2.fromOffset(16, 13), Size = UDim2.new(1, -32, 0, 18), Font = Enum.Font.GothamBold,
            TextSize = 14, Color = Palette.Text, Truncate = true, ZIndex = 3, Parent = GridFrame,
        })
    end
    for k, v in ipairs(Buttons) do
        local Column = (k - 1) % 3
        local Row = math.floor((k - 1) / 3)
        local IsLocked = v.Locked == true
        local Button = Kit.Card(Window, GridFrame, {
            Button = true, Name = "GridButton", Radius = Theme.Radius.Chip, Role = "Tile",
            Position = UDim2.new(Column / 3, 16 - 8 * Column, 0, HeadHeight + Row * 46), Size = UDim2.new(1 / 3, -16, 0, 38),
            ZIndex = 3,
        })
        Tlabel(v.Label or ("Button " .. k), {
            Size = UDim2.new(1, IsLocked and -24 or -8, 1, 0), Position = UDim2.fromOffset(4, 0),
            Font = Enum.Font.GothamBold, TextSize = 13, Color = IsLocked and Palette.Mute or Palette.SubText,
            Align = Enum.TextXAlignment.Center, Truncate = true, ZIndex = 4, Parent = Button,
        })
        if IsLocked then
            Kit.Icon(Button, Kit.Icons.lock, 12, Palette.Mute, {
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), ImageTransparency = 0.2, ZIndex = 5,
            })
            Kit.Ripple(Button)
            Button.Activated:Connect(function()
                if typeof(v.LockedCallback) == "function" then
                    v.LockedCallback()
                else
                    Window.Library:Notify({
                        Title = "Locked",
                        Description = (v.Label or "This button") .. " is currently locked.",
                    }, { Time = 2 })
                end
            end)
        else
            Kit.Ripple(Button)
            Button.Activated:Connect(function()
                Window:BumpAction()
                if typeof(v.Callback) == "function" then v.Callback() end
            end)
        end
    end
    return GridFrame
end

function MenuMT:addKeybind(Title: any, Default: any, Callback: ((...any) -> ...any)?, Options: { [string]: any }?)
    if type(Title) == "table" then
        local Config = Title
        Title = Config.Name or Config.Title or Config.Text or "Keybind"
        Default = Config.Default or Config.Key or Enum.KeyCode.RightControl
        Callback = Config.Callback or Config.Function or function() end
        Options = Config
    end
    Options = Options or {}
    Callback = Callback or function() end
    Default = Default or Enum.KeyCode.RightControl
    if typeof(Default) == "string" then
        Default = Shared:ToInput(Default) or Enum.KeyCode.RightControl
    end
    if not Shared:CheckCondition(Options.Condition) then return Dummy end
    local Savekey = Options.Flag or Options.SaveKey or Options.savekey
    local CurrentKey = Default
    if Savekey then
        self.Window.Save:RegisterKey(Savekey)
        CurrentKey = Shared:ToInput(self.Window.Save:Get(Savekey, nil)) or CurrentKey
    end
    local Listening = false
    local Window = self.Window
    local Palette = Window:Theme()
    local KeybindFrame = Kit.Card(Window, self.InnerSection, { Name = "Keybind", Height = 50 })
    Window:RegisterSearchable(KeybindFrame, Title, self)
    Tlabel(Title, {
        Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -144, 1, 0), Font = Enum.Font.GothamBold,
        TextSize = 14, Color = Palette.Text, Truncate = true, ZIndex = 3, Parent = KeybindFrame,
    })
    local KeybindButton = New("TextButton", {
        BackgroundColor3 = Palette.Well, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0),
        Size = UDim2.fromOffset(108, 30), Font = Enum.Font.GothamBold, Text = CurrentKey.Name,
        TextColor3 = Palette.AccentLight, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd,
        AutoButtonColor = false, ZIndex = 4,
        Children = { Corner(Theme.Radius.Chip) },
    }, KeybindFrame)
    local function FormatKey(Key: any)
        if typeof(Key) == "EnumItem" then return Key.Name end
        return tostring(Key or "None")
    end
    local function UpdateKey(NewKey: any)
        CurrentKey = NewKey
        KeybindButton.Text = FormatKey(NewKey)
        KeybindButton.TextColor3 = Window:Theme().AccentLight
        if Savekey then self.Window.Save:ElementSave(Savekey, NewKey.Name) end
        pcall(Callback, NewKey)
    end
    local ListenConn, ListenToken = nil, 0
    local function StopListening()
        Listening = false
        if ListenConn then
            ListenConn:Disconnect()
            ListenConn = nil
        end
    end
    KeybindButton.Activated:Connect(function()
        if Listening then return end
        Listening = true
        ListenToken +=  1
        local Token = ListenToken
        KeybindButton.Text = "..."
        KeybindButton.TextColor3 = Window:Theme().Warn
        ListenConn = Services.UserInputService.InputBegan:Connect(function(Input: InputObject)
            if Input.UserInputType == Enum.UserInputType.Keyboard then
                if Input.KeyCode ~= Enum.KeyCode.Unknown then
                    StopListening()
                    UpdateKey(Input.KeyCode)
                end
            elseif Input.UserInputType == Enum.UserInputType.MouseButton1
                or Input.UserInputType == Enum.UserInputType.MouseButton2
                or Input.UserInputType == Enum.UserInputType.MouseButton3 then
                StopListening()
                UpdateKey(Input.UserInputType)
            end
        end)
        task.delay(6, function()
            if Listening and Token == ListenToken then
                StopListening()
                KeybindButton.Text = FormatKey(CurrentKey)
                KeybindButton.TextColor3 = Window:Theme().AccentLight
            end
        end)
    end)
    Tabs:RegisterControl(self, Savekey, {
        Type = "Keybind", Default = Default and Default.Name or "RightControl",
        Set = function(Value, FireCallback: boolean)
            local Key = Shared:ToInput(Value)
            if Key then
                CurrentKey = Key
                KeybindButton.Text = FormatKey(Key)
                if FireCallback ~= false then pcall(Callback, Key) end
            end
        end,
        Get = function() return CurrentKey and CurrentKey.Name or "None" end,
    })
    return {
        Set = function(_, Key)
            local Name = Shared:ToInput(Key)
            if Name then UpdateKey(Name) end
        end,
        Get = function(_) return CurrentKey end,
        Instance = KeybindFrame,
    }
end

function MenuMT:addColorPicker(Title: any, Default: any, Callback: ((...any) -> ...any)?, Options: { [string]: any }?)
    if type(Title) == "table" then
        local Config = Title
        Title = Config.Name or Config.Title or Config.Text or "Color Picker"
        Default = Config.Default or Config.Color or Config.Value or LivePalette.AccentLight
        Callback = Config.Callback or Config.Function or Callback
        Options = Config
    end
    Options = Options or {}
    Callback = Callback or function() end
    Default = Helpers.Hex(Default, LivePalette.AccentLight)
    if not Shared:CheckCondition(Options.Condition) then return Dummy end
    local Savekey = Options.Flag or Options.SaveKey or Options.savekey
    local CurrentColor = Default
    local CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
    if Savekey then
        self.Window.Save:RegisterKey(Savekey)
        local Saved = self.Window.Save:Get(Savekey, nil)
        if Saved then
            CurrentColor = Helpers.Hex(Saved, CurrentColor)
            CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
        end
    end
    local IsOpen = false
    local DraggingSv, DraggingHue = false, false
    local Window = self.Window
    local Palette = Window:Theme()
    local CpFrame = Kit.Card(Window, self.InnerSection, { Name = "ColorPickerFrame", Height = 50, Clip = true })
    Window:RegisterSearchable(CpFrame, Title, self, UDim2.fromOffset(18, 25))
    Tlabel(Title or "Color Picker", {
        Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -164, 0, 50), Font = Enum.Font.GothamBold,
        TextSize = 14, Color = Palette.Text, Truncate = true, ZIndex = 3, Parent = CpFrame,
    })
    local Chip = New("TextButton", {
        Name = "ColorPreviewChip", BackgroundColor3 = CurrentColor, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0, 25),
        Size = UDim2.fromOffset(88, 30), AutoButtonColor = false, Text = "", ZIndex = 4,
        Children = { Corner(Theme.Radius.Chip) },
    }, CpFrame)
    local HexBadge = Helpers.Label(Helpers.ToHex(CurrentColor), {
        Size = UDim2.new(1, 0, 1, 0), Font = Enum.Font.Code, TextSize = 12,
        Color = Header:ReadableOn(CurrentColor), Align = Enum.TextXAlignment.Center, ZIndex = 5, Parent = Chip,
    })
    local Editor
    local PresetColors = {
        Rgb(239, 68, 68), Rgb(249, 115, 22), Rgb(234, 179, 8), Rgb(34, 197, 94),
        Rgb(6, 182, 212), Rgb(59, 130, 246), LivePalette.AccentLight, Rgb(255, 255, 255),
    }
    local function RgbText(): string
        return string.format("RGB: %d, %d, %d",
            math.floor(CurrentColor.R * 255), math.floor(CurrentColor.G * 255), math.floor(CurrentColor.B * 255))
    end
    local function SyncEditor()
        if not Editor then return end
        Editor.SVBox.BackgroundColor3 = Color3.fromHSV(CurrentHue, 1, 1)
        Editor.PickerDot.Position = UDim2.new(CurrentSat, 0, 1 - CurrentVal, 0)
        Editor.HueCursor.Position = UDim2.new(0.5, 0, CurrentHue, 0)
        Editor.RgbDisplay.Text = RgbText()
    end
    local function UpdateInterface(DoCallback: boolean)
        CurrentColor = Color3.fromHSV(CurrentHue, CurrentSat, CurrentVal)
        local Hex = Helpers.ToHex(CurrentColor)
        Chip.BackgroundColor3 = CurrentColor
        HexBadge.Text = Hex
        HexBadge.TextColor3 = Header:ReadableOn(CurrentColor)
        SyncEditor()
        if Savekey then self.Window.Save:ElementSave(Savekey, Hex) end
        if DoCallback ~= false then
            pcall(Callback, CurrentColor, Hex, {
                R = math.floor(CurrentColor.R * 255),
                G = math.floor(CurrentColor.G * 255),
                B = math.floor(CurrentColor.B * 255),
            })
        end
    end
    local function BuildEditor()
        local EditorContainer = New("Frame", {
            Name = "EditorContainer", BackgroundTransparency = 1,
            Position = UDim2.new(0, 14, 0, 52), Size = UDim2.new(1, -28, 0, 140), ZIndex = 3,
        }, CpFrame)
        local SvBox = New("TextButton", {
            Name = "SVBox", BackgroundColor3 = Color3.fromHSV(CurrentHue, 1, 1), BorderSizePixel = 0, Text = "", AutoButtonColor = false,
            Size = UDim2.new(1, -32, 0, 82), ClipsDescendants = true, ZIndex = 4,
            Children = {
                Corner(4),
                New("Frame", {
                    Name = "SatLayer", BackgroundColor3 = Rgb(255, 255, 255), BorderSizePixel = 0,
                    Size = UDim2.new(1, 0, 1, 0), ZIndex = 5,
                    Children = {
                        Corner(4),
                        New("UIGradient", {
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 0),
                                NumberSequenceKeypoint.new(1, 1),
                            }),
                        }),
                    },
                }),
                New("Frame", {
                    Name = "ValLayer", BackgroundColor3 = Rgb(0, 0, 0), BorderSizePixel = 0,
                    Size = UDim2.new(1, 0, 1, 0), ZIndex = 6,
                    Children = {
                        Corner(4),
                        New("UIGradient", {
                            Rotation = 90,
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 1),
                                NumberSequenceKeypoint.new(1, 0),
                            }),
                        }),
                    },
                }),
            },
        }, EditorContainer)
        local PickerDot = New("Frame", {
            Name = "PickerDot", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Rgb(255, 255, 255),
            BorderSizePixel = 0, Position = UDim2.new(CurrentSat, 0, 1 - CurrentVal, 0),
            Size = UDim2.new(0, 10, 0, 10), ZIndex = 8,
            Children = {
                Corner(0, 1),
                New("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = LivePalette.Well, BorderSizePixel = 0,
                    Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 6, 0, 6), ZIndex = 9,
                    Children = { Corner(0, 1) },
                }),
            },
        }, SvBox)
        local HueBar = New("TextButton", {
            Name = "HueBar", BackgroundColor3 = Rgb(255, 255, 255), BorderSizePixel = 0, Text = "", AutoButtonColor = false,
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0),
            Size = UDim2.new(0, 22, 0, 82), ClipsDescendants = true, ZIndex = 4,
            Children = {
                Corner(4),
                New("UIGradient", {
                    Rotation = 90,
                    Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0.00, Rgb(255, 0, 0)),
                        ColorSequenceKeypoint.new(0.17, Rgb(255, 255, 0)),
                        ColorSequenceKeypoint.new(0.33, Rgb(0, 255, 0)),
                        ColorSequenceKeypoint.new(0.50, Rgb(0, 255, 255)),
                        ColorSequenceKeypoint.new(0.67, Rgb(0, 0, 255)),
                        ColorSequenceKeypoint.new(0.83, Rgb(255, 0, 255)),
                        ColorSequenceKeypoint.new(1.00, Rgb(255, 0, 0)),
                    }),
                }),
            },
        }, EditorContainer)
        local HueCursor = New("Frame", {
            Name = "HueCursor", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Rgb(255, 255, 255),
            BorderSizePixel = 0, Position = UDim2.new(0.5, 0, CurrentHue, 0),
            Size = UDim2.new(1, 0, 0, 3), ZIndex = 7, Children = { Corner(0, 1) },
        }, HueBar)
        local SwatchesRow = New("Frame", {
            Name = "SwatchesRow", BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 88),
            Size = UDim2.new(1, 0, 0, 20), ZIndex = 4,
            Children = { Helpers.ListLayout(5, true, Enum.HorizontalAlignment.Center) },
        }, EditorContainer)
        local InfoRow = New("Frame", {
            Name = "InfoRow", BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 114),
            Size = UDim2.new(1, 0, 0, 22), ZIndex = 4,
        }, EditorContainer)
        local RgbDisplay = Helpers.Label(RgbText(), {
            Position = UDim2.new(0, 2, 0, 0), Size = UDim2.new(1, -78, 1, 0),
            Font = Enum.Font.Code, TextSize = 12, Color = LivePalette.SubText, ZIndex = 5, Parent = InfoRow,
        })
        local CopyHexButton = New("TextButton", {
            Name = "CopyHexBtn", BackgroundColor3 = LivePalette.Tile, BorderSizePixel = 0,
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.new(0, 70, 0, 20), Font = Enum.Font.GothamBold, Text = "COPY HEX",
            TextColor3 = LivePalette.SubText, TextSize = 12, AutoButtonColor = false, ZIndex = 5,
            Children = { Corner(4) },
        }, InfoRow)
        Editor = { Container = EditorContainer, SVBox = SvBox, PickerDot = PickerDot, HueCursor = HueCursor, RgbDisplay = RgbDisplay }
        for k, v in ipairs(PresetColors) do
            local PButton = New("TextButton", {
                Name = "Preset_" .. k, BackgroundColor3 = v, BorderSizePixel = 0,
                Size = UDim2.new(0, 18, 0, 18), Text = "", AutoButtonColor = false,
                LayoutOrder = k, ZIndex = 5, Children = { Corner(3) },
            }, SwatchesRow)
            PButton.Activated:Connect(function()
                CurrentColor = v
                CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
                UpdateInterface(true)
            end)
        end
        CopyHexButton.Activated:Connect(function()
            local Hex = Helpers.ToHex(CurrentColor)
            pcall(function()
                if setclipboard then
                    setclipboard(Hex)
                    self.Window.Library:Notify({ Title = "Color Copied", Description = Hex .. " copied to clipboard!" })
                end
            end)
        end)
        local function UpdateSvFromInput(Input: any)
            local AbsolutePosition = SvBox.AbsolutePosition
            local AbsoluteSize = SvBox.AbsoluteSize
            CurrentSat = math.clamp((Input.Position.X - AbsolutePosition.X) / AbsoluteSize.X, 0, 1)
            CurrentVal = 1 - math.clamp((Input.Position.Y - AbsolutePosition.Y) / AbsoluteSize.Y, 0, 1)
            UpdateInterface(true)
        end
        local ReleaseScroll
        local ActiveColorInput, ActiveColorTarget
        local function Grab()
            if not ReleaseScroll then ReleaseScroll = Kit.HoldScroll(SvBox) end
        end
        local function UpdateHueFromInput(Input: any)
            local AbsolutePosition = HueBar.AbsolutePosition
            local AbsoluteSize = HueBar.AbsoluteSize
            CurrentHue = math.clamp((Input.Position.Y - AbsolutePosition.Y) / math.max(AbsoluteSize.Y, 1), 0, 1)
            UpdateInterface(true)
        end
        local function BeginColorDrag(Input: any, Target: any)
            if ActiveColorInput then return end
            if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then return end
            ActiveColorInput, ActiveColorTarget = Input, Target
            DraggingSv, DraggingHue = Target == "SV", Target == "Hue"
            Grab()
            if Target == "SV" then UpdateSvFromInput(Input) else UpdateHueFromInput(Input) end
            Input.Changed:Connect(function()
                if Input.UserInputState == Enum.UserInputState.End or Input.UserInputState == Enum.UserInputState.Cancel then
                    if ActiveColorInput == Input then
                        ActiveColorInput, ActiveColorTarget = nil, nil
                        DraggingSv, DraggingHue = false, false
                        if ReleaseScroll then ReleaseScroll() end
                        ReleaseScroll = nil
                    end
                end
            end)
        end
        SvBox.InputBegan:Connect(function(Input: InputObject) BeginColorDrag(Input, "SV") end)
        HueBar.InputBegan:Connect(function(Input: InputObject) BeginColorDrag(Input, "Hue") end)
        local function MatchesColorTouch(Input: any)
            return Input == ActiveColorInput and Input.UserInputType == Enum.UserInputType.Touch
        end
        local function UpdateColorDrag(Input: any)
            if ActiveColorTarget == "SV" then UpdateSvFromInput(Input)
            elseif ActiveColorTarget == "Hue" then UpdateHueFromInput(Input) end
        end
        self.Window:Bind(Services.UserInputService.InputChanged, function(Input: InputObject)
            if ActiveColorInput and ActiveColorInput.UserInputType == Enum.UserInputType.MouseButton1
                and Input.UserInputType == Enum.UserInputType.MouseMovement then UpdateColorDrag(Input) end
        end)
        self.Window:Bind(Services.UserInputService.TouchMoved, function(Input: InputObject)
            if MatchesColorTouch(Input) then UpdateColorDrag(Input) end
        end)
        local function EndColorDrag(Input: any)
            if not ActiveColorInput then return end
            local MouseRelease = ActiveColorInput.UserInputType == Enum.UserInputType.MouseButton1
                and Input.UserInputType == Enum.UserInputType.MouseButton1
            if Input ~= ActiveColorInput and not MouseRelease and not MatchesColorTouch(Input) then return end
            ActiveColorInput, ActiveColorTarget = nil, nil
            DraggingSv, DraggingHue = false, false
            if ReleaseScroll then ReleaseScroll() end
            ReleaseScroll = nil
        end
        self.Window:Bind(Services.UserInputService.InputEnded, EndColorDrag)
        self.Window:Bind(Services.UserInputService.TouchEnded, EndColorDrag)
    end
    Chip.Activated:Connect(function()
        if not Editor then BuildEditor() end
        IsOpen = not IsOpen
        Motor.Tween(CpFrame, { Size = UDim2.new(1, 0, 0, IsOpen and 204 or 46) }, 0.26, "Quint.Out")
    end)
    UpdateInterface(false)
    Tabs:RegisterControl(self, Savekey, {
        Type = "ColorPicker", Default = Helpers.ToHex(Default),
        Set = function(Value, FireCallback: boolean)
            CurrentColor = Helpers.Hex(Value, LivePalette.AccentLight)
            CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
            UpdateInterface(FireCallback ~= false)
        end,
        Get = function() return Helpers.ToHex(CurrentColor) end,
    })
    return {
        Set = function(_, Column)
            CurrentColor = Helpers.Hex(Column, LivePalette.AccentLight)
            CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
            UpdateInterface(true)
        end,
        Get = function(_) return CurrentColor end,
        GetValue = function(_) return CurrentColor end,
        GetHex = function(_) return Helpers.ToHex(CurrentColor) end,
        Instance = CpFrame,
    }
end

MenuMT.AddSubMenu = MenuMT.addSubMenu
MenuMT.AddButton = MenuMT.addButton
MenuMT.AddToggle = MenuMT.addToggle
MenuMT.AddSlider = MenuMT.addSlider
MenuMT.AddDropdown = MenuMT.addDropdown
MenuMT.AddMultiDropdown = MenuMT.addMultiDropdown
MenuMT.AddTextBox = MenuMT.addTextbox
MenuMT.AddTextbox = MenuMT.addTextbox
MenuMT.AddInput = MenuMT.addTextbox
MenuMT.addInput = MenuMT.addTextbox
MenuMT.AddLabel = MenuMT.addLabel
MenuMT.AddKeybind = MenuMT.addKeybind
MenuMT.AddLine = MenuMT.addLine
MenuMT.AddDivider = MenuMT.addLine
MenuMT.addDivider = MenuMT.addLine
MenuMT.AddParagraph = MenuMT.addParagraph
MenuMT.AddButtonGrid = MenuMT.addButtonGrid
MenuMT.AddColorPicker = MenuMT.addColorPicker

return true
