local Library = ...
local Motor = Library.Motor
local Theme = Library.Theme
local Helpers = Library.Helpers
local Kit = Library.Kit
local Home = Library.Home
local Shared = Library.Shared
local Window = Library.Window
local Header = Library.Header
local Corner, Dummy, IconMapping, New = Shared.Corner, Shared.Dummy, Shared.IconMapping, Shared.New
local PendingSectionIcons, RemoteIconMapping, Stroke, White = Shared.PendingSectionIcons, Shared.RemoteIconMapping, Shared.Stroke, Shared.White
local Tlabel, TranslatedText = Library.Translate.Tlabel, Library.Translate.TranslatedText
local MenuMT, SectionMT, TabGap, TabHeight = Window.MenuMT, Window.SectionMT, Window.TabGap, Window.TabHeight
local TabIcon, TabMT, TabPad, WindowMT = Window.TabIcon, Window.TabMT, Window.TabPad, Window.WindowMT

local Tabs = {}

function WindowMT:BuildDefaultTab()
    self.HomeTab = Home.Build(self)
    if self.SearchActiveFrame == self.HomeTab.ScrollFrame and self.OnPageShown then
        self:OnPageShown(self.HomeTab)
    end
end

function WindowMT:SetupOnboardingText(Save: any, Log: any, LogVersion: any, Notes: any)
    if Log then
        if type(Log.Notes) == "string" and Log.Notes ~= "" then Notes[1] = Log.Notes
        elseif type(Log.Notes) == "table" then
            for _, v in ipairs(Log.Notes) do
                if type(v) == "string" and v ~= "" then Notes[#Notes + 1] = v end
            end
        end
    end
    local function NeedsLog(): boolean
        return LogVersion ~= nil and #Notes > 0 and Save:Get("_seenUpdateVersion") ~= LogVersion
    end
    local function Text(Scroll: ScrollingFrame, Message: any, Order: number)
        Kit.Text(self, Message, "Body", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Wrapped = true,
            VAlign = Enum.TextYAlignment.Top, LayoutOrder = Order, ZIndex = 23, Parent = Scroll,
        })
    end
    local function Button(Scroll: ScrollingFrame, Name: string, Caption: string, Order: number, Callback: (...any) -> ...any, Quiet: any)
        local Clickable = Header:DialogButton(self, Scroll, Caption, {
            Name = Name, Kind = Quiet and "quiet" or "primary", Size = UDim2.new(1, 0, 0, 40), Order = Order,
        })
        Clickable.Activated:Connect(Callback)
    end
    return NeedsLog, Text, Button
end

