local Library = ...
local Services = Library.Services
local Motor = Library.Motor
local Theme = Library.Theme
local Helpers = Library.Helpers
local Kit = Library.Kit
local Corner, New, Stroke = Library.Shared.Corner, Library.Shared.New, Library.Shared.Stroke
local WindowMT = Library.Window.WindowMT

local PinRevealTime = 2.5

function WindowMT:BuildSearchEntry(ElementFrame: GuiObject, Title: any, Menu: any)
    local Tab = Menu.Section.Tab
    local Entry = {
        tabButton = Tab.Button,
        scrollFrame = Tab.ScrollFrame,
        sectionScroll = Menu.Section.Scroll,
        sectionFrame = Menu.Frame,
        elementFrame = ElementFrame,
        tabTitle = Tab.Title,
        menuTitle = Menu.Title,
        SubMenuSelect = Menu.SubMenuSelect,
        title = Title or "",
        favKey = (Tab.Title or "") .. "|" .. (Menu.Title or "") .. "|" .. (Title or ""),
    }
    table.insert(self.SearchRegistry, Entry)
    self.Favorites.Entries[Entry.favKey] = Entry
    local function IsPinned(): boolean
        for _, v in ipairs(self.Favorites.List) do
            if v == Entry.favKey then return true end
        end
        return false
    end
    return Entry, IsPinned
end

