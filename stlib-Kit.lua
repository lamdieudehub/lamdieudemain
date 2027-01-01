local Library = ...
local Services = Library.Services
local Motor = Library.Motor
local Theme = Library.Theme
local Helpers = Library.Helpers

local New, Corner, Stroke = Helpers.New, Helpers.Corner, Helpers.Stroke
local Radius, Fonts = Theme.Radius, Theme.Fonts
local White = Color3.new(1, 1, 1)
local Kit = {}

Kit.Icons = {
    home = "rbxassetid://101774616593808", crown = "rbxassetid://101774616593808", rocket = "rbxassetid://101774616593808",
    wifi = "rbxassetid://101774616593808", globe = "rbxassetid://101774616593808", cpu = "rbxassetid://101774616593808",
    clock = "rbxassetid://101774616593808", play = "rbxassetid://101774616593808", shield = "rbxassetid://101774616593808",
    star = "rbxassetid://101774616593808", trash = "rbxassetid://101774616593808", search = "rbxassetid://101774616593808",
    settings = "rbxassetid://101774616593808", user = "rbxassetid://101774616593808", link = "rbxassetid://101774616593808",
    copy = "rbxassetid://101774616593808", right = "rbxassetid://101774616593808", down = "rbxassetid://101774616593808",
    close = "rbxassetid://101774616593808", minus = "rbxassetid://101774616593808", maximize = "rbxassetid://101774616593808",
    palette = "rbxassetid://101774616593808", layers = "rbxassetid://101774616593808", activity = "rbxassetid://101774616593808",
    check = "rbxassetid://101774616593808", arrow = "rbxassetid://101774616593808", chat = "rbxassetid://101774616593808",
    music = "rbxassetid://101774616593808", users = "rbxassetid://101774616593808", gauge = "rbxassetid://101774616593808",
    server = "rbxassetid://101774616593808", power = "rbxassetid://101774616593808", sliders = "rbxassetid://101774616593808",
    info = "rbxassetid://101774616593808", save = "rbxassetid://101774616593808", key = "rbxassetid://101774616593808",
    lock = "rbxassetid://101774616593808", pin = "rbxassetid://101774616593808", dashboard = "rbxassetid://101774616593808",
    verified = "rbxassetid://101774616593808", pointer = "rbxassetid://101774616593808",
    bell = "rbxassetid://101774616593808", alert = "rbxassetid://101774616593808", checkCircle = "rbxassetid://101774616593808",
    xCircle = "rbxassetid://101774616593808", list = "rbxassetid://101774616593808", chevrons = "rbxassetid://101774616593808",
    eye = "rbxassetid://101774616593808", eyeOff = "rbxassetid://101774616593808", expand = "rbxassetid://101774616593808",
    grip = "rbxassetid://101774616593808",
}

Kit.Brands = {
    discord = { Icon = "rbxassetid://101774616593808" },
    tiktok = { Icon = "http://www.roblox.com/asset/?id=14620084334" },
}

function Kit.Brand(Name: any)
    if type(Name) ~= "string" then return nil end
    return Kit.Brands[string.lower(Name)]
end

Kit.Logo = "rbxassetid://101774616593808"
Kit.Motion = { Fast = 0.12, Base = 0.2, Slow = 0.32, Ease = "Quint.Out", Pop = "Back.Out", Soft = "Sine.Out" }

function Kit.Tone(Object: Instance, From: any, Goal: any, Rotation: number?)
    Object.BackgroundColor3 = White
    return New("UIGradient", { Name = "Tone", Color = ColorSequence.new(From, Goal), Rotation = Rotation or 90 }, Object)
end

local RippleImage = "rbxassetid://101774616593808"
local RippleColor = Color3.fromRGB(240, 230, 255)
local RippleTime = 0.38
local RippleHosts = setmetatable({}, { __mode = "k" })
local RippleZ = setmetatable({}, { __mode = "k" })

local function ChainScale(Object: Instance)
    local Scale = 1
    local Node = Object
    while Node and not Node:IsA("ScreenGui") do
        local Interface = Node:FindFirstChildOfClass("UIScale")
        if Interface and Interface.Scale > 0 then Scale *= Interface.Scale end
        Node = Node.Parent
    end
    if Scale <= 0 then return 1 end
    return Scale
