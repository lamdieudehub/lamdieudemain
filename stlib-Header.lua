local Library = ...
local Services = Library.Services
local Motor = Library.Motor
local Theme = Library.Theme
local Helpers = Library.Helpers
local Kit = Library.Kit
local Shared = Library.Shared
local Window = Library.Window
local Corner, New, Rgb, Stroke = Shared.Corner, Shared.New, Shared.Rgb, Shared.Stroke
local RegisterTranslatable, Tlabel = Library.Translate.RegisterTranslatable, Library.Translate.Tlabel
local WindowMT = Window.WindowMT

local Header = {}

function WindowMT:BuildToggle(TogDrag: any)
    local IsMobile = Services.UserInputService.TouchEnabled and not Services.UserInputService.KeyboardEnabled
    local DragThreshold = IsMobile and 16 or 8
    local function ToggleSize()
        local Interface = self.ToggleUIScale
        local Scale = Interface and Interface.Scale > 0 and Interface.Scale or 1
        return self.ToggleClose.Size.X.Offset * Scale
    end
    local function ClampToggle()
        if not self.ToggleClose then return end
        local Position = self.ToggleClose.Position
        if Position.X.Scale ~= 0 or Position.Y.Scale ~= 0 then return end
        local Viewport = self:GetViewport()
        local TogSize = ToggleSize()
        local CurrentX = Position.X.Offset
        local CurrentY = Position.Y.Offset
        local ClampedX = math.clamp(CurrentX, 4, math.max(4, Viewport.X - TogSize - 4))
        local ClampedY = math.clamp(CurrentY, 4, math.max(4, Viewport.Y - TogSize - 4))
        if ClampedX ~= CurrentX or ClampedY ~= CurrentY then
            self.ToggleClose.Position = UDim2.fromOffset(ClampedX, ClampedY)
        end
    end
    self.ClampToggle = ClampToggle
    local function PinToggle()
        local Absolute = self.ToggleClose.AbsolutePosition
        self.ToggleClose.Position = UDim2.fromOffset(Absolute.X, Absolute.Y)
        ClampToggle()
    end
    local function OnDragBegin(Input: any)
        if TogDrag.on then return end
        if Input.UserInputType ~= Enum.UserInputType.MouseButton1
            and Input.UserInputType ~= Enum.UserInputType.Touch then return end
        TogDrag.on = true
        TogDrag.input = Input
        TogDrag.moved = false
        TogDrag.start = Vector2.new(Input.Position.X, Input.Position.Y)
        PinToggle()
        TogDrag.origin = self.ToggleClose.Position
    end
    self.ToggleLogo.InputBegan:Connect(OnDragBegin)
    self:Bind(Services.UserInputService.InputChanged, function(Input: InputObject)
        if not TogDrag.on or not TogDrag.start or not TogDrag.origin or not TogDrag.input then return end
        if Input == TogDrag.input
            or (TogDrag.input.UserInputType == Enum.UserInputType.MouseButton1
                and Input.UserInputType == Enum.UserInputType.MouseMovement) then
            local Delta = Vector2.new(Input.Position.X, Input.Position.Y) - TogDrag.start
            if not TogDrag.moved and Delta.Magnitude > DragThreshold then TogDrag.moved = true end
            if TogDrag.moved then
                local Viewport = self:GetViewport()
                local TogSize = ToggleSize()
                local NewX = math.clamp(TogDrag.origin.X.Offset + Delta.X, 4, math.max(4, Viewport.X - TogSize - 4))
                local NewY = math.clamp(TogDrag.origin.Y.Offset + Delta.Y, 4, math.max(4, Viewport.Y - TogSize - 4))
                self.ToggleClose.Position = UDim2.fromOffset(NewX, NewY)
            end
        end
    end)
    self:Bind(Services.UserInputService.InputEnded, function(Input: InputObject)
        if not TogDrag.on then return end
        if Input == TogDrag.input or Input.UserInputType == Enum.UserInputType.MouseButton1
            or Input.UserInputType == Enum.UserInputType.Touch then
            TogDrag.on = false
            TogDrag.input = nil
            TogDrag.start = nil
            TogDrag.origin = nil
            ClampToggle()
            task.delay(0.12, function() TogDrag.moved = false end)
        end
    end)
end

function WindowMT:BindToggle(TogDrag: any)
    self.UIKeybindCode = Enum.KeyCode.RightControl
    self.UIKeybindListening = false
    self.Save:RegisterKey("_opt_UIKeybind")
    do
        local Saved = self.Save:Get("_opt_UIKeybind", "RightControl")
        local Code = Shared:LookupEnum(Enum.KeyCode, Saved)
        if Code then self.UIKeybindCode = Code end
    end
    self:Bind(Services.UserInputService.InputBegan, function(Input: InputObject)
        if Input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if Input.KeyCode == Enum.KeyCode.Unknown then return end
        if self.UIKeybindListening then
            self.UIKeybindCode = Input.KeyCode
            self.Save:Save("_opt_UIKeybind", Input.KeyCode.Name)
            self.UIKeybindListening = false
            if self.KeybindValueLabel then self.KeybindValueLabel.Text = Input.KeyCode.Name end
            return
        end
        if Services.UserInputService:GetFocusedTextBox() then return end
        if Input.KeyCode == self.UIKeybindCode then
            self:ToggleUI()
        end
    end)
    local LastTogglePressTime = 0
    local function OnToggleLogoActivated()
        if TogDrag.moved then return end
        local Now = tick()
        if Now - LastTogglePressTime < 0.22 then return end
        LastTogglePressTime = Now
        local Pulse = self.TogglePulseScale
        if Pulse then
            Motor.CancelAll(Pulse)
            Pulse.Scale = 1
            Motor.Tween(Pulse, { Scale = 0.90 }, 0.10, "Quad.Out", function()
                if Pulse.Parent and not self.Cleaned then Motor.Tween(Pulse, { Scale = 1 }, 0.20, "Back.Out") end
            end)
        end
        self:ToggleUI()
    end
    self.ToggleLogo.Activated:Connect(OnToggleLogoActivated)
