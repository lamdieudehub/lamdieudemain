local Library = ...
local Services = Library.Services
local Motor = Library.Motor
local Theme = Library.Theme
local Helpers = Library.Helpers
local Kit = Library.Kit
local Ayaha = Library.Ayaha
local Flags = Library.Flags

local New, Corner = Helpers.New, Helpers.Corner
local Radius = Theme.Radius
local White = Color3.new(1, 1, 1)
local Home = {}

local function Mask(Text: string?)
    if not Text or Text == "" then return "User***" end
    local Length = #Text
    if Length <= 2 then return string.sub(Text, 1, 1) .. "*" end
    if Length <= 4 then return string.sub(Text, 1, 1) .. string.rep("*", Length - 2) .. string.sub(Text, -1) end
    local Parts = {}
    for i = 1, Length do
        if i == 3 or (i >= 6 and i < Length) then Parts[#Parts + 1] = "*" else Parts[#Parts + 1] = string.sub(Text, i, i) end
    end
    return table.concat(Parts)
end

local function EscapeRich(Text: any)
    return (tostring(Text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function PlaytimeText(Seconds: number): string
    Seconds = math.max(0, math.floor(Seconds))
    local Hours, Minutes = math.floor(Seconds / 3600), math.floor((Seconds % 3600) / 60)
    if Hours > 0 then return string.format("%dh %02dm", Hours, Minutes) end
    if Minutes > 0 then return string.format("%dm", Minutes) end
    return string.format("%ds", Seconds % 60)
end

local function SessionText(Seconds: number): string
    Seconds = math.max(0, math.floor(Seconds))
    local Hours = math.floor(Seconds / 3600)
    if Hours > 0 then
        return string.format("%dh %02dm", Hours, math.floor((Seconds % 3600) / 60))
    end
    return string.format("%dm %02ds", math.floor(Seconds / 60), Seconds % 60)
end

local PinHint = "Hover or tap a control and press its pin, or right-click it, to pin it here."
local Bullets = "••••••••"

local DefaultLinks = {
    { Name = "Discord", Text = "Join Server", Url = "https://discord.gg/z5DmYyp7m", Icon = "discord" },
}

local function LinkIcon(Link: any)
    local Ref = Link.Icon
    if Ref == nil then
        local Brand = Kit.Brand(Link.Name)
        if Brand then return Brand.Icon, true end
        return Kit.Icons.link, false
    end
    if type(Ref) == "string" then
        local Brand = Kit.Brand(Ref)
        if Brand then return Brand.Icon, true end
        if Kit.Icons[Ref] then return Kit.Icons[Ref], Link.Tint == false end
    end
    if type(Ref) == "number" or (type(Ref) == "string" and Ref:match("^%d+$")) then Ref = "rbxassetid://" .. Ref end
    if typeof(Link.Tint) == "Color3" then return Ref, false, Link.Tint end
    return Ref, Link.Tint ~= true
end

function Home:SetupCards(Window: any, Page: any)
    local function Make(Name: string, Options: { [string]: any }?)
        Options = Options or {}
        Options.Name = Name
        Options.Tone = Options.Tone or { "CardLit", "Card", 90 }
        return Kit.Card(Window, Page, Options)
    end
    local Targets = {}
    local function Place(Frame: GuiObject, X: any, Y: any, Width: any, Height: number)
        Motor.CancelAll(Frame)
        Targets[Frame] = UDim2.fromOffset(X, Y)
        Frame.Position = Targets[Frame]
        Frame.Size = UDim2.fromOffset(Width, Height)
    end
    local function Header(Parent: Instance, Icon: any, Text: string)
        Kit.Icon(Parent, Icon, 16, Window:Theme().AccentLight, { Position = UDim2.fromOffset(16, 14), ZIndex = 3 })
        return Kit.Text(Window, Text, "Head", {
            Position = UDim2.fromOffset(40, 12), Size = UDim2.new(1, -56, 0, 20), TextSize = 15, Truncate = true,
            ZIndex = 3, Parent = Parent,
        })
    end
    return Make, Targets, Place, Header
end

function Home:SetupAvatars(Window: any, Config: any, Player: any, Palette: any, NameSource: any, Avatars: any, Thumbs: any)
    local function InitialsOf(Name: any): string
        local Text = tostring(Name or "")
        if Text:find("*", 1, true) then return "" end
        local First, Last = Text:match("(%a)%w*%s+(%a)"), nil
        if not First then
            First = Text:match("^(%a)") or ""
            Last = ""
        end
        return string.upper(First .. (Last or ""))
    end
    local function PaintAvatar(Entry: any)
        local Image = Entry.img
        local Url = Thumbs[Entry.kind]
        if Url then
            Image.Image, Image.ImageColor3 = Url, White
            Image.ScaleType = Entry.kind == "head" and Enum.ScaleType.Crop or Enum.ScaleType.Fit
            if Entry.initials then Entry.initials.Visible = false end
        else
            Image.Image, Image.ImageColor3, Image.ScaleType = Kit.Icons.user, Window:Theme().AccentLight, Enum.ScaleType.Fit
            if Entry.initials then
                Entry.initials.Text = InitialsOf(NameSource)
                Entry.initials.Visible = true
            end
        end
    end
    local function NewAvatar(Parent: Instance, Name: string, Kind: string, Options: { [string]: any })
        local Image = New("ImageLabel", {
            Name = Name, BackgroundColor3 = Kind == "head" and Palette.Well or White,
            BackgroundTransparency = Kind == "head" and 0 or 1, BorderSizePixel = 0, AnchorPoint = Options.Anchor,
            Position = Options.Position, Size = Options.Size, ZIndex = Options.ZIndex or 3,
            Children = Kind == "head" and { Corner(0, 1) } or nil,
        }, Parent)
        local Entry = { img = Image, kind = Kind }
        if Kind == "head" then
            Entry.initials = Kit.Plain(Window, "", "Title", {
                Name = "Initials", Position = UDim2.fromOffset(0, -2), Size = UDim2.new(1, 0, 1, 0),
                Align = Enum.TextXAlignment.Center, VAlign = Enum.TextYAlignment.Center,
                TextSize = 20, ZIndex = (Options.ZIndex or 3) + 1, Parent = Image, Visible = false,
            })
        end
        Avatars[#Avatars + 1] = Entry
        PaintAvatar(Entry)
        return Image
    end
    if not Config.MaskIdentity and Player and Player.UserId then
        task.spawn(function()
            local function Fetch(Kind: string, ThumbType: any, Size: any): boolean
                local Passed, Url = pcall(function() return Services.Players:GetUserThumbnailAsync(Player.UserId, ThumbType, Size) end)
                if Passed and type(Url) == "string" and Url ~= "" then Thumbs[Kind] = Url return true end
                return false
            end
            for i = 1, 4 do
                if Fetch("head", Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150) then break end
                task.wait(i * 0.6)
            end
            for _, v in ipairs(Avatars) do
                if v.img.Parent then PaintAvatar(v) end
            end
        end)
    end
    return PaintAvatar, NewAvatar
end

function Home:BuildPlayerName(Window: any, Palette: any, RawName: any, Header: any, NewAvatar: any, Info: any)
    Header(Info, Kit.Icons.user, "Player Info").Size = UDim2.new(1, -92, 0, 20)
    local PlayerAvatar = NewAvatar(Info, "Avatar", "head", { Position = UDim2.fromOffset(16, 50), Size = UDim2.fromOffset(58, 58) })
    Window.PlayerAvatarImage = PlayerAvatar
    PlayerAvatar.Visible = not Window.Lite
    local Rail = 88
    local NameLabel = Kit.Plain(Window, RawName, "Title", {
        Name = "PlayerName", Position = UDim2.fromOffset(Rail, 54), Size = UDim2.new(1, -(Rail + 16), 0, 20),
        Truncate = true, ZIndex = 3, Parent = Info,
    })
    Window.UpdateLiteProfile = function(Performance: boolean?)
        if PlayerAvatar and PlayerAvatar.Parent then PlayerAvatar.Visible = not Performance end
        if NameLabel and NameLabel.Parent then
            NameLabel.Position = Performance and UDim2.fromOffset(16, 54) or UDim2.fromOffset(Rail, 54)
            NameLabel.Size = Performance and UDim2.new(1, -32, 0, 20) or UDim2.new(1, -(Rail + 16), 0, 20)
        end
    end
    Window.UpdateLiteProfile(Window.Lite == true)
    local ActionY = 78
    local Eye = New("TextButton", {
        Name = "NameToggle", BackgroundColor3 = Palette.Tile, BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, ActionY), Size = UDim2.fromOffset(24, 24), ZIndex = 4,
        Children = { Corner(Radius.Chip) },
    }, Info)
    return Rail, NameLabel, ActionY, Eye
end

function Home:BuildCopyName(Window: any, Player: any, Palette: any, TrueName: any, Info: any, ActionY: any)
    local CopyName = New("TextButton", {
        Name = "CopyName", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -46, 0, ActionY), Size = UDim2.fromOffset(24, 24), ZIndex = 4,
        Children = { Corner(Radius.Chip) },
    }, Info)
    local CopyNameIcon = Kit.Icon(CopyName, Kit.Icons.copy, 14, Palette.Mute, {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 5,
    })
    local CopyToken = 0
    CopyName.Activated:Connect(function()
        Window:BumpAction()
        local Text = tostring((Player and Player.Name) or TrueName or "")
        if Text == "" then return end
        local Passed = pcall(function() (setclipboard or toclipboard)(Text) end)
        CopyNameIcon.Image = Passed and Kit.Icons.checkCircle or Kit.Icons.close
        CopyNameIcon.ImageColor3 = Passed and Window:Theme().Good or Window:Theme().Bad
        CopyToken += 1
        local Token = CopyToken
        task.delay(1.2, function()
            if Token == CopyToken and CopyNameIcon.Parent then
                CopyNameIcon.Image = Kit.Icons.copy
                CopyNameIcon.ImageColor3 = Window:Theme().Mute
            end
        end)
        Window.Library:Notify({
            Title = "Username",
            Description = Passed and "Copied to clipboard!" or "Could not copy the username.",
        }, { Time = 2 })
    end)
end

function Home:BuildPlayerActions(Window: any, Config: any, Palette: any, Info: any, Rail: any, ActionY: any)
    local ActionHeight = 24
    local CursorY = ActionY + ActionHeight + 4
    local DeclaredTier = type(Config.Tier) == "string" and Config.Tier ~= "" and Config.Tier or nil
    local TierIcon, TierLabel
    if DeclaredTier then
        TierIcon = Kit.Icon(Info, Kit.Icons.crown, 14, Palette.Warn, { Position = UDim2.fromOffset(Rail, CursorY + 2), ZIndex = 3 })
        TierLabel = Kit.Plain(Window, DeclaredTier, "Tag", {
            Position = UDim2.fromOffset(Rail + 19, CursorY), Size = UDim2.new(1, -(Rail + 35), 0, 18), ZIndex = 3, Parent = Info,
        })
        CursorY += 22
    end
    New("Frame", {
        Name = "Rule", BackgroundColor3 = Palette.Line, BorderSizePixel = 0, BackgroundTransparency = 0.35,
        Position = UDim2.fromOffset(16, CursorY + 6), Size = UDim2.new(1, -32, 0, 1), ZIndex = 2, Parent = Info,
    })
    local StatTop = CursorY + 20
    local function StatRow(Index: number, Icon: any, Label: TextLabel)
        local Y = StatTop + (Index - 1) * 36
        Kit.Icon(Info, Icon, 14, Palette.AccentLight, { Position = UDim2.fromOffset(16, Y + 3), ZIndex = 3 })
        Kit.Text(Window, Label, "Sub", {
            Position = UDim2.fromOffset(40, Y), Size = UDim2.new(1, -112, 0, 20), Truncate = true, ZIndex = 3, Parent = Info,
        })
        return Kit.Plain(Window, "", "Small", {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, Y), Size = UDim2.fromOffset(88, 20),
            Align = Enum.TextXAlignment.Right, ZIndex = 3, Parent = Info,
        })
    end
    local PlaytimeVal = StatRow(1, Kit.Icons.clock, "Playtime")
    local SessionVal = StatRow(2, Kit.Icons.activity, "Session")
    local function RefreshIdentity()
        local Colors = Window:Theme()
        if TierLabel then
            TierLabel.TextColor3, TierIcon.ImageColor3 = Colors.Warn, Colors.Warn
        end
        PlaytimeVal.TextColor3, SessionVal.TextColor3 = Colors.Text, Colors.Text
    end
    return PlaytimeVal, SessionVal, RefreshIdentity
end

function Home:BuildCreditsCard(Window: any, Config: any, Palette: any, LeftWidth: any, Header: any, Credits: any)
    Header(Credits, Kit.Icons.users, "Credits")
    local Developer = (type(Config.Credits) == "table" and type(Config.Credits.Note) == "string")
        and Config.Credits.Note or "Developed by Sở Tân Điếu"
    local Links = Config.Links
    if Links == nil then
        Links = DefaultLinks
    elseif type(Links) ~= "table" or #Links == 0 then
        Links = {}
        for k, v in ipairs(Config.Credits or {}) do
            if k > 2 then break end
            Links[#Links + 1] = { Name = v.Name, Text = v.Role, Url = v.Url, Icon = k == 1 and "chat" or "music" }
        end
        if #Links == 0 then Links[1] = { Name = Window.Title, Text = Window.Subtitle, Icon = "crown" } end
    end
    local ThemedLabels = {}
    local MaxLinks = 3
    for i = 1, math.min(#Links, MaxLinks) do
        local Link = Links[i]
        local Tile = Kit.Card(Window, Credits, {
            Button = true, Name = "LinkTile", Role = "Tile", Radius = Radius.Tile,
            Position = UDim2.fromOffset(12, 46 + (i - 1) * 62), Size = UDim2.fromOffset(LeftWidth - 24, 54),
        })
        local Icon, Natural, Tint = LinkIcon(Link)
        Kit.IconTile(Window, Tile, Icon, 36, {
            Anchor = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Radius = Radius.Chip, Natural = Natural, Color = Tint,
            Fill = not Natural and Palette.Well or nil,
        })
        Kit.Plain(Window, Link.Name or "Link", "Head", {
            Position = UDim2.fromOffset(56, 9), Size = UDim2.new(1, -66, 0, 18), Truncate = true, ZIndex = 3, Parent = Tile,
        })
        local SubLine = Kit.Text(Window, Link.Text or "", "Cap", {
            Position = UDim2.fromOffset(56, 29), Size = UDim2.new(1, -84, 0, 16), Truncate = true, ZIndex = 3, Parent = Tile,
        })
        SubLine.TextColor3 = Window:Theme().SubText
        ThemedLabels[#ThemedLabels + 1] = { Label = SubLine, Color = "SubText" }
        local CopyGlyph = Kit.Icon(Tile, Kit.Icons.copy, 14, Window:Theme().Mute, {
            Name = "CopyGlyph", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
            ZIndex = 4,
        })
        ThemedLabels[#ThemedLabels + 1] = { Glyph = CopyGlyph, Color = "Mute" }
        local Url = Link.Url or Link.Link
        local ConfirmToken = 0
        Tile.Activated:Connect(function()
            Window:BumpAction()
            if not (Url and Url ~= "") then return end
            local Passed = pcall(function() (setclipboard or toclipboard)(Url) end)
            CopyGlyph.Image = Passed and Kit.Icons.checkCircle or Kit.Icons.close
            CopyGlyph.ImageColor3 = Passed and Window:Theme().Good or Window:Theme().Bad
            ConfirmToken += 1
            local Token = ConfirmToken
            task.delay(1.2, function()
                if Token == ConfirmToken and CopyGlyph.Parent then
                    CopyGlyph.Image = Kit.Icons.copy
                    CopyGlyph.ImageColor3 = Window:Theme().Mute
                end
            end)
            Window.Library:Notify({
                Title = Link.Name or "Link",
                Description = Passed and "Link copied to clipboard!" or "Could not copy the link.",
            }, { Time = 2 })
        end)
    end
    local Footer = Kit.Text(Window, tostring(Developer), "Cap", {
        Position = UDim2.fromOffset(12, 184), Size = UDim2.new(1, -24, 0, 16),
        Align = Enum.TextXAlignment.Left, Truncate = true, ZIndex = 3, Parent = Credits,
        TextSize = 11,
    })
    Footer.TextColor3 = Window:Theme().Mute
    ThemedLabels[#ThemedLabels + 1] = { Label = Footer, Color = "Mute" }
    table.insert(Window.ThemeHooks, function()
        local Next = Window:Theme()
        for _, v in ipairs(ThemedLabels) do
            local Color = Next[v.Color]
            if v.Label then v.Label.TextColor3 = Color end
            if v.Glyph and v.Glyph.Image == Kit.Icons.copy then v.Glyph.ImageColor3 = Color end
        end
    end)
end

function Home:BuildBanner(Hero: any)
    local BannerStrip
    do
        local OkGroup, Group = pcall(function()
            return New("CanvasGroup", {
                Name = "HeroBanner", BackgroundTransparency = 1, BorderSizePixel = 0,
                Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 1,
            }, Hero)
        end)
        if OkGroup and Group then
            BannerStrip = Group
        else
            BannerStrip = New("Frame", {
                Name = "HeroBanner", BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true,
                Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 1,
            }, Hero)
        end
        New("UICorner", { CornerRadius = UDim.new(0, Radius.Card) }, BannerStrip)
    end
    local BannerImage = New("ImageLabel", {
        Name = "Art", BackgroundTransparency = 1, Image = "", ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromScale(1, 1), ZIndex = 1,
    }, BannerStrip)
    pcall(function() BannerImage.ResampleMode = Enum.ResampleMode.Render end)
    local function FitArt()
    end
    local BannerScrim = New("Frame", {
        Name = "Scrim", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
        BackgroundTransparency = 0.28, Size = UDim2.fromScale(1, 1), ZIndex = 2,
    }, BannerStrip)
    New("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(0.34, 0),
            NumberSequenceKeypoint.new(0.5, 0.55),
            NumberSequenceKeypoint.new(0.66, 0.92),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, BannerScrim)
    local BannerBottom = New("Frame", {
        Name = "Fade", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
        BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, 40), ZIndex = 2,
    }, BannerStrip)
    New("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(1, 0.45),
        }),
    }, BannerBottom)
    local BannerTop = New("Frame", {
        Name = "FadeTop", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), ZIndex = 2,
    }, BannerStrip)
    New("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.45),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, BannerTop)
    return BannerStrip, BannerImage, FitArt
end

function Home:SetupBanner(HeroConfigBanner: any, BannerSetting: any, BannerStrip: any, BannerImage: any, FitArt: any)
    local function BannerIdFor(Value: any)
        if type(Value) == "number" then return "rbxassetid://" .. tostring(Value) end
        if type(Value) ~= "string" or Value == "" then return nil end
        if Value:find("^rbxassetid://") or Value:find("^rbxasset://") or Value:find("^http") then return Value end
        if Value:find("^%d+$") then return "rbxassetid://" .. Value end
        return nil
    end
    local function ShowBanner(Id: any)
        if not Id or not BannerStrip.Parent then return end
        BannerImage.Image = Id
        BannerImage.ImageTransparency = BannerSetting == "solid" and 0 or 0.45
        BannerStrip.Visible = true
        FitArt()
        if Motor and Motor.Tween then
            Motor.Tween(BannerImage, { ImageTransparency = BannerSetting == "solid" and 0 or 0.45 }, 0.3, "Quad.Out")
        end
    end
    local function HideBanner()
        BannerImage.ImageTransparency = 1
        BannerStrip.Visible = false
    end
    local function HttpGetJson(Url: string)
        local Attempts = {
            function() return game:HttpGet(Url) end,
            function()
                local Response = Services.HttpService:RequestAsync({
                    Url = Url, Method = "GET", Headers = { ["Accept"] = "application/json" },
                })
                if type(Response) == "table" and Response.Success then return Response.Body end
                return nil
            end,
            function()
                local Environment
                pcall(function() Environment = getgenv and getgenv() or nil end)
                local Callback = (Environment and (Environment.request or Environment.http_request)) or request or http_request or (syn and syn.request)
                if type(Callback) ~= "function" then return nil end
                local Red = Callback({ Url = Url, Method = "GET" })
                if type(Red) == "table" then return Red.Body or Red.body end
                return nil
            end,
        }
        for _, v in ipairs(Attempts) do
            local Passed, Body = pcall(v)
            if Passed and type(Body) == "string" and Body ~= "" then return Body end
        end
        return nil
    end
    local function GameIconThumb()
        local Universe = tonumber(game.GameId) or 0
        if Universe <= 0 then return nil end
        return string.format("rbxthumb://type=GameIcon&id=%d&w=512&h=512", Universe)
    end
    local function ThumbnailsApiIcon()
        local Universe = tonumber(game.GameId) or 0
        if Universe <= 0 then return nil end
        local Url = string.format(
            "https://thumbnails.roblox.com/v1/games/icons?universeIds=%d&size=512x512&format=Png&isCircular=false",
            Universe)
        local Body = HttpGetJson(Url)
        if not Body then return nil end
        local Passed, Decoded = pcall(function() return Services.HttpService:JSONDecode(Body) end)
        if not Passed or type(Decoded) ~= "table" or type(Decoded.data) ~= "table" then return nil end
        local First = Decoded.data[1]
        if type(First) == "table" and type(First.imageUrl) == "string" and First.imageUrl ~= "" then
            return First.imageUrl
        end
        return nil
    end
    local function PlaceIconId()
        local Passed, Info = pcall(function()
            return Services.MarketplaceService:GetProductInfo(game.PlaceId)
        end)
        if Passed and type(Info) == "table" then
            local Id = tonumber(Info.IconImageAssetId)
            if Id and Id > 0 then return "rbxassetid://" .. tostring(Id) end
        end
        return nil
    end
    local HeroBannerWanted = BannerSetting ~= false and BannerSetting ~= "off"
    if HeroBannerWanted then
        task.spawn(function()
            local Id = BannerIdFor(HeroConfigBanner.Image)
            if Id then
                ShowBanner(Id)
                return
            end
            Id = GameIconThumb() or ThumbnailsApiIcon() or PlaceIconId()
            if Id then ShowBanner(Id) else HideBanner() end
        end)
    end

end

function Home:BuildHeroText(Window: any, Config: any, Hero: any, HeroTitle: any)
    local HeroHead, HeroFace
    if type(HeroTitle) == "string" and HeroTitle ~= "" then
        HeroHead = Kit.Plain(Window, "", "Hero", {
            Name = "HeroTitle", Position = UDim2.fromOffset(22, 8), Size = UDim2.new(1, -230, 0, 32), TextScaled = true, Rich = true,
            ZIndex = 3, Parent = Hero, Children = { New("UITextSizeConstraint", { MaxTextSize = 30, MinTextSize = 14 }) },
        })
        HeroFace = Config.HeroFont ~= false and Ayaha.Fits(HeroTitle) and Ayaha.Face(Window.RootFolder or (Window.Library and Window.Library.RootFolder) or (Window.Save and Window.Save.FolderName)) or nil
        if HeroFace then
            HeroHead.FontFace = HeroFace
            Helpers.KeepFont[HeroHead] = true
            HeroHead.Position = UDim2.fromOffset(22, 0)
            HeroHead.Size = UDim2.new(1, -230, 0, 48)
            HeroHead:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 46
        end
    end
    local HeroHeadHeight, Nudge = HeroFace and 48 or 32, HeroFace and 4 or 0
    local function HeroLine(Y: any, Text: string, Rich: boolean?)
        return (Rich and Kit.Plain or Kit.Text)(Window, Text, "Title", {
            Position = UDim2.fromOffset(22, Y), Size = UDim2.new(1, -230, 0, 19), TextScaled = true, Rich = Rich,
            ZIndex = 3, Parent = Hero, Children = { New("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 12 }) },
        })
    end
    return HeroHead, HeroHeadHeight, Nudge, HeroLine
end

function Home:BuildHeroAvatar(Window: any, Thumbs: any, PaintAvatar: any, NewAvatar: any, Stage: any)
    local Bust = NewAvatar(Stage, "HeroAvatar", "bust", {
        Anchor = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 6), Size = UDim2.fromOffset(116, 116), ZIndex = 3,
    })
    task.spawn(function()
        local function LoadBust()
            do return "rbxassetid://101774616593808" end
            local Folder = Window.RootFolder or (Window.Library and Window.Library.RootFolder) or "Sở Tân Điếu"
            local Directory = Folder .. "/Assets"
            local Path = Directory .. "/Sở Tân Điếu Avatar.png"
            local Environment = getgenv and getgenv()
            local Resolver = getcustomasset or (Environment and Environment.getcustomasset) or getsynasset or (Environment and Environment.getsynasset)
            if type(Resolver) ~= "function" or type(writefile) ~= "function" then return nil end
            local function FetchText(Url: string)
                local Fetched, Body = pcall(function() return game:HttpGet(Url) end)
                if Fetched and type(Body) == "string" and Body ~= "" then return Body end
                local RequestCallback = (syn and syn.request) or http_request or (http and http.request) or request or httprequest
                    or (Environment and Environment.request) or (Environment and Environment.http_request) or (Environment and Environment.httprequest)
                if type(RequestCallback) ~= "function" then return nil end
                local RequestOk, Response = pcall(RequestCallback, { Url = Url, Method = "GET" })
                if RequestOk and type(Response) == "table" and (not Response.StatusCode or Response.StatusCode == 200) then
                    return Response.Body
                end
                return nil
            end
            local CommitUrl = "https://raw.githubusercontent.com/lamdieudehub/LamDieuDemain/refs/heads/main/"
            local CommitBody = FetchText(CommitUrl)
            local LatestCommit
            if CommitBody then
                local DecodedOk, Commits = pcall(function() return Services.HttpService:JSONDecode(CommitBody) end)
                if DecodedOk and type(Commits) == "table" and type(Commits[1]) == "table" then
                    LatestCommit = Commits[1].sha
                end
            end
            local AssetPath = LatestCommit and Directory .. "/Sở Tân Điếu Avatar-" .. LatestCommit .. ".png" or Path
            local HasAvatar = type(isfile) == "function" and isfile(AssetPath)
            if not HasAvatar then
                local Url = "https://raw.githubusercontent.com/lamdieudehub/LamDieuDemain/refs/heads/main/" .. tostring(os.time())
                local Body = FetchText(Url)
                if type(Body) == "string" and Body:sub(1, 8) == "\137PNG\r\n\26\n" then
                    if type(isfolder) == "function" and type(makefolder) == "function" then
                        if not isfolder(Folder) then makefolder(Folder) end
                        if not isfolder(Directory) then makefolder(Directory) end
                    end
                    writefile(AssetPath, Body)
                    if LatestCommit then writefile(Path, Body) end
                elseif type(isfile) ~= "function" or not isfile(Path) then
                    return nil
                else
                    AssetPath = Path
                end
            end
            return Resolver(AssetPath)
        end
        local Asset
        for i = 1, 3 do
            local Passed, Result = pcall(LoadBust)
            if Passed and type(Result) == "string" and Result ~= "" then Asset = Result break end
            if i < 3 then task.wait(i * 0.8) end
        end
        if type(Asset) == "string" and Bust.Parent then
            Thumbs.bust = Asset
            PaintAvatar({ img = Bust, kind = "bust" })
        end
    end)
    local Follow = { x = 0, y = 0, tx = 0, ty = 0 }
    local FollowConn
    local function ApplyFollow()
        Bust.Position = UDim2.new(0.5, Follow.x * 11, 1, 6 + Follow.y * 5)
        Bust.Rotation = Follow.x * 6
    end
    local function StopFollow()
        if FollowConn then
            FollowConn:Disconnect()
            FollowConn = nil
        end
    end
    local function StepFollow(Delta: number)
        local First = 1 - math.exp(-math.min(Delta, 0.1) * 12)
        Follow.x += ((Follow.tx - Follow.x) * First)
        Follow.y += ((Follow.ty - Follow.y) * First)
        if math.abs(Follow.tx - Follow.x) < 0.002 and math.abs(Follow.ty - Follow.y) < 0.002 then
            Follow.x, Follow.y = Follow.tx, Follow.ty
            StopFollow()
        end
        ApplyFollow()
    end
    local function Aim(TargetX: number, TargetY: number)
        Follow.tx, Follow.ty = TargetX, TargetY
        if not FollowConn then FollowConn = Services.RunService.RenderStepped:Connect(StepFollow) end
    end
    local function ResetFollow()
        StopFollow()
        Follow.x, Follow.y, Follow.tx, Follow.ty = 0, 0, 0, 0
        ApplyFollow()
    end
    return Follow, Aim, ResetFollow
end

function Home:BuildOverview(Window: any, Header: any, Overview: any)
    Header(Overview, Kit.Icons.dashboard, "System Overview")
    Kit.Text(Window, "Server Players", "Small", {
        Name = "ServerPlayersTitle", Position = UDim2.fromOffset(16, 44), Size = UDim2.new(1, -110, 0, 24),
        Truncate = true, ZIndex = 3, Parent = Overview,
    })
    local ServerPlayers = Kit.Plain(Window, "– / –", "Head", {
        Name = "ServerPlayersCount", Anchor = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 44),
        Size = UDim2.fromOffset(78, 24), Align = Enum.TextXAlignment.Right, ZIndex = 3, Parent = Overview,
    })
    local function RefreshServerPlayers()
        local Palette = Window:Theme()
        local Passed, Count = pcall(function() return #Services.Players:GetPlayers() end)
        if not Passed then
            ServerPlayers.Text, ServerPlayers.TextColor3 = "– / –", Palette.Text
            return
        end
        local Maximum = Services.Players.MaxPlayers
        ServerPlayers.Text = tostring(Count) .. " / " .. (type(Maximum) == "number" and tostring(Maximum) or "–")
        local Full = type(Maximum) == "number" and Maximum > 0 and Count >= Maximum
        ServerPlayers.TextColor3 = Full and Window:Theme().Warn or Window:Theme().Text
    end
    RefreshServerPlayers()
    Window:Bind(Services.Players.PlayerAdded, function() RefreshServerPlayers() end)
    Window:Bind(Services.Players.PlayerRemoving, function() RefreshServerPlayers() end)
    local Tiles = {}
    local function StatTile(Index: number, Caption: string, Icon: any)
        local TileFrame = Kit.Card(Window, Overview, {
            Name = "StatTile", Radius = Radius.Tile, Role = "Tile",
            Position = UDim2.fromOffset(16, 88), Size = UDim2.fromOffset(90, 90),
        })
        local CaptionHead = New("Frame", {
            Name = "CaptionHead", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(1, -8, 0, 16), ZIndex = 3, Parent = TileFrame,
        })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 5),
        }, CaptionHead)
        local IconLabel = Kit.Icon(CaptionHead, Icon, 12, Window:Theme().SubText, { LayoutOrder = 1, ZIndex = 3 })
        local CaptionLabel = Kit.Plain(Window, string.upper(Caption), "Cap", {
            AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 0, 16), Truncate = false,
            TextSize = 10, LayoutOrder = 2, ZIndex = 3, Parent = CaptionHead,
            Children = { New("UITextSizeConstraint", { MaxTextSize = 10, MinTextSize = 10 }) },
        })
        local Body = New("Frame", {
            Name = "Body", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 24), Size = UDim2.new(1, 0, 0, 36), ZIndex = 4, Parent = TileFrame,
        })
        local Value = Kit.Plain(Window, "-", "Display", {
            AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5),
            Size = UDim2.new(1, -12, 0, 26),
            TextSize = 20, Align = Enum.TextXAlignment.Center, ZIndex = 4, Parent = Body,
            Children = { New("UITextSizeConstraint", { MaxTextSize = 20, MinTextSize = 20 }) },
        })
        local Sub = Kit.Plain(Window, "", "Cap", {
            AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 62), Size = UDim2.new(1, -12, 0, 16),
            TextSize = 11, Align = Enum.TextXAlignment.Center, Truncate = true, ZIndex = 4, Parent = TileFrame,
        })
        Tiles[Index] = { Frame = TileFrame, Value = Value, Sub = Sub, Caption = CaptionLabel, Icon = IconLabel }
        return Tiles[Index]
    end
    return RefreshServerPlayers, Tiles, StatTile
