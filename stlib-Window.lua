local Library = ...
local Services = Library.Services
local Motor = Library.Motor
local Theme = Library.Theme
local Helpers = Library.Helpers
local Kit = Library.Kit
local SaveSystem = Library.SaveSystem
local Notification = Library.Notification
local Shared = Library.Shared
local Translate = Library.Translate
local CoreGui, Corner, New = Shared.CoreGui, Shared.Corner, Shared.New
local Themes = Translate.Themes

local Window = {}

local QuantumOnyx = {}
QuantumOnyx.__index = QuantumOnyx

function QuantumOnyx.new(Options: { [string]: any }?)
    Options = Options or {}
    Shared:LoadRemoteIcons()
    local self = setmetatable({}, QuantumOnyx)
    local SaveFolder = Options.FolderName or "Sở Tân Điếu"
    self.RootFolder = Options.RootFolder or SaveFolder:match("^(.*)/[^/]+$") or SaveFolder
    self.Save = SaveSystem.new(SaveFolder, Services.Players.LocalPlayer)
    self.Themes = Themes
    self.ThemeName = Options.Theme or "Purple"
    Translate:SetActiveTheme(self.ThemeName)
    self.Notifications = Notification.new(CoreGui, function(Name: string) return self:ThemeColor(Name) end)
    do
        local SavedList
        pcall(function() SavedList = self.Save:Get("_opt_NoticeList", false) end)
        self.Notifications.Enabled = SavedList == true
    end
    self.Windows = {}
    return self
end

function QuantumOnyx:ThemeColor(Name: string)
    local Palette = self.Themes[self.ThemeName] or Translate:CurrentTheme()
    return Palette[Name] or Palette.Accent
end

function QuantumOnyx:Notify(Config: { [string]: any }, Extra: any)
    return self.Notifications:Notify(Config, Extra)
end

function QuantumOnyx:GetNotifications()
    return self.Notifications.Log or {}
end

function QuantumOnyx:ClearNotifications()
    self.Notifications:ClearLog()
end

local WindowMT, TabMT, SectionMT, MenuMT = {}, {}, {}, {}
WindowMT.__index = WindowMT
TabMT.__index = TabMT
SectionMT.__index = SectionMT
MenuMT.__index = MenuMT

function WindowMT:Theme()
    return self.Library.Themes[self.ThemeName] or Translate:CurrentTheme()
end

function WindowMT:ThemeColor(Name: string)
    local Palette = self:Theme()
    return Palette[Name] or Palette.Accent
end

function WindowMT:IsDeveloperBuild(): boolean
    local Value = string.lower(tostring(self.Version))
    return Value == "developer" or Value == "v.developer" or string.find(Value, "developer", 1, true) ~= nil
end

function WindowMT:SetSubtitle()
    local Palette = self:Theme()
    local Accent, Good, Mute = Helpers.ToHex(Palette.AccentLight), Helpers.ToHex(Palette.Good), Helpers.ToHex(Palette.Mute)
    local Version = self:IsDeveloperBuild() and "v.Developer" or self.Version
    local Day = os.date("%A")
    local WithDay = self.SubtitleDay ~= false
    self.SubtitleFull = string.format("%s · %s · %s", self.Subtitle, Version, Day)
    self.SubtitleShort = string.format("%s · %s", self.Subtitle, Version)
    self.SubtitlePlain = WithDay and self.SubtitleFull or self.SubtitleShort
    local Rich = string.format('<font color="%s">%s</font> <font color="%s">·</font> <font color="%s">%s</font>', Accent, self.Subtitle, Mute, Good, Version)
    if WithDay then Rich = string.format('%s <font color="%s">·</font> <font color="%s">%s</font>', Rich, Mute, Mute, Day) end
    self.SubtitleLabel.Text = Rich
end

function WindowMT:ApplyTheme(Name: string)
    local Goal = self.Library.Themes[Name]
    if not Goal then return end
    local From = self:Theme()
    self.ThemeName = Name
    self.Library.ThemeName = Name
    Translate:SetActiveTheme(Name)
    self.Save:Save("_activeTheme", Name)
    if From ~= Goal then
        Motor.Finish(self.ScreenGui)
        Theme.Remap(self.ScreenGui, From, Goal)
        local Toasts = self.Library.Notifications.GUI
        if Toasts then Theme.Remap(Toasts, From, Goal) end
    end
    self.Library.Notifications:Retheme()
    if self.SubtitleLabel then self:SetSubtitle() end
    for _, v in ipairs(self.ThemeHooks) do pcall(v, Goal) end
    if From ~= Goal and not self.Lite and self.UIVisible and self.Curtain then
        Motor.CancelAll(self.Curtain)
        self.Curtain.BackgroundTransparency = 0.4
        self.Curtain.Visible = true
        Motor.Tween(self.Curtain, { BackgroundTransparency = 1 }, 0.5, "Sine.Out", function()
            self.Curtain.Visible = false
        end)
    end
end

function WindowMT:RegisterLayoutRefresh(Callback: (...any) -> ...any)
    table.insert(self.LayoutRefreshRegistry, Callback)
end

function WindowMT:RefreshAllLayouts()
    for _, v in ipairs(self.LayoutRefreshRegistry) do pcall(v) end
end