end

local function TopZ(Object: Instance)
    local Cached = RippleZ[Object]
    if Cached then return Cached end
    local Depth = 1
    for _, v in ipairs(Object:GetDescendants()) do
        if v:IsA("GuiObject") and v.ZIndex > Depth then Depth = v.ZIndex end
    end
    RippleZ[Object] = Depth
    return Depth
end

local function Splash(Button: GuiButton?, X: any, Y: any)
    if Motor.Lite or not Button.Parent then return end
    local Old = RippleHosts[Button]
    if Old and Old.Parent then Old:Destroy() end
    RippleHosts[Button] = nil
    local Gui = Button:FindFirstAncestorWhichIsA("ScreenGui")
    if not Gui then return end
    local Target, Node = Button, Button
    while Node.Parent and not Node.Parent:IsA("ScreenGui") do
        Node = Node.Parent
        Target = Node
    end
    local Point, Area = Button.AbsolutePosition, Button.AbsoluteSize
    local From = Target.AbsolutePosition
    local Scale = ChainScale(Target)
    local Ratio = ChainScale(Button) / Scale
    local Width, Height = Area.X / Scale, Area.Y / Scale
    if Width < 2 or Height < 2 then return end
    local OriginX, OriginY = Width / 2, Height / 2
    if X and Y then
        local RelativeX, RelativeY = (X - Point.X) / Scale, (Y - Point.Y) / Scale
        if RelativeX >= 0 and RelativeY >= 0 and RelativeX <= Width and RelativeY <= Height then
            OriginX, OriginY = RelativeX, RelativeY
        end
    end
    local Host = New("Frame", {
        Name = "ClickRipple", BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true,
        Active = false, ZIndex = TopZ(Target) + 1,
        Position = UDim2.fromOffset((Point.X - From.X) / Scale, (Point.Y - From.Y) / Scale),
        Size = UDim2.fromOffset(Width, Height),
    }, Target)
    RippleHosts[Button] = Host
    local Edge = Button:FindFirstChildOfClass("UICorner")
    if Edge then
        local Rounding = Edge.CornerRadius
        New("UICorner", { CornerRadius = UDim.new(Rounding.Scale, Rounding.Offset * Ratio) }, Host)
    end
    local ReachX = math.max(OriginX, Width - OriginX)
    local ReachY = math.max(OriginY, Height - OriginY)
    local Reach = math.sqrt(ReachX * ReachX + ReachY * ReachY)
    local Diameter = math.max(Reach * 2, Height * 1.4)
    local Circle = New("ImageLabel", {
        Name = "Circle", BackgroundTransparency = 1, Image = RippleImage, ImageColor3 = RippleColor,
        ImageTransparency = 0.68, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(6, 6),
        Position = UDim2.fromOffset(OriginX, OriginY), ZIndex = TopZ(Target) + 2, Active = false,
    }, Host)
    Motor.Tween(Circle, { Size = UDim2.fromOffset(Diameter, Diameter), ImageTransparency = 1 }, RippleTime, "Cubic.Out", function()
        if Host.Parent then Host:Destroy() end
        if RippleHosts[Button] == Host then RippleHosts[Button] = nil end
    end)
end