function WindowMT:SetupOnboarding()
    local Save, Config = self.Save, self.Config
    local Log = type(Config.UpdateLog) == "table" and Config.UpdateLog or nil
    local LogVersion = Log and tostring(Log.Version or self.Version) or nil
    local Notes = {}
    local NeedsLog, Text, Button = self:SetupOnboardingText(Save, Log, LogVersion, Notes)
    local OpenPrompt, ClosePrompt, PromptOpen
    local OpenTutorial, CloseTutorial, TutorialOpen
    local OpenLog, CloseLog, LogOpen
    local Choice, FlowActive, Queued = nil, false, false
    local function ShowLogOrFinish()
        if self.Cleaned then FlowActive = false; return end
        if NeedsLog() then OpenLog() else FlowActive = false end
    end
    local function MarkTutorialSeen()
        if Save:Get("_tutorialSeen") ~= true then
            Save:Save("_tutorialSeen", true)
            Save:Flush()
        end
    end
    local function BuildPrompt(Scroll: ScrollingFrame)
        Text(Scroll, "Would you like a quick guide to the interface? You can skip it and start using the UI now.", 1)
        Button(Scroll, "StartTutorial", "Show Tutorial", 2, function()
            if not PromptOpen() then return end
            Choice = "tutorial"
            MarkTutorialSeen()
            ClosePrompt()
        end)
        Button(Scroll, "SkipTutorial", "Skip", 3, function()
            if not PromptOpen() then return end
            Choice = "skip"
            MarkTutorialSeen()
            ClosePrompt()
        end, true)
    end
    local function PromptClosed()
        if self.Cleaned then FlowActive = false; return end
        MarkTutorialSeen()
        if Choice == "tutorial" then OpenTutorial() else ShowLogOrFinish() end
    end
    local Guide, GuideBlocker, GuideArrow, GuideMessage, GuideStep, GuideNext
    local GuideIndex = 0
    local GuideConnections = {}
    local function ClearGuideConnections()
        for _, v in ipairs(GuideConnections) do v:Disconnect() end
        GuideConnections = {}
    end
    table.insert(self.CleanupHooks, ClearGuideConnections)
    local Steps = {
        { Target = function() return self.HomeTab.Button end, Text = "Use these tabs to switch pages. Sections are arranged side by side." },
        { Target = function() return self.HomeTab.ScrollFrame:FindFirstChild("Pinned", true) end, Text = "Pinned controls appear here. Hover to pin, or double-tap a control on touch devices." },
        { Target = function() return self.HomeTab.ScrollFrame:FindFirstChild("QuickRow", true) end, Text = "Use controls like these by tapping them. Other pages can include sliders, dropdowns and more." },
        { Target = function() return self.SettingsBtn end, Text = "Open Settings here to change the theme, language, scale and performance mode." },
        { Target = function() return self.SaveManagerBtn end, Text = "Use Save Manager to create, load and share your settings." },
    }
    local function PositionGuide()
        if not Guide or not Guide.Visible or self.Cleaned then return end
        local Target = Steps[GuideIndex].Target()
        local Scale = math.max(self.UIScale.Scale, 0.01)
        local BoxWidth, BoxHeight = self.BaseW, self.BaseH
        local X, Y = BoxWidth / 2, 48
        if Target and Target.AbsoluteSize.X > 0 and Target.AbsoluteSize.Y > 0 then
            X = (Target.AbsolutePosition.X - self.Body.AbsolutePosition.X + Target.AbsoluteSize.X / 2) / Scale
            Y = (Target.AbsolutePosition.Y - self.Body.AbsolutePosition.Y + Target.AbsoluteSize.Y / 2) / Scale
        end
        X, Y = math.clamp(X, 15, BoxWidth - 15), math.clamp(Y, 15, BoxHeight - 15)
        local Width, Height = math.min(340, BoxWidth - 24), 150
        local Below = Y < BoxHeight / 2
        local CardY = Below and math.min(Y + 42, BoxHeight - Height - 10) or math.max(Y - Height - 42, 10)
        local CardX = math.clamp(X - Width / 2, 10, BoxWidth - Width - 10)
        Guide.Size = UDim2.fromOffset(Width, Height)
        Guide.Position = UDim2.fromOffset(CardX, CardY)
        GuideArrow.Position = UDim2.fromOffset(X - 16, Below and math.max(Y + 6, CardY - 31) or math.min(Y - 37, CardY + Height))
        GuideArrow.Text = Below and "↑" or "↓"
    end
    local function CloseGuide()
        ClearGuideConnections()
        if Guide then Guide.Visible = false; GuideBlocker.Visible = false; GuideArrow.Visible = false end
        ShowLogOrFinish()
    end
    local function ShowStep()
        TranslatedText(GuideMessage, Steps[GuideIndex].Text)
        TranslatedText(GuideStep, "Step " .. GuideIndex .. " of " .. #Steps)
        ClearGuideConnections()
        local function Watch(Object: any, Property: any)
            if Object then GuideConnections[#GuideConnections + 1] = Object:GetPropertyChangedSignal(Property):Connect(PositionGuide) end
        end
        local Target = Steps[GuideIndex].Target()
        Watch(Target, "AbsolutePosition")
        Watch(Target, "AbsoluteSize")
        Watch(self.Body, "AbsolutePosition")
        Watch(self.Body, "AbsoluteSize")
        Watch(self.UIScale, "Scale")
        PositionGuide()
    end
    OpenTutorial = function()
        if not Guide then
            local Palette = self:Theme()
            GuideBlocker = New("TextButton", {
                Name = "TutorialBlocker", Visible = false, Active = true, AutoButtonColor = false,
                Text = "", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55,
                BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 20,
                Children = { Corner(Theme.Radius.Window) },
            }, self.Body)
            GuideArrow = New("TextLabel", {
                Name = "TutorialArrow", BackgroundTransparency = 1, BorderSizePixel = 0,
                Size = UDim2.fromOffset(32, 32), Font = Enum.Font.GothamBold, TextSize = 28,
                TextColor3 = Palette.Accent, Text = "↑", ZIndex = 23,
            }, self.Body)
            Guide = New("Frame", {
                Name = "TutorialDialog", Visible = false, Active = true, BorderSizePixel = 0,
                BackgroundColor3 = Palette.BodyLit, Size = UDim2.fromOffset(340, 150), ZIndex = 21,
                Children = { Corner(Theme.Radius.Window) },
            }, self.Body)
            GuideStep = Kit.Text(self, "Step 1 of 5", "DialogSub", {
                Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 0, 18), ZIndex = 22, Parent = Guide,
            })
            GuideMessage = Kit.Text(self, "", "Body", {
                Position = UDim2.fromOffset(16, 34), Size = UDim2.new(1, -32, 0, 58),
                Wrapped = true, VAlign = Enum.TextYAlignment.Top, ZIndex = 22, Parent = Guide,
            })
            GuideNext = Header:DialogButton(self, Guide, "Understand", {
                Name = "UnderstandTutorial", Kind = "primary", Position = UDim2.new(0, 16, 1, -48),
                Size = UDim2.new(1, -32, 0, 36),
            })
            GuideNext.Parent.ZIndex = 22
            GuideNext.Parent.Face.ZIndex = 23
            GuideNext.ZIndex = 24
            GuideNext.Activated:Connect(function()
                if not Guide.Visible then return end
                if GuideIndex >= #Steps then CloseGuide() else GuideIndex +=  1; ShowStep() end
            end)
        end
        if not self:IsTabActive(self.HomeTab) then self:OpenPage(self.HomeTab.ScrollFrame, self.HomeTab.Button) end
        GuideIndex = 1
        GuideBlocker.Visible, GuideArrow.Visible, Guide.Visible = true, true, true
        ShowStep()
    end
    local function BuildLog(Scroll: ScrollingFrame)
        Text(Scroll, "Version " .. LogVersion, 1)
        for k, v in ipairs(Notes) do Text(Scroll, "• " .. v, k + 1) end
        Button(Scroll, "CloseUpdateLog", "Got It", #Notes + 2, function() CloseLog() end)
    end
    local function LogClosed()
        if self.Cleaned then FlowActive = false; return end
        Save:Save("_seenUpdateVersion", LogVersion)
        Save:Flush()
        FlowActive = false
    end
    local function LazyOnboarding(Name: string, ...)
        local Args = table.pack(...)
        local Real
        local function Open()
            if not Real then
                Real = table.pack(self:MakeOverlay(table.unpack(Args, 1, Args.n)))
                Real[1].Name, Real[3].Name = Name, "OnboardingBlocker"
            end
            Real[4]()
        end
        local function Close() if Real then Real[5]() end end
        local function IsOpen() return Real ~= nil and Real[6]() end
        return Open, Close, IsOpen
    end
    OpenPrompt, ClosePrompt, PromptOpen = LazyOnboarding("TutorialPrompt",
        "Welcome", Kit.Icons.info, 460, 360, PromptClosed, BuildPrompt, "A quick introduction")
    OpenLog, CloseLog, LogOpen = LazyOnboarding("UpdateLogDialog",
        "Update Log", Kit.Icons.info, 500, 480, LogClosed, BuildLog, "What's new")
    self.OnIntroFinished = function()
        if Queued or FlowActive or self.Cleaned then return end
        if (Config.Tutorial == false or Save:Get("_tutorialSeen") == true) and not NeedsLog() then return end
        Queued = true
        task.spawn(function()
            while not self.Cleaned do
                if self.UIVisible and not self.Minimized and not self:PanelOpen() and not self.OpenDropdown then break end
                task.wait(0.25)
            end
            Queued = false
            if self.Cleaned then return end
            if (Config.Tutorial == false or Save:Get("_tutorialSeen") == true) and not NeedsLog() then return end
            FlowActive = true
            Choice = nil
            if Config.Tutorial ~= false and Save:Get("_tutorialSeen") ~= true then OpenPrompt() else ShowLogOrFinish() end
        end)
    end
end

function WindowMT:StopIntro()
    self.IntroToken = (self.IntroToken or 0) + 1
    if not self.Intro then return end
    for _, v in ipairs(self.IntroParts) do Motor.CancelAll(v) end
    self.Intro.Visible = false
end

function WindowMT:BuildIntro()
    local Palette = self:Theme()
    local Intro = New("TextButton", {
        Name = "AvatarIntro", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Active = true,
        Visible = false, Size = UDim2.fromScale(1, 1), ZIndex = 70,
    }, self.Body)
    local Wipe = New("UIGradient", {
        Name = "Wipe", Rotation = 24, Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.36, 1), NumberSequenceKeypoint.new(0.42, 0.9),
            NumberSequenceKeypoint.new(0.47, 0.62), NumberSequenceKeypoint.new(0.496, 0.32), NumberSequenceKeypoint.new(0.53, 0.14),
            NumberSequenceKeypoint.new(0.6, 0), NumberSequenceKeypoint.new(1, 0),
        }),
    })
    New("Frame", {
        Name = "Cover", BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 1), ZIndex = 2,
        Children = { Corner(Theme.Radius.Window), Wipe },
    }, Intro)
    local Shade = New("Frame", {
        Name = "Shade", BackgroundColor3 = Palette.Accent, Size = UDim2.fromScale(1, 1), ZIndex = 2,
        Children = { Corner(Theme.Radius.Window), New("UIGradient", { Name = "Fade", Rotation = 66, Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.97), NumberSequenceKeypoint.new(0.45, 0.93), NumberSequenceKeypoint.new(1, 0.72),
        }) }) },
    }, Intro)
    local Logo = New("ImageLabel", {
        Name = "Logo", BackgroundTransparency = 1, Image = Kit.Logo, ScaleType = Enum.ScaleType.Fit,
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -22), ZIndex = 3,
    }, Intro)
    local Title = Kit.Plain(self, self.Title, "Title", {
        Name = "IntroTitle", Align = Enum.TextXAlignment.Center, Anchor = Vector2.new(0.5, 0),
        Size = UDim2.new(1, -40, 0, 20), ZIndex = 3, Parent = Intro,
    })
    local Hint = Kit.Text(self, "Tap to skip", "Cap", {
        Name = "IntroHint", Align = Enum.TextXAlignment.Center, Anchor = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.fromOffset(200, 18), ZIndex = 3, Parent = Intro,
    })
    local Rail = New("Frame", {
        Name = "Rail", BackgroundColor3 = Palette.Line, AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0.5, 66), ZIndex = 3, Children = { Corner(0, 1) },
    }, Intro)
    local Fill = New("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), Children = { Corner(0, 1) } }, Rail)
    Kit.Tone(Fill, Palette.Accent, Palette.AccentLight, 0)
    self.Intro, self.IntroWipe, self.IntroLogo, self.IntroTitle = Intro, Wipe, Logo, Title
    self.IntroHint, self.IntroRail, self.IntroFill, self.IntroShade = Hint, Rail, Fill, Shade
    self.IntroParts = { Wipe, Shade, Logo, Title, Hint, Rail, Fill }
    Intro.Activated:Connect(function()
        self:StopIntro()
        if self.OnIntroFinished then self.OnIntroFinished() end
    end)
end

function WindowMT:PrepareIntro(Offset: any)
    if not self.Intro then self:BuildIntro() end
    self:StopIntro()
    local Palette = self:Theme()
    self.IntroWipe.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Palette.AccentDark), ColorSequenceKeypoint.new(0.45, Palette.AccentDark),
        ColorSequenceKeypoint.new(0.488, Palette.Accent), ColorSequenceKeypoint.new(0.496, Palette.AccentLight),
        ColorSequenceKeypoint.new(0.504, Palette.Accent), ColorSequenceKeypoint.new(0.56, Theme.Mix(Palette.Body, Palette.Accent, 0.22)),
        ColorSequenceKeypoint.new(0.72, Palette.Body), ColorSequenceKeypoint.new(1, Palette.Body),
    })
    self.IntroWipe.Offset = Vector2.new(Offset, 0)
    self.IntroLogo.ImageTransparency, self.IntroLogo.Size = 1, UDim2.fromOffset(80, 80)
    self.IntroTitle.TextTransparency, self.IntroTitle.Position = 1, UDim2.new(0.5, 0, 0.5, 42)
    self.IntroHint.TextTransparency, self.IntroShade.BackgroundTransparency = 1, 1
    self.IntroRail.BackgroundTransparency, self.IntroRail.Size = 1, UDim2.fromOffset(40, 2)
    self.IntroFill.BackgroundTransparency, self.IntroFill.Size = 0, UDim2.fromScale(0, 1)
    self.Intro.Visible = true
    return self.IntroToken