end

function Home:BuildStats(Window: any, Player: any, State: any, StatTile: any)
    local FpsTile = StatTile(1, "FPS", Kit.Icons.gauge)
    local PingTile = StatTile(2, "Ping", Kit.Icons.wifi)
    local RegionTile = StatTile(3, "Country", Kit.Icons.globe)
    local ExecTile = StatTile(4, "Executor", Kit.Icons.cpu)
    local ExecName, ExecVersion = "Roblox", ""
    pcall(function()
        if identifyexecutor then
            local Count, Value = identifyexecutor()
            ExecName, ExecVersion = tostring(Count or ExecName), tostring(Value or "")
        end
    end)
    local InitialCode
    pcall(function()
        local Locale = Services.LocalizationService.RobloxLocaleId or ""
        local Tail = tostring(Locale):match("[-_](%a%a%a?%a?)$")
        if Tail and #Tail >= 2 then InitialCode = string.upper(Tail:sub(1, 2)) end
    end)
    if InitialCode then
        local Seed = Flags:FlagFor(InitialCode)
        RegionTile.Value.Text = Seed or InitialCode
        Window.TSet(RegionTile.Sub, InitialCode)
    else
        RegionTile.Value.Text = "-"
        Window.TSet(RegionTile.Sub, "locating")
    end
    task.spawn(function()
        local Passed, Code = pcall(function()
            return Services.LocalizationService:GetCountryRegionForPlayerAsync(Player)
        end)
        Code = Passed and tostring(Code or "") or ""
        if Code == "" and InitialCode then Code = InitialCode end
        if Code ~= "" and RegionTile.Value.Parent then
            local Upper = string.upper(Code)
            RegionTile.Value.Text = Flags:FlagFor(Upper) or Upper:sub(1, 6)
            Window.TSet(RegionTile.Sub, Upper)
        elseif RegionTile.Value.Parent then
            Window.TSet(RegionTile.Sub, "unavailable")
        end
    end)
    ExecTile.Value.Text = ExecName
    if ExecVersion ~= "" then
        Window.TSet(ExecTile.Sub, ExecVersion)
    else
        Window.TSet(ExecTile.Sub, "executor")
    end
    local function Quality(Value: any, GoodLimit: number, OkLimit: number, LowerIsBetter: boolean?)
        local Palette = Window:Theme()
        local Good, Passed
        if LowerIsBetter then Good, Passed = Value <= GoodLimit, Value <= OkLimit else Good, Passed = Value >= GoodLimit, Value >= OkLimit end
        if Good then return Palette.Good, "EXCELLENT" end
        if Passed then return Palette.Warn, "GREAT" end
        return Palette.Bad, "POOR"
    end
    local function PaintStats()
        local Palette = Window:Theme()
        if State.fps > 0 then
            local Color, Word = Quality(State.fps, 60, 40, false)
            local Text = tostring(math.floor(State.fps + 0.5))
            if FpsTile.Sub.Text ~= Word then Window.TSet(FpsTile.Sub, Word) end
            if FpsTile.Sub.TextColor3 ~= Palette.Mute then FpsTile.Sub.TextColor3 = Palette.Mute end
            if FpsTile.Value.Text ~= Text then FpsTile.Value.Text = Text end
            if FpsTile.Value.TextColor3 ~= Color then FpsTile.Value.TextColor3 = Color end
        else
            if FpsTile.Sub.Text ~= "" then FpsTile.Sub.Text = "" end
            if FpsTile.Sub.TextColor3 ~= Palette.Mute then FpsTile.Sub.TextColor3 = Palette.Mute end
            if FpsTile.Value.Text ~= "-" then FpsTile.Value.Text = "-" end
            if FpsTile.Value.TextColor3 ~= Palette.Mute then FpsTile.Value.TextColor3 = Palette.Mute end
        end
        if State.ping > 0 then
            local Color, Word = Quality(State.ping, 60, 120, true)
            local Text = math.floor(State.ping + 0.5) .. " ms"
            if PingTile.Sub.Text ~= Word then Window.TSet(PingTile.Sub, Word) end
            if PingTile.Sub.TextColor3 ~= Palette.Mute then PingTile.Sub.TextColor3 = Palette.Mute end
            if PingTile.Value.Text ~= Text then PingTile.Value.Text = Text end
            if PingTile.Value.TextColor3 ~= Color then PingTile.Value.TextColor3 = Color end
        else
            if PingTile.Sub.Text ~= "" then PingTile.Sub.Text = "" end
            if PingTile.Sub.TextColor3 ~= Palette.Mute then PingTile.Sub.TextColor3 = Palette.Mute end
            if PingTile.Value.Text ~= "-" then PingTile.Value.Text = "-" end
            if PingTile.Value.TextColor3 ~= Palette.Mute then PingTile.Value.TextColor3 = Palette.Mute end
        end
        if RegionTile.Value.TextColor3 ~= White then RegionTile.Value.TextColor3 = White end
        if ExecTile.Value.TextColor3 ~= Palette.AccentLight then ExecTile.Value.TextColor3 = Palette.AccentLight end
        if RegionTile.Sub.TextColor3 ~= Palette.Mute then RegionTile.Sub.TextColor3 = Palette.Mute end
        if ExecTile.Sub.TextColor3 ~= Palette.Mute then ExecTile.Sub.TextColor3 = Palette.Mute end
        if FpsTile.Caption.TextColor3 ~= Palette.Mute then FpsTile.Caption.TextColor3 = Palette.Mute end
        if PingTile.Caption.TextColor3 ~= Palette.Mute then PingTile.Caption.TextColor3 = Palette.Mute end
        if RegionTile.Caption.TextColor3 ~= Palette.Mute then RegionTile.Caption.TextColor3 = Palette.Mute end
        if ExecTile.Caption.TextColor3 ~= Palette.Mute then ExecTile.Caption.TextColor3 = Palette.Mute end
        if FpsTile.Icon.ImageColor3 ~= Palette.SubText then FpsTile.Icon.ImageColor3 = Palette.SubText end
        if PingTile.Icon.ImageColor3 ~= Palette.SubText then PingTile.Icon.ImageColor3 = Palette.SubText end
        if RegionTile.Icon.ImageColor3 ~= Palette.SubText then RegionTile.Icon.ImageColor3 = Palette.SubText end
        if ExecTile.Icon.ImageColor3 ~= Palette.SubText then ExecTile.Icon.ImageColor3 = Palette.SubText end
    end
    return PaintStats
