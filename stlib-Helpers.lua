local Library = ...
local Services = Library.Services
local Theme = Library.Theme

local Helpers = {}
local Purple = Theme.Themes.Purple

local function Rgb(Red: any, Green: any, Second: any) return Color3.fromRGB(Red, Green, Second) end

Helpers.Rgb = Rgb
Helpers.KeepFont = setmetatable({}, { __mode = "k" })

function Helpers.Hex(Text: any, Fallback: any)
    Fallback = Fallback or Purple.AccentLight
    if typeof(Text) == "Color3" then return Text end
    if type(Text) ~= "string" then return Fallback end
    Text = Text:gsub("#", ""):gsub("%s+", "")
    if #Text == 6 then
        local Red = tonumber(Text:sub(1, 2), 16)
        local Green = tonumber(Text:sub(3, 4), 16)
        local Second = tonumber(Text:sub(5, 6), 16)
        if Red and Green and Second then return Rgb(Red, Green, Second) end
    end
    return Fallback
end

function Helpers.ToHex(Color: Color3): string
    return string.format("#%02X%02X%02X",
        math.clamp(math.floor(Color.R * 255 + 0.5), 0, 255),
        math.clamp(math.floor(Color.G * 255 + 0.5), 0, 255),
        math.clamp(math.floor(Color.B * 255 + 0.5), 0, 255))
end

local GuiBases = {
    Frame = true, TextLabel = true, TextButton = true, TextBox = true, ImageLabel = true, ImageButton = true,
    ScrollingFrame = true, ViewportFrame = true, CanvasGroup = true, VideoFrame = true,
}

local function SetProp(Object: Instance, Prop: string, Value: any) Object[Prop] = Value end

local function SetProps(Object: Instance, Props: { [string]: any })
    for k, v in pairs(Props) do
        if k ~= "Children" and k ~= "Parent" then Object[k] = v end
    end
end

function Helpers.New(Class: any, Props: { [string]: any }?, Parent: Instance)
    local Object = Instance.new(Class)
    Props = Props or {}
    if GuiBases[Class] and Props.BorderSizePixel == nil then Object.BorderSizePixel = 0 end
    if not pcall(SetProps, Object, Props) then
        for k, v in pairs(Props) do
            if k ~= "Children" and k ~= "Parent" then pcall(SetProp, Object, k, v) end
        end
    end
    if Props.Children then
        for _, v in ipairs(Props.Children) do
            v.Parent = Object
        end
    end
    Object.Parent = Props.Parent or Parent
    return Object
end

function Helpers.Corner(Radius: number?, Scale: any)
    return Helpers.New("UICorner", { CornerRadius = UDim.new(Scale or 0, Radius or 6) })
end