end

function WindowMT:SealIntro()
    if self.Lite or not self.Body then return end
    if self.Minimized or self.Minimizing then
        self:StopIntro()
        if self.OnIntroFinished then task.defer(self.OnIntroFinished) end
        return
    end
    local Token = self:PrepareIntro(1.1)
    Motor.Tween(self.IntroWipe, { Offset = Vector2.new(-1.1, 0) }, 0.22, "Sine.InOut")
    task.delay(0.26, function()
        if Token == self.IntroToken and not self.UIVisible then self:StopIntro() end
    end)
end

function WindowMT:PlayIntro(Quick: any)
    if self.Lite or not self.Body or not self.HomeTab then return end
    if self.Minimized then
        if self.OnIntroFinished then task.defer(self.OnIntroFinished) end
        return
    end
    local Token = self:PrepareIntro(-1.1)
    local function Stopped() return Token ~= self.IntroToken or self.Cleaned or not self.UIVisible or self.Lite end
    task.spawn(function()
        if not Quick then
            Motor.Tween(self.IntroShade, { BackgroundTransparency = 0 }, 0.6, "Sine.InOut")
            Motor.Tween(self.IntroLogo, { ImageTransparency = 0 }, 0.45, "Sine.InOut")
            Motor.Tween(self.IntroLogo, { Size = UDim2.fromOffset(92, 92) }, 0.7, "Quint.Out")
            task.wait(0.14)
            if Stopped() then return end
            Motor.Tween(self.IntroTitle, { TextTransparency = 0, Position = UDim2.new(0.5, 0, 0.5, 36) }, 0.5, "Quint.Out")
            Motor.Tween(self.IntroRail, { BackgroundTransparency = 0.6, Size = UDim2.fromOffset(96, 2) }, 0.5, "Quint.Out")
            Motor.Tween(self.IntroFill, { Size = UDim2.fromScale(1, 1) }, 0.9, "Quint.InOut")
            Motor.Tween(self.IntroHint, { TextTransparency = 0.55 }, 0.5, "Sine.Out")
            task.wait(0.95)
            if Stopped() then return end
            Motor.Tween(self.IntroLogo, { ImageTransparency = 1, Size = UDim2.fromOffset(98, 98) }, 0.22, "Sine.In")
            Motor.Tween(self.IntroTitle, { TextTransparency = 1 }, 0.18, "Sine.In")
            Motor.Tween(self.IntroHint, { TextTransparency = 1 }, 0.18, "Sine.In")
            Motor.Tween(self.IntroShade, { BackgroundTransparency = 1 }, 0.4, "Sine.InOut")
            for _, v in ipairs({ self.IntroRail, self.IntroFill }) do Motor.Tween(v, { BackgroundTransparency = 1 }, 0.18, "Sine.In") end
            task.wait(0.16)
            if Stopped() then return end
        end
        local Duration = Quick and 0.42 or 0.75
        Motor.Tween(self.IntroWipe, { Offset = Vector2.new(1.1, 0) }, Duration, "Sine.InOut")
        task.wait(Duration)
        if Token == self.IntroToken then
            self:StopIntro()
            if self.OnIntroFinished then self.OnIntroFinished() end
        end
    end)