end

function Home:BuildPinned(Window: any, Palette: any, Make: any, Header: any, Pinned: any)
    Header(Pinned, Kit.Icons.pin, "Pinned")
    local PinCount = Kit.Badge(Window, Pinned, "0", {
        Name = "PinCount", Anchor = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.fromOffset(24, 18),
        ZIndex = 3,
    })
    local PinCountLabel = PinCount:FindFirstChildOfClass("TextLabel")
    local PinList = New("ScrollingFrame", {
        Name = "PinList", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 38),
        Size = UDim2.new(1, -16, 1, -44), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 2, ScrollBarImageColor3 = Palette.Line, ScrollingDirection = Enum.ScrollingDirection.Y,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 3,
        Children = { Helpers.ListLayout(4, false, Enum.HorizontalAlignment.Center) },
    }, Pinned)
    local Quick = Make("QuickOptions")
    local QuickRows = {}
    local function QuickRow(Index: number, Label: TextLabel, GetState: ((...any) -> ...any)?, SetState: (...any) -> ...any)
        local Row = Kit.ToggleRow(Window, Quick, {
            Name = "QuickRow", Title = Label, State = GetState(), Height = 31, Role = "Tile", Radius = Radius.Chip, Style = "Small",
            Inset = 10, TextRight = 62, Position = UDim2.fromOffset(8, 5 + (Index - 1) * 35), Size = UDim2.new(1, -16, 0, 31),
        })
        Row.Frame.Activated:Connect(function()
            local NextState = not GetState()
            SetState(NextState)
            Row.Switch.Set(NextState)
        end)
        QuickRows[#QuickRows + 1] = { sw = Row.Switch, get = GetState }
    end
    QuickRow(1, "Auto Save", function()
        if Window.GetAutoSave then return Window.GetAutoSave() == true end
        return true
    end, function(Value) if Window.SetAutoSave then Window.SetAutoSave(Value) end end)
    QuickRow(2, "Performance", function() return Window.Lite == true end, function(Value) Window:SetLite(Value) end)
    return PinCountLabel, PinList, Quick, QuickRows
end

function Home:BuildActiveHeader(Window: any, Palette: any, Active: any)
    local HeadRow = New("Frame", {
        Name = "Head", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -226, 0, 24), ZIndex = 3,
        Children = {
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
                SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8),
            }),
        },
    }, Active)
    Kit.Icon(HeadRow, Kit.Icons.activity, 16, Palette.AccentLight, { LayoutOrder = 1, ZIndex = 3 })
    Kit.Text(Window, "Active Functions", "Head", {
        Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextSize = 15, LayoutOrder = 2, ZIndex = 3, Parent = HeadRow,
    })
    local _, CountLabel = Kit.Badge(Window, HeadRow, "0", { Name = "CountChip", Order = 3, ZIndex = 3 })
    local ClearButton = New("TextButton", {
        Name = "ClearAll", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -14, 0, 10), Size = UDim2.fromOffset(92, 24), ZIndex = 3, Children = { Corner(Radius.Chip) },
    }, Active)
    local ClearIcon = Kit.Icon(ClearButton, Kit.Icons.trash, 14, Palette.Mute, {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), ZIndex = 3,
    })
    local ClearLabel = Kit.Text(Window, "Clear All", "Tag", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0.5, 0), Size = UDim2.fromOffset(64, 20),
        Align = Enum.TextXAlignment.Right, TextColor3 = Palette.Mute, ZIndex = 3, Parent = ClearButton,
    })
    return CountLabel, ClearButton, ClearIcon, ClearLabel
