local Library = ...
local Helpers = Library.Helpers

local New = Helpers.New
local VirtualList = {}

local function ViewportHeight(Scroll: any)
    local Layout = Scroll:FindFirstChildOfClass("UIListLayout")
    local Pad = 0
    if Layout then
        Pad = Layout.Padding.Offset * 2
        if Layout.Padding.Scale > 0 then Pad += Layout.Padding.Scale * Scroll.AbsoluteSize.Y end
    end
    for _, v in ipairs(Scroll:GetChildren()) do
        if v:IsA("UIPadding") then
            Pad = Pad + v.PaddingTop.Offset + v.PaddingBottom.Offset
        end
    end
    local Scale = 1
    local Node = Scroll
    while Node do
        local Interface = Node:FindFirstChildOfClass("UIScale")
        if Interface and Interface.Scale > 0 then Scale *= Interface.Scale end
        Node = Node.Parent
    end
    return math.max(Scroll.AbsoluteSize.Y - Pad, 0) / math.max(Scale, 0.01)
end

function VirtualList.new(Scroll: any, Options: any)
    Options = Options or {}
    local ItemHeight = math.max(tonumber(Options.ItemHeight) or 38, 1)
    local Gap = math.max(tonumber(Options.Gap) or 0, 0)
    local Overscan = math.max(tonumber(Options.Overscan) or 2, 1)
    local Items, Count = {}, 0
    local Mounted, Pool = {}, {}
    local PadTop, PadBottom = 0, 0
    local Queued = false
    local Handle = { OnMount = function() end }
    local Padding
    for _, v in ipairs(Scroll:GetChildren()) do
        if v:IsA("UIPadding") then Padding = v break end
    end
    if Padding then
        PadTop = Padding.PaddingTop.Offset
        PadBottom = Padding.PaddingBottom.Offset
        Padding.PaddingTop = UDim.new(0, 0)
        Padding.PaddingBottom = UDim.new(0, 0)
    end
    local function ContentHeight()
        if Count <= 0 then return 0 end
        return PadTop + Count * ItemHeight + math.max(Count - 1, 0) * Gap + PadBottom
    end
    local function Release(View: any)
        View.Host.Visible = false
        View.Host.LayoutOrder = 0
        View.Item = nil
        View.Key = nil
        View.Index = nil
        table.insert(Pool, View)
    end
    local function Create()
        local Host = New("Frame", {
            Name = "VRow", BackgroundTransparency = 1, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, ItemHeight), Visible = false, ZIndex = 3,
        }, Scroll)
        Host:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            local Want = Host.AbsoluteSize.Y
            if Want > 1 and math.abs(Want - ItemHeight) > 0.5 then ItemHeight = Want end
        end)
        return { Host = Host }
    end
    local function Mount(View: any, Index: number)
        local Item = Items[Index]
        View.Item = Item
        View.Key = Item
        View.Index = Index
        View.Host.LayoutOrder = Index
        View.Host.Visible = true
        pcall(Options.Render, Item, View.Host, Index)
        pcall(Handle.OnMount, Item, View.Host, Index)
    end
    local function Sync()
        if Count <= 0 then
            for _, v in ipairs(Mounted) do Release(v) end
            Mounted = {}
            Scroll.CanvasSize = UDim2.new()
            return
        end
        local ViewHeight = ViewportHeight(Scroll)
        if ViewHeight < ItemHeight then ViewHeight = ItemHeight * 4 end
        local MaxScroll = math.max(ContentHeight() - ViewHeight, 0)
        local Top = math.clamp(Scroll.CanvasPosition.Y, 0, MaxScroll)
        local Pitch = ItemHeight + Gap
        local First = math.floor(math.max(Top - PadTop, 0) / Pitch) - Overscan
        local Last = math.ceil((math.max(Top - PadTop, 0) + ViewHeight) / Pitch) + Overscan
        First = math.clamp(First, 1, Count)
        Last = math.clamp(Last, First, Count)
        local Lookup = {}
        for _, v in ipairs(Mounted) do Lookup[v.Key] = v end
        local NextMounted = {}
        for i = First, Last do
            local Key = Items[i]
            local View = Lookup[Key]
            if View then
                Lookup[Key] = nil
                if View.Index ~= i then
                    View.Index = i
                    View.Host.LayoutOrder = i
                    pcall(Handle.OnMount, Key, View.Host, i)
                end
            else
                View = table.remove(Pool) or Create()
                Mount(View, i)
            end
            NextMounted[#NextMounted + 1] = View
        end
        for _, v in pairs(Lookup) do Release(v) end
        Mounted = NextMounted
        Scroll.CanvasSize = UDim2.fromOffset(0, ContentHeight())
    end
    local function RequestSync()
        if Queued then return end
        Queued = true
        task.defer(function()
            Queued = false
            Sync()
        end)
    end
    Scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(RequestSync)
    Scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(RequestSync)
    function Handle.SetItems(List: any)
        Items = List or {}
        Count = #Items
        for _, v in ipairs(Mounted) do Release(v) end
        Mounted = {}
        Sync()
        task.defer(function()
            if #Mounted == 0 or Count > 0 then RequestSync() end
        end)
    end
    function Handle.Refresh()
        for _, v in ipairs(Mounted) do
            if v.Item ~= nil then pcall(Options.Render, v.Item, v.Host, v.Index) end
        end
    end
    function Handle.ScrollToIndex(Index: any, Center: any)
        if Count <= 0 then return end
        Index = math.clamp(tonumber(Index) or 1, 1, Count)
        local ViewHeight = ViewportHeight(Scroll)
        local RowTop = PadTop + (Index - 1) * (ItemHeight + Gap)
        local Target = Center and (RowTop - (ViewHeight - ItemHeight) / 2) or RowTop
        local MaxScroll = math.max(ContentHeight() - ViewHeight, 0)
        Scroll.CanvasPosition = Vector2.new(0, math.clamp(Target, 0, MaxScroll))
        RequestSync()
    end
    function Handle.Count() return Count end
    function Handle.ItemHeight() return ItemHeight end
    function Handle.Destroy()
        for _, v in ipairs(Mounted) do
            if v.Host.Parent then v.Host:Destroy() end
        end
        for _, v in ipairs(Pool) do
            if v.Host.Parent then v.Host:Destroy() end
        end
        Mounted, Pool = {}, {}
        Scroll:Destroy()
    end
    return Handle
end

return VirtualList
