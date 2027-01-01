local Library = ...
local Services = Library.Services
local Motor = Library.Motor
local Theme = Library.Theme
local Helpers = Library.Helpers
local Kit = Library.Kit
local ActivePanel = Library.ActivePanel
local Translate = Library.Translate
local CoreGui, Corner, New, Stroke = Library.Shared.CoreGui, Library.Shared.Corner, Library.Shared.New, Library.Shared.Stroke
local RegisterTranslatable, Tlabel, TranslatedText = Translate.RegisterTranslatable, Translate.Tlabel, Translate.TranslatedText
local QuantumOnyx, WindowMT = Library.Window.QuantumOnyx, Library.Window.WindowMT

function QuantumOnyx:SetupState(Config: any, Window: any)
    Window.Library = self
    Window.Save = self.Save
    Window.RootFolder = Config.RootFolder or self.RootFolder or self.Save.FolderName
    Window.Config = Config
    Window.Title = Config.Title or "Sở Tân Điếu"
    Window.Subtitle = Config.Subtitle or "Untitled"
    Window.Version = Config.Version or "v1.0"
    Window.ThemeName = Config.Theme or self.ThemeName or "Purple"
    Window.Tabs = {}
    Window.SearchRegistry = {}
    Window.StaticElements = {}
    Window.Favorites = { List = {}, Entries = {} }
    Window.FirstTab = true
    Window.LayoutRefreshRegistry = {}
    Window.ThemeHooks = {}
    Window.UIVisible = true
    Window.Connections = {}
    Window.CleanupHooks = {}
    Window.TLabel = Tlabel
    Window.TRegister = RegisterTranslatable
    Window.TSet = TranslatedText
    Window.ActiveFns = {}
    Window.Stats = { actions = 0, started = os.clock() }
    Window.Perf = { fps = 0, ping = 0, frames = 0, last = os.clock(), subs = {}, count = 0, token = 0 }
    Window.DesignW, Window.DesignH, Window.MinW, Window.MinH = 900, 520, 720, 340
    Window.BaseW, Window.BaseH, Window.HeaderH, Window.Pad, Window.MiniW = 900, 520, 60, 16, 480
    Window.ResizeHooks = {}
    Window.PageOwner = setmetatable({}, { __mode = "k" })
    Window.PageBase = setmetatable({}, { __mode = "k" })
    Window.ContentW = Window.BaseW - Window.Pad * 2
    Window.ContentH = Window.BaseH - Window.HeaderH - 8 - Window.Pad
    if Config.SaveFile and type(Config.SaveFile) == "string" and Config.SaveFile ~= "" then
        self.Save:Flush()
        self.Save._fileName = self.Save:GetFileName(Config.SaveFile)
        self.Save.Settings = {}
        self.Save:Load()
    else
        self.Save:Load()
    end
    Window.Favorites.List = self.Save:Get("_favorites", {})
    local SavedTheme = self.Save:Get("_activeTheme", nil)
    if type(SavedTheme) == "string" and self.Themes[SavedTheme] then
        Window.ThemeName = SavedTheme
    end
    if self.Themes[Window.ThemeName] then
        self.ThemeName = Window.ThemeName
        Translate:SetActiveTheme(Window.ThemeName)
    end
end