end

function WindowMT:Reveal(FromHidden: any)
    Motor.Finish(self.Body)
    Motor.CancelAll(self.Curtain)
    self.Curtain.Visible = false
    self.Body.BackgroundTransparency = self.Save:Get("_opt_UITransparency", 0)
    local Position = self.Body.Position
    self.Body.Visible = true
    if self.Lite or self.Minimized or self.Minimizing then
        Motor.CancelAll(self.Body)
        self.Body.Position = Position
        if self.OnIntroFinished then task.defer(self.OnIntroFinished) end
    else
        self:PlayIntro(FromHidden)
        self.Body.Position = UDim2.new(Position.X.Scale, Position.X.Offset, Position.Y.Scale, Position.Y.Offset + 12)
        Motor.Tween(self.Body, { Position = Position }, 0.35, "Quint.Out")
    end
    if self.OnReveal then self:OnReveal(FromHidden) end
end

function WindowMT:PresentUI()
    self.ToggleClose.Visible = true
    self.ToggleLogo.Visible = true
    self.UIVisible = true
    self.Body.Visible = true
    self:ClampBody()
    self:Reveal(false)
    self:ScheduleRefreshAllLayouts()
end

function Tabs:ResolveIcon(Icon: any)
    if type(Icon) == "number" then return "rbxassetid://" .. tostring(Icon) end
    if type(Icon) ~= "string" or Icon == "" then return "" end
    return IconMapping[Icon] or Kit.Icons[Icon] or (Icon:find("rbx", 1, true) and Icon) or ""
end

local function NewPage(Owner: any, Name: string?)
    return New("ScrollingFrame", {
        Name = Name or "TabPage", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), ZIndex = 2,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollBarThickness = 0,
        ScrollBarImageTransparency = 1, ScrollingDirection = Enum.ScrollingDirection.X,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, Visible = false,
        Children = {
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder,
                HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 18),
            }),
        },
    }, Owner.Container)
end

local function FitTab(Tab: any, Content: any, Label: TextLabel, HasIcon: any)
    local Natural = math.ceil(Window:MeasureText(Label.Text, Label.TextSize, Label.Font))
    local Width = TabPad * 2 + (HasIcon and TabIcon + TabGap or 0) + Natural
    Label.Size = UDim2.new(0, Natural, 1, 0)
    Content.Size = UDim2.fromOffset(Width, TabHeight)
    Tab.Size = UDim2.fromOffset(Width, TabHeight)
end

