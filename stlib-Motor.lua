local Library = ...
local Services = Library.Services

local OkService, TweenService = pcall(game.GetService, game, "TweenService")
local Motor = {}
Motor.Speed = 1
Motor.Lite = false
Motor.Native = OkService and TweenService ~= nil
Motor.__index = Motor
local Easing = {}
Easing.Linear = function(Table: number) return Table end

local function Family(InCallback: (...any) -> ...any, OutCallback: (...any) -> ...any, InOutCallback: (...any) -> ...any)
    return { In = InCallback, Out = OutCallback, InOut = InOutCallback }
end

Easing.Quad = Family(
    function(Table: number) return Table * Table end,
    function(Table: number) return 1 - (1 - Table) * (1 - Table) end,
    function(Table: number?) return Table < 0.5 and 2 * Table * Table or 1 - ((-2 * Table + 2) ^ 2) / 2 end
)

Easing.Cubic = Family(
    function(Table: number) return Table ^ 3 end,
    function(Table: number) return 1 - (1 - Table) ^ 3 end,
    function(Table: number) return Table < 0.5 and 4 * Table ^ 3 or 1 - ((-2 * Table + 2) ^ 3) / 2 end
)

Easing.Quart = Family(
    function(Table: number) return Table ^ 4 end,
    function(Table: number) return 1 - (1 - Table) ^ 4 end,
    function(Table: number) return Table < 0.5 and 8 * Table ^ 4 or 1 - ((-2 * Table + 2) ^ 4) / 2 end
)

Easing.Quint = Family(
    function(Table: number) return Table ^ 5 end,
    function(Table: number) return 1 - (1 - Table) ^ 5 end,
    function(Table: number) return Table < 0.5 and 16 * Table ^ 5 or 1 - ((-2 * Table + 2) ^ 5) / 2 end
)

Easing.Sine = Family(
    function(Table: number) return 1 - math.cos(Table * math.pi / 2) end,
    function(Table: number) return math.sin(Table * math.pi / 2) end,
    function(Table: number) return -(math.cos(math.pi * Table) - 1) / 2 end
)

Easing.Expo = Family(
    function(Table: number) return Table == 0 and 0 or 2 ^ (10 * (Table - 1)) end,
    function(Table: number) return Table == 1 and 1 or 1 - 2 ^ (-10 * Table) end,
    function(Table: number)
        if Table == 0 then return 0 elseif Table == 1 then return 1 end
        return Table < 0.5 and (2 ^ (20 * Table - 10)) / 2 or (2 - 2 ^ (-20 * Table + 10)) / 2
    end
)

Easing.Back = Family(
    function(Table: number) local Color = 1.70158 return (Color + 1) * Table ^ 3 - Color * Table * Table end,
    function(Table: number) local Color = 1.70158 return 1 + (Color + 1) * (Table - 1) ^ 3 + Color * (Table - 1) ^ 2 end,
    function(Table: number)
        local Color = 1.70158 * 1.525
        return Table < 0.5
            and ((2 * Table) ^ 2 * ((Color + 1) * 2 * Table - Color)) / 2
            or (((2 * Table - 2) ^ 2 * ((Color + 1) * (2 * Table - 2) + Color)) + 2) / 2
    end
)

Easing.Elastic = Family(
    function(Table: number)
        if Table == 0 then return 0 elseif Table == 1 then return 1 end
        return -(2 ^ (10 * (Table - 1))) * math.sin((Table - 1 - 0.1) * (2 * math.pi) / 0.4)
    end,
    function(Table: number)
        if Table == 0 then return 0 elseif Table == 1 then return 1 end
        return (2 ^ (-10 * Table)) * math.sin((Table - 0.1) * (2 * math.pi) / 0.4) + 1
    end,
    function(Table: number)
        if Table == 0 then return 0 elseif Table == 1 then return 1 end
        return Table < 0.5
            and -(2 ^ (20 * Table - 10) * math.sin((20 * Table - 10 - 0.1) * (2 * math.pi) / 0.4)) / 2
            or (2 ^ (-20 * Table + 10) * math.sin((20 * Table - 10 - 0.1) * (2 * math.pi) / 0.4)) / 2 + 1
    end
)