function QuantumOnyx:BuildBody(Config: any, Window: any, Palette: any, Radius: any)
    Window.ScreenGui = New("ScreenGui", {
        Name = Helpers.RandomName(), ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    }, CoreGui)
    Helpers.Protect(Window.ScreenGui, CoreGui)
    Window.ScreenGui.Destroying:Connect(function() Window:Cleanup() end)
    Window.UIScaleMin = 0.75
    Window.FitScaleMin = 0.30
    Window.UIScaleMax = 1.80
    Window.UIScaleDefault = 1.0
    Window.DesignScale = tonumber(self.Save:Get("_opt_UIScale", nil)) or Window.UIScaleDefault
    Window.UIScale = New("UIScale", { Scale = 1 })
    Window.Body = New("Frame", {
        Name = "Body", BackgroundColor3 = Palette.Body, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.fromOffset(Window.BaseW, Window.BaseH), Active = true,
        Children = { Corner(Radius.Window) },
    }, Window.ScreenGui)
    Kit.Tone(Window.Body, Palette.BodyLit, Palette.Body, 90)
    Window.UIScale.Parent = Window.Body
    Window.BackgroundFolder = Config.BackgroundFolder or (Window.RootFolder .. "/Backgrounds")
    Window.DefaultBackground = Config.Background
    if Config.Background == false then Window.DefaultBackground = "" end
    Window.DefaultBackgroundOpacity = Config.BackgroundOpacity
    Window.DefaultFont = Config.FontPreset or Config.Font
    Window.DefaultLanguage = Config.Language
    Window.BackgroundHolder = New("Frame", {
        Name = "BackgroundHolder", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 0, ClipsDescendants = true, Visible = false,
        Children = { Corner(Radius.Window) },
    }, Window.Body)
    Window.BackgroundTint = New("Frame", {
        Name = "BackgroundTint", BackgroundColor3 = Palette.Body, BackgroundTransparency = 0.5,
        BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), ZIndex = 2, Children = { Corner(Radius.Window) },
    }, Window.BackgroundHolder)
    Window.BackgroundTexture = New("ImageLabel", {
        Name = "BackgroundTexture", BackgroundTransparency = 1, BorderSizePixel = 0, Active = false,
        Size = UDim2.fromScale(1, 1), ZIndex = 1, Image = "rbxassetid://101774616593808",
        ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(112, 112),
        ImageColor3 = Palette.AccentLight, ImageTransparency = 0.94,
        Visible = Config.BackgroundTexture ~= false, Children = { Corner(Radius.Window) },
    }, Window.Body)
    Window.TextureEnabled = Config.BackgroundTexture ~= false
    self.Notifications:Init()
    Window:UpdateAutoScale()
    Window.TopFrame = New("Frame", {
        Name = "Header", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, Window.HeaderH), ZIndex = 5, Active = true,
    }, Window.Body)
    Window.TitleLabel = Kit.Plain(Window, Window.Title, "HeaderTitle", {
        Position = UDim2.fromOffset(Window.Pad, 8), Size = UDim2.fromOffset(226, 24), Truncate = true, ZIndex = 5,
        Parent = Window.TopFrame,
    })
    Window.SubtitleLabel = Kit.Plain(Window, "", "HeaderSub", {
        Position = UDim2.fromOffset(Window.Pad, 33), Size = UDim2.fromOffset(226, 17), Rich = true, Truncate = true, ZIndex = 5,
        Parent = Window.TopFrame,
    })
end