function WindowMT:ScheduleRefreshAllLayouts()
    if self._layoutScheduled then return end
    self._layoutScheduled = true
    task.defer(function()
        self._layoutScheduled = false
        self:RefreshAllLayouts()
    end)
end

function WindowMT:UnscaledLayout(Size: any)
    local Scale = self.UIScale.Scale
    if Scale == 0 then return Size end
    return Size / Scale
end

function WindowMT:GetViewport()
    local Camera = workspace.CurrentCamera
    local Viewport = Camera and Camera.ViewportSize
    if not Viewport or Viewport.X < 50 or Viewport.Y < 50 then return Vector2.new(1280, 720) end
    return Viewport
end

function WindowMT:GetArea()
    local Viewport = self:GetViewport()
    local Gui = self.ScreenGui
    local Area = Gui and Gui.AbsoluteSize
    if Area and Area.X >= 50 and Area.Y >= 50 then return Area end
    return Viewport
end

function WindowMT:FitScale()
    local Area = self:GetArea()
    return math.min((Area.X - 24) / self.BaseW, (Area.Y - 24) / self.BaseH)
end

function WindowMT:FitScaleFor(Width: any, Height: number)
    local Area = self:GetViewport()
    local FitX = math.max(1, Area.X - 48) / math.max(Width, 1)
    local FitY = math.max(1, Area.Y - 48) / math.max(Height, 1)
    return math.min(FitX, FitY)
end

function WindowMT:ComputeMetrics(Pref: any)
    local Area = self:GetArea()
    Pref = math.clamp(tonumber(Pref) or self.PreferredScale or self.DesignScale or self.UIScaleDefault, self.FitScaleMin, self.UIScaleMax)
    local Width, Height = self.DesignW, self.DesignH
    local Fit = self:FitScaleFor(Width, Height)
    local Scale = math.min(Pref, Fit)
    self.FittedScale = Fit
    self.RequestedScale = Pref
    self.LimitingFit = Fit
    if Scale + 0.0005 < Pref then
        self.ScaleClampedBy = Fit
        self.ScaleWanted = Pref
    else
        self.ScaleClampedBy = nil
        self.ScaleWanted = nil
    end
    return Width, Height, math.max(Scale, 0.05)
end

function WindowMT:AddResizeHook(Callback: (...any) -> ...any)
    table.insert(self.ResizeHooks, Callback)
end

function WindowMT:ApplyMetrics(Width: any, Height: number?, Scale: any)
    if self.BaseW == Width and self.BaseH == Height and self.CurrentEffectiveScale == Scale then return end
    self.BaseW, self.BaseH = Width, Height
    self.ContentW = Width - self.Pad * 2
    self.ContentH = Height - self.HeaderH - 8 - self.Pad
    Motor.CancelAll(self.UIScale)
    self.UIScale.Scale = Scale
    self.CurrentEffectiveScale = Scale
    if self.ToggleUIScale then self.ToggleUIScale.Scale = math.max(Scale, 0.85) end
    local NotifRoot = self.Library.Notifications.GUI and self.Library.Notifications.GUI.Parent
    if NotifRoot then
        local NotifScale = NotifRoot:FindFirstChildOfClass("UIScale")
        if not NotifScale then
            NotifScale = New("UIScale", { Name = "LibraryUIScale" }, NotifRoot)
        end
        NotifScale.Scale = math.max(Scale, 0.8)
    end
    if self.TopFrame then self:LayoutHeader() end
    if self.Body and not self.Minimized then self.Body.Size = UDim2.fromOffset(Width, Height) end
    if self.MainContainer then self.MainContainer.Size = UDim2.fromOffset(self.ContentW, self.ContentH) end
    for _, v in ipairs(self.Tabs) do v:LayoutAll() end
    for _, v in ipairs(self.ResizeHooks) do pcall(v, Width, Height) end
    self:ClampBody()
    self:SweepStaleOverlays()
    if self.ClampToggle then self.ClampToggle() end
    self:ScheduleRefreshAllLayouts()
end

function WindowMT:SetUIScalePreview(Scale: any)
    local Width, Height, Effective = self:ComputeMetrics(Scale)
    self:ApplyMetrics(Width, Height, Effective)
    return Effective
end

function WindowMT:ScaleFromStored()
    local Stored = tonumber(self.Save:Get("_opt_UIScale", nil))
    if Stored then return math.clamp(Stored, self.UIScaleMin, self.UIScaleMax) end
    return self.UIScaleDefault
end

function WindowMT:CommitUIScaleSoon(Value: any)
    local Wanted = math.clamp(tonumber(Value) or self.UIScaleDefault, self.UIScaleMin, self.UIScaleMax)
    self.PendingScale = Wanted
    if self.CommitScaleJob then return end
    self.CommitScaleJob = task.delay(0.6, function()
        self.CommitScaleJob = nil
        if self.PendingScale == nil then return end
        local Amount = self.PendingScale
        self.PendingScale = nil
        self:ApplyUIScale(Amount)
    end)
end

function WindowMT:ApplyUIScale(Scale: any, Silent: boolean?)
    local Wanted = math.clamp(tonumber(Scale) or self.UIScaleDefault, self.UIScaleMin, self.UIScaleMax)
    local Effective = self:SetUIScalePreview(Wanted)
    self.DesignScale = Wanted
    self.PreferredScale = Wanted
    if not Silent then
        self.Save:Save("_opt_UIScale", Wanted)
        local Wrote = self.Save:Flush()
        if not Wrote then warn("[Sở Tân Điếu] scale could not be written: " .. tostring(self.Save.LastError)) end
    end
    return Effective