function WindowMT:RegisterSearchable(ElementFrame: GuiObject, Title: any, Menu: any, PinPosition: any)
    local Entry, IsPinned = self:BuildSearchEntry(ElementFrame, Title, Menu)
    local Chip, ChipIcon, ChipEdge
    local RowHover, ChipHover, Token = false, false, 0
    local TouchOnly = Services.UserInputService.TouchEnabled and not Services.UserInputService.MouseEnabled
    local ChipTouchUntil = 0
    local TouchInput, TouchStart, TouchStartTime
    local LastTapTime, LastTapPosition = nil, nil
    if not self.HoveredRows then
        self.HoveredRows = {}
        local Lifted = 0
        self:Bind(Services.UserInputService.InputEnded, function(Input: InputObject)
            if Input.UserInputType ~= Enum.UserInputType.Touch then return end
            Lifted +=  1
            local Mine = Lifted
            task.delay(PinRevealTime, function()
                if Mine ~= Lifted then return end
                for k in pairs(self.HoveredRows) do k.ReleaseHover() end
            end)
        end)
    end
    local function PaintChip(Instant: boolean?)
        if not Chip then return end
        local Palette = self:Theme()
        local Pinned = IsPinned()
        local function Apply(Object: Instance, Goal: any)
            if Instant then Motor.Set(Object, Goal) else Motor.Tween(Object, Goal, 0.16, "Quad.Out") end
        end
        Apply(Chip, { BackgroundColor3 = Pinned and Palette.Accent or Palette.Well })
        Apply(ChipIcon, { ImageColor3 = Pinned and Palette.OnAccent or Palette.SubText })
        Apply(ChipEdge, { Color = Pinned and Palette.AccentLight or Palette.Line })
    end
    local TogglePin, RefreshChip
    local function EnsureChip()
        if Chip then return end
        local Palette = self:Theme()
        ChipEdge = Stroke(Palette.Line, 0, 1)
        ChipEdge.Name = "Edge"
        Chip = New("TextButton", {
            Name = "_PinChip", BackgroundColor3 = Palette.Well, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
            AnchorPoint = Vector2.new(0.5, 0.5), Position = PinPosition or UDim2.new(0, 18, 0, 0), Size = UDim2.fromOffset(24, 24),
            Visible = false, ZIndex = 60, Children = { Corner(0, 1), ChipEdge },
        }, ElementFrame)
        ChipIcon = Kit.Icon(Chip, Kit.Icons.pin, 12, Palette.SubText, {
            Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(0.52, 0.52), ZIndex = 61,
        })
        Chip.MouseEnter:Connect(function() ChipHover = true end)
        Chip.MouseLeave:Connect(function()
            ChipHover = false
            if RefreshChip then RefreshChip() end
        end)
        Chip.InputBegan:Connect(function(Input: InputObject)
            if Input.UserInputType == Enum.UserInputType.Touch then ChipTouchUntil = tick() + 0.6 end
        end)
        Chip.Activated:Connect(function()
            if tick() < ChipTouchUntil or TouchOnly then return end
            TogglePin()
        end)
        PaintChip(true)
    end
    local SizeTween
    local function ResizeChip(Goal: any, Duration: number, Easing: any, Done: any)
        if SizeTween then SizeTween:Cancel() end
        SizeTween = Motor.Tween(Chip, { Size = Goal }, Duration, Easing, Done)
    end
    local function ShowChip()
        if TouchOnly then return end
        EnsureChip()
        if Chip.Visible and Chip.Size.X.Offset >= 24 then return end
        if not Chip.Visible then
            PaintChip(true)
            Chip.Size = UDim2.fromOffset(8, 8)
        end
        Chip.Visible = true
        ResizeChip(UDim2.fromOffset(24, 24), 0.24, "Back.Out")
    end
    local function HideChip()
        if not Chip or not Chip.Visible then return end
        ResizeChip(UDim2.fromOffset(6, 6), 0.12, "Quad.In", function()
            if Chip and not (RowHover or ChipHover) then Chip.Visible = false end
        end)
    end
    RefreshChip = function()
        Token +=  1
        local Mine = Token
        if RowHover or ChipHover then
            ShowChip()
        elseif Chip and Chip.Visible then
            task.delay(0.14, function()
                if Mine == Token and not (RowHover or ChipHover) then HideChip() end
            end)
        end
    end
    TogglePin = function()
        local List = self.Favorites.List
        local Index
        for k, v in ipairs(List) do
            if v == Entry.favKey then Index = k break end
        end
        if Index then
            table.remove(List, Index)
            self.Library:Notify({ Title = "Favorites", Description = "Removed " .. (Entry.title or ""), Icon = "pin" }, { Time = 2 })
        else
            table.insert(List, Entry.favKey)
            self.Library:Notify({ Title = "Favorites", Description = "Pinned " .. (Entry.title or ""), Icon = "pin" }, { Time = 2 })
        end
        self.Save:Save("_favorites", List)
        if self.Favorites.Refresh then self.Favorites.Refresh() end
        ShowChip()
        PaintChip()
        RefreshChip()
        local Radius = ElementFrame:FindFirstChildOfClass("UICorner")
        local Pulse = New("Frame", {
            BackgroundColor3 = self:Theme().Accent, BackgroundTransparency = 0.6, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0), ZIndex = 40,
            Children = { Corner(Radius and Radius.CornerRadius.Offset or 8) },
        }, ElementFrame)
        Motor.Tween(Pulse, { BackgroundTransparency = 1 }, 0.5, "Quad.Out", function()
            if Pulse then Pulse:Destroy() end
        end)
    end
    Entry.TogglePin = TogglePin
    Entry.IsPinned = IsPinned
    if IsPinned() and self.Favorites.Refresh then self.Favorites.Refresh() end
    function Entry.ReleaseHover()
        RowHover, ChipHover = false, false
        self.HoveredRows[Entry] = nil
        RefreshChip()
    end
    ElementFrame.MouseEnter:Connect(function()
        RowHover = true
        self.HoveredRows[Entry] = true
        RefreshChip()
    end)
    ElementFrame.MouseLeave:Connect(function()
        RowHover = false
        self.HoveredRows[Entry] = nil
        RefreshChip()
    end)
    local function FinishPinTouch(Input: any)
        if not TouchInput or Input ~= TouchInput then return end
        TouchInput = nil
        local Now = tick()
        local Point = Vector2.new(Input.Position.X, Input.Position.Y)
        if Input.UserInputState == Enum.UserInputState.Cancel or Now - TouchStartTime > 0.45
            or (Point - TouchStart).Magnitude > 14 then
            LastTapTime, LastTapPosition = nil, nil
            return
        end
        if LastTapTime and Now - LastTapTime <= 0.38 and (Point - LastTapPosition).Magnitude <= 28 then
            LastTapTime, LastTapPosition = nil, nil
            TogglePin()
        else
            LastTapTime, LastTapPosition = Now, Point
        end
    end
    ElementFrame.InputBegan:Connect(function(Input: InputObject)
        if Input.UserInputType == Enum.UserInputType.MouseButton2 then
            TogglePin()
        elseif Input.UserInputType == Enum.UserInputType.Touch then
            if TouchInput then
                TouchInput, LastTapTime, LastTapPosition = nil, nil, nil
                return
            end
            TouchInput = Input
            TouchStart = Vector2.new(Input.Position.X, Input.Position.Y)
            TouchStartTime = tick()
            Input.Changed:Connect(function()
                if Input.UserInputState == Enum.UserInputState.End or Input.UserInputState == Enum.UserInputState.Cancel then
                    FinishPinTouch(Input)
                end
            end)
        end
    end)
    ElementFrame.InputEnded:Connect(FinishPinTouch)
    return Entry