end

function WindowMT:SetupToggle()
    local TogDrag = { on = false, moved = false, start = nil, origin = nil, input = nil }
    self:BuildToggle(TogDrag)
    self:BindToggle(TogDrag)
end

function WindowMT:ToggleUI(ForceState: boolean)
    local WantVisible = ForceState
    if WantVisible == nil then WantVisible = not self.UIVisible end
    if WantVisible == self.UIVisible then return end
    self.ToggleTransitionToken = (self.ToggleTransitionToken or 0) + 1
    local TransitionToken = self.ToggleTransitionToken
    self.UIVisible = WantVisible
    if not WantVisible and self.StopIntro then self:StopIntro() end
    if not WantVisible and self.OpenDropdown then self.OpenDropdown() end
    self.ToggleClose.Visible = true
    self.ToggleLogo.Visible = true
    if WantVisible then
        if self.CloseBodyRestPosition then
            Motor.CancelAll(self.Body)
            self.Body.Position = self.CloseBodyRestPosition
            self.CloseBodyRestPosition = nil
        end
        self.Body.Visible = false
        self:ClampBody()
        self:Reveal(true)
    elseif self.Lite or self.Minimized or self.Minimizing then
        Motor.CancelAll(self.Body)
        Motor.CancelAll(self.Curtain)
        self.Curtain.Visible = false
        self.Body.Visible = false
    else
        Motor.Finish(self.Body)
        self:SealIntro()
        local RestPosition = self.Body.Position
        self.CloseBodyRestPosition = RestPosition
        local EndPosition = UDim2.new(RestPosition.X.Scale, RestPosition.X.Offset,
            RestPosition.Y.Scale, RestPosition.Y.Offset + 16)
        Motor.CancelAll(self.Curtain)
        self.Curtain.BackgroundTransparency = 1
        self.Curtain.Visible = true
        Motor.Tween(self.Body, { Position = EndPosition }, 0.22, "Quint.In")
        Motor.Tween(self.Curtain, { BackgroundTransparency = 0 }, 0.22, "Sine.In", function()
            if TransitionToken ~= self.ToggleTransitionToken then return end
            if not self.UIVisible then
                self.Body.Visible = false
                self.Body.Position = RestPosition
            end
            self.Curtain.Visible = false
        end)
    end
end

function Header:ReadableOn(Color: Color3)
    if Theme.Contrast(Color3.new(1, 1, 1), Color) >= 3 then return Color3.new(1, 1, 1) end
    return Color3.fromRGB(12, 12, 18)
end

function Header:DialogButton(Owner: any, Parent: Instance, Text: string, Options: { [string]: any }?)
    Options = Options or {}
    local Palette = Owner:Theme()
    local Kind = Options.Kind or "primary"
    local Size = Options.Size or UDim2.new(1, 0, 0, 44)
    local Name = Options.Name or "ActionButton"
    local Radius = Options.Radius or Theme.Radius.Tile
    if Kind == "quiet" then
        local Fill = Options.Fill or "Tile"
        local Quiet = New("TextButton", {
            Name = Name, BackgroundColor3 = Palette[Fill], BorderSizePixel = 0, Size = Size, Position = Options.Position,
            AnchorPoint = Options.Anchor, Text = Text, Font = Enum.Font.GothamBold, TextSize = Options.TextSize or 14,
            TextColor3 = Palette[Options.TextRole or "SubText"], AutoButtonColor = false, LayoutOrder = Options.Order or 0,
            Children = { Corner(Radius) },
        }, Parent)
        RegisterTranslatable(Quiet, Text)
        return Quiet
    end
    local Slot = New("Frame", {
        Name = Name .. "Slot", BackgroundTransparency = 1, BorderSizePixel = 0, Size = Size, Position = Options.Position,
        AnchorPoint = Options.Anchor, LayoutOrder = Options.Order or 0,
    }, Parent)
    local Face = New("Frame", {
        Name = "Face", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1,
        Children = { Corner(Radius) },
    }, Slot)
    if Kind == "danger" then
        Kit.Tone(Face, Palette.Bad, Theme.Mix(Palette.Bad, Color3.new(0, 0, 0), 0.25), 90)
    else
        Kit.Tone(Face, Palette.Accent, Palette.AccentMid, 90)
    end
    local Button = New("TextButton", {
        Name = Name, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Text = Text,
        Font = Enum.Font.GothamBold, TextSize = Options.TextSize or 14, AutoButtonColor = false, ZIndex = 2,
        TextColor3 = Kind == "danger" and Palette.Text or Palette.OnAccent, Children = { Corner(Radius) },
    }, Slot)
    RegisterTranslatable(Button, Text)
    return Button
end

function Header:RowButton(Owner: any, Parent: Instance, Text: string, Options: { [string]: any })
    local Palette = Owner:Theme()
    local Ink = Options.Ink or "SubText"
    local Button = New("TextButton", {
        Name = Options.Name, BackgroundColor3 = Palette.Well, BorderSizePixel = 0, AutoButtonColor = false, Text = Text,
        Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Palette[Ink], LayoutOrder = Options.Order or 0,
        AnchorPoint = Options.Anchor, Position = Options.Position, Size = UDim2.fromOffset(Options.Width, 30),
        Children = { Corner(Theme.Radius.Chip) },
    }, Parent)
    RegisterTranslatable(Button, Text)
    local Control = { Armed = false }
    local Token, Label = 0, Text
    local function Paint(Duration: number)
        local Table = Owner:Theme()
        local Fill, Color = Table.Well, Table[Ink]
        if Control.Armed then Fill, Color = Theme.Mix(Table.Bad, Color3.new(0, 0, 0), 0.25), Table.Text end
        Motor.Tween(Button, { BackgroundColor3 = Fill, TextColor3 = Color }, Duration, "Quad.Out")
    end
    function Control.Disarm()
        if not Control.Armed then return end
        Control.Armed = false
        Token +=  1
        if Button.Parent then
            Button.Text = Label
            Paint(0.18)
        end
    end
    Button.Activated:Connect(function()
        if Options.Confirm and not Control.Armed then
            Control.Armed, Label = true, Button.Text
            Token +=  1
            local Mine = Token
            Button.Text = Options.Confirm
            Paint(0.12)
            task.delay(3, function()
                if Control.Armed and Token == Mine then Control.Disarm() end
            end)
            return
        end
        Control.Disarm()
        Options.OnClick()
    end)
    return Button, Control