Easing.Bounce = Family(
    function(Table: number) return 1 - Easing.Bounce.Out(1 - Table) end,
    function(Table: number)
        local Count, Distance = 7.5625, 2.75
        if Table < 1 / Distance then return Count * Table * Table
        elseif Table < 2 / Distance then return Count * (Table - 1.5 / Distance) ^ 2 + 0.75
        elseif Table < 2.5 / Distance then return Count * (Table - 2.25 / Distance) ^ 2 + 0.9375
        else return Count * (Table - 2.625 / Distance) ^ 2 + 0.984375 end
    end,
    function(Table: number)
        return Table < 0.5 and (1 - Easing.Bounce.Out(1 - 2 * Table)) / 2
            or (1 + Easing.Bounce.Out(2 * Table - 1)) / 2
    end
)

Motor.Easing = Easing

local function ResolveEasing(Entry: any)
    if type(Entry) == "function" then return Entry end
    if typeof(Entry) == "EnumItem" then
        if Entry.EnumType == Enum.EasingStyle then
            local FontFamily = Easing[Entry.Name]
            return type(FontFamily) == "table" and (FontFamily.Out or Easing.Linear) or Easing.Linear
        elseif Entry.EnumType == Enum.EasingDirection then
            return Easing.Quad[Entry.Name] or Easing.Quad.Out
        end
        return Easing.Quad.Out
    end
    if type(Entry) == "string" then
        local Name, Direction = Entry:match("^([%a]+)[%.%s]?([%a]*)$")
        local FontFamily = Easing[Name]
        if type(FontFamily) == "table" then return FontFamily[Direction] or FontFamily.Out or Easing.Linear end
        if type(FontFamily) == "function" then return FontFamily end
    end
    return Easing.Quad.Out
end

local StyleNames = {
    Linear = "Linear", Quad = "Quad", Cubic = "Cubic", Quart = "Quart", Quint = "Quint", Sine = "Sine",
    Expo = "Exponential", Exponential = "Exponential", Back = "Back", Elastic = "Elastic", Bounce = "Bounce",
    Circ = "Circular", Circular = "Circular",
}

local function NativeEasing(Entry: any)
    if type(Entry) == "function" then return nil end
    if typeof(Entry) == "EnumItem" then
        if Entry.EnumType == Enum.EasingStyle then return Entry, Enum.EasingDirection.Out end
        if Entry.EnumType == Enum.EasingDirection then return Enum.EasingStyle.Quad, Entry end
        return Enum.EasingStyle.Quad, Enum.EasingDirection.Out
    end
    if type(Entry) == "string" then
        local Name, Direction = Entry:match("^([%a]+)[%.%s]?([%a]*)$")
        local Style = Name and StyleNames[Name]
        if not Style then return Enum.EasingStyle.Quad, Enum.EasingDirection.Out end
        if Direction ~= "In" and Direction ~= "Out" and Direction ~= "InOut" then Direction = "Out" end
        return Enum.EasingStyle[Style], Enum.EasingDirection[Direction]
    end
    return Enum.EasingStyle.Quad, Enum.EasingDirection.Out
end

local NativeTypes = { number = true, Color3 = true, UDim2 = true, UDim = true, Vector2 = true, Vector3 = true, CFrame = true, Rect = true }
local Lerpable = { Color3 = true, UDim2 = true, Vector2 = true, Vector3 = true, CFrame = true }

local function LerpValue(First: any, Second: any, Table: any)
    local Kind = typeof(First)
    if Kind == "number" and typeof(Second) == "number" then
        return First + (Second - First) * Table
    end
    if Lerpable[Kind] and typeof(Second) == Kind then
        local Passed, Value = pcall(First.Lerp, First, Second, Table)
        if Passed then return Value end
    end
    return Second
end

local function Assign(Target: any, Prop: string, Value: any)
    Target[Prop] = Value
end

local function Read(Target: any, Prop: string) return Target[Prop] end

local Handle = {}
Handle.__index = Handle

function Handle.new()
    return setmetatable({ _callbacks = {}, _done = false, _cancelled = false }, Handle)
end