function QuantumOnyx:BuildTopBar(Window: any)
    Window:SetSubtitle()
    Window.TopBar = New("Frame", {
        Name = "TopBar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(0, 32), AutomaticSize = Enum.AutomaticSize.X,
        ZIndex = 7,
        Children = {
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 6),
            }),
        },
    }, Window.TopFrame)
    Window.SaveManagerBtn = Window:MakeTopButton("SaveManagerBtn", Kit.Icons.save, 10)
    Window.CreditsBtn = Window:MakeTopButton("CreditsBtn", Kit.Icons.users, 20, false, true)
    Window.SettingsBtn = Window:MakeTopButton("SettingsBtn", Kit.Icons.settings, 30)
    Window.NoticeBtn, Window.NoticeIcon = Window:MakeTopButton("NoticeBtn", Kit.Icons.bell, 40)
    local BadgePill = New("Frame", {
        Name = "NoticeBadgePill", BackgroundColor3 = Window:Theme().Bad, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 3, 0, -2),
        Size = UDim2.fromOffset(16, 12), Visible = false, ZIndex = 9, Children = { Corner(0, 1) },
    }, Window.NoticeBtn)
    local NoticeBadge = Helpers.Label("", {
        Name = "NoticeBadge", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
        Font = Enum.Font.GothamBold, TextSize = 10,
        Color = Theme.OnColor(Window:Theme().Bad, Window:Theme().Text),
        Align = Enum.TextXAlignment.Center, ZIndex = 10, Parent = BadgePill,
    })
    Window.NoticeBadge = NoticeBadge
    Window.NoticeBadgePill = BadgePill
    local function PaintNoticeBadge()
        local Notifications = Window.Library.Notifications
        if not Notifications:IsEnabled() then
            BadgePill.Visible = false
            NoticeBadge.Text = ""
            return
        end
        local Unread = Notifications:UnreadCount()
        BadgePill.Visible = Unread > 0
        NoticeBadge.Visible = true
        NoticeBadge.Text = Unread > 9 and "9+" or tostring(Unread)
        NoticeBadge.TextColor3 = Theme.OnColor(Window:Theme().Bad, Window:Theme().Text)
        BadgePill.BackgroundColor3 = Window:Theme().Bad
        BadgePill.Size = UDim2.fromOffset(Unread > 9 and 20 or 16, 12)
        if Window.NoticeIcon then
            Window.NoticeIcon.ImageColor3 = Unread > 0 and Window:Theme().Text or Window:Theme().SubText
        end
    end
    Window.NoticeBadgePaint = PaintNoticeBadge
    PaintNoticeBadge()
    Window.Library.Notifications:SubscribeLog(function() PaintNoticeBadge() end)
    New("Frame", { Name = "Spacer", BackgroundTransparency = 1, Size = UDim2.fromOffset(6, 1), LayoutOrder = 90 }, Window.TopBar)
    Window.MinimizeButton, Window.MinimizeIcon = Window:MakeTopButton("MinimizeButton", Kit.Icons.minus, 100, true)
    Window.CloseButton = Window:MakeTopButton("CloseButton", Kit.Icons.close, 101, true)
    Window.StatsPills = New("Frame", {
        Name = "StatsPills", BackgroundTransparency = 1, Visible = false, AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 252, 0.5, 0), Size = UDim2.fromOffset(146, 28), ZIndex = 5,
        Children = { Helpers.ListLayout(6, true, Enum.HorizontalAlignment.Left) },
    }, Window.TopFrame)
end

function QuantumOnyx:BuildPills(Window: any, Palette: any, Radius: any)
    local function Pill(Name: string, Order: number, Text: string)
        local Box = New("Frame", {
            Name = Name, BackgroundColor3 = Palette.Tile, BorderSizePixel = 0, LayoutOrder = Order,
            Size = UDim2.fromOffset(60, 24), Children = { Corner(Radius.Chip), Stroke(Palette.Line, 0.55, 1) },
        }, Window.StatsPills)
        local Label = Helpers.Label(Text, {
            Size = UDim2.new(1, 0, 1, 0), Font = Enum.Font.GothamBold, TextSize = 11, Color = Palette.Mute,
            Align = Enum.TextXAlignment.Center, Parent = Box,
        })
        Box:SetAttribute("PillFor", Name)
        return Label
    end
    Window.FpsLabel = Pill("FpsPill", 1, "- FPS")
    Window.PingLabel = Pill("PingPill", 2, "9999 ms")
    Window.StatsPillsGap = 8
    Window.StatsPills.Size = UDim2.fromOffset(60 * 2 + 8, 24)
    Window.FpsLabel.Text = "000 FPS"
    Window.PingLabel.Text = "0000 ms"
    Window.TabContainer = New("Frame", {
        Name = "TabBar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 252, 0.5, 0), Size = UDim2.fromOffset(380, 40), ZIndex = 5,
    }, Window.TopFrame)
    Window.TabScroll = New("ScrollingFrame", {
        Name = "TabScroll", Active = true, BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0), ScrollBarThickness = 0,
        ScrollBarImageTransparency = 1, ScrollingDirection = Enum.ScrollingDirection.X,
        AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(),
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 6, ClipsDescendants = true,
        Children = { Helpers.Padding(0, 6, 0, 6) },
    }, Window.TabContainer)
    Window.TabLayout = New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6),
    }, Window.TabScroll)
    Window.TabIndicator = New("Frame", {
        Name = "TabIndicator", BorderSizePixel = 0, ZIndex = 2, Visible = false,
        Size = UDim2.fromScale(1, 1), Children = { Corner(Radius.Tile) },
    })
    Kit.Tone(Window.TabIndicator, Palette.AccentSoft, Palette.AccentDeep, 0)
    Kit.Tone(New("Frame", {
        Name = "Bar", BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3),
        Size = UDim2.new(0.4, 0, 0, 2), ZIndex = 3, Children = { Corner(0, 1) },
    }, Window.TabIndicator), Palette.AccentLight, Palette.Accent, 0)
    Window.TabScroll.InputChanged:Connect(function(Input: InputObject)
        if Input.UserInputType == Enum.UserInputType.MouseWheel then
            local Current = Window.TabScroll.CanvasPosition
            Motor.Tween(Window.TabScroll, { CanvasPosition = Vector2.new(math.max(0, Current.X - Input.Position.Z * 70), 0) }, 0.15, "Quad.Out")
        end
    end)
    Window.MainContainer = New("Frame", {
        Name = "Pages", BackgroundTransparency = 1, Position = UDim2.fromOffset(Window.Pad, Window.HeaderH + 8),
        Size = UDim2.fromOffset(Window.ContentW, Window.ContentH), ZIndex = 2, ClipsDescendants = true,
    }, Window.Body)
    Window.Container = New("Folder", { Name = "Container" }, Window.MainContainer)
    Window.PageCurtain = New("Frame", {
        Name = "PageCurtain", BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, Active = false,
        Position = UDim2.fromOffset(0, Window.HeaderH + 4), Size = UDim2.new(1, 0, 1, -Window.HeaderH - 4), ZIndex = 3,
        Children = { Corner(Radius.Window) },
    }, Window.Body)
    Kit.Tone(Window.PageCurtain, Theme.Mix(Palette.BodyLit, Palette.Body, 0.12), Palette.Body, 90)
    Window.Curtain = New("Frame", {
        Name = "Curtain", BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, Active = false, ClipsDescendants = true,
        Size = UDim2.new(1, 0, 1, 0), ZIndex = 60, Children = { Corner(Radius.Window) },
    }, Window.Body)