end

function WindowMT:ReconcileScale()
    self.ReconcileScale = nil
end

function WindowMT:UpdateAutoScale()
    local Pref = self:ScaleFromStored()
    self.DesignScale = Pref
    self.PreferredScale = Pref
    return self:SetUIScalePreview(Pref)
end

local TopbarWidth = 244
local TextMeasureCache, TextMeasureCount = {}, 0

function Window:MeasureText(Text: string, Size: any, FontFace: any)
    local Key = tostring(FontFace) .. "\0" .. tostring(Size) .. "\0" .. Text
    local Cached = TextMeasureCache[Key]
    if Cached then return Cached end
    local Passed, Bounds = pcall(function() return Services.TextService:GetTextSize(Text, Size, FontFace, Vector2.new(1000, Size + 8)) end)
    local Width = Passed and Bounds and Bounds.X or #Text * Size * 0.6
    TextMeasureCount += 1
    if TextMeasureCount > 512 then
        table.clear(TextMeasureCache)
        TextMeasureCount = 1
    end
    TextMeasureCache[Key] = Width
    return Width
end

local SubtitleFloor = 10
local TabHeight, TabPad, TabGap, TabIcon = 34, 14, 7, 16

function WindowMT:TabsContentWidth(Room: any)
    local Total, Count = 0, 0
    for _, v in ipairs(self.Tabs or {}) do
        local Label = v.Label
        local TextWidth = Label and math.ceil(Window:MeasureText(Label.Text or "", Label.TextSize or 15, Label.Font)) or 46
        local Inner = TabPad * 2 + (v.Icon and (TabIcon + TabGap) or 0) + TextWidth
        Total = Total + Inner + (Count > 0 and 6 or 0)
        Count += 1
    end
    if Count == 0 then return math.min(Room, 240) end
    Total += 12
    return math.clamp(Total, math.min(120, Room), Room)
end

function WindowMT:HeaderButtonsWidth()
    local Total = 0
    local Count = 0
    for _, v in ipairs({ self.CreditsBtn, self.SaveManagerBtn, self.SettingsBtn, self.NoticeBtn, self.SearchBarFrame }) do
        if v and v.Visible then
            Count += 1
            Total += (v.AbsoluteSize.X > 0 and v.AbsoluteSize.X or 32)
        end
    end
    return Total + math.max(0, Count - 1) * 8
end

function WindowMT:LayoutHeader()
    if not (self.TabContainer and self.StatsPills) then return end
    local Compact = self.BaseW < 840
    local Title, Sub = self.TitleLabel, self.SubtitleLabel
    local TitleSize, SubSize = Compact and 18 or 20, Compact and 13 or 14
    local Lead, MaxBlock = self.Pad, Compact and 190 or 220
    local Full, Short = self.SubtitleFull or "", self.SubtitleShort or ""
    Title.TextSize = TitleSize
    local TitleWidth = Window:MeasureText(self.Title, TitleSize, Title.Font)
    local function Wide(Text: string, Size: any) return Window:MeasureText(Text, Size, Sub.Font) end
    local function BlockFor(Text: string) return math.clamp(math.ceil(math.max(TitleWidth, Wide(Text, SubSize))) + 6, 120, MaxBlock) end
    local Block, Fit, WithDay = BlockFor(Full), SubSize, true
    while Fit > SubSize - 2 and Wide(Full, Fit) > Block - 4 do Fit -=  1 end
    if Wide(Full, Fit) > Block - 4 then
        WithDay = false
        Block, Fit = BlockFor(Short), SubSize
        while Fit > SubtitleFloor and Wide(Short, Fit) > Block - 4 do Fit -=  1 end
    end
    if WithDay ~= (self.SubtitleDay ~= false) then
        self.SubtitleDay = WithDay
        self:SetSubtitle()
    end
    Sub.TextSize = Fit
    Title.Size = UDim2.fromOffset(Block, 24)
    Sub.Size = UDim2.fromOffset(Block, 17)
    local TitleWidth = math.max(TitleWidth, math.ceil(Window:MeasureText(self.Title, TitleSize, Title.Font)))
    local HardX = Lead + math.min(TitleWidth, Block) + 16
    local X = Lead + Block + 24
    local Scale = math.max(self.UIScale and self.UIScale.Scale or 1, 0.01)
    if self.CreditsBtn then self.CreditsBtn.Visible = true end
    if self.SaveManagerBtn then self.SaveManagerBtn.Visible = true end
    local BarWidth = self:HeaderButtonsWidth()
    if BarWidth <= 0 then BarWidth = TopbarWidth end
    if self.TopBar and self.TopBar.AbsoluteSize.X > 0 then
        BarWidth = math.max(BarWidth, self.TopBar.AbsoluteSize.X / Scale)
    end
    BarWidth = BarWidth + 20 + 8
    local RightEdge = self.BaseW - 12 - BarWidth
    local Need = self:TabsContentWidth(RightEdge - X)
    if Need > (RightEdge - X) then
        local Reclaim = math.min(Need - (RightEdge - X), math.max(0, Block - 168))
        X = math.max(HardX, X - Reclaim)
    end
    local Room = math.max(0, RightEdge - X)
    local Width = math.min(Need, Room)
    self.TabX, self.TabW = X, Width
    self.TabContainer.Position = UDim2.new(0, X, 0.5, 0)
    local Goal = UDim2.fromOffset(Width, 40)
    if self.TabSized and not self.Minimized and not self.Lite then
        local Current = self.TabContainer.Size.X.Offset
        if math.abs(Current - Width) >= 2 then
            Motor.Tween(self.TabContainer, { Size = Goal }, 0.22, "Quint.Out")
        elseif Current ~= Width then
            self.TabContainer.Size = Goal
        end
    else
        Motor.CancelAll(self.TabContainer)
        self.TabContainer.Size = Goal
        self.TabSized = true
    end
    self.StatsPills.Position = UDim2.new(0, X, 0.5, 0)
    self.SearchX = X
    self.SearchW = math.max(160, Width)
    if self.TabScroll then
        local NewScale = math.max(self.UIScale and self.UIScale.Scale or 1, 0.01)
        local Canvas = self.TabScroll.AbsoluteCanvasSize.X / NewScale
        if Canvas > 0 and Canvas <= self.SearchW + 1 and math.abs(self.TabScroll.CanvasPosition.X) > 0.5 then
            Motor.CancelAll(self.TabScroll)
            self.TabScroll.CanvasPosition = Vector2.new(0, 0)
        end
    end
    if self.SearchField then
        self.SearchField.Position = UDim2.new(0, self.SearchX, 0.5, 0)
        self.SearchField.Size = UDim2.fromOffset(self.SearchW, 40)
        if self.SearchBarFrame and self.StatsPills then self:RefreshHeader() end
    end
    if not self.Minimized then
        local Mini = math.min(self.BaseW, math.max(420, X + 132 + 84 + 12))
        if Mini ~= self.MiniW then self.MiniW = Mini end
    end