function WindowMT:AddTab(Title: any, Icon: any, Condition: any)
    if type(Title) == "table" then
        local Config = Title
        Title = Config.Name or Config.Title or Config[1] or "Tab"
        Icon = Config.Icon or Config[2] or Icon
        Condition = Config.Condition or Condition
    end
    if not Shared:CheckCondition(Condition) then return Dummy end
    local Palette = self:Theme()
    local IconId = Tabs:ResolveIcon(Icon)
    local Tab = New("TextButton", {
        Name = "Tab", BackgroundColor3 = Palette.Card, BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
        Size = UDim2.fromOffset(TabPad * 2, TabHeight), AutomaticSize = Enum.AutomaticSize.None, LayoutOrder = #self.Tabs + 1, ZIndex = 4,
        Children = { Corner(Theme.Radius.Tile) },
    })
    local Content = New("Frame", {
        Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromOffset(TabPad * 2, TabHeight),
        AutomaticSize = Enum.AutomaticSize.None, ZIndex = 5,
        Children = {
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, TabGap),
            }),
            New("UIPadding", { PaddingLeft = UDim.new(0, TabPad), PaddingRight = UDim.new(0, TabPad) }),
        },
    }, Tab)
    local Rail = New("Frame", {
        Name = "Rail", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2,
    }, Tab)
    local IconLabel
    if IconId ~= "" then
        IconLabel = Kit.Icon(Content, IconId, TabIcon, White, { Name = "TabIcon", LayoutOrder = 1, ZIndex = 5, AutomaticSize = Enum.AutomaticSize.None })
    end
    local TabLabel = Tlabel(Title, {
        Name = "TabTitle", Font = Enum.Font.GothamBold, TextSize = 15, Color = Palette.SubText,
        Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.None, LayoutOrder = 2, ZIndex = 5, Parent = Content,
    })
    local function Refit() FitTab(Tab, Content, TabLabel, IconLabel ~= nil) end
    Refit()
    for _, v in ipairs({ "Text", "Font", "TextSize" }) do
        TabLabel:GetPropertyChangedSignal(v):Connect(Refit)
    end
    Tab.Parent = self.TabScroll
    local Page = NewPage(self)
    local TabObj = setmetatable({}, TabMT)
    TabObj.Window = self
    TabObj.Title = Title
    TabObj.Button = Tab
    TabObj.Rail = Rail
    TabObj.Shown = "idle"
    TabObj.ScrollFrame = Page
    TabObj.Icon = IconLabel
    TabObj.IconId = IconId
    TabObj.Label = TabLabel
    TabObj.Sections = {}
    table.insert(self.Tabs, TabObj)
    self.PageOwner[Page] = TabObj
    local function PaintTabHover(Hovered: any)
        if TabObj.Shown == "active" then return end
        local CurrentTheme = self:Theme()
        Motor.Tween(Tab, {
            BackgroundColor3 = Hovered and CurrentTheme.AccentSoft or CurrentTheme.Card,
            BackgroundTransparency = Hovered and 0.82 or 1,
        }, 0.14, "Quad.Out")
    end
    Tab.MouseEnter:Connect(function() PaintTabHover(true) end)
    Tab.MouseLeave:Connect(function() PaintTabHover(false) end)
    if self.FirstTab then
        self.FirstTab = false
        self:ActivateScroll(Page, Tab, nil, true)
    end
    Tab.Activated:Connect(function()
        self:OpenPage(TabObj:DefaultPage(), Tab)
    end)
    if self.LayoutHeader then task.defer(function() self:LayoutHeader() end) end
    return TabObj
end

function WindowMT:BumpAction()
    self.Stats.actions += 1
end

function WindowMT:TrackActive(Info: any)
    table.insert(self.ActiveFns, Info)
    self:ActiveChanged()
    return Info
end

function WindowMT:ActiveChanged()
    if self.OnActiveChanged then self:OnActiveChanged() end
end

local function PluralFunctions(Count: number): string
    return Count .. (Count == 1 and " function" or " functions")
end

function WindowMT:IsBulkOffEligible(Info: any): boolean
    return Info.BulkOff ~= false
end