end

function QuantumOnyx:BindWindow(Window: any, Palette: any)
    Kit.Tone(Window.Curtain, Palette.BodyLit, Palette.Body, 90)
    Window:LayoutHeader()
    if not Window.Save:Get("_opt_WinPos", nil) then
        Motor.CancelAll(Window.Body)
        Window.Body.Position = UDim2.new(0.5, 0, 0.5, 0)
    end
    task.defer(function()
        if Window.TopBar and Window.TopBar.AbsoluteSize.X > 0 and Window.TopFrame then
            Window:LayoutHeader()
        else
            task.delay(0.1, function()
                if Window.TopBar and Window.TopBar.AbsoluteSize.X > 0 and Window.TopFrame then
                    Window:LayoutHeader()
                end
            end)
        end
    end)
    Window.ToggleClose = New("Frame", {
        Name = "ToggleClose", BackgroundColor3 = Palette.Card, BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.new(0.016, 0, 0.219, 0), Size = UDim2.fromOffset(74, 74), Active = true,
        Children = { Corner(0, 1) },
    }, Window.ScreenGui)
    Window.ToggleUIScale = New("UIScale", { Scale = 1 }, Window.ToggleClose)
    Window.ToggleLogo = New("ImageButton", {
        Name = "ToggleLogo", BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(1, 0, 1, 0), AutoButtonColor = false,
        Image = Kit.Logo, Active = true, Children = { Corner(0, 1) },
    }, Window.ToggleClose)
    Window.TogglePulseScale = New("UIScale", { Name = "TogglePulseScale", Scale = 1 }, Window.ToggleLogo)
    local Geoms = Window.Save
    Window:Bind(Window.Body:GetPropertyChangedSignal("Position"), function()
        Geoms.GeomDirty = os.clock()
        if Geoms.GeomJob then return end
        Geoms.GeomJob = task.delay(2, function()
            Geoms.GeomJob = nil
            if Window.Minimized then return end
            local Colors = Window.Body.Position
            Geoms:ElementSave("_opt_WinPos", { x = Colors.X.Scale, xo = Colors.X.Offset, y = Colors.Y.Scale, yo = Colors.Y.Offset })
        end)
    end)
    local SavedPosition = Window.Save:Get("_opt_WinPos", nil)
    local Restored = false
    if type(SavedPosition) == "table" and (tonumber(SavedPosition.x) or tonumber(SavedPosition.y)) then
        local PixelX = UDim2.new(tonumber(SavedPosition.x) or 0.5, tonumber(SavedPosition.xo) or 0, tonumber(SavedPosition.y) or 0.5, tonumber(SavedPosition.yo) or 0)
        Window.Body.Position = PixelX
        Window:ClampBody()
        local After = Window.Body.Position
        local Area = Window:GetArea()
        local Text = math.max(Window.UIScale.Scale, 0.01)
        local HalfWidth = Window.Body.Size.X.Offset * Text / 2
        local HalfHeight = Window.Body.Size.Y.Offset * Text / 2
        local CenterX = Area.X * After.X.Scale + After.X.Offset
        local CenterY = Area.Y * After.Y.Scale + After.Y.Offset
        Restored = CenterX > HalfWidth and CenterX < Area.X - HalfWidth and CenterY > HalfHeight and CenterY < Area.Y - HalfHeight
    end
    if not Restored then
        Motor.CancelAll(Window.Body)
        Window.Body.Position = UDim2.new(0.5, 0, 0.5, 0)
    end
    Helpers.MakeDraggable(Window.TopFrame, Window.Body, Services.UserInputService, function(Signal, Callback: (...any) -> ...any) return Window:Bind(Signal, Callback) end,
        function() Window:ClampBody() end)