function Kit.HoldScroll(Object: Instance)
    local Held = {}
    local Node = Object.Parent
    while Node do
        if Node:IsA("ScrollingFrame") and Node.ScrollingEnabled then
            Node.ScrollingEnabled = false
            Held[#Held + 1] = Node
        end
        Node = Node.Parent
    end
    return function()
        for _, v in ipairs(Held) do v.ScrollingEnabled = true end
        Held = {}
    end
end

function Kit.Highlight(Frame: GuiObject?, Strength: any)
    if not Frame or Frame:FindFirstChild("TopHighlight") then return end
    local Object = New("Frame", {
        Name = "TopHighlight", BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 1 - (tonumber(Strength) or 0.055),
        BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1), ZIndex = 2,
    }, Frame)
    New("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(0.45, 0.45),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, Object)
    return Object
end

function Kit.Ripple(Button: GuiButton?)
    if not Button or not Button:IsA("GuiButton") then return end
    Button.Activated:Connect(function(Input: InputObject?)
        local Point = Input and Input.Position
        pcall(Splash, Button, Point and Point.X, Point and Point.Y)
    end)
end

function Kit.Card(Window: any, Parent: Instance, Options: { [string]: any }?)
    Options = Options or {}
    local Palette = Window:Theme()
    local Role = Options.Role or "Card"
    local Line = Options.Stroke and Stroke(Palette.Line, 0, 1) or nil
    local Props = {
        Name = Options.Name or "Card", BackgroundColor3 = Options.Tone and White or Palette[Role], BackgroundTransparency = Options.Transparency or 0,
        BorderSizePixel = 0, Size = Options.Size or UDim2.new(1, 0, 0, Options.Height or 46), LayoutOrder = Options.Order or 0,
        Visible = Options.Visible ~= false, ZIndex = Options.ZIndex or 1, ClipsDescendants = Options.Clip or false,
        Children = { Corner(Options.Radius or Radius.Card), Line },
    }
    if Options.Auto then Props.AutomaticSize = Enum.AutomaticSize.Y end
    if Options.Position then Props.Position = Options.Position end
    if Options.Anchor then Props.AnchorPoint = Options.Anchor end
    if Options.Button then
        Props.Text = ""
        Props.AutoButtonColor = false
    end
    local Frame = New(Options.Button and "TextButton" or "Frame", Props, Parent)
    local Card = { Frame = Frame, Window = Window, Role = Role, Line = Line }
    if Options.Tone then Card.Tone = Kit.Tone(Frame, Palette[Options.Tone[1]], Palette[Options.Tone[2]], Options.Tone[3]) end
    return Frame, Card
end

local Styles = {
    Hero = { Fonts.Hero, 34, "Text" },
    Display = { Fonts.Hero, 26, "Text" },
    HeaderTitle = { Fonts.Hero, 20, "Text" },
    HeaderSub = { Fonts.Body, 14, "SubText" },
    DialogTitle = { Fonts.Title, 18, "Text" },
    DialogSub = { Fonts.Light, 13, "Mute" },
    Menu = { Fonts.Title, 16, "Text" },
    Title = { Fonts.Title, 16, "Text" },
    Head = { Fonts.Title, 14, "Text" },
    Body = { Fonts.Body, 14, "Text" },
    Small = { Fonts.Body, 13, "Text" },
    Sub = { Fonts.Light, 13, "SubText" },
    Cap = { Fonts.Light, 12, "Mute" },
    Tag = { Fonts.Title, 12, "SubText" },
}

Kit.Styles = Styles

function Kit.Text(Window: any, Text: string, Style: any, Options: { [string]: any }?)
    local State = Styles[Style or "Body"]
    local Settings = { Font = State[1], TextSize = State[2], Color = Window:Theme()[State[3]] }
    if Options then
        for k, v in pairs(Options) do Settings[k] = v end
    end
    return Window.TLabel(Text, Settings)
end

function Kit.Plain(Window: any, Text: string, Style: any, Options: { [string]: any }?)
    local State = Styles[Style or "Body"]
    local Settings = { Font = State[1], TextSize = State[2], Color = Window:Theme()[State[3]] }
    if Options then
        for k, v in pairs(Options) do Settings[k] = v end
    end
    return Helpers.Label(Text, Settings)
end

function Kit.CardText(Window: any, Card: GuiObject, Title: any, Description: any, Options: { [string]: any }?)
    Options = Options or {}
    local Left, Right, Pad = Options.Left or 16, Options.Right or 16, Options.PadY or 14
    if type(Description) ~= "string" or Description == "" then
        local Only = Kit.Text(Window, Title, Options.Style or "Head", {
            Name = "Title", Position = UDim2.fromOffset(Left, 0), Size = UDim2.new(1, -(Left + Right), 1, 0),
            Truncate = true, ZIndex = 3, Parent = Card,
        })
        return Only, Only
    end
    local Column = New("Frame", {
        Name = "Text", BackgroundTransparency = 1, Position = UDim2.fromOffset(Left, 0), ZIndex = 2,
        Size = UDim2.new(1, -(Left + Right), 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        Children = {
            New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }),
            New("UIPadding", { PaddingTop = UDim.new(0, Pad), PaddingBottom = UDim.new(0, Pad) }),
        },
    }, Card)
    local TitleLabel = Kit.Text(Window, Title, Options.Style or "Head", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Truncate = true, LayoutOrder = 1,
        ZIndex = 3, Parent = Column,
    })
    local DescriptionLabel = Kit.Text(Window, Description, "Sub", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Wrapped = true,
        VAlign = Enum.TextYAlignment.Top, LayoutOrder = 2, ZIndex = 3, Parent = Column,
    })
    return Column, TitleLabel, DescriptionLabel