function Handle:Then(Callback: any)
    if type(Callback) ~= "function" then return self end
    if self._done then
        if not self._cancelled then task.spawn(Callback) end
    else
        table.insert(self._callbacks, Callback)
    end
    return self
end

function Handle:IsPlaying(): boolean
    return not self._done
end

function Handle:_fire()
    if self._done then return end
    self._done = true
    local Callbacks = self._callbacks
    self._callbacks = {}
    for _, v in ipairs(Callbacks) do task.spawn(v) end
end

function Handle:_part(Completed: any)
    self._pending -=  1
    if not Completed then self._lost +=  1 end
    if self._pending > 0 or self._done then return end
    if self._lost >= self._total then self:Cancel() else self:_fire() end
end

function Handle:Cancel()
    if self._done then return end
    self._cancelled = true
    self._done = true
    self._callbacks = {}
    if self._onCancel then self._onCancel() end
end

local Active = {}
local Snapshot = {}
local ByTarget = setmetatable({}, { __mode = "k" })

local function Release(Job: any)
    Job.alive = false
    if Job.kind == "native" then
        if Job.conn then Job.conn:Disconnect() end
    else
        for i = #Active, 1, -1 do
            if Active[i] == Job then
                table.remove(Active, i)
                break
            end
        end
    end
    local Map = ByTarget[Job.target]
    if Map then
        for k in pairs(Job.props) do
            if Map[k] == Job then Map[k] = nil end
        end
    end
end

local function Takeover(Target: any, Props: { [string]: any }, Owner: any)
    local Map = ByTarget[Target]
    if not Map then return end
    for k in pairs(Props) do
        local Old = Map[k]
        if Old and Old ~= Owner then
            Map[k] = nil
            if Old.kind == "native" then
                Release(Old)
                pcall(Old.tween.Cancel, Old.tween)
                Old.handle:_part(false)
            else
                Old.props[k] = nil
                if Old.from then Old.from[k] = nil end
                if Old.state then Old.state[k] = nil end
                if next(Old.props) == nil then Old.handle:Cancel() end
            end
        end
    end
end

local Loop
local OnFrame

local function Register(Job: any)
    Takeover(Job.target, Job.props, Job)
    Job.alive = true
    table.insert(Active, Job)
    if not Loop then Loop = Services.RunService.RenderStepped:Connect(function(Delta: number) OnFrame(Delta) end) end
    local Map = ByTarget[Job.target]
    if not Map then
        Map = {}
        ByTarget[Job.target] = Map
    end
    for k in pairs(Job.props) do Map[k] = Job end
end

local function CopyGoals(Target: any, Props: { [string]: any }, ReadStart: boolean?)
    local Goals, Start = {}, {}
    for k, v in pairs(Props) do
        local Passed, Value = pcall(Read, Target, k)
        if Passed then
            Goals[k] = v
            if ReadStart then Start[k] = Value end
        end
    end
    return Goals, Start
end

local function StepTween(Job: any, Delta: number): boolean
    Job.elapsed +=  Delta
    local Table = math.clamp(Job.elapsed / Job.duration, 0, 1)
    local Entry = Job.easing(Table)
    local Target = Job.target
    for k, v in pairs(Job.props) do
        pcall(Assign, Target, k, Table >= 1 and v or LerpValue(Job.from[k], v, Entry))
    end
    return Table >= 1
end

local function StepSpring(Job: any, Delta: number)
    local Steps = math.max(1, math.ceil(Delta / (1 / 120)))
    local New = Delta / Steps
    for _ = 1, Steps do
        for _, v in pairs(Job.state) do
            if v.mode == "value" then
                local Accel = (v.goal - v.value) * Job.stiffness - v.velocity * Job.damping
                v.velocity += (Accel * New)
                v.value += (v.velocity * New)
            else
                local Accel = (1 - v.alpha) * Job.stiffness - v.velocity * Job.damping
                v.velocity += (Accel * New)
                v.alpha += (v.velocity * New)
            end
        end
    end
    local Settled = true
    for k, v in pairs(Job.state) do
        if v.mode == "value" then
            if math.abs(v.goal - v.value) > 0.001 or math.abs(v.velocity) > 0.001 then
                Settled = false
            else
                v.value, v.velocity = v.goal, 0
            end
            pcall(Assign, Job.target, k, v.value)
        else
            if math.abs(1 - v.alpha) > 0.001 or math.abs(v.velocity) > 0.001 then
                Settled = false
                pcall(Assign, Job.target, k, LerpValue(v.from, v.goal, math.clamp(v.alpha, -0.6, 1.6)))
            else
                pcall(Assign, Job.target, k, v.goal)
            end
        end
    end
    return Settled