end

function WindowMT:BuildOverlayControls()
    local function CloseOverlays()
        if self.OpenDropdown then self.OpenDropdown() end
        if self.CloseCredits and self.CreditsOpen and self.CreditsOpen() then self.CloseCredits() end
        if self.CloseSettings and self.SettingsOpen and self.SettingsOpen() then self.CloseSettings() end
        if self.CloseSaveManager and self.SaveManagerOpen and self.SaveManagerOpen() then self.CloseSaveManager() end
        if self.CloseNoticeCenter and self.NoticeCenterOpen and self.NoticeCenterOpen() then self.CloseNoticeCenter() end
        if self.SweepStaleOverlays then self:SweepStaleOverlays() end
    end
    local function FitPills()
        local Widest = 0
        for _, v in ipairs({ self.FpsLabel, self.PingLabel }) do
            if v then
                local Sample = v == self.PingLabel and "9999 ms" or "999 FPS"
                local TextWidth = math.max(
                    Window:MeasureText(v.Text or "", v.TextSize or 12, v.Font),
                    Window:MeasureText(Sample, v.TextSize or 12, v.Font))
                Widest = math.max(Widest, math.ceil(TextWidth) + 20)
            end
        end
        Widest = math.clamp(Widest, 52, 88)
        for _, v in ipairs(self.StatsPills:GetChildren()) do
            if v:IsA("Frame") and v:GetAttribute("PillFor") then
                v.Size = UDim2.fromOffset(Widest, 24)
            end
        end
        self.StatsPills.Size = UDim2.fromOffset(Widest * 2 + (self.StatsPillsGap or 8), 24)
    end
    self.FitPills = FitPills
    local function PaintPills(Fps: number, Ping: number)
        local Palette = self:Theme()
        local FpsText = string.format("%d FPS", math.floor(Fps + 0.5))
        local FpsColor = Fps >= 50 and Palette.Good or (Fps >= 30 and Palette.Warn or Palette.Bad)
        local PingText = string.format("%d ms", math.floor(Ping + 0.5))
        local PingColor = Ping <= 80 and Palette.Good or (Ping <= 160 and Palette.Warn or Palette.Bad)
        if self.FpsLabel.Text ~= FpsText then self.FpsLabel.Text = FpsText end
        if self.FpsLabel.TextColor3 ~= FpsColor then self.FpsLabel.TextColor3 = FpsColor end
        if self.PingLabel.Text ~= PingText then self.PingLabel.Text = PingText end
        if self.PingLabel.TextColor3 ~= PingColor then self.PingLabel.TextColor3 = PingColor end
    end
    table.insert(self.ThemeHooks, function()
        if self.Minimized and self.Perf then PaintPills(self.Perf.fps, self.Perf.ping) end
    end)
    return CloseOverlays, PaintPills
end

function WindowMT:BuildCloseConfirm(Radius: any)
    local Palette = self:Theme()
    local BlurOverlay = New("Frame", {
        Name = "BlurOverlay", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4,
        BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), Visible = false, Active = true, ZIndex = 40,
        Children = {
            Corner(Radius.Window),
            New("TextButton", {
                Name = "ClickBlocker", BackgroundTransparency = 1, BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 1, 0), Text = "", AutoButtonColor = false, Active = true, ZIndex = 40,
            }),
        },
    }, self.Body)
    local Dialog = New("Frame", {
        Name = "ConfirmDialog", BackgroundColor3 = Palette.Body, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.fromOffset(340, 180), Visible = false, Active = true, ZIndex = 41,
        Children = { Corner(Radius.Window) },
    }, BlurOverlay)
    Tlabel("Are you sure?", {
        Anchor = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 28), Size = UDim2.new(1, -48, 0, 22),
        Font = Enum.Font.GothamBold, TextSize = 17, Color = Palette.Text, Align = Enum.TextXAlignment.Center,
        ZIndex = 42, Parent = Dialog,
    })
    Tlabel("Close and destroy interface?", {
        Anchor = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 58), Size = UDim2.new(1, -48, 0, 18),
        Font = Enum.Font.Gotham, TextSize = 13, Color = Palette.SubText, Align = Enum.TextXAlignment.Center,
        ZIndex = 42, Parent = Dialog,
    })
    local ConfirmButton = Header:DialogButton(self, Dialog, "Yes", {
        Kind = "danger", Name = "ConfirmButton", Anchor = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -24),
        Size = UDim2.new(0.5, -30, 0, 40),
    })
    local CancelButton = Header:DialogButton(self, Dialog, "No", {
        Kind = "quiet", Name = "CancelButton", Anchor = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -24),
        Size = UDim2.new(0.5, -30, 0, 40),
    })
    ConfirmButton.Parent.ZIndex = 42
    CancelButton.ZIndex = 42
    local function ShowConfirm(Enabled: boolean?)
        BlurOverlay.Visible = Enabled
        Dialog.Visible = Enabled
        if Enabled then
            Motor.CancelAll(Dialog)
            Dialog.Position = UDim2.new(0.5, 0, 0.5, 16)
            Motor.Tween(Dialog, { Position = UDim2.new(0.5, 0, 0.5, 0) }, 0.26, "Quint.Out")
        end
    end
    return ConfirmButton, CancelButton, ShowConfirm