end

function Kit.ChipBox(Window: any, Parent: Instance, Options: { [string]: any }?)
    Options = Options or {}
    local Palette = Window:Theme()
    return New("Frame", {
        Name = Options.Name or "Chip", BackgroundColor3 = Palette[Options.Role or "Well"], BackgroundTransparency = Options.Transparency or 0,
        BorderSizePixel = 0, AnchorPoint = Options.Anchor, Position = Options.Position, Size = Options.Size or UDim2.fromOffset(80, 28),
        ZIndex = Options.ZIndex or 3, Children = { Corner(Options.Radius or Radius.Chip) },
    }, Parent)
end

function Kit.Icon(Parent: Instance, Id: any, Size: any, Color: Color3?, Options: { [string]: any }?)
    local Props = {
        BackgroundTransparency = 1, Image = Id, ImageColor3 = Color or White,
        Size = UDim2.fromOffset(Size, Size), BorderSizePixel = 0,
    }
    if Options then
        for k, v in pairs(Options) do Props[k] = v end
    end
    return New("ImageLabel", Props, Parent)
end

function Kit.IconTile(Window: any, Parent: Instance, Id: any, Size: any, Options: { [string]: any }?)
    Options = Options or {}
    local Palette = Window:Theme()
    local Natural = Options.Natural == true
    local Tile = New("Frame", {
        Name = "IconTile", BackgroundColor3 = Options.Fill or Palette[Natural and "Line" or "Tile"], BorderSizePixel = 0,
        Size = UDim2.fromOffset(Size, Size), AnchorPoint = Options.Anchor, Position = Options.Position,
        Children = { Corner(Options.Radius or Radius.Tile) },
    }, Parent)
    local Look = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }
    if Natural then Look.ScaleType = Enum.ScaleType.Fit end
    local Icon = Kit.Icon(Tile, Id, math.floor(Size * (Options.Ratio or (Natural and 0.62 or 0.5))),
        Natural and White or (Options.Color or Palette.AccentLight), Look)
    return Tile, Icon
end

function Kit.SectionTitle(Window: any, Parent: Instance, Text: string, Order: number?, Top: any)
    Top = Top or 0
    local Row = New("Frame", {
        Name = "SectionTitle", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30 + Top), LayoutOrder = Order or 0,
    }, Parent)
    local Label = Kit.Text(Window, Text, "Menu", {
        Position = UDim2.new(0, 4, 0, Top), Size = UDim2.new(1, -8, 0, 30), Truncate = true, Parent = Row,
    })
    return Row, Label
end

function Kit.Badge(Window: any, Parent: Instance, Text: string, Options: { [string]: any }?)
    Options = Options or {}
    local Palette = Window:Theme()
    local Depth = Options.ZIndex or 3
    local Frame = New("Frame", {
        Name = Options.Name or "Badge", BackgroundColor3 = Palette.Accent, BorderSizePixel = 0, Size = Options.Size or UDim2.fromOffset(24, 18),
        AnchorPoint = Options.Anchor, Position = Options.Position, LayoutOrder = Options.Order or 0, ZIndex = Depth, Children = { Corner(0, 1) },
    }, Parent)
    local Label = Kit.Plain(Window, Text, "Tag", {
        Size = UDim2.new(1, 0, 1, 0), Color = Palette.OnAccent, Align = Enum.TextXAlignment.Center, TextSize = 12,
        ZIndex = Depth + 1, Parent = Frame,
    })
    return Frame, Label
end

