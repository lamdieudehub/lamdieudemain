local Library = ...
local Motor = Library.Motor
local Theme = Library.Theme
local Helpers = Library.Helpers
local Kit = Library.Kit
local Media = Library.Media
local Shared = Library.Shared
local Translate = Library.Translate
local Header = Library.Header
local Corner, New = Shared.Corner, Shared.New
local RegisterTranslatable, Tlabel, TranslatedText, TranslationData = Translate.RegisterTranslatable, Translate.Tlabel, Translate.TranslatedText, Translate.TranslationData
local WindowMT = Library.Window.WindowMT

local FontPresets = {
    { Name = "Default" },
    { Name = "Gotham", Regular = "Gotham", Bold = "GothamBold" },
    { Name = "Source Sans", Regular = "SourceSans", Bold = "SourceSansBold" },
    { Name = "Arial", Regular = "Arial", Bold = "ArialBold" },
    { Name = "Roboto", Regular = "Roboto", Bold = "Roboto" },
    { Name = "Ubuntu", Regular = "Ubuntu", Bold = "Ubuntu" },
    { Name = "Nunito", Regular = "Nunito", Bold = "Nunito" },
    { Name = "Titillium", Regular = "TitilliumWeb", Bold = "TitilliumWeb" },
    { Name = "Oswald", Regular = "Oswald", Bold = "Oswald" },
    { Name = "Jura", Regular = "Jura", Bold = "Jura" },
    { Name = "Merriweather", Regular = "Merriweather", Bold = "Merriweather" },
    { Name = "Code", Regular = "Code", Bold = "Code" },
    { Name = "Roboto Mono", Regular = "RobotoMono", Bold = "RobotoMono" },
}

local FontWeight = {
    Gotham = "Regular", GothamMedium = "Regular", SourceSans = "Regular", SourceSansLight = "Regular",
    Arial = "Regular", GothamBold = "Bold", GothamBlack = "Bold", SourceSansBold = "Bold",
    SourceSansSemibold = "Bold", ArialBold = "Bold",
}

local FontOriginal = setmetatable({}, { __mode = "k" })
local FontHooked = setmetatable({}, { __mode = "k" })
local FontByName = {}

for _, v in ipairs(FontPresets) do FontByName[v.Name] = v end

local function LookupFont(Name: string)
    return Shared:LookupEnum(Enum.Font, Name)
end

local function IsTextObject(Object: Instance)
    return Object:IsA("TextLabel") or Object:IsA("TextButton") or Object:IsA("TextBox")
end

local function StyleFont(Object: Instance, Preset: any)
    if not IsTextObject(Object) or Helpers.KeepFont[Object] then return end
    local Original = FontOriginal[Object]
    if not Original then
        Original = Object.Font
        FontOriginal[Object] = Original
    end
    local Target = Original
    local Weight = FontWeight[Original.Name]
    if Preset and Preset.Regular and Weight then
        Target = LookupFont(Weight == "Bold" and Preset.Bold or Preset.Regular) or Original
    end
    if Object.Font ~= Target then Object.Font = Target end
end

local function HookFonts(Root: Instance?, GetPreset: (...any) -> ...any)
    if not Root or FontHooked[Root] then return end
    FontHooked[Root] = true
    Root.DescendantAdded:Connect(function(Object: Instance)
        local Preset = GetPreset()
        if not (Preset and Preset.Regular) or not IsTextObject(Object) then return end
        task.defer(function()
            if Object.Parent then StyleFont(Object, GetPreset()) end
        end)
    end)
end

local function MiniSlider(Window: any, Parent: Instance, LabelText: string, MinV: number, MaxV: number, Step: any, Value: any, Fmt: any, OnChange: (...any) -> ...any, Order: number)
    local Interface
    local function Show(Amount: any)
        Interface.Show((Amount - MinV) / (MaxV - MinV), false)
        Interface.SetValueText(Fmt(Amount), true)
    end
    Interface = Kit.Slider(Window, Parent, {
        Name = "MiniSlider", Title = LabelText, Text = Fmt(Value), Order = Order, Editable = false,
        Ratio = (Value - MinV) / (MaxV - MinV),
        OnInput = function(Ratio: number, Final)
            local Amount = math.floor((MinV + (MaxV - MinV) * Ratio) / Step + 0.5) * Step
            Amount = math.floor(math.clamp(Amount, MinV, MaxV) * 1000 + 0.5) / 1000
            Show(Amount)
            OnChange(Amount, Final)
        end,
    })
    return { Frame = Interface.Frame, Set = Show }