end

function WindowMT:BindPanelButtons(AfterExpand: any, Panels: any)
    local function OpenPanel(Key: any)
        if self.OpenDropdown then self.OpenDropdown() end
        for k, v in pairs(Panels) do
            if k ~= Key and v[3]() then v[2]() end
        end
        Panels[Key][1]()
        if Key == "Notices" then
            task.delay(0.5, function()
                self.Library.Notifications:MarkAllRead()
            end)
        end
    end
    self.CreditsBtn.Activated:Connect(function()
        AfterExpand(function() OpenPanel("Credits") end)
    end)
    self.SettingsBtn.Activated:Connect(function()
        AfterExpand(function() OpenPanel("Settings") end)
    end)
    if self.NoticeBtn then
        self.NoticeBtn.Activated:Connect(function()
            AfterExpand(function() OpenPanel("Notices") end)
        end)
    end
    self.SaveManagerBtn.Activated:Connect(function()
        AfterExpand(function()
            OpenPanel("Saves")
            if self.RefreshSaveManager then self:RefreshSaveManager() end
        end)
    end)
end

function WindowMT:SetupWindowButtons()
    local Radius = Theme.Radius
    local Minimized = false
    local MinTween = false
    local UnsubMini
    local CloseOverlays, PaintPills = self:BuildOverlayControls()
    local function Finish(State: any)
        if not MinTween then return end
        MinTween = false
        self.Minimizing = false
        if self.Body then self.Body.AnchorPoint, self.Body.Position = Vector2.new(0.5, 0.5), self.MiniRest end
        if State then
            self.MainContainer.Visible = false
            if self.Body then self.Body.Size = UDim2.fromOffset(self.MiniW, self.HeaderH) end
        else
            self.Body.ClipsDescendants = false
        end
    end
    local function SetMinimized(WantMin: boolean?)
        if WantMin == Minimized or MinTween then return end
        MinTween = true
        self.Minimizing = true
        Minimized = WantMin
        self.Minimized = WantMin
        self.MinimizeIcon.Image = WantMin and Kit.Icons.maximize or Kit.Icons.minus
        if self.HideSearchPanel then self.HideSearchPanel() end
        if WantMin then
            if self.Intro and self.Intro.Visible then self:StopIntro() end
            CloseOverlays()
            UnsubMini = self:SubscribePerf(PaintPills)
        elseif UnsubMini then
            UnsubMini()
            UnsubMini = nil
        end
        self:RefreshHeader()
        self:SweepStaleOverlays()
        if WantMin and self.LayoutMinBar then self:LayoutMinBar() end
        local Scale = math.max(self.UIScale.Scale, 0.01)
        local Sign = WantMin and -1 or 1
        local DeltaX = (self.BaseW - self.MiniW) / 2 * Scale * Sign
        local DeltaY = (self.BaseH - self.HeaderH) / 2 * Scale * Sign
        Motor.Finish(self.Body)
        local Colors, Size, Area = self.Body.Position, self.Body.Size, self:GetArea()
        self.MiniRest = UDim2.new(Colors.X.Scale + DeltaX / Area.X, Colors.X.Offset, Colors.Y.Scale + DeltaY / Area.Y, Colors.Y.Offset)
        self.Body.ClipsDescendants = true
        self.Body.AnchorPoint = Vector2.zero
        self.Body.Position = UDim2.new(Colors.X.Scale - Size.X.Offset * Scale / 2 / Area.X, Colors.X.Offset,
            Colors.Y.Scale - Size.Y.Offset * Scale / 2 / Area.Y, Colors.Y.Offset)
        if not WantMin then self.MainContainer.Visible = true end
        Motor.Tween(self.Body, {
            Size = WantMin and UDim2.fromOffset(self.MiniW, self.HeaderH) or UDim2.fromOffset(self.BaseW, self.BaseH),
        }, WantMin and 0.3 or 0.34, "Quint.Out", function() Finish(WantMin) end)
        task.delay(0.45, function()
            if MinTween then Finish(WantMin) end
        end)
    end
    self.SetMinimized = function(First, Second)
        local Want = First
        if First == self then Want = Second end
        if Want == nil then Want = not Minimized end
        SetMinimized(Want == true)
    end
    self.MinimizeButton.Activated:Connect(function()
        SetMinimized(not Minimized)
    end)
    local ConfirmButton, CancelButton, ShowConfirm = self:BuildCloseConfirm(Radius)
    self.CloseButton.Activated:Connect(function()
        if Minimized then SetMinimized(false) end
        CloseOverlays()
        ShowConfirm(true)
    end)
    ConfirmButton.Activated:Connect(function()
        ShowConfirm(false)
        self:DestroyWithSticker()
    end)
    CancelButton.Activated:Connect(function() ShowConfirm(false) end)
    self:InitOptions()
    local _, _, _, OpenCredits, CloseCredits, IsCreditsOpen = self:MakeLazyOverlay(
        "Credits", Kit.Icons.users, 460, 440, nil, function(Scroll: ScrollingFrame) self:BuildCredits(Scroll) end,
        "The people behind this script", { Ripple = true })
    self.OpenCredits, self.CloseCredits, self.CreditsOpen = OpenCredits, CloseCredits, IsCreditsOpen
    local _, _, _, OpenSettings, CloseSettings, IsSettingsOpen = self:MakeLazyOverlay(
        "Settings", Kit.Icons.settings, 500, 480, nil, function(Scroll: ScrollingFrame) self:BuildSettings(Scroll) end,
        "Interface, themes and performance")
    self.OpenSettings, self.CloseSettings, self.SettingsOpen = OpenSettings, CloseSettings, IsSettingsOpen
    local _, _, _, OpenNoticeCenter, CloseNoticeCenter, IsNoticeCenterOpen = self:MakeLazyOverlay(
        "Notifications", Kit.Icons.bell, 520, 500, nil, function(Scroll: ScrollingFrame) self:BuildNotificationCenter(Scroll) end,
        "Everything the script has told you")
    self.OpenNoticeCenter, self.CloseNoticeCenter, self.NoticeCenterOpen = OpenNoticeCenter, CloseNoticeCenter, IsNoticeCenterOpen
    local _, _, _, OpenSaveManager, CloseSaveManager, IsSaveManagerOpen = self:MakeLazyOverlay(
        "Save Manager", Kit.Icons.save, 540, 500, nil, function(Scroll: ScrollingFrame) self:BuildSaveManager(Scroll) end,
        "Keep and restore your configurations")
    self.OpenSaveManager, self.CloseSaveManager, self.SaveManagerOpen = OpenSaveManager, CloseSaveManager, IsSaveManagerOpen
    local function AfterExpand(Callback: (...any) -> ...any)
        if Minimized then
            SetMinimized(false)
            task.delay(0.4, Callback)
        else
            Callback()
        end
    end
    local Panels = {
        Credits = { OpenCredits, CloseCredits, IsCreditsOpen },
        Settings = { OpenSettings, CloseSettings, IsSettingsOpen },
        Saves = { OpenSaveManager, CloseSaveManager, IsSaveManagerOpen },
        Notices = { OpenNoticeCenter, CloseNoticeCenter, IsNoticeCenterOpen },
    }
    self:BindPanelButtons(AfterExpand, Panels)
