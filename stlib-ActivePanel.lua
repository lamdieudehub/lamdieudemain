local Library = ...
local Services = Library.Services
local Motor = Library.Motor
local Theme = Library.Theme
local Helpers = Library.Helpers
local Kit = Library.Kit

local New, Corner, Stroke = Helpers.New, Helpers.Corner, Helpers.Stroke
local Radius = Theme.Radius
local ActivePanel = {}
local Width, Head, Row, Gap, MaxRows, EmptyHeight, Foot, Margin = 292, 48, 40, 4, 7, 56, 40, 8

function ActivePanel:BuildCounters(Window: any)
    local function PanelScale()
        return math.clamp(Window.UIScale.Scale, 0.75, 1.5)
    end
    local function Running()
        local Out = {}
        for _, v in ipairs(Window.ActiveFns) do
            local Passed, Enabled = pcall(v.Get)
            if Passed and Enabled then Out[#Out + 1] = v end
        end
        return Out
    end
    local function EligibleCount(Items: any)
        local Count = 0
        for _, v in ipairs(Items) do
            if Window:IsBulkOffEligible(v) then Count += 1 end
        end
        return Count
    end
    return PanelScale, Running, EligibleCount
end

function ActivePanel.Create(Window: any)
    local Panel = { Listeners = {} }
    local Built, Open, Queued = false, false, false
    local Frame, Scale, Header, CountLabel, List, Empty, Footer, OffAllButton
    local Rows = {}
    local TargetHeight = Head + EmptyHeight + 8
    local SaveToken = 0
    local AnchorBottom = false
    local PanelScale, Running, EligibleCount = ActivePanel:BuildCounters(Window)
    local function Announce()
        for _, v in ipairs(Panel.Listeners) do pcall(v, Open) end
    end
    local function Clamp()
        if not Built then return end
        local Area, Text = Window:GetArea(), Scale.Scale
        local Position = Frame.Position
        local X = math.clamp(Position.X.Offset, Margin, math.max(Margin, Area.X - Width * Text - Margin))
        local Y = math.clamp(Position.Y.Offset, Margin, math.max(Margin, Area.Y - TargetHeight * Text - Margin))
        if X ~= Position.X.Offset or Y ~= Position.Y.Offset then Frame.Position = UDim2.fromOffset(X, Y) end
    end
    local function SavePosition()
        local Area, Text = Window:GetArea(), PanelScale()
        local FreeX = math.max(Area.X - Width * Text - Margin * 2, 1)
        local FreeY = math.max(Area.Y - TargetHeight * Text - Margin * 2, 1)
        local Position = Frame.Position
        Window.Save:Save("_opt_ActivePanel", {
            x = math.clamp((Position.X.Offset - Margin) / FreeX, 0, 1),
            y = math.clamp((Position.Y.Offset - Margin) / FreeY, 0, 1),
        })
    end
    local function DefaultSpot(Wide: any, Height: number, Area: any)
        local Position = Window.Body.AbsolutePosition - Window.ScreenGui.AbsolutePosition
        local Size = Window.Body.AbsoluteSize
        if Size.X > 0 then
            if Position.X + Size.X + 12 + Wide <= Area.X - Margin then
                return Position.X + Size.X + 12, math.max(Position.Y + 8, Margin), false
            elseif Position.X - 12 - Wide >= Margin then
                return Position.X - 12 - Wide, math.max(Position.Y + 8, Margin), false
            end
        end
        return Area.X - Wide - 16, Area.Y - Height - 16, true
    end
    local function StartPosition()
        local Area, Text = Window:GetArea(), PanelScale()
        local Wide, Height = Width * Text, TargetHeight * Text
        local Saved = Window.Save:Get("_opt_ActivePanel", nil)
        local X, Y
        if type(Saved) == "table" and tonumber(Saved.x) and tonumber(Saved.y) then
            X = Margin + math.clamp(Saved.x, 0, 1) * math.max(Area.X - Wide - Margin * 2, 0)
            Y = Margin + math.clamp(Saved.y, 0, 1) * math.max(Area.Y - Height - Margin * 2, 0)
            AnchorBottom = false
        else
            X, Y, AnchorBottom = DefaultSpot(Wide, Height, Area)
        end
        Frame.Position = UDim2.fromOffset(math.floor(X), math.floor(Y))
        Clamp()
    end
    local Refresh
    local function Build()
        if Built then return end
        Built = true
        local Palette = Window:Theme()
        Frame = New("Frame", {
            Name = "ActivePanel", BackgroundColor3 = Palette.Card, BorderSizePixel = 0, Active = true, Visible = false,
            Size = UDim2.fromOffset(Width, TargetHeight), ZIndex = 30, ClipsDescendants = true,
            Children = { Corner(Radius.Card), Stroke(Palette.Line, 0.3, 1) },
        }, Window.ScreenGui)
        Kit.Tone(Frame, Palette.CardLit, Palette.Card, 90)
        Scale = New("UIScale", { Scale = PanelScale() }, Frame)
        Header = New("Frame", {
            Name = "Header", BackgroundTransparency = 1, Active = true, Size = UDim2.new(1, 0, 0, Head), ZIndex = 31,
        }, Frame)
        local TitleRow = New("Frame", {
            Name = "TitleRow", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -52, 1, 0),
            ZIndex = 31,
            Children = {
                New("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
                    SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8),
                }),
            },
        }, Header)
        Kit.Icon(TitleRow, Kit.Icons.grip, 16, Palette.Mute, { Name = "Grip", LayoutOrder = 1, ZIndex = 32 })
        Kit.Text(Window, "Active Functions", "Head", {
            Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextSize = 15, LayoutOrder = 2, ZIndex = 32,
            Parent = TitleRow,
        })
        local _, Label = Kit.Badge(Window, TitleRow, "0", { Name = "CountChip", Order = 3, ZIndex = 32, Size = UDim2.fromOffset(28, 18) })
        CountLabel = Label
        local Close = New("TextButton", {
            Name = "PanelClose", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -10, 0, Head / 2), Size = UDim2.fromOffset(28, 28), ZIndex = 33, Children = { Corner(0, 1) },
        }, Header)
        Kit.Icon(Close, Kit.Icons.close, 14, Palette.Mute, {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 34,
        })
        Close.Activated:Connect(function() Panel.Close() end)
        List = New("ScrollingFrame", {
            Name = "List", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, Head), Size = UDim2.new(1, -16, 0, EmptyHeight),
            CanvasSize = UDim2.new(), ScrollBarThickness = 2, ScrollBarImageColor3 = Palette.Line, ScrollingDirection = Enum.ScrollingDirection.Y,
            ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 31,
            Children = { Helpers.ListLayout(Gap, false, Enum.HorizontalAlignment.Center) },
        }, Frame)
        Empty = Kit.Text(Window, "Nothing is running. Switch on a toggle and it shows up here.", "Cap", {
            Name = "EmptyState", Position = UDim2.fromOffset(24, Head), Size = UDim2.new(1, -48, 0, EmptyHeight), Wrapped = true,
            Align = Enum.TextXAlignment.Center, VAlign = Enum.TextYAlignment.Center, ZIndex = 32, Parent = Frame,
        })
        Footer = New("Frame", { Name = "Footer", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, Foot), ZIndex = 31 }, Frame)
        local OffAll = Kit.ActionButton(Window, Footer, "Turn all off", {
            Name = "TurnAllOff", Variant = "Soft", Width = Width - 16, Height = 32, ZIndex = 32,
        })
        OffAll.Position = UDim2.fromOffset(8, 4)
        OffAllButton = OffAll
        OffAll.Activated:Connect(function()
            Window:BumpAction()
            if EligibleCount(Running()) > 0 then Window:TurnAllOff() else Window:RestoreActive() end
            Refresh(false)
        end)
        Helpers.MakeDraggable(Header, Frame, Services.UserInputService, function(Signal, Callback: (...any) -> ...any) return Window:Bind(Signal, Callback) end, function()
            AnchorBottom = false
            Clamp()
            SaveToken +=  1
            local Token = SaveToken
            task.delay(0.4, function()
                if Token == SaveToken and Frame.Parent then SavePosition() end
            end)
        end)
        Window:Bind(Window.UIScale:GetPropertyChangedSignal("Scale"), function()
            Scale.Scale = PanelScale()
            Clamp()
        end)
        Window:Bind(Window.ScreenGui:GetPropertyChangedSignal("AbsoluteSize"), Clamp)
        table.insert(Window.ThemeHooks, function()
            if Open then Refresh(true) end
        end)
    end
    Refresh = function(Instant: boolean?)
        if not Built then return end
        for _, v in ipairs(Rows) do v:Destroy() end
        Rows = {}
        local Palette = Window:Theme()
        local Items = Running()
        CountLabel.Text = tostring(#Items)
        local Eligible = EligibleCount(Items)
        local Undo = Eligible == 0 and Window.TurnedOff ~= nil and #Window.TurnedOff > 0
        Empty.Visible = #Items == 0
        List.Visible = #Items > 0
        Footer.Visible = Eligible > 0 or Undo
        Window.TSet(OffAllButton, Undo and ("Restore " .. #Window.TurnedOff) or "Turn all off")
        for k, v in ipairs(Items) do
            local Line = Kit.Card(Window, List, {
                Button = true, Name = "ActiveRow", Height = Row, Order = k, Radius = Radius.Chip, Role = "Tile",
            })
            Kit.Text(Window, v.Title, "Small", {
                Name = "RowTitle", Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -56, 0, 17), Truncate = true, ZIndex = 3,
                Parent = Line,
            })
            local Entry = v.Entry
            Kit.Text(Window, Entry and ((Entry.tabTitle or "") .. " › " .. (Entry.menuTitle or "")) or "", "Cap", {
                Name = "RowWhere", Position = UDim2.fromOffset(12, 21), Size = UDim2.new(1, -56, 0, 14), Truncate = true, ZIndex = 3,
                Parent = Line,
            })
            local Off = New("TextButton", {
                Name = "RowOff", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(30, 30), ZIndex = 4, Children = { Corner(0, 1) },
            }, Line)
            Kit.Icon(Off, Kit.Icons.power, 15, Palette.Mute, {
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 4,
            })
            Off.Activated:Connect(function()
                Window:BumpAction()
                pcall(v.Set, false)
                Panel.Queue()
            end)
            Line.Activated:Connect(function()
                if not v.Entry then return end
                if not Window.UIVisible then Window:ToggleUI(true) end
                Window:NavigateToSearchEntry(v.Entry)
            end)
            Rows[#Rows + 1] = Line
        end
        local Shown = math.min(#Items, MaxRows)
        local ListHeight = #Items == 0 and EmptyHeight or (Shown * Row + (Shown - 1) * Gap)
        List.Size = UDim2.new(1, -16, 0, ListHeight)
        List.CanvasSize = UDim2.fromOffset(0, #Items == 0 and 0 or (#Items * Row + (#Items - 1) * Gap))
        Footer.Position = UDim2.fromOffset(0, Head + ListHeight + 4)
        TargetHeight = Head + ListHeight + 8 + ((Eligible > 0 or Undo) and Foot or 0)
        if Instant or not Open then
            Frame.Size = UDim2.fromOffset(Width, TargetHeight)
        else
            Motor.Tween(Frame, { Size = UDim2.fromOffset(Width, TargetHeight) }, 0.22, "Quint.Out")
            if AnchorBottom then
                local Area = Window:GetArea()
                local Y = math.max(Margin, Area.Y - TargetHeight * Scale.Scale - 16)
                Motor.Tween(Frame, { Position = UDim2.fromOffset(Frame.Position.X.Offset, math.floor(Y)) }, 0.22, "Quint.Out")
            end
        end
        Clamp()
    end
    function Panel.IsOpen()
        return Open
    end
    function Panel.Refresh()
        Refresh(false)
    end
    function Panel.Queue()
        if not Open or Queued then return end
        Queued = true
        task.defer(function()
            Queued = false
            if Open then Refresh(false) end
        end)
    end
    function Panel.Open(): boolean
        if Open then return true end
        Build()
        Open = true
        Scale.Scale = PanelScale()
        Refresh(true)
        StartPosition()
        Motor.CancelAll(Frame)
        Motor.CancelAll(Scale)
        local Goal, Base = Frame.Position, Scale.Scale
        Frame.Visible = true
        Frame.Position = Goal + UDim2.fromOffset(0, 12)
        Scale.Scale = Base * 0.9
        Motor.Tween(Scale, { Scale = Base }, 0.26, "Back.Out")
        Motor.Tween(Frame, { Position = Goal }, 0.3, "Quint.Out")
        Announce()
        return true
    end
    function Panel.Close(): boolean
        if not Open then return false end
        Open = false
        Motor.CancelAll(Frame)
        Motor.CancelAll(Scale)
        local Goal = Frame.Position
        Motor.Tween(Scale, { Scale = PanelScale() * 0.92 }, 0.16, "Quad.In")
        Motor.Tween(Frame, { Position = Goal + UDim2.fromOffset(0, 8) }, 0.16, "Quad.In", function()
            if Open or not Frame.Parent then return end
            Frame.Visible = false
            Frame.Position = Goal
            Scale.Scale = PanelScale()
        end)
        Announce()
        return true
    end
    function Panel.Toggle(Force: boolean)
        local Want = Force
        if Want == nil then Want = not Open end
        if Want then Panel.Open() else Panel.Close() end
        return Open
    end
    return Panel
end

return ActivePanel