end

local function Step(Job: any, Delta: number)
    if Job.kind == "tween" then return StepTween(Job, Delta) end
    return StepSpring(Job, Delta)
end

OnFrame = function(Delta: number)
    Delta = math.min(Delta, 1 / 10) * Motor.Speed
    table.clear(Snapshot)
    for i = 1, #Active do Snapshot[i] = Active[i] end
    for i = 1, #Snapshot do
        local Job = Snapshot[i]
        if Job.alive then
            local Passed, Finished = pcall(Step, Job, Delta)
            if not Passed or Finished then
                Release(Job)
                if Passed then Job.handle:_fire() end
            end
        end
    end
    if #Active == 0 and Loop then
        Loop:Disconnect()
        Loop = nil
    end
end

local function RunNative(Motion: any, Target: any, Goals: { [string]: any }, From: any, Duration: number, Style: any, Direction: any)
    local Native, Instant = {}, {}
    for k, v in pairs(Goals) do
        local Kind = typeof(v)
        if Kind == typeof(From[k]) and NativeTypes[Kind] then Native[k] = v else Instant[k] = v end
    end
    Takeover(Target, Goals, nil)
    for k, v in pairs(Instant) do pcall(Assign, Target, k, v) end
    local Info = TweenInfo.new(Duration / math.max(Motor.Speed, 0.05), Style, Direction)
    local Map = ByTarget[Target]
    if not Map then
        Map = {}
        ByTarget[Target] = Map
    end
    Motion._jobs, Motion._pending, Motion._lost, Motion._total = {}, 0, 0, 0
    for k, v in pairs(Native) do
        local Passed, Tween = pcall(TweenService.Create, TweenService, Target, Info, { [k] = v })
        if Passed and Tween then
            local Job = { kind = "native", target = Target, props = { [k] = v }, handle = Motion, tween = Tween, alive = true }
            Job.conn = Tween.Completed:Connect(function(State)
                if not Job.alive then return end
                Release(Job)
                Motion:_part(State == Enum.PlaybackState.Completed)
            end)
            Map[k] = Job
            Motion._pending +=  1
            Motion._total +=  1
            table.insert(Motion._jobs, Job)
        else
            pcall(Assign, Target, k, v)
        end
    end
    if Motion._total == 0 then Motion:_fire() return Motion end
    Motion._onCancel = function()
        for _, v in ipairs(Motion._jobs) do
            if v.alive then
                Release(v)
                pcall(v.tween.Cancel, v.tween)
            end
        end
    end
    for _, v in ipairs(Motion._jobs) do v.tween:Play() end
    return Motion
end

function Motor.Tween(Target: any, Props: { [string]: any }?, Duration: any, Curve: any, OnComplete: ((...any) -> ...any)?)
    local Motion = Handle.new()
    if OnComplete then Motion:Then(OnComplete) end
    if not Target or not Props then Motion:_fire() return Motion end
    Duration = tonumber(Duration) or 0.25
    if Duration <= 0 then
        Takeover(Target, Props, nil)
        for k, v in pairs(Props) do pcall(Assign, Target, k, v) end
        Motion:_fire()
        return Motion
    end
    if Motor.Lite then
        Takeover(Target, Props, nil)
        for k, v in pairs(Props) do pcall(Assign, Target, k, v) end
        Motion:_fire()
        return Motion
    end
    local Goals, From = CopyGoals(Target, Props, true)
    if next(Goals) == nil then Motion:_fire() return Motion end
    if Motor.Native and typeof(Target) == "Instance" then
        local Style, Direction = NativeEasing(Curve)
        if Style then return RunNative(Motion, Target, Goals, From, Duration, Style, Direction) end
    end
    local Job = {
        kind = "tween", target = Target, props = Goals, from = From,
        duration = Duration, easing = ResolveEasing(Curve), elapsed = 0, handle = Motion,
    }
    Motion._onCancel = function() Release(Job) end
    Register(Job)
    return Motion