end

function WindowMT:RegisterStatic(Frame: GuiObject)
    table.insert(self.StaticElements, Frame)
    if self.SearchMode then Frame.Visible = false end
    return Frame
end

function WindowMT:RefreshSectionVisibility()
    local Cols, Seen = {}, {}
    for _, v in ipairs(self.SearchRegistry) do
        if not Seen[v.sectionScroll] then
            Seen[v.sectionScroll] = true
            table.insert(Cols, v.sectionScroll)
        end
    end
    local Keep = self.SearchActiveFrame
    for _, v in ipairs(Cols) do
        if v == Keep then
            v.Visible = true
        else
        local ColumnVisible = false
        for _, n in ipairs(v:GetChildren()) do
            if n.Name == "Section" then
                local SectionVisible = false
                for _, j in ipairs(self.SearchRegistry) do
                    if j.sectionScroll == v and j.sectionFrame == n and j.elementFrame.Visible then
                        SectionVisible = true
                        break
                    end
                end
                n.Visible = SectionVisible
                if SectionVisible then ColumnVisible = true end
            end
        end
        v.Visible = ColumnVisible
        end
    end
end

function WindowMT:NavigateToSearchEntry(Entry: any)
    if not Entry then return end
    if Entry.SubMenuSelect then Entry.SubMenuSelect() end
    self:ActivateScroll(Entry.scrollFrame, Entry.tabButton, nil, true)
    if self.SearchMode then self.PreSearchFrame = Entry.scrollFrame end
    Entry.elementFrame.Visible = true
    Entry.sectionFrame.Visible = true
    Entry.sectionScroll.Visible = true
    self:RefreshSectionVisibility()
    task.defer(function()
        local Element, Scale = Entry.elementFrame, Entry.sectionScroll
        if not (Element and Element.Parent and Scale and Scale.Parent) then return end
        local Ratio = math.max(self.UIScale.Scale, 0.01)
        local Page = Entry.scrollFrame
        if Page and Page.Parent and Page.AbsoluteSize.X > 0 and Scale.AbsoluteSize.X > 0 then
            local Left = (Scale.AbsolutePosition.X - Page.AbsolutePosition.X) / Ratio
            local Width = Scale.AbsoluteSize.X / Ratio
            local View = Page.AbsoluteSize.X / Ratio
            local Current = Page.CanvasPosition.X
            local Goal = Current
            if Left < 0 then Goal = math.max(0, Current + Left)
            elseif Left + Width > View then Goal = math.max(0, Current + Left + Width - View) end
            if Goal ~= Current then Motor.Tween(Page, { CanvasPosition = Vector2.new(Goal, Page.CanvasPosition.Y) }, 0.32, "Quint.Out") end
        end
        local Relative = (Element.AbsolutePosition.Y - Scale.AbsolutePosition.Y) / Ratio + Scale.CanvasPosition.Y
        local TargetY = math.max(0, Relative - 40)
        Motor.Tween(Scale, { CanvasPosition = Vector2.new(0, TargetY) }, 0.32, "Quint.Out")
        local Palette = self:Theme()
        local Radius = Element:FindFirstChildOfClass("UICorner")
        local Flash = New("Frame", {
            BackgroundColor3 = Palette.Accent, BackgroundTransparency = 0.6, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0), ZIndex = 50,
            Children = { Corner(Radius and Radius.CornerRadius.Offset or 8) },
        }, Element)
        Motor.Tween(Flash, { BackgroundTransparency = 1 }, 0.9, "Quad.Out", function()
            if Flash then Flash:Destroy() end
        end)
    end)