end

function WindowMT:ResetPosition(Silent: boolean?)
    if self.Save then self.Save:Remove("_opt_WinPos") end
    if self.Body then
        pcall(Motor.CancelAll, self.Body)
        self.Body.Position = UDim2.new(0.5, 0, 0.5, 0)
    end
    if not Silent and self.Library and self.Library.Notify then
        self.Library:Notify({ Title = "Window Centred", Description = "Saved position cleared", Type = "info" }, { Time = 2 })
    end
end

function WindowMT:LayoutMinBar()
    if not (self.TopBar and self.StatsPills and self.TitleLabel) then return end
    self:RefreshHeader()
    local TitleWidth = math.ceil(Window:MeasureText(self.Title or "", self.TitleLabel.TextSize, self.TitleLabel.Font))
    if self.SubtitleLabel then
        local SubWidth = math.ceil(Window:MeasureText(self.SubtitleLabel.Text or "", self.SubtitleLabel.TextSize, self.SubtitleLabel.Font))
        TitleWidth = math.max(TitleWidth, SubWidth)
    end
    TitleWidth = math.clamp(TitleWidth, 80, 236)
    local Lead = self.Pad
    local PillsWidth = 132
    if self.FitPills then self.FitPills() end
    if self.StatsPills and self.StatsPills.Size.X.Offset > 0 then
        PillsWidth = self.StatsPills.Size.X.Offset
    end
    local Visible = 0
    for _, v in ipairs({ self.MinimizeButton, self.CloseButton }) do
        if v and v.Visible then Visible += 1 end
    end
    local BarWidth = Visible > 0 and (Visible * 32 + (Visible - 1) * 8 + 14) or 14
    if self.SearchBarFrame then self.SearchBarFrame.Visible = false end
    for _, v in ipairs({ self.CreditsBtn, self.SaveManagerBtn, self.SettingsBtn }) do
        if v then v.Visible = false end
    end
    if self.SubtitleLabel and self.TitleLabel then
        self.TitleLabel.Size = UDim2.fromOffset(math.min(TitleWidth, 236), 24)
        self.SubtitleLabel.Size = UDim2.fromOffset(math.min(TitleWidth, 236), 17)
    end
    self.StatsPills.Visible = true
    self.StatsPills.Position = UDim2.new(1, -(BarWidth + PillsWidth + 14), 0, 29)
    self.MiniW = math.floor(Lead + TitleWidth + 18 + PillsWidth + 14 + BarWidth + 10)
end

function WindowMT:SweepStaleOverlays()
    local Body = self.Body
    if not Body then return end
    for _, v in ipairs(Body:GetChildren()) do
        local Name = v.Name
        if Name == "Curtain" or Name == "PageCurtain" or Name == "AvatarIntro" then
            if v.Visible and v.BackgroundTransparency >= 0.99 and Name ~= "AvatarIntro" then
                v.Visible = false
            end
        end
    end
    for _, v in ipairs({ "Curtain", "PageCurtain" }) do
        local Node = Body:FindFirstChild(v)
        if Node then Node.Active = false end
    end
end