end

function WindowMT:BuildNoticeBar(Scroll: ScrollingFrame, Owner: any, Palette: any, Radius: any, NextOrder: (...any) -> ...any)
    local Bar = Kit.Card(self, Scroll, { Name = "NoticeBar", Height = 44, Order = NextOrder() })
    local function BarButton(Name: string, Text: string, X: any, Width: any, Role: any, Callback: (...any) -> ...any, FromRight: any)
        local Button = New("TextButton", {
            Name = Name, BackgroundColor3 = Role and Palette.Accent or Palette.Tile, BorderSizePixel = 0,
            AutoButtonColor = false, Text = "",
            AnchorPoint = FromRight and Vector2.new(1, 0.5) or Vector2.new(0, 0.5),
            Position = FromRight and UDim2.new(1, -X, 0.5, 0) or UDim2.new(0, X, 0.5, 0),
            Size = UDim2.fromOffset(Width, 30), ZIndex = 4,
            Children = { Corner(Radius.Chip) },
        }, Bar)
        Helpers.Label(Text, {
            Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBold, TextSize = 12,
            Color = Role and Palette.OnAccent or Palette.SubText, Align = Enum.TextXAlignment.Center,
            Truncate = true, ZIndex = 5, Parent = Button,
        })
        Kit.Ripple(Button)
        Button.Activated:Connect(Callback)
        return Button
    end
    local CountLabel = Helpers.Label("", {
        Name = "NoticeCount", Position = UDim2.new(0, 14, 0, 0), Size = UDim2.fromOffset(220, 44),
        Font = Enum.Font.GothamMedium, TextSize = 12, Color = Palette.Mute, Align = Enum.TextXAlignment.Left,
        Truncate = true, ZIndex = 4, Parent = Bar,
    })
    BarButton("ClearAll", "CLEAR ALL", 14, 96, false, function()
        Owner.Library.Notifications:ClearLog()
    end, true)

    local EnableGroup = New("TextButton", {
        Name = "EnableList", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -122, 0.5, 0),
        Size = UDim2.fromOffset(84, 30), ZIndex = 5,
    }, Bar)
    return CountLabel, EnableGroup
end

function WindowMT:BuildNoticeList(Scroll: ScrollingFrame, Palette: any, NextOrder: (...any) -> ...any, PaintChips: any)
    PaintChips()

    local List = New("Frame", {
        Name = "NoticeList", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = NextOrder(),
        Children = { New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) },
    }, Scroll)

    local EmptyLabel = Helpers.Label("", {
        Name = "Empty", Size = UDim2.new(1, 0, 0, 120), Font = Enum.Font.GothamMedium, TextSize = 13,
        Color = Palette.Mute, Align = Enum.TextXAlignment.Center, TextWrapped = true, ZIndex = 3,
        LayoutOrder = 1, Parent = List,
    })
    EmptyLabel.Visible = false

    local function TimeAgo(Point: any): string
        local Delta = os.time() - (tonumber(Point) or os.time())
        if Delta < 5 then return "just now" end
        if Delta < 60 then return Delta .. "s ago" end
        if Delta < 3600 then return math.floor(Delta / 60) .. "m ago" end
        if Delta < 86400 then return math.floor(Delta / 3600) .. "h ago" end
        return math.floor(Delta / 86400) .. "d ago"
    end

    return List, EmptyLabel, TimeAgo
end