function Kit.Input(Window: any, Parent: Instance, Options: { [string]: any }?)
    Options = Options or {}
    local Palette = Window:Theme()
    local Depth = Options.ZIndex or 3
    local Rim = Stroke(Palette.Line, 0.5, 1)
    Rim.Name = "Edge"
    local Pill = New("Frame", {
        Name = Options.Name or "InputPill", BackgroundColor3 = Palette.Well, BorderSizePixel = 0, AnchorPoint = Options.Anchor,
        Position = Options.Position, Size = Options.Size or UDim2.new(1, 0, 0, 34), LayoutOrder = Options.Order or 0, ZIndex = Depth,
        Children = { Corner(Options.Radius or 12), Rim },
    }, Parent)
    local Box = New("TextBox", {
        Name = Options.BoxName or "Input", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(14, 0),
        Size = UDim2.new(1, -28, 1, 0), Font = Enum.Font.GothamMedium, TextColor3 = Palette.Text,
        PlaceholderColor3 = Palette.Mute, PlaceholderText = Options.Placeholder or "Enter here...", TextSize = Options.TextSize or 14,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = Options.Text or "",
        ClearTextOnFocus = false, ZIndex = Depth + 1,
    }, Pill)
    Box.Focused:Connect(function()
        Motor.Tween(Rim, { Color = Window:Theme().Accent }, 0.18, "Quad.Out")
    end)
    Box.FocusLost:Connect(function()
        Motor.Tween(Rim, { Color = Window:Theme().Line }, 0.22, "Quad.Out")
    end)
    return Pill, Box, Rim
end

local Sizes = {
    Normal = { W = 50, H = 28, Knob = 20, Pad = 4, Stretch = 6 },
    Compact = { W = 40, H = 22, Knob = 16, Pad = 3, Stretch = 4 },
}

function Kit.Switch(Window: any, Parent: Instance, State: any, Options: { [string]: any }?)
    Options = Options or {}
    local Palette = Window:Theme()
    local Match = Options.Compact and Sizes.Compact or Sizes.Normal
    local Key = Match.Knob
    local OffX, OnMove = Match.Pad, Match.W - Key - Match.Pad
    local function Rest(Enabled: boolean?) return UDim2.new(0, Enabled and OnMove or OffX, 0.5, 0) end
    local Edge = Stroke(State and Palette.AccentLight or Palette.Line, 0.65, 1)
    Edge.Name = "Edge"
    local Track = New("Frame", {
        Name = "Switch", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -(Options.Inset or 16), 0.5, 0),
        Size = UDim2.fromOffset(Match.W, Match.H), BackgroundColor3 = State and Palette.Accent or Palette.Well, BorderSizePixel = 0,
        Children = { Corner(0, 1), Edge },
    }, Parent)
    local Knob = New("Frame", {
        Name = "Knob", AnchorPoint = Vector2.new(0, 0.5), Position = Rest(State),
        Size = UDim2.fromOffset(Key, Key), BackgroundColor3 = State and White or Palette.Mute, BorderSizePixel = 0,
        Children = { Corner(0, 1) },
    }, Track)
    local Api = { Track = Track, Knob = Knob, Edge = Edge, State = State == true }
    function Api.Press(Down: boolean?)
        Api.Held = Down == true
        if Down then
            Motor.Tween(Knob, {
                Size = UDim2.fromOffset(Key + Match.Stretch, Key), Position = UDim2.new(0, Api.State and OnMove - Match.Stretch or OffX, 0.5, 0),
            }, 0.08, "Quad.Out")
        else
            Motor.Tween(Knob, { Size = UDim2.fromOffset(Key, Key), Position = Rest(Api.State) }, 0.12, "Quad.Out")
        end
    end
    function Api.Set(Enabled: boolean, Animate: boolean)
        local Colors = Window:Theme()
        Api.State = Enabled == true
        Api.Held = false
        local Fill = Api.State and Colors.Accent or Colors.Well
        local Rim = Api.State and Colors.AccentLight or Colors.Line
        local Face = Api.State and White or Colors.Mute
        if Animate == false then
            Motor.Set(Knob, { Position = Rest(Api.State), Size = UDim2.fromOffset(Key, Key), BackgroundColor3 = Face })
            Motor.Set(Track, { BackgroundColor3 = Fill })
            Motor.Set(Edge, { Color = Rim })
        else
            Motor.Tween(Knob, { Position = Rest(Api.State), Size = UDim2.fromOffset(Key, Key) }, 0.26, "Back.Out")
            Motor.Tween(Knob, { BackgroundColor3 = Face }, 0.18, "Quad.Out")
            Motor.Tween(Track, { BackgroundColor3 = Fill }, 0.18, "Quad.Out")
            Motor.Tween(Edge, { Color = Rim }, 0.18, "Quad.Out")
        end
    end
    return Api