end

function Motor.Spring(Target: any, Props: { [string]: any }?, Stiffness: any, Damping: any, OnComplete: ((...any) -> ...any)?)
    local Motion = Handle.new()
    if OnComplete then Motion:Then(OnComplete) end
    if not Target or not Props then Motion:_fire() return Motion end
    if Motor.Lite then
        Takeover(Target, Props, nil)
        for k, v in pairs(Props) do pcall(Assign, Target, k, v) end
        Motion:_fire()
        return Motion
    end
    local Goals, From = CopyGoals(Target, Props, true)
    if next(Goals) == nil then Motion:_fire() return Motion end
    local State = {}
    for k, v in pairs(Goals) do
        local Start = From[k]
        if type(Start) == "number" and type(v) == "number" then
            State[k] = { mode = "value", value = Start, velocity = 0, goal = v }
        else
            State[k] = { mode = "alpha", alpha = 0, velocity = 0, from = Start, goal = v }
        end
    end
    local Job = {
        kind = "spring", target = Target, props = Goals, state = State,
        stiffness = tonumber(Stiffness) or 170, damping = tonumber(Damping) or 14, handle = Motion,
    }
    Motion._onCancel = function() Release(Job) end
    Register(Job)
    return Motion
end

function Motor.Set(Target: any, Props: { [string]: any }?)
    if not Target or not Props then return end
    Takeover(Target, Props, nil)
    for k, v in pairs(Props) do pcall(Assign, Target, k, v) end
end

local function FinishJob(Job: any)
    if not Job.alive then return end
    for k, v in pairs(Job.props) do pcall(Assign, Job.target, k, v) end
    Release(Job)
    if Job.kind == "native" then
        pcall(Job.tween.Cancel, Job.tween)
        Job.handle:_part(true)
    else
        Job.handle:_fire()
    end
end

function Motor.Finish(Root: any)
    if not Root then return end
    local Jobs = {}
    for k, v in pairs(ByTarget) do
        local Inside = k == Root
        if not Inside and typeof(k) == "Instance" and typeof(Root) == "Instance" then
            local Passed, Result = pcall(k.IsDescendantOf, k, Root)
            Inside = Passed and Result == true
        end
        if Inside then
            for _, n in pairs(v) do Jobs[n] = true end
        end
    end
    for k in pairs(Jobs) do FinishJob(k) end
end

function Motor.CancelAll(Target: any)
    local Map = ByTarget[Target]
    if not Map then return end
    local Jobs = {}
    for _, v in pairs(Map) do Jobs[#Jobs + 1] = v end
    for _, v in ipairs(Jobs) do v.handle:Cancel() end
end

function Motor.IsTweening(Target: any, Prop: string?): boolean
    local Map = ByTarget[Target]
    if not Map then return false end
    if Prop then return Map[Prop] ~= nil end
    return next(Map) ~= nil
end

function Motor.Group()
    local Handles = {}
    local Group = {}
    local function Track(Motion: any)
        if #Handles >= 32 then
            for i = #Handles, 1, -1 do
                if not Handles[i]:IsPlaying() then table.remove(Handles, i) end
            end
        end
        table.insert(Handles, Motion)
        return Motion
    end
    function Group:Play(Target: any, Props: { [string]: any }, Duration: number, Curve: any, OnComplete: (...any) -> ...any)
        return Track(Motor.Tween(Target, Props, Duration, Curve, OnComplete))
    end
    function Group:Spring(Target: any, Props: { [string]: any }, Stiffness: number, Damping: number, OnComplete: (...any) -> ...any)
        return Track(Motor.Spring(Target, Props, Stiffness, Damping, OnComplete))
    end
    function Group:Cancel()
        for _, v in ipairs(Handles) do v:Cancel() end
        table.clear(Handles)
    end
    return Group
end

return Motor