function WindowMT:ClampBody()
    local Body = self.Body
    if not Body or not Body.Parent then return end
    local Viewport = self:GetViewport()
    local Text = self.UIScale.Scale
    local Position = Body.Position
    local HalfWidth, HalfHeight = Body.Size.X.Offset * Text / 2, Body.Size.Y.Offset * Text / 2
    local CenterX = Viewport.X * Position.X.Scale + Position.X.Offset
    local CenterY = Viewport.Y * Position.Y.Scale + Position.Y.Offset
    local LeftEdge, RightEdge = HalfWidth + 12, Viewport.X - HalfWidth - 12
    local NextX = LeftEdge <= RightEdge and math.clamp(CenterX, LeftEdge, RightEdge) or Viewport.X / 2
    local NextY = math.clamp(CenterY, HalfHeight, math.max(HalfHeight, Viewport.Y - 48 + HalfHeight))
    if NextX ~= CenterX or NextY ~= CenterY then
        Body.Position = UDim2.new(Position.X.Scale, Position.X.Offset + (NextX - CenterX), Position.Y.Scale, Position.Y.Offset + (NextY - CenterY))
    end
end

function WindowMT:MakeTopButton(Name: string, Icon: any, Order: number?, Bare: any, Ripple: any)
    local Palette = self:Theme()
    local Button = New("TextButton", {
        Name = Name, BackgroundColor3 = Palette.Tile, BackgroundTransparency = Bare and 1 or 0, BorderSizePixel = 0,
        AutoButtonColor = false, Text = "", LayoutOrder = Order or 0, Size = UDim2.fromOffset(32, 32),
        Children = { Corner(Theme.Radius.Tile) },
    }, self.TopBar)
    local IconImage = Kit.Icon(Button, Icon, 16, Palette.SubText, {
        Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    })
    if Ripple then Kit.Ripple(Button) end
    return Button, IconImage
end

function WindowMT:BuildOverlayDialog(DialogWidth: any, DialogHeight: any)
    local Blocker = New("TextButton", {
        Name = "OverlayBlocker", Visible = false, Active = true, AutoButtonColor = false, Text = "", BackgroundTransparency = 0.45,
        BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), ZIndex = 20,
        Children = { Corner(Theme.Radius.Window) },
    }, self.Body)
    local function MaxWidth()
        local Scale = math.max(self.UIScale and self.UIScale.Scale or 1, 0.01)
        local ViewportWidth = math.max(240, (self:GetViewport().X - 32) / Scale)
        return math.min(DialogWidth, math.max(self.BaseW - 32, 280), ViewportWidth)
    end
    local function MaxHeight()
        local Scale = math.max(self.UIScale and self.UIScale.Scale or 1, 0.01)
        local ViewportHeight = math.max(240, (self:GetViewport().Y - 32) / Scale)
        return math.min(DialogHeight, math.max(self.BaseH - 24, 240), ViewportHeight)
    end
    local Dialog = New("Frame", {
        Name = "Overlay", Visible = false, Active = true, AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0), BorderSizePixel = 0,
        Size = UDim2.new(0, MaxWidth(), 0, MaxHeight()), ZIndex = 21,
        Children = { Corner(Theme.Radius.Window) },
    }, self.Body)
    return Blocker, MaxWidth, MaxHeight, Dialog
end

function WindowMT:BuildOverlayHeader(TitleText: string, IconId: any, SubText: any, Options: { [string]: any }, Palette: any, Head: any, Dialog: any)
    Kit.Tone(Dialog, Palette.BodyLit, Palette.Body, 90)
    local Pop = New("UIScale", { Name = "Pop", Scale = 1 }, Dialog)
    Kit.IconTile(self, Dialog, IconId, 40, { Position = UDim2.fromOffset(20, 16) }).ZIndex = 22
    Kit.Text(self, TitleText, "DialogTitle", {
        Position = UDim2.fromOffset(72, SubText and 15 or 25), Size = UDim2.new(1, -128, 0, 24), Truncate = true,
        ZIndex = 22, Parent = Dialog,
    })
    if SubText then
        Kit.Text(self, SubText, "DialogSub", {
            Position = UDim2.fromOffset(72, 39), Size = UDim2.new(1, -128, 0, 16), Truncate = true,
            ZIndex = 22, Parent = Dialog,
        })
    end
    New("Frame", {
        Name = "Divider", BackgroundColor3 = Palette.Line, BackgroundTransparency = 0.45, BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, Head), Size = UDim2.new(1, 0, 0, 1), ZIndex = 22,
    }, Dialog)
    local Scroll = New("ScrollingFrame", {
        Name = "Content", BackgroundTransparency = 1, BorderSizePixel = 0, Active = true,
        Position = UDim2.fromOffset(0, Head + 1), Size = UDim2.new(1, 0, 1, -(Head + 1)), ZIndex = 22,
        ScrollBarThickness = Options.HideScrollBar == true and 0 or 3,
        ScrollBarImageColor3 = Palette.Line, ScrollBarImageTransparency = Options.HideScrollBar == true and 1 or 0.2,
        ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(), ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
        Children = {
            Helpers.ListLayout(10, false, Enum.HorizontalAlignment.Center),
            Helpers.Padding(16, 20, 20, 20),
        },
    }, Dialog)
    local CloseButton = New("TextButton", {
        Name = "CloseBtn", BackgroundColor3 = Palette.Tile, BorderSizePixel = 0, Text = "", AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 21), Size = UDim2.fromOffset(30, 30), ZIndex = 23,
        Children = { Corner(Theme.Radius.Chip) },
    }, Dialog)
    Kit.Icon(CloseButton, Kit.Icons.close, 14, Palette.SubText, {
        Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 24,
    })
    if Options.Ripple then Kit.Ripple(CloseButton) end
    return Pop, Scroll, CloseButton