end

function Kit.ReleaseOnLift(Window: any, Api: any, Input: any)
    local Held = Window.HeldPresses
    if not Held then
        Held = {}
        Window.HeldPresses = Held
        local function Release(InputEnded: boolean)
            for k, v in pairs(Held) do
                local MouseRelease = v and v.UserInputType == Enum.UserInputType.MouseButton1
                    and InputEnded.UserInputType == Enum.UserInputType.MouseButton1
                if InputEnded == v or MouseRelease then
                    Held[k] = nil
                    if k.Held then k.Press(false) end
                end
            end
        end
        Window:Bind(Services.UserInputService.InputEnded, Release)
        Window:Bind(Services.UserInputService.TouchEnded, Release)
    end
    Held[Api] = Input or true
end

function Kit.ToggleRow(Window: any, Parent: Instance, Options: any)
    local Description = type(Options.Description) == "string" and Options.Description ~= "" and Options.Description or nil
    local Icon = type(Options.Icon) == "string" and Options.Icon ~= "" and Options.Icon or nil
    local Height = Options.Height or (Icon and 58 or 48)
    local Frame, Card = Kit.Card(Window, Parent, {
        Button = true, Name = Options.Name or "Toggle", Height = Height, Auto = Description ~= nil,
        Order = Options.Order, Role = Options.Role, Radius = Options.Radius, Visible = Options.Visible, Size = Options.Size, Position = Options.Position,
    })
    local Left = 16
    if Icon then
        Kit.IconTile(Window, Frame, Icon, 36, { Anchor = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) })
        Left = 62
    end
    local _, TitleLabel, DescriptionLabel = Kit.CardText(Window, Frame, Options.Title, Description, { Left = Left, Right = Options.TextRight or 84, Style = Options.Style })
    local Sw = Kit.Switch(Window, Frame, Options.State == true, { Inset = Options.Inset, Compact = Height < 40 })
    local function PaintTitle(Enabled: boolean?, Animate: boolean)
        local Goal = { TextColor3 = Enabled and Window:Theme().Text or Window:Theme().SubText }
        if Animate == false then Motor.Set(TitleLabel, Goal) else Motor.Tween(TitleLabel, Goal, 0.18, "Quad.Out") end
    end
    PaintTitle(Sw.State, false)
    local SetSwitch = Sw.Set
    function Sw.Set(Enabled: boolean, Animate: boolean)
        SetSwitch(Enabled, Animate)
        PaintTitle(Sw.State, Animate)
    end
    Kit.Ripple(Frame)
    Frame.InputBegan:Connect(function(Input: InputObject)
        if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then return end
        Sw.Press(true)
        Kit.ReleaseOnLift(Window, Sw, Input)
    end)
    Frame.MouseLeave:Connect(function() if Sw.Held then Sw.Press(false) end end)
    local Row = { Frame = Frame, Card = Card, Switch = Sw, Title = TitleLabel, Desc = DescriptionLabel }
    function Row.SetEnabled(Enabled: any, Animate: boolean)
        local First = Enabled and 0 or 0.5
        local function Go(Object: Instance, Goal: any)
            if Animate == false then Motor.Set(Object, Goal) else Motor.Tween(Object, Goal, 0.2, "Quad.Out") end
        end
        Go(TitleLabel, { TextTransparency = First })
        if DescriptionLabel then Go(DescriptionLabel, { TextTransparency = First }) end
        Go(Sw.Track, { BackgroundTransparency = First })
        Go(Sw.Knob, { BackgroundTransparency = First })
        Go(Sw.Edge, { Transparency = First })
    end
    return Row
end

