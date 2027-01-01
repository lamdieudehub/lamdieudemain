local Library = ...
local Services = Library.Services
local Motor = Library.Motor
local Theme = Library.Theme
local Helpers = Library.Helpers
local Kit = Library.Kit

local New, Rgb = Helpers.New, Helpers.Rgb
local Corner, Stroke = Helpers.Corner, Helpers.Stroke
local White = Color3.new(1, 1, 1)
local FullWidth, Pad, Icon, Gap = 288, 12, 30, 10
local SlotGap = 8
local ExitSlide, ExitFold, ExitReach = 0.3, 0.26, 72
local Chip = Icon + Pad * 2
local TextWidth = FullWidth - Pad * 2 - Icon - Gap
local DescriptionSize = 13

local Kinds = {
    success = { Kit.Icons.checkCircle, "Good" },
    warning = { Kit.Icons.alert, "Warn" },
    error = { Kit.Icons.xCircle, "Bad" },
    info = { Kit.Icons.info, "Accent" },
}

local Notification = {}
Notification.__index = Notification

function Notification.new(CoreGui: any, ThemeColorCallback: ((...any) -> ...any)?)
    local self = setmetatable({}, Notification)
    self.CoreGui = CoreGui
    self.ThemeColor = ThemeColorCallback or function() return Rgb(150, 96, 255) end
    self.ActiveMessages = {}
    self.ActiveById = {}
    self.Live = {}
    self.Log = {}
    self.LogCap = 120
    self.LogHooks = {}
    self.Enabled = nil
    return self
end

function Notification:IsEnabled()
    if self.Enabled ~= nil then return self.Enabled end
    return true
end

function Notification:SetEnabled(Enabled: boolean)
    self.Enabled = Enabled == true
    for k in pairs(self.LogHooks) do pcall(k, nil) end
end

function Notification:PushLog(Config: any, Kind: string, Accent: Color3, IconId: any, Buttons: any)
    if not self:IsEnabled() then return nil end
    local Entry = {
        Title = Config.Title or "Notification",
        Description = Config.Description or "",
        Kind = Kind,
        Type = string.lower(tostring(Config.Type or Config.Kind or "info")),
        Accent = Accent,
        Icon = IconId,
        At = os.time(),
        Clock = os.clock(),
        Buttons = Buttons,
        Read = false,
    }
    table.insert(self.Log, 1, Entry)
    while #self.Log > self.LogCap do table.remove(self.Log) end
    for k in pairs(self.LogHooks) do pcall(k, Entry) end
    return Entry
end

function Notification:SubscribeLog(Callback: any)
    if type(Callback) ~= "function" then return function() end end
    self.LogHooks[Callback] = true
    return function() self.LogHooks[Callback] = nil end
end

function Notification:ClearLog()
    self.Log = {}
    for k in pairs(self.LogHooks) do pcall(k, nil) end
end

function Notification:UnreadCount()
    local Count = 0
    for _, v in ipairs(self.Log) do
        if not v.Read then Count += 1 end
    end
    return Count
end

function Notification:MarkAllRead()
    for _, v in ipairs(self.Log) do v.Read = true end
    for k in pairs(self.LogHooks) do pcall(k, nil) end
end

function Notification:Retheme()
    for k in pairs(self.Live) do pcall(k) end
end

function Notification:Init()
    if self.GUI then return end
    local ScreenGui = New("ScreenGui", {
        Name = Helpers.RandomName(),
        ZIndexBehavior = Enum.ZIndexBehavior.Global,
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
    }, self.CoreGui)
    Helpers.Protect(ScreenGui, self.CoreGui)
    self.GUI = New("Frame", {
        Name = "STX_Notification",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -20, 1, -52),
        Position = UDim2.new(1, -10, 0, 10),
        AnchorPoint = Vector2.new(1, 0),
        ZIndex = 999,
        Children = {
            New("UIListLayout", {
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 0),
            }),
        },
    }, ScreenGui)
end