end

function WindowMT:SetupOverlayPosition(Options: { [string]: any }, Dialog: any)
    local function ViewportDialogPosition(YOffset: any)
        local Scale = math.max(self.UIScale and self.UIScale.Scale or 1, 0.01)
        if Options.InsideBody and self.Body then
            local BodySize = self.Body.AbsoluteSize
            local BodyWidth, BodyHeight = BodySize.X / Scale, BodySize.Y / Scale
            local DialogWidth, DialogHeight = Dialog.Size.X.Offset, Dialog.Size.Y.Offset
            local MinX, MaxX = math.min(DialogWidth / 2 + 12, BodyWidth / 2), math.max(BodyWidth - DialogWidth / 2 - 12, BodyWidth / 2)
            local MinY, MaxY = math.min(DialogHeight / 2 + 12, BodyHeight / 2), math.max(BodyHeight - DialogHeight / 2 - 12, BodyHeight / 2)
            return UDim2.fromOffset(
                math.clamp(BodyWidth / 2, MinX, MaxX),
                math.clamp(BodyHeight / 2 + (YOffset or 0), MinY, MaxY))
        end
        local Viewport = self:GetViewport()
        local BodyPosition = self.Body and self.Body.AbsolutePosition or Vector2.new(0, 0)
        local Width = Dialog.Size.X.Offset * Scale
        local Height = Dialog.Size.Y.Offset * Scale
        local CenterX = math.clamp(Viewport.X / 2, math.min(Width / 2 + 12, Viewport.X / 2), math.max(Viewport.X - Width / 2 - 12, Viewport.X / 2))
        local CenterY = math.clamp(Viewport.Y / 2, math.min(Height / 2 + 12, Viewport.Y / 2), math.max(Viewport.Y - Height / 2 - 12, Viewport.Y / 2))
        return UDim2.fromOffset((CenterX - BodyPosition.X) / Scale, (CenterY - BodyPosition.Y) / Scale + (YOffset or 0))
    end
    return ViewportDialogPosition
end

function WindowMT:MakeOverlay(TitleText: string, IconId: any, DialogWidth: any, DialogHeight: any, OnClose: any, Build: any, SubText: any, Options: { [string]: any }?)
    Options = Options or {}
    local Palette = self:Theme()
    local Head = 72
    local Blocker, MaxWidth, MaxHeight, Dialog = self:BuildOverlayDialog(DialogWidth, DialogHeight)
    local Pop, Scroll, CloseButton = self:BuildOverlayHeader(TitleText, IconId, SubText, Options, Palette, Head, Dialog)
    local IsOpen = false
    local Built = Build == nil
    local function StartHeight() return math.min(Options.StartH or math.huge, MaxHeight()) end
    local GoalHeight, Fitted, FittedSize, FitQueued = StartHeight(), false, nil, false
    local Layout = Scroll:FindFirstChildOfClass("UIListLayout")
    local function ContentHeight()
        local Ratio = math.max(self.UIScale.Scale, 0.01)
        local Absolute, Off = Dialog.AbsoluteSize.Y, Dialog.Size.Y.Offset
        if Absolute > 0 and Off > 0 then Ratio = Absolute / Off end
        return Layout.AbsoluteContentSize.Y / Ratio
    end
    local function Fit()
        local Content = ContentHeight()
        if Content <= 0 then return end
        GoalHeight = math.clamp(math.ceil(Content) + Head + 1 + 16 + 20 + 2, math.min(MaxHeight(), Options.MinH or 280), MaxHeight())
        local Goal = UDim2.new(0, MaxWidth(), 0, GoalHeight)
        if Fitted and FittedSize == Goal then return end
        if Fitted and IsOpen then
            Motor.Tween(Dialog, { Size = Goal }, 0.22, "Quint.Out")
        else
            Dialog.Size = Goal
        end
        Fitted = true
        FittedSize = Goal
    end
    Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        if FitQueued then return end
        FitQueued = true
        task.defer(function()
            FitQueued = false
            if Layout.Parent then Fit() end
        end)
    end)
    self:AddResizeHook(function()
        Motor.CancelAll(Dialog)
        if not IsOpen then
            Blocker.Visible = false
            Dialog.Visible = false
        end
        if Fitted then
            Fit()
        else
            GoalHeight = StartHeight()
            Dialog.Size = UDim2.new(0, MaxWidth(), 0, GoalHeight)
        end
    end)
    local ViewportDialogPosition = self:SetupOverlayPosition(Options, Dialog)
    local function Open()
        if not Built then
            Built = true
            Build(Scroll)
        end
        IsOpen = true
        if self.Body and not self.Minimized then self.Body.ClipsDescendants = false end
        Motor.CancelAll(Dialog)
        Motor.CancelAll(Pop)
        Dialog.Size = UDim2.new(0, MaxWidth(), 0, GoalHeight)
        Blocker.Position = UDim2.new(0, 0, 0, 0)
        Blocker.Size = UDim2.new(1, 0, 1, 0)
        Blocker.BackgroundTransparency = 1
        Blocker.Visible = true
        Dialog.Visible = true
        local TargetPosition = ViewportDialogPosition(0)
        Dialog.Position = ViewportDialogPosition(14)
        Pop.Scale = 0.94
        Motor.Tween(Blocker, { BackgroundTransparency = 0.45 }, 0.24, "Quad.Out")
        Motor.Tween(Dialog, { Position = TargetPosition }, 0.34, "Quint.Out")
        Motor.Tween(Pop, { Scale = 1 }, 0.4, "Back.Out")
    end
    local function Close()
        if not IsOpen then
            if Blocker.Visible then
                Motor.CancelAll(Dialog)
                Motor.CancelAll(Pop)
                Blocker.BackgroundTransparency = 1
                Blocker.Visible = false
                Dialog.Visible = false
                Dialog.Position = UDim2.new(0.5, 0, 0.5, 0)
                Pop.Scale = 1
            end
            return
        end
        IsOpen = false
        Motor.CancelAll(Dialog)
        Motor.CancelAll(Pop)
        Motor.Tween(Blocker, { BackgroundTransparency = 1 }, 0.2, "Quad.In")
        Motor.Tween(Pop, { Scale = 0.96 }, 0.2, "Quad.In")
        Motor.Tween(Dialog, { Position = UDim2.new(0.5, 0, 0.5, 10) }, 0.2, "Quad.In", function()
            if not IsOpen then
                Dialog.Visible = false
                Blocker.Visible = false
                Dialog.Position = UDim2.new(0.5, 0, 0.5, 0)
                Pop.Scale = 1
                if OnClose then OnClose() end
            end
        end)
    end
    local function Showing() return IsOpen end
    CloseButton.Activated:Connect(Close)
    Blocker.Activated:Connect(Close)
    return Dialog, Scroll, Blocker, Open, Close, Showing, CloseButton