function Kit:BuildSlider(Window: any, Parent: Instance, Options: { [string]: any })
    local Palette = Window:Theme()
    local Frame, Card = Kit.Card(Window, Parent, { Name = Options.Name or "Slider", Height = 80, Order = Options.Order })
    local Title = Kit.Text(Window, Options.Title, "Head", {
        Name = "Title", Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -108, 0, 24), Truncate = true, ZIndex = 3, Parent = Frame,
    })
    local ValueBox = New("Frame", {
        Name = "ValueBox", BackgroundColor3 = Palette.Well, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -16, 0, 10), Size = UDim2.fromOffset(60, 28), ZIndex = 3,
        Children = { Corner(9), Stroke(Palette.Line, 0.5, 1) },
    }, Frame)
    local Value = New("TextBox", {
        Name = "Value", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, -8, 1, 0), Position = UDim2.fromOffset(4, 0),
        Font = Enum.Font.GothamBold, Text = Options.Text or "", TextSize = 14, TextColor3 = Palette.AccentLight,
        TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
        ClearTextOnFocus = false, TextEditable = Options.Editable ~= false, ZIndex = 4,
    }, ValueBox)
    local Rim = Stroke(Palette.Line, 0.5, 1)
    Rim.Name = "Edge"
    local Track = New("Frame", {
        Name = "Track", BackgroundColor3 = Palette.Well, BorderSizePixel = 0, Position = UDim2.fromOffset(16, 51),
        Size = UDim2.new(1, -32, 0, 14), ZIndex = 2, Children = { Corner(0, 1), Rim },
    }, Frame)
    local Ratio = math.clamp(Options.Ratio or 0, 0, 1)
    local Fill = New("Frame", {
        Name = "Fill", BorderSizePixel = 0, Size = UDim2.new(Ratio, 0, 1, 0), ZIndex = 3, Children = { Corner(0, 1) },
    }, Track)
    Kit.Tone(Fill, Palette.AccentDark, Palette.Accent, 0)
    local Thumb = New("Frame", {
        Name = "Thumb", BackgroundColor3 = Palette.AccentLight, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(Ratio, 0, 0.5, 0), Size = UDim2.fromOffset(22, 22), ZIndex = 5, Children = { Corner(0, 1) },
    }, Track)
    local Face = New("Frame", {
        Name = "Face", BackgroundColor3 = White, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -6, 1, -6), ZIndex = 6, Children = { Corner(0, 1) },
    }, Thumb)
    New("Frame", {
        Name = "Dot", BackgroundColor3 = Palette.AccentLight, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(7, 7), ZIndex = 7, Children = { Corner(0, 1) },
    }, Face)
    local Hit = New("TextButton", {
        Name = "HitArea", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
        Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 0, 42), ZIndex = 6,
    }, Frame)
    local Api = { Frame = Frame, Card = Card, Title = Title, ValueBox = ValueBox, Value = Value, Track = Track, Fill = Fill, Thumb = Thumb, Hit = Hit }
    local LastValuePulse, ValueTiltDirection = 0, 1
    function Api.SetValueText(Text: any, Animate: boolean?)
        Text = tostring(Text or "")
        if Value.Text == Text then return end
        Value.Text = Text
        if Animate then
            local Now = os.clock()
            if Now - LastValuePulse >= 0.075 then
                LastValuePulse = Now
                Motor.CancelAll(Value)
                Value.TextSize = 17
                Value.Rotation = ValueTiltDirection * 12
                ValueTiltDirection = -ValueTiltDirection
                Motor.Tween(Value, { TextSize = 14, Rotation = 0 }, 0.14, "Quad.Out")
            end
        end
    end
    function Api.Show(Red: any, Animate: boolean?)
        Red = math.clamp(Red, 0, 1)
        if Animate then
            Motor.Tween(Fill, { Size = UDim2.new(Red, 0, 1, 0) }, 0.18, "Quint.Out")
            Motor.Tween(Thumb, { Position = UDim2.new(Red, 0, 0.5, 0) }, 0.18, "Quint.Out")
        else
            Motor.Set(Fill, { Size = UDim2.new(Red, 0, 1, 0) })
            Motor.Set(Thumb, { Position = UDim2.new(Red, 0, 0.5, 0) })
        end
    end
    function Api.Press(Down: boolean?)
        Motor.Tween(Thumb, { Size = Down and UDim2.fromOffset(26, 26) or UDim2.fromOffset(22, 22) }, Down and 0.14 or 0.18, Down and "Back.Out" or "Quad.Out")
    end
    function Api.RatioAt(X: any)
        return math.clamp((X - Track.AbsolutePosition.X) / math.max(Track.AbsoluteSize.X, 1), 0, 1)
    end
    return Hit, Api