end

function Home:BuildActiveView(Window: any, Palette: any, Active: any, Panel: any)
    local ViewButton = New("TextButton", {
        Name = "ViewAll", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -112, 0, 10), Size = UDim2.fromOffset(92, 24), ZIndex = 3, Children = { Corner(Radius.Chip) },
    }, Active)
    local ViewIcon = Kit.Icon(ViewButton, Kit.Icons.expand, 14, Palette.Mute, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), ZIndex = 3 })
    local ViewLabel = Kit.Text(Window, "View all", "Tag", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0.5, 0), Size = UDim2.fromOffset(68, 20),
        Align = Enum.TextXAlignment.Right, TextColor3 = Palette.Mute, ZIndex = 3, Parent = ViewButton,
    })
    local function PaintView(Duration: number?)
        local Colors = Window:Theme()
        local Color = Panel.IsOpen() and Colors.AccentLight or Colors.Mute
        Motor.Tween(ViewLabel, { TextColor3 = Color }, Duration or 0.14, "Quad.Out")
        Motor.Tween(ViewIcon, { ImageColor3 = Color }, Duration or 0.14, "Quad.Out")
    end
    ViewButton.Activated:Connect(function()
        Window:BumpAction()
        Panel.Toggle()
    end)
    table.insert(Panel.Listeners, function() PaintView(0.16) end)
    local EmptyNote = Kit.Text(Window, "Nothing is running. Switch on a toggle and it shows up here.", "Cap", {
        Position = UDim2.fromOffset(16, 46), Size = UDim2.new(1, -32, 0, 58), Wrapped = true, Align = Enum.TextXAlignment.Center,
        VAlign = Enum.TextYAlignment.Center, ZIndex = 3, Parent = Active,
    })
    return PaintView, EmptyNote