local function NormalizeButtons(Config: { [string]: any }, Extra: any)
    local Raw = Config.Buttons or Config.Button or Config.Actions or Config.Options or (Extra and (Extra.Buttons or Extra.Actions))
    local List = {}
    if type(Raw) == "string" then
        table.insert(List, { Text = Raw, Callback = Config.Callback })
    elseif type(Raw) == "table" then
        if Raw.Text or Raw.Name or Raw.Title then
            table.insert(List, {
                Text = Raw.Text or Raw.Name or Raw.Title or "Okay",
                Callback = Raw.Callback or Raw.OnClick or Raw.Function,
                Primary = Raw.Primary or Raw.IsPrimary,
            })
        elseif #Raw > 0 then
            for _, v in ipairs(Raw) do
                if type(v) == "string" then
                    table.insert(List, { Text = v })
                elseif type(v) == "table" then
                    table.insert(List, {
                        Text = v.Text or v.Name or v.Title or "Button",
                        Callback = v.Callback or v.OnClick or v.Function,
                        Primary = v.Primary or v.IsPrimary,
                    })
                end
            end
        else
            for k, v in pairs(Raw) do
                table.insert(List, {
                    Text = tostring(k),
                    Callback = type(v) == "function" and v or (type(v) == "table" and (v.Callback or v.OnClick or v.Function)),
                    Primary = type(v) == "table" and (v.Primary or v.IsPrimary),
                })
            end
        end
    end
    return List
end

local PrimaryWords = { okay = true, ok = true, yes = true, confirm = true, accept = true, apply = true }

local function ResolveIcon(Value: any, Fallback: any)
    if type(Value) ~= "string" or Value == "" then return Fallback end
    if Kit.Icons[Value] then return Kit.Icons[Value] end
    if Value:find("^rbxassetid://") or Value:find("^rbxasset://") then return Value end
    if Value:find("^%d+$") then return "rbxassetid://" .. Value end
    return Fallback
end

function Notification:BuildCard(Accent: Color3, IconId: any, Card: any)
    local Body = New("Frame", {
        Name = "Body", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 1002,
        Children = {
            New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, Gap) }),
            Helpers.Padding(Pad, Pad, Pad, Pad),
        },
    }, Card)
    local Head = New("Frame", {
        Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, Icon), AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 1, ZIndex = 1002,
    }, Body)
    local IconTile = New("Frame", {
        Name = "IconTile", BackgroundColor3 = White, BorderSizePixel = 0, Size = UDim2.fromOffset(Icon, Icon), ZIndex = 1003,
        Children = { Corner(8) },
    }, Head)
    local TileTone = Kit.Tone(IconTile, Accent, Accent, 45)
    local IconImage = Kit.Icon(IconTile, IconId, 16, White, {
        Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 1004,
    })
    local TextColumn = New("Frame", {
        Name = "TextColumn", BackgroundTransparency = 1, Position = UDim2.fromOffset(Icon + Gap, 0),
        Size = UDim2.new(1, -(Icon + Gap), 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 1003,
        Children = { New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }) },
    }, Head)
    return Body, TileTone, IconImage, TextColumn
end

function Notification:BuildTimer(ButtonsList: any, HasButtons: any, Pick: any, Accent: Color3, Body: any, CreatedButtons: any)
    if HasButtons then
        local ButtonRow = New("Frame", {
            Name = "ButtonRow", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 2, ZIndex = 1003,
            Children = {
                New("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, 8),
                }),
            },
        }, Body)
        local Count = #ButtonsList
        local Width = UDim2.new(1 / Count, -math.floor(8 * (Count - 1) / Count), 1, 0)
        for k, v in ipairs(ButtonsList) do
            local Text = v.Text or "Button"
            local Primary = v.Primary
            if Primary == nil then Primary = Count == 1 or PrimaryWords[string.lower(Text)] == true end
            local Fill = Pick("Tile")
            local Slot = New("Frame", {
                Name = "Slot_" .. k, BackgroundTransparency = 1, Size = Width, LayoutOrder = k, ZIndex = 1003,
            }, ButtonRow)
            local Face
            local FaceTone
            if Primary then
                Face = New("Frame", {
                    Name = "Fill", BackgroundColor3 = White, BackgroundTransparency = 1,
                    Size = UDim2.fromScale(1, 1), ZIndex = 1003, Children = { Corner(8) },
                }, Slot)
                FaceTone = Kit.Tone(Face, Accent, Accent, 90)
            end
            local Button = New("TextButton", {
                Name = "Button_" .. k, BackgroundColor3 = Fill, BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1), LayoutOrder = k, ZIndex = 1004, AutoButtonColor = false, Font = Enum.Font.GothamBold,
                Text = Text, TextSize = 13, TextColor3 = Primary and White or Pick("SubText"), TextTransparency = 1,
                Children = { Corner(8) },
            }, Slot)
            table.insert(CreatedButtons, { Instance = Button, Data = v, Primary = Primary, Fill = Fill, Face = Face, FaceTone = FaceTone })
        end
    end
    local Track = New("Frame", {
        Name = "ProgressBarBackground", BackgroundColor3 = Pick("Track"), BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 3), LayoutOrder = 3, ZIndex = 1003, Children = { Corner(0, 1) },
    }, Body)
    local FillBar = New("Frame", {
        Name = "ProgressBarFill", BackgroundColor3 = White, BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0), ZIndex = 1004, Children = { Corner(0, 1) },
    }, Track)
    return Track, FillBar