end

function WindowMT:MakeLazyOverlay(...)
    local Args = table.pack(...)
    local Real
    local function Open()
        if not Real then Real = table.pack(self:MakeOverlay(table.unpack(Args, 1, Args.n))) end
        Real[4]()
    end
    local function Close()
        if Real then Real[5]() end
    end
    local function IsOpen(): boolean
        return Real ~= nil and Real[6]() == true
    end
    return nil, nil, nil, Open, Close, IsOpen, nil
end

function WindowMT:IsTabActive(Entry: any): boolean
    return self.SearchActiveFrame ~= nil and self.PageOwner[self.SearchActiveFrame] == Entry
end

function WindowMT:PaintTab(Entry: any, Active: any, Instant: boolean?, Duration: number?)
    local Palette = self:Theme()
    local State = Active and "active" or "idle"
    if Entry.Shown == State and not Instant then return end
    Entry.Shown = State
    local Goal = { TextColor3 = Active and Palette.Text or Palette.SubText }
    local ButtonGoal = {
        BackgroundColor3 = Active and Palette.AccentSoft or Palette.Card,
        BackgroundTransparency = Active and 0.62 or 1,
    }
    if Instant then
        Motor.Set(Entry.Label, Goal)
        Motor.Set(Entry.Button, ButtonGoal)
    else
        Motor.Tween(Entry.Label, Goal, Duration or 0.14, "Quad.Out")
        Motor.Tween(Entry.Button, ButtonGoal, Duration or 0.14, "Quad.Out")
    end
    Entry.Button.ZIndex = Active and 3 or 4
end

function WindowMT:MoveIndicator(Button: any, Instant: boolean?)
    local Indicator = self.TabIndicator
    if not Indicator or not Button then return end
    local Holder = Button:FindFirstChild("Rail") or Button
    local Old = Indicator.Parent
    local OldButton = Old and Old.Name == "Rail" and Old.Parent or Old
    local Scale = math.max(self.UIScale.Scale, 0.01)
    local FromX, FromWidth
    if not Instant and Old and Old ~= Holder and OldButton and OldButton:IsA("GuiObject") then
        local Source = (Motor.IsTweening(Indicator) and Indicator.AbsoluteSize.X > 1) and Indicator or OldButton
        FromX = (Source.AbsolutePosition.X - Button.AbsolutePosition.X) / Scale
        FromWidth = Source.AbsoluteSize.X / Scale
    end
    Motor.CancelAll(Indicator)
    Indicator.Parent = Holder
    Indicator.Visible = true
    if FromX and FromWidth and FromWidth > 0 then
        Indicator.Position = UDim2.new(0, FromX, 0, 0)
        Indicator.Size = UDim2.new(0, FromWidth, 1, 0)
        Motor.Tween(Indicator, { Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 1, 0) }, 0.3, "Quint.Out")
    else
        Indicator.Position = UDim2.new(0, 0, 0, 0)
        Indicator.Size = UDim2.new(1, 0, 1, 0)
    end
end