end

function QuantumOnyx:BuildParts(Window: any)
    Window:SetupToggle()
    Window:SetupWindowButtons()
    Window:SetupSearch()
    Window.ActivePanel = ActivePanel.Create(Window)
    Window:BuildDefaultTab()
    Window:SetupOnboarding()
    Window:UpdateAutoScale()
    Window:PresentUI()
    do
        local Tries = 0
        local function Settle()
            if Window.Destroyed then return end
            Tries += 1
            local Gui = Window.ScreenGui
            local Size = Gui and Gui.AbsoluteSize or Vector2.new(0, 0)
            if Size.X >= 50 and Size.Y >= 50 then
                Window:UpdateAutoScale()
                if Window.LayoutHeader then Window:LayoutHeader() end
                Window:ClampBody()
                return
            end
            if Tries < 40 then
                task.delay(0.1, Settle)
            end
        end
        task.defer(Settle)
    end
    do
        local Camera = workspace.CurrentCamera
        local RefitQueued = false
        local LastArea
        local function Refit()
            if Window.Destroyed then return end
            local Area = Window:GetArea()
            if LastArea and math.abs(Area.X - LastArea.X) < 0.5 and math.abs(Area.Y - LastArea.Y) < 0.5 then return end
            LastArea = Area
            local Pref = Window.PreferredScale or Window:ScaleFromStored()
            Window:SetUIScalePreview(Pref)
            if Window.LayoutHeader then Window:LayoutHeader() end
            Window:ClampBody()
            if Window.GetScaleReadout then
                local Label = Window:GetScaleReadout()
                if Label then Label() end
            end
        end
        local function QueueRefit()
            if RefitQueued then return end
            RefitQueued = true
            task.defer(function()
                RefitQueued = false
                Refit()
            end)
        end
        if Camera then
            Window:Bind(Camera:GetPropertyChangedSignal("ViewportSize"), QueueRefit)
        end
        Window:Bind(Window.ScreenGui:GetPropertyChangedSignal("AbsoluteSize"), QueueRefit)
        Window:Bind(Window.UIScale:GetPropertyChangedSignal("Scale"), function()
            if Window.LayoutHeader then task.defer(function() Window:LayoutHeader() end) end
        end)
    end
    table.insert(self.Windows, Window)
end

function QuantumOnyx:CreateWindow(Config: any)
    Config = Config or {}
    local Window = setmetatable({}, WindowMT)
    self:SetupState(Config, Window)
    local Palette = Window:Theme()
    local Radius = Theme.Radius
    self:BuildBody(Config, Window, Palette, Radius)
    self:BuildTopBar(Window)
    self:BuildPills(Window, Palette, Radius)
    self:BindWindow(Window, Palette)
    self:BuildParts(Window)
    return Window
end

QuantumOnyx.Motor = Motor

QuantumOnyx.DestroyGui = function(self)
    for i = #self.Windows, 1, -1 do self.Windows[i]:Destroy() end
end

return QuantumOnyx