function WindowMT:TurnAllOff()
    local Running = {}
    for _, v in ipairs(self.ActiveFns) do
        local Passed, Enabled = pcall(v.Get)
        if Passed and Enabled and self:IsBulkOffEligible(v) then Running[#Running + 1] = v end
    end
    if #Running == 0 then return 0 end
    for _, v in ipairs(Running) do pcall(v.Set, false) end
    self.TurnedOff = Running
    self.Library:Notify({
        Title = "Active Functions", Description = "Turned off " .. PluralFunctions(#Running) .. ".", Icon = "power",
        Buttons = { { Text = "Undo", Callback = function() self:RestoreActive() end } },
    }, { Time = 8 })
    self:ActiveChanged()
    return #Running
end

function WindowMT:RestoreActive()
    local List = self.TurnedOff
    self.TurnedOff = nil
    local Restored = 0
    for _, v in ipairs(List or {}) do
        local Passed, Enabled = pcall(v.Get)
        if Passed and not Enabled then
            pcall(v.Set, true)
            Restored +=  1
        end
    end
    if Restored > 0 then
        self.Library:Notify({ Title = "Active Functions", Description = "Switched " .. PluralFunctions(Restored) .. " back on.", Icon = "power" }, { Time = 2 })
    end
    self:ActiveChanged()
    return Restored
end

function WindowMT:Track(Connection: any)
    if Connection then table.insert(self.Connections, Connection) end
    return Connection
end

function WindowMT:Bind(Signal: any, Callback: (...any) -> ...any)
    return self:Track(Signal:Connect(Callback))
end

function WindowMT:Cleanup()
    if self.Cleaned then return end
    self.Cleaned = true
    self.Destroyed = true
    self:StopIntro()
    if self.Curtain then Motor.CancelAll(self.Curtain) end
    for _, v in ipairs(self.CleanupHooks) do pcall(v) end
    self.CleanupHooks = {}
    for _, v in ipairs(self.Connections) do
        pcall(v.Disconnect, v)
    end
    self.Connections = {}
    self.Save:Flush()
    local Windows = self.Library.Windows
    for i = #Windows, 1, -1 do
        if Windows[i] == self then table.remove(Windows, i) end
    end
    self:StopPerf()
    if self.Save and self.Save.Flush then pcall(self.Save.Flush, self.Save) end
    if self.Lite then
        local AnyLite = false
        for _, v in ipairs(Windows) do
            if v.Lite then AnyLite = true end
        end
        Motor.Lite = AnyLite
    end
end

function WindowMT:DestroyWithSticker()
    if self.DestroyingWithSticker or not self.Body or not self.Body.Parent then return end
    self.DestroyingWithSticker = true
    local Sticker = New("Frame", {
        Name = "DestroyCrySticker", BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -12, 0, -14),
        Size = UDim2.fromOffset(44, 44), Rotation = 14, ZIndex = 95, Active = false,
        Children = { Corner(13), Stroke(self:Theme().Accent, 0.2, 1.5) },
    }, self.Body)
    local StickerScale = New("UIScale", { Scale = 0.35 }, Sticker)
    local CryFace = New("TextLabel", {
        Name = "CryingFace", BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1), Text = "😭", Font = Enum.Font.GothamBold,
        TextSize = 28, TextTransparency = 1, TextColor3 = Color3.fromRGB(35, 30, 45),
        TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
        ZIndex = 96, Active = false,
    }, Sticker)
    Motor.Tween(Sticker, {
        Position = UDim2.new(1, -12, 0, 12), Rotation = -7, BackgroundTransparency = 0,
    }, 0.22, "Back.Out")
    Motor.Tween(StickerScale, { Scale = 1 }, 0.22, "Back.Out")
    Motor.Tween(CryFace, { TextTransparency = 0 }, 0.12, "Sine.Out")
    task.delay(0.58, function()
        if self.ScreenGui and self.ScreenGui.Parent then self:Destroy() end
    end)
end

function WindowMT:Destroy()
    if self.ScreenGui and self.ScreenGui.Parent then
        self.ScreenGui:Destroy()
    end
    self:Cleanup()
end