function Helpers.Stroke(Color: Color3?, Transparency: number?, Thickness: number?)
    return Helpers.New("UIStroke", {
        Color = Color or Purple.Accent,
        Transparency = Transparency or 0.7,
        Thickness = Thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
end

function Helpers.Gradient(Colors: any, Rotation: number?)
    local Points = {}
    for k, v in ipairs(Colors) do
        Points[k] = ColorSequenceKeypoint.new((k - 1) / math.max(#Colors - 1, 1), v)
    end
    return Helpers.New("UIGradient", { Color = ColorSequence.new(Points), Rotation = Rotation or 90 })
end

function Helpers.Padding(Top: any, Right: any, Bottom: any, Left: any)
    return Helpers.New("UIPadding", {
        PaddingTop = UDim.new(0, Top or 0),
        PaddingRight = UDim.new(0, Right or 0),
        PaddingBottom = UDim.new(0, Bottom or 0),
        PaddingLeft = UDim.new(0, Left or 0),
    })
end

function Helpers.ListLayout(Padding: any, Horizontal: any, Alignment: any)
    return Helpers.New("UIListLayout", {
        Padding = UDim.new(0, Padding or 4),
        FillDirection = Horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
        HorizontalAlignment = Alignment or Enum.HorizontalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
    })
end

local LabelOptions = {
    Font = true, TextSize = true, Color = true, Align = true, VAlign = true, Wrapped = true, Rich = true,
    Size = true, Position = true, Anchor = true, ZIndex = true, Truncate = true, Children = true, Parent = true,
}

function Helpers.Label(Text: string?, Options: { [string]: any }?)
    Options = Options or {}
    local Props = {
        BackgroundTransparency = 1,
        Text = Text or "",
        Font = Options.Font or Enum.Font.Gotham,
        TextSize = Options.TextSize or 13,
        TextColor3 = Options.Color or Purple.Text,
        TextXAlignment = Options.Align or Enum.TextXAlignment.Left,
        TextYAlignment = Options.VAlign or Enum.TextYAlignment.Center,
        TextWrapped = Options.Wrapped or false,
        RichText = Options.Rich or false,
    }
    if Options.Size then Props.Size = Options.Size end
    if Options.Position then Props.Position = Options.Position end
    if Options.Anchor then Props.AnchorPoint = Options.Anchor end
    if Options.ZIndex then Props.ZIndex = Options.ZIndex end
    if Options.Truncate then Props.TextTruncate = Enum.TextTruncate.AtEnd end
    if Options.Children then Props.Children = Options.Children end
    for k, v in pairs(Options) do
        if not LabelOptions[k] then Props[k] = v end
    end
    return Helpers.New("TextLabel", Props, Options.Parent)
end

function Helpers.Trim(Text: any)
    if type(Text) ~= "string" then return "" end
    local Trimmed = Text:gsub("^%s+", ""):gsub("%s+$", "")
    return Trimmed
end

function Helpers.TextHeight(Text: string?, FontFace: any, Size: any, Width: number?)
    if not Text or Text == "" then return 0 end
    FontFace = FontFace or Enum.Font.Gotham
    Size = Size or 11
    Width = Width or 150
    return Services.TextService:GetTextSize(Text, Size, FontFace, Vector2.new(Width, 10000)).Y
end

local Alphabet = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"

function Helpers.RandomName(Length: any)
    Length = Length or 16
    local Out = {}
    for i = 1, Length do
        local Red = math.random(1, #Alphabet)
        Out[i] = Alphabet:sub(Red, Red)
    end
    return table.concat(Out)
end

function Helpers.Protect(Gui: any, CoreGui: any)
    local Environment = (getgenv and getgenv()) or _G
    if Environment.HIDEUI then
        Gui.Parent = Environment.HIDEUI
    elseif gethui then
        Gui.Parent = gethui()
    elseif syn and syn.protect_gui then
        pcall(syn.protect_gui, Gui)
        Gui.Parent = CoreGui
    else
        Gui.Parent = CoreGui
    end
end

function Helpers.MakeDraggable(TopBar: any, Body: any, InputService: any, Bind: any, OnMoved: ((...any) -> ...any)?)
    Bind = Bind or function(Signal, Callback: (...any) -> ...any) return Signal:Connect(Callback) end
    local Dragging, DragInput, DragStart, StartPosition, Moved = false, nil, nil, nil, false
    local IsMobile = InputService.TouchEnabled and not InputService.KeyboardEnabled
    local Threshold = IsMobile and 12 or 6
    local function Stop()
        Dragging, DragInput, DragStart, StartPosition, Moved = false, nil, nil, nil, false
    end
    local function Start(Input: any)
        if Dragging then return end
        if Input.UserInputType ~= Enum.UserInputType.MouseButton1
            and Input.UserInputType ~= Enum.UserInputType.Touch then return end
        if not Body or not Body.Parent then return end
        Dragging, DragInput = true, Input
        DragStart = Vector2.new(Input.Position.X, Input.Position.Y)
        StartPosition = Body.Position
        Moved = false
        Input.Changed:Connect(function()
            if Input.UserInputState == Enum.UserInputState.End
                or Input.UserInputState == Enum.UserInputState.Cancel then
                Stop()
            end
        end)
    end
    local function Attach(Element: any)
        if not Element or not Element:IsA("GuiObject") then return end
        if Element:IsA("TextButton") or Element:IsA("ImageButton") or Element:IsA("TextBox") then return end
        Element.InputBegan:Connect(Start)
    end
    if TopBar then
        Attach(TopBar)
        for _, v in ipairs(TopBar:GetChildren()) do Attach(v) end
        TopBar.ChildAdded:Connect(Attach)
    end
    Bind(InputService.InputChanged, function(Input: InputObject)
        if not Dragging or not Body or not Body.Parent or not DragStart or not StartPosition then return end
        if DragInput and DragInput.UserInputType == Enum.UserInputType.MouseButton1 then
            local Passed, Pressed = pcall(function() return InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) end)
            if Passed and Pressed == false then Stop() return end
        end
        if Input == DragInput
            or (DragInput and DragInput.UserInputType == Enum.UserInputType.MouseButton1
                and Input.UserInputType == Enum.UserInputType.MouseMovement)
            or Input.UserInputType == Enum.UserInputType.Touch then
            local Delta = Vector2.new(Input.Position.X, Input.Position.Y) - DragStart
            if not Moved and Delta.Magnitude >= Threshold then Moved = true end
            if Moved then
                Body.Position = UDim2.new(
                    StartPosition.X.Scale, StartPosition.X.Offset + Delta.X,
                    StartPosition.Y.Scale, StartPosition.Y.Offset + Delta.Y)
                if OnMoved then OnMoved() end
            end
        end
    end)
    Bind(InputService.InputEnded, function(Input: InputObject)
        if not Dragging then return end
        if Input == DragInput or Input.UserInputType == Enum.UserInputType.MouseButton1
            or Input.UserInputType == Enum.UserInputType.Touch then
            Stop()
        end
    end)
end

return Helpers