end

function Notification:SetupFade(TitleLabel: any, CooldownLabel: any, DescriptionLabel: any, CreatedButtons: any, Track: any, Fill: any, Paint: any)
    Paint()
    self.Live[Paint] = true
    local Level = 1
    local function ApplyFade(Value: any)
        Level = Value
        TitleLabel.TextTransparency = Value
        CooldownLabel.TextTransparency = Value
        DescriptionLabel.TextTransparency = Value
        Track.BackgroundTransparency = math.clamp(0.55 + Value * 0.45, 0, 1)
        Fill.BackgroundTransparency = Value
        for _, v in ipairs(CreatedButtons) do
            if v.Face then
                v.Face.BackgroundTransparency = Value
            else
                v.Instance.BackgroundTransparency = math.clamp(0.1 + Value * 0.9, 0, 1)
            end
            v.Instance.TextTransparency = Value
        end
    end
    local Fade = setmetatable({}, {
        __index = function(_, Key)
            if Key == "v" then return Level end
            return nil
        end,
        __newindex = function(_, Key, Value)
            if Key == "v" then ApplyFade(Value) end
        end,
    })
    ApplyFade(1)
    return Fade
end

function Notification:Notify(Config: any, Extra: any)
    if not self.GUI then self:Init() end
    Config = Config or {}
    Extra = Extra or {}
    local Title = Config.Title or "Notification"
    local Description = Config.Description or ""
    local DisplayTime = Extra.Time or 3
    if Config.Id then
        local Existing = self.ActiveById[Config.Id]
        if Existing and Existing.Host and Existing.Host.Parent and not Existing.isDismissed then
            if Existing.TitleLabel and Existing.TitleLabel.Parent then Existing.TitleLabel.Text = Title end
            if Existing.DescLabel and Existing.DescLabel.Parent then Existing.DescLabel.Text = Description end
            if Existing.ResetTimer then Existing.ResetTimer(DisplayTime) end
            return Existing
        end
    end
    local MessageKey = Title .. "||" .. Description
    if self.ActiveMessages[MessageKey] then return end
    self.ActiveMessages[MessageKey] = true
    local ButtonsList = NormalizeButtons(Config, Extra)
    local HasButtons = #ButtonsList > 0
    local Pick = self.ThemeColor
    local Kind = Kinds[string.lower(tostring(Config.Type or Config.Kind or ""))]
    local Accent = Kind and Pick(Kind[2]) or Pick("Accent")
    local IconId = ResolveIcon(Config.Icon, Kind and Kind[1] or Kit.Icons.bell)
    self:PushLog(Config, Kind and (Config.Type or Config.Kind) or "info", Accent, IconId, ButtonsList)
    local DescriptionFont = Enum.Font.Gotham
    local DescriptionHeight = 0
    if Description ~= "" then
        DescriptionHeight = math.max(Services.TextService:GetTextSize(Description, DescriptionSize, DescriptionFont, Vector2.new(TextWidth, 10000)).Y, 14)
    end
    local HeadHeight = math.max(Icon, 16 + 2 + DescriptionHeight)
    local TotalHeight = Pad + HeadHeight + (HasButtons and (Gap + 28) or 0) + Gap + 3 + Pad
    local Host = New("Frame", {
        Name = "Toast", AnchorPoint = Vector2.new(1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.fromOffset(FullWidth, 0), ZIndex = 1000,
    }, self.GUI)
    local CardStroke = Stroke(Accent, 0.55, 1)
    local Card = New("Frame", {
        Name = "Card", BackgroundColor3 = White, BorderSizePixel = 0, ClipsDescendants = true,
        Size = UDim2.new(1, 0, 1, -SlotGap), ZIndex = 1001,
        Children = { Corner(12), CardStroke },
    }, Host)
    local CardTone = Kit.Tone(Card, Accent, Accent, 0)
    local Body, TileTone, IconImage, TextColumn = self:BuildCard(Accent, IconId, Card)
    local TitleRow = New("Frame", {
        Name = "TitleRow", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 1, ZIndex = 1003,
    }, TextColumn)
    local TitleLabel = Helpers.Label(Title, {
        Size = UDim2.new(1, -44, 1, 0), Font = Enum.Font.GothamBold, TextSize = 14, Color = Pick("Text"),
        Truncate = true, TextTransparency = 1, ZIndex = 1004, Parent = TitleRow,
    })
    local CooldownLabel = Helpers.Label("(" .. math.ceil(DisplayTime) .. "s)", {
        Anchor = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 40, 1, 0),
        Font = Enum.Font.GothamMedium, TextSize = 12, Color = Pick("Mute"), Align = Enum.TextXAlignment.Right,
        TextTransparency = 1, ZIndex = 1004, Parent = TitleRow,
    })
    local DescriptionLabel = Helpers.Label(Description, {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Font = DescriptionFont, TextSize = DescriptionSize,
        Color = Pick("SubText"), Wrapped = true, VAlign = Enum.TextYAlignment.Top, TextTransparency = 1,
        Visible = Description ~= "", LayoutOrder = 2, ZIndex = 1004, Parent = TextColumn,
    })
    local CreatedButtons = {}
    local Track, Fill = self:BuildTimer(ButtonsList, HasButtons, Pick, Accent, Body, CreatedButtons)
    local FillTone = Kit.Tone(Fill, Accent, Accent, 0)
    local function Paint()
        local KindColor = Kind and Pick(Kind[2]) or Pick("Accent")
        local Dark = Theme.Mix(Pick("Body"), Color3.new(0, 0, 0), 0.4)
        local Enabled = KindColor == Pick("Accent") and Pick("OnAccent") or Theme.OnColor(KindColor, Dark)
        local Hi = Theme.Mix(KindColor, White, 0.2)
        local Lo = Theme.Mix(KindColor, Color3.new(0, 0, 0), 0.3)
        CardTone.Color = ColorSequence.new(Theme.Mix(Pick("Card"), KindColor, 0.34), Pick("Body"))
        CardStroke.Color = KindColor
        TileTone.Color = ColorSequence.new(Hi, Lo)
        IconImage.ImageColor3 = Enabled
        FillTone.Color = ColorSequence.new(Lo, Hi)
        Track.BackgroundColor3 = Pick("Track")
        TitleLabel.TextColor3 = Pick("Text")
        CooldownLabel.TextColor3 = Pick("Mute")
        DescriptionLabel.TextColor3 = Pick("SubText")
        for _, v in ipairs(CreatedButtons) do
            if v.FaceTone then
                v.FaceTone.Color = ColorSequence.new(Hi, Lo)
                v.Instance.TextColor3 = Enabled
            else
                v.Instance.TextColor3 = Pick("SubText")
                v.Fill = Pick("Tile")
                v.Instance.BackgroundColor3 = v.Fill
            end
        end
    end
    local Fade = self:SetupFade(TitleLabel, CooldownLabel, DescriptionLabel, CreatedButtons, Track, Fill, Paint)
    local IsDismissed = false
    local Expanded = false
    local HandleRef
    local function CurrentHeight()
        local SizeY = Host.AbsoluteSize.Y
        local Interface = self.GUI.Parent and self.GUI.Parent:FindFirstChildOfClass("UIScale")
        local Scale = Interface and Interface.Scale > 0 and Interface.Scale or 1
        if SizeY > 0 then return math.max(SizeY / Scale - SlotGap, 1) end
        return TotalHeight
    end
    local function Refit()
        if IsDismissed or not Expanded or not Host.Parent then return end
        local Needed = Body.AbsoluteSize.Y
        if Needed <= 0 then return end
        local Interface = self.GUI.Parent and self.GUI.Parent:FindFirstChildOfClass("UIScale")
        local Scale = Interface and Interface.Scale > 0 and Interface.Scale or 1
        Needed /= Scale
        if math.abs(Needed - TotalHeight) > 0.75 then
            TotalHeight = Needed
            Motor.Tween(Host, { Size = UDim2.fromOffset(FullWidth, Needed + SlotGap) }, 0.2, "Quad.Out")
        end
    end
    local function DismissNotification()
        if IsDismissed then return end
        IsDismissed = true
        if HandleRef then HandleRef.isDismissed = true end
        Motor.CancelAll(Fill)
        Motor.CancelAll(Host)
        Motor.CancelAll(Card)
        local From = CurrentHeight()
        Host.Size = UDim2.fromOffset(FullWidth, From + SlotGap)
        Card.Size = UDim2.fromOffset(FullWidth, From)
        Card.Position = UDim2.fromOffset(0, 0)
        Motor.Tween(Card, { Position = UDim2.fromOffset(FullWidth + ExitReach, 0) }, ExitSlide, "Quad.In")
        task.wait(ExitSlide * 0.75)
        Motor.Tween(Host, { Size = UDim2.fromOffset(FullWidth, 0) }, ExitFold, "Quint.InOut")
        task.wait(ExitFold + 0.03)
        if Host and Host.Parent then Host:Destroy() end
        self.ActiveMessages[MessageKey] = nil
        self.Live[Paint] = nil
        if Config.Id then self.ActiveById[Config.Id] = nil end
    end
    for _, v in ipairs(CreatedButtons) do
        local Object, Data = v.Instance, v.Data
        Object.Activated:Connect(function()
            if IsDismissed then return end
            if type(Data.Callback) == "function" then
                task.spawn(function()
                    local Passed, Reason = pcall(Data.Callback)
                    if not Passed then warn("[Notification Callback Error]: " .. tostring(Reason)) end
                end)
            end
            task.spawn(DismissNotification)
        end)
    end
    local Remaining = DisplayTime
    local function RunProgress(Seconds: number)
        Motor.CancelAll(Fill)
        Fill.Size = UDim2.new(1, 0, 1, 0)
        Motor.Tween(Fill, { Size = UDim2.new(0, 0, 1, 0) }, math.max(Seconds, 0.05), "Linear")
    end
    Card.Position = UDim2.fromOffset(24, 0)
    Motor.Tween(Card, { Position = UDim2.fromOffset(0, 0) }, 0.32, "Quint.Out")
    Motor.Tween(Host, { Size = UDim2.fromOffset(FullWidth, TotalHeight + SlotGap) }, 0.32, "Quint.Out")
    task.delay(0.04, function()
        if IsDismissed then return end
        Expanded = true
        Motor.Tween(Fade, { v = 0 }, 0.26, "Sine.Out")
        RunProgress(DisplayTime)
    end)
    task.delay(0.6, Refit)
    task.delay(1.4, Refit)
    task.spawn(function()
        while Remaining > 0 and not IsDismissed do
            if CooldownLabel and CooldownLabel.Parent then
                CooldownLabel.Text = "(" .. math.ceil(Remaining) .. "s)"
            end
            task.wait(1)
            Remaining -=  1
        end
        if not IsDismissed then DismissNotification() end
    end)
    local Handle = {
        Host = Host, TitleLabel = TitleLabel, DescLabel = DescriptionLabel, CooldownLabel = CooldownLabel,
        ResetTimer = function(NewTime)
            Remaining = NewTime or DisplayTime
            if CooldownLabel and CooldownLabel.Parent then
                CooldownLabel.Text = "(" .. math.ceil(Remaining) .. "s)"
            end
            if Expanded and not IsDismissed then RunProgress(Remaining) end
            task.delay(0.05, Refit)
        end,
        Dismiss = function() task.spawn(DismissNotification) end,
        isDismissed = false,
    }
    HandleRef = Handle
    if Config.Id then self.ActiveById[Config.Id] = Handle end
    return Handle
end

return Notification