end

function Home:BindActiveList(Window: any, State: any, PinCountLabel: any, PinList: any, Active: any, ClearButton: any, RefreshActive: any)
    ClearButton.Activated:Connect(function()
        Window:BumpAction()
        Window:TurnAllOff()
        RefreshActive()
    end)
    local ActiveQueued = false
    Window.OnActiveChanged = function()
        Window.ActivePanel.Queue()
        if not State.active or ActiveQueued then return end
        ActiveQueued = true
        task.defer(function()
            ActiveQueued = false
            if State.active and Active.Parent then RefreshActive() end
        end)
    end
    Window.Favorites.Refresh = function()
        if not PinList.Parent then return end
        for _, v in ipairs(PinList:GetChildren()) do
            if v:IsA("GuiObject") then v:Destroy() end
        end
        local Palette = Window:Theme()
        local List = Window.Favorites.List
        PinCountLabel.Text = tostring(#List)
        if #List == 0 then
            Kit.Icon(PinList, Kit.Icons.pin, 14, Palette.Mute, { Name = "EmptyIcon", LayoutOrder = 1 })
            Kit.Text(Window, PinHint, "Cap", {
                Size = UDim2.new(1, 0, 0, 40), Wrapped = true, Align = Enum.TextXAlignment.Center, LayoutOrder = 2,
                VAlign = Enum.TextYAlignment.Top, Name = "EmptyState", Parent = PinList,
            })
            return
        end
        for k, v in ipairs(List) do
            local Entry = Window.Favorites.Entries[v]
            local Title = Entry and Entry.title or (v:match("([^|]+)$") or v)
            local Sub = Entry and ((Entry.tabTitle or "") .. " › " .. (Entry.menuTitle or "")) or ""
            local Row = Kit.Card(Window, PinList, {
                Button = true, Name = "PinRow", Height = 31, Order = k, Radius = Radius.Chip, Role = "Tile",
            })
            Window.TLabel(Title, {
                Position = UDim2.fromOffset(10, 1), Size = UDim2.new(1, -42, 0, 16), Font = Enum.Font.GothamBold, TextSize = 13,
                Color = Palette.Text, Truncate = true, ZIndex = 3, Parent = Row,
            })
            Window.TLabel(Sub, {
                Position = UDim2.fromOffset(10, 16), Size = UDim2.new(1, -42, 0, 14), Font = Enum.Font.Gotham, TextSize = 12,
                Color = Palette.Mute, Truncate = true, ZIndex = 3, Parent = Row,
            })
            local Unpin = New("TextButton", {
                Name = "Unpin", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(24, 24), ZIndex = 4, Children = { Corner(0, 1) },
            }, Row)
            Kit.Icon(Unpin, Kit.Icons.close, 11, Palette.Mute, {
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 4,
            })
            Unpin.Activated:Connect(function()
                if Entry and Entry.TogglePin then Entry.TogglePin() end
            end)
            Row.Activated:Connect(function()
                if Entry then Window:NavigateToSearchEntry(Entry) end
            end)
        end
    end
end

function Home:BindHeroMotion(Window: any, Hero: any, Follow: any, Aim: any, Visible: any)
    local LastMove = 0
    Window:Bind(Services.UserInputService.InputChanged, function(Input: InputObject)
        if Window.Lite then return end
        if Input.UserInputType ~= Enum.UserInputType.MouseMovement and Input.UserInputType ~= Enum.UserInputType.Touch then return end
        if not Visible() then return end
        local Now = os.clock()
        if Now - LastMove < 0.016 then return end
        LastMove = Now
        local Size = Hero.AbsoluteSize
        if Size.X <= 0 then return end
        local Center = Hero.AbsolutePosition + Size / 2
        local Body = Window.Body.AbsoluteSize
        Aim(math.clamp((Input.Position.X - Center.X) / math.max(Body.X * 0.5, 1), -1, 1),
            math.clamp((Input.Position.Y - Center.Y) / math.max(Body.Y * 0.5, 1), -1, 1))
    end)
    Window.Body.MouseLeave:Connect(function()
        if Follow.x ~= 0 or Follow.y ~= 0 or Follow.tx ~= 0 or Follow.ty ~= 0 then Aim(0, 0) end
    end)
end

function Home.Build(Window: any)
    local Config = Window.Config
    local Player = Services.Players.LocalPlayer
    local Tab = Window:AddTab("Home", "home")
    local Page = Tab.ScrollFrame
    local PageLayout = Page:FindFirstChildOfClass("UIListLayout")
    if PageLayout then PageLayout:Destroy() end
    local Palette = Window:Theme()
    Page.AutomaticCanvasSize = Enum.AutomaticSize.None
    Page.ScrollingDirection = Enum.ScrollingDirection.Y
    Page.ScrollBarThickness = 3
    Page.ScrollBarImageColor3 = Palette.Line
    Page.ScrollBarImageTransparency = 0.2
    Page.ScrollingEnabled = false
    Page.CanvasSize = UDim2.new()
    local LeftWidth, Gap, StatWidth = 224, 12, 194
    local State = { active = false, fps = 0, ping = 0 }
    local Unsubscribe
    local RawName = (Player and Player.DisplayName) or "Operator"
    local TrueName = RawName
    if Config.MaskIdentity then RawName = Mask(RawName) end
    local NameSource = RawName
    local NameHidden = Config.HideName ~= false
    local SavedShow = Window.Save:Get("_opt_ShowName", nil)
    if type(SavedShow) == "boolean" then NameHidden = not SavedShow end
    local SetNameHidden
    local Make, Targets, Place, Header = Home:SetupCards(Window, Page)
    local Avatars, Thumbs = {}, {}
    local PaintAvatar, NewAvatar = Home:SetupAvatars(Window, Config, Player, Palette, NameSource, Avatars, Thumbs)
    local Info = Make("PlayerInfo")
    local Rail, NameLabel, ActionY, Eye = Home:BuildPlayerName(Window, Palette, RawName, Header, NewAvatar, Info)
    local EyeIcon = Kit.Icon(Eye, Kit.Icons.eyeOff, 14, Palette.Mute, {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 5,
    })
    Eye.Activated:Connect(function()
        Window:BumpAction()
        SetNameHidden(not NameHidden)
    end)
    Home:BuildCopyName(Window, Player, Palette, TrueName, Info, ActionY)
    local PlaytimeVal, SessionVal, RefreshIdentity = Home:BuildPlayerActions(Window, Config, Palette, Info, Rail, ActionY)
    local Credits = Make("Credits")
    Home:BuildCreditsCard(Window, Config, Palette, LeftWidth, Header, Credits)
    local Hero = Make("Hero", { Tone = { "HeroLit", "Card", 0 }, Clip = true })
    local HeroConfigBanner = type(Config.Hero) == "table" and Config.Hero or {}
    local BannerSetting = HeroConfigBanner.Banner
    if BannerSetting == nil then BannerSetting = Config.HeroBanner end
    if BannerSetting == nil then BannerSetting = true end
    local BannerStrip, BannerImage, FitArt = Home:BuildBanner(Hero)
    Home:SetupBanner(HeroConfigBanner, BannerSetting, BannerStrip, BannerImage, FitArt)
    local HeroConfig = type(Config.Hero) == "table" and Config.Hero or {}
    local HeroNamed = HeroConfig[2] == nil
    local HeroLines = { HeroConfig[1] or "Welcome back,", HeroConfig[2] or "", HeroConfig[3] }
    local HeroSub = HeroConfig.Subtitle or (Window.Title .. " - " .. Window.Subtitle)
    local HeroTitle = HeroConfig.Title
    if HeroTitle == nil then HeroTitle = Config.HeroTitle end
    if HeroTitle == nil then HeroTitle = "NEXT GENERATION" end
    local HeroHead, HeroHeadHeight, Nudge, HeroLine = Home:BuildHeroText(Window, Config, Hero, HeroTitle)
    local HeroLine1 = HeroLine(HeroHead and 44 + Nudge or 20, HeroLines[1], false)
    local HeroLine2 = HeroLine(HeroHead and 62 + Nudge or 40, "", true)
    local HeroSubLabel = Kit.Plain(Window, HeroSub, "Sub", {
        Position = UDim2.fromOffset(22, HeroHead and 86 + Nudge or 70), Size = UDim2.new(1, -230, 0, 18), Truncate = true, ZIndex = 3, Parent = Hero,
    })
    local function PaintHero()
        local Colors = Window:Theme()
        if HeroHead then
            local First, Rest = HeroTitle:match("^%s*(%S+)%s*(.-)%s*$")
            First = First or HeroTitle
            HeroHead.Text = string.format('<font color="%s">%s</font>%s', Helpers.ToHex(Colors.AccentLight), EscapeRich(First),
                (Rest and Rest ~= "") and (" " .. EscapeRich(Rest)) or "")
            HeroHead.TextColor3 = Colors.Text
        end
        HeroLine1.TextColor3 = Colors.SubText
        local HiddenText = Config.MaskIdentity and RawName or Bullets
        local Shown = HeroNamed and ((NameHidden and HiddenText or RawName) .. ".") or HeroLines[2]
        local Second = string.format('<font color="%s">%s</font>', Helpers.ToHex(Colors.AccentLight), EscapeRich(Shown))
        if HeroLines[3] and HeroLines[3] ~= "" then Second ..= " " .. EscapeRich(HeroLines[3]) end
        HeroLine2.Text = Second
        HeroLine2.TextColor3 = Colors.Text
        HeroSubLabel.TextColor3 = Colors.SubText
    end
    for _, v in ipairs({ HeroHead, HeroLine1, HeroLine2, HeroSubLabel }) do
        if v then
            v.TextStrokeTransparency = 0.45
            v.TextStrokeColor3 = Color3.new(0, 0, 0)
        end
    end
    local function PaintName()
        local Colors = Window:Theme()
        NameLabel.Text = NameHidden and (Config.MaskIdentity and RawName or Bullets) or RawName
        EyeIcon.Image = NameHidden and Kit.Icons.eyeOff or Kit.Icons.eye
        EyeIcon.ImageColor3 = NameHidden and Colors.Mute or Colors.AccentLight
        Eye.BackgroundColor3 = NameHidden and Colors.Tile or Colors.AccentSoft
        Eye.BackgroundTransparency = NameHidden and 1 or 0
        Eye.Name = NameHidden and "ShowName" or "HideName"
        PaintHero()
    end
    SetNameHidden = function(Hidden: boolean, Silent: boolean?)
        NameHidden = Hidden == true
        PaintName()
        if not Silent then Window.Save:Save("_opt_ShowName", not NameHidden) end
    end
    local Stage = New("Frame", {
        Name = "Stage", BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 196, 1, 0), ZIndex = 2,
    }, Hero)
    local Follow, Aim, ResetFollow = Home:BuildHeroAvatar(Window, Thumbs, PaintAvatar, NewAvatar, Stage)
    local Overview = Make("SystemOverview")
    local RefreshServerPlayers, Tiles, StatTile = Home:BuildOverview(Window, Header, Overview)
    local PaintStats = Home:BuildStats(Window, Player, State, StatTile)
    local Pinned = Make("Pinned")
    local PinCountLabel, PinList, Quick, QuickRows = Home:BuildPinned(Window, Palette, Make, Header, Pinned)
    local Active = Make("ActiveFunctions")
    local CountLabel, ClearButton, ClearIcon, ClearLabel = Home:BuildActiveHeader(Window, Palette, Active)
    local Panel = Window.ActivePanel
    local PaintView, EmptyNote = Home:BuildActiveView(Window, Palette, Active, Panel)
    local Chips = {}
    local ChipWidth = 190
    local function RefreshActive()
        for _, v in ipairs(Chips) do v:Destroy() end
        Chips = {}
        local Colors = Window:Theme()
        local Running = {}
        for _, v in ipairs(Window.ActiveFns) do
            if v.Get() then Running[#Running + 1] = v end
        end
        local BadgeCount = math.min(#Running, 6)
        CountLabel.Text = BadgeCount > 0 and tostring(BadgeCount) or "0"
        local Eligible = false
        for _, v in ipairs(Running) do
            if Window:IsBulkOffEligible(v) then Eligible = true; break end
        end
        ClearButton.Active = Eligible
        ClearButton.AutoButtonColor = Eligible
        local ClearColor = Eligible and Colors.Text or Colors.Mute
        ClearLabel.TextColor3 = ClearColor
        ClearIcon.ImageColor3 = Eligible and Colors.Mute or Colors.Line
        EmptyNote.Visible = #Running == 0
        local Shown = math.min(#Running, 6)
        if #Running > 6 then Shown = 5 end
        for i = 1, Shown do
            local Callback = Running[i]
            local Column, Row = (i - 1) % 3, math.floor((i - 1) / 3)
            local ChipFrame = Kit.Card(Window, Active, {
                Button = true, Name = "ActiveChip", Radius = Radius.Chip, Role = "Tile",
                Position = UDim2.fromOffset(16 + Column * (ChipWidth + 8), 46 + Row * 34), Size = UDim2.fromOffset(ChipWidth, 28),
            })
            Kit.Text(Window, Callback.Title, "Small", {
                Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -38, 1, 0), Truncate = true,
                Align = Enum.TextXAlignment.Left, ZIndex = 3, Parent = ChipFrame,
            })
            local Off = New("TextButton", {
                Name = "ChipOff", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(20, 20),
                ZIndex = 4, Children = { Corner(Radius.Chip) },
            }, ChipFrame)
            local OffIcon = Kit.Icon(Off, Kit.Icons.close, 11, Window:Theme().Mute, {
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 5,
            })
            Off.Activated:Connect(function()
                Window:BumpAction()
                if Callback.Set then pcall(Callback.Set, false) end
                Window:ActiveChanged()
                RefreshActive()
            end)
            Off.MouseEnter:Connect(function() OffIcon.ImageColor3 = Window:Theme().Bad end)
            Off.MouseLeave:Connect(function() OffIcon.ImageColor3 = Window:Theme().Mute end)
            ChipFrame.Activated:Connect(function()
                if Callback.Entry then Window:NavigateToSearchEntry(Callback.Entry) end
            end)
            Chips[#Chips + 1] = ChipFrame
        end
        if #Running > 6 then
            local Tag = Kit.Styles.Tag
            local More = New("TextButton", {
                Name = "More", BackgroundTransparency = 1, AutoButtonColor = false, Text = "+" .. (#Running - 5) .. " more",
                Font = Tag[1], TextSize = Tag[2], TextColor3 = Colors.AccentLight,
                Position = UDim2.fromOffset(16 + 2 * (ChipWidth + 8), 80), Size = UDim2.fromOffset(ChipWidth, 28), ZIndex = 3,
            }, Active)
            More.Activated:Connect(function()
                Window:BumpAction()
                Panel.Open()
            end)
            Chips[#Chips + 1] = More
        end
    end
    Home:BindActiveList(Window, State, PinCountLabel, PinList, Active, ClearButton, RefreshActive)
    local LastMw
    local function Layout(CardWidth: number, CardHeight: number)
        local MiddleX = LeftWidth + Gap
        local MiddleWidth = CardWidth - MiddleX
        local Wide = MiddleWidth >= 600
        Place(Info, 0, 0, LeftWidth, 208)
        Place(Credits, 0, 220, LeftWidth, 216)
        Place(Hero, MiddleX, 0, MiddleWidth, 112)
        local StageWidth = math.clamp(math.floor(MiddleWidth * 0.3), 150, 200)
        Stage.Size = UDim2.new(0, StageWidth, 1, 0)
        if BannerStrip and BannerStrip.Visible then FitArt() end
        if HeroHead then HeroHead.Size = UDim2.new(1, -(StageWidth + 34), 0, HeroHeadHeight) end
        for _, v in ipairs({ HeroLine1, HeroLine2 }) do v.Size = UDim2.new(1, -(StageWidth + 34), 0, 19) end
        HeroSubLabel.Size = UDim2.new(1, -(StageWidth + 34), 0, 18)
        local OverviewWidth = Wide and (MiddleWidth - StatWidth - 10) or MiddleWidth
        local Gutter, Padx = 8, 16
        local Cols = 4
        local ColumnWidth = math.floor((OverviewWidth - Padx * 2 - (Cols - 1) * Gutter) / Cols)
        if ColumnWidth < 78 then
            Cols = 2
            ColumnWidth = math.floor((OverviewWidth - Padx * 2 - (Cols - 1) * Gutter) / Cols)
        end
        local Rows = math.ceil(#Tiles / Cols)
        local Top = 88
        local PanelHeight = Top + Rows * 90 + (Rows - 1) * Gutter + 12
        Place(Overview, MiddleX, 122, OverviewWidth, PanelHeight)
        for k, v in ipairs(Tiles) do
            local Column = (k - 1) % Cols
            local Row = math.floor((k - 1) / Cols)
            Place(v.Frame, Padx + Column * (ColumnWidth + Gutter), Top + Row * (90 + Gutter), ColumnWidth, 90)
        end
        local Needed
        if Wide then
            Place(Pinned, MiddleX + OverviewWidth + 10, 122, StatWidth, 106)
            Place(Quick, MiddleX + OverviewWidth + 10, 238, StatWidth, 74)
            local Below = 122 + PanelHeight + 10
            Place(Active, MiddleX, Below, MiddleWidth, 114)
            Needed = Below + 114
        else
            local Below = 122 + PanelHeight + 12
            Place(Pinned, MiddleX, Below, MiddleWidth - StatWidth - 10, 106)
            Place(Quick, MiddleX + MiddleWidth - StatWidth, Below, StatWidth, 74)
            Place(Active, MiddleX, Below + 116, MiddleWidth, 114)
            Needed = Below + 116 + 114 + 2
        end
        ChipWidth = math.floor((MiddleWidth - 32 - 16) / 3)
        Page.CanvasSize = UDim2.fromOffset(0, Needed)
        Page.ScrollingEnabled = Needed > CardHeight + 1
        if LastMw ~= MiddleWidth and Active.Parent then
            LastMw = MiddleWidth
            RefreshActive()
        end
        LastMw = MiddleWidth
    end
    Layout(Window.ContentW, Window.ContentH)
    Window.RelayoutOverview = Layout
    Window:AddResizeHook(function() Layout(Window.ContentW, Window.ContentH) end)
    local function Visible()
        return State.active and Window.UIVisible and not Window.Minimized and Page.Visible
    end
    local function OnPerf(Fps: number, Ping: number)
        State.fps, State.ping = Fps, Ping
        if not Visible() then return end
        local Elapsed = os.clock() - Window.Stats.started
        PlaytimeVal.Text = PlaytimeText(Elapsed)
        SessionVal.Text = SessionText(Elapsed)
        PaintStats()
    end
    Home:BindHeroMotion(Window, Hero, Follow, Aim, Visible)
    local CardOrder = { Info, Hero, Overview, Pinned, Quick, Credits, Active }
    local function Stagger()
        if Window.Lite then return end
        for k, v in ipairs(CardOrder) do
            local Goal = Targets[v]
            if Goal then
                Motor.CancelAll(v)
                v.Position = Goal + UDim2.fromOffset(0, 12)
                task.delay((k - 1) * 0.04, function()
                    if v.Parent and Targets[v] == Goal then
                        Motor.Tween(v, { Position = Goal }, 0.45, "Quint.Out")
                    end
                end)
            end
        end
    end
    local function Activate()
        local WasActive = State.active
        State.active = true
        if Window.Perf then
            State.fps, State.ping = Window.Perf.fps, Window.Perf.ping
        end
        local Elapsed = os.clock() - Window.Stats.started
        PlaytimeVal.Text = PlaytimeText(Elapsed)
        SessionVal.Text = SessionText(Elapsed)
        RefreshIdentity()
        PaintHero()
        for _, v in ipairs(QuickRows) do v.sw.Set(v.get(), false) end
        if Window.Favorites.Refresh then Window.Favorites.Refresh() end
        RefreshActive()
        local Elapsed = os.clock() - Window.Stats.started
        PlaytimeVal.Text = PlaytimeText(Elapsed)
        SessionVal.Text = SessionText(Elapsed)
        PaintStats()
        RefreshServerPlayers()
        if not Unsubscribe then Unsubscribe = Window:SubscribePerf(OnPerf) end
        if not WasActive then
            ResetFollow()
            Stagger()
        end
    end
    local function Deactivate()
        State.active = false
        ResetFollow()
        if Unsubscribe then
            Unsubscribe()
            Unsubscribe = nil
        end
    end
    Window.OnPageShown = function(_, Target)
        if Target == Tab then Activate() end
    end
    Window.OnPageHidden = function(_, Prev)
        if Prev == Tab then Deactivate() end
    end
    Window.OnReveal = function()
        if Window.SearchActiveFrame == Page and not State.active then Activate() end
    end
    Window.OnLite = function()
        for _, v in ipairs(QuickRows) do v.sw.Set(v.get(), false) end
        if Window.Lite then ResetFollow() end
    end
    table.insert(Window.ThemeHooks, function()
        PaintName()
        RefreshIdentity()
        PaintStats()
        RefreshServerPlayers()
        RefreshActive()
        PaintView(0)
        for _, v in ipairs(Avatars) do PaintAvatar(v) end
        if Window.Favorites.Refresh then Window.Favorites.Refresh() end
    end)
    table.insert(Window.CleanupHooks, Deactivate)
    RefreshIdentity()
    PaintName()
    PaintStats()
    if Window.Favorites.Refresh then Window.Favorites.Refresh() end
    task.defer(function()
        if Window.Favorites.Refresh then Window.Favorites.Refresh() end
        task.delay(1.5, function()
            if Window.Favorites.Refresh then Window.Favorites.Refresh() end
        end)
    end)
    Tab.SetNameHidden = SetNameHidden
    Tab.NameHidden = function() return NameHidden end
    return Tab
end

return Home