end

function WindowMT:BuildSearchPanel(Palette: any, PanelX: any, PanelWidth: any, Toggle: any)
    self.SearchBarFrame, self.SearchToggleBtn = Toggle, Toggle
    self.SearchIcon = Kit.Icon(Toggle, Kit.Icons.search, 16, Palette.SubText, {
        Name = "SearchIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    })
    local FieldEdge = Stroke(Palette.Line, 0.5, 1)
    FieldEdge.Name = "Edge"
    local Field = New("Frame", {
        Name = "SearchField", BackgroundColor3 = Palette.Card, BorderSizePixel = 0, Visible = false, ZIndex = 8,
        AnchorPoint = self.TabContainer.AnchorPoint, Position = UDim2.new(0, self.SearchX or 252, 0.5, 0),
        Size = UDim2.fromOffset(self.SearchW or 380, 40),
        ClipsDescendants = true, Children = { Corner(Theme.Radius.Card), FieldEdge },
    }, self.TopFrame)
    self.SearchField = Field
    self.SearchFieldIcon = Kit.Icon(Field, Kit.Icons.search, 16, Palette.AccentLight, {
        Name = "FieldIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), ZIndex = 9,
    })
    self.SearchBox = New("TextBox", {
        Name = "SearchBox", BackgroundTransparency = 1, Position = UDim2.fromOffset(44, 0), Size = UDim2.new(1, -124, 1, 0),
        Font = Enum.Font.GothamMedium, PlaceholderText = "Search controls...", PlaceholderColor3 = Palette.Mute, Text = "",
        TextColor3 = Palette.Text, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
        ClipsDescendants = true, ZIndex = 9,
    }, Field)
    self.SearchCountBadge = New("TextLabel", {
        Name = "SearchCount", BackgroundColor3 = Palette.Accent, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -46, 0.5, 0), Size = UDim2.fromOffset(26, 18), Font = Enum.Font.GothamBold, Text = "0",
        TextColor3 = Palette.OnAccent, TextSize = 12, Visible = false, ZIndex = 10, Children = { Corner(0, 1) },
    }, Field)
    self.SearchClearBtn = New("TextButton", {
        Name = "SearchClear", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0),
        Size = UDim2.fromOffset(24, 24), Font = Enum.Font.GothamBold, Text = "×", TextColor3 = Palette.SubText, TextSize = 20,
        Visible = false, ZIndex = 10, AutoButtonColor = false, Children = { Corner(0, 1) },
    }, Field)
    local Panel = New("Frame", {
        Name = "SearchHistoryFrame", BackgroundColor3 = Palette.Body, BorderSizePixel = 0, Visible = false, ZIndex = 50,
        Position = UDim2.fromOffset(PanelX(), 58), Size = UDim2.fromOffset(PanelWidth(), 0), ClipsDescendants = true,
        Children = { Corner(14), Stroke(Palette.Line, 0, 1) },
    }, self.Body)
    self.SearchHistoryFrame = Panel
    local Header = Helpers.Label("", {
        Name = "PanelHeader", Position = UDim2.fromOffset(18, 11), Size = UDim2.new(1, -36, 0, 16), Font = Enum.Font.GothamBold,
        TextSize = 12, Color = Palette.Mute, ZIndex = 51, Parent = Panel,
    })
    local List = New("ScrollingFrame", {
        Name = "SearchTreeScroll", BackgroundTransparency = 1, BorderSizePixel = 0, Active = true, Visible = false,
        Position = UDim2.fromOffset(6, 34), Size = UDim2.new(1, -12, 0, 0), CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = Palette.Line,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 51,
        Children = { Helpers.ListLayout(2, false, Enum.HorizontalAlignment.Center), Helpers.Padding(2, 4, 2, 4) },
    }, Panel)
    self.SearchTreeScroll = List
    return FieldEdge, Panel, Header, List