function WindowMT:BuildNotificationCenter(Scroll: ScrollingFrame)
    local Owner = self
    local Palette = self:Theme()
    local Radius = Theme.Radius
    local TextService = Services.TextService
    local Order = 0
    local function NextOrder()
        Order += 1
        return Order
    end
    local Filter = "all"
    local ListOn = Owner.Save:Get("_opt_NoticeList", false) == true
    local Paint
    local PaintChips

    local CountLabel, EnableGroup = self:BuildNoticeBar(Scroll, Owner, Palette, Radius, NextOrder)
    local ToggleLabel, Box, Edge, Check
    local function PaintToggle(Enabled: boolean?, Animate: boolean)
        local Colors = Owner:Theme()
        local Goal = { TextColor3 = Enabled and Colors.Text or Colors.SubText }
        if Animate == false then Motor.Set(ToggleLabel, Goal) else Motor.Tween(ToggleLabel, Goal, 0.16, "Quad.Out") end
        Box.BackgroundColor3 = Enabled and Colors.Accent or Colors.Track
        Check.Visible = Enabled
        Edge.Color = Enabled and Colors.Accent or Colors.Line
        Edge.Transparency = Enabled and 0 or 0.45
    end
    Box = New("Frame", {
        Name = "Box", BackgroundColor3 = ListOn and Palette.Accent or Palette.Track, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0), Size = UDim2.fromOffset(18, 18),
        ZIndex = 5, Children = { Corner(Radius.Small) },
    }, EnableGroup)
    Edge = Stroke(ListOn and Palette.Accent or Palette.Line, ListOn and 0 or 0.45, 1)
    Edge.Parent = Box
    Check = Kit.Icon(Box, Kit.Icons.check, 14, Palette.OnAccent, {
        Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Visible = ListOn, ZIndex = 6,
    })
    ToggleLabel = Helpers.Label("Enable", {
        Name = "Label", Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -26, 1, 0),
        Font = Enum.Font.GothamBold, TextSize = 12, Color = Palette.Text,
        Align = Enum.TextXAlignment.Left, Truncate = true, ZIndex = 5, Parent = EnableGroup,
    })
    PaintToggle(ListOn, false)
    EnableGroup.Activated:Connect(function()
        ListOn = not ListOn
        Owner.Save:ElementSave("_opt_NoticeList", ListOn)
        Owner.Library.Notifications:SetEnabled(ListOn)
        PaintToggle(ListOn)
        Paint()
    end)
    Owner.Library.Notifications.Enabled = ListOn

    local Filters = { { "all", "All" }, { "success", "Success" }, { "warning", "Warning" }, { "error", "Error" }, { "info", "Info" } }
    local FilterBar = Kit.Card(self, Scroll, { Name = "NoticeFilters", Height = 46, Order = NextOrder() })
    local Chips = {}
    local Gap, ChipHeight = 6, 28
    local Cursor = 12
    PaintChips = function()
        for k, v in pairs(Chips) do
            local Enabled = k == Filter
            Motor.Tween(v.Frame, {
                BackgroundColor3 = Enabled and Palette.Accent or Palette.Track,
            }, 0.18, "Quad.Out")
            Motor.Tween(v.Label, {
                TextColor3 = Enabled and Palette.OnAccent or Palette.SubText,
            }, 0.18, "Quad.Out")
        end
    end
    for k, v in ipairs(Filters) do
        local Key, Text = v[1], v[2]
        local Width = math.max(52, math.floor(TextService:GetTextSize(Text, 12, Enum.Font.GothamBold, Vector2.new(400, 40)).X) + 22)
        local Chip = New("TextButton", {
            Name = "Chip_" .. Key, BackgroundColor3 = Palette.Track, BorderSizePixel = 0, AutoButtonColor = false,
            Text = "", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, Cursor, 0.5, 0),
            Size = UDim2.fromOffset(Width, ChipHeight), ZIndex = 4, Children = { Corner(Radius.Small) },
        }, FilterBar)
        local Label = Helpers.Label(Text, {
            Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBold, TextSize = 12, Color = Palette.SubText,
            Align = Enum.TextXAlignment.Center, Truncate = true, ZIndex = 5, Parent = Chip,
        })
        Kit.Ripple(Chip)
        Chip.Activated:Connect(function()
            Filter = Key
            PaintChips()
            Paint()
        end)
        Chips[Key] = { Frame = Chip, Label = Label }
        Cursor = Cursor + Width + Gap
    end
    local List, EmptyLabel, TimeAgo = self:BuildNoticeList(Scroll, Palette, NextOrder, PaintChips)
    local KindColor = { success = "Good", warning = "Warn", error = "Bad", info = "Accent" }
    local KindText = { success = "Success", warning = "Warning", error = "Error", info = "Info" }

    Paint = function()
        local Log = Owner.Library.Notifications.Log or {}
        List.Visible = ListOn
        EmptyLabel.Visible = false
        if not ListOn then
            CountLabel.Text = #Log == 1 and "1 notification" or (#Log .. " notifications")
            EmptyLabel.Text = "The list is switched off. Tick \"Enable\" in the bar above to see your history."
            EmptyLabel.Position = UDim2.new(0, 0, 0, 46)
            EmptyLabel.Visible = true
            if Owner.NoticeBadgePaint then pcall(Owner.NoticeBadgePaint) end
            return
        end
        EmptyLabel.Position = UDim2.new(0, 0, 0, 0)
        EmptyLabel.Visible = false
        for _, v in ipairs(List:GetChildren()) do
            if v:IsA("GuiObject") and v ~= EmptyLabel then v:Destroy() end
        end
        local Shown = 0
        for _, v in ipairs(Log) do
            local Kind = string.lower(tostring(v.Type or "info"))
            local Pass = Filter == "all" or Filter == Kind
            if Pass then
                Shown += 1
                local Row = Kit.Card(Owner, List, { Name = "NoticeRow", Height = 62, Order = Shown })
                        Row.MouseEnter:Connect(function()
                    Motor.Tween(Row, { BackgroundColor3 = Palette.Tile }, 0.14, "Quad.Out")
                end)
                Row.MouseLeave:Connect(function()
                    Motor.Tween(Row, { BackgroundColor3 = Palette.Card }, 0.18, "Quad.Out")
                end)
                local Accent = Palette[KindColor[Kind] or "Accent"]
                New("Frame", {
                    Name = "Edge", BackgroundColor3 = Accent, BorderSizePixel = 0,
                    Position = UDim2.fromOffset(0, 10), Size = UDim2.fromOffset(3, 42),
                    ZIndex = 3, Children = { Corner(0, 1) },
                }, Row)
                Kit.IconTile(Owner, Row, v.Icon or Kit.Icons.bell, 30, {
                    Position = UDim2.fromOffset(14, 16), Fill = Palette.Track, Color = Accent,
                })
                Helpers.Label(v.Title or "", {
                    Name = "Title", Position = UDim2.fromOffset(56, 12), Size = UDim2.new(1, -140, 0, 18),
                    Font = Enum.Font.GothamBold, TextSize = 13, Color = Palette.Text,
                    Align = Enum.TextXAlignment.Left, Truncate = true, ZIndex = 3, Parent = Row,
                })
                Helpers.Label(v.Description or "", {
                    Name = "Desc", Position = UDim2.fromOffset(56, 30), Size = UDim2.new(1, -140, 0, 16),
                    Font = Enum.Font.Gotham, TextSize = 12, Color = Palette.Mute,
                    Align = Enum.TextXAlignment.Left, Truncate = true, ZIndex = 3, Parent = Row,
                })
                Helpers.Label(TimeAgo(v.At), {
                    Name = "Stamp", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 12),
                    Size = UDim2.fromOffset(70, 16), Font = Enum.Font.GothamMedium, TextSize = 11,
                    Color = Palette.Mute, Align = Enum.TextXAlignment.Right, Truncate = true, ZIndex = 3, Parent = Row,
                })
                Helpers.Label(KindText[Kind] or "Info", {
                    Name = "KindTag", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 30),
                    Size = UDim2.fromOffset(70, 16), Font = Enum.Font.GothamBold, TextSize = 11,
                    Color = Accent, Align = Enum.TextXAlignment.Right, Truncate = true, ZIndex = 3, Parent = Row,
                })
            end
        end
        CountLabel.Text = #Log == 1 and "1 notification" or (#Log .. " notifications")
        EmptyLabel.Visible = Shown == 0
        EmptyLabel.Text = #Log == 0 and "Nothing here yet. Toasts you receive will stack up in this list."
            or "No notifications match this filter."
        if Owner.NoticeBadgePaint then pcall(Owner.NoticeBadgePaint) end
    end
    Paint()

    if self.UnsubNoticeLog then self.UnsubNoticeLog() end
    self.UnsubNoticeLog = self.Library.Notifications:SubscribeLog(function()
        if not ListOn then
            local Log = Owner.Library.Notifications.Log or {}
            CountLabel.Text = #Log == 1 and "1 notification" or (#Log .. " notifications")
            return
        end
        if self.NoticeCenterOpen and self.NoticeCenterOpen() then Paint() end
    end)