end

function WindowMT:MakePicker(Scroll: ScrollingFrame, TitleText: string, GetOptions: (...any) -> ...any, GetCurrent: (...any) -> ...any, OnPick: (...any) -> ...any, MaxHeight: number?, Order: number?)
    MaxHeight = MaxHeight or 180
    local Palette = self:Theme()
    local Wrap = New("Frame", {
        Name = "Picker", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = Order or 0, Children = { Helpers.ListLayout(6) },
    }, Scroll)
    local Head = Kit.Card(self, Wrap, { Button = true, Name = "PickerHead", Height = 52, Order = 1 })
    Tlabel(TitleText, {
        Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0.42, 0, 1, 0), Font = Enum.Font.GothamBold,
        TextSize = 14, Color = Palette.Text, Truncate = true, Parent = Head,
    })
    local ValueLabel = Helpers.Label("", {
        Anchor = Vector2.new(1, 0.5), Position = UDim2.new(1, -44, 0.5, 0), Size = UDim2.new(0.58, -56, 0, 18),
        Font = Enum.Font.GothamBold, TextSize = 13, Color = Palette.AccentLight,
        Align = Enum.TextXAlignment.Right, Truncate = true, Parent = Head,
    })
    local Arrow = Kit.Icon(Head, Kit.Icons.right, 16, Palette.SubText, {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -24, 0.5, 0),
    })
    local List = New("ScrollingFrame", {
        Name = "Options", BackgroundColor3 = Palette.Card, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 0), CanvasSize = UDim2.new(), ScrollBarThickness = 3,
        ScrollBarImageColor3 = Palette.Line, AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false, LayoutOrder = 2,
        Children = { Corner(Theme.Radius.Card), Helpers.Padding(8, 8, 8, 8), Helpers.ListLayout(4) },
    }, Wrap)
    local IsOpen = false
    local Picker = { Frame = Wrap }
    local function SetOpen(State: any)
        IsOpen = State
        List.Visible = State
        Motor.Tween(Arrow, { Rotation = State and 90 or 0 }, 0.2, "Quint.Out")
    end
    function Picker.Refresh()
        local Options = GetOptions()
        local Current, Fallback = GetCurrent()
        local Colors = self:Theme()
        local Shown, TranslateItem = Fallback or "-", false
        for _, v in ipairs(List:GetChildren()) do
            if v:IsA("TextButton") then v:Destroy() end
        end
        for k, v in ipairs(Options) do
            local Active = v.Value == Current
            if Active then Shown, TranslateItem = v.Label, v.Translate == true end
            if IsOpen then
                local Row = New("TextButton", {
                    BackgroundColor3 = Active and Colors.Accent or Colors.Tile, BackgroundTransparency = Active and 0.78 or 1,
                    BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 34), Text = v.Label,
                    Font = Active and Enum.Font.GothamBold or Enum.Font.GothamMedium, TextSize = 13,
                    TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
                    TextColor3 = Active and Colors.AccentLight or Colors.SubText, LayoutOrder = k,
                    Children = { Corner(Theme.Radius.Chip), Helpers.Padding(0, 0, 0, 14) },
                }, List)
                if v.Translate then RegisterTranslatable(Row, v.Label) end
                Row.Activated:Connect(function()
                    SetOpen(false)
                    OnPick(v.Value, v.Label)
                    Picker.Refresh()
                end)
            end
        end
        List.Size = UDim2.new(1, 0, 0, IsOpen and math.min(MaxHeight, #Options * 38 + 16) or 0)
        if TranslateItem then
            TranslatedText(ValueLabel, Shown)
        else
            RegisterTranslatable(ValueLabel, nil)
            ValueLabel.Text = Shown
        end
    end
    function Picker.Close() SetOpen(false) end
    Head.Activated:Connect(function()
        SetOpen(not IsOpen)
        Picker.Refresh()
    end)
    Picker.Refresh()
    return Picker
end

function WindowMT:InitOptions()
    local AutoSaveState = self.Save:Get("_opt_AutoSave", true)
    self.Save.IsAutoSave = function() return AutoSaveState end
    self.GetAutoSave = function() return AutoSaveState end
    self.SetAutoSave = function(Value)
        AutoSaveState = Value == true
        self.Save:Save("_opt_AutoSave", AutoSaveState)
        if self.AutoSaveSwitch then self.AutoSaveSwitch.Set(AutoSaveState) end
    end
    self:SetBackgroundOpacity(self.Save:Get("_opt_BackgroundOpacity", self.DefaultBackgroundOpacity or 0.5), true)
    self:SetBackground(self.Save:Get("_opt_Background", self.DefaultBackground or ""), true)
    self:SetFontPreset(self.Save:Get("_opt_Font", self.DefaultFont or "Default"), true)
    local Lang = self.Save:Get("_opt_Language", self.DefaultLanguage or "en")
    if Lang ~= "en" then self:SetLanguage(Lang, true) end
    self:SetLite(self.Save:Get("_opt_Lite", false), true)
end

function WindowMT:BuildSwitchSettings(Scroll: ScrollingFrame)
    local Count = 0
    local function NextOrder()
        Count +=  1
        return Count
    end
    local function SwitchRow(Title: any, Description: any, GetState: ((...any) -> ...any)?, SetState: (...any) -> ...any)
        local Toggle = Kit.ToggleRow(self, Scroll, {
            Name = "MiniToggle", Title = Title, Description = Description, State = GetState(), Order = NextOrder(), Height = 60,
        })
        Toggle.Frame.Activated:Connect(function()
            local State = not GetState()
            SetState(State)
            Toggle.Switch.Set(State)
        end)
        return Toggle.Frame, Toggle.Switch
    end
    Kit.SectionTitle(self, Scroll, "General", NextOrder())
    local _, AutoSaveSwitch = SwitchRow("Auto Save changes", "Store your settings as you change them",
        function() return self.GetAutoSave() end,
        function(Value) self.SetAutoSave(Value) end)
    self.AutoSaveSwitch = AutoSaveSwitch
    local _, LiteSwitch = SwitchRow("Performance mode", "No animations; hide extra artwork",
        function() return self.Lite == true end,
        function(Value) self:SetLite(Value) end)
    self.LiteSwitch = LiteSwitch
    local KbRow = Kit.Card(self, Scroll, { Button = true, Name = "UIKeybind", Height = 60, Order = NextOrder() })
    Kit.CardText(self, KbRow, "UI Keybind", "Press a key to show or hide the window", { Right = 136 })
    local KbChip = Kit.ChipBox(self, KbRow, {
        Anchor = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(108, 30),
    })
    self.KeybindValueLabel = Helpers.Label(self.UIKeybindCode.Name, {
        Size = UDim2.new(1, -12, 1, 0), Position = UDim2.fromOffset(6, 0), Font = Enum.Font.GothamBold, TextSize = 13,
        Color = self:Theme().AccentLight, Align = Enum.TextXAlignment.Center, Truncate = true, ZIndex = 4, Parent = KbChip,
    })
    KbRow.Activated:Connect(function()
        self.UIKeybindListening = true
        self.KeybindValueLabel.Text = "..."
    end)
    local ScaleSlider
    self.ScaleSliderSet = function(Value) if ScaleSlider then ScaleSlider.Set(Value) end end
    ScaleSlider = MiniSlider(self, Scroll, "UI Scale", self.UIScaleMin, self.UIScaleMax, 0.05,
        math.clamp(tonumber(self.Save:Get("_opt_UIScale", self.UIScaleDefault)) or self.UIScaleDefault, self.UIScaleMin, self.UIScaleMax),
        function(Value) return math.floor(Value * 100 + 0.5) .. "%" end,
        function(Value, Final)
            if Final then
                self.CommitScaleJob = nil
                self.PendingScale = nil
                self:ApplyUIScale(Value)
                if self.ScaleSliderSet then self.ScaleSliderSet(Value) end
            else
                self.PreferredScale = Value
                self.DesignScale = Value
                self:SetUIScalePreview(Value)
                self:CommitUIScaleSoon(Value)
                if self.ScaleSliderSet then self.ScaleSliderSet(Value) end
            end
        end, NextOrder())
    return NextOrder
end

function WindowMT:BuildScaleSettings(Scroll: ScrollingFrame, NextOrder: (...any) -> ...any)
    do
        local Applied = Helpers.Label("", {
            Name = "ScaleApplied", Size = UDim2.new(1, -32, 0, 18), Position = UDim2.fromOffset(16, 0),
            Font = Enum.Font.GothamMedium, TextSize = 12, Color = self:Theme().SubText, Truncate = true,
            LayoutOrder = NextOrder(), ZIndex = 3,
        }, Scroll)
        self.ScaleAppliedLabel = Applied
        local function PaintScaleApplied()
            local Want = self.DesignScale or self.UIScaleDefault
            local Found = self.CurrentEffectiveScale or Want
            local Stored = tonumber(self.Save:Get("_opt_UIScale", nil))
            if Stored and math.abs(Stored - Found) > 0.005 then
                Applied.Text = string.format("Saved %d%% - this screen renders %d%%", math.floor(Stored * 100 + 0.5), math.floor(Found * 100 + 0.5))
                Applied.TextColor3 = self:Theme().AccentLight
            elseif Stored then
                Applied.Text = string.format("Saved and rendered at %d%%", math.floor(Found * 100 + 0.5))
                Applied.TextColor3 = self:Theme().SubText
            else
                Applied.Text = string.format("Rendering at %d%% (not saved yet)", math.floor(Found * 100 + 0.5))
                Applied.TextColor3 = self:Theme().SubText
            end
        end
        PaintScaleApplied()
        table.insert(self.ResizeHooks, PaintScaleApplied)
        self.PaintScaleApplied = PaintScaleApplied
        self.GetScaleReadout = function() return PaintScaleApplied end
    end
    Kit.SectionTitle(self, Scroll, "Theme Manager", NextOrder(), 8)
    local ThemeCards = {}
    local function PaintThemeCards()
        local Palette = self:Theme()
        for k, v in pairs(ThemeCards) do
            for _, n in ipairs(v.swatches) do n.frame.BackgroundColor3 = n.color end
            local Active = self.ThemeName == k
            v.parts.Role = Active and "Tile" or "Card"
            v.card.BackgroundColor3 = Palette[v.parts.Role]
            v.name.TextColor3 = Active and Palette.AccentLight or Palette.Text
            v.active.Visible = Active
            v.apply.Visible = not Active
        end
    end
    for _, v in ipairs({ "Default Sở Tân", "Purple", "Crimson", "Ocean", "Emerald", "Sunset", "Christmas" }) do
        local TData = self.Library.Themes[v]
        local Card, Parts = Kit.Card(self, Scroll, { Button = true, Name = "ThemeCard", Height = 54, Order = NextOrder() })
        local Swatches = {}
        for k, n in ipairs(TData.PreviewColors) do
            Swatches[k] = {
                color = n,
                frame = New("Frame", {
                    BackgroundColor3 = n, BorderSizePixel = 0, Position = UDim2.new(0, 16 + (k - 1) * 15, 0.5, -10),
                    Size = UDim2.fromOffset(20, 20), ZIndex = k, Children = { Corner(0, 1) },
                }, Card),
            }
        end
        local NameLabel = Tlabel(TData.DisplayName, {
            Position = UDim2.fromOffset(90, 0), Size = UDim2.new(1, -180, 1, 0), Font = Enum.Font.GothamBold,
            TextSize = 14, Color = self:Theme().Text, Parent = Card,
        })
        local MarkOptions = {
            Anchor = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(72, 20),
            Font = Enum.Font.GothamBold, TextSize = 13, Align = Enum.TextXAlignment.Right, Parent = Card,
        }
        MarkOptions.Color = self:Theme().AccentLight
        local ActiveMark = Tlabel("Active", MarkOptions)
        MarkOptions = {
            Anchor = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(72, 20),
            Font = Enum.Font.GothamBold, TextSize = 13, Align = Enum.TextXAlignment.Right, Parent = Card,
            Color = self:Theme().Mute,
        }
        local ApplyMark = Tlabel("Apply", MarkOptions)
        ThemeCards[v] = { card = Card, parts = Parts, name = NameLabel, active = ActiveMark, apply = ApplyMark, swatches = Swatches }
        Card.Activated:Connect(function()
            if self.ThemeName == v then return end
            self:ApplyTheme(v)
            self.Library:Notify({ Title = "Theme Manager", Description = v .. " theme applied." }, { Time = 2 })
        end)
    end
    PaintThemeCards()
    table.insert(self.ThemeHooks, PaintThemeCards)
    self:BuildAppearance(Scroll, NextOrder)
end

function WindowMT:BuildSettings(Scroll: ScrollingFrame)
    local NextOrder = self:BuildSwitchSettings(Scroll)
    self:BuildScaleSettings(Scroll, NextOrder)
end

function WindowMT:SetLite(Enabled: boolean?, Silent: boolean?)
    Enabled = Enabled == true
    self.Lite = Enabled
    Motor.Lite = Enabled
    if Enabled and self.Intro and self.Intro.Visible then
        self:StopIntro()
        if self.OnIntroFinished then task.defer(self.OnIntroFinished) end
    end
    if not Silent then self.Save:Save("_opt_Lite", Enabled) end
    if self.LiteSwitch then self.LiteSwitch.Set(Enabled, false) end
    if self.UpdateLiteProfile then self.UpdateLiteProfile(Enabled) end
    if self.OnLite then self:OnLite(Enabled) end
end

function WindowMT:SetLanguage(Lang: string, Silent: boolean?): boolean
    local Code
    for k, v in pairs(TranslationData.Languages) do
        if Lang == v or Lang == k then Code = v end
    end
    if not Code then return false end
    TranslationData.Notify = function(Text: string)
        self.Library:Notify({ Title = "Language", Description = Text, Type = "warning" }, { Time = 5 })
    end
    Translate:ApplyTranslation(Code)
    if not Silent then
        self.Save:Save("_opt_Language", Code)
        self.Library:Notify({
            Title = "Language",
            Description = Code == "en" and "Interface restored to English." or "Translating the interface...",
        }, { Time = 2 })
    end
    if self.LanguagePicker then self.LanguagePicker.Refresh() end
    return true
end

function WindowMT:SetFontPreset(Name: string, Silent: boolean?): boolean
    local Preset = FontByName[Name]
    if not Preset then return false end
    self.FontPreset = Preset
    self.Library.FontPreset = Preset
    local Roots = { self.ScreenGui, self.Library.Notifications.GUI }
    for _, v in ipairs(Roots) do
        HookFonts(v, function() return self.Library.FontPreset end)
        for _, n in ipairs(v:GetDescendants()) do StyleFont(n, Preset) end
    end
    if not Silent then
        self.Save:Save("_opt_Font", Preset.Name)
        self.Library:Notify({ Title = "Font", Description = Preset.Name .. " font applied." }, { Time = 2 })
    end
    if self.FontPicker then self.FontPicker.Refresh() end
    if self.TopFrame then self:LayoutHeader() end
    return true
end

local RetiredBackground = "@bubbles"

function WindowMT:PaintBackground()
    if self.BackgroundTint then self.BackgroundTint.BackgroundTransparency = self.BackgroundOpacity or 0.5 end
end

function WindowMT:BackgroundProblem()
    if self.BackgroundMedia then return nil end
    return "No background is selected. Pick an image or video above, or enter an asset ID."
end

function WindowMT:SetBackgroundOpacity(Value: any, Silent: boolean?)
    Value = math.clamp(tonumber(Value) or 0.5, 0.1, 1)
    self.BackgroundOpacity = Value
    self:PaintBackground()
    if not Silent then self.Save:Save("_opt_BackgroundOpacity", Value) end
    if self.BackgroundSlider then self.BackgroundSlider.Set(Value) end
end

function WindowMT:SetBackground(Path: string?, Silent: boolean?): boolean
    local Holder = self.BackgroundHolder
    if not Holder then return false end
    Path = Helpers.Trim(Path or "")
    if Path == RetiredBackground then Path = "" end
    if self.BackgroundMedia then
        self.BackgroundMedia:Destroy()
        self.BackgroundMedia = nil
    end
    self.BackgroundPath = Path
    Holder.Visible = false
    if Path ~= "" then
        local Asset = Media.PathToAsset(Path, self.Library.RootFolder or self.Library.Save.FolderName)
        if Asset then
            local IsVideo = Media.IsVideo(Path)
            local Props = {
                BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = 1,
                Name = IsVideo and "BackgroundVideo" or "BackgroundImage",
                Children = { Corner(10) },
            }
            if IsVideo then
                Props.Video, Props.Looped, Props.Volume, Props.Playing = Asset, true, 0, true
            else
                Props.Image, Props.ScaleType = Asset, Enum.ScaleType.Crop
            end
            self.BackgroundMedia = New(IsVideo and "VideoFrame" or "ImageLabel", Props, Holder)
            Holder.Visible = true
        end
    end
    if self.BackgroundTexture then
        self.BackgroundTexture.Visible = self.TextureEnabled
    end
    self:PaintBackground()
    if not Silent then self.Save:Save("_opt_Background", Path) end
    if self.BackgroundPicker then self.BackgroundPicker.Refresh() end
    return self.BackgroundMedia ~= nil or Path == ""
end

function WindowMT:BuildAppearance(Scroll: ScrollingFrame, NextOrder: (...any) -> ...any)
    Kit.SectionTitle(self, Scroll, "Appearance", NextOrder(), 8)
    self.LanguagePicker = self:MakePicker(Scroll, "Language",
        function()
            local Names = {}
            for k in pairs(TranslationData.Languages) do Names[#Names + 1] = k end
            table.sort(Names, function(First, Second)
                if First == "English" or Second == "English" then return First == "English" and Second ~= "English" end
                return First < Second
            end)
            local Options = {}
            for k, v in ipairs(Names) do Options[k] = { Label = v, Value = TranslationData.Languages[v] } end
            return Options
        end,
        function() return TranslationData.Current or "en" end,
        function(Code: string) self:SetLanguage(Code) end, 170, NextOrder())
    self.FontPicker = self:MakePicker(Scroll, "Font",
        function()
            local Options = {}
            for k, v in ipairs(FontPresets) do
                Options[k] = { Label = v.Name, Value = v.Name, Translate = v.Name == "Default" }
            end
            return Options
        end,
        function() return (self.FontPreset or FontPresets[1]).Name end,
        function(Name: string) self:SetFontPreset(Name) end, 170, NextOrder())
    local Folder = self.BackgroundFolder
    pcall(function()
        if isfolder and makefolder then
            if not isfolder(self.Save.FolderName) then makefolder(self.Save.FolderName) end
            if not isfolder(Folder) then makefolder(Folder) end
        end
    end)
    self.BackgroundPicker = self:MakePicker(Scroll, "Background",
        function()
            local Options = { { Label = "None", Value = "", Translate = true } }
            for _, v in ipairs(Media.ListImages(Folder)) do
                Options[#Options + 1] = { Label = v:match("([^/\\]+)$") or v, Value = v }
            end
            for _, v in ipairs(Media.ListVideos(Folder)) do
                Options[#Options + 1] = { Label = (v:match("([^/\\]+)$") or v) .. " (video)", Value = v }
            end
            return Options
        end,
        function() return self.BackgroundPath or "", "Custom" end,
        function(Path: string) self:SetBackground(Path) end, 170, NextOrder())
    local Palette = self:Theme()
    local BoxRow = Kit.Card(self, Scroll, { Name = "BackgroundRow", Height = 52, Order = NextOrder() })
    local Box = New("TextBox", {
        Name = "BackgroundInput", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 0),
        Size = UDim2.new(1, -32, 1, 0), Font = Enum.Font.GothamMedium, TextSize = 13,
        TextColor3 = Palette.Text, PlaceholderText = "Asset ID, URL or file path",
        PlaceholderColor3 = Palette.Mute, Text = "", ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3,
    }, BoxRow)
    Box.FocusLost:Connect(function(EnterPressed: boolean?)
        if not EnterPressed then return end
        self:SetBackground(Box.Text)
        Box.Text = ""
    end)
    self.BackgroundInput = Box
    self.BackgroundSlider = MiniSlider(self, Scroll, "Background Opacity", 0.1, 1, 0.05,
        self.Save:Get("_opt_BackgroundOpacity", self.DefaultBackgroundOpacity or 0.5),
        function(Value) return math.floor(Value * 100 + 0.5) .. "%" end,
        function(Value, Final)
            self:SetBackgroundOpacity(Value, not Final)
            local Problem = Final and not self.BackgroundHinted and self:BackgroundProblem()
            if Problem then
                self.BackgroundHinted = true
                self.Library:Notify({ Title = "Background", Description = Problem, Type = "info" }, { Time = 4 })
            end
        end, NextOrder())
    self.LanguagePicker.Refresh()
end

function WindowMT:BuildSaveInputs(Scroll: ScrollingFrame)
    Kit.Text(self, "Snapshots of every setting. Name one, load it any time, or share it as a code.", "Sub", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Wrapped = true,
        VAlign = Enum.TextYAlignment.Top, LayoutOrder = 1, Parent = Scroll,
    })
    local Maker = Kit.Card(self, Scroll, { Name = "NewSave", Height = 108, Order = 2 })
    local FieldSize = UDim2.new(1, -(14 + 10 + 120 + 14), 0, 36)
    local _, NameBox = Kit.Input(self, Maker, {
        Name = "NamePill", BoxName = "NameInput", Placeholder = "Save name (optional)",
        Position = UDim2.fromOffset(14, 12), Size = FieldSize,
    })
    local _, CodeBox = Kit.Input(self, Maker, {
        Name = "CodePill", BoxName = "CodeInput", Placeholder = "Paste a QH-Config code to import",
        Position = UDim2.fromOffset(14, 60), Size = FieldSize,
    })
    local CreateButton = Header:DialogButton(self, Maker, "Create Save", {
        Name = "CreateSave", Anchor = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 12), Size = UDim2.fromOffset(120, 36),
    })
    local ImportButton = Header:DialogButton(self, Maker, "Import", {
        Name = "ImportButton", Kind = "quiet", Fill = "Well", TextRole = "Text", Anchor = Vector2.new(1, 0),
        Position = UDim2.new(1, -14, 0, 60), Size = UDim2.fromOffset(120, 36),
    })
    return NameBox, CodeBox, CreateButton, ImportButton
end

function WindowMT:BuildSaveManager(Scroll: ScrollingFrame)
    local SaveSystem = self.Save
    local Auto = "[Auto]"
    local Button = { Load = 58, Update = 66, Copy = 54, Delete = 62 }
    local Gap, Edge = 6, 14
    local TextRight = Edge + Button.Load + Button.Update + Button.Copy + Button.Delete + Gap * 3 + 12
    local TextWidth = 500 - 16 - TextRight
    local ImportErrors = {
        empty = "Paste a config code first",
        unrecognised = "That is not a QH-Config code",
        invalid = "That config code is damaged",
    }
    local function Notify(Text: string, Kind: string?)
        self.Library:Notify({ Title = "Save Manager", Description = Text, Type = Kind or "success" }, { Time = 2 })
    end
    local function Clip(Text: string, Count: number)
        local Cut = utf8.offset(Text, Count + 1)
        return Cut and Text:sub(1, Cut - 1) or Text
    end
    local NameBox, CodeBox, CreateButton, ImportButton = self:BuildSaveInputs(Scroll)
    local TitleRow = Kit.SectionTitle(self, Scroll, "Saved configurations", 3, 6)
    local _, CountLabel = Kit.Badge(self, TitleRow, "0", {
        Name = "SaveCount", Anchor = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0, 21), Size = UDim2.fromOffset(28, 18),
    })
    local ListContainer = New("Frame", {
        Name = "SaveList", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 4, Children = { Helpers.ListLayout(8, false, Enum.HorizontalAlignment.Center) },
    }, Scroll)
    local RowFrames = {}
    local RefreshList
    local function BuildRow(Save: any, Index: number, FlashName: string)
        local Palette = self:Theme()
        local IsAuto = Save.Name == Auto
        local Loaded = not IsAuto and SaveSystem.ActiveProfile == Save.Name
        local Row = Kit.Card(self, ListContainer, { Name = "SaveRow", Height = 64, Order = Index })
        table.insert(RowFrames, Row)
        local BadgeText = IsAuto and "AUTO" or (Loaded and "LOADED") or nil
        local BadgeWidth = IsAuto and 42 or 60
        local Head = New("Frame", {
            Name = "Head", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 11), Size = UDim2.new(1, -(16 + TextRight), 0, 20),
            Children = {
                New("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                }),
            },
        }, Row)
        Helpers.Label(Save.Name, {
            Name = "SaveName", Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, Font = Enum.Font.GothamBold,
            TextSize = 14, Color = Palette.Text, Truncate = true, LayoutOrder = 1, Parent = Head,
            Children = { New("UISizeConstraint", { MaxSize = Vector2.new(TextWidth - (BadgeText and BadgeWidth + 8 or 0), 18) }) },
        })
        if BadgeText then
            local Pill = New("Frame", {
                Name = "StateBadge", BackgroundColor3 = Loaded and Palette.AccentSoft or Palette.Well, BorderSizePixel = 0,
                Size = UDim2.fromOffset(BadgeWidth, 18), LayoutOrder = 2, Children = { Corner(0, 1) },
            }, Head)
            Kit.Text(self, BadgeText, "Tag", {
                Size = UDim2.fromScale(1, 1), TextSize = 12, Color = Loaded and Palette.Text or Palette.SubText,
                Align = Enum.TextXAlignment.Center, Parent = Pill,
            })
        end
        local Summary = Save.Date .. "  ·  " .. Save.Count .. (Save.Count == 1 and " setting" or " settings")
        Helpers.Label(Summary, {
            Name = "SaveMeta", Position = UDim2.fromOffset(16, 35), Size = UDim2.new(1, -(16 + TextRight), 0, 16),
            Font = Enum.Font.Gotham, TextSize = 12, Color = Palette.Mute, Truncate = true, Parent = Row,
        })
        local X = Edge
        local function Slot(Width: number)
            local Position = UDim2.new(1, -X, 0.5, 0)
            X += (Width + Gap)
            return Position
        end
        Header:RowButton(self, Row, "Delete", {
            Name = "DeleteButton", Ink = "Bad", Width = Button.Delete, Anchor = Vector2.new(1, 0.5), Position = Slot(Button.Delete),
            Confirm = "Sure?", OnClick = function()
                SaveSystem:DeleteSlot(Save.Name)
                Notify("Deleted save: " .. Save.Name, "info")
                RefreshList()
            end,
        })
        Header:RowButton(self, Row, "Copy", {
            Name = "CopyButton", Width = Button.Copy, Anchor = Vector2.new(1, 0.5), Position = Slot(Button.Copy),
            OnClick = function()
                local Code = SaveSystem:ExportSave(Save.Name)
                if not Code then
                    Notify("Nothing to copy", "warning")
                elseif pcall(function() (setclipboard or toclipboard)(Code) end) then
                    Notify("Config code copied")
                else
                    CodeBox.Text = Code
                    Notify("Clipboard unavailable. The code is in the import box.", "warning")
                end
            end,
        })
        Header:RowButton(self, Row, "Update", {
            Name = "UpdateButton", Width = Button.Update, Anchor = Vector2.new(1, 0.5), Position = Slot(Button.Update),
            Confirm = "Sure?", OnClick = function()
                SaveSystem:CreateSave(Save.Name)
                Notify("Updated save: " .. Save.Name)
                RefreshList(Save.Name)
            end,
        })
        local LoadButton = Header:DialogButton(self, Row, "Load", {
            Anchor = Vector2.new(1, 0.5), Position = Slot(Button.Load), Size = UDim2.fromOffset(Button.Load, 30),
            Radius = Theme.Radius.Chip, TextSize = 13, Name = "LoadButton",
        })
        LoadButton.Activated:Connect(function()
            if SaveSystem:LoadSlot(Save.Name) then
                Notify("Loaded save: " .. Save.Name)
            else
                Notify("Could not load " .. Save.Name, "error")
            end
            RefreshList()
        end)
        if FlashName == Save.Name and not Motor.Lite then
            Row.BackgroundColor3 = Palette.AccentSoft
            Motor.Tween(Row, { BackgroundColor3 = Palette.Card }, 1, "Quad.Out")
        end
    end
    function RefreshList(FlashName: string)
        for _, v in ipairs(RowFrames) do v:Destroy() end
        RowFrames = {}
        local Palette = self:Theme()
        local Saves = SaveSystem:GetSaves()
        CountLabel.Text = tostring(#Saves)
        if #Saves == 0 then
            local Box = New("Frame", { Name = "EmptyBox", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 76) }, ListContainer)
            local Title = Helpers.Label("No saves found", {
                Name = "EmptyState", Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 22), Font = Enum.Font.GothamMedium,
                TextSize = 14, Color = Palette.SubText, Align = Enum.TextXAlignment.Center, Parent = Box,
            })
            RegisterTranslatable(Title, "No saves found")
            local Hint = Helpers.Label("Create one above, or paste a config code to import it.", {
                Name = "EmptyHint", Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 0, 18), Font = Enum.Font.Gotham,
                TextSize = 12, Color = Palette.Mute, Align = Enum.TextXAlignment.Center, Parent = Box,
            })
            RegisterTranslatable(Hint, "Create one above, or paste a config code to import it.")
            table.insert(RowFrames, Box)
            return
        end
        local Ordered = {}
        for _, v in ipairs(Saves) do
            if v.Name == Auto then table.insert(Ordered, 1, v) else table.insert(Ordered, v) end
        end
        for k, v in ipairs(Ordered) do BuildRow(v, k, FlashName) end
    end
    local function Create()
        local Want = Clip(Helpers.Trim(NameBox.Text), 32)
        if Want:lower() == Auto:lower() then
            Notify("That name is reserved for auto save", "warning")
            return
        end
        local Name = SaveSystem:CreateSave(Want ~= "" and SaveSystem:NextName(Want) or nil)
        NameBox.Text = ""
        Notify("Created save: " .. Name)
        RefreshList(Name)
    end
    local function Import()
        local Name, Why = SaveSystem:ImportSave(CodeBox.Text)
        if not Name then
            Notify(ImportErrors[Why] or "Import failed", "warning")
            return
        end
        CodeBox.Text = ""
        Notify("Imported save: " .. Name)
        RefreshList(Name)
    end
    CreateButton.Activated:Connect(Create)
    ImportButton.Activated:Connect(Import)
    NameBox.FocusLost:Connect(function(Enter) if Enter then Create() end end)
    CodeBox.FocusLost:Connect(function(Enter) if Enter then Import() end end)
    self.RefreshSaveManager = RefreshList
    RefreshList()
end

return true