function WindowMT:RevealTab(TabButton: GuiButton?, Instant: boolean?)
    local Bar = self.TabScroll
    if not Bar or not TabButton then return end
    pcall(function()
        local Scale = math.max(self.UIScale.Scale, 0.01)
        local Pad = 0
        local Padding = Bar:FindFirstChildOfClass("UIPadding")
        if Padding then
            Pad = (Padding.PaddingLeft.Offset + Padding.PaddingRight.Offset) * Scale
        end
        local View = (Bar.AbsoluteSize.X - Pad) / Scale
        local Content = Bar.AbsoluteCanvasSize.X / Scale
        if Content <= 0 or View <= 0 then return end
        if Content <= View + 1 then
            if math.abs(Bar.CanvasPosition.X) > 0.5 then
                Motor.CancelAll(Bar)
                if Instant then
                    Bar.CanvasPosition = Vector2.new(0, 0)
                else
                    Motor.Tween(Bar, { CanvasPosition = Vector2.new(0, 0) }, 0.18, "Quad.Out")
                end
            end
            return
        end
        local Current = Bar.CanvasPosition.X
        local MaxScroll = math.max(0, Content - View)
        local Left = (TabButton.AbsolutePosition.X - Bar.AbsolutePosition.X) / Scale + Current
        local Right = Left + (TabButton.AbsoluteSize.X / Scale)
        local Margin = math.min(10, math.max(0, (View - (Right - Left)) / 2))
        local Start = math.clamp(Left - Margin, 0, MaxScroll)
        local Finish = math.clamp(Right + Margin - View, 0, MaxScroll)
        if Left >= Current + 1 and Right <= Current + View - 1 then return end
        local Target
        if Right > Current + View - 1 then
            Target = Finish
            if Start > Target then Target = Start end
        elseif Left < Current + 1 then
            Target = Start
            if Finish < Target then Target = Finish end
        end
        if Target == nil then return end
        if math.abs(Target - Current) < 0.5 then return end
        Motor.CancelAll(Bar)
        if Instant then
            Bar.CanvasPosition = Vector2.new(Target, 0)
        else
            Motor.Tween(Bar, { CanvasPosition = Vector2.new(Target, 0) }, 0.2, "Quad.Out")
        end
    end)
end

function WindowMT:FadePage()
    local Curtain = self.PageCurtain
    if not Curtain then return end
    Motor.CancelAll(Curtain)
    Curtain.BackgroundTransparency = 0.1
    Curtain.Visible = true
    Motor.Tween(Curtain, { BackgroundTransparency = 1 }, 0.24, "Sine.Out", function() Curtain.Visible = false end)
end

function WindowMT:PageOrder(Page: any)
    local Owner = self.PageOwner[Page]
    if not Owner then return 0 end
    for k, v in ipairs(self.Tabs) do
        if v == Owner then return k end
    end
    return 0
end

function WindowMT:HideAllPages()
    for _, v in ipairs(self.Tabs) do v.ScrollFrame.Visible = false end
    self.SearchActiveFrame = nil
end

function WindowMT:HideOtherPages(Keep: any)
    for _, v in ipairs(self.Tabs) do
        if v.ScrollFrame ~= Keep then v.ScrollFrame.Visible = false end
    end
end

function WindowMT:ActivateScroll(Page: any, TabButton: GuiButton, _, SkipAnim: any)
    if not SkipAnim and self.SearchActiveFrame == Page and Page.Visible then return end
    local Target = self.PageOwner[Page]
    if not Target then
        for _, v in ipairs(self.Tabs) do
            if v.Button == TabButton then Target = v break end
        end
    end
    local PrevPage = self.SearchActiveFrame
    local Prev = PrevPage and self.PageOwner[PrevPage]
    local TargetRoot, PrevRoot = Target, Prev
    if PrevPage ~= Page and self.OpenDropdown then self.OpenDropdown() end
    if PrevPage and PrevPage ~= Page then PrevPage.Visible = false end
    self:HideOtherPages(Page, TargetRoot)
    if Prev and Prev ~= Target then
        if PrevRoot ~= TargetRoot and PrevRoot then
            self:PaintTab(PrevRoot, false, SkipAnim)
            if self.OnPageHidden then pcall(self.OnPageHidden, self, PrevRoot) end
        end
    end
    if TargetRoot then
        self:PaintTab(TargetRoot, true, SkipAnim)
        TargetRoot.LastPage = Page
    end
    self:MoveIndicator(TabButton, SkipAnim)
    local Base = self.PageBase[Page] or 0
    Motor.CancelAll(Page)
    Page.Position = UDim2.new(0, 0, 0, Base)
    Page.Visible = true
    if not SkipAnim and not self.Lite and PrevPage and PrevPage ~= Page then
        Page.Position = UDim2.new(0, self:PageOrder(Page) < self:PageOrder(PrevPage) and -20 or 20, 0, Base)
        Motor.Tween(Page, { Position = UDim2.new(0, 0, 0, Base) }, 0.34, "Quint.Out")
        self:FadePage()
    end
    self:RevealTab(TabButton, SkipAnim)
    self.SearchActiveFrame = Page
    if self.OnPageShown and PrevRoot ~= TargetRoot then pcall(self.OnPageShown, self, TargetRoot) end
end

function WindowMT:OpenPage(Page: any, Button: GuiButton)
    if self.Minimized and self.SetMinimized then self.SetMinimized(false) end
    if self.SearchMode then
        self:ActivateScroll(Page, Button)
        self.PreSearchFrame = Page
        self:RefreshSectionVisibility()
    else
        if self.SearchBox.Text ~= "" then self.SearchBox.Text = "" end
        self:ActivateScroll(Page, Button)
    end
end

Window.MenuMT = MenuMT
Window.QuantumOnyx = QuantumOnyx
Window.SectionMT = SectionMT
Window.TabGap = TabGap
Window.TabHeight = TabHeight
Window.TabIcon = TabIcon
Window.TabPad = TabPad
Window.TabMT = TabMT
Window.WindowMT = WindowMT

return Window