end

function WindowMT:PanelOpen(): boolean
    if self.ActivePanel and self.ActivePanel.IsOpen and self.ActivePanel.IsOpen() then return true end
    for _, v in ipairs({ self.CreditsOpen, self.SettingsOpen, self.SaveManagerOpen, self.NoticeCenterOpen }) do
        if type(v) == "function" then
            local Passed, Open = pcall(v)
            if Passed and Open then return true end
        end
    end
    return false
end

function WindowMT:RefreshHeader()
    local Mini, Searching = self.Minimized == true, self.SearchOpen == true
    local Tabs, Field = self.TabContainer, self.SearchField
    self.SearchBarFrame.Visible = not Mini
    self.SettingsBtn.Visible = not Mini
    if self.NoticeBtn then self.NoticeBtn.Visible = not Mini end
    if not Mini then
        if self.PendingHeaderReflow then
            self.PendingHeaderReflow = false
            task.defer(function() if self.LayoutHeader then self:LayoutHeader() end end)
        else
            self.CreditsBtn.Visible = true
            self.SaveManagerBtn.Visible = true
        end
    else
        self.SaveManagerBtn.Visible = false
        self.CreditsBtn.Visible = false
        if self.NoticeBtn then self.NoticeBtn.Visible = false end
        self.SettingsBtn.Visible = false
    end
    self.StatsPills.Visible = Mini
    local function ShowTabs(Enabled: boolean?)
        if Tabs.Visible == Enabled then return end
        Tabs.Visible = Enabled
        if Enabled then
            task.delay(0.05, function()
                local Owner = self.SearchActiveFrame and self.PageOwner[self.SearchActiveFrame]
                if Owner and Tabs.Visible then self:RevealTab(Owner.Button) end
            end)
        end
    end
    if not Field then
        ShowTabs(not Mini and not Searching)
        return
    end
    local Show = Searching and not Mini
    local X, Width = self.SearchX or 252, self.SearchW or 380
    local Rest, Full = UDim2.new(0, X, 0.5, 0), UDim2.fromOffset(Width, 40)
    Motor.CancelAll(Field)
    local Icon, Box = self.SearchFieldIcon, self.SearchBox
    if Icon then Motor.CancelAll(Icon) end
    if Mini or Show == Field.Visible then
        Field.Visible = Show
        Field.Position, Field.Size = Rest, Full
        ShowTabs(not Mini and not Show)
        if Icon then Icon.ImageTransparency = 0 end
        return
    end
    local Lite = Motor.Lite == true
    local Narrow = math.min(44, Width)
    local Tucked, Pinched = UDim2.new(0, X + Width - Narrow, 0.5, 0), UDim2.fromOffset(Narrow, 40)
    ShowTabs(true)
    if Show then
        Field.Position, Field.Size, Field.Visible = Tucked, Pinched, true
        if Icon and not Lite then
            Icon.ImageTransparency = 1
            Motor.Tween(Icon, { ImageTransparency = 0 }, 0.18, "Sine.Out")
        end
        if Box and not Lite then
            local Palette = self:Theme()
            Box.PlaceholderColor3 = Palette.Card
            Motor.Tween(Box, { PlaceholderColor3 = Palette.Mute }, 0.22, "Sine.Out")
        end
        Motor.Tween(Field, { Position = Rest, Size = Full }, Lite and 0.16 or 0.26, Lite and "Quint.Out" or "Cubic.Out", function()
            if self.SearchOpen and not self.Minimized then ShowTabs(false) end
        end)
    else
        Field.Position, Field.Size = Rest, Full
        Motor.Tween(Field, { Position = Tucked, Size = Pinched }, Lite and 0.14 or 0.2, "Cubic.InOut", function()
            if not self.SearchOpen then
                Field.Visible = false
                Field.Position, Field.Size = Rest, Full
            end
        end)
    end
end

