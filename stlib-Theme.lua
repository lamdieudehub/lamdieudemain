local Theme = {}

local function Rgb(Red: any, Green: any, Second: any) return Color3.fromRGB(Red, Green, Second) end

Theme.Base = {
    "Body", "Card", "Tile", "Line", "Track",
    "Accent", "AccentLight", "AccentDark",
    "Text", "SubText", "Mute", "Good", "Warn", "Bad",
}

Theme.Derived = { "OnAccent", "BodyLit", "CardLit", "HeroLit", "AccentMid", "AccentSoft", "AccentDeep", "Well" }
Theme.Roles = {}

for _, v in ipairs(Theme.Base) do table.insert(Theme.Roles, v) end

for _, v in ipairs(Theme.Derived) do table.insert(Theme.Roles, v) end

Theme.Fonts = {
    Hero = Enum.Font.GothamBlack,
    Title = Enum.Font.GothamBold,
    Body = Enum.Font.GothamMedium,
    Light = Enum.Font.Gotham,
}

Theme.Radius = { Window = 16, Card = 12, Tile = 10, Chip = 8, Small = 6 }

function Theme.Mix(First: any, Second: any, Table: any)
    return Color3.new(First.R + (Second.R - First.R) * Table, First.G + (Second.G - First.G) * Table, First.B + (Second.B - First.B) * Table)
end

local function Linear(Value: any)
    if Value <= 0.03928 then return Value / 12.92 end
    return ((Value + 0.055) / 1.055) ^ 2.4
end

function Theme.Luminance(Color: Color3)
    return 0.2126 * Linear(Color.R) + 0.7152 * Linear(Color.G) + 0.0722 * Linear(Color.B)
end

function Theme.Contrast(First: any, Second: any)
    local FirstLight, SecondLight = Theme.Luminance(First), Theme.Luminance(Second)
    if FirstLight < SecondLight then FirstLight, SecondLight = SecondLight, FirstLight end
    return (FirstLight + 0.05) / (SecondLight + 0.05)
end

local LightOn = Color3.fromRGB(253, 252, 255)

function Theme.OnColor(Background: any, Dark: any)
    if Theme.Contrast(LightOn, Background) >= 3 then return LightOn end
    return Dark
end

local function Make(Display: any, Colors: any)
    local Table = { DisplayName = Display }
    for _, v in ipairs(Theme.Base) do
        local Value = Colors[v]
        Table[v] = Rgb(Value[1], Value[2], Value[3])
    end
    Table.Well = Colors.Well and Rgb(Colors.Well[1], Colors.Well[2], Colors.Well[3]) or Theme.Mix(Table.Body, Color3.new(0, 0, 0), 0.06)
    Table.BodyLit = Theme.Mix(Table.Body, Table.Accent, 0.10)
    Table.CardLit = Theme.Mix(Table.Card, Table.Accent, 0.08)
    Table.HeroLit = Theme.Mix(Table.Card, Table.Accent, 0.30)
    Table.AccentMid = Theme.Mix(Table.Accent, Table.AccentDark, 0.5)
    Table.AccentSoft = Theme.Mix(Table.Card, Table.Accent, 0.26)
    Table.AccentDeep = Theme.Mix(Table.Card, Table.Accent, 0.55)
    Table.OnAccent = Theme.OnColor(Table.Accent, Theme.Mix(Table.Body, Color3.new(0, 0, 0), 0.4))
    Table.Primary, Table.Secondary = Table.Card, Table.Tile
    Table.Lit = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Table.AccentLight),
        ColorSequenceKeypoint.new(1, Table.AccentDark),
    })
    Table.PreviewColors = { Table.Accent, Table.AccentDark, Table.AccentLight }
    return Table
end

local Status = { Good = { 72, 218, 142 }, Warn = { 239, 204, 97 }, Bad = { 255, 92, 120 } }

local function WithStatus(Colors: any)
    for k, v in pairs(Status) do Colors[k] = v end
    return Colors
end