end

function WindowMT:SetupSearchRows(RowHeight: any, PanelX: any, PanelWidth: any, Panel: any, Header: any, List: any, HidePanel: any)
    self.HideSearchPanel = HidePanel
    local function ClearRows()
        for _, v in ipairs(List:GetChildren()) do
            if v:IsA("GuiObject") then v:Destroy() end
        end
    end
    local LastTitle, LastRows
    local function Present(Title: any, RowsHeight: number)
        LastTitle, LastRows = Title, RowsHeight
        Header.Text = Title
        local Room = self.BaseH - 58 - 34 - 8 - 12
        local View = math.min(RowsHeight, RowHeight * 7 + 12, math.max(Room, RowHeight * 2))
        List.Size = UDim2.new(1, -12, 0, View)
        List.Visible = true
        Panel.Position = UDim2.fromOffset(PanelX(), 58)
        Motor.CancelAll(Panel)
        if not Panel.Visible then Panel.Size = UDim2.fromOffset(PanelWidth(), 0) end
        Panel.Visible = true
        Motor.Tween(Panel, { Size = UDim2.fromOffset(PanelWidth(), 34 + View + 8) }, 0.16, "Quint.Out")
    end
    self:AddResizeHook(function()
        if Panel.Visible and LastRows then Present(LastTitle, LastRows) end
    end)
    return ClearRows, Present
end