end

function Kit:BindSlider(Window: any, Options: { [string]: any }, Hit: any, Api: any)
    local OnInput = Options.OnInput or function() end
    local ActiveInput, ReleaseScroll
    local function Finish(Input: any)
        if not ActiveInput then return end
        local IsMouseRelease = ActiveInput.UserInputType == Enum.UserInputType.MouseButton1
            and Input.UserInputType == Enum.UserInputType.MouseButton1
        local IsTouchRelease = ActiveInput.UserInputType == Enum.UserInputType.Touch
            and Input.UserInputType == Enum.UserInputType.Touch
        if Input ~= ActiveInput and not IsMouseRelease and not IsTouchRelease then return end
        ActiveInput = nil
        if Window.ActiveSlider == Api then Window.ActiveSlider = nil end
        if ReleaseScroll then ReleaseScroll() end
        ReleaseScroll = nil
        Api.Press(false)
        local FinalX = Input.Position.X
        if IsMouseRelease then
            local Passed, Mouse = pcall(function() return Services.UserInputService:GetMouseLocation() end)
            if Passed and Mouse then FinalX = Mouse.X end
        end
        OnInput(Api.RatioAt(FinalX), true)
    end
    local function Begin(Input: any)
        if ActiveInput ~= nil or (Window.ActiveSlider and Window.ActiveSlider ~= Api) then return end
        if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then return end
        ActiveInput = Input
        Window.ActiveSlider = Api
        ReleaseScroll = Kit.HoldScroll(Hit)
        Api.Press(true)
        OnInput(Api.RatioAt(Input.Position.X), false)
    end
    Hit.InputBegan:Connect(Begin)
    function Api.Drag(Input: any)
        if Input == ActiveInput or (ActiveInput.UserInputType == Enum.UserInputType.MouseButton1
            and Input.UserInputType == Enum.UserInputType.MouseMovement) then
            OnInput(Api.RatioAt(Input.Position.X), false)
        end
    end
    Api.Finish = Finish
    if not Window.SliderBound then
        Window.SliderBound = true
        Window:Bind(Services.UserInputService.InputChanged, function(Input: InputObject)
            if Window.ActiveSlider then Window.ActiveSlider.Drag(Input) end
        end)
        Window:Bind(Services.UserInputService.InputEnded, function(Input: InputObject)
            if Window.ActiveSlider then Window.ActiveSlider.Finish(Input) end
        end)
    end
end

function Kit.Slider(Window: any, Parent: Instance, Options: { [string]: any })
    local Hit, Api = Kit:BuildSlider(Window, Parent, Options)
    Kit:BindSlider(Window, Options, Hit, Api)
    return Api
end

local Action = {
    Soft = { Fill = "Tile", Edge = "Line", Text = "AccentLight" },
    Strong = { Fill = "AccentDeep", Edge = "Accent", Text = "Text" },
}

function Kit.ActionButton(Window: any, Parent: Instance, Text: string, Options: { [string]: any }?)
    Options = Options or {}
    local Value = Action[Options.Variant or "Soft"]
    local Palette = Window:Theme()
    local Edge = Stroke(Palette[Value.Edge], 0.6, 1)
    Edge.Name = "Edge"
    local Pad = Options.PadX or 16
    local Button = New("TextButton", {
        Name = Options.Name or "Action", BackgroundColor3 = Palette[Value.Fill], BorderSizePixel = 0, AutoButtonColor = false, Text = Text,
        Font = Enum.Font.GothamBold, TextSize = Options.TextSize or 14, TextColor3 = Palette[Value.Text], LayoutOrder = Options.Order or 0,
        Size = UDim2.fromOffset(Options.Width or 0, Options.Height or 30), AutomaticSize = Options.Width and Enum.AutomaticSize.None or Enum.AutomaticSize.X,
        ZIndex = Options.ZIndex or 5, Children = { Corner(Options.Radius or 10), Edge, New("UIPadding", { PaddingLeft = UDim.new(0, Pad), PaddingRight = UDim.new(0, Pad) }) },
    }, Parent)
    if Window.TRegister then Window.TRegister(Button, Text) end
    return Button, Edge
end

return Kit