Theme.Themes = {
    ["Default Sở Tân"] = Make("Default Sở Tân", WithStatus({
        Body = { 21, 21, 21 }, Card = { 11, 11, 11 }, Tile = { 26, 25, 31 }, Line = { 60, 45, 78 }, Track = { 10, 10, 16 },
        Well = { 12, 12, 17 },
        Accent = { 135, 111, 163 }, AccentLight = { 192, 132, 252 }, AccentDark = { 90, 60, 159 },
        Text = { 220, 220, 228 }, SubText = { 144, 129, 174 }, Mute = { 135, 135, 135 },
    })),
    Purple = Make("Purple", WithStatus({
        Body = { 12, 8, 22 }, Card = { 24, 16, 43 }, Tile = { 31, 21, 55 }, Line = { 60, 46, 92 }, Track = { 42, 31, 70 },
        Accent = { 142, 72, 255 }, AccentLight = { 186, 142, 255 }, AccentDark = { 84, 32, 190 },
        Text = { 246, 241, 235 }, SubText = { 200, 188, 224 }, Mute = { 150, 136, 182 },
    })),
    Crimson = Make("Crimson", WithStatus({
        Body = { 24, 9, 13 }, Card = { 37, 15, 21 }, Tile = { 46, 19, 27 }, Line = { 92, 36, 50 }, Track = { 74, 30, 42 },
        Accent = { 238, 38, 86 }, AccentLight = { 255, 112, 142 }, AccentDark = { 150, 14, 52 },
        Text = { 255, 246, 248 }, SubText = { 246, 180, 194 }, Mute = { 194, 136, 148 },
    })),
    Ocean = Make("Ocean", WithStatus({
        Body = { 7, 13, 25 }, Card = { 13, 22, 41 }, Tile = { 17, 28, 52 }, Line = { 34, 60, 104 }, Track = { 30, 50, 88 },
        Accent = { 30, 126, 255 }, AccentLight = { 104, 178, 255 }, AccentDark = { 12, 74, 186 },
        Text = { 244, 249, 255 }, SubText = { 172, 202, 246 }, Mute = { 122, 148, 192 },
    })),
    Emerald = Make("Emerald", WithStatus({
        Body = { 6, 19, 15 }, Card = { 11, 31, 25 }, Tile = { 15, 38, 31 }, Line = { 30, 76, 62 }, Track = { 26, 64, 52 },
        Accent = { 16, 196, 118 }, AccentLight = { 84, 232, 165 }, AccentDark = { 8, 122, 76 },
        Text = { 244, 255, 249 }, SubText = { 172, 236, 210 }, Mute = { 118, 172, 148 },
    })),
    Sunset = Make("Sunset", WithStatus({
        Body = { 24, 13, 8 }, Card = { 38, 23, 14 }, Tile = { 47, 29, 18 }, Line = { 96, 58, 34 }, Track = { 78, 48, 30 },
        Accent = { 255, 122, 32 }, AccentLight = { 255, 176, 98 }, AccentDark = { 190, 76, 12 },
        Text = { 255, 249, 244 }, SubText = { 246, 208, 172 }, Mute = { 192, 152, 122 },
    })),
    Christmas = Make("Christmas", WithStatus({
        Body = { 8, 22, 16 }, Card = { 15, 39, 27 }, Tile = { 22, 53, 35 }, Line = { 53, 101, 67 }, Track = { 35, 75, 48 },
        Well = { 9, 29, 19 }, Accent = { 205, 43, 65 }, AccentLight = { 255, 211, 91 }, AccentDark = { 137, 22, 39 },
        Text = { 255, 251, 235 }, SubText = { 218, 235, 193 }, Mute = { 151, 178, 146 },
    })),
}

local ChristmasTheme = Theme.Themes.Christmas
ChristmasTheme.Good = Rgb(72, 202, 113)
ChristmasTheme.Warn = Rgb(255, 205, 87)
ChristmasTheme.Bad = Rgb(255, 78, 88)
ChristmasTheme.PreviewColors = { ChristmasTheme.Accent, Rgb(31, 145, 78), ChristmasTheme.AccentLight }

local function Key(Color: Color3)
    return math.floor(Color.R * 255 + 0.5) * 65536 + math.floor(Color.G * 255 + 0.5) * 256 + math.floor(Color.B * 255 + 0.5)
end

function Theme.RoleMap(From: any, Goal: any)
    local Map = {}
    for _, v in ipairs(Theme.Roles) do
        local Name = Key(From[v])
        if Map[Name] == nil then Map[Name] = Goal[v] end
    end
    return Map
end

local ColorProps = {
    { "GuiObject", "BackgroundColor3" },
    { "TextLabel", "TextColor3" }, { "TextButton", "TextColor3" }, { "TextBox", "TextColor3" },
    { "TextBox", "PlaceholderColor3" },
    { "ImageLabel", "ImageColor3" }, { "ImageButton", "ImageColor3" },
    { "UIStroke", "Color" },
    { "ScrollingFrame", "ScrollBarImageColor3" },
}

local ClassColors = {}

local function ColorsOf(Object: Instance)
    local Props = ClassColors[Object.ClassName]
    if Props then return Props end
    Props = {}
    for _, v in ipairs(ColorProps) do
        if Object:IsA(v[1]) then Props[#Props + 1] = v[2] end
    end
    ClassColors[Object.ClassName] = Props
    return Props
end

function Theme.Remap(Root: Instance, From: any, Goal: any)
    local Map = Theme.RoleMap(From, Goal)
    local Changed = 0
    local function Fix(Object: Instance)
        for _, v in ipairs(ColorsOf(Object)) do
            local Target = Map[Key(Object[v])]
            if Target then
                Object[v] = Target
                Changed +=  1
            end
        end
        if Object:IsA("UIGradient") and Object.Name == "Tone" then
            local Sequence = Object.Color
            local Points, Dirty = {}, false
            for k, v in ipairs(Sequence.Keypoints) do
                local Target = Map[Key(v.Value)]
                if Target then Dirty = true end
                Points[k] = ColorSequenceKeypoint.new(v.Time, Target or v.Value)
            end
            if Dirty then
                Object.Color = ColorSequence.new(Points)
                Changed +=  1
            end
        end
    end
    Fix(Root)
    for _, v in ipairs(Root:GetDescendants()) do Fix(v) end
    return Changed
end

return Theme