function WindowMT:SetupSearchScore()
    local function InitialsMatch(Text: string, Pattern: string): boolean
        if #Pattern < 2 then return false end
        local Point = 1
        for k in Text:gmatch("%w+") do
            if k:sub(1, 1) == Pattern:sub(Point, Point) then
                Point += 1
                if Point > #Pattern then return true end
            end
        end
        return false
    end
    local function CloseMatch(Text: string, Pattern: string?): boolean
        if #Pattern < 3 then return false end
        local First = Pattern:sub(1, 1)
        local Start = Text:find(First, 1, true)
        while Start do
            local Point, Last = 2, Start
            for i = Start + 1, #Text do
                if Point > #Pattern then break end
                if Text:sub(i, i) == Pattern:sub(Point, Point) then
                    Point += 1
                    Last = i
                end
            end
            if Point > #Pattern and Last - Start + 1 <= #Pattern + 2 then return true end
            Start = Text:find(First, Start + 1, true)
        end
        return false
    end
    local function SplitWords(Text: string)
        local Words = {}
        for k in string.gmatch(string.lower(Text), "%S+") do table.insert(Words, k) end
        return Words
    end
    local function ScoreSearchEntry(Entry: any, Query: string)
        local Words = Query:lower()
        local Title = (Entry.title or ""):lower()
        local Menu = (Entry.menuTitle or ""):lower()
        local Tab = (Entry.tabTitle or ""):lower()
        local Path = Tab .. " " .. Menu .. " " .. Title
        local Score = 0
        if Title == Words then return 200 end
        if Title:sub(1, #Words) == Words then Score = math.max(Score, 160) end
        if Title:find(Words, 1, true) then Score = math.max(Score, 120) end
        if Menu:find(Words, 1, true) then Score = math.max(Score, 90) end
        if Tab:find(Words, 1, true) then Score = math.max(Score, 70) end
        local WordsItem = SplitWords(Words)
        if #WordsItem > 1 then
            local AllHit, WordScore = true, 0
            for _, v in ipairs(WordsItem) do
                if Path:find(v, 1, true) then WordScore += 25 else AllHit = false end
            end
            if AllHit then Score = math.max(Score, 100 + WordScore) end
        end
        if InitialsMatch(Title, Words) then Score = math.max(Score, 55) end
        if CloseMatch(Title, Words) then Score = math.max(Score, 45) end
        return Score
    end
    local function SaveSearchToHistory(Query: string)
        Query = Query:gsub("^%s+", ""):gsub("%s+$", "")
        if Query == "" or #Query < 2 then return end
        for i = #self.SearchHistory, 1, -1 do
            if self.SearchHistory[i] == Query then table.remove(self.SearchHistory, i) end
        end
        table.insert(self.SearchHistory, 1, Query)
        if #self.SearchHistory > 8 then table.remove(self.SearchHistory, 9) end
        self.Save:Save("_opt_SearchHistory", self.SearchHistory)
    end
    return ScoreSearchEntry, SaveSearchToHistory
end

function WindowMT:BindSearch(HidePanel: any, ScoreSearchEntry: any, ShowResults: any)
    function self:DoSearch(Query: string)
        Query = Query:lower():gsub("^%s+", ""):gsub("%s+$", "")
        self.SearchClearBtn.Visible = Query ~= ""
        if Query == "" then
            self.SearchMode = false
            self.LastSearchMatches = {}
            self.SearchCountBadge.Visible = false
            HidePanel()
            for _, v in ipairs(self.SearchRegistry) do
                v.elementFrame.Visible = true
                v.sectionFrame.Visible = true
                v.sectionScroll.Visible = true
            end
            for _, v in ipairs(self.StaticElements) do v.Visible = true end
            for _, v in ipairs(self.Tabs) do v:LayoutAll() end
            local Back = self.PreSearchFrame
            self.PreSearchFrame = nil
            if Back then
                local Owner = self.PageOwner[Back]
                if Owner then self:ActivateScroll(Back, Owner.Button, nil, true) end
            end
            return
        end
        if not self.SearchMode then
            self.SearchMode = true
            self.PreSearchFrame = self.SearchActiveFrame
        end
        for _, v in ipairs(self.SearchRegistry) do v.elementFrame.Visible = false end
        for _, v in ipairs(self.StaticElements) do v.Visible = false end
        for _, v in ipairs(self.Tabs) do self:PaintTab(v, false, true) end
        local Scored = {}
        for k, v in ipairs(self.SearchRegistry) do
            local Score = ScoreSearchEntry(v, Query)
            if Score > 0 then table.insert(Scored, { entry = v, score = Score, idx = k }) end
        end
        table.sort(Scored, function(First, Second)
            if First.score ~= Second.score then return First.score > Second.score end
            return First.idx < Second.idx
        end)
        self.LastSearchMatches = {}
        local FirstEntry
        for _, v in ipairs(Scored) do
            local Entry = v.entry
            table.insert(self.LastSearchMatches, Entry)
            Entry.elementFrame.Visible = true
            FirstEntry = FirstEntry or Entry
        end
        local Count = #self.LastSearchMatches
        self.SearchCountBadge.Visible = Count > 0
        self.SearchCountBadge.Text = tostring(Count)
        self.SearchCountBadge.Size = UDim2.fromOffset(math.max(26, #tostring(Count) * 8 + 14), 18)
        ShowResults(self.LastSearchMatches, Query)
        if not FirstEntry then
            self:HideAllPages()
            return
        end
        self:RefreshSectionVisibility()
        self:ActivateScroll(FirstEntry.scrollFrame, FirstEntry.tabButton, nil, true)
    end
end

function WindowMT:BindSearchToggle(Toggle: any, FieldEdge: any, HidePanel: any, ShowResults: any, ShowHistory: any)
    local function ExpandSearch()
        if self.Minimized and self.SetMinimized then self.SetMinimized(false) end
        if self.SearchOpen then return end
        self.SearchOpen = true
        self:RefreshHeader()
        local Palette = self:Theme()
        Motor.Tween(Toggle, { BackgroundColor3 = Palette.Line }, 0.12, "Quad.Out")
        Motor.Tween(self.SearchIcon, { ImageColor3 = Palette.AccentLight }, 0.12, "Quad.Out")
    end
    local function CollapseSearch(Force: boolean?)
        if not self.SearchOpen then return end
        if not Force and (self.SearchBox.Text ~= "" or self.SearchBox:IsFocused()) then return end
        self.SearchOpen = false
        self:RefreshHeader()
        local Palette = self:Theme()
        Motor.Tween(Toggle, { BackgroundColor3 = Palette.Tile }, 0.14, "Quad.Out")
        Motor.Tween(self.SearchIcon, { ImageColor3 = Palette.SubText }, 0.14, "Quad.Out")
    end
    self.ExpandSearch, self.CollapseSearch = ExpandSearch, CollapseSearch
    local SearchToken = 0
    self.SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
        local Text = self.SearchBox.Text
        self.SearchClearBtn.Visible = Text ~= ""
        if Text ~= "" then ExpandSearch() end
        SearchToken += 1
        local Token = SearchToken
        task.delay(0.08, function()
            if Token ~= SearchToken then return end
            self:DoSearch(Text)
            if Text == "" then HidePanel() end
        end)
    end)
    self.SearchClearBtn.Activated:Connect(function()
        self.SearchBox.Text = ""
        self:DoSearch("")
        HidePanel()
        self.SearchBox:CaptureFocus()
    end)
    Toggle.Activated:Connect(function()
        if self.SearchOpen and not self.Minimized then
            self.SearchBox.Text = ""
            self:DoSearch("")
            HidePanel()
            CollapseSearch(true)
        else
            ExpandSearch()
            self.SearchBox:CaptureFocus()
        end
    end)
    self.SearchBox.Focused:Connect(function()
        Motor.Tween(FieldEdge, { Color = self:Theme().Accent }, 0.14, "Quad.Out")
        ExpandSearch()
        local Query = self.SearchBox.Text:gsub("^%s+", ""):gsub("%s+$", "")
        if Query ~= "" and #self.LastSearchMatches > 0 then
            ShowResults(self.LastSearchMatches, Query)
        elseif Query == "" then
            ShowHistory()
        else
            HidePanel()
        end
    end)
    return CollapseSearch
end

function WindowMT:SetupSearch()
    local Palette = self:Theme()
    local Radius = Theme.Radius
    self.SearchMode, self.SearchOpen = false, false
    self.SearchActiveFrame, self.PreSearchFrame = nil, nil
    self.LastSearchMatches = {}
    self.SearchHistory = self.Save:Get("_opt_SearchHistory", {})
    local RowHeight = 44
    local function PanelX() return self.SearchX or self.TabX or 252 end
    local function PanelWidth() return math.max(self.SearchW or self.TabW or 380, 320) end
    local Toggle = New("TextButton", {
        Name = "SearchBarFrame", BackgroundColor3 = Palette.Tile, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
        Size = UDim2.fromOffset(32, 32), LayoutOrder = 0, Children = { Corner(Radius.Tile) },
    }, self.TopBar)
    local FieldEdge, Panel, Header, List = self:BuildSearchPanel(Palette, PanelX, PanelWidth, Toggle)
    local OverPanel, Pressing = false, false
    Panel.MouseEnter:Connect(function() OverPanel = true end)
    Panel.MouseLeave:Connect(function() OverPanel = false end)
    local function HidePanel()
        Motor.CancelAll(Panel)
        Panel.Visible = false
        List.Visible = false
        OverPanel, Pressing = false, false
    end
    local ClearRows, Present = self:SetupSearchRows(RowHeight, PanelX, PanelWidth, Panel, Header, List, HidePanel)
    local function NewRow(Order: number, Height: number)
        local Button = New("TextButton", {
            Name = "Result", BackgroundColor3 = self:Theme().Tile, BackgroundTransparency = 1, BorderSizePixel = 0,
            AutoButtonColor = false, Text = "", Size = UDim2.new(1, 0, 0, Height), LayoutOrder = Order, ZIndex = 52,
            Children = { Corner(Radius.Tile) },
        }, List)
        Button.InputBegan:Connect(function(Input: InputObject)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                Pressing = true
            end
        end)
        return Button
    end
    local ScoreSearchEntry, SaveSearchToHistory = self:SetupSearchScore()
    local function ShowResults(Matches: any, Query: string)
        ClearRows()
        local Colors = self:Theme()
        if #Matches == 0 then
            Helpers.Label("Nothing matches \"" .. Query .. "\". Try another word.", {
                Name = "NoResults", Size = UDim2.new(1, 0, 0, 36), Font = Enum.Font.Gotham, TextSize = 13, Color = Colors.Mute,
                Align = Enum.TextXAlignment.Center, ZIndex = 52, Parent = List,
            })
            Present("No results", 40)
            return
        end
        local Shown = math.min(#Matches, 20)
        for i = 1, Shown do
            local Entry = Matches[i]
            local Button = NewRow(i, RowHeight)
            Helpers.Label(Entry.title or "", {
                Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 18), Font = Enum.Font.GothamBold,
                TextSize = 14, Color = Colors.Text, Truncate = true, ZIndex = 53, Parent = Button,
            })
            Helpers.Label((Entry.tabTitle or "") .. "  ›  " .. (Entry.menuTitle or ""), {
                Position = UDim2.fromOffset(14, 25), Size = UDim2.new(1, -28, 0, 14), Font = Enum.Font.Gotham,
                TextSize = 12, Color = Colors.Mute, Truncate = true, ZIndex = 53, Parent = Button,
            })
            Button.Activated:Connect(function()
                Pressing = false
                self:NavigateToSearchEntry(Entry)
                HidePanel()
            end)
        end
        Present(#Matches .. (#Matches == 1 and " result" or " results"), Shown * (RowHeight + 2) + 4)
    end
    local function ShowHistory()
        if #self.SearchHistory == 0 then
            HidePanel()
            return
        end
        ClearRows()
        local Colors = self:Theme()
        for k, v in ipairs(self.SearchHistory) do
            local Button = NewRow(k, 36)
            Kit.Icon(Button, Kit.Icons.clock, 14, Colors.Mute, {
                AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), ZIndex = 53,
            })
            Helpers.Label(v, {
                Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -54, 1, 0), Font = Enum.Font.GothamMedium,
                TextSize = 14, Color = Colors.SubText, Truncate = true, ZIndex = 53, Parent = Button,
            })
            Button.Activated:Connect(function()
                Pressing = false
                self.SearchBox.Text = v
                self:DoSearch(v)
                HidePanel()
            end)
        end
        Present("Recent searches", #self.SearchHistory * 38 + 4)
    end
    self:BindSearch(HidePanel, ScoreSearchEntry, ShowResults)
    local CollapseSearch = self:BindSearchToggle(Toggle, FieldEdge, HidePanel, ShowResults, ShowHistory)
    self.SearchBox.FocusLost:Connect(function(EnterPressed: boolean?)
        Motor.Tween(FieldEdge, { Color = self:Theme().Line }, 0.18, "Quad.Out")
        if EnterPressed then SaveSearchToHistory(self.SearchBox.Text) end
        task.delay(0.18, function()
            if self.SearchBox:IsFocused() or OverPanel or Pressing then return end
            HidePanel()
            CollapseSearch()
        end)
    end)
    table.insert(self.ThemeHooks, function(Goal)
        if not self.SearchOpen then self.SearchIcon.ImageColor3 = Goal.SubText end
    end)
end

return true