function TabMT:LayoutColumns()
    local Owner = self.Window
    local Visible = {}
    for _,v in ipairs(self.Sections) do
        if v.Scroll.Visible then table.insert(Visible, v) end
    end
    local Gap = 18
    local Inset = 12
    local Available = math.max(Owner.ContentW - Inset * 2, 1)
    local Fit = math.max(1, math.floor((Available + Gap) / (270 + Gap)))
    local Columns = math.min(math.max(#Visible, 1), math.min(2, Fit))
    local Width = math.min(math.floor((Available - Gap * (Columns - 1)) / Columns), self.MaxColumn or 440)
    for _,v in ipairs(Visible) do
        v.Scroll.Size = UDim2.new(0, Width, 1, 0)
    end
end

function TabMT:LayoutAll()
    self:LayoutColumns()
end

function TabMT:DefaultPage()
    return self.ScrollFrame
end

function TabMT:AddSection(Condition: any)
    if not Shared:CheckCondition(Condition) then return Dummy end
    self.SectionCalls = (self.SectionCalls or 0) + 1
    if #self.Sections >= 2 then return self.Sections[(self.SectionCalls - 1) % 2 + 1] end
    local Owner = self.Window
    local Palette = Owner:Theme()
    local SectionScroll = New("ScrollingFrame", {
        Name = "SectionScroll", BackgroundTransparency = 1, BorderSizePixel = 0, Active = true,
        Size = UDim2.new(0, 280, 1, 0), LayoutOrder = #self.Sections + 1, ScrollBarThickness = 0,
        ScrollBarImageColor3 = Palette.Line, ScrollBarImageTransparency = 1,
        ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(), ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
    }, self.ScrollFrame)
    local SectionLayout = New("UIListLayout", {
        HorizontalAlignment = Enum.HorizontalAlignment.Left, SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 18),
    }, SectionScroll)
    New("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 28) }, SectionScroll)
    local SectionObj = setmetatable({}, SectionMT)
    SectionObj.Tab = self
    SectionObj.Window = Owner
    SectionObj.Scroll = SectionScroll
    SectionObj.Layout = SectionLayout
    SectionObj.MenuCount = 0
    table.insert(self.Sections, SectionObj)
    self:LayoutColumns()
    return SectionObj
end

function SectionMT:AddMenu(Title: any, Condition: any)
    local Icon, Description
    if type(Title) == "table" then
        local Config = Title
        Title = Config.Title or Config.Name or Config.Text or "Section"
        Icon = Config.Icon
        Description = Config.Description or Config.Desc
        if Config.Condition ~= nil then Condition = Config.Condition end
    end
    if not Shared:CheckCondition(Condition) then return Dummy end
    local Owner = self.Window
    local Palette = Owner:Theme()
    self.MenuCount += 1
    local SectionStroke = Stroke(Palette.Line, 0.6, 1)
    New("UIGradient", { Name = "Fade", Rotation = 90, Transparency = NumberSequence.new(0, 1) }, SectionStroke)
    local Section = New("Frame", {
        Name = "Section", BackgroundColor3 = Palette.Well, BackgroundTransparency = 0.38,
        BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = self.MenuCount, ClipsDescendants = false,
        Children = {
            Corner(14), SectionStroke,
            New("UIListLayout", {
                HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 8),
            }),
            Helpers.Padding(10, 10, 12, 10),
        },
    }, self.Scroll)
    local HasDescription = type(Description) == "string" and Description ~= ""
    local HeaderHeight = HasDescription and 54 or 38
    local HeaderRow = New("Frame", {
        Name = "SectionHeader", BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, HeaderHeight), LayoutOrder = -1, ZIndex = 3,
    }, Section)
    local IconKey = type(Icon) == "string" and string.lower(Icon) or nil
    local IconId = (IconKey and RemoteIconMapping[IconKey]) or Tabs:ResolveIcon(Icon) or Kit.Icons.sliders
    if IconId == "" then IconId = Kit.Icons.sliders end
    local IconTile, IconImage = Kit.IconTile(Owner, HeaderRow, IconId, 28, {
        Anchor = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
        Fill = Palette.AccentSoft, Color = Palette.AccentLight, Radius = 9, Ratio = 0.56,
    })
    local IconGradient = New("UIGradient", {
        Color = ColorSequence.new(Palette.AccentSoft, Palette.Accent), Rotation = 45,
    }, IconTile)
    if IconKey and not RemoteIconMapping[IconKey] and not Icon:find("^rbxasset") and not Icon:match("^%d+$") then
        PendingSectionIcons[#PendingSectionIcons + 1] = { Name = IconKey, Image = IconImage }
        Shared:LoadRemoteIcons()
    end
    local SectionTitle = Tlabel(Title or "Section", {
        Name = "SectionTitle", Font = Enum.Font.GothamBold, TextSize = 15, Color = Palette.Text,
        Position = UDim2.new(0, 38, 0, HasDescription and 4 or 0),
        Size = UDim2.new(1, -42, 0, HasDescription and 21 or HeaderHeight - 2),
        VAlign = HasDescription and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
        Truncate = true, ZIndex = 4, Parent = HeaderRow,
    })
    local DescriptionLabel
    if HasDescription then
        DescriptionLabel = Tlabel(Description, {
            Name = "SectionDescription", Font = Enum.Font.Gotham, TextSize = 11, Color = Palette.SubText,
            Position = UDim2.new(0, 38, 0, 25), Size = UDim2.new(1, -42, 0, 18),
            Truncate = true, ZIndex = 4, Parent = HeaderRow,
        })
    end
    local Underline = New("Frame", {
        Name = "AccentUnderline", BackgroundColor3 = Palette.AccentLight, BackgroundTransparency = 0.48,
        BorderSizePixel = 0, Position = UDim2.new(0, 38, 1, -1), Size = UDim2.new(1, -42, 0, 1), ZIndex = 4,
        Children = { New("UIGradient", { Name = "Fade", Transparency = NumberSequence.new(0, 1) }) },
    }, HeaderRow)
    table.insert(Owner.ThemeHooks, function()
        if not Section.Parent then return end
        local Current = Owner:Theme()
        Section.BackgroundColor3 = Current.Well
        SectionStroke.Color = Current.Line
        IconTile.BackgroundColor3 = Current.AccentSoft
        IconGradient.Color = ColorSequence.new(Current.AccentSoft, Current.Accent)
        IconImage.ImageColor3 = Current.AccentLight
        SectionTitle.TextColor3 = Current.Text
        if DescriptionLabel then DescriptionLabel.TextColor3 = Current.SubText end
        Underline.BackgroundColor3 = Current.AccentLight
    end)
    local MenuObj = setmetatable({}, MenuMT)
    MenuObj.Section = self
    MenuObj.Window = Owner
    MenuObj.Title = Title
    MenuObj.Frame = Section
    MenuObj.InnerSection = Section
    return MenuObj
end

function SectionMT:addSubTab(Name: any, Condition: any)
    if type(Name) == "table" then Name = Name.Name or Name.Title or "SubTab" end
    local Section = self:AddMenu(Name or "Main", Condition)
    return Section
end

function Tabs:ResolveSave(self, Savekey: string?)
    if not Savekey then return nil end
    self.Window.Save:RegisterKey(Savekey)
    return self.Window.Save:Get(Savekey, nil)
end

function Tabs:RegisterControl(self, Savekey: string?, Control: any)
    if Savekey then self.Window.Save:RegisterControl(Savekey, Control) end
end

function MenuMT:CreateSubMenu(Title: any, State: any)
    local IsFirst = #State.Pages == 0
    local Page = New("Frame", {
        Name = "MenuSubPage", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = #State.Pages + 1, Visible = IsFirst,
        Children = { Helpers.ListLayout(8, false, Enum.HorizontalAlignment.Left) },
    }, self.Frame)
    local PageScale = New("UIScale", { Scale = 1 }, Page)
    local Button = New("TextButton", {
        Name = "MenuSubTab", BackgroundColor3 = self.Window:Theme().Card, BackgroundTransparency = 1,
        BorderSizePixel = 0, AutoButtonColor = false, Text = Title, TextColor3 = self.Window:Theme().SubText,
        Font = Enum.Font.GothamBold, TextSize = 12, Size = UDim2.fromOffset(120, 28),
        AutomaticSize = Enum.AutomaticSize.None, TextTruncate = Enum.TextTruncate.AtEnd,
        LayoutOrder = #State.Pages + 1, ZIndex = 6,
        Children = { Corner(5), Helpers.Padding(8, 0, 8, 0) },
    }, State.Scroll)
    local Entry = { Page = Page, Button = Button, Title = Title, Scale = PageScale }
    table.insert(State.Pages, Entry)
    State.LayoutTabs()
    Button.Activated:Connect(function() State.Select(Entry, true) end)
    Button.MouseEnter:Connect(function()
        if State.Active ~= Entry then Motor.Tween(Button, { BackgroundTransparency = 0.72 }, 0.14, "Quad.Out") end
    end)
    Button.MouseLeave:Connect(function()
        if State.Active ~= Entry then Motor.Tween(Button, { BackgroundTransparency = 1 }, 0.14, "Quad.Out") end
    end)
    if IsFirst then
        for _, v in ipairs(self.Frame:GetChildren()) do
            if v:IsA("GuiObject") and v ~= State.Bar and v ~= Page and v.Name ~= "SectionHeader" then
                v.Parent = Page
            end
        end
        State.Select(Entry, false)
        self.InnerSection = Page
        self.SubMenuSelect = function() State.Select(State.Pages[1], false) end
        for _, v in ipairs(self.Window.SearchRegistry) do
            if v.sectionFrame == self.Frame then v.SubMenuSelect = self.SubMenuSelect end
        end
    end
    local SubMenu = setmetatable({}, MenuMT)
    SubMenu.Section = self.Section
    SubMenu.Window = self.Window
    SubMenu.Title = self.Title .. " / " .. Title
    SubMenu.Frame = self.Frame
    SubMenu.InnerSection = Page
    SubMenu.SubMenuSelect = function() State.Select(Entry, false) end
    return SubMenu
end

function MenuMT:addSubMenu(Title: any, Condition: any)
    if type(Title) == "table" then
        local Config = Title
        Title = Config.Name or Config.Title or Config.Text or "SubMenu"
        Condition = Config.Condition or Condition
    end
    if not Shared:CheckCondition(Condition) then return Dummy end
    local State = self.SubMenuState
    if not State then
        State = { Pages = {} }
        self.SubMenuState = State
        local Owner = self.Window
        local Theme = Owner:Theme()
        State.BarStroke = Stroke(Theme.Line, 0.58, 1)
        State.Bar = New("Frame", {
            Name = "MenuSubMenuBar", BackgroundColor3 = Theme.Well, BackgroundTransparency = 0.28,
            BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 0, ZIndex = 4,
            Children = { Corner(6), State.BarStroke },
        }, self.Frame)
        State.Scroll = New("ScrollingFrame", {
            Name = "MenuSubMenuScroll", BackgroundTransparency = 1, BorderSizePixel = 0, Active = true,
            Size = UDim2.new(1, 0, 1, 0), ScrollBarThickness = 0, ScrollBarImageTransparency = 1,
            ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X,
            CanvasSize = UDim2.new(), ClipsDescendants = true, ZIndex = 5,
            Children = {
                New("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
                    HorizontalAlignment = Enum.HorizontalAlignment.Left, SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, 5),
                }),
                Helpers.Padding(3, 3, 3, 3),
            },
        }, State.Bar)
        State.LayoutTabs = function()
            local Count = #State.Pages
            if Count == 0 then return end
            local Scale = math.max(Owner.UIScale.Scale, 0.01)
            local Available = State.Scroll.AbsoluteSize.X / Scale - 8 - 5 * (Count - 1)
            local Width = math.clamp(Available / Count, 104, 196)
            for _, v in ipairs(State.Pages) do v.Button.Size = UDim2.fromOffset(Width, 28) end
        end
        State.Reveal = function(Entry, Animate: boolean?)
            local Scroll = State.Scroll
            local Scale = math.max(Owner.UIScale.Scale, 0.01)
            local Left = (Entry.Button.AbsolutePosition.X - Scroll.AbsolutePosition.X) / Scale
            local Width = Entry.Button.AbsoluteSize.X / Scale
            local View = Scroll.AbsoluteSize.X / Scale
            local Current = Scroll.CanvasPosition.X
            local Target = Current
            if Left < 0 then Target = math.max(0, Current + Left)
            elseif Left + Width > View then Target = math.max(0, Current + Left + Width - View) end
            if math.abs(Target - Current) > 0.5 then
                Motor.CancelAll(Scroll)
                if Animate then
                    Motor.Tween(Scroll, { CanvasPosition = Vector2.new(Target, 0) }, 0.2, "Quad.Out")
                else
                    Scroll.CanvasPosition = Vector2.new(Target, 0)
                end
            end
        end
        State.Select = function(Active, Animate: boolean?)
            if not Active then return end
            local Previous = State.Active
            State.Active = Active
            local CurrentTheme = Owner:Theme()
            for _, v in ipairs(State.Pages) do
                local IsActive = v == Active
                v.Page.Visible = IsActive
                Motor.CancelAll(v.Scale)
                if IsActive and Animate and Previous ~= Active then
                    v.Scale.Scale = 0.975
                    Motor.Tween(v.Scale, { Scale = 1 }, Owner.Lite and 0.16 or 0.24, "Quint.Out")
                else
                    v.Scale.Scale = 1
                end
                local BackgroundTransparency = IsActive and 0.08 or 1
                local BackgroundColor = IsActive and CurrentTheme.AccentSoft or CurrentTheme.Card
                local TextColor = IsActive and CurrentTheme.Text or CurrentTheme.SubText
                if Animate then
                    Motor.Tween(v.Button, {
                        BackgroundColor3 = BackgroundColor, BackgroundTransparency = BackgroundTransparency,
                        TextColor3 = TextColor,
                    }, 0.18, "Quad.Out")
                else
                    Motor.Set(v.Button, {
                        BackgroundColor3 = BackgroundColor, BackgroundTransparency = BackgroundTransparency,
                        TextColor3 = TextColor,
                    })
                end
            end
            State.Reveal(Active, Animate)
        end
        State.Bar:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            State.LayoutTabs()
            if State.Active then State.Reveal(State.Active, false) end
        end)
        table.insert(Owner.ThemeHooks, function()
            if not self.Frame.Parent then return end
            local CurrentTheme = Owner:Theme()
            State.Select(State.Active, false)
            State.Bar.BackgroundColor3 = CurrentTheme.Well
            State.BarStroke.Color = CurrentTheme.Line
        end)
    end
    local SubMenu = self:CreateSubMenu(Title, State)
    return SubMenu
end

return Tabs