local function ReadPing()
    local Passed, Value = pcall(function()
        local Item = Services.Stats.Network.ServerStatsItem
        local Ping = Item and Item:FindFirstChild("Data Ping")
        return Ping and Ping:GetValue()
    end)
    return Passed and tonumber(Value) or nil
end

function WindowMT:SamplePerf()
    local Perf = self.Perf
    local Now = os.clock()
    local Delta = Now - Perf.last
    if Delta > 0.2 and Perf.frames > 0 then Perf.fps = math.clamp(Perf.frames / Delta, 1, 999) end
    Perf.frames, Perf.last = 0, Now
    Perf.ping = ReadPing() or Perf.ping
    for k in pairs(Perf.subs) do pcall(k.fn, Perf.fps, Perf.ping) end
end

function WindowMT:StopPerf()
    local Perf = self.Perf
    if not Perf then return end
    Perf.token +=  1
    if Perf.beat then
        Perf.beat:Disconnect()
        Perf.beat = nil
    end
end

function WindowMT:SubscribePerf(Callback: (...any) -> ...any)
    local Perf = self.Perf
    local Sub = { fn = Callback }
    Perf.subs[Sub] = true
    Perf.count +=  1
    if Perf.count == 1 and not self.Cleaned then
        Perf.frames, Perf.last = 0, os.clock()
        local function StartBeat()
            if not Perf.beat and self.UIVisible then
                Perf.frames, Perf.last = 0, os.clock()
                Perf.beat = Services.RunService.Heartbeat:Connect(function()
                    Perf.frames += 1
                end)
            end
        end
        StartBeat()
        Perf.token +=  1
        local Token = Perf.token
        task.spawn(function()
            while Perf.token == Token do
                task.wait(1)
                if Perf.token ~= Token then return end
                if self.UIVisible then
                    StartBeat()
                    self:SamplePerf()
                else
                    if Perf.beat then
                        Perf.beat:Disconnect()
                        Perf.beat = nil
                    end
                    Perf.frames, Perf.last = 0, os.clock()
                end
            end
        end)
    end
    pcall(Callback, Perf.fps, Perf.ping)
    return function()
        if not Perf.subs[Sub] then return end
        Perf.subs[Sub] = nil
        Perf.count -=  1
        if Perf.count == 0 then self:StopPerf() end
    end
end

local RoleKey = { ServerOwner = "Warn", MainDeveloper = "AccentLight", Tester = "Good" }

local function RoleColor(Palette: any, Role: any)
    local Key = RoleKey[Role]
    if Key then return Palette[Key] end
    if Role == "WebDesigner" then return Rgb(100, 200, 255) end
    return Palette.AccentLight
end

function WindowMT:BuildCredits(Scroll: ScrollingFrame)
    local Credits = self.Config.Credits or {}
    local Palette = self:Theme()
    if #Credits == 0 then
        Tlabel("No credits were provided.", {
            Size = UDim2.new(1, 0, 0, 40), Font = Enum.Font.GothamMedium, TextSize = 13, Color = Palette.Mute,
            Align = Enum.TextXAlignment.Center, Parent = Scroll,
        })
        return
    end
    Kit.SectionTitle(self, Scroll, "Contributors", 0)
    for k, v in ipairs(Credits) do
        local Role = v.Role or "Developer"
        local Name = v.Name or "Unknown"
        local SocialUrl = v.Url or ""
        local Right = SocialUrl ~= "" and 124 or 20
        local Card = Kit.Card(self, Scroll, { Name = "CreditCard", Height = 68, Order = k })
        local Avatar = New("Frame", {
            Name = "Avatar", BackgroundColor3 = Palette.Well, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.fromOffset(40, 40), Children = { Corner(0, 1) },
        }, Card)
        Helpers.Label(string.upper(string.sub(tostring(Name), 1, 1)), {
            Size = UDim2.new(1, 0, 1, 0), Font = Enum.Font.GothamBlack, TextSize = 17, Color = RoleColor(Palette, Role),
            Align = Enum.TextXAlignment.Center, Parent = Avatar,
        })
        Helpers.Label(Name, {
            Position = UDim2.fromOffset(68, 14), Size = UDim2.new(1, -(68 + Right), 0, 20),
            Font = Enum.Font.GothamBold, TextSize = 15, Color = Palette.Text, Truncate = true, Parent = Card,
        })
        Helpers.Label(Role, {
            Position = UDim2.fromOffset(68, 36), Size = UDim2.new(1, -(68 + Right), 0, 16),
            Font = Enum.Font.GothamMedium, TextSize = 13, Color = RoleColor(Palette, Role), Truncate = true, Parent = Card,
        })
        if SocialUrl ~= "" then
            local CapturedUrl = SocialUrl
            local SocialButton = New("TextButton", {
                Name = "CopyLink", AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = Palette.Well, BorderSizePixel = 0,
                Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(96, 32), AutoButtonColor = false, Text = "",
                Children = { Corner(Theme.Radius.Chip) },
            }, Card)
            local SocialButtonLabel = Helpers.Label("COPY LINK", {
                Size = UDim2.new(1, 0, 1, 0), Font = Enum.Font.GothamBold, TextSize = 12, Color = RoleColor(Palette, Role),
                Align = Enum.TextXAlignment.Center, Parent = SocialButton,
            })
            Kit.Ripple(SocialButton)
            SocialButton.Activated:Connect(function()
                pcall(function() (setclipboard or toclipboard)(CapturedUrl) end)
                SocialButtonLabel.Text = "COPIED"
                SocialButtonLabel.TextColor3 = self:Theme().Good
                task.delay(1.4, function()
                    SocialButtonLabel.Text = "COPY LINK"
                    SocialButtonLabel.TextColor3 = RoleColor(self:Theme(), Role)
                end)
                self.Library:Notify({ Title = Name, Description = "Profile link copied to clipboard!" }, { Time = 2 })
            end)
        end
    end
end

return Header
