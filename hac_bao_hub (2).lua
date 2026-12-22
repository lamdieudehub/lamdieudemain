--[[======================================================================================
    HẮC BÀO HUB — ENUM GUARD (đợt 8)
    ------------------------------------------------------------------------
    LỖI THỰC TẾ TỪ MÁY NGƯỜI DÙNG (executor mobile):
        "Fill is not a valid member of \"Enum.ScaleType\""  tại MakeWindow
    Executor cắt bớt bảng Enum nên CHỈ CẦN thiếu 1 member là cả MakeWindow chết
    giữa chừng -> cửa sổ UI dựng dở, không tab nào lên.

    CÁCH CHỮA: bọc global Enum bằng một bảng tra cứu mềm:
      * executor CÓ member  -> trả đúng enum thật (hành vi không đổi 100%)
      * executor THIẾU      -> trả "giá trị thế" (sentinel) có tostring đúng
        "Enum.A.B"; khi gán vào thuộc tính thật thì Roblox từ chối -> đã có
        pcall trong new() của thư viện bỏ qua thuộc tính đó (giữ mặc định),
        còn các phép SO SÁNH trong thư viện đã đổi sang so theo TÊN (IS())
        nên cảm ứng/chạm vẫn hoạt động.
    Không sửa 122 chỗ dùng enum rải khắp script -> rủi ro thấp, phủ toàn bộ.
========================================================================================]]
do
    local real = Enum
    local tblCache, memCache = {}, {}

    local function realMember(tblName, itemName)
        local ok, tbl = pcall(function() return real[tblName] end)
        if not ok or tbl == nil then return nil end
        local ok2, v = pcall(function() return tbl[itemName] end)
        if not ok2 or v == nil then return nil end
        return v
    end

    local function member(tblName, itemName)
        local path = tblName .. "." .. itemName
        local hit = memCache[path]
        if hit ~= nil then
            if hit == false then return nil end
            return hit
        end
        local v = realMember(tblName, itemName)
        if v == nil then
            -- executor thiếu member này: sentinel có tostring đúng chuẩn Roblox
            v = setmetatable({}, { __tostring = function() return "Enum." .. path end })
        end
        memCache[path] = v
        return v
    end

    local function enumTable(tblName)
        local t = tblCache[tblName]
        if not t then
            t = setmetatable({}, {
                __index = function(_, k) return member(tblName, k) end,
                __tostring = function() return "Enum." .. tblName end,
            })
            tblCache[tblName] = t
        end
        return t
    end

    Enum = setmetatable({}, {
        __index = function(_, k) return enumTable(k) end,
        __tostring = function() return "Enum" end,
    })
end
if not game:IsLoaded() then
    game.Loaded:Wait()
end

task.wait(1)

local Players     = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

local StarterGui = game:GetService("StarterGui")
local plr       = Players.LocalPlayer

if game.PlaceId == 2753915549 or game.PlaceId == 85211729168715 then
    World1 = true
elseif game.PlaceId == 4442272183 or game.PlaceId == 79091703265657 then
    World2 = true
elseif game.PlaceId == 7449423635 or game.PlaceId == 100117331123089 then
    World3 = true
end

local ReplicatedStorage = game:GetService("ReplicatedStorage")
if getgenv().team and getgenv().team ~= "" then
    ReplicatedStorage.Remotes.CommF_:InvokeServer("SetTeam", getgenv().team)
end

task.wait(5)
-- ============================================================================
-- ENGINE FAST ATTACK + AUTO SHOOT GUN   (lấy từ source RealKidHub)
-- ----------------------------------------------------------------------------
-- Bản cũ của LAMDIEUDEzz gửi gói RegisterHit sai: remote tìm bằng WaitForChild
-- cứng (treo vĩnh viễn nếu game đổi cấu trúc), chữ ký hardcode "078da341",
-- chỉ gửi HumanoidRootPart của tối đa 3 quái  =>  quái KHÔNG mất máu => không farm được.
-- Engine này dùng đúng cơ chế của RealKidHub: tự dò remote (kể cả remote lồng),
-- chữ ký động theo UserId, gửi toàn bộ BasePart của tối đa 8 quái, và gửi thêm
-- remote "có Id" của bản Net mới (tên remote bị XOR + seed).
--
-- KHÔNG thêm UI mới - chỉ đọc đúng các công tắc đã có sẵn trên UI LAMDIEUDEzz:
--   [Farm] Fast Attack                  -> getgenv().FastAttackOn
--   [Farm] Auto Farm Mastery Fruits M1  -> getgenv().AutoFarmMasteryFruitM1
--   [Farm] Auto Farm Mastery Gun        -> getgenv().AutoFarmMasteryGun
-- Chỉ đánh QUÁI trong workspace.Enemies, không đánh người chơi.
-- ============================================================================
task.spawn(function()
    local env = getgenv()
    local RS  = game:GetService("ReplicatedStorage")
    local UIS = game:GetService("UserInputService")
    local lp  = game:GetService("Players").LocalPlayer

    local modules       = RS:WaitForChild("Modules")
    local NetFolder     = modules:WaitForChild("Net")
    local EnemiesFolder = workspace:WaitForChild("Enemies")

    local Engine = { melee = 0, fruit = 0, shots = 0, note = "" }
    env.LDZ_Engine = Engine

    -- một số executor không có đủ hàm debug -> phải có bản dự phòng
    local dbg           = debug
    local xgetgc        = getgc        or function() return {} end
    local xislclosure   = islclosure   or function() return false end
    local xgetupvalues  = getupvalues  or function() return {} end
    local xgetinfo      = (dbg and dbg.getinfo)      or function() return nil end
    local xgetconstants = (dbg and dbg.getconstants) or function() return {} end
    local xcloneref     = cloneref     or function(o) return o end

    -- ---------- [A] FAST GUN (bắn súng tự động) ----------
    local FastGun = {
        fn = nil, assist = nil, looked = 0,
        heat = {}, last = {}, data = {},
        Distance = 500,
        ShootsPerTarget = { ["Dual Flintlock"] = 2 },

        -- redz hub: thông số CỨNG cho súng đặc biệt.
        -- CombatUtil:GetWeaponData() không phải lúc nào cũng trả về ShootStyle /
        -- OverheatLimit cho Dragonstorm => GunReady() luôn false => M1 gun không bắn.
        ShootStyles = {
            ["Skull Guitar"] = "TAP",
            Bazooka          = "Position",
            Cannon           = "Position",
            Dragonstorm      = "Overheat",
        },
        OverheatData = {
            Dragonstorm = { MaxOverheat = 3, Cooldown = 0, Distance = 500 },
        },

        input = {
            UserInputType = (UIS.TouchEnabled and not UIS.MouseEnabled)
                and Enum.UserInputType.Touch or Enum.UserInputType.MouseButton1,
            Position = Vector3.zero,
        },
    }

    local CombatUtil
    local function GetCombatUtil()
        if CombatUtil == nil then
            CombatUtil = false
            pcall(function() CombatUtil = require(modules:WaitForChild("CombatUtil", 5)) end)
        end
        return CombatUtil or nil
    end

    -- dò hàm bắn súng thật của game trong GC (giống RealKidHub)
    local function ResolveShootGun()
        if FastGun.fn then return FastGun.fn end
        if tick() - FastGun.looked < 3 then return nil end
        FastGun.looked = tick()
        pcall(function()
            for _, fn in ipairs(xgetgc(false)) do
                if type(fn) == "function" and xislclosure(fn) then
                    local info = xgetinfo(fn)
                    if info and info.numparams == 2 then
                        local okC, consts = pcall(xgetconstants, fn)
                        if okC and type(consts) == "table"
                            and table.find(consts, "LocalShotsLeft")
                            and table.find(consts, "LocalTotalShots") then
                            FastGun.fn = fn
                            break
                        end
                    end
                end
            end
        end)
        if FastGun.fn then
            pcall(function()
                for _, up in ipairs(xgetupvalues(FastGun.fn)) do
                    if type(up) == "table" and type(rawget(up, "getTargetInfo")) == "function" then
                        FastGun.assist = up
                        break
                    end
                end
            end)
        end
        return FastGun.fn
    end

    local function GunData(n)
        local d = FastGun.data[n]
        if d then return d end
        local cu = GetCombatUtil()
        local ok, w = pcall(function() return cu and cu:GetWeaponData(n) end)
        local src = (ok and type(w) == "table") and w or {}
        d = {}
        for k, v in pairs(src) do d[k] = v end   -- copy: không sửa bảng của game
        -- bù thông số redz hub khi game cung cấp thiếu
        local st = FastGun.ShootStyles[n]
        if st and (d.ShootStyle == nil or d.ShootStyle == "") then d.ShootStyle = st end
        local ov = FastGun.OverheatData[n]
        if ov then
            if d.ShootStyle == nil then d.ShootStyle = "Overheat" end
            if d.OverheatLimit == nil then d.OverheatLimit = ov.MaxOverheat end
            if d.Cooldown == nil then d.Cooldown = ov.Cooldown end
            if d.Distance == nil then d.Distance = ov.Distance end
        end
        FastGun.data[n] = d
        return d
    end

    -- tầm bắn tối đa của từng khẩu (redz hub: Dragonstorm = 500)
    local function GunDistance(nm)
        local d = GunData(nm)
        return tonumber(d.Distance) or tonumber(FastGun.Distance) or 500
    end

    local function AimPartOf(c)
        if typeof(c) == "Vector3" then return { CFrame = CFrame.new(c), Position = c } end
        if typeof(c) == "CFrame"  then return { CFrame = c, Position = c.Position } end
        if typeof(c) ~= "Instance" then return nil end
        if c:IsA("BasePart") then return c end
        local p = c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Hitbox") or c.PrimaryPart
        if p then return p end
        local ok, piv = pcall(function() return c:GetPivot() end)
        return (ok and piv) and { CFrame = piv, Position = piv.Position } or nil
    end

    local function GunReady(tool, data)
        local now = tick()
        local cd  = tonumber(data.Cooldown) or 0.2
        local shootStyle = data.ShootStyle
        -- RealKid gọi là "Gatling", redz gọi là "Overheat": cùng một cơ chế quá nhiệt
        if shootStyle == "Gatling" or shootStyle == "Overheat" then
            local limit = (tonumber(data.OverheatLimit) or tonumber(data.MaxOverheat) or 3) - 0.1
            local st = FastGun.heat[tool.Name]
            if not st then st = { heat = 0, cooling = false, prev = now } FastGun.heat[tool.Name] = st end
            local dt = now - st.prev
            st.prev = now
            if st.cooling or dt > 0.4 then
                st.heat = math.max(st.heat - dt, 0)
                if st.heat <= 0 then st.cooling = false end
            else
                st.heat = st.heat + dt
                if st.heat >= limit then st.cooling = true end
            end
            if st.cooling then return false end
        else
            if not tool.Enabled then return false end
            if (tonumber(tool:GetAttribute("LocalShotsLeft")) or 1) < 1 then return false end
            local cu = GetCombatUtil()
            if cu then
                local okR, reloading = pcall(function() return cu:IsGunReloading(tool) end)
                if okR and reloading then return false end
            end
        end
        return now - (FastGun.last[tool.Name] or 0) >= cd
    end

    local function GunCooling(name)
        local st = FastGun.heat[name]
        if not st or not st.cooling then return false end
        local dt = tick() - st.prev
        if st.heat - dt <= 0 then
            st.heat, st.cooling, st.prev = 0, false, tick()
            return false
        end
        return true
    end

    -- target: model/Instance cần bắn.  preferGun: tên súng ưu tiên (vd "Dragonstorm")
    local function ShootGunAt(target, preferGun)
        if not (target and target.Parent) then return false end
        local tool = EquipGun(preferGun)
        if not tool or tool.ToolTip ~= "Gun" then return false end
        if GunCooling(tool.Name) then return false end

        -- redz hub fn17: chống kẹt reload + bỏ giới hạn đạn phía client.
        -- PHẢI đặt TRƯỚC GunReady vì GunReady đọc thuộc tính LocalShotsLeft.
        pcall(function()
            tool.Enabled = true
            tool:SetAttribute("IsReloading_Client", false)
            tool:SetAttribute("LocalShotsLeft", 100)
            tool:SetAttribute("LocalTotalShots", (tool:GetAttribute("LocalTotalShots") or 0) + 1)
        end)

        local fn  = ResolveShootGun()
        local aim = AimPartOf(target)
        if not fn or not aim then return false end
        local data = GunData(tool.Name)
        if not GunReady(tool, data) then return false end

        local now   = tick()
        local cd    = tonumber(data.Cooldown) or 0.2
        local shots = FastGun.ShootsPerTarget[tool.Name] or 1
        if data.ShootStyle == "Gatling" then
            shots = math.clamp(math.floor((now - (FastGun.last[tool.Name] or 0)) / cd), 1, 3)
        end
        FastGun.last[tool.Name] = now

        local assist  = FastGun.assist
        local origGet = assist and assist.getTargetInfo
        if assist then
            assist.getTargetInfo = function() return { Part = aim } end
        end
        local fired = 0
        for _ = 1, shots do
            if pcall(fn, tool, FastGun.input) then fired = fired + 1 end
        end
        if assist then assist.getTargetInfo = origGet end
        return fired > 0
    end

    -- ---------- [B] tiện ích dò remote ----------
    local function findNet(name)
        local r = NetFolder:FindFirstChild(name)
        if r then return r end
        for _, v in ipairs(NetFolder:GetDescendants()) do
            if v:IsA("RemoteEvent") and v.Name == name then return v end
        end
        return nil
    end

    -- remote "có attribute Id" dùng cho RegisterHit bản Net mới
    local newRemote, newRemoteId
    local function scanRemote(n)
        if n:IsA("RemoteEvent") and n:GetAttribute("Id") then
            newRemote, newRemoteId = n, n:GetAttribute("Id")
        end
    end
    for _, folderName in ipairs({ "Util", "Common", "Remotes", "Assets", "FX" }) do
        local folder = RS:FindFirstChild(folderName)
        if folder then
            for _, c in ipairs(folder:GetChildren()) do scanRemote(c) end
            pcall(function() folder.ChildAdded:Connect(scanRemote) end)
        end
    end

    local okNet, NetModule = pcall(function()
        local ms = NetFolder:IsA("ModuleScript") and NetFolder or NetFolder:FindFirstChildWhichIsA("ModuleScript")
        return ms and require(ms) or nil
    end)

    local function nearestEnemy(origin, maxDist)
        local best, bestD = nil, maxDist
        for _, m in ipairs(EnemiesFolder:GetChildren()) do
            local hum = m:FindFirstChildOfClass("Humanoid")
            local hrp = m:FindFirstChild("HumanoidRootPart")
            if hum and hrp and hum.Health > 0 then
                local d = (hrp.Position - origin).Magnitude
                if d < bestD then best, bestD = m, d end
            end
        end
        return best, bestD
    end

    -- ---------- [C] FAST ATTACK (Melee / Sword) ----------
    local function attackMelee(root)
        local range = tonumber(env.FastAttackRange) or 60
        local parts, mobs = {}, 0
        for _, m in ipairs(EnemiesFolder:GetChildren()) do
            local hum = m:FindFirstChildOfClass("Humanoid")
            local hrp = m:FindFirstChild("HumanoidRootPart")
            if hum and hrp and hum.Health > 0 and (hrp.Position - root.Position).Magnitude <= range then
                mobs = mobs + 1
                for _, bp in ipairs(m:GetChildren()) do
                    if bp:IsA("BasePart") then parts[#parts + 1] = { m, bp } end
                end
                if mobs >= 8 then break end
            end
        end
        if #parts == 0 then return false end

        local head = parts[1][1]:FindFirstChild("Head") or parts[1][2]

        local registerAttack = findNet("RE/RegisterAttack")
        local registerHit    = findNet("RE/RegisterHit")

        if registerAttack then
            pcall(function() registerAttack:FireServer(0.1) end)
        end
        if okNet and type(NetModule) == "table" and NetModule.RemoteEvent then
            pcall(function() NetModule:RemoteEvent("RegisterHit", true) end)
        end
        if registerHit then
            -- chữ ký ĐỘNG (bản cũ hardcode "078da341" nên server từ chối)
            local sig = tostring(lp.UserId):sub(2, 4) .. tostring(coroutine.running()):sub(11, 15)
            pcall(function() registerHit:FireServer(head, parts, {}, sig) end)
        end
        -- bản Net mới: gửi thêm remote có attribute "Id", tên remote bị XOR
        if newRemote and newRemoteId then
            pcall(function()
                local seed = 0
                local sd = NetFolder:FindFirstChild("seed")
                if sd then
                    local okS, v = pcall(function() return sd:InvokeServer() end)
                    if okS and tonumber(v) then seed = v end
                end
                local target = xcloneref(newRemote)
                target:FireServer(
                    string.gsub("RE/RegisterHit", ".", function(c)
                        return string.char(bit32.bxor(string.byte(c), math.floor(workspace:GetServerTimeNow() / 10 % 10) + 1))
                    end),
                    bit32.bxor(newRemoteId + 909090, seed * 2),
                    head,
                    parts
                )
            end)
        end

        Engine.melee = Engine.melee + 1
        return true
    end

    -- ---------- [D] M1 TRÁI ÁC QUỶ ----------
    local function attackFruit(root, tool)
        local n = string.lower(tool.Name)
        -- Light / Ice không dùng LeftClickRemote
        if string.find(n, "light", 1, true) or string.find(n, "ice", 1, true) then return false end
        local re = tool:FindFirstChild("LeftClickRemote")
        if not (re and re:IsA("RemoteEvent")) then return false end
        local target = nearestEnemy(root.Position, tonumber(env.FastAttackRange) or 60)
        if not target then return false end
        local hrp = target:FindFirstChild("HumanoidRootPart")
        if not hrp then return false end
        local dir = hrp.Position - root.Position
        if dir.Magnitude < 0.01 then return false end
        local okF = pcall(function() re:FireServer(dir.Unit, 1) end)
        if not okF then return false end
        Engine.fruit = Engine.fruit + 1
        return true
    end

    -- ---------- [D2] EQUIP GUN (redz hub fn17) ----------
    -- Nếu đang không cầm súng thì tự lấy súng trong balo ra cầm.
    -- preferName: ưu tiên một khẩu cụ thể (vd "Dragonstorm"); bỏ trống = khẩu đầu tiên.
    local function EquipGun(preferName)
        local char = lp.Character
        if not char then return nil end
        local cur = char:FindFirstChildOfClass("Tool")
        if cur and cur.ToolTip == "Gun" then
            if not preferName or cur.Name == preferName then return cur end
        end
        local hum = char:FindFirstChildOfClass("Humanoid")
        local bp  = lp:FindFirstChildOfClass("Backpack") or lp:FindFirstChild("Backpack")
        if not (hum and bp) then return cur end
        -- lượt 1: tìm đúng khẩu được ưu tiên (không ưu tiên thì lấy khẩu đầu tiên)
        -- lượt 2: nếu khẩu ưu tiên không có trong balo -> lấy bất kỳ khẩu súng nào
        for pass = 1, 2 do
            for _, c in ipairs(bp:GetChildren()) do
                if c:IsA("Tool") and c.ToolTip == "Gun" then
                    local want
                    if pass == 1 then
                        want = (preferName == nil) or (c.Name == preferName)
                    else
                        want = true
                    end
                    if want then
                        local ok = pcall(function() hum:EquipTool(c) end)
                        if ok then
                            task.wait(0.05)
                            local held = lp.Character and lp.Character:FindFirstChildOfClass("Tool")
                            if held and held.ToolTip == "Gun" then return held end
                        end
                    end
                end
            end
        end
        return cur
    end

    -- ---------- [E] AUTO SHOOT GUN ----------
    local lastFallback = 0
    local function shootGun(root)
        local target = nearestEnemy(root.Position, tonumber(FastGun.Distance) or 400)
        if not target then return end
        if ShootGunAt(target) then
            Engine.shots = Engine.shots + 1
            return
        end
        -- dự phòng: chưa dò ra hàm bắn của game thì gửi thẳng remote
        if not FastGun.fn and (tick() - lastFallback) > 0.12 then
            lastFallback = tick()
            local re  = findNet("RE/ShootGunEvent")
            local hrp = target:FindFirstChild("HumanoidRootPart")
            if re and hrp then
                pcall(function() re:FireServer(hrp.Position, { hrp }) end)
                Engine.shots = Engine.shots + 1
                Engine.note = "gun: dùng remote dự phòng"
            end
        end
    end

    -- ---------- [E2] XUẤT RA NGOÀI cho Sea Event / Raid dùng ----------
    env.LDZ_ShootGun    = ShootGunAt    -- (target, preferGunName) -> bool
    env.LDZ_EquipGun    = EquipGun      -- (preferGunName) -> Tool
    env.LDZ_GunData     = GunData
    env.LDZ_GunReady    = GunReady
    env.LDZ_GunDistance = GunDistance
    env.LDZ_FastGun     = FastGun

    -- ---------- [F] VÒNG LẶP CHÍNH ----------
    local lastMelee, lastFruit, lastShot = 0, 0, 0
    while task.wait() do
        pcall(function()
            local char = lp.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            local hum  = char and char:FindFirstChildOfClass("Humanoid")
            if not root or not hum or hum.Health <= 0 then return end

            local tool = char:FindFirstChildOfClass("Tool")
            if not tool then return end

            local tip = tool.ToolTip
            local now = tick()

            if tip == "Gun" then
                if env.AutoFarmMasteryGun and (now - lastShot) >= 0.05 then
                    lastShot = now
                    shootGun(root)
                end
            elseif tip == "Melee" or tip == "Sword" then
                if env.FastAttackOn and (now - lastMelee) >= (tonumber(env.FastAttackDelay) or 0.07) then
                    lastMelee = now
                    attackMelee(root)
                end
            elseif tip == "Blox Fruit" then
                if env.AutoFarmMasteryFruitM1 and (now - lastFruit) >= 0.12 then
                    lastFruit = now
                    attackFruit(root, tool)
                end
            end
        end)
    end
end)
pcall(function()
    hookfunction(require(game:GetService("ReplicatedStorage").Effect.Container.Death), function() end)
end)
pcall(function()
    hookfunction(require(game:GetService("ReplicatedStorage").Effect.Container.Respawn), function() end)
end)

task.spawn(function()
    local CameraShaker = require(
        ReplicatedStorage:WaitForChild("Util"):WaitForChild("CameraShaker")
    )
    if CameraShaker and CameraShaker.Stop then
        CameraShaker:Stop()
    end
end)

-- ============================================================================
-- HỆ THỐNG QUEST ĐỘNG  (lấy từ source RealKidHub) - giữ nguyên UI
-- ----------------------------------------------------------------------------
-- Bản cũ đọc chữ quest từ PlayerGui.Main.Quest.Container.QuestTitle.Title và
-- TrackedQuestFrame.Frame.header.Text. Game đã đổi GUI (header là Frame, chữ nằm
-- ở header.textLabel, UI mới nằm ở HUDRoot.Root.HUD.CoreSafeArea.QuestWindow)
-- nên hàm cũ error/luôn trả về nil -> vòng farm tưởng "chưa có quest", cứ bay
-- về NPC nhận quest rồi bỏ quest, không bao giờ đánh quái.
-- Ngoài ra bảng level cứng trong CheckQuest() sẽ lỗi thời khi game ra đảo mới,
-- nên ta đọc thẳng dữ liệu quest + điểm spawn quái từ chính game.
-- ============================================================================

-- GÁN CỨNG 15 stud trên đầu quái.
-- (getgenv() sống dai giữa các lần chạy script nên nếu viết "or 30" thì giá trị
--  30 của lần chạy trước vẫn còn -> sửa mặc định không có tác dụng.)
-- Muốn đổi thì set getgenv().LDZ_FarmHeightOverride = số trước khi chạy script.
getgenv().FarmHeight      = tonumber(getgenv().LDZ_FarmHeightOverride) or 15
getgenv().FastAttackRange = tonumber(getgenv().FastAttackRange) or 60
getgenv().FastAttackDelay = tonumber(getgenv().FastAttackDelay) or 0.07

-- trạng thái quest do server đẩy xuống (chính xác hơn đọc GUI)
LDZQuestState = nil
pcall(function()
    local qUpdate = game:GetService("ReplicatedStorage").Remotes:WaitForChild("QuestUpdate", 20)
    qUpdate.OnClientEvent:Connect(function(data)
        LDZQuestState = data
    end)
end)

-- quest không dùng để farm level
LDZQuestBlacklist = { "MarineQuest", "BartiloQuest", "CitizenQuest", "Trainees" }

-- toạ độ NPC nhận quest (bảng của RealKidHub - đã có quest mới Tiki/Submerged/Candy)
LDZQuestNpc = {
    BanditQuest1        = CFrame.new(1049.91, 14.76, 1553.69),
    JungleQuest         = CFrame.new(-1682.12, 50.07, 175.15),
    BuggyQuest1         = CFrame.new(-1151.81, 17.3, 3861.56),
    DesertQuest         = CFrame.new(869.77, 5.9, 4454.12),
    SnowQuest           = CFrame.new(1395.42, 78.03, -1305.22),
    MarineQuest2        = CFrame.new(-4688.98, 5.88, 4226.45),
    SkyQuest            = CFrame.new(-4742.24, 967.4, -745.69),
    PrisonerQuest       = CFrame.new(5201.2, 19.55, 735.93),
    ImpelQuest          = CFrame.new(5318.15, 19.55, 862.04),
    ColosseumQuest      = CFrame.new(-1345.07, 12.48, -2916.7),
    MagmaQuest          = CFrame.new(-5309.46, 18.47, 8487.28),
    FishmanQuest        = CFrame.new(61401.22, 24.94, 1619.03),
    SkyExp1Quest        = CFrame.new(-4316.51, 1087.41, -557.15),
    SkyExp2Quest        = CFrame.new(-5953.78, 5469.44, 2092.76),
    FountainQuest       = CFrame.new(5256.22, 76.09, 4088.06),
    Area1Quest          = CFrame.new(-429.54, 71.77, 1836.18),
    Area2Quest          = CFrame.new(638.44, 71.77, 918.28),
    MarineQuest3        = CFrame.new(-2440.8, 71.71, -3216.07),
    ZombieQuest         = CFrame.new(-5497.06, 47.59, -795.24),
    SnowMountainQuest   = CFrame.new(609.86, 400.12, -5372.26),
    IceSideQuest        = CFrame.new(-6064.07, 15.24, -4902.98),
    FireSideQuest       = CFrame.new(-5428.03, 15.06, -5299.43),
    ShipQuest1          = CFrame.new(1037.8, 125.09, 32911.6),
    ShipQuest2          = CFrame.new(968.81, 125.09, 33244.13),
    FrostQuest          = CFrame.new(5667.66, 26.8, -6486.09),
    ForgottenQuest      = CFrame.new(-3054.53, 239.96, -10144.42),
    PiratePortQuest     = CFrame.new(-449.16, 108.62, 5948),
    DragonCrewQuest     = CFrame.new(6737.78, 127.43, -713.23),
    VenomCrewQuest      = CFrame.new(5212.94, 1004.12, 755.67),
    MarineTreeIsland    = CFrame.new(2484.07, 74.28, -6786.64),
    DeepForestIsland3   = CFrame.new(-10581.66, 330.87, -8761.19),
    DeepForestIsland    = CFrame.new(-13234.04, 331.49, -7625.4),
    DeepForestIsland2   = CFrame.new(-12680.38, 389.97, -9902.02),
    HauntedQuest1       = CFrame.new(-9479.22, 141.22, 5566.09),
    HauntedQuest2       = CFrame.new(-9516.99, 172.02, 6078.47),
    NutsIslandQuest     = CFrame.new(-2104.39, 38.1, -10194.22),
    IceCreamIslandQuest = CFrame.new(-820.65, 65.82, -10965.8),
    CakeQuest1          = CFrame.new(-2021.32, 37.8, -12028.73),
    CakeQuest2          = CFrame.new(-1927.92, 37.8, -12842.54),
    ChocQuest1          = CFrame.new(233.23, 29.88, -12201.23),
    ChocQuest2          = CFrame.new(150.51, 30.69, -12774.5),
    CandyQuest1         = CFrame.new(-1167, 60, -14491),
    TikiQuest1          = CFrame.new(-16547.75, 61.14, -173.41),
    TikiQuest2          = CFrame.new(-16539.08, 55.69, 1051.57),
    TikiQuest3          = CFrame.new(-16666.57, 105.29, 1576.69),
    SubmergedQuest1     = CFrame.new(10778.88, -2087.72, 9265.18),
    SubmergedQuest2     = CFrame.new(10880.69, -2086.2, 10032.62),
    SubmergedQuest3     = CFrame.new(9640.09, -1992.45, 9613.65),
}

function LDZQuestData()
    if getgenv().__LDZQuests == nil then
        getgenv().__LDZQuests = false
        pcall(function()
            getgenv().__LDZQuests = require(game:GetService("ReplicatedStorage"):WaitForChild("Quests", 5))
        end)
    end
    local q = getgenv().__LDZQuests
    return (type(q) == "table") and q or nil
end

function LDZQuestInfo()
    local s = LDZQuestState
    if type(s) ~= "table" then return nil end
    if s.InternalQuestName == nil then return nil end
    if type(s.Info) ~= "table" then return nil end
    return s
end

function LDZQuestName()
    local s = LDZQuestInfo()
    return s and s.InternalQuestName or nil
end

-- quest hiện tại có yêu cầu đúng con quái này không? (nil = không xác định được)
function LDZQuestHasMob(mob)
    local s = LDZQuestInfo()
    if not s then return nil end
    local taskInfo = s.Info.Task
    if type(taskInfo) ~= "table" then return nil end
    if mob == nil or mob == "" then return true end
    local m = tostring(mob)
    if taskInfo[m] ~= nil then return true end
    local mu = string.gsub(m, " ", "_")
    if taskInfo[mu] ~= nil then return true end
    local low = string.lower(m)
    for k in pairs(taskInfo) do
        if string.lower((string.gsub(tostring(k), "_", " "))) == low then return true end
    end
    return false
end

-- GUI quest: hỗ trợ cả bản cũ (Main.Quest) lẫn bản mới (HUDRoot...)
function LDZQuestUI()
    local pg = game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return nil end
    local main = pg:FindFirstChild("Main") or pg:FindFirstChild("Main (minimal)")
    local q = main and main:FindFirstChild("Quest")
    if q then return q end
    local node = pg
    for _, childName in ipairs({ "HUDRoot", "Root", "HUD", "CoreSafeArea", "QuestWindow" }) do
        if node then node = node:FindFirstChild(childName) end
    end
    if node and node ~= pg then return node end
    return pg:FindFirstChild("TrackedQuestFrame")
end

-- đọc trạng thái hiện/ẩn của 1 GUI (ScreenGui dùng Enabled, GuiObject dùng Visible)
function LDZIsGuiShown(obj)
    if not obj then return nil end
    local ok, v = pcall(function()
        if obj:IsA("LayerCollector") then return obj.Enabled end
        return obj.Visible
    end)
    if not ok then return nil end
    return v
end

-- đang có quest hay không.
-- trả về 2 giá trị: (cóQuest, chắcChắn) - "chắcChắn = false" nghĩa là không đọc
-- được tín hiệu rõ ràng, vòng farm sẽ tự xử lý an toàn thay vì bỏ/nhận quest loạn.
function LDZQuestVisible()
    if LDZQuestInfo() then return true, true end

    local title = GetQuestTitleSafe()
    if type(title) == "string" and title ~= "" then return true, true end

    local shown = LDZIsGuiShown(LDZQuestUI())
    if shown == false then return false, true end
    if shown == true  then return true, false end
    return false, false
end

-- điểm spawn của quái, đọc thẳng từ game => game update cũng không lệch
LDZMobSpawnCache = {}
function LDZMobSpawnCFrame(mob)
    if not mob or mob == "" then return nil end
    local key = (string.gsub(tostring(mob), "_", " "))
    if LDZMobSpawnCache[key] then return LDZMobSpawnCache[key] end

    local lowKey = string.lower(key)
    local origin = workspace:FindFirstChild("_WorldOrigin")
    local spawns = origin and origin:FindFirstChild("EnemySpawns")
    if spawns then
        for _, child in ipairs(spawns:GetChildren()) do
            if string.find(string.lower(child.Name), lowKey, 1, true) then
                LDZMobSpawnCache[key] = child.CFrame
                return child.CFrame
            end
        end
    end

    local enemies = workspace:FindFirstChild("Enemies")
    if enemies then
        for _, child in ipairs(enemies:GetChildren()) do
            if string.find(string.lower(child.Name), lowKey, 1, true)
                and child:FindFirstChild("HumanoidRootPart") then
                LDZMobSpawnCache[key] = child.HumanoidRootPart.CFrame
                return child.HumanoidRootPart.CFrame
            end
        end
    end

    return nil
end

-- chọn quest tốt nhất theo level, đọc từ ReplicatedStorage.Quests
-- (port hàm GetQuests của RealKidHub)
function LDZDynamicQuest()
    local data = LDZQuestData()
    if not data then return nil end
    local okLv, lv = pcall(function()
        return game:GetService("Players").LocalPlayer.Data.Level.Value
    end)
    if not okLv or type(lv) ~= "number" then return nil end

    local best, bestReq = nil, -1
    for qName, list in pairs(data) do
        if type(list) == "table" and not table.find(LDZQuestBlacklist, qName) then
            for qId, qd in pairs(list) do
                if type(qd) == "table" and type(qd.Task) == "table"
                    and (qd.LevelReq or 0) <= lv and (qd.LevelReq or 0) > bestReq then
                    for mobName, need in pairs(qd.Task) do
                        if type(need) == "number" and need > 1 then
                            bestReq = qd.LevelReq or 0
                            best = {
                                Mob       = (string.gsub(tostring(mobName), "_", " ")),
                                NameQuest = qName,
                                ID        = qId,
                            }
                        end
                    end
                end
            end
        end
    end
    return best
end

-- tìm quái đang sống: ưu tiên đúng tên, sau đó mới tới tên gần đúng
function LDZFindMob(mob)
    if not mob or mob == "" then return nil end
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies then return nil end
    local low   = string.lower(tostring(mob))
    local fuzzy = nil
    for _, m in ipairs(enemies:GetChildren()) do
        local hum = m:FindFirstChildOfClass("Humanoid")
        local hrp = m:FindFirstChild("HumanoidRootPart")
        if hum and hrp and hum.Health > 0 then
            if m.Name == mob then return m end
            if not fuzzy and string.find(string.lower(m.Name), low, 1, true) then
                -- "Prisoner" không được khớp nhầm thành "Dangerous Prisoner"
                if mob ~= "Prisoner" or not m:FindFirstChild("Clothing") then
                    fuzzy = m
                end
            end
        end
    end
    return fuzzy
end


-- ============================================================================
-- HOP SERVER (port từ RealKidHub: FetchPublicServers + Hop)
-- Script cũ gọi Hop() ở 7 chỗ (Auto Chest Hop, Kill All Boss Hop, Auto Hop
-- Berry, Teleport Fruit...) nhưng KHÔNG HỀ định nghĩa Hop -> vừa bật là
-- "attempt to call a nil value (global 'Hop')" -> thread farm chết luôn.
-- Chỉ dùng RemoteFunction __ServerBrowser có sẵn trong game, không gọi HTTP.
-- ============================================================================

function LDZFetchPublicServers(maxPages)
    local rs = game:GetService("ReplicatedStorage")
    local browser = rs:FindFirstChild("__ServerBrowser") or rs:WaitForChild("__ServerBrowser", 10)
    if not browser then return nil, {} end

    local out = {}
    local pages = tonumber(maxPages) or 20
    for page = 1, pages do
        local ok, res = pcall(function() return browser:InvokeServer(page) end)
        if not ok or type(res) ~= "table" then break end
        local got = 0
        for k, v in pairs(res) do
            out[k] = v
            got = got + 1
        end
        if got == 0 then break end
    end
    return browser, out
end

function Hop()
    -- chống spam: 10 giây mới hop lại một lần
    if tick() - (getgenv().__LDZLastHop or 0) < 10 then return false end
    getgenv().__LDZLastHop = tick()

    if type(_G.HoppedServers) ~= "table" then _G.HoppedServers = {} end

    local browser, servers = LDZFetchPublicServers()
    if not browser then
        warn("[LAMDIEUDEzz][Hop] không thấy __ServerBrowser")
        return false
    end

    local maxPlayers = game:GetService("Players").MaxPlayers
    local bestId, bestCount = nil, math.huge
    for id, data in pairs(servers) do
        local count = tonumber(type(data) == "table" and data.Count) or 999
        if count < bestCount and count < maxPlayers and not _G.HoppedServers[id] then
            bestId, bestCount = id, count
        end
    end

    if not bestId then
        -- hết server mới: xoá danh sách để vòng sau thử lại từ đầu
        _G.HoppedServers = {}
        warn("[LAMDIEUDEzz][Hop] không tìm được server trống")
        return false
    end

    _G.HoppedServers[bestId] = true
    local ok, err = pcall(function() browser:InvokeServer("teleport", bestId) end)
    if not ok then warn("[LAMDIEUDEzz][Hop] " .. tostring(err)) end
    return ok
end
getgenv().Hop = Hop
-- ============================================================================
-- AVATAR CHO NÚT MỞ/ĐÓNG UI  +  AUTO LOAD SCRIPT SAU KHI HOP SERVER
-- Cả hai chỉ NỐI DÂY cho ô UI đã có sẵn, không thêm và không sửa ô nào.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. AVATAR CỦA NÚT NỔI (MobileButton / CreateMobileMinimizer)
--
-- Đổi ảnh bằng 1 trong 2 cách:
--   a) sửa LDZ_AVATAR_DEFAULT ngay bên dưới (asset id Roblox), hoặc
--      set trước khi nạp script:  getgenv().LDZ_UIAvatar = "rbxassetid://123456"
--   b) bỏ file ảnh vào thư mục workspace của executor theo 1 trong các tên:
--        LAMDIEUDEzz/avatar.png   LAMDIEUDEzz/avatar.jpg
--        lamdieudemain/avatar.png avatar.png
--      Cách này ĐƯỢC ƯU TIÊN và không cần upload ảnh lên Roblox.
-- ---------------------------------------------------------------------------
local LDZ_AVATAR_DEFAULT = "rbxassetid://91483325297462"
local LDZ_AVATAR_OLD     = "rbxassetid://93449356170127"  -- id cũ của script gốc

getgenv().LDZ_UIAvatarFallback = LDZ_AVATAR_DEFAULT
-- getgenv() sống dai giữa các lần chạy script: nếu giá trị đang giữ là rỗng hoặc
-- vẫn là id cũ thì mới ghi đè, còn id bạn tự set thì giữ nguyên.
do
    local cur = getgenv().LDZ_UIAvatar
    if type(cur) ~= "string" or cur == "" or cur == LDZ_AVATAR_OLD then
        getgenv().LDZ_UIAvatar = LDZ_AVATAR_DEFAULT
    end
end

LDZAvatarFiles = {
    "LAMDIEUDEzz/avatar.png", "LAMDIEUDEzz/avatar.jpg",
    "lamdieudemain/avatar.png", "avatar.png",
}

function LDZResolveAvatar()
    pcall(function()
        if type(getcustomasset) ~= "function" or type(isfile) ~= "function" then return end
        for _, f in ipairs(LDZAvatarFiles) do
            local ok, exists = pcall(isfile, f)
            if ok and exists then
                local ok2, uri = pcall(getcustomasset, f)
                if ok2 and type(uri) == "string" and uri ~= "" then
                    getgenv().LDZ_UIAvatar       = uri
                    getgenv().LDZ_UIAvatarSource = f
                    return
                end
            end
        end
    end)
    local id = getgenv().LDZ_UIAvatar
    if type(id) ~= "string" or id == "" then id = getgenv().LDZ_UIAvatarFallback end
    return id
end

-- ---------------------------------------------------------------------------
-- 2. AUTO LOAD SCRIPT AFTER TELEPORT  (ô [Setting], dùng khi hop server)
--
-- Bản gốc: ô này chỉ lưu cờ getgenv().AutoLoad rồi để đó, KHÔNG có
-- queue_on_teleport ở bất kỳ đâu -> hop server là mất script, nút UI biến mất.
-- Ở đây nối dây cho đúng cờ đó, KHÔNG tự thêm HTTP/loadstring từ xa:
--   * ưu tiên nạp lại từ FILE LOCAL trong workspace của executor
--   * chỉ dùng link nếu chính bạn khai báo: getgenv().LDZ_AutoLoadURL = "https://..."
-- Bật/tắt vẫn do ô UI điều khiển; vòng dưới đây chỉ ĐỌC cờ, không sửa ô UI.
-- Trạng thái để debug: getgenv().LDZ_AutoLoadNote
-- ---------------------------------------------------------------------------

function LDZQueueFn()
    local qot = (syn and syn.queue_on_teleport) or queue_on_teleport or queueonteleport
    if type(qot) ~= "function" then return nil end
    return qot
end

function LDZCancelFn()
    local cq = (syn and syn.cancel_on_teleport) or cancel_on_teleport or cancelqueueonteleport
    if type(cq) ~= "function" then return nil end
    return cq
end

LDZAutoLoadFiles = {
    "LAMDIEUDEzz/main.lua", "LAMDIEUDEzz.lua", "lamdieudemain.lua",
    "lamdieudemain_fixed.lua", "main.lua",
}

-- trả về (chuỗi script sẽ chạy sau khi dịch chuyển, mô tả nguồn) hoặc (nil, lý do)
function LDZAutoLoadSource()
    if type(isfile) == "function" and type(readfile) == "function" then
        for _, f in ipairs(LDZAutoLoadFiles) do
            local ok, exists = pcall(isfile, f)
            if ok and exists then
                return ("repeat task.wait() until game:IsLoaded() loadstring(readfile('%s'))()"):format(f),
                       "file local: " .. f
            end
        end
    end
    local url = getgenv().LDZ_AutoLoadURL
    if type(url) == "string" and url ~= "" then
        return ("repeat task.wait() until game:IsLoaded() loadstring(game:HttpGet('%s'))()"):format(url),
               "link: " .. url
    end
    return nil, "không thấy file local trong workspace executor và chưa set getgenv().LDZ_AutoLoadURL"
end

function LDZApplyAutoLoad()
    local qot = LDZQueueFn()
    if not qot then
        getgenv().LDZ_AutoLoadNote = "executor không hỗ trợ queue_on_teleport"
        return false
    end
    local src, how = LDZAutoLoadSource()
    if not src then
        getgenv().LDZ_AutoLoadNote = how
        return false
    end
    local ok, err = pcall(qot, src)
    getgenv().LDZ_AutoLoadNote = ok and ("đã xếp lịch nạp lại script từ " .. how)
                                    or ("xếp lịch thất bại: " .. tostring(err))
    return ok
end

function LDZCancelAutoLoad()
    local cq = LDZCancelFn()
    if not cq then
        getgenv().LDZ_AutoLoadNote = "executor không hỗ trợ cancel_on_teleport"
        return false
    end
    local ok, err = pcall(cq)
    getgenv().LDZ_AutoLoadNote = ok and "đã huỷ xếp lịch nạp lại script"
                                    or ("huỷ thất bại: " .. tostring(err))
    return ok
end

spawn(function()
    local last = nil
    while task.wait(1) do
        local on = (getgenv().AutoLoad == true)
        if on ~= last then
            last = on
            if on then LDZApplyAutoLoad() else LDZCancelAutoLoad() end
        end
    end
end)
function CheckQuest()
    -- reset để không dùng lại dữ liệu của level cũ khi lên level
    Mon, NameMon, NameQuest, LevelQuest, CFrameQuest, CFrameMon = nil, nil, nil, nil, nil, nil
    MyLevel = game:GetService("Players").LocalPlayer.Data.Level.Value
    if World1 then
        if MyLevel >= 1 and MyLevel <= 9 then
            Mon = "Bandit"
            LevelQuest = 1
            NameQuest = "BanditQuest1"
            NameMon = "Bandit"
            CFrameQuest = CFrame.new(1059.37195, 15.4495068, 1550.4231, 0.939700544, -0, -0.341998369, 0, 1, -0, 0.341998369, 0, 0.939700544)
            CFrameMon = CFrame.new(1045.962646484375, 27.00250816345215, 1560.8203125)
        elseif MyLevel >= 10 and MyLevel <= 14 then
            Mon = "Monkey"
            LevelQuest = 1
            NameQuest = "JungleQuest"
            NameMon = "Monkey"
            CFrameQuest = CFrame.new(-1598.08911, 35.5501175, 153.377838, 0, 0, 1, 0, 1, -0, -1, 0, 0)
            CFrameMon = CFrame.new(-1448.51806640625, 67.85301208496094, 11.46579647064209)
        elseif MyLevel >= 15 and MyLevel <= 29 then
            Mon = "Gorilla"
            LevelQuest = 2
            NameQuest = "JungleQuest"
            NameMon = "Gorilla"
            CFrameQuest = CFrame.new(-1598.08911, 35.5501175, 153.377838, 0, 0, 1, 0, 1, -0, -1, 0, 0)
            CFrameMon = CFrame.new(-1129.8836669921875, 40.46354675292969, -525.4237060546875)
        elseif MyLevel >= 30 and MyLevel <= 39 then
            Mon = "Pirate"
            LevelQuest = 1
            NameQuest = "BuggyQuest1"
            NameMon = "Pirate"
            CFrameQuest = CFrame.new(-1141.07483, 4.10001802, 3831.5498, 0.965929627, -0, -0.258804798, 0, 1, -0, 0.258804798, 0, 0.965929627)
            CFrameMon = CFrame.new(-1103.513427734375, 13.752052307128906, 3896.091064453125)
        elseif MyLevel >= 40 and MyLevel <= 59 then
            Mon = "Brute"
            LevelQuest = 2
            NameQuest = "BuggyQuest1"
            NameMon = "Brute"
            CFrameQuest = CFrame.new(-1141.07483, 4.10001802, 3831.5498, 0.965929627, -0, -0.258804798, 0, 1, -0, 0.258804798, 0, 0.965929627)
            CFrameMon = CFrame.new(-1140.083740234375, 14.809885025024414, 4322.92138671875)
        elseif MyLevel >= 60 and MyLevel <= 74 then
            Mon = "Desert Bandit"
            LevelQuest = 1
            NameQuest = "DesertQuest"
            NameMon = "Desert Bandit"
            CFrameQuest = CFrame.new(894.488647, 5.14000702, 4392.43359, 0.819155693, -0, -0.573571265, 0, 1, -0, 0.573571265, 0, 0.819155693)
            CFrameMon = CFrame.new(924.7998046875, 6.44867467880249, 4481.5859375)
        elseif MyLevel >= 75 and MyLevel <= 89 then
            Mon = "Desert Officer"
            LevelQuest = 2
            NameQuest = "DesertQuest"
            NameMon = "Desert Officer"
            CFrameQuest = CFrame.new(894.488647, 5.14000702, 4392.43359, 0.819155693, -0, -0.573571265, 0, 1, -0, 0.573571265, 0, 0.819155693)
            CFrameMon = CFrame.new(1608.2822265625, 8.614224433898926, 4371.00732421875)
        elseif MyLevel >= 90 and MyLevel <= 99 then
            Mon = "Snow Bandit"
            LevelQuest = 1
            NameQuest = "SnowQuest"
            NameMon = "Snow Bandit"
            CFrameQuest = CFrame.new(1389.74451, 88.1519318, -1298.90796, -0.342042685, 0, 0.939684391, 0, 1, 0, -0.939684391, 0, -0.342042685)
            CFrameMon = CFrame.new(1354.347900390625, 87.27277374267578, -1393.946533203125)
        elseif MyLevel >= 100 and MyLevel <= 119 then
            Mon = "Snowman"
            LevelQuest = 2
            NameQuest = "SnowQuest"
            NameMon = "Snowman"
            CFrameQuest = CFrame.new(1389.74451, 88.1519318, -1298.90796, -0.342042685, 0, 0.939684391, 0, 1, 0, -0.939684391, 0, -0.342042685)
            CFrameMon = CFrame.new(1201.6412353515625, 144.57958984375, -1550.0670166015625)
        elseif MyLevel >= 120 and MyLevel <= 149 then
            Mon = "Chief Petty Officer"
            LevelQuest = 1
            NameQuest = "MarineQuest2"
            NameMon = "Chief Petty Officer"
            CFrameQuest = CFrame.new(-5039.58643, 27.3500385, 4324.68018, 0, 0, -1, 0, 1, 0, 1, 0, 0)
            CFrameMon = CFrame.new(-4881.23095703125, 22.65204429626465, 4273.75244140625)
        elseif MyLevel >= 150 and MyLevel <= 174 then
            Mon = "Sky Bandit"
            LevelQuest = 1
            NameQuest = "SkyQuest"
            NameMon = "Sky Bandit"
            CFrameQuest = CFrame.new(-4839.53027, 716.368591, -2619.44165, 0.866007268, 0, 0.500031412, 0, 1, 0, -0.500031412, 0, 0.866007268)
            CFrameMon = CFrame.new(-4953.20703125, 295.74420166015625, -2899.22900390625)
        elseif MyLevel >= 175 and MyLevel <= 189 then
            Mon = "Dark Master"
            LevelQuest = 2
            NameQuest = "SkyQuest"
            NameMon = "Dark Master"
            CFrameQuest = CFrame.new(-4839.53027, 716.368591, -2619.44165, 0.866007268, 0, 0.500031412, 0, 1, 0, -0.500031412, 0, 0.866007268)
            CFrameMon = CFrame.new(-5259.8447265625, 391.3976745605469, -2229.035400390625)
        elseif MyLevel >= 190 and MyLevel <= 209 then
            Mon = "Prisoner"
            LevelQuest = 1
            NameQuest = "PrisonerQuest"
            NameMon = "Prisoner"
            CFrameQuest = CFrame.new(5308.93115, 1.65517521, 475.120514, -0.0894274712, -5.00292918e-09, -0.995993316, 1.60817859e-09, 1, -5.16744869e-09, 0.995993316, -2.06384709e-09, -0.0894274712)
            CFrameMon = CFrame.new(5098.9736328125, -0.3204058110713959, 474.2373352050781)
        elseif MyLevel >= 210 and MyLevel <= 249 then
            Mon = "Dangerous Prisoner"
            LevelQuest = 2
            NameQuest = "PrisonerQuest"
            NameMon = "Dangerous Prisoner"
            CFrameQuest = CFrame.new(5308.93115, 1.65517521, 475.120514, -0.0894274712, -5.00292918e-09, -0.995993316, 1.60817859e-09, 1, -5.16744869e-09, 0.995993316, -2.06384709e-09, -0.0894274712)
            CFrameMon = CFrame.new(5654.5634765625, 15.633401870727539, 866.2991943359375)
        elseif MyLevel >= 250 and MyLevel <= 274 then
            Mon = "Toga Warrior"
            LevelQuest = 1
            NameQuest = "ColosseumQuest"
            NameMon = "Toga Warrior"
            CFrameQuest = CFrame.new(-1580.04663, 6.35000277, -2986.47534, -0.515037298, 0, -0.857167721, 0, 1, 0, 0.857167721, 0, -0.515037298)
            CFrameMon = CFrame.new(-1820.21484375, 51.68385696411133, -2740.6650390625)
        elseif MyLevel >= 275 and MyLevel <= 299 then
            Mon = "Gladiator"
            LevelQuest = 2
            NameQuest = "ColosseumQuest"
            NameMon = "Gladiator"
            CFrameQuest = CFrame.new(-1580.04663, 6.35000277, -2986.47534, -0.515037298, 0, -0.857167721, 0, 1, 0, 0.857167721, 0, -0.515037298)
            CFrameMon = CFrame.new(-1292.838134765625, 56.380882263183594, -3339.031494140625)
        elseif MyLevel >= 300 and MyLevel <= 324 then
            Mon = "Military Soldier"
            LevelQuest = 1
            NameQuest = "MagmaQuest"
            NameMon = "Military Soldier"
            CFrameQuest = CFrame.new(-5313.37012, 10.9500084, 8515.29395, -0.499959469, 0, 0.866048813, 0, 1, 0, -0.866048813, 0, -0.499959469)
            CFrameMon = CFrame.new(-5411.16455078125, 11.081554412841797, 8454.29296875)
        elseif MyLevel >= 325 and MyLevel <= 374 then
            Mon = "Military Spy"
            LevelQuest = 2
            NameQuest = "MagmaQuest"
            NameMon = "Military Spy"
            CFrameQuest = CFrame.new(-5313.37012, 10.9500084, 8515.29395, -0.499959469, 0, 0.866048813, 0, 1, 0, -0.866048813, 0, -0.499959469)
            CFrameMon = CFrame.new(-5802.8681640625, 86.26241302490234, 8828.859375)
        elseif MyLevel >= 375 and MyLevel <= 399 then
            Mon = "Fishman Warrior"
            LevelQuest = 1
            NameQuest = "FishmanQuest"
            NameMon = "Fishman Warrior"
            CFrameQuest = CFrame.new(61122.65234375, 18.497442245483, 1569.3997802734)
            CFrameMon = CFrame.new(60878.30078125, 18.482830047607422, 1543.7574462890625)
            if getgenv().AutoFarm and (CFrameQuest.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude > 10000 then
                game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("requestEntrance",Vector3.new(61163.8515625, 11.6796875, 1819.7841796875))
            end
        elseif MyLevel >= 400 and MyLevel <= 449 then
            Mon = "Fishman Commando"
            LevelQuest = 2
            NameQuest = "FishmanQuest"
            NameMon = "Fishman Commando"
            CFrameQuest = CFrame.new(61122.65234375, 18.497442245483, 1569.3997802734)
            CFrameMon = CFrame.new(61922.6328125, 18.482830047607422, 1493.934326171875)
            if getgenv().AutoFarm and (CFrameQuest.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude > 10000 then
            game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("requestEntrance",Vector3.new(61163.8515625, 11.6796875, 1819.7841796875))
            end
        elseif MyLevel >= 450 and MyLevel <= 474 then
            Mon = "God's Guard"
            LevelQuest = 1
            NameQuest = "SkyExp1Quest"
            NameMon = "God's Guard"
            CFrameQuest = CFrame.new(-4721.88867, 843.874695, -1949.96643, 0.996191859, -0, -0.0871884301, 0, 1, -0, 0.0871884301, 0, 0.996191859)
            CFrameMon = CFrame.new(-4710.04296875, 845.2769775390625, -1927.3079833984375)
            if getgenv().AutoFarm and (CFrameQuest.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude > 10000 then
            game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("requestEntrance",Vector3.new(-4607.82275, 872.54248, -1667.55688))
            end
        elseif MyLevel >= 475 and MyLevel <= 524 then
            Mon = "Shanda"
            LevelQuest = 2
            NameQuest = "SkyExp1Quest"
            NameMon = "Shanda"
            CFrameQuest = CFrame.new(-7859.09814, 5544.19043, -381.476196, -0.422592998, 0, 0.906319618, 0, 1, 0, -0.906319618, 0, -0.422592998)
            CFrameMon = CFrame.new(-7678.48974609375, 5566.40380859375, -497.2156066894531)
            if getgenv().AutoFarm and (CFrameQuest.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude > 10000 then
            game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("requestEntrance",Vector3.new(-7894.6176757813, 5547.1416015625, -380.29119873047))
            end
        elseif MyLevel >= 525 and MyLevel <= 549 then
            Mon = "Royal Squad"
            LevelQuest = 1
            NameQuest = "SkyExp2Quest"
            NameMon = "Royal Squad"
            CFrameQuest = CFrame.new(-7906.81592, 5634.6626, -1411.99194, 0, 0, -1, 0, 1, 0, 1, 0, 0)
            CFrameMon = CFrame.new(-7624.25244140625, 5658.13330078125, -1467.354248046875)
        elseif MyLevel >= 550 and MyLevel <= 624 then
            Mon = "Royal Soldier"
            LevelQuest = 2
            NameQuest = "SkyExp2Quest"
            NameMon = "Royal Soldier"
            CFrameQuest = CFrame.new(-7906.81592, 5634.6626, -1411.99194, 0, 0, -1, 0, 1, 0, 1, 0, 0)
            CFrameMon = CFrame.new(-7836.75341796875, 5645.6640625, -1790.6236572265625)
        elseif MyLevel >= 625 and MyLevel <= 649 then
            Mon = "Galley Pirate"
            LevelQuest = 1
            NameQuest = "FountainQuest"
            NameMon = "Galley Pirate"
            CFrameQuest = CFrame.new(5259.81982, 37.3500175, 4050.0293, 0.087131381, 0, 0.996196866, 0, 1, 0, -0.996196866, 0, 0.087131381)
            CFrameMon = CFrame.new(5551.02197265625, 78.90135192871094, 3930.412841796875)
        elseif MyLevel >= 650 then
            Mon = "Galley Captain"
            LevelQuest = 2
            NameQuest = "FountainQuest"
            NameMon = "Galley Captain"
            CFrameQuest = CFrame.new(5259.81982, 37.3500175, 4050.0293, 0.087131381, 0, 0.996196866, 0, 1, 0, -0.996196866, 0, 0.087131381)
            CFrameMon = CFrame.new(5441.95166015625, 42.50205993652344, 4950.09375)
        end
    elseif World2 then
        if MyLevel >= 700 and MyLevel <= 724 then
            Mon = "Raider"
            LevelQuest = 1
            NameQuest = "Area1Quest"
            NameMon = "Raider"
            CFrameQuest = CFrame.new(-429.543518, 71.7699966, 1836.18188, -0.22495985, 0, -0.974368095, 0, 1, 0, 0.974368095, 0, -0.22495985)
            CFrameMon = CFrame.new(-728.3267211914062, 52.779319763183594, 2345.7705078125)
        elseif MyLevel >= 725 and MyLevel <= 774 then
            Mon = "Mercenary"
            LevelQuest = 2
            NameQuest = "Area1Quest"
            NameMon = "Mercenary"
            CFrameQuest = CFrame.new(-429.543518, 71.7699966, 1836.18188, -0.22495985, 0, -0.974368095, 0, 1, 0, 0.974368095, 0, -0.22495985)
            CFrameMon = CFrame.new(-1004.3244018554688, 80.15886688232422, 1424.619384765625)
        elseif MyLevel >= 775 and MyLevel <= 799 then
            Mon = "Swan Pirate"
            LevelQuest = 1
            NameQuest = "Area2Quest"
            NameMon = "Swan Pirate"
            CFrameQuest = CFrame.new(638.43811, 71.769989, 918.282898, 0.139203906, 0, 0.99026376, 0, 1, 0, -0.99026376, 0, 0.139203906)
            CFrameMon = CFrame.new(1068.664306640625, 137.61428833007812, 1322.1060791015625)
        elseif MyLevel >= 800 and MyLevel <= 874 then
            Mon = "Factory Staff"
            NameQuest = "Area2Quest"
            LevelQuest = 2
            NameMon = "Factory Staff"
            CFrameQuest = CFrame.new(632.698608, 73.1055908, 918.666321, -0.0319722369, 8.96074881e-10, -0.999488771, 1.36326533e-10, 1, 8.92172336e-10, 0.999488771, -1.07732087e-10, -0.0319722369)
            CFrameMon = CFrame.new(73.07867431640625, 81.86344146728516, -27.470672607421875)
        elseif MyLevel >= 875 and MyLevel <= 899 then
            Mon = "Marine Lieutenant"
            LevelQuest = 1
            NameQuest = "MarineQuest3"
            NameMon = "Marine Lieutenant"
            CFrameQuest = CFrame.new(-2440.79639, 71.7140732, -3216.06812, 0.866007268, 0, 0.500031412, 0, 1, 0, -0.500031412, 0, 0.866007268)
            CFrameMon = CFrame.new(-2821.372314453125, 75.89727783203125, -3070.089111328125)
        elseif MyLevel >= 900 and MyLevel <= 949 then
            Mon = "Marine Captain"
            LevelQuest = 2
            NameQuest = "MarineQuest3"
            NameMon = "Marine Captain"
            CFrameQuest = CFrame.new(-2440.79639, 71.7140732, -3216.06812, 0.866007268, 0, 0.500031412, 0, 1, 0, -0.500031412, 0, 0.866007268)
            CFrameMon = CFrame.new(-1861.2310791015625, 80.17658233642578, -3254.697509765625)
        elseif MyLevel >= 950 and MyLevel <= 974 then
            Mon = "Zombie"
            LevelQuest = 1
            NameQuest = "ZombieQuest"
            NameMon = "Zombie"
            CFrameQuest = CFrame.new(-5497.06152, 47.5923004, -795.237061, -0.29242146, 0, -0.95628953, 0, 1, 0, 0.95628953, 0, -0.29242146)
            CFrameMon = CFrame.new(-5657.77685546875, 78.96973419189453, -928.68701171875)
        elseif MyLevel >= 975 and MyLevel <= 999 then
            Mon = "Vampire"
            LevelQuest = 2
            NameQuest = "ZombieQuest"
            NameMon = "Vampire"
            CFrameQuest = CFrame.new(-5497.06152, 47.5923004, -795.237061, -0.29242146, 0, -0.95628953, 0, 1, 0, 0.95628953, 0, -0.29242146)
            CFrameMon = CFrame.new(-6037.66796875, 32.18463897705078, -1340.6597900390625)
        elseif MyLevel >= 1000 and MyLevel <= 1049 then
            Mon = "Snow Trooper"
            LevelQuest = 1
            NameQuest = "SnowMountainQuest"
            NameMon = "Snow Trooper"
            CFrameQuest = CFrame.new(609.858826, 400.119904, -5372.25928, -0.374604106, 0, 0.92718488, 0, 1, 0, -0.92718488, 0, -0.374604106)
            CFrameMon = CFrame.new(549.1473388671875, 427.3870544433594, -5563.69873046875)
        elseif MyLevel >= 1050 and MyLevel <= 1099 then
            Mon = "Winter Warrior"
            LevelQuest = 2
            NameQuest = "SnowMountainQuest"
            NameMon = "Winter Warrior"
            CFrameQuest = CFrame.new(609.858826, 400.119904, -5372.25928, -0.374604106, 0, 0.92718488, 0, 1, 0, -0.92718488, 0, -0.374604106)
            CFrameMon = CFrame.new(1142.7451171875, 475.6398010253906, -5199.41650390625)
        elseif MyLevel >= 1100 and MyLevel <= 1124 then
            Mon = "Lab Subordinate"
            LevelQuest = 1
            NameQuest = "IceSideQuest"
            NameMon = "Lab Subordinate"
            CFrameQuest = CFrame.new(-6064.06885, 15.2422857, -4902.97852, 0.453972578, -0, -0.891015649, 0, 1, -0, 0.891015649, 0, 0.453972578)
            CFrameMon = CFrame.new(-5707.4716796875, 15.951709747314453, -4513.39208984375)
        elseif MyLevel >= 1125 and MyLevel <= 1174 then
            Mon = "Horned Warrior"
            LevelQuest = 2
            NameQuest = "IceSideQuest"
            NameMon = "Horned Warrior"
            CFrameQuest = CFrame.new(-6064.06885, 15.2422857, -4902.97852, 0.453972578, -0, -0.891015649, 0, 1, -0, 0.891015649, 0, 0.453972578)
            CFrameMon = CFrame.new(-6341.36669921875, 15.951770782470703, -5723.162109375)
        elseif MyLevel >= 1175 and MyLevel <= 1199 then
            Mon = "Magma Ninja"
            LevelQuest = 1
            NameQuest = "FireSideQuest"
            NameMon = "Magma Ninja"
            CFrameQuest = CFrame.new(-5428.03174, 15.0622921, -5299.43457, -0.882952213, 0, 0.469463557, 0, 1, 0, -0.469463557, 0, -0.882952213)
            CFrameMon = CFrame.new(-5449.6728515625, 76.65874481201172, -5808.20068359375)
        elseif MyLevel >= 1200 and MyLevel <= 1249 then
            Mon = "Lava Pirate"
            LevelQuest = 2
            NameQuest = "FireSideQuest"
            NameMon = "Lava Pirate"
            CFrameQuest = CFrame.new(-5428.03174, 15.0622921, -5299.43457, -0.882952213, 0, 0.469463557, 0, 1, 0, -0.469463557, 0, -0.882952213)
            CFrameMon = CFrame.new(-5213.33154296875, 49.73788070678711, -4701.451171875)
        elseif MyLevel >= 1250 and MyLevel <= 1274 then
            Mon = "Ship Deckhand"
            LevelQuest = 1
            NameQuest = "ShipQuest1"
            NameMon = "Ship Deckhand"
            CFrameQuest = CFrame.new(1037.80127, 125.092171, 32911.6016)
            CFrameMon = CFrame.new(1212.0111083984375, 150.79205322265625, 33059.24609375)
            if getgenv().AutoFarm and (CFrameQuest.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude > 10000 then
            game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("requestEntrance",Vector3.new(923.21252441406, 126.9760055542, 32852.83203125))
            end
        elseif MyLevel >= 1275 and MyLevel <= 1299 then
            Mon = "Ship Engineer"
            LevelQuest = 2
            NameQuest = "ShipQuest1"
            NameMon = "Ship Engineer"
            CFrameQuest = CFrame.new(1037.80127, 125.092171, 32911.6016)
            CFrameMon = CFrame.new(919.4786376953125, 43.54401397705078, 32779.96875)
            if getgenv().AutoFarm and (CFrameQuest.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude > 10000 then
            game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("requestEntrance",Vector3.new(923.21252441406, 126.9760055542, 32852.83203125))
            end
        elseif MyLevel >= 1300 and MyLevel <= 1324 then
            Mon = "Ship Steward"
            LevelQuest = 1
            NameQuest = "ShipQuest2"
            NameMon = "Ship Steward"
            CFrameQuest = CFrame.new(968.80957, 125.092171, 33244.125)
            CFrameMon = CFrame.new(919.4385375976562, 129.55599975585938, 33436.03515625)
            if getgenv().AutoFarm and (CFrameQuest.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude > 10000 then
            game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("requestEntrance",Vector3.new(923.21252441406, 126.9760055542, 32852.83203125))
            end
        elseif MyLevel >= 1325 and MyLevel <= 1349 then
            Mon = "Ship Officer"
            LevelQuest = 2
            NameQuest = "ShipQuest2"
            NameMon = "Ship Officer"
            CFrameQuest = CFrame.new(968.80957, 125.092171, 33244.125)
            CFrameMon = CFrame.new(1036.0179443359375, 181.4390411376953, 33315.7265625)
            if getgenv().AutoFarm and (CFrameQuest.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude > 10000 then
            game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("requestEntrance",Vector3.new(923.21252441406, 126.9760055542, 32852.83203125))
            end
        elseif MyLevel >= 1350 and MyLevel <= 1374 then
            Mon = "Arctic Warrior"
            LevelQuest = 1
            NameQuest = "FrostQuest"
            NameMon = "Arctic Warrior"
            CFrameQuest = CFrame.new(5667.6582, 26.7997818, -6486.08984, -0.933587909, 0, -0.358349502, 0, 1, 0, 0.358349502, 0, -0.933587909)
            CFrameMon = CFrame.new(5966.24609375, 62.97002029418945, -6179.3828125)
            if getgenv().AutoFarm and (CFrameQuest.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude > 10000 then
            game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("requestEntrance",Vector3.new(-6508.5581054688, 5000.034996032715, -132.83953857422))
            end
        elseif MyLevel >= 1375 and MyLevel <= 1424 then
            Mon = "Snow Lurker"
            LevelQuest = 2
            NameQuest = "FrostQuest"
            NameMon = "Snow Lurker"
            CFrameQuest = CFrame.new(5667.6582, 26.7997818, -6486.08984, -0.933587909, 0, -0.358349502, 0, 1, 0, 0.358349502, 0, -0.933587909)
            CFrameMon = CFrame.new(5407.07373046875, 69.19437408447266, -6880.88037109375)
        elseif MyLevel >= 1425 and MyLevel <= 1449 then
            Mon = "Sea Soldier"
            LevelQuest = 1
            NameQuest = "ForgottenQuest"
            NameMon = "Sea Soldier"
            CFrameQuest = CFrame.new(-3054.44458, 235.544281, -10142.8193, 0.990270376, -0, -0.13915664, 0, 1, -0, 0.13915664, 0, 0.990270376)
            CFrameMon = CFrame.new(-3028.2236328125, 64.67451477050781, -9775.4267578125)
        elseif MyLevel >= 1450 then
            Mon = "Water Fighter"
            LevelQuest = 2
            NameQuest = "ForgottenQuest"
            NameMon = "Water Fighter"
            CFrameQuest = CFrame.new(-3054, 240, -10146)
            CFrameMon = CFrame.new(-3291, 252, -10501)
        end
    elseif World3 then
        if MyLevel >= 1500 and MyLevel <= 1524 then
            Mon = "Pirate Millionaire"
            LevelQuest = 1
            NameQuest = "PiratePortQuest"
            NameMon = "Pirate Millionaire"
            CFrameQuest = CFrame.new(-290.074677, 42.9034653, 5581.58984, 0.965929627, -0, -0.258804798, 0, 1, -0, 0.258804798, 0, 0.965929627)
            CFrameMon = CFrame.new(-245.9963836669922, 47.30615234375, 5584.1005859375)
        elseif MyLevel >= 1525 and MyLevel <= 1574 then
            Mon = "Pistol Billionaire"
            LevelQuest = 2
            NameQuest = "PiratePortQuest"
            NameMon = "Pistol Billionaire"
            CFrameQuest = CFrame.new(-290.074677, 42.9034653, 5581.58984, 0.965929627, -0, -0.258804798, 0, 1, -0, 0.258804798, 0, 0.965929627)
            CFrameMon = CFrame.new(-187.3301544189453, 86.23987579345703, 6013.513671875)
        elseif MyLevel >= 1575 and MyLevel <= 1599 then
            Mon = "Dragon Crew Warrior"
            LevelQuest = 1
            NameQuest = "DragonCrewQuest"
            NameMon = "Dragon Crew Warrior"
            CFrameQuest = CFrame.new(6738.96142578125, 127.81645965576172, -713.511474609375)
            CFrameMon = CFrame.new(6920.71435546875, 56.15597152709961, -942.5044555664062)
        elseif MyLevel >= 1600 and MyLevel <= 1624 then
            Mon = "Dragon Crew Archer"
            NameQuest = "DragonCrewQuest"
            LevelQuest = 2
            NameMon = "Dragon Crew Archer"
            CFrameQuest = CFrame.new(6738.96142578125, 127.81645965576172, -713.511474609375)
            CFrameMon = CFrame.new(6817.91259765625, 484.804443359375, 513.4141235351562)
        elseif MyLevel >= 1625 and MyLevel <= 1649 then
            Mon = "Hydra Enforcer"
            NameQuest = "VenomCrewQuest"
            LevelQuest = 1
            NameMon = "Hydra Enforcer"
            CFrameQuest = CFrame.new(5213.8740234375, 1004.5042724609375, 758.6944580078125)
            CFrameMon = CFrame.new(4584.69287109375, 1002.6435546875, 705.7958984375)
        elseif MyLevel >= 1650 and MyLevel <= 1699 then
            Mon = "Venomous Assailant"
            NameQuest = "VenomCrewQuest"
            LevelQuest = 2
            NameMon = "Venomous Assailant"
            CFrameQuest = CFrame.new(5213.8740234375, 1004.5042724609375, 758.6944580078125)
            CFrameMon = CFrame.new(4638.78564453125, 1078.94091796875, 881.8002319335938)
        elseif MyLevel >= 1700 and MyLevel <= 1724 then
            Mon = "Marine Commodore"
            LevelQuest = 1
            NameQuest = "MarineTreeIsland"
            NameMon = "Marine Commodore"
            CFrameQuest = CFrame.new(2180.54126, 27.8156815, -6741.5498, -0.965929747, 0, 0.258804798, 0, 1, 0, -0.258804798, 0, -0.965929747)
            CFrameMon = CFrame.new(2286.0078125, 73.13391876220703, -7159.80908203125)
        elseif MyLevel >= 1725 and MyLevel <= 1774 then
            Mon = "Marine Rear Admiral"
            NameMon = "Marine Rear Admiral"
            NameQuest = "MarineTreeIsland"
            LevelQuest = 2
            CFrameQuest = CFrame.new(2179.98828125, 28.731239318848, -6740.0551757813)
            CFrameMon = CFrame.new(3656.773681640625, 160.52406311035156, -7001.5986328125)
        elseif MyLevel >= 1775 and MyLevel <= 1799 then
            Mon = "Fishman Raider"
            LevelQuest = 1
            NameQuest = "DeepForestIsland3"
            NameMon = "Fishman Raider"
            CFrameQuest = CFrame.new(-10581.6563, 330.872955, -8761.18652, -0.882952213, 0, 0.469463557, 0, 1, 0, -0.469463557, 0, -0.882952213)
            CFrameMon = CFrame.new(-10407.5263671875, 331.76263427734375, -8368.5166015625)
        elseif MyLevel >= 1800 and MyLevel <= 1824 then
            Mon = "Fishman Captain"
            LevelQuest = 2
            NameQuest = "DeepForestIsland3"
            NameMon = "Fishman Captain"
            CFrameQuest = CFrame.new(-10581.6563, 330.872955, -8761.18652, -0.882952213, 0, 0.469463557, 0, 1, 0, -0.469463557, 0, -0.882952213)
            CFrameMon = CFrame.new(-10994.701171875, 352.38140869140625, -9002.1103515625)
        elseif MyLevel >= 1825 and MyLevel <= 1849 then
            Mon = "Forest Pirate"
            LevelQuest = 1
            NameQuest = "DeepForestIsland"
            NameMon = "Forest Pirate"
            CFrameQuest = CFrame.new(-13234.04, 331.488495, -7625.40137, 0.707134247, -0, -0.707079291, 0, 1, -0, 0.707079291, 0, 0.707134247)
            CFrameMon = CFrame.new(-13274.478515625, 332.3781433105469, -7769.58056640625)
        elseif MyLevel >= 1850 and MyLevel <= 1899 then
            Mon = "Mythological Pirate"
            LevelQuest = 2
            NameQuest = "DeepForestIsland"
            NameMon = "Mythological Pirate"
            CFrameQuest = CFrame.new(-13234.04, 331.488495, -7625.40137, 0.707134247, -0, -0.707079291, 0, 1, -0, 0.707079291, 0, 0.707134247)
            CFrameMon = CFrame.new(-13680.607421875, 501.08154296875, -6991.189453125)
        elseif MyLevel >= 1900 and MyLevel <= 1924 then
            Mon = "Jungle Pirate"
            LevelQuest = 1
            NameQuest = "DeepForestIsland2"
            NameMon = "Jungle Pirate"
            CFrameQuest = CFrame.new(-12680.3818, 389.971039, -9902.01953, -0.0871315002, 0, 0.996196866, 0, 1, 0, -0.996196866, 0, -0.0871315002)
            CFrameMon = CFrame.new(-12256.16015625, 331.73828125, -10485.8369140625)
        elseif MyLevel >= 1925 and MyLevel <= 1974 then
            Mon = "Musketeer Pirate"
            LevelQuest = 2
            NameQuest = "DeepForestIsland2"
            NameMon = "Musketeer Pirate"
            CFrameQuest = CFrame.new(-12680.3818, 389.971039, -9902.01953, -0.0871315002, 0, 0.996196866, 0, 1, 0, -0.996196866, 0, -0.0871315002)
            CFrameMon = CFrame.new(-13457.904296875, 391.545654296875, -9859.177734375)
        elseif MyLevel >= 1975 and MyLevel <= 1999 then
            Mon = "Reborn Skeleton"
            LevelQuest = 1
            NameQuest = "HauntedQuest1"
            NameMon = "Reborn Skeleton"
            CFrameQuest = CFrame.new(-9479.2168, 141.215088, 5566.09277, 0, 0, 1, 0, 1, -0, -1, 0, 0)
            CFrameMon = CFrame.new(-8763.7236328125, 165.72299194335938, 6159.86181640625)
        elseif MyLevel >= 2000 and MyLevel <= 2024 then
            Mon = "Living Zombie"
            LevelQuest = 2
            NameQuest = "HauntedQuest1"
            NameMon = "Living Zombie"
            CFrameQuest = CFrame.new(-9479.2168, 141.215088, 5566.09277, 0, 0, 1, 0, 1, -0, -1, 0, 0)
            CFrameMon = CFrame.new(-10144.1318359375, 138.62667846679688, 5838.0888671875)
        elseif MyLevel >= 2025 and MyLevel <= 2049 then
            Mon = "Demonic Soul"
            LevelQuest = 1
            NameQuest = "HauntedQuest2"
            NameMon = "Demonic Soul"
            CFrameQuest = CFrame.new(-9516.99316, 172.017181, 6078.46533, 0, 0, -1, 0, 1, 0, 1, 0, 0)
            CFrameMon = CFrame.new(-9505.8720703125, 172.10482788085938, 6158.9931640625)
        elseif MyLevel >= 2050 and MyLevel <= 2074 then
            Mon = "Posessed Mummy"
            LevelQuest = 2
            NameQuest = "HauntedQuest2"
            NameMon = "Posessed Mummy"
            CFrameQuest = CFrame.new(-9516.99316, 172.017181, 6078.46533, 0, 0, -1, 0, 1, 0, 1, 0, 0)
            CFrameMon = CFrame.new(-9582.0224609375, 6.251527309417725, 6205.478515625)
        elseif MyLevel >= 2075 and MyLevel <= 2099 then
            Mon = "Peanut Scout"
            LevelQuest = 1
            NameQuest = "NutsIslandQuest"
            NameMon = "Peanut Scout"
            CFrameQuest = CFrame.new(-2104.3908691406, 38.104167938232, -10194.21875, 0, 0, -1, 0, 1, 0, 1, 0, 0)
            CFrameMon = CFrame.new(-2143.241943359375, 47.72198486328125, -10029.9951171875)
        elseif MyLevel >= 2100 and MyLevel <= 2124 then
            Mon = "Peanut President"
            LevelQuest = 2
            NameQuest = "NutsIslandQuest"
            NameMon = "Peanut President"
            CFrameQuest = CFrame.new(-2104.3908691406, 38.104167938232, -10194.21875, 0, 0, -1, 0, 1, 0, 1, 0, 0)
            CFrameMon = CFrame.new(-1859.35400390625, 38.10316848754883, -10422.4296875)
        elseif MyLevel >= 2125 and MyLevel <= 2149 then
            Mon = "Ice Cream Chef"
            LevelQuest = 1
            NameQuest = "IceCreamIslandQuest"
            NameMon = "Ice Cream Chef"
            CFrameQuest = CFrame.new(-820.64825439453, 65.819526672363, -10965.795898438, 0, 0, -1, 0, 1, 0, 1, 0, 0)
            CFrameMon = CFrame.new(-872.24658203125, 65.81957244873047, -10919.95703125)
        elseif MyLevel >= 2150 and MyLevel <= 2199 then
            Mon = "Ice Cream Commander"
            LevelQuest = 2
            NameQuest = "IceCreamIslandQuest"
            NameMon = "Ice Cream Commander"
            CFrameQuest = CFrame.new(-820.64825439453, 65.819526672363, -10965.795898438, 0, 0, -1, 0, 1, 0, 1, 0, 0)
            CFrameMon = CFrame.new(-558.06103515625, 112.04895782470703, -11290.7744140625)
        elseif MyLevel >= 2200 and MyLevel <= 2224 then
            Mon = "Cookie Crafter"
            LevelQuest = 1
            NameQuest = "CakeQuest1"
            NameMon = "Cookie Crafter"
            CFrameQuest = CFrame.new(-2021.32007, 37.7982254, -12028.7295, 0.957576931, -8.80302053e-08, 0.288177818, 6.9301187e-08, 1, 7.51931211e-08, -0.288177818, -5.2032135e-08, 0.957576931)
            CFrameMon = CFrame.new(-2374.13671875, 37.79826354980469, -12125.30859375)
        elseif MyLevel >= 2225 and MyLevel <= 2249 then
            Mon = "Cake Guard"
            LevelQuest = 2
            NameQuest = "CakeQuest1"
            NameMon = "Cake Guard"
            CFrameQuest = CFrame.new(-2021.32007, 37.7982254, -12028.7295, 0.957576931, -8.80302053e-08, 0.288177818, 6.9301187e-08, 1, 7.51931211e-08, -0.288177818, -5.2032135e-08, 0.957576931)
            CFrameMon = CFrame.new(-1598.3070068359375, 43.773197174072266, -12244.5810546875)
        elseif MyLevel >= 2250 and MyLevel <= 2274 then
            Mon = "Baking Staff"
            LevelQuest = 1
            NameQuest = "CakeQuest2"
            NameMon = "Baking Staff"
            CFrameQuest = CFrame.new(-1927.91602, 37.7981339, -12842.5391, -0.96804446, 4.22142143e-08, 0.250778586, 4.74911062e-08, 1, 1.49904711e-08, -0.250778586, 2.64211941e-08, -0.96804446)
            CFrameMon = CFrame.new(-1887.8099365234375, 77.6185073852539, -12998.3505859375)
        elseif MyLevel >= 2275 and MyLevel <= 2299 then
            Mon = "Head Baker"
            LevelQuest = 2
            NameQuest = "CakeQuest2"
            NameMon = "Head Baker"
            CFrameQuest = CFrame.new(-1927.91602, 37.7981339, -12842.5391, -0.96804446, 4.22142143e-08, 0.250778586, 4.74911062e-08, 1, 1.49904711e-08, -0.250778586, 2.64211941e-08, -0.96804446)
            CFrameMon = CFrame.new(-2216.188232421875, 82.884521484375, -12869.2939453125)
        elseif MyLevel >= 2300 and MyLevel <= 2324 then
            Mon = "Cocoa Warrior"
            LevelQuest = 1
            NameQuest = "ChocQuest1"
            NameMon = "Cocoa Warrior"
            CFrameQuest = CFrame.new(233.22836303710938, 29.876001358032227, -12201.2333984375)
            CFrameMon = CFrame.new(-21.55328369140625, 80.57499694824219, -12352.3876953125)
        elseif MyLevel >= 2325 and MyLevel <= 2349 then
            Mon = "Chocolate Bar Battler"
            LevelQuest = 2
            NameQuest = "ChocQuest1"
            NameMon = "Chocolate Bar Battler"
            CFrameQuest = CFrame.new(233.22836303710938, 29.876001358032227, -12201.2333984375)
            CFrameMon = CFrame.new(582.590576171875, 77.18809509277344, -12463.162109375)
        elseif MyLevel >= 2350 and MyLevel <= 2374 then
            Mon = "Sweet Thief"
            LevelQuest = 1
            NameQuest = "ChocQuest2"
            NameMon = "Sweet Thief"
            CFrameQuest = CFrame.new(150.5066375732422, 30.693693161010742, -12774.5029296875)
            CFrameMon = CFrame.new(165.1884765625, 76.05885314941406, -12600.8369140625)
        elseif MyLevel >= 2375 and MyLevel <= 2399 then
            Mon = "Candy Rebel"
            LevelQuest = 2
            NameQuest = "ChocQuest2"
            NameMon = "Candy Rebel"
            CFrameQuest = CFrame.new(150.5066375732422, 30.693693161010742, -12774.5029296875)
            CFrameMon = CFrame.new(134.86563110351562, 77.2476806640625, -12876.5478515625)
        elseif MyLevel >= 2400 and MyLevel <= 2424 then
            Mon = "Candy Pirate"
            LevelQuest = 1
            NameQuest = "CandyQuest1"
            NameMon = "Candy Pirate"
            CFrameQuest = CFrame.new(-1150.0400390625, 20.378934860229492, -14446.3349609375)
            CFrameMon = CFrame.new(-1310.5003662109375, 26.016523361206055, -14562.404296875)
        elseif MyLevel >= 2425 and MyLevel <= 2449 then
            Mon = "Snow Demon"
            LevelQuest = 2
            NameQuest = "CandyQuest1"
            NameMon = "Snow Demon"
            CFrameQuest = CFrame.new(-1150.0400390625, 20.378934860229492, -14446.3349609375)
            CFrameMon = CFrame.new(-880.2006225585938, 71.24776458740234, -14538.609375)
        elseif MyLevel >= 2450 and MyLevel <= 2474 then
            Mon = "Isle Outlaw"
            LevelQuest = 1
            NameQuest = "TikiQuest1"
            NameMon = "Isle Outlaw"
            CFrameQuest = CFrame.new(-16547.748046875, 61.13533401489258, -173.41360473632812)
            CFrameMon = CFrame.new(-16442.814453125, 116.13899993896484, -264.4637756347656)
        elseif MyLevel >= 2475 and MyLevel <= 2524 then
            Mon = "Island Boy"
            LevelQuest = 2
            NameQuest = "TikiQuest1"
            NameMon = "Island Boy"
            CFrameQuest = CFrame.new(-16547.748046875, 61.13533401489258, -173.41360473632812)
            CFrameMon = CFrame.new(-16901.26171875, 84.06756591796875, -192.88906860351562)
        elseif MyLevel >= 2525 and MyLevel <= 2550 then
            Mon = "Isle Champion"
            LevelQuest = 2
            NameQuest = "TikiQuest2"
            NameMon = "Isle Champion"
            CFrameQuest = CFrame.new(-16539.078125, 55.68632888793945, 1051.5738525390625)
            CFrameMon = CFrame.new(-16641.6796875, 235.7825469970703, 1031.282958984375)
        elseif MyLevel >= 2550 and MyLevel <= 2574 then
            Mon = "Serpent Hunter"
            LevelQuest = 1
            NameQuest = "TikiQuest3"
            NameMon = "Serpent Hunter"
            CFrameQuest = CFrame.new(-16665.1914, 104.596405, 1579.69434, 0.951068401, -0, -0.308980465, 0, 1, -0, 0.308980465, 0, 0.951068401)
            CFrameMon = CFrame.new(-16521.0625, 106.09285, 1488.78467, 0.469467044, 0, 0.882950008, 0, 1, 0, -0.882950008, 0, 0.469467044)
        elseif MyLevel >= 2575 and MyLevel <= 2599 then
            Mon = "Skull Slayer"
            LevelQuest = 2
            NameQuest = "TikiQuest3"
            NameMon = "Skull Slayer"
            CFrameQuest = CFrame.new(-16665.1914, 104.596405, 1579.69434, 0.951068401, -0, -0.308980465, 0, 1, -0, 0.308980465, 0, 0.951068401)
            CFrameMon = CFrame.new(-16887.7305, 113.074638, 1629.97778, -0.559032857, 1.2313353e-08, -0.829145491, 1.05618814e-09, 1, 1.41385428e-08, 0.829145491, 7.02817626e-09, -0.559032857)
        elseif MyLevel >= 2600 and MyLevel <= 2624 then
            Mon = "Reef Bandit"
            LevelQuest = 1
            NameQuest = "SubmergedQuest1"
            NameMon = "Reef Bandits"
            CFrameQuest = CFrame.new(10778.875, -2087.72437, 9265.18359, 0.934615612, -9.33109447e-08, -0.355659455, 9.17655143e-08, 1, -2.12154276e-08, 0.355659455, -1.28090019e-08, 0.934615612)
            CFrameMon = CFrame.new(11019.1318, -2146.06812, 9342.3916, -0.719955266, -1.74275385e-08, 0.69402045, 5.76556367e-08, 1, 8.49211546e-08, -0.69402045, 1.01153624e-07, -0.719955266)
            if getgenv().AutoFarm and (CFrameQuest.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude > 10000 then
            topos(CFrame.new(-16269.7041, 25.2288494, 1373.65955, 0.997390985, 1.47309942e-09, -0.0721890926, -4.00651912e-09, 0.99999994, -2.51183763e-09, 0.0721890852, 5.75363091e-10, 0.997390926))
            task.wait(2)
            local args = {"TravelToSubmergedIsland"} game:GetService("ReplicatedStorage").Modules.Net:FindFirstChild("RF/SubmarineWorkerSpeak"):InvokeServer(unpack(args))
            end
        elseif MyLevel >= 2625 and MyLevel <= 2649 then
            Mon = "Coral Pirate"
            LevelQuest = 2
            NameQuest = "SubmergedQuest1"
            NameMon = "Coral Pirates"
            CFrameQuest = CFrame.new(10778.875, -2087.72437, 9265.18359, 0.934615612, -9.33109447e-08, -0.355659455, 9.17655143e-08, 1, -2.12154276e-08, 0.355659455, -1.28090019e-08, 0.934615612)
            CFrameMon = CFrame.new(10808.6006, -2030.36145, 9364.2334, -0.775185347, -0.0359364748, 0.6307109, 0.0615428537, 0.989336014, 0.132010356, -0.628728986, 0.141148239, -0.764707148)
            if getgenv().AutoFarm and (CFrameQuest.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude > 10000 then
            topos(CFrame.new(-16269.7041, 25.2288494, 1373.65955, 0.997390985, 1.47309942e-09, -0.0721890926, -4.00651912e-09, 0.99999994, -2.51183763e-09, 0.0721890852, 5.75363091e-10, 0.997390926))
            task.wait(2)
            local args = {"TravelToSubmergedIsland"} game:GetService("ReplicatedStorage").Modules.Net:FindFirstChild("RF/SubmarineWorkerSpeak"):InvokeServer(unpack(args))
            end
        elseif MyLevel >= 2650 and MyLevel <= 2674 then
            Mon = "Sea Chanter"
            LevelQuest = 1
            NameQuest = "SubmergedQuest2"
            NameMon = "Sea Chanters"
            CFrameQuest = CFrame.new(10880.6855, -2086.20044, 10032.624, -0.321384728, 9.87648434e-08, -0.946948707, 7.13271007e-08, 1, 8.00902953e-08, 0.946948707, -4.18033075e-08, -0.321384728)
            CFrameMon = CFrame.new(10671.2715, -2057.59155, 10047.2588, -0.846484065, -3.11045447e-08, 0.532414079, -5.55383117e-08, 1, -2.98785316e-08, -0.532414079, -5.48610757e-08, -0.846484065)
            if getgenv().AutoFarm and (CFrameQuest.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude > 10000 then
            topos(CFrame.new(-16269.7041, 25.2288494, 1373.65955, 0.997390985, 1.47309942e-09, -0.0721890926, -4.00651912e-09, 0.99999994, -2.51183763e-09, 0.0721890852, 5.75363091e-10, 0.997390926))
            task.wait(2)
            local args = {"TravelToSubmergedIsland"} game:GetService("ReplicatedStorage").Modules.Net:FindFirstChild("RF/SubmarineWorkerSpeak"):InvokeServer(unpack(args))
            end
        elseif MyLevel >= 2675 and MyLevel <= 2699 then
            Mon = "Ocean Prophet"
            LevelQuest = 2
            NameQuest = "SubmergedQuest2"
            NameMon = "Ocean Prophets"
            CFrameQuest = CFrame.new(10880.6855, -2086.20044, 10032.624, -0.321384728, 9.87648434e-08, -0.946948707, 7.13271007e-08, 1, 8.00902953e-08, 0.946948707, -4.18033075e-08, -0.321384728)
            CFrameMon = CFrame.new(11008.5195, -2007.72839, 10223.0791, -0.688615739, 2.33523378e-09, -0.725126445, 2.99292546e-09, 1, 3.78221315e-10, 0.725126445, -1.90980032e-09, -0.688615739)
            if getgenv().AutoFarm and (CFrameQuest.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude > 10000 then
            topos(CFrame.new(-16269.7041, 25.2288494, 1373.65955, 0.997390985, 1.47309942e-09, -0.0721890926, -4.00651912e-09, 0.99999994, -2.51183763e-09, 0.0721890852, 5.75363091e-10, 0.997390926))
            task.wait(2)
            local args = {"TravelToSubmergedIsland"} game:GetService("ReplicatedStorage").Modules.Net:FindFirstChild("RF/SubmarineWorkerSpeak"):InvokeServer(unpack(args))
            end
        elseif MyLevel >= 2700 and MyLevel <= 2724 then
            Mon = "High Disciple"
            LevelQuest = 1
            NameQuest = "SubmergedQuest3"
            NameMon = "High Disciple"
            CFrameQuest = CFrame.new(9640.08789, -1992.44507, 9613.65234, -0.957327187, 4.11991223e-08, 0.289006323, 1.5775445e-08, 1, -9.02985846e-08, -0.289006323, -8.18860855e-08, -0.957327187)
            CFrameMon = CFrame.new(9750.41602, -1966.93884, 9753.36035, -0.749824047, 5.57797613e-08, -0.661637306, 2.03500754e-08, 1, 6.1243199e-08, 0.661637306, 3.24572511e-08, -0.749824047)
            if getgenv().AutoFarm and (CFrameQuest.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude > 10000 then
            topos(CFrame.new(-16269.7041, 25.2288494, 1373.65955, 0.997390985, 1.47309942e-09, -0.0721890926, -4.00651912e-09, 0.99999994, -2.51183763e-09, 0.0721890852, 5.75363091e-10, 0.997390926))
            task.wait(2)
            local args = {"TravelToSubmergedIsland"} game:GetService("ReplicatedStorage").Modules.Net:FindFirstChild("RF/SubmarineWorkerSpeak"):InvokeServer(unpack(args))
            end
        elseif MyLevel >= 2725 then
            Mon = "Grand Devotee"
            LevelQuest = 2
            NameQuest = "SubmergedQuest3"
            NameMon = "Grand Devotee"
            CFrameQuest = CFrame.new(9640.08789, -1992.44507, 9613.65234, -0.957327187, 4.11991223e-08, 0.289006323, 1.5775445e-08, 1, -9.02985846e-08, -0.289006323, -8.18860855e-08, -0.957327187)
            CFrameMon = CFrame.new(9611.70508, -1993.47119, 9882.68848, -0.591375351, 4.14332426e-08, -0.806396425, 4.73774868e-08, 1, 1.66361875e-08, 0.806396425, -2.83668058e-08, -0.591375351)
            if getgenv().AutoFarm and (CFrameQuest.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude > 10000 then
            topos(CFrame.new(-16269.7041, 25.2288494, 1373.65955, 0.997390985, 1.47309942e-09, -0.0721890926, -4.00651912e-09, 0.99999994, -2.51183763e-09, 0.0721890852, 5.75363091e-10, 0.997390926))
            task.wait(2)
            local args = {"TravelToSubmergedIsland"} game:GetService("ReplicatedStorage").Modules.Net:FindFirstChild("RF/SubmarineWorkerSpeak"):InvokeServer(unpack(args))
            end
        end
    end

    -- ===== FALLBACK ĐỘNG (port từ RealKidHub) =====
    -- Bảng level cứng ở trên mà thiếu (game ra level/đảo mới) thì tự đọc dữ liệu
    -- quest + điểm spawn quái thẳng từ game, khỏi cần chờ cập nhật script.
    if not Mon or Mon == "" then
        local dyn = LDZDynamicQuest()
        if dyn and dyn.Mob then
            Mon         = dyn.Mob
            NameMon     = dyn.Mob
            NameQuest   = dyn.NameQuest
            LevelQuest  = dyn.ID
            CFrameQuest = LDZQuestNpc[dyn.NameQuest]
            CFrameMon   = LDZMobSpawnCFrame(dyn.Mob)
        end
    end
    if NameQuest and not CFrameQuest then
        CFrameQuest = LDZQuestNpc[NameQuest]
    end
    if NameMon and not CFrameMon then
        CFrameMon = LDZMobSpawnCFrame(NameMon)
    end
    -- để Mon = "" thay vì nil: tránh BringEnemy(nil) kéo TOÀN BỘ quái về một chỗ
    if not Mon then Mon = "" end
    if not NameMon then NameMon = Mon end
end
function requestEntrance(aJ)
    local args = { "requestEntrance", aJ }
    game.ReplicatedStorage.Remotes.CommF_:InvokeServer(unpack(args))
    local oldcframe = game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame
    local char = game.Players.LocalPlayer.Character.HumanoidRootPart
    char.CFrame = CFrame.new(oldcframe.X, oldcframe.Y + 50, oldcframe.Z)
    task.wait(0.5)
end
getgenv().TweenSpeed = getgenv().TweenSpeed or 150
getgenv().currentTween = nil
getgenv().SpamTeleportCount = getgenv().SpamTeleportCount or 8
getgenv().SpamTeleportDelay = getgenv().SpamTeleportDelay or 0.06
getgenv().tpbypass = getgenv().tpbypass == nil and false or getgenv().tpbypass
getgenv().AllowedTeleporterNames = getgenv().AllowedTeleporterNames or {"Castle on the sea","Mansion","Hydra Island","Floating Turtle","Beautiful Pirate"}
getgenv().AutoSetSpawn = getgenv().AutoSetSpawn == nil and true or getgenv().AutoSetSpawn
getgenv().AutoResetTeleport = getgenv().AutoResetTeleport == nil and false or getgenv().AutoResetTeleport

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if ReplicatedStorage and ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommF_") then
    pcall(function() ReplicatedStorage.Remotes.CommF_:InvokeServer("SetSpawnPoint") end)
end

-- [HẮC BÀO HUB] Đã xoá hàm CHẾT "safeChar" (11 dòng) — không nơi nào gọi. Xem BAOCAO_PHANLOAI_CODE.md mục 8.

local function removeBodyControllers(hrp)
    if not hrp then return end
    for i = #hrp:GetChildren(), 1, -1 do
        local v = hrp:GetChildren()[i]
        if v:IsA("BodyVelocity") or v:IsA("BodyGyro") or v:IsA("BodyPosition") or v:IsA("VectorForce") then
            pcall(function() v:Destroy() end)
        end
    end
end

-- [HẮC BÀO HUB] Đã xoá hàm CHẾT "waitForRespawn" (14 dòng) — không nơi nào gọi. Xem BAOCAO_PHANLOAI_CODE.md mục 8.

local function instantTeleport(hrp, cframe)
    if not hrp then return end
    removeBodyControllers(hrp)
    pcall(function()
        hrp.CFrame = cframe
        hrp.AssemblyLinearVelocity = Vector3.new(0,0,0)
        hrp.AssemblyAngularVelocity = Vector3.new(0,0,0)
    end)
end

-- [HẮC BÀO HUB] Đã xoá hàm CHẾT "spamTeleportPart" (25 dòng) — không nơi nào gọi. Xem BAOCAO_PHANLOAI_CODE.md mục 8.

-- [HẮC BÀO HUB] Đã xoá hàm CHẾT "getPartPosition" — chết dây chuyền sau khi nearestLocationTo bị xoá.

-- [HẮC BÀO HUB] Đã xoá hàm CHẾT "getLocations" — chết dây chuyền sau khi nearestLocationTo/sortedLocationsByDistance bị xoá.

-- [HẮC BÀO HUB] Đã xoá hàm CHẾT "nearestLocationTo" (17 dòng) — không nơi nào gọi. Xem BAOCAO_PHANLOAI_CODE.md mục 8.

-- [HẮC BÀO HUB] Đã xoá hàm CHẾT "sortedLocationsByDistance" (12 dòng) — không nơi nào gọi. Xem BAOCAO_PHANLOAI_CODE.md mục 8.

local function getCFrameFromLocation(loc)
    if not loc then return nil end
    if typeof(loc) == "CFrame" then return loc end
    if loc:IsA("BasePart") then return loc.CFrame end
    local cf = loc:FindFirstChild("CFrame")
    if cf and typeof(cf.CFrame) == "CFrame" then return cf.CFrame end
    local p = loc:FindFirstChild("Position")
    if p and typeof(p.Position) == "Vector3" then return CFrame.new(p.Position) end
    local bp = loc:FindFirstChildWhichIsA("BasePart")
    if bp then return bp.CFrame end
    local ok, modelCf = pcall(function() return loc:GetModelCFrame() end)
    if ok and modelCf then return modelCf end
    return nil
end

-- [HẮC BÀO HUB] Đã xoá hàm CHẾT "trySetSpawnAtLocation" (34 dòng) — không nơi nào gọi. Xem BAOCAO_PHANLOAI_CODE.md mục 8.

getgenv().TweenNoClipRefCount = getgenv().TweenNoClipRefCount or 0

spawn(function()
    pcall(function()
        RunService.Stepped:Connect(function()
            if getgenv().TweenNoClipRefCount > 0 or getgenv().NoClip then
                local plr = Players.LocalPlayer
                local char = plr and plr.Character
                if char then
                    for _, v in pairs(char:GetDescendants()) do
                        if v:IsA("BasePart") then
                            v.CanCollide = false
                        end
                    end
                end
            end
        end)
    end)
end)

local function tweenNoClipOn()
    getgenv().TweenNoClipRefCount = getgenv().TweenNoClipRefCount + 1
end

local function tweenNoClipOff(char)
    getgenv().TweenNoClipRefCount = math.max(0, getgenv().TweenNoClipRefCount - 1)
    if getgenv().TweenNoClipRefCount == 0 and not getgenv().NoClip then
        pcall(function()
            if not char then return end
            for _, part in pairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = true
                end
            end
        end)
    end
end

local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local function CancelCurrentTween()
    if getgenv().currentTween then
        pcall(function() getgenv().currentTween:Cancel() end)
        getgenv().currentTween = nil
    end
    getgenv().currentTweenTarget = nil
end
ToposFloatRefCount = 0

EntranceList = {}
GetNearEntrance = function(a)
    local choose = Vector3.new(0, 0, 0)
    local dis = math.huge
    EntranceList = {
        {
            ["Sky Arena 1"] = Vector3.new(-4654.3046875, 872.5831909179688, -1759.1536865234375),
            ["Sky Arena 2"] = Vector3.new(-7894.6181640625, 5547.14208984375, -380.2909851074219),
            ["UndeyWater City 1"] = Vector3.new(61163.8515625, 11.680007934570312, 1819.7840576171875),
            ["UndeyWater City 2"] = Vector3.new(3864.68798828125, 5.41372013092041, -1926.2139892578125)
        },
        {
            ["Mansion"] = Vector3.new(-288.0594177246094, 305.90118408203125, 613.7842407226562),
            ["Swan Room"] = Vector3.new(2284.96533203125, 15.192192077636719, 897.8220825195312),
            ["Out Ship"] = Vector3.new(-6518.1787109375, 83.2271957397461, -145.9620819091797),
            ["In Ship"] = Vector3.new(923.448486328125, 125.0971908569336, 32883.55859375)
        },
        {
            ["Mansion"] = Vector3.new(-12550.44921875, 337.20880126953125, -7476.7158203125),
            ["Castle On The Sea"] = Vector3.new(-5073.84912109375, 314.5505676269531, -3152.5322265625),
            ["Hydra Island"] = Vector3.new(5681.67236328125, 1013.0841674804688, -313.3254699707031),
            ["Temple Of Time"] = Vector3.new(28294.119140625, 14896.5498046875, 103.02708435058594)
        },
    }
    local worldIdx = World1 and 1 or (World2 and 2 or 3)
    for r, v in pairs(EntranceList[worldIdx]) do
        if (v - a.Position).Magnitude < dis and v ~= choose then
            choose = v
            dis = (v - a.Position).Magnitude
        end
    end
    return choose
end
GetDistance = function(a, aa)
    if aa == nil then aa = game.Players.LocalPlayer.Character.HumanoidRootPart.Position end
    if typeof(a) == "CFrame" then
        return (a.Position - aa).Magnitude
    elseif typeof(a) == "Vector3" then
        return (a - aa).Magnitude
    end
end
local PortalUnlocked = false
spawn(function()
    while wait() do
        pcall(function()
            if game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer('GetUnlockables')["DefeatedIndraTrueForm"] then
                PortalUnlocked = true
            end
        end)
    end
end)
Entranceto = function(a)
    local args = {
        "requestEntrance",
        a
    }
    game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer(unpack(args))
    local plr = Players.LocalPlayer
    plr.Character.PrimaryPart.CFrame = CFrame.new(plr.Character.PrimaryPart.CFrame.X, plr.Character.PrimaryPart.CFrame.Y + 120, plr.Character.PrimaryPart.CFrame.Z)
    task.wait(.1)
end

local function ToggleFloat(state)
    local plr = Players.LocalPlayer
    local Character = plr.Character
    if not Character or not Character:FindFirstChild("HumanoidRootPart") then return end

    local HRP = Character.HumanoidRootPart

    if state then
        if not HRP:FindFirstChild("FlyVel") then
            local bv = Instance.new("BodyVelocity")
            bv.Name = "FlyVel"
            bv.Parent = HRP
            bv.MaxForce = Vector3.new(100000, 100000, 100000)
            bv.Velocity = Vector3.new(0, 0, 0)
        end
        if Character:FindFirstChild("Humanoid") then
            Character.Humanoid.PlatformStand = true
        end
    else
        if HRP:FindFirstChild("FlyVel") then
            HRP.FlyVel:Destroy()
        end
        if Character:FindFirstChild("Humanoid") then
            Character.Humanoid.PlatformStand = false
        end
    end
end

getgenv().NoClip = false
local NoClipLoop
NoClipLoop = RunService.Stepped:Connect(function()
    if getgenv().NoClip then
        local plr = Players.LocalPlayer
        local Character = plr.Character
        if Character then
            for _, part in pairs(Character:GetChildren()) do
                if part:IsA("BasePart") then
                    part.CanCollide = false
                end
            end
        end
    end
end)

RunService.Stepped:Connect(function()
    pcall(function()
        local char = plr.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not (char and hrp and hum) then return end
        if _G.AutoBone or _G.Auto_Cake_Prince or _G.farmlv or _G.FarmTyrant or _G.AutoFarmMaterial then
            local bv = hrp:FindFirstChild("BodyClip")
            if not bv then bv = Instance.new("BodyVelocity") bv.Name = "BodyClip" bv.Parent = hrp bv.MaxForce = Vector3.new(1e5, 1e5, 1e5) bv.Velocity = Vector3.zero end
            hum:ChangeState(11)
            for _, v in ipairs(char:GetDescendants()) do if v:IsA("BasePart") then v.CanCollide = false v.CanTouch = false end end
        else
            local bv = hrp:FindFirstChild("BodyClip") if bv then bv:Destroy() end
        end
    end)
end)

local pmtCurrentTween, pmtLastTweenTarget
local pmtTweenActive = false
local pmtLastTPTime = tick()
local pmtBlockUntil = 0
local pmtRecentlySpawn = 0
local pmtFloatConn

if workspace:FindFirstChild("BH_TweenPart") then
    workspace.BH_TweenPart:Destroy()
end
local BH_TweenPart = Instance.new("Part")
BH_TweenPart.Name = "BH_TweenPart"
BH_TweenPart.Size = Vector3.new(1, 1, 1)
BH_TweenPart.Transparency = 1
BH_TweenPart.CanCollide = false
BH_TweenPart.Anchored = true
BH_TweenPart.Parent = workspace

spawn(function()
    while task.wait() do
        pcall(function()
            local plr = Players.LocalPlayer
            local char = plr and plr.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            if pmtTweenActive then

                if (BH_TweenPart.Position - hrp.Position).Magnitude <= 200 then
                    local keepFacing = hrp.CFrame - hrp.CFrame.Position
                    hrp.CFrame = CFrame.new(BH_TweenPart.Position) * keepFacing
                end
            else

                BH_TweenPart.CFrame = hrp.CFrame
            end
        end)
    end
end)

-- [HẮC BÀO HUB] Đã xoá hàm CHẾT "pmtCommF" (5 dòng) — không nơi nào gọi. Xem BAOCAO_PHANLOAI_CODE.md mục 8.

local function pmtStopFloat()
    if pmtFloatConn then
        pcall(function() pmtFloatConn:Disconnect() end)
        pmtFloatConn = nil
    end
end

-- [HẮC BÀO HUB] Đã xoá hàm CHẾT "pmtStartFloat" (26 dòng) — không nơi nào gọi. Xem BAOCAO_PHANLOAI_CODE.md mục 8.

local function pmtEndFloat(char)
    pmtStopFloat()
    pcall(function()
        if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then
            local bv = hrp:FindFirstChild("PMT_FloatBV")
            if bv then bv:Destroy() end
            local bg = hrp:FindFirstChild("PMT_FloatBG")
            if bg then bg:Destroy() end
        end
    end)
end

local function pmtClearTween()
    if pmtCurrentTween then
        pcall(function() pmtCurrentTween:Cancel() end)
        pmtCurrentTween = nil
    end
    pmtTweenActive = false
    pmtLastTweenTarget = nil
    getgenv().currentTween = nil
    getgenv().currentTweenTarget = nil
end

function CancelCurrentTween()
    pmtClearTween()
end

function topos(aL, circleRadius)
    if tick() < pmtBlockUntil then return end
    local TargetCFrame = typeof(aL) == "CFrame" and aL or getCFrameFromLocation(aL)
    if not TargetCFrame then return end
    pcall(function()
        local plr = Players.LocalPlayer
        local Character = plr.Character
        if not Character or not Character:FindFirstChild("HumanoidRootPart") then return end

        local HRP = Character.HumanoidRootPart
        local Hum = Character:FindFirstChildOfClass("Humanoid")
        if not Hum or Hum.Health <= 0 then return end

        local pos = TargetCFrame.Position
        local Distance = (pos - HRP.Position).Magnitude
        pmtLastTPTime = tick()

        if pmtTweenActive and pmtLastTweenTarget and (pos - pmtLastTweenTarget.Position).Magnitude < 5 then
            return
        end
        pmtClearTween()

        local Portal = GetNearEntrance(TargetCFrame)
        if (World3 or World2 or World1) and Portal and Portal ~= Vector3.new(0, 0, 0)
            and (Portal - pos).Magnitude + 150 < (HRP.Position - pos).Magnitude
            and tick() >= (getgenv().PortalBlockUntil or 0) then
            getgenv().NoClip = false
            ToggleFloat(false)
            local before = HRP.Position
            Entranceto(Portal)
            task.wait(0.5)
            local c2 = Players.LocalPlayer.Character
            local r2 = c2 and c2:FindFirstChild("HumanoidRootPart")
            if r2 and (r2.Position - before).Magnitude > 300 then
                return
            end
            -- cổng không dùng được: nghỉ 20 giây rồi bay thẳng tới đích
            getgenv().PortalBlockUntil = tick() + 20
        end

        getgenv().NoClip = true
        tweenNoClipOn()
        ToggleFloat(true)

        if Distance <= 60 then

            local keepFacing = HRP.CFrame - HRP.CFrame.Position
            local snapCFrame = CFrame.new(pos) * keepFacing
            HRP.CFrame = snapCFrame
            BH_TweenPart.CFrame = snapCFrame
            if not getgenv().AutoFarm then
                getgenv().NoClip = false
                tweenNoClipOff(Character)
                ToggleFloat(false)
            end
            return
        end

        BH_TweenPart.CFrame = HRP.CFrame

        -- Kiểu bay của FarmFrag: nhích từng khung hình, tự giảm tốc khi bị game kéo lùi
        local SPEED = tonumber(getgenv().TweenSpeed) or 200
        local goal = TargetCFrame.Position
        local cancelled = false
        local handle = { PlaybackState = Enum.PlaybackState.Playing }
        handle.Cancel = function()
            cancelled = true
            if handle.PlaybackState == Enum.PlaybackState.Playing then
                handle.PlaybackState = Enum.PlaybackState.Cancelled
            end
        end

        pmtTweenActive = true
        pmtCurrentTween = handle
        pmtLastTweenTarget = TargetCFrame
        getgenv().currentTween = handle
        getgenv().currentTweenTarget = pos

        task.spawn(function()
            local state = getgenv().CharSpeedState
            if not state then
                state = { cap = 1000, nextRaise = 0 }
                getgenv().CharSpeedState = state
            end
            local startT = tick()
            local cur = HRP.Position
            local bestDist = (goal - cur).Magnitude
            local lastProgress = tick()
            local watching = true
            local lastDist = nil
            local dead = false

            pcall(function()
                while not cancelled do
                    local char = Players.LocalPlayer.Character
                    if char ~= Character then break end
                    local root = char:FindFirstChild("HumanoidRootPart")
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    if not root or not hum or hum.Health <= 0 then dead = true break end
                    if root.Anchored or tick() - startT > 120 then break end

                    local dt = math.min(RunService.Heartbeat:Wait(), 0.1)
                    if cancelled then break end
                    local dist = (goal - root.Position).Magnitude
                    if dist <= 2.5 then break end

                    if dist < bestDist - 5 then
                        bestDist, lastProgress = dist, tick()
                    elseif tick() - lastProgress > 2.5 then
                        watching = false
                    end
                    if watching and lastDist and dist > lastDist + 40 then
                        state.cap = math.max(state.cap * 0.7, 120)
                        state.nextRaise = tick() + 3
                    end
                    lastDist = dist

                    local delta = goal - cur
                    local remain = delta.Magnitude
                    local step = math.min(math.min(SPEED, state.cap) * dt, 18)
                    if remain > step and tick() >= state.nextRaise then
                        state.cap = math.min(state.cap * 1.08, SPEED)
                        state.nextRaise = tick() + 1.5
                    end
                    if remain <= step or remain <= 0.05 then
                        cur = goal
                    else
                        cur = cur + delta / remain * step
                    end

                    local keepFacing = root.CFrame - root.CFrame.Position
                    root.CFrame = CFrame.new(cur) * keepFacing
                    BH_TweenPart.CFrame = CFrame.new(cur)
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.AssemblyAngularVelocity = Vector3.zero
                    getgenv().NoClip = true
                end

                if not cancelled then
                    local char = Players.LocalPlayer.Character
                    local root = char and char:FindFirstChild("HumanoidRootPart")
                    if char == Character and root and (goal - root.Position).Magnitude <= 2.5 then
                        root.CFrame = TargetCFrame
                        root.AssemblyLinearVelocity = Vector3.zero
                        root.AssemblyAngularVelocity = Vector3.zero
                        BH_TweenPart.CFrame = TargetCFrame
                        handle.PlaybackState = Enum.PlaybackState.Completed
                    end
                end
            end)

            if handle.PlaybackState == Enum.PlaybackState.Playing then
                handle.PlaybackState = Enum.PlaybackState.Cancelled
            end
            local isLatest = (pmtCurrentTween == handle) or (pmtCurrentTween == nil)
            if pmtCurrentTween == handle then
                pmtCurrentTween = nil
                pmtTweenActive = false
                if getgenv().currentTween == handle then
                    getgenv().currentTween = nil
                    getgenv().currentTweenTarget = nil
                end
            end
            if isLatest and (dead or not getgenv().AutoFarm) then
                getgenv().NoClip = false
                tweenNoClipOff(Character)
                ToggleFloat(false)
            end
        end)
    end)
end

function StopTween(target)
    local plr = Players.LocalPlayer
    local char = plr and plr.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    pmtClearTween()
    getgenv().NoClip = false
    tweenNoClipOff(char)
    pmtEndFloat(char)
    ToggleFloat(false)

    if not target then

        pmtBlockUntil = tick() + 1
        task.spawn(function()
            for i = 1, 10 do
                task.wait(0.1)
                pmtClearTween()
                getgenv().NoClip = false
                tweenNoClipOff(plr.Character)
                pmtEndFloat(plr.Character)
                ToggleFloat(false)
            end
        end)
    end

    if hrp then
        hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
        if not target then
            pcall(function() hrp.CFrame = hrp.CFrame + Vector3.new(0, 0, 0.01) end)
        end
    end
end
function TPB(CFgo, seat)
    local tween_s = game:GetService("TweenService")
    local info = TweenInfo.new((seat.Position - CFgo.Position).Magnitude / 300,Enum.EasingStyle.Linear)
    local tween = tween_s:Create(seat, info, {CFrame = CFgo})
    tween:Play()
    local tweenfunc = {}
    function tweenfunc:Stop()
        tween:Cancel()
    end
    return tweenfunc
end

function TPBSEA(CFgo)
    local tween_s = game:GetService("TweenService")
    local info = TweenInfo.new((game:GetService("Workspace").Boats.PirateBrigade.VehicleSeat.CFrame.Position - CFgo.Position).Magnitude / 300,Enum.EasingStyle.Linear)
    tween = tween_s:Create(game:GetService("Workspace").Boats.PirateBrigade.VehicleSeat,info,{CFrame = CFgo})
    tween:Play()
    local tweenfunc = {}
    function tweenfunc:Stop()
        tween:Cancel()
    end
    return tweenfunc
end

function TPP(CFgo)
    if game.Players.LocalPlayer.Character:WaitForChild("Humanoid").Health <= 0
    or not game:GetService("Players").LocalPlayer.Character:WaitForChild("Humanoid")
    then
        if tween then
            pcall(function() tween:Cancel() end)
        end
        repeat wait() until game:GetService("Players").LocalPlayer.Character:WaitForChild("Humanoid")
        and game:GetService("Players").LocalPlayer.Character:WaitForChild("Humanoid").Health > 0
        wait(7)
        return
    end
    local tween_s = game:GetService("TweenService")
    local info = TweenInfo.new((game:GetService("Players").LocalPlayer.Character.HumanoidRootPart.Position - CFgo.Position).Magnitude / 300,Enum.EasingStyle.Linear)
    tween = tween_s:Create(game.Players.LocalPlayer.Character.HumanoidRootPart,info,{CFrame = CFgo})
    tween:Play()
    local tweenfunc = {}
    function tweenfunc:Stop()
        tween:Cancel()
    end
    return tweenfunc
end
CheckF = function()
    if GetBP("Dragon-Dragon")
    or GetBP("Gas-Gas")
    or GetBP("Yeti-Yeti")
    or GetBP("Kitsune-Kitsune")
    or GetBP("T-Rex-T-Rex")
    then
        return true
    end
end
local plr = game:GetService("Players").LocalPlayer
GetBP = function(v)
    return plr.Backpack:FindFirstChild(v) or plr.Character:FindFirstChild(v)
end
local replicated = game:GetService("ReplicatedStorage")
GetM = function(Name)
    local inv = replicated.Remotes.CommF_:InvokeServer("getInventory")
    for _, tab in pairs(inv) do
        if type(tab) == "table" and tab.Type == "Material" and tab.Name == Name then
            return tab.Count
        end
    end
    return 0
end
-- [HẮC BÀO HUB] Đã xoá hàm CHẾT "getRoot" (3 dòng) — không nơi nào gọi. Xem BAOCAO_PHANLOAI_CODE.md mục 8.
local plr = Players.LocalPlayer
local function EquipWeapon(text)
    if not text then return end
    local bp = plr:FindFirstChild("Backpack")
    local tool = bp and bp:FindFirstChild(text)
    if tool and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid") then
        pcall(function() plr.Character.Humanoid:EquipTool(tool) end)
    end
end
local function weaponSc(weapon)
    local bp = plr:FindFirstChild("Backpack")
    if not bp then return end
    for _, v in pairs(bp:GetChildren()) do
        if v:IsA("Tool") and v.ToolTip == weapon then
            getgenv().SelectWeapon = v.Name
            EquipWeapon(v.Name)
            break
        end
    end
end
-- Engine fast attack chỉ bắn gói tin khi TRÊN TAY CÓ TOOL.
-- Bản cũ: getgenv().SelectWeapon chỉ được gán khi thấy vũ khí nằm trong Backpack,
-- nên sau khi chết/hồi sinh SelectWeapon = nil -> không equip -> không đánh được.
function LDZEnsureWeapon()
    local char = plr.Character
    local hum  = char and char:FindFirstChildOfClass("Humanoid")
    local bp   = plr:FindFirstChild("Backpack")
    if not (hum and bp) then return end

    local held = char:FindFirstChildOfClass("Tool")
    if held then
        if not getgenv().SelectWeapon then getgenv().SelectWeapon = held.Name end
        return held
    end

    EquipWeapon(getgenv().SelectWeapon)
    held = char:FindFirstChildOfClass("Tool")
    if held then return held end

    -- dự phòng: lấy vũ khí đúng loại đã chọn ở [Setting] Select Weapon
    local want = getgenv().SelectWP or "Melee"
    local pick, backup
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") then
            if t.ToolTip == want then pick = t break end
            if not backup and (t.ToolTip == "Melee" or t.ToolTip == "Sword") then backup = t end
        end
    end
    pick = pick or backup
    if pick then
        getgenv().SelectWeapon = pick.Name
        pcall(function() hum:EquipTool(pick) end)
        return pick
    end
    return nil
end
local plr = game.Players.LocalPlayer
DropFruits = function()
    for _, v3 in next, plr.Backpack:GetChildren() do
        if string.find(v3.Name, "Fruit") then
            EquipWeapon(v3.Name)
            wait(0.1)
            if plr.PlayerGui.Main.Dialogue.Visible == true then
                plr.PlayerGui.Main.Dialogue.Visible = false
            end
            EquipWeapon(v3.Name)
            plr.Character:FindFirstChild(v3.Name).EatRemote:InvokeServer("Drop")
        end
    end
    for _, b2 in pairs(plr.Character:GetChildren()) do
        if string.find(b2.Name, "Fruit") then
            EquipWeapon(b2.Name)
            wait(0.1)
            if plr.PlayerGui.Main.Dialogue.Visible == true then
                plr.PlayerGui.Main.Dialogue.Visible = false
            end
            EquipWeapon(b2.Name)
            plr.Character:FindFirstChild(b2.Name).EatRemote:InvokeServer("Drop")
        end
    end
end
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local replicated = ReplicatedStorage
function UpdStFruit()
    for _, item in next, plr.Backpack:GetChildren() do
        local StoreFruit = item:FindFirstChild("EatRemote", true)
        if StoreFruit then
            local fruitName = item:GetAttribute("OriginalName") or item.Name
            replicated.Remotes.CommF_:InvokeServer("StoreFruit", fruitName, item)
        end
    end
end
GetConnectionEnemies = function(a)
    for _, v in pairs(ReplicatedStorage:GetChildren()) do
        if v:IsA("Model")
        and ((typeof(a) == "table" and table.find(a, v.Name)) or v.Name == a)
        and v:FindFirstChild("Humanoid")
        and v.Humanoid.Health > 0 then
            return v
        end
    end
    local enemiesFolder = game.Workspace:FindFirstChild("Enemies")
    if enemiesFolder then
        for _, v in pairs(enemiesFolder:GetChildren()) do
            if v:IsA("Model")
            and ((typeof(a) == "table" and table.find(a, v.Name)) or v.Name == a)
            and v:FindFirstChild("Humanoid")
            and v.Humanoid.Health > 0 then
                return v
            end
        end
    end
end
local NetworkOwnership = syn and syn.set_network_ownership or setnetworkownership or function(...) end
local RequestOwnership = syn and syn.request_network_ownership or requestnetworkownership or function(...) end

-- ============================================================================
-- BRING MOB: port nguyên cơ chế của RealKidHub (AlignPosition + dutditattach)
--
-- Bản cũ của LAMDIEUDEzz gây ra hiện tượng "giật lên giật xuống" khi đánh quái:
--   * BodyPosition MaxForce 1e6, P=500 kéo TẤT CẢ quái về ĐÚNG MỘT ĐIỂM PosMon
--     -> N con quái chồng khít lên nhau -> physics nổ -> đẩy ngược người chơi.
--   * v.PrimaryPart.CanCollide = true  -> quái húc vào người chơi.
--   * Chạy 20 lần/giây (task.wait(0.05)), mỗi lần RequestOwnership toàn bộ quái
--     trong 350 stud + xoá Animator -> client vật lý giật liên tục.
--   * game.Players.LocalPlayer.SimulationRadius = math.huge (gán sai chỗ, vô nghĩa).
--
-- RealKidHub làm khác: AlignPosition (mượt, không nổ physics), tắt CanCollide,
-- mỗi quái một offset ngẫu nhiên để không chồng khít, giới hạn 5 lần/giây,
-- chỉ đụng vào quái mà client đang sở hữu mạng, và tự khôi phục khi thả.
-- ============================================================================

local LDZBringLast = 0
local LDZSimLast   = 0
local LDZOwnReq    = setmetatable({}, { __mode = "k" })

local function LDZOwnsPart(part)
    if not part then return false end
    local ok, anchored = pcall(function() return part.Anchored end)
    if not ok or anchored then return false end
    if isnetworkowner then
        local s, r = pcall(isnetworkowner, part)
        if s and r == true then return true end
        if s and r == false then return false end
    end
    local s2, age = pcall(function() return part.ReceiveAge end)
    return (s2 and age == 0) or false
end

-- xin quyền sở hữu mạng, nhưng CHỈ 1 lần/giây cho mỗi quái.
-- (bản cũ gọi RequestOwnership cho TOÀN BỘ quái trong 350 stud, 20 lần/giây
--  -> client vật lý giật liên tục)
local function LDZAskOwn(part)
    local now = tick()
    if (LDZOwnReq[part] or 0) > now - 1 then return end
    LDZOwnReq[part] = now
    pcall(function() RequestOwnership(part) end)
    pcall(function() NetworkOwnership(part, true) end)
end

local function LDZClearBring()
    local enemiesFolder = workspace:FindFirstChild("Enemies")
    if not enemiesFolder then return end
    for _, mob in ipairs(enemiesFolder:GetChildren()) do
        local root = mob:FindFirstChild("HumanoidRootPart")
        if root then
            local att = root:FindFirstChild("dutditattach")
            if att then att:Destroy() end
            -- dọn luôn BodyPosition "EnemyFly" của bản cũ còn sót lại
            local bp = root:FindFirstChild("EnemyFly")
            if bp then bp:Destroy() end
        end
    end
end

-- force = true: bỏ qua công tắc BringMob (raid cần kéo quái kể cả khi chưa bật BringMob)
function BringEnemy(mobNames, targetPos, force)
    if not (force or getgenv().BringMob) then return end

    local char = game.Players.LocalPlayer.Character
    if not char then return end
    local myRoot = char:FindFirstChild("HumanoidRootPart")
    local myHum  = char:FindFirstChildOfClass("Humanoid")
    if not (myRoot and myHum) or myHum.Health <= 0 then return end

    local dest = targetPos or PosMon
    if typeof(dest) == "CFrame" then dest = dest.Position end
    if typeof(dest) ~= "Vector3" then return end

    local enemiesFolder = workspace:FindFirstChild("Enemies")
    if not enemiesFolder then return end

    -- 5 lần/giây thay vì 20 lần/giây như bản cũ
    local now = tick()
    if now - LDZBringLast < 0.2 then return end
    LDZBringLast = now

    if sethiddenproperty and now - LDZSimLast >= 1 then
        LDZSimLast = now
        pcall(sethiddenproperty, game.Players.LocalPlayer, "SimulationRadius", 2000)
    end

    local bringRange = tonumber(getgenv().BringRange) or 350
    local maxMob     = tonumber(getgenv().BringMobMax) or 12
    local count      = 0

    for _, child in ipairs(enemiesFolder:GetChildren()) do
        local hum  = child:FindFirstChildOfClass("Humanoid")
        local hrp  = child:FindFirstChild("HumanoidRootPart")
        if hum and hrp then
            local att  = hrp:FindFirstChild("dutditattach")
            local dead = hum.Health <= 0
            local far  = (hrp.Position - dest).Magnitude > bringRange
            local nameOk = (mobNames == nil)
                or (typeof(mobNames) == "table" and table.find(mobNames, child.Name) ~= nil)
                or (typeof(mobNames) == "string" and mobNames ~= "" and child.Name == mobNames)

            local want = nameOk and not dead and not far and count < maxMob
            if want and not LDZOwnsPart(hrp) then
                -- chưa sở hữu mạng: xin quyền (giới hạn 1 lần/giây/quái) rồi chờ
                LDZAskOwn(hrp)
                want = false
            end

            if want then
                count = count + 1

                if not att then
                    -- nhớ lại trạng thái gốc để khôi phục lúc thả quái
                    local walkSpeed   = hum.WalkSpeed
                    local jumpPower   = hum.JumpPower
                    local autoRotate  = hum.AutoRotate
                    local platformStand = hum.PlatformStand
                    local canCollideByPart = {}
                    for _, part in ipairs(child:GetChildren()) do
                        if part:IsA("BasePart") then canCollideByPart[part] = part.CanCollide end
                    end

                    att = Instance.new("Attachment")
                    att.Name = "dutditattach"
                    att.Parent = hrp
                    -- offset ngẫu nhiên: quái KHÔNG bị xếp chồng khít một điểm
                    att:SetAttribute("SavedOffset", Vector3.new(math.random(-3, 3), 0, math.random(-3, 3)))
                    att.Destroying:Connect(function()
                        if hum.Parent and hum.Health > 0 then
                            hum.WalkSpeed     = walkSpeed
                            hum.JumpPower     = jumpPower
                            hum.AutoRotate    = autoRotate
                            hum.PlatformStand = platformStand
                        end
                        for part, canCollide in pairs(canCollideByPart) do
                            if part.Parent then part.CanCollide = canCollide end
                        end
                    end)
                end

                -- TẮT VA CHẠM: đây là nguyên nhân chính làm người chơi bị
                -- húc giật lên giật xuống khi đứng trên đầu quái
                for _, part in ipairs(child:GetChildren()) do
                    if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
                end

                hum.WalkSpeed  = 0
                hum.JumpPower  = 0
                hum.AutoRotate = false
                if not hum.PlatformStand then hum.PlatformStand = true end
                hrp.AssemblyLinearVelocity  = Vector3.new(0, 0, 0)
                hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)

                local pos = dest + (att:GetAttribute("SavedOffset") or Vector3.new(0, 0, 0))
                local alignPos = att:FindFirstChild("dutditaglin")
                if alignPos then
                    if (alignPos.Position - pos).Magnitude > 0.1 then alignPos.Position = pos end
                else
                    local align = Instance.new("AlignPosition")
                    align.Name          = "dutditaglin"
                    align.Attachment0   = att
                    align.Mode          = Enum.PositionAlignmentMode.OneAttachment
                    align.MaxForce      = 1000000
                    align.MaxVelocity   = 350
                    align.Responsiveness = 40
                    align.Position      = pos
                    align.Parent        = att

                    local orient = Instance.new("AlignOrientation")
                    orient.Name          = "dutditorient"
                    orient.Attachment0   = att
                    orient.Mode          = Enum.OrientationAlignmentMode.OneAttachment
                    orient.MaxTorque     = 1000000
                    orient.Responsiveness = 40
                    orient.CFrame        = CFrame.new()
                    orient.Parent        = att
                end
            else
                if att then att:Destroy() end
            end
        end
    end
end

spawn(function()
    while task.wait(0.5) do
        pcall(function()
            if not (getgenv().BringMob and PosMon) then LDZClearBring() end
        end)
    end
end)
local Attack = {}
Attack.__index = Attack
Attack.Alive = function(model)
    if not model then
        return
    end
    local Humanoid = model:FindFirstChild("Humanoid")
    return Humanoid and Humanoid.Health > 0
end
-- ===== Attack: port từ RealKidHub (v6.Kill / v6.Mas / v6.Masgun) =====
-- ----------------------------------------------------------------------------
-- GIỮ VỊ TRÍ TRÊN ĐẦU QUÁI  (fix "giật lên giật xuống")
--
-- Bản cũ: mỗi khung hình gọi topos() theo CFrame THẬT của quái. Quái Blox Fruits
-- vừa chạy vừa nhấp nhô lên xuống nên nhân vật bị kéo nhấp nhô theo; cộng thêm
-- BringEnemy kéo cả đàn quái chồng khít vào đúng một điểm (CanCollide = true)
-- nên chúng húc ngược lại người chơi -> nảy lên nảy xuống liên tục.
--
-- Bản này (theo RealKidHub): NEO một CFrame cố định lúc bắt đầu đánh, chỉ neo
-- lại khi quái chạy xa hơn 25 stud, rồi GHIM CỨNG bằng Heartbeat.
-- Mặc định giữ đúng 15 stud trên đầu quái (getgenv().FarmHeight = 15).
-- ----------------------------------------------------------------------------
LDZHoldState = { model = nil, anchor = nil, dest = nil, untilT = 0, conn = nil }
getgenv().LDZ_Hold = LDZHoldState

function LDZStopHold()
    LDZHoldState.model  = nil
    LDZHoldState.anchor = nil
    LDZHoldState.dest   = nil
    LDZHoldState.untilT = 0
end

-- CFrame neo: lấy MỘT LẦN, chỉ làm mới khi quái đã dời đi quá 25 stud
local function LDZAnchor(model, hrp)
    if LDZHoldState.model ~= model or typeof(LDZHoldState.anchor) ~= "CFrame" then
        LDZHoldState.model  = model
        LDZHoldState.anchor = hrp.CFrame
        return LDZHoldState.anchor
    end
    if (LDZHoldState.anchor.Position - hrp.Position).Magnitude > 25 then
        LDZHoldState.anchor = hrp.CFrame
    end
    return LDZHoldState.anchor
end

-- Heartbeat ghim cứng vị trí: không để trọng lực hay quái húc làm nảy nhân vật.
-- Tự hết hạn sau 0.4 giây kể từ lần gọi LDZHoldAbove cuối -> không giành quyền
-- điều khiển nhân vật với các tính năng khác (farm rương, dịch chuyển, ...).
pcall(function()
    LDZHoldState.conn = game:GetService("RunService").Heartbeat:Connect(function()
        local dest = LDZHoldState.dest
        if not dest then return end
        if tick() > LDZHoldState.untilT then return end
        local char = game.Players.LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return end
        -- đang bay tới (xa hơn 6 stud) thì để topos lo, không ghim
        if (root.Position - dest.Position).Magnitude > 6 then return end
        root.CFrame = dest
        root.AssemblyLinearVelocity  = Vector3.new(0, 0, 0)
        root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
    end)
end)

-- Bay/đứng yên trên đầu quái. height mặc định = getgenv().FarmHeight (15 stud).
function LDZHoldAbove(model, hrp, height, angleDeg, offsetCF)
    local h   = tonumber(height) or tonumber(getgenv().FarmHeight) or 15
    local ang = tonumber(angleDeg) or 180
    local anchor = LDZAnchor(model, hrp)
    local dest = anchor * (offsetCF or CFrame.new(0, h, 0)) * CFrame.Angles(0, math.rad(ang), 0)

    local char = game.Players.LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return dest end

    LDZHoldState.dest   = dest
    LDZHoldState.untilT = tick() + 0.4

    if (root.Position - dest.Position).Magnitude <= 6 then
        -- đã đúng chỗ: GHIM CỨNG, không gọi topos nữa -> hết giật
        root.CFrame = dest
        root.AssemblyLinearVelocity  = Vector3.new(0, 0, 0)
        root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
        if not root:FindFirstChild("FlyVel") then pcall(ToggleFloat, true) end
    else
        topos(dest, 3)
    end
    return dest
end

Attack.Kill = function(model, Succes)
    if not (model and Succes) then LDZStopHold() return end
    local hrp = model:FindFirstChild("HumanoidRootPart")
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not (hrp and hum) or hum.Health <= 0 then LDZStopHold() return end

    task.wait()
    EquipWeapon(getgenv().SelectWeapon)
    LDZEnsureWeapon()

    local char = game.Players.LocalPlayer.Character
    local tool = char and char:FindFirstChildOfClass("Tool")
    local tip  = (tool and tool.ToolTip) or ""
    local isFruit = (tip == "Blox Fruit")

    if not model:GetAttribute("Locked") then
        model:SetAttribute("Locked", hrp.CFrame)
    end

    -- giữ đúng 15 stud trên đầu quái; cầm trái ác quỷ thì 10 stud + xoay 90 độ
    local h = tonumber(getgenv().FarmHeight) or 15
    LDZHoldAbove(model, hrp, isFruit and 10 or h, isFruit and 90 or 180)
    PosMon = LDZHoldState.anchor.Position

    if RandomCFrame then
        -- Auto Spin Position: tạm ngừng ghim để Heartbeat không chặn vòng xoay
        LDZStopHold()
        local anchor = model:GetAttribute("Locked") or hrp.CFrame
        local y2 = isFruit and 20 or h
        local offsets = {
            CFrame.new(0, y2, 25), CFrame.new(25, y2, 0), CFrame.new(-25, y2, 0),
            CFrame.new(0, y2, 25), CFrame.new(-25, y2, 0),
        }
        for _, off in ipairs(offsets) do
            task.wait(0.5)
            if model.Parent and hum.Health > 0 and hrp.Parent then
                topos(anchor * off)
            end
        end
    end
end
Attack.Mas = function(model, Succes, mobNames)
    if not (model and Succes) then return end
    local hrp = model:FindFirstChild("HumanoidRootPart")
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not (hrp and hum) or hum.Health <= 0 then return end

    if not model:GetAttribute("Locked") then
        model:SetAttribute("Locked", hrp.CFrame)
    end

    -- tính theo % máu (bản cũ so sánh Health với HealthM nên lệch khi đổi mục tiêu)
    local pct   = tonumber(getgenv().MasteryHealth) or 60
    HealthM     = hum.MaxHealth * pct / 100
    local lowHp = (hum.Health / hum.MaxHealth * 100) <= pct

    local anchor = LDZAnchor(model, hrp)
    PosMon = anchor.Position + (lowHp and Vector3.new(0, 20, 0) or Vector3.new(0, 3, 0))
    BringEnemy(mobNames)
    MousePos = hrp.Position
    task.wait(0.1)
    if not hrp.Parent then return end

    if lowHp then
        weaponSc("Blox Fruit")
        LDZHoldAbove(model, hrp, 20, 180)
        Useskills("Blox Fruit", "Z")
        Useskills("Blox Fruit", "X")
        Useskills("Blox Fruit", "C")
    else
        weaponSc("Melee")
        LDZHoldAbove(model, hrp, 30, 180)
    end
end
Attack.Masgun = function(model, Succes, mobNames)
    if not (model and Succes) then return end
    local hrp = model:FindFirstChild("HumanoidRootPart")
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not (hrp and hum) or hum.Health <= 0 then return end

    if not model:GetAttribute("Locked") then
        model:SetAttribute("Locked", hrp.CFrame)
    end

    local pct   = tonumber(getgenv().MasteryHealth) or 60
    HealthM     = hum.MaxHealth * pct / 100
    local lowHp = (hum.Health / hum.MaxHealth * 100) <= pct

    local anchor = LDZAnchor(model, hrp)
    PosMon = anchor.Position + Vector3.new(0, 3, 0)
    BringEnemy(mobNames)
    MousePos = hrp.Position
    task.wait(0.1)
    if not hrp.Parent then return end

    if lowHp then
        -- engine fast attack (mục [A]/[E]) sẽ tự bóp cò khi thấy tool là Gun
        weaponSc("Gun")
        LDZHoldAbove(model, hrp, nil, 0, CFrame.new(0, 35, 8))
        Useskills("Gun", "Z")
        Useskills("Gun", "X")
    else
        weaponSc("Melee")
        LDZHoldAbove(model, hrp, 30, 180)
    end
end
Attack.Sword = function(model, Succes, mobNames)
    if model and Succes then
        local hrp = model:FindFirstChild("HumanoidRootPart")
        local hum = model:FindFirstChildOfClass("Humanoid")
        if not (hrp and hum) or hum.Health <= 0 then LDZStopHold() return end
        if not model:GetAttribute("Locked") then
            model:SetAttribute("Locked", hrp.CFrame)
        end
        BringEnemy(mobNames)
        weaponSc("Sword")
        -- dùng CFrame NEO cố định thay vì CFrame thật đang nhấp nhô của quái
        LDZHoldAbove(model, hrp, 30, 180)
        PosMon = LDZHoldState.anchor.Position
        if RandomCFrame then
            LDZStopHold()
            local anchor = model:GetAttribute("Locked") or hrp.CFrame
            wait(0.1)
            topos(anchor * CFrame.new(0, 30, 25))
            wait(0.1)
            topos(anchor * CFrame.new(25, 30, 0))
            wait(0.1)
            topos(anchor * CFrame.new(-25, 30, 0))
            wait(0.1)
            topos(anchor * CFrame.new(0, 30, 25))
            wait(0.1)
            topos(anchor * CFrame.new(-25, 30, 0))
        end
    end
end
local SeaBlock = Instance.new("Part", workspace)
SeaBlock.Size = Vector3.new(1, 1, 1)
SeaBlock.Name = "SeaEventBlock"
SeaBlock.Anchored = true
SeaBlock.CanCollide = false
SeaBlock.CanTouch = false
SeaBlock.Transparency = 1
do
    local dup = workspace:FindFirstChild(SeaBlock.Name)
    if dup and dup ~= SeaBlock then dup:Destroy() end
end

getgenv().shouldTweenSea = false

local function SeaEventActive()
    return _G.SailBoats or _G.SailBoat_Hydra or _G.AutofindKitIs or _G.Shark or _G.TerrorShark
        or _G.Piranha or _G.MobCrew or _G.HCM or _G.PGB or _G.SeaBeast1 or _G.Leviathan1
        or _G.FishBoat or _G.FrozenTP or _G.tweenShrine or _G.Collect_Ember or _G.Trade_Ember
        or _G.AutoSeaEventAll
end

task.spawn(function()
    while task.wait() do
        pcall(function()
            local character = plr.Character
            local hrp = character and character:FindFirstChild("HumanoidRootPart")
            if not (character and hrp) then return end
            if SeaEventActive() then
                getgenv().shouldTweenSea = true
                if not hrp:FindFirstChild("BodyClip") then
                    local Noclip = Instance.new("BodyVelocity")
                    Noclip.Name = "BodyClip"
                    Noclip.Parent = hrp
                    Noclip.MaxForce = Vector3.new(100000, 100000, 100000)
                    Noclip.Velocity = Vector3.new(0, 0, 0)
                end
                for _, no in pairs(character:GetDescendants()) do
                    if no:IsA("BasePart") then no.CanCollide = false end
                end
            else
                getgenv().shouldTweenSea = false
                if hrp:FindFirstChild("BodyClip") then
                    hrp.BodyClip:Destroy()
                end
            end
        end)
    end
end)

task.spawn(function()
    while task.wait() do
        if SeaBlock and SeaBlock.Parent == workspace then
            getgenv().OnSeaFarm = getgenv().shouldTweenSea
        else
            getgenv().OnSeaFarm = false
        end
    end
end)

task.spawn(function()
    repeat task.wait() until plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    SeaBlock.CFrame = plr.Character.HumanoidRootPart.CFrame
    while task.wait() do
        pcall(function()
            local character = plr.Character
            local hrp = character and character:FindFirstChild("HumanoidRootPart")
            if getgenv().OnSeaFarm and hrp then
                if (hrp.Position - SeaBlock.Position).Magnitude <= 200 then
                    hrp.CFrame = SeaBlock.CFrame
                else
                    SeaBlock.CFrame = hrp.CFrame
                end
                if character then
                    for _, part in pairs(character:GetChildren()) do
                        if part:IsA("BasePart") then
                            part.CanCollide = false
                        end
                    end
                end
            else
                if character then
                    for _, part in pairs(character:GetChildren()) do
                        if part:IsA("BasePart") then
                            part.CanCollide = true
                        end
                    end
                end
            end
        end)
    end
end)

local function _tp(target)
    pcall(function()
        local gg
        if typeof(target) == "Vector3" then
            gg = CFrame.new(target)
        elseif typeof(target) == "CFrame" then
            gg = target
        elseif target then
            gg = target.CFrame
        end
        if not gg then return end

        local character = plr.Character
        local hrp = character and character:FindFirstChild("HumanoidRootPart")
        if not hrp then return end

        local distance = (gg.Position - SeaBlock.Position).Magnitude
        local tweenInfo = TweenInfo.new(math.max(distance / 300, 0.05), Enum.EasingStyle.Linear)
        local tween = game:GetService("TweenService"):Create(SeaBlock, tweenInfo, { CFrame = gg })

        if character.Humanoid.Sit == true then
            SeaBlock.CFrame = CFrame.new(SeaBlock.Position.X, gg.Y, SeaBlock.Position.Z)
        end

        tween:Play()
        task.spawn(function()
            while tween.PlaybackState == Enum.PlaybackState.Playing do
                if not getgenv().shouldTweenSea then
                    tween:Cancel()
                    break
                end
                task.wait(0.1)
            end
        end)
    end)
end
local function notween(cf)
    pcall(function()
        local character = plr.Character
        local hrp = character and character:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.CFrame = cf
        end
    end)
end
local TeleportToTarget = _tp

local function GetDistance(pos)
    local character = plr.Character
    local hrp = character and character:FindFirstChild("HumanoidRootPart")
    if not hrp then return math.huge end
    return (hrp.Position - pos).Magnitude
end

function CheckTerrorSharkSkills(v)
    if not (v and v:FindFirstChild("HumanoidRootPart") and v:FindFirstChild("Humanoid")) then return false end
    if GetDistance(v.HumanoidRootPart.Position) <= 600 then
        for _, track in pairs(v.Humanoid:GetPlayingAnimationTracks()) do
            if track.Animation.AnimationId == "rbxassetid://14977820392" then return true end
        end
    end
    return false
end

Attack.KillSea = function(model, Succes)
    if model and Succes then
        EquipWeapon(getgenv().SelectWeapon)
        if CheckTerrorSharkSkills(model) then
            _tp(model.HumanoidRootPart.CFrame * CFrame.new(0, 200, 0))
        else
            _tp(model.HumanoidRootPart.CFrame * CFrame.new(0, 15, 0))
        end
    end
end

CheckBoat = function()
    for i, v in pairs(workspace.Boats:GetChildren()) do
        if tostring(v.Owner.Value) == tostring(plr.Name) then
            return v
        end
    end
    return false
end
CheckEnemiesBoat = function()
    for _, v in pairs(workspace.Enemies:GetChildren()) do
        if (v.Name == "FishBoat") and v:FindFirstChild("Health").Value > 0 then
            return true
        end
    end
    return false
end
CheckPirateGrandBrigade = function()
    for _, v in pairs(workspace.Enemies:GetChildren()) do
        if (v.Name == "PirateGrandBrigade" or v.Name == "PirateBrigade") and v:FindFirstChild("Health").Value > 0 then
            return true
        end
    end
    return false
end
CheckShark = function()
    for _, v in pairs(workspace.Enemies:GetChildren()) do
        if v.Name == "Shark" and Attack.Alive(v) then
            return true
        end
    end
    return false
end
CheckTerrorShark = function()
    for _, v in pairs(workspace.Enemies:GetChildren()) do
        if v.Name == "Terrorshark" and Attack.Alive(v) then
            return true
        end
    end
    return false
end
CheckPiranha = function()
    for _, v in pairs(workspace.Enemies:GetChildren()) do
        if v.Name == "Piranha" and Attack.Alive(v) then
            return true
        end
    end
    return false
end
CheckFishCrew = function()
    for _, v in pairs(workspace.Enemies:GetChildren()) do
        if (v.Name == "Fish Crew Member" or v.Name == "Haunted Crew Member") and Attack.Alive(v) then
            return true
        end
    end
    return false
end
CheckHauntedCrew = function()
    for _, v in pairs(workspace.Enemies:GetChildren()) do
        if (v.Name == "Haunted Crew Member") and Attack.Alive(v) then
            return true
        end
    end
    return false
end
CheckSeaBeast = function()
    if workspace.SeaBeasts:FindFirstChild("SeaBeast1") then
        return true
    end
    return false
end
CheckLeviathan = function()
    if workspace.SeaBeasts:FindFirstChild("Leviathan") then
        return true
    end
    return false
end

local vim1 = game:GetService("VirtualInputManager")
Useskills = function(weapon, skill)
    if weapon == "Melee" then
        weaponSc("Melee")
        if skill == "Z" then
            vim1:SendKeyEvent(true, "Z", false, game)
            vim1:SendKeyEvent(false, "Z", false, game)
        elseif skill == "X" then
            vim1:SendKeyEvent(true, "X", false, game)
            vim1:SendKeyEvent(false, "X", false, game)
        elseif skill == "C" then
            vim1:SendKeyEvent(true, "C", false, game)
            vim1:SendKeyEvent(false, "C", false, game)
        end
    elseif weapon == "Sword" then
        weaponSc("Sword")
        if skill == "Z" then
            vim1:SendKeyEvent(true, "Z", false, game)
            vim1:SendKeyEvent(false, "Z", false, game)
        elseif skill == "X" then
            vim1:SendKeyEvent(true, "X", false, game)
            vim1:SendKeyEvent(false, "X", false, game)
        end
    elseif weapon == "Blox Fruit" then
        weaponSc("Blox Fruit")
        if skill == "Z" then
            vim1:SendKeyEvent(true, "Z", false, game)
            vim1:SendKeyEvent(false, "Z", false, game)
        elseif skill == "X" then
            vim1:SendKeyEvent(true, "X", false, game)
            vim1:SendKeyEvent(false, "X", false, game)
        elseif skill == "C" then
            vim1:SendKeyEvent(true, "C", false, game)
            vim1:SendKeyEvent(false, "C", false, game)
        elseif skill == "V" then
            vim1:SendKeyEvent(true, "V", false, game)
            vim1:SendKeyEvent(false, "V", false, game)
        end
    elseif weapon == "Gun" then
        weaponSc("Gun")
        if skill == "Z" then
            vim1:SendKeyEvent(true, "Z", false, game)
            vim1:SendKeyEvent(false, "Z", false, game)
        elseif skill == "X" then
            vim1:SendKeyEvent(true, "X", false, game)
            vim1:SendKeyEvent(false, "X", false, game)
        end
    end
    if weapon == "nil" and skill == "Y" then
        vim1:SendKeyEvent(true, "Y", false, game)
        vim1:SendKeyEvent(false, "Y", false, game)
    end
end
--[[======================================================================================
    HẮC BÀO HUB — UI LIBRARY v1.0
    Owner : LAMDIEUDEzz
    --------------------------------------------------------------------------------------
    Thư viện UI viết MỚI hoàn toàn (thay cho thư viện cũ LAMDIEUDEzz_UI).
    API giữ nguyên 100% chữ ký cũ => 290 ô chức năng sẵn có chạy không cần sửa 1 dòng:

        lib:MakeWindow{Title, SubTitle, ScriptFolder, Logo}          -> Window
        Window:MakeTab{Title, Icon, Order}                           -> tab
        Window:NewMinimizer{KeyCode}                                 -> Minimizer
        Minimizer:CreateMobileMinimizer{Image, BackgroundColor3}     -> MobileButton
        Window:Notify{Title, Content, Image, Duration}

        tab:AddSection(text)
        tab:AddParagraph(title, text)                                -> handle
        tab:AddButton{Name, Description, Callback}                   -> handle
        tab:AddToggle{Name, Description, Default, Callback}          -> handle
        tab:AddSlider{Name, Description, Min, Max, Default, Callback, Suffix} -> handle
        tab:AddDropdown{Name, Description, Options, Default, Callback, Multi} -> handle
        tab:AddTextBox{Name, Description, Placeholder, Callback}     -> handle
        tab:AddDiscordInvite{...}                                    -> handle (tương thích)

    Mọi handle đều có đủ: Set / Get / Refresh / SetTitle / SetDescription / SetOptions

    TÍNH NĂNG MỚI:
      * Sidebar tab dọc + huy hiệu chữ, thanh accent đánh dấu tab đang mở
      * Mỗi AddSection = 1 THẺ (card) bo góc, bấm tiêu đề để thu gọn / mở ra
      * Ô TÌM KIẾM: gõ tên chức năng -> liệt kê kết quả -> bấm là nhảy tới đúng tab
        và cuộn tới đúng dòng, dòng đó nháy sáng
      * Trang "Tổng quan" (Live Status) tự tạo, cập nhật realtime 0.5s/lần
          Window:RegisterStat(label, getter)   -- ô số liệu nhỏ (lưới 2 cột)
          Window:RegisterPanel(label, getter)  -- khung chữ rộng
      * ĐỔI THEME: 5 bộ màu, bấm nút trên thanh tiêu đề để xoay vòng, có lưu ra file
      * Kéo thả cửa sổ, thu nhỏ thành nút nổi (có avatar), thông báo góc phải
======================================================================================]]

local Library = (function()
    local UIS          = game:GetService("UserInputService")
    local TweenService = game:GetService("TweenService")
    local Players      = game:GetService("Players")

    local lib = {}

    ------------------------------------------------------------------ 1. THEME
    local THEMES = {
        ["Hắc Bào"] = {
            bg = Color3.fromRGB(17, 15, 24), side = Color3.fromRGB(12, 10, 18),
            item = Color3.fromRGB(30, 27, 42), item2 = Color3.fromRGB(40, 36, 55),
            accent = Color3.fromRGB(168, 85, 247), accent2 = Color3.fromRGB(99, 102, 241),
            text = Color3.fromRGB(238, 235, 248), sub = Color3.fromRGB(160, 154, 180),
            off = Color3.fromRGB(62, 57, 80), line = Color3.fromRGB(48, 43, 66),
        },
        ["Đêm Xanh"] = {
            bg = Color3.fromRGB(15, 20, 30), side = Color3.fromRGB(10, 14, 22),
            item = Color3.fromRGB(26, 34, 50), item2 = Color3.fromRGB(34, 45, 66),
            accent = Color3.fromRGB(0, 170, 255), accent2 = Color3.fromRGB(0, 220, 200),
            text = Color3.fromRGB(232, 240, 250), sub = Color3.fromRGB(150, 165, 185),
            off = Color3.fromRGB(52, 64, 86), line = Color3.fromRGB(40, 52, 74),
        },
        ["Huyết Nguyệt"] = {
            bg = Color3.fromRGB(24, 14, 16), side = Color3.fromRGB(17, 9, 11),
            item = Color3.fromRGB(42, 25, 28), item2 = Color3.fromRGB(56, 33, 37),
            accent = Color3.fromRGB(239, 68, 68), accent2 = Color3.fromRGB(249, 115, 22),
            text = Color3.fromRGB(250, 236, 236), sub = Color3.fromRGB(190, 158, 158),
            off = Color3.fromRGB(84, 52, 55), line = Color3.fromRGB(66, 40, 43),
        },
        ["Ngọc Lục Bảo"] = {
            bg = Color3.fromRGB(13, 22, 19), side = Color3.fromRGB(9, 16, 14),
            item = Color3.fromRGB(23, 40, 34), item2 = Color3.fromRGB(31, 53, 45),
            accent = Color3.fromRGB(16, 185, 129), accent2 = Color3.fromRGB(132, 204, 22),
            text = Color3.fromRGB(232, 248, 240), sub = Color3.fromRGB(150, 180, 168),
            off = Color3.fromRGB(46, 74, 63), line = Color3.fromRGB(36, 60, 51),
        },
        ["Bạch Kim"] = {
            bg = Color3.fromRGB(243, 243, 246), side = Color3.fromRGB(230, 230, 236),
            item = Color3.fromRGB(255, 255, 255), item2 = Color3.fromRGB(240, 240, 245),
            accent = Color3.fromRGB(30, 30, 40), accent2 = Color3.fromRGB(90, 90, 110),
            text = Color3.fromRGB(22, 22, 28), sub = Color3.fromRGB(105, 105, 118),
            off = Color3.fromRGB(198, 198, 208), line = Color3.fromRGB(214, 214, 222),
        },
        -- [ĐỢT 6] Thái Cực: đen trắng âm dương, đồng bộ với preset VFX cùng tên
        ["Thái Cực"] = {
            bg = Color3.fromRGB(14, 14, 16), side = Color3.fromRGB(9, 9, 11),
            item = Color3.fromRGB(26, 26, 30), item2 = Color3.fromRGB(40, 40, 46),
            accent = Color3.fromRGB(244, 244, 246), accent2 = Color3.fromRGB(150, 150, 160),
            text = Color3.fromRGB(245, 245, 245), sub = Color3.fromRGB(168, 168, 176),
            off = Color3.fromRGB(58, 58, 66), line = Color3.fromRGB(46, 46, 54),
        },
    }
    local THEME_NAMES = {
        "Hắc Bào", "Đêm Xanh", "Huyết Nguyệt", "Ngọc Lục Bảo", "Bạch Kim", "Thái Cực",
    }

    local C = {}
    for k, v in pairs(THEMES["Hắc Bào"]) do C[k] = v end

    -- sổ đăng ký instance theo vai trò màu, để đổi theme là đổi hết một lượt
    local themedProps = {}
    local themedFuncs = {}
    local function paint(inst, prop, role)
        if inst == nil then return inst end
        themedProps[#themedProps + 1] = { inst = inst, prop = prop, role = role }
        inst[prop] = C[role]
        return inst
    end
    local function onTheme(fn)
        themedFuncs[#themedFuncs + 1] = fn
        fn()
    end

    local THEME_FILE_DIR  = "HacBaoHub"
    local THEME_FILE_PATH = "HacBaoHub/theme.txt"
    local currentThemeName = "Hắc Bào"

    local function loadSavedTheme()
        local ok, raw = pcall(function()
            if readfile and isfile and isfile(THEME_FILE_PATH) then return readfile(THEME_FILE_PATH) end
            return nil
        end)
        if ok and type(raw) == "string" and THEMES[raw] then currentThemeName = raw end
    end
    local function saveTheme(name)
        pcall(function()
            if not (writefile and isfolder and makefolder) then return end
            if not isfolder(THEME_FILE_DIR) then makefolder(THEME_FILE_DIR) end
            writefile(THEME_FILE_PATH, tostring(name))
        end)
    end
    local function applyTheme(name)
        if not THEMES[name] then return false end
        currentThemeName = name
        local t = THEMES[name]
        for k, v in pairs(t) do C[k] = v end
        for i = #themedProps, 1, -1 do
            local e = themedProps[i]
            local ok = pcall(function()
                if e.inst and e.inst.Parent ~= nil and C[e.role] then e.inst[e.prop] = C[e.role] end
            end)
            if not ok then table.remove(themedProps, i) end
        end
        for _, fn in ipairs(themedFuncs) do pcall(fn) end
        saveTheme(name)
        return true
    end
    loadSavedTheme()
    do
        local t = THEMES[currentThemeName]
        for k, v in pairs(t) do C[k] = v end
    end

    ------------------------------------------------------------------ 2. HELPER
    -- [ĐỢT 8] SO SÁNH ENUM THEO TÊN: executor mobile có bản CẮT BỚT bảng Enum
    -- (thiếu ScaleType.Fill, Font.Gotham...). Nếu so sánh bằng `== Enum.A.B` thì
    -- trên executor thiếu, vế phải là nil -> cảm ứng/chạm màn hình chết lặng.
    -- tostring(enum thật) LUÔN ra "Enum.A.B" nên so chuỗi thì máy nào cũng đúng.
    local function ENAME(v)
        if v == nil then return "" end
        local ok, s2 = pcall(function() return tostring(v) end)
        if not ok then return "" end
        return s2
    end
    local function IS(v, path)
        return ENAME(v) == ("Enum." .. path)
    end

    local function new(class, props, parent)
        local o = Instance.new(class)
        -- pcall từng thuộc tính: executor thiếu enum / từ chối giá trị lạ thì BỎ
        -- qua thuộc tính đó (giữ mặc định) thay vì crash cả MakeWindow
        if props then
            for k, v in pairs(props) do
                local ok = pcall(function() o[k] = v end)
                if not ok then PROP_REJECTED = (PROP_REJECTED or 0) + 1 end
            end
        end
        if parent then o.Parent = parent end
        return o
    end
    local function round(o, r)
        return new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o)
    end
    local function pad(o, t, b, l, r)
        b = b or t; l = l or t; r = r or t
        return new("UIPadding", {
            PaddingTop = UDim.new(0, t), PaddingBottom = UDim.new(0, b),
            PaddingLeft = UDim.new(0, l), PaddingRight = UDim.new(0, r),
        }, o)
    end
    local function vlist(o, gap)
        return new("UIListLayout", {
            Padding = UDim.new(0, gap or 6), SortOrder = Enum.SortOrder.LayoutOrder,
            FillDirection = Enum.FillDirection.Vertical,
        }, o)
    end
    local function stroke(o, color, thick, trans)
        return new("UIStroke", {
            Color = color or C.line, Thickness = thick or 1,
            Transparency = trans or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }, o)
    end
    local function label(parent, text, size, color, font)
        return new("TextLabel", {
            BackgroundTransparency = 1, Text = tostring(text == nil and "" or text),
            TextSize = size or 13, TextColor3 = color or C.text,
            Font = font or Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = true,
            AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0),
        }, parent)
    end
    local function tween(inst, t, props)
        local ok = pcall(function()
            TweenService:Create(inst, TweenInfo.new(t or 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
        end)
        return ok
    end
    local function getHost()
        local ok, ui = pcall(function() return gethui and gethui() end)
        if ok and ui then return ui end
        local ok2 = pcall(function() return game:GetService("CoreGui"):GetChildren() end)
        if ok2 then return game:GetService("CoreGui") end
        return Players.LocalPlayer:WaitForChild("PlayerGui")
    end
    local function isMobile()
        local ok, t = pcall(function() return UIS.TouchEnabled end)
        return ok and t == true
    end

    -- ================================================================
    -- [VFX] vòng hoạt ảnh dùng chung cho mọi ô AddVFXPreview (30 fps).
    -- Tự dừng khi không còn ô nào sống; tự khởi động lại khi có ô mới.
    -- ================================================================
    local PREVIEW_LIST = {}
    local previewLoopOn = false
    local function previewLoopStart()
        if previewLoopOn then return end
        previewLoopOn = true
        task.spawn(function()
            local t = 0
            while #PREVIEW_LIST > 0 do
                for i = #PREVIEW_LIST, 1, -1 do
                    local entry = PREVIEW_LIST[i]
                    if not (entry.frame and entry.frame.Parent) then
                        table.remove(PREVIEW_LIST, i)
                    else
                        local okStep = pcall(entry.step, t)
                        if not okStep then table.remove(PREVIEW_LIST, i) end
                    end
                end
                t = (t + 1 / 30) % 628
                task.wait(1 / 30)
            end
            previewLoopOn = false
        end)
    end

    -- chuyển sắc 8 mốc, port từ bản "Hắc Bào • VFX Painter" bạn gửi
    local function seq8(primary, secondary, core)
        return ColorSequence.new({
            ColorSequenceKeypoint.new(0,    core),
            ColorSequenceKeypoint.new(0.10, core:Lerp(primary, 0.55)),
            ColorSequenceKeypoint.new(0.28, primary),
            ColorSequenceKeypoint.new(0.50, primary),
            ColorSequenceKeypoint.new(0.72, primary),
            ColorSequenceKeypoint.new(0.84, primary:Lerp(secondary, 0.75)),
            ColorSequenceKeypoint.new(0.93, secondary),
            ColorSequenceKeypoint.new(1,    secondary:Lerp(core, 0.70)),
        })
    end
    -- màu "gốc" của game khi chưa nhuộm (băng giá nhạt)
    local NATURAL = {
        primary   = Color3.fromRGB(91, 134, 171),
        secondary = Color3.fromRGB(155, 203, 233),
        core      = Color3.fromRGB(224, 246, 253),
    }
    -- kéo thả: trả về hàm kiểm tra "có bị kéo không" (để phân biệt click vs drag)
    local function draggable(handle, target)
        local dragging, startMouse, startPos, moved = false, nil, nil, false
        handle.InputBegan:Connect(function(i)
            if IS(i.UserInputType, "UserInputType.MouseButton1")
                or IS(i.UserInputType, "UserInputType.Touch") then
                dragging, moved = true, false
                startMouse, startPos = i.Position, target.Position
            end
        end)
        handle.InputChanged:Connect(function(i)
            if dragging and (IS(i.UserInputType, "UserInputType.MouseMovement")
                or IS(i.UserInputType, "UserInputType.Touch")) then
                local d = i.Position - startMouse
                if math.abs(d.X) > 3 or math.abs(d.Y) > 3 then moved = true end
                target.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + d.X,
                    startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end)
        UIS.InputEnded:Connect(function(i)
            if IS(i.UserInputType, "UserInputType.MouseButton1")
                or IS(i.UserInputType, "UserInputType.Touch") then dragging = false end
        end)
        return function() return moved end
    end
    local function fmtNum(v)
        if type(v) ~= "number" then return tostring(v) end
        if v ~= v then return "nan" end
        if v == math.huge then return "inf" end
        if v == -math.huge then return "-inf" end
        local a = math.abs(v)
        if a >= 1000000 then return string.format("%.2fM", v / 1000000) end
        if a >= 1000 then
            local s = string.format("%d", math.floor(v + 0.5))
            return (s:gsub("^(-?%d+)(%d%d%d)", "%1,%2"))
        end
        if a >= 100 then return string.format("%d", math.floor(v + 0.5)) end
        if a >= 10 then return string.format("%.1f", v) end
        return string.format("%.2f", v)
    end

    ------------------------------------------------------------------ 3. MAKEWINDOW
    function lib:MakeWindow(opts)
        opts = opts or {}

        local host = getHost()
        local old = host:FindFirstChild("HacBaoHub_UI")
        if old then pcall(function() old:Destroy() end) end
        local oldLegacy = host:FindFirstChild("LAMDIEUDEzz_UI")
        if oldLegacy then pcall(function() oldLegacy:Destroy() end) end

        local gui = new("ScreenGui", {
            Name = "HacBaoHub_UI", ResetOnSpawn = false, IgnoreGuiInset = true,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 9999,
        }, host)

        local cam = workspace.CurrentCamera
        local vp = (cam and cam.ViewportSize) or Vector2.new(900, 600)
        local mobile = isMobile()
        local W = math.clamp(math.floor(vp.X * (mobile and 0.94 or 0.52)), 320, mobile and 620 or 700)
        local H = math.clamp(math.floor(vp.Y * (mobile and 0.72 or 0.66)), 260, mobile and 520 or 470)

        local main = new("Frame", {
            Name = "Main", Size = UDim2.fromOffset(W, H),
            Position = UDim2.new(0.5, -W / 2, 0.5, -H / 2),
            BackgroundColor3 = C.bg, BorderSizePixel = 0, ClipsDescendants = true,
            Active = true,
        }, gui)
        round(main, 12)
        stroke(paint(main, "BackgroundColor3", "bg"), C.accent, 1, 0.55)
        onTheme(function()
            local s = main:FindFirstChildWhichIsA("UIStroke")
            if s then s.Color = C.accent end
        end)

        -- trạng thái ẩn/hiện dùng chung cho nút "x", phím tắt và nút nổi mobile
        local minimizerBtn = nil
        local function setVisible(v)
            main.Visible = v and true or false
            if minimizerBtn then
                tween(minimizerBtn, 0.14, {
                    ImageTransparency = main.Visible and 0.25 or 0,
                    BackgroundTransparency = main.Visible and 0.6 or 0,
                })
            end
        end

        -------------------------------------------------------------- 3.1 thanh tiêu đề
        local TOP_H = mobile and 46 or 44
        local top = new("Frame", {
            Name = "TopBar", Size = UDim2.new(1, 0, 0, TOP_H),
            BackgroundColor3 = C.side, BorderSizePixel = 0,
        }, main)
        paint(top, "BackgroundColor3", "side")
        local topGrad = new("UIGradient", { Rotation = 0 }, top)
        onTheme(function()
            topGrad.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, C.side),
                ColorSequenceKeypoint.new(0.55, C.bg),
                ColorSequenceKeypoint.new(1, C.side),
            })
        end)
        new("Frame", {
            Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1),
            BackgroundColor3 = C.line, BorderSizePixel = 0,
        }, top)

        -- logo / avatar
        local logo = new("ImageLabel", {
            Name = "Logo", Size = UDim2.fromOffset(TOP_H - 12, TOP_H - 12),
            Position = UDim2.fromOffset(9, 6), BackgroundColor3 = C.item,
            BorderSizePixel = 0, Image = tostring(opts.Logo or ""), ScaleType = Enum.ScaleType.Fit,
        }, top)
        round(logo, 8)
        paint(logo, "BackgroundColor3", "item")
        if tostring(opts.Logo or "") == "" then
            local fb = label(logo, "HB", 13, C.accent, Enum.Font.GothamBlack)
            fb.TextXAlignment = Enum.TextXAlignment.Center
            fb.Size = UDim2.new(1, 0, 1, 0)
            fb.AutomaticSize = Enum.AutomaticSize.None
            paint(fb, "TextColor3", "accent")
        end

        local titleWrap = new("Frame", {
            Size = UDim2.new(1, -(TOP_H + 118), 1, 0), Position = UDim2.fromOffset(TOP_H + 6, 0),
            BackgroundTransparency = 1,
        }, top)
        local tl = new("TextLabel", {
            Size = UDim2.new(1, 0, 0, 19), Position = UDim2.fromOffset(0, mobile and 5 or 4),
            BackgroundTransparency = 1, Text = tostring(opts.Title or "Hắc Bào Hub"),
            TextSize = mobile and 15 or 16, Font = Enum.Font.GothamBlack,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, titleWrap)
        paint(tl, "TextColor3", "text")
        local sl = new("TextLabel", {
            Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, mobile and 24 or 23),
            BackgroundTransparency = 1, Text = tostring(opts.SubTitle or "Owner: LAMDIEUDEzz"),
            TextSize = 11, Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, titleWrap)
        paint(sl, "TextColor3", "accent")

        -- nút trên thanh tiêu đề
        local function topButton(text, order, tip)
            local b = new("TextButton", {
                Size = UDim2.fromOffset(30, 26), Position = UDim2.new(1, -36 * (3 - order) - 4, 0, (TOP_H - 26) / 2),
                BackgroundColor3 = C.item, BorderSizePixel = 0, Text = text, TextSize = 14,
                Font = Enum.Font.GothamBold, AutoButtonColor = false, LayoutOrder = order,
            }, top)
            round(b, 7)
            paint(b, "BackgroundColor3", "item")
            onTheme(function() b.TextColor3 = C.text end)
            b.MouseEnter:Connect(function() tween(b, 0.12, { BackgroundColor3 = C.item2 }) end)
            b.MouseLeave:Connect(function() tween(b, 0.12, { BackgroundColor3 = C.item }) end)
            if tip then b:SetAttribute("Tip", tip) end
            return b
        end
        local btnClose = topButton("x", 2, "Ẩn")
        local btnTheme = topButton("~", 1, "Đổi theme")
        local btnSearch = topButton("?", 0, "Tìm kiếm")
        btnClose.MouseButton1Click:Connect(function() setVisible(false) end)

        draggable(top, main)

        -------------------------------------------------------------- 3.2 sidebar
        local SIDE_W = math.clamp(math.floor(W * 0.26), mobile and 96 or 132, mobile and 120 or 168)
        local side = new("Frame", {
            Name = "Sidebar", Position = UDim2.fromOffset(0, TOP_H),
            Size = UDim2.new(0, SIDE_W, 1, -TOP_H), BackgroundColor3 = C.side, BorderSizePixel = 0,
        }, main)
        paint(side, "BackgroundColor3", "side")
        new("Frame", {
            Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0),
            BackgroundColor3 = C.line, BorderSizePixel = 0,
        }, side)

        local search = new("TextBox", {
            Name = "SearchBox", Size = UDim2.new(1, -14, 0, 28), Position = UDim2.fromOffset(7, 7),
            BackgroundColor3 = C.item, BorderSizePixel = 0, PlaceholderText = "Tim chuc nang...",
            PlaceholderColor3 = C.sub, Text = "", TextSize = 12, Font = Enum.Font.Gotham,
            ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
        }, side)
        round(search, 7)
        pad(search, 0, 0, 9, 9)
        paint(search, "BackgroundColor3", "item")
        paint(search, "PlaceholderColor3", "sub")
        onTheme(function() search.TextColor3 = C.text end)
        stroke(search, C.line, 1)
        onTheme(function()
            local s = search:FindFirstChildWhichIsA("UIStroke")
            if s then s.Color = C.line end
        end)

        local tabScroll = new("ScrollingFrame", {
            Name = "TabList", Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 1, -66),
            BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarImageColor3 = C.accent,
        }, side)
        pad(tabScroll, 2, 6, 7, 7)
        vlist(tabScroll, 4)
        onTheme(function() tabScroll.ScrollBarImageColor3 = C.accent end)

        local footer = new("TextLabel", {
            Size = UDim2.new(1, -14, 0, 20), Position = UDim2.new(0, 7, 1, -24),
            BackgroundTransparency = 1, Text = "", TextSize = 10, Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, side)
        onTheme(function()
            footer.TextColor3 = C.sub
            footer.Text = "Theme: " .. currentThemeName
        end)

        -------------------------------------------------------------- 3.3 vùng nội dung
        local content = new("Frame", {
            Name = "Content", Position = UDim2.fromOffset(SIDE_W, TOP_H),
            Size = UDim2.new(1, -SIDE_W, 1, -TOP_H), BackgroundTransparency = 1,
            ClipsDescendants = true,
        }, main)

        -------------------------------------------------------------- 3.4 khung thông báo
        local notes = new("Frame", {
            Name = "Notifications", Size = UDim2.fromOffset(math.min(280, W - 20), H - 20),
            Position = UDim2.new(1, -math.min(288, W - 12), 1, -(H - 10)),
            BackgroundTransparency = 1, ClipsDescendants = false,
        }, gui)
        new("UIListLayout", {
            Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
            VerticalAlignment = Enum.VerticalAlignment.Bottom,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
        }, notes)

        -------------------------------------------------------------- 3.5 popup dropdown (cấp gui)
        local popupLayer = new("Frame", {
            Name = "PopupLayer", Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1, Visible = false, ZIndex = 60,
        }, gui)
        local popupBlocker = new("TextButton", {
            Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "",
            AutoButtonColor = false, ZIndex = 60, Visible = false,
        }, popupLayer)
        local openPopup = nil
        local function closePopup()
            if openPopup and openPopup.Parent then openPopup:Destroy() end
            openPopup = nil
            popupBlocker.Visible = false
            popupLayer.Visible = false
        end
        popupBlocker.MouseButton1Click:Connect(closePopup)
        popupBlocker.InputBegan:Connect(function(i)
            if IS(i.UserInputType, "UserInputType.Touch") then closePopup() end
        end)

        -------------------------------------------------------------- 3.6 Window
        local Window = {}
        Window.Library   = lib
        Window.Gui       = gui
        Window.Frame     = main
        Window.ThemeName = currentThemeName
        Window.Themes    = THEME_NAMES

        local tabs = {}
        local selected = nil
        local registry = {}   -- mọi ô chức năng, phục vụ tìm kiếm
        local orderCounter = 0

        local function makePage(order)
            local page = new("ScrollingFrame", {
                Name = "Page", Size = UDim2.new(1, 0, 1, 0),
                BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
                ScrollBarThickness = 4, CanvasSize = UDim2.new(),
                AutomaticCanvasSize = Enum.AutomaticSize.Y, LayoutOrder = order,
                ScrollBarImageColor3 = C.accent,
            }, content)
            pad(page, 9, 12, 9, 4)
            vlist(page, 8)
            onTheme(function() page.ScrollBarImageColor3 = C.accent end)
            return page
        end

        local function selectTab(t)
            if not t then return end
            closePopup()
            for _, x in ipairs(tabs) do
                local on_ = (x == t)
                x.page.Visible = on_
                if x.bar then x.bar.Visible = on_ end
                if x.btn then
                    tween(x.btn, 0.12, { BackgroundColor3 = on_ and C.item2 or C.item })
                    x.btn.BackgroundTransparency = on_ and 0 or 1
                end
                if x.nameLbl then
                    pcall(function() x.nameLbl.TextColor3 = on_ and C.text or C.sub end)
                    pcall(function() x.nameLbl.Font = on_ and Enum.Font.GothamBold or Enum.Font.GothamMedium end)
                end
                if x.badge then
                    pcall(function() x.badge.BackgroundColor3 = on_ and C.accent or C.item2 end)
                    pcall(function()
                        for _, d in ipairs(x.badge:GetChildren()) do
                            if d:IsA("TextLabel") then d.TextColor3 = on_ and C.bg or C.sub end
                        end
                    end)
                end
            end
            selected = t
            if t.page then t.page.CanvasPosition = Vector2.new(0, 0) end
        end
        Window.SelectTab = function(_, t) selectTab(t) end

        -------------------------------------------------------------- 3.7 THẺ (card)
        local function makeCard(page, title)
            local card = {}
            card.Collapsed = false

            card.frame = new("Frame", {
                Name = "Card", Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.item,
                BorderSizePixel = 0,
            }, page)
            round(card.frame, 9)
            paint(card.frame, "BackgroundColor3", "item")
            vlist(card.frame, 0)

            card.head = new("TextButton", {
                Name = "CardHead", Size = UDim2.new(1, 0, 0, 30),
                BackgroundTransparency = 1, Text = "", AutoButtonColor = false, LayoutOrder = 1,
            }, card.frame)
            local headLbl = new("TextLabel", {
                Size = UDim2.new(1, -30, 1, 0), Position = UDim2.fromOffset(10, 0),
                BackgroundTransparency = 1, Text = tostring(title or ""), TextSize = 12,
                Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, card.head)
            paint(headLbl, "TextColor3", "accent")
            local chev = new("TextLabel", {
                Size = UDim2.fromOffset(20, 30), Position = UDim2.new(1, -24, 0, 0),
                BackgroundTransparency = 1, Text = "-", TextSize = 16, Font = Enum.Font.GothamBold,
                TextXAlignment = Enum.TextXAlignment.Center,
            }, card.head)
            chev.Size = UDim2.fromOffset(20, 30)
            paint(chev, "TextColor3", "sub")
            card.chev = chev

            new("Frame", {
                Size = UDim2.new(1, -16, 0, 1), Position = UDim2.fromOffset(8, 30),
                BackgroundColor3 = C.line, BorderSizePixel = 0, LayoutOrder = 2,
            }, card.frame)

            card.body = new("Frame", {
                Name = "CardBody", Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 3,
            }, card.frame)
            vlist(card.body, 4)
            pad(card.body, 5, 8, 9, 9)

            card.head.MouseButton1Click:Connect(function()
                card.Collapsed = not card.Collapsed
                card.body.Visible = not card.Collapsed
                chev.Text = card.Collapsed and "+" or "-"
            end)
            card.head.MouseEnter:Connect(function()
                if not card.Collapsed then tween(card.head, 0.1, { BackgroundTransparency = 0.92 }) end
            end)
            card.head.MouseLeave:Connect(function() tween(card.head, 0.1, { BackgroundTransparency = 1 }) end)

            function card:Expand()
                if self.Collapsed then
                    self.Collapsed = false
                    self.body.Visible = true
                    chev.Text = "-"
                end
            end
            function card:SetTitle(s)
                headLbl.Text = tostring(s)
            end
            card.Set = card.SetTitle
            return card
        end

        -------------------------------------------------------------- 3.8 đăng ký ô (cho tìm kiếm)
        local function registerElement(tabObj, name, row, card, labelInst)
            local e = {
                name = tostring(name or ""),
                lower = string.lower(tostring(name or "")),
                label = labelInst,
                tab = tabObj,
                tabTitle = string.lower(tostring(tabObj and tabObj.Title or "")),
                row = row, card = card,
                page = tabObj and tabObj.page or nil,
            }
            registry[#registry + 1] = e
            return e
        end

        -------------------------------------------------------------- 3.9 hàng (row) rỗng
        local function makeRow(card)
            local row = new("Frame", {
                Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1, BorderSizePixel = 0,
            }, card.body)
            return row
        end
        -- vùng chữ bên trái (tên + mô tả)
        local function makeTextCol(row, rightPad)
            local col = new("Frame", {
                Size = UDim2.new(1, -(rightPad or 0), 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
                Position = UDim2.fromOffset(0, 0),
            }, row)
            vlist(col, 2)
            pad(col, 5, 6, 0, 0)
            return col
        end
        local function nameLbl(col, text)
            local l = new("TextLabel", {
                Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1, Text = tostring(text or ""), TextSize = 13,
                Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left,
                TextWrapped = true,
            }, col)
            paint(l, "TextColor3", "text")
            return l
        end
        local function descLbl(col, text)
            local l = new("TextLabel", {
                Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1, Text = tostring(text or ""), TextSize = 11,
                Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
                TextWrapped = true, Visible = (text ~= nil and text ~= ""),
            }, col)
            paint(l, "TextColor3", "sub")
            return l
        end

        -- handle chuẩn: mọi ô đều có đủ 6 method để code cũ gọi không bao giờ lỗi
        local function baseHandle(extra)
            local h = extra or {}
            h.Set            = h.Set            or function() end
            h.Get            = h.Get            or function() return nil end
            h.Refresh        = h.Refresh        or function() end
            h.SetTitle       = h.SetTitle       or function() end
            h.SetDescription = h.SetDescription or function() end
            h.SetOptions     = h.SetOptions     or function() end
            return h
        end

        -------------------------------------------------------------- 3.10 TAB
        function Window:MakeTab(topts)
            topts = topts or {}
            orderCounter = orderCounter + 1
            local order = tonumber(topts.Order) or (orderCounter * 10)
            local title = tostring(topts.Title or ("Tab " .. orderCounter))
            local monogram = tostring(topts.Icon or string.upper(string.sub(title, 1, 2)))

            local tab = {}
            tab.Title = title
            tab.Order = order
            tab.page  = makePage(order)

            tab.btn = new("TextButton", {
                Name = "TabButton", Size = UDim2.new(1, 0, 0, mobile and 34 or 32),
                BackgroundColor3 = C.item, BackgroundTransparency = 1, BorderSizePixel = 0,
                Text = "", AutoButtonColor = false, LayoutOrder = order,
            }, tabScroll)
            round(tab.btn, 8)

            tab.badge = new("Frame", {
                Size = UDim2.fromOffset(mobile and 24 or 22, mobile and 24 or 22),
                Position = UDim2.new(0, 4, 0.5, -(mobile and 12 or 11)),
                BackgroundColor3 = C.item2, BorderSizePixel = 0,
            }, tab.btn)
            round(tab.badge, 6)
            paint(tab.badge, "BackgroundColor3", "item2")
            local bl = new("TextLabel", {
                Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = monogram,
                TextSize = mobile and 10 or 9, Font = Enum.Font.GothamBlack,
                TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
            }, tab.badge)
            paint(bl, "TextColor3", "sub")

            tab.bar = new("Frame", {
                Size = UDim2.new(0, 3, 0, mobile and 20 or 18), Position = UDim2.new(0, -4, 0.5, -(mobile and 10 or 9)),
                BackgroundColor3 = C.accent, BorderSizePixel = 0, Visible = false,
            }, tab.btn)
            round(tab.bar, 2)
            paint(tab.bar, "BackgroundColor3", "accent")

            tab.nameLbl = new("TextLabel", {
                Size = UDim2.new(1, -(mobile and 36 or 34), 1, 0),
                Position = UDim2.fromOffset(mobile and 32 or 30, 0),
                BackgroundTransparency = 1, Text = title, TextSize = mobile and 13 or 12,
                Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, tab.btn)
            paint(tab.nameLbl, "TextColor3", "sub")

            tab.currentCard = nil
            tab.elementCount = 0

            local function ensureCard(autoTitle)
                if tab.currentCard == nil or not tab.currentCard.frame.Parent then
                    tab.currentCard = makeCard(tab.page, autoTitle or title)
                end
                return tab.currentCard
            end
            tab.EnsureCard = ensureCard

            tab.btn.MouseButton1Click:Connect(function() selectTab(tab) end)
            tab.btn.MouseEnter:Connect(function()
                if selected ~= tab then tween(tab.btn, 0.1, { BackgroundTransparency = 0.75 }) end
            end)
            tab.btn.MouseLeave:Connect(function()
                if selected ~= tab then tween(tab.btn, 0.12, { BackgroundTransparency = 1 }) end
            end)

            tabs[#tabs + 1] = tab

            -------------------------------------------------- AddSection
            function tab:AddSection(text)
                tab.currentCard = makeCard(tab.page, text)
                local card = tab.currentCard
                return baseHandle({
                    SetTitle = function(_, s) card:SetTitle(s) end,
                    Set = function(_, s) card:SetTitle(s) end,
                    Get = function() return card.head and card.head:FindFirstChildOfClass("TextLabel") and card.head:FindFirstChildOfClass("TextLabel").Text end,
                    _card = card,
                })
            end

            -------------------------------------------------- AddParagraph
            function tab:AddParagraph(ttl, text)
                local card = ensureCard(title)
                local row = makeRow(card)
                local col = makeTextCol(row, 4)
                local t1 = nameLbl(col, ttl)
                t1.Font = Enum.Font.GothamBold
                paint(t1, "TextColor3", "accent")
                local t2 = descLbl(col, text)
                t2.TextSize = 12
                paint(t2, "TextColor3", "text")
                registerElement(tab, ttl, row, card, t1)
                return baseHandle({
                    SetTitle = function(_, s) t1.Text = tostring(s) end,
                    SetDescription = function(_, s)
                        t2.Text = tostring(s)
                        t2.Visible = (tostring(s) ~= "")
                    end,
                    Set = function(_, s) t2.Text = tostring(s) t2.Visible = (tostring(s) ~= "") end,
                    Get = function() return t2.Text end,
                    Refresh = function() end,
                    _row = row,
                })
            end

            -------------------------------------------------- AddButton
            function tab:AddButton(bopts)
                bopts = bopts or {}
                local card = ensureCard(title)
                local row = makeRow(card)
                local col = makeTextCol(row, 4)
                if bopts.Description and bopts.Description ~= "" then descLbl(col, bopts.Description) end

                local b = new("TextButton", {
                    Size = UDim2.new(1, 0, 0, mobile and 32 or 30),
                    Position = UDim2.fromOffset(0, 0), BackgroundColor3 = C.item2,
                    BorderSizePixel = 0, Text = tostring(bopts.Name or "Button"),
                    TextSize = 12, Font = Enum.Font.GothamBold, AutoButtonColor = false,
                }, row)
                round(b, 7)
                paint(b, "BackgroundColor3", "item2")
                onTheme(function() b.TextColor3 = C.text end)
                stroke(b, C.line, 1)
                onTheme(function()
                    local s = b:FindFirstChildWhichIsA("UIStroke")
                    if s then s.Color = C.line end
                end)
                b.MouseEnter:Connect(function()
                    tween(b, 0.12, { BackgroundColor3 = C.accent })
                    pcall(function() b.TextColor3 = C.bg end)
                end)
                b.MouseLeave:Connect(function()
                    tween(b, 0.14, { BackgroundColor3 = C.item2 })
                    pcall(function() b.TextColor3 = C.text end)
                end)
                b.MouseButton1Click:Connect(function()
                    if type(bopts.Callback) == "function" then
                        local ok, err = pcall(bopts.Callback)
                        if not ok then warn("[HacBaoHub] Button loi: " .. tostring(err)) end
                    end
                end)
                registerElement(tab, bopts.Name, row, card, b)
                return baseHandle({
                    SetTitle = function(_, s) b.Text = tostring(s) end,
                    Set = function(_, s) b.Text = tostring(s) end,
                    Get = function() return b.Text end,
                    _row = row,
                })
            end

            -------------------------------------------------- AddToggle
            function tab:AddToggle(to)
                to = to or {}
                local card = ensureCard(title)
                local row = makeRow(card)
                local col = makeTextCol(row, 56)
                local t1 = nameLbl(col, to.Name)
                local t2 = descLbl(col, to.Description)

                local state = to.Default and true or false
                local sw = new("TextButton", {
                    Size = UDim2.fromOffset(40, 20), Position = UDim2.new(1, -44, 0, 5),
                    BackgroundColor3 = C.off, BorderSizePixel = 0, Text = "", AutoButtonColor = false,
                }, row)
                round(sw, 10)
                local knob = new("Frame", {
                    Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(2, 2),
                    BackgroundColor3 = Color3.fromRGB(235, 235, 240), BorderSizePixel = 0,
                }, sw)
                round(knob, 8)

                local function render(animate)
                    if animate == false then
                        sw.BackgroundColor3 = state and C.accent or C.off
                        knob.Position = state and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2)
                    else
                        tween(sw, 0.14, { BackgroundColor3 = state and C.accent or C.off })
                        tween(knob, 0.14, { Position = state and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2) })
                    end
                end
                local function apply(v, fire)
                    state = v and true or false
                    render(true)
                    if fire and type(to.Callback) == "function" then
                        local ok, err = pcall(to.Callback, state)
                        if not ok then warn("[HacBaoHub] Toggle loi: " .. tostring(err)) end
                    end
                end
                render(false)
                sw.MouseButton1Click:Connect(function() apply(not state, true) end)
                row.InputBegan:Connect(function(i)
                    if IS(i.UserInputType, "UserInputType.Touch") then
                        -- chạm vào cả dòng cũng bật/tắt được (thân thiện mobile)
                    end
                end)

                registerElement(tab, to.Name, row, card, t1)
                return baseHandle({
                    Set = function(_, v) apply(v, true) end,
                    Get = function() return state end,
                    Refresh = function() render(false) end,
                    SetTitle = function(_, s) t1.Text = tostring(s) end,
                    SetDescription = function(_, s)
                        t2.Text = tostring(s)
                        t2.Visible = (tostring(s) ~= "")
                    end,
                    _row = row, _switch = sw,
                })
            end

            -------------------------------------------------- AddSlider
            function tab:AddSlider(so)
                so = so or {}
                local card = ensureCard(title)
                local mn = tonumber(so.Min) or 0
                local mx = tonumber(so.Max) or 100
                if mx < mn then mn, mx = mx, mn end
                local suffix = tostring(so.Suffix or "")

                local row = new("Frame", {
                    Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, BorderSizePixel = 0,
                }, card.body)

                local t1 = new("TextLabel", {
                    Size = UDim2.new(1, -76, 0, 18), Position = UDim2.fromOffset(0, 0),
                    BackgroundTransparency = 1, Text = tostring(so.Name or "Slider"), TextSize = 13,
                    Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                }, row)
                paint(t1, "TextColor3", "text")
                local val = new("TextLabel", {
                    Size = UDim2.fromOffset(72, 18), Position = UDim2.new(1, -72, 0, 0),
                    BackgroundTransparency = 1, Text = "", TextSize = 12, Font = Enum.Font.GothamBold,
                    TextXAlignment = Enum.TextXAlignment.Right,
                }, row)
                paint(val, "TextColor3", "accent")
                if so.Description and so.Description ~= "" then
                    local d = new("TextLabel", {
                        Size = UDim2.new(1, 0, 0, 13), Position = UDim2.fromOffset(0, 17),
                        BackgroundTransparency = 1, Text = tostring(so.Description), TextSize = 10,
                        Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                    }, row)
                    paint(d, "TextColor3", "sub")
                end

                local track = new("TextButton", {
                    Size = UDim2.new(1, -4, 0, 14), Position = UDim2.new(0, 2, 0, 26),
                    BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
                }, row)
                local bar = new("Frame", {
                    Size = UDim2.new(1, 0, 0, 5), Position = UDim2.new(0, 0, 0.5, -2),
                    BackgroundColor3 = C.off, BorderSizePixel = 0,
                }, track)
                round(bar, 3)
                paint(bar, "BackgroundColor3", "off")
                local fill = new("Frame", {
                    Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = C.accent, BorderSizePixel = 0,
                }, bar)
                round(fill, 3)
                paint(fill, "BackgroundColor3", "accent")
                local knob = new("Frame", {
                    Size = UDim2.fromOffset(13, 13), Position = UDim2.new(0, 0, 0.5, -6),
                    BackgroundColor3 = C.text, BorderSizePixel = 0, ZIndex = 2,
                }, track)
                round(knob, 7)
                paint(knob, "BackgroundColor3", "text")

                local current = tonumber(so.Default) or mn
                current = math.clamp(current, mn, mx)
                local dragging = false

                local function render()
                    local f = (mx == mn) and 0 or ((current - mn) / (mx - mn))
                    f = math.clamp(f, 0, 1)
                    local w = track.AbsoluteSize.X
                    fill.Size = UDim2.new(f, 0, 1, 0)
                    knob.Position = UDim2.new(0, math.clamp(f * w - 6, 0, math.max(0, w - 13)), 0.5, -6)
                    local shown = (math.abs(current % 1) < 0.001) and string.format("%d", current) or string.format("%.1f", current)
                    val.Text = shown .. suffix
                end
                local function fromX(x)
                    local w = track.AbsoluteSize.X
                    if w <= 0 then return current end
                    local f = math.clamp((x - track.AbsolutePosition.X) / w, 0, 1)
                    local raw = mn + f * (mx - mn)
                    local step = tonumber(so.Step) or (so.Decimal and 0.1 or 1)
                    raw = math.floor(raw / step + 0.5) * step
                    if not so.AllowOutOfRange then raw = math.clamp(raw, mn, mx) end
                    raw = math.clamp(raw, mn, mx)
                    return raw
                end
                local function apply(v, fire)
                    if v == v then
                        -- Set(v) phải luôn kẹp về [Min, Max] trừ khi bật AllowOutOfRange,
                        -- nếu không thanh trượt sẽ vẽ lệch và callback nhận giá trị vô nghĩa.
                        if so.AllowOutOfRange then current = v
                        else current = math.clamp(v, mn, mx) end
                    end
                    render()
                    if fire and type(so.Callback) == "function" then
                        local ok, err = pcall(so.Callback, current)
                        if not ok then warn("[HacBaoHub] Slider loi: " .. tostring(err)) end
                    end
                end
                render()

                track.MouseButton1Down:Connect(function()
                    dragging = true
                    apply(fromX(UIS:GetMouseLocation().X), true)
                end)
                track.InputBegan:Connect(function(i)
                    if IS(i.UserInputType, "UserInputType.Touch") then
                        dragging = true
                        apply(fromX(i.Position.X), true)
                    end
                end)
                UIS.InputChanged:Connect(function(i)
                    if dragging and (IS(i.UserInputType, "UserInputType.MouseMovement")
                        or IS(i.UserInputType, "UserInputType.Touch")
                        or IS(i.UserInputType, "UserInputType.MouseButton1")) then
                        local x = (IS(i.UserInputType, "UserInputType.Touch")) and i.Position.X or UIS:GetMouseLocation().X
                        apply(fromX(x), true)
                    end
                end)
                UIS.InputEnded:Connect(function(i)
                    if IS(i.UserInputType, "UserInputType.MouseButton1")
                        or IS(i.UserInputType, "UserInputType.Touch") then dragging = false end
                end)
                track:GetPropertyChangedSignal("AbsolutePosition"):Connect(render)

                registerElement(tab, so.Name, row, card, t1)
                return baseHandle({
                    Set = function(_, v) apply(tonumber(v) or mn, true) end,
                    Get = function() return current end,
                    Refresh = render,
                    SetTitle = function(_, s) t1.Text = tostring(s) end,
                    SetDescription = function(_, s) val.Text = tostring(s) end,
                    _row = row,
                })
            end

            -------------------------------------------------- AddDropdown
            function tab:AddDropdown(do_)
                do_ = do_ or {}
                local card = ensureCard(title)
                local row = new("Frame", {
                    Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1, BorderSizePixel = 0,
                }, card.body)
                local col = makeTextCol(row, 4)
                local t1 = nameLbl(col, do_.Name)
                if do_.Description and do_.Description ~= "" then descLbl(col, do_.Description) end

                local options = {}
                for _, v in ipairs(do_.Options or {}) do options[#options + 1] = tostring(v) end
                local current = do_.Default ~= nil and tostring(do_.Default) or (options[1] or "")
                local selSet = {}
                if do_.Multi and type(do_.Default) == "table" then
                    for _, v in ipairs(do_.Default) do selSet[tostring(v)] = true end
                end

                local btn = new("TextButton", {
                    Size = UDim2.new(1, 0, 0, mobile and 30 or 28), Position = UDim2.fromOffset(0, 0),
                    BackgroundColor3 = C.item2, BorderSizePixel = 0, Text = "", AutoButtonColor = false,
                }, row)
                round(btn, 7)
                paint(btn, "BackgroundColor3", "item2")
                stroke(btn, C.line, 1)
                onTheme(function()
                    local s = btn:FindFirstChildWhichIsA("UIStroke")
                    if s then s.Color = C.line end
                end)
                local shown = new("TextLabel", {
                    Size = UDim2.new(1, -26, 1, 0), Position = UDim2.fromOffset(9, 0),
                    BackgroundTransparency = 1, Text = current, TextSize = 12, Font = Enum.Font.Gotham,
                    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                }, btn)
                paint(shown, "TextColor3", "text")
                local arrow = new("TextLabel", {
                    Size = UDim2.fromOffset(20, 16), Position = UDim2.new(1, -22, 0.5, -8),
                    BackgroundTransparency = 1, Text = "v", TextSize = 13, Font = Enum.Font.GothamBold,
                    TextXAlignment = Enum.TextXAlignment.Center,
                }, btn)
                paint(arrow, "TextColor3", "sub")

                local function multiText()
                    local out = {}
                    for _, o in ipairs(options) do if selSet[o] then out[#out + 1] = o end end
                    return table.concat(out, ", ")
                end
                local function fire(v)
                    if type(do_.Callback) ~= "function" then return end
                    local ok, err
                    if do_.Multi then ok, err = pcall(do_.Callback, selSet, v)
                    else ok, err = pcall(do_.Callback, v) end
                    if not ok then warn("[HacBaoHub] Dropdown loi: " .. tostring(err)) end
                end
                local function render()
                    shown.Text = do_.Multi and (multiText() == "" and "(chua chon)" or multiText()) or tostring(current)
                end
                render()

                local function openList()
                    if openPopup then closePopup() return end
                    popupLayer.Visible = true
                    popupBlocker.Visible = true
                    local ap, as = btn.AbsolutePosition, btn.AbsoluteSize
                    local boxW = math.max(as.X, 150)
                    local n = math.max(1, #options)
                    local itemH = 26
                    local boxH = math.min(n * itemH + 8, 180)
                    local gy = ap.Y + as.Y + 4
                    local gv = gui.AbsoluteSize.Y
                    if gy + boxH > gv then gy = math.max(4, ap.Y - boxH - 4) end

                    local box = new("Frame", {
                        Size = UDim2.fromOffset(boxW, boxH), Position = UDim2.fromOffset(ap.X, gy),
                        BackgroundColor3 = C.bg, BorderSizePixel = 0, ZIndex = 61,
                    }, popupLayer)
                    round(box, 8)
                    stroke(paint(box, "BackgroundColor3", "bg"), C.accent, 1, 0.4)
                    onTheme(function()
                        local s = box:FindFirstChildWhichIsA("UIStroke")
                        if s then s.Color = C.accent end
                    end)
                    local sc = new("ScrollingFrame", {
                        Size = UDim2.new(1, -6, 1, -6), Position = UDim2.fromOffset(3, 3),
                        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
                        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
                        ZIndex = 62, ScrollBarImageColor3 = C.accent,
                    }, box)
                    vlist(sc, 2)
                    openPopup = box

                    local conn
                    conn = game:GetService("RunService").RenderStepped:Connect(function()
                        if not box.Parent then if conn then conn:Disconnect() end return end
                        if not btn.Parent then closePopup() return end
                        local p2, s2 = btn.AbsolutePosition, btn.AbsoluteSize
                        local y2 = p2.Y + s2.Y + 4
                        if y2 + boxH > gui.AbsoluteSize.Y then y2 = math.max(4, p2.Y - boxH - 4) end
                        box.Position = UDim2.fromOffset(p2.X, y2)
                    end)

                    for i, o in ipairs(options) do
                        local ob = new("TextButton", {
                            Size = UDim2.new(1, 0, 0, itemH - 2), BackgroundColor3 = C.item,
                            BorderSizePixel = 0, Text = "", AutoButtonColor = false,
                            LayoutOrder = i, ZIndex = 62,
                        }, sc)
                        round(ob, 6)
                        paint(ob, "BackgroundColor3", "item")
                        local mark = new("TextLabel", {
                            Size = UDim2.fromOffset(18, itemH - 2), Position = UDim2.fromOffset(6, 0),
                            BackgroundTransparency = 1, Text = "", TextSize = 12,
                            Font = Enum.Font.GothamBold, ZIndex = 63,
                            TextXAlignment = Enum.TextXAlignment.Center,
                        }, ob)
                        paint(mark, "TextColor3", "accent")
                        local ol = new("TextLabel", {
                            Size = UDim2.new(1, -30, 1, 0), Position = UDim2.fromOffset(26, 0),
                            BackgroundTransparency = 1, Text = o, TextSize = 12, Font = Enum.Font.Gotham,
                            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                            ZIndex = 63,
                        }, ob)
                        paint(ol, "TextColor3", "text")
                        local function syncMark()
                            local on_ = do_.Multi and selSet[o] or (o == current)
                            mark.Text = on_ and "v" or ""
                            ol.Font = on_ and Enum.Font.GothamBold or Enum.Font.Gotham
                        end
                        syncMark()
                        ob.MouseButton1Click:Connect(function()
                            if do_.Multi then
                                selSet[o] = not selSet[o] or nil
                                syncMark()
                                render()
                                fire(o)
                            else
                                current = o
                                render()
                                closePopup()
                                fire(o)
                            end
                        end)
                        ob.MouseEnter:Connect(function() tween(ob, 0.1, { BackgroundColor3 = C.item2 }) end)
                        ob.MouseLeave:Connect(function() tween(ob, 0.12, { BackgroundColor3 = C.item }) end)
                    end
                end
                btn.MouseButton1Click:Connect(openList)

                registerElement(tab, do_.Name, row, card, t1)
                return baseHandle({
                    Set = function(_, v)
                        if do_.Multi and type(v) == "table" then
                            selSet = {}
                            for _, x in ipairs(v) do selSet[tostring(x)] = true end
                        else
                            current = tostring(v)
                        end
                        render()
                        fire(do_.Multi and selSet or current)
                    end,
                    Get = function() return do_.Multi and selSet or current end,
                    Refresh = function(newOptions)
                        if type(newOptions) == "table" then
                            options = {}
                            for _, v in ipairs(newOptions) do options[#options + 1] = tostring(v) end
                        end
                        render()
                    end,
                    SetTitle = function(_, s) t1.Text = tostring(s) end,
                    SetDescription = function(_, s) shown.Text = tostring(s) end,
                    SetOptions = function(_, newOptions)
                        options = {}
                        for _, v in ipairs(newOptions or {}) do options[#options + 1] = tostring(v) end
                        render()
                    end,
                    _row = row,
                })
            end

            -------------------------------------------------- AddTextBox
            function tab:AddTextBox(xo)
                xo = xo or {}
                local card = ensureCard(title)
                local row = new("Frame", {
                    Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1, BorderSizePixel = 0,
                }, card.body)
                local col = makeTextCol(row, 4)
                local t1 = nameLbl(col, xo.Name)
                if xo.Description and xo.Description ~= "" then descLbl(col, xo.Description) end

                local tb = new("TextBox", {
                    Size = UDim2.new(1, 0, 0, mobile and 30 or 28), Position = UDim2.fromOffset(0, 0),
                    BackgroundColor3 = C.item2, BorderSizePixel = 0, Text = tostring(xo.Default or ""),
                    PlaceholderText = tostring(xo.Placeholder or "Nhap vao day..."),
                    PlaceholderColor3 = C.sub, TextSize = 12, Font = Enum.Font.Gotham,
                    ClearTextOnFocus = xo.ClearTextOnFocus ~= false,
                    TextXAlignment = Enum.TextXAlignment.Left, ModalEnabled = true,
                }, row)
                round(tb, 7)
                pad(tb, 0, 0, 9, 9)
                paint(tb, "BackgroundColor3", "item2")
                paint(tb, "PlaceholderColor3", "sub")
                onTheme(function() tb.TextColor3 = C.text end)
                stroke(tb, C.line, 1)
                onTheme(function()
                    local s = tb:FindFirstChildWhichIsA("UIStroke")
                    if s then s.Color = C.line end
                end)
                tb.Focused:Connect(function()
                    tween(tb, 0.12, { BackgroundColor3 = C.item })
                    local s = tb:FindFirstChildWhichIsA("UIStroke")
                    if s then tween(s, 0.12, { Color = C.accent }) end
                end)
                tb.FocusLost:Connect(function(entered)
                    tween(tb, 0.14, { BackgroundColor3 = C.item2 })
                    local s = tb:FindFirstChildWhichIsA("UIStroke")
                    if s then tween(s, 0.14, { Color = C.line }) end
                    if entered ~= false and type(xo.Callback) == "function" then
                        local ok, err = pcall(xo.Callback, tb.Text)
                        if not ok then warn("[HacBaoHub] TextBox loi: " .. tostring(err)) end
                    end
                end)

                registerElement(tab, xo.Name, row, card, t1)
                return baseHandle({
                    Set = function(_, v) tb.Text = tostring(v) end,
                    Get = function() return tb.Text end,
                    Refresh = function() end,
                    SetTitle = function(_, s) t1.Text = tostring(s) end,
                    SetDescription = function(_, s) tb.PlaceholderText = tostring(s) end,
                    _row = row,
                })
            end

            -------------------------------------------------- AddVFXPreview
            -- Ô xem trước hiệu ứng "Pha Lê" + hàng swatch preset bấm được.
            -- Port từ khung PalettePreview của bản "Hắc Bào • VFX Painter":
            --   Glow -> Orbit (viền secondary) -> Crystal xoay 45° (viền core)
            --   -> Center -> 12 Spark bay quanh -> dải Spectrum dưới đáy,
            --   nhãn nhóm ở góc trái, nhãn "VFX/Gốc" ở góc phải.
            -- o.Presets  = { { Name=, Primary=Color3, Secondary=, Core= }, ... }
            -- o.OnPreset = function(tenPreset) end
            -- o.Name     = tên dùng cho ô tìm kiếm (mặc định "VFX Preview")
            function tab:AddVFXPreview(o)
                o = o or {}
                local card = ensureCard(title)
                local row  = makeRow(card)
                vlist(row, 6)

                -- ---------- khung xem trước ----------
                local H  = tonumber(o.Height) or 114
                local bg = new("Frame", {
                    Name = "PalettePreview", Size = UDim2.new(1, 0, 0, H),
                    BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
                    ClipsDescendants = true, LayoutOrder = 1,
                }, row)
                round(bg, 8)
                local wash = new("UIGradient", { Rotation = 15 }, bg)

                local function centered(name, x, y, w, h, r)
                    local f = new("Frame", {
                        Name = name, Size = UDim2.fromOffset(w, h),
                        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
                        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y),
                    }, bg)
                    round(f, r)
                    return f
                end

                local glow = centered("Glow", 0.5, 0.46, 86, 86, 44)
                glow.BackgroundTransparency = 0.87
                local orbit = centered("Orbit", 0.5, 0.46, 70, 70, 36)
                orbit.BackgroundTransparency = 1
                local outline = stroke(orbit, Color3.new(1, 1, 1), 1.5, 0.25)
                local gem = centered("Crystal", 0.5, 0.46, 40, 40, 10)
                gem.Rotation = 45
                local gemEdge = stroke(gem, Color3.new(1, 1, 1), 1.4, 0.14)
                local tint = new("UIGradient", {}, gem)
                local coreDot = centered("Center", 0.5, 0.46, 13, 13, 4)
                coreDot.Rotation = 45
                local sparks = {}
                for nSpark = 1, 12 do
                    local size = (nSpark % 3 == 0) and 5 or 3
                    local dot = centered("Spark_" .. nSpark, 0.5, 0.46, size, size, 1)
                    dot.Rotation = 45
                    sparks[#sparks + 1] = dot
                end
                local spectrum = new("Frame", {
                    Name = "Spectrum", Size = UDim2.new(1, -18, 0, 5),
                    Position = UDim2.new(0, 9, 1, -11),
                    BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
                }, bg)
                round(spectrum, 3)
                local strip = new("UIGradient", {}, spectrum)
                local groupLbl = label(bg, "", 10, Color3.fromRGB(239, 235, 252), Enum.Font.GothamBold)
                groupLbl.Position = UDim2.fromOffset(9, 6)
                groupLbl.Size = UDim2.fromOffset(70, 15)
                groupLbl.TextXAlignment = Enum.TextXAlignment.Left
                local infoLbl = label(bg, "", 10, Color3.fromRGB(239, 235, 252), Enum.Font.GothamBold)
                infoLbl.Position = UDim2.new(1, -63, 0, 6)
                infoLbl.Size = UDim2.fromOffset(54, 15)
                infoLbl.TextXAlignment = Enum.TextXAlignment.Right

                -- ---------- hàng swatch preset ----------
                local presets = o.Presets or {}
                local nChip = #presets
                local chipRow = new("Frame", {
                    Name = "QuickPalettes", Size = UDim2.new(1, 0, 0, mobile and 33 or 29),
                    BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = 2,
                }, row)
                local chipBorders = {}
                if nChip > 0 then
                    for i, pr in ipairs(presets) do
                        local chip = new("TextButton", {
                            Name = "Palette_" .. i,
                            Size = UDim2.new(1 / nChip, -4, 1, -4),
                            Position = UDim2.new((i - 1) / nChip, 2, 0, 2),
                            BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
                            Text = "", AutoButtonColor = false,
                        }, chipRow)
                        round(chip, 6)
                        new("UIGradient", {
                            Rotation = 26,
                            Color = ColorSequence.new({
                                ColorSequenceKeypoint.new(0,    pr.Primary),
                                ColorSequenceKeypoint.new(0.65, pr.Secondary),
                                ColorSequenceKeypoint.new(1,    pr.Core),
                            }),
                        }, chip)
                        local bd = stroke(chip, C.text, 1.5)
                        bd.Enabled = false
                        paint(bd, "Color", "text")
                        chipBorders[pr.Name] = bd
                        chip:SetAttribute("Tip", tostring(pr.Name))
                        chip.Activated:Connect(function()
                            if type(o.OnPreset) == "function" then o.OnPreset(pr.Name) end
                        end)
                    end
                end

                -- ---------- sơn màu ----------
                local switches = { light = true, outline = true, surface = true, motion = true }
                local curP, curS, curC = NATURAL.primary, NATURAL.secondary, NATURAL.core
                local function repaint()
                    local dark = Color3.fromRGB(12, 11, 23)
                    wash.Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0,   dark),
                        ColorSequenceKeypoint.new(0.5, dark:Lerp(curP, 0.26)),
                        ColorSequenceKeypoint.new(1,   dark),
                    })
                    glow.BackgroundColor3 = curP
                    glow.Visible = switches.light
                    outline.Color, outline.Enabled = curS, switches.outline
                    gemEdge.Color, gemEdge.Enabled = curC, switches.outline
                    if switches.surface then
                        tint.Color = seq8(curP, curS, curC)
                    else
                        tint.Color = seq8(NATURAL.primary, NATURAL.secondary, NATURAL.core)
                    end
                    strip.Color = seq8(curP, curS, curC)
                    coreDot.BackgroundColor3 = curC
                    for i, dot in ipairs(sparks) do
                        dot.BackgroundColor3 = (i % 2 == 0) and curS or curC
                    end
                end
                repaint()

                -- ---------- hoạt ảnh ----------
                local entry = {
                    frame = bg,
                    step = function(t)
                        if not switches.motion then return end
                        tint.Rotation = (t * 38 + 35) % 360
                        coreDot.Rotation = (t * 27 + 45) % 360
                        for i, dot in ipairs(sparks) do
                            local a = (i - 1) * math.pi / 6
                                + t * ((i % 2 == 0) and 0.55 or -0.32)
                            dot.Position = UDim2.new(
                                0.5, math.round(math.cos(a) * ((i % 2 == 0) and 35 or 51)),
                                0.46, math.round(math.sin(a) * ((i % 2 == 0) and 35 or 22)))
                            dot.BackgroundTransparency = 0.25 + 0.21 * math.cos(t * 2 + i)
                        end
                    end,
                }
                PREVIEW_LIST[#PREVIEW_LIST + 1] = entry
                previewLoopStart()

                -- KHÔNG truyền groupLbl làm nhãn: ô tìm kiếm đọc `label.Text` rồi
                -- ghi đè tên phần tử, mà nhãn này hiển thị tên nhóm (Chung/Fruit/...)
                -- nên sẽ làm mất tên "VFX Preview" trong kết quả tìm kiếm.
                registerElement(tab, o.Name or "VFX Preview", row, card, nil)

                return baseHandle({
                    -- isCustom = false nghĩa là đang ở màu gốc -> vẽ màu "natural"
                    SetPalette = function(_, p, sec, c, isCustom)
                        if isCustom then
                            if p then curP = p end
                            if sec then curS = sec end
                            if c then curC = c end
                        else
                            curP, curS, curC = NATURAL.primary, NATURAL.secondary, NATURAL.core
                        end
                        infoLbl.Text = isCustom and "VFX" or "Gốc"
                        repaint()
                    end,
                    SetGroup = function(_, g) groupLbl.Text = tostring(g) end,
                    SetSwitches = function(_, sw)
                        sw = sw or {}
                        if sw.light   ~= nil then switches.light   = sw.light   and true or false end
                        if sw.outline ~= nil then switches.outline = sw.outline and true or false end
                        if sw.surface ~= nil then switches.surface = sw.surface and true or false end
                        if sw.motion  ~= nil then switches.motion  = sw.motion  and true or false end
                        repaint()
                    end,
                    SetSelectedPreset = function(_, name)
                        for nm, bd in pairs(chipBorders) do bd.Enabled = (nm == name) end
                    end,
                    Set = function(_, name)
                        for nm, bd in pairs(chipBorders) do bd.Enabled = (nm == name) end
                    end,
                    Get = function() return groupLbl.Text end,
                    GetPresets = function() return presets end,
                    GetSwitches = function() return switches end,
                    Refresh = function() repaint() end,
                    _bg = bg, _chips = chipRow, _sparks = sparks,
                })
            end

            -------------------------------------------------- AddDiscordInvite (tương thích)
            function tab:AddDiscordInvite(io_)
                io_ = io_ or {}
                return tab:AddButton({
                    Name = io_.Name or ("Discord: " .. tostring(io_.Invite or io_.Code or "")),
                    Description = io_.Description,
                    Callback = io_.Callback or function()
                        pcall(function()
                            local s = game:GetService("StarterGui")
                            if s and setclipboard then setclipboard(tostring(io_.Invite or io_.Code or "")) end
                        end)
                    end,
                })
            end

            -------------------------------------------------- AddKeybind / AddColor (phòng hờ)
            function tab:AddKeybind(ko)
                ko = ko or {}
                local card = ensureCard(title)
                local row = makeRow(card)
                local col = makeTextCol(row, 90)
                nameLbl(col, ko.Name)
                local kb = new("TextButton", {
                    Size = UDim2.fromOffset(84, 26), Position = UDim2.new(1, -84, 0, 4),
                    BackgroundColor3 = C.item2, BorderSizePixel = 0,
                    Text = tostring(ko.Default or "None"), TextSize = 11, Font = Enum.Font.GothamBold,
                    AutoButtonColor = false,
                }, row)
                round(kb, 6)
                paint(kb, "BackgroundColor3", "item2")
                onTheme(function() kb.TextColor3 = C.text end)
                local listening = false
                local cur = ko.Default
                kb.MouseButton1Click:Connect(function()
                    listening = true
                    kb.Text = "..."
                end)
                UIS.InputBegan:Connect(function(i, gp)
                    if listening and not gp and IS(i.UserInputType, "UserInputType.Keyboard") then
                        listening = false
                        cur = i.KeyCode
                        kb.Text = tostring(i.KeyCode.Name)
                        if type(ko.Callback) == "function" then pcall(ko.Callback, i.KeyCode) end
                    elseif not gp and cur and i.KeyCode == cur and type(ko.OnPress) == "function" then
                        pcall(ko.OnPress)
                    end
                end)
                registerElement(tab, ko.Name, row, card, nil)
                return baseHandle({
                    Set = function(_, v) cur = v kb.Text = tostring(v and v.Name or "None") end,
                    Get = function() return cur end,
                    SetTitle = function(_, s) kb.Text = tostring(s) end,
                    _row = row,
                })
            end
            tab.AddColorPicker = tab.AddKeybind

            pcall(function()
                tab.page:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
                    if openPopup then closePopup() end
                end)
            end)

            if selected == nil then selectTab(tab) end
            return tab
        end

        -------------------------------------------------------------- 3.11 TRANG TỔNG QUAN (Live Status)
        local home = Window:MakeTab({ Title = "Tổng quan", Icon = "HB", Order = -100 })
        Window.Home = home
        home.isHome = true

        do
            local hero = makeCard(home.page, "Hắc Bào Hub")
            local heroRow = new("Frame", {
                Size = UDim2.new(1, 0, 0, mobile and 62 or 66), BackgroundTransparency = 1,
            }, hero.body)
            local heroImg = new("ImageLabel", {
                Size = UDim2.fromOffset(mobile and 50 or 54, mobile and 50 or 54),
                Position = UDim2.fromOffset(0, 4), BackgroundColor3 = C.item2, BorderSizePixel = 0,
                Image = tostring(opts.Logo or ""), ScaleType = Enum.ScaleType.Fill,
            }, heroRow)
            round(heroImg, 10)
            paint(heroImg, "BackgroundColor3", "item2")
            local heroCol = new("Frame", {
                Size = UDim2.new(1, -(mobile and 60 or 64), 1, 0),
                Position = UDim2.fromOffset(mobile and 58 or 62, 0), BackgroundTransparency = 1,
            }, heroRow)
            vlist(heroCol, 2)
            local h1 = label(heroCol, tostring(opts.Title or "Hắc Bào Hub"), mobile and 16 or 18, C.text, Enum.Font.GothamBlack)
            h1.AutomaticSize = Enum.AutomaticSize.None
            h1.Size = UDim2.new(1, 0, 0, 22)
            paint(h1, "TextColor3", "text")
            local h2 = label(heroCol, tostring(opts.SubTitle or "Owner: LAMDIEUDEzz"), 12, C.accent, Enum.Font.GothamBold)
            h2.AutomaticSize = Enum.AutomaticSize.None
            h2.Size = UDim2.new(1, 0, 0, 16)
            paint(h2, "TextColor3", "accent")
            local h3 = label(heroCol, "", 10, C.sub, Enum.Font.Gotham)
            h3.AutomaticSize = Enum.AutomaticSize.None
            h3.Size = UDim2.new(1, 0, 0, 14)
            h3.TextTruncate = Enum.TextTruncate.AtEnd
            paint(h3, "TextColor3", "sub")
            pcall(function()
                local gn = ""
                local ok, info = pcall(function()
                    return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
                end)
                if ok and info and info.Name then gn = info.Name end
                h3.Text = string.format("%s  |  PlaceId %s", gn ~= "" and gn or "Unknown Game", tostring(game.PlaceId))
            end)
        end

        -- lưới ô số liệu
        local statCard = makeCard(home.page, "Trạng thái trực tiếp")
        local statGridHost = new("Frame", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
        }, statCard.body)
        new("UIGridLayout", {
            CellSize = UDim2.new(0.5, -4, 0, mobile and 50 or 52), CellPadding = UDim2.new(0, 8, 0, 8),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, statGridHost)

        local panelCard = makeCard(home.page, "Chi tiết")
        local panelHost = new("Frame", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
        }, panelCard.body)
        vlist(panelHost, 6)

        local statList = {}
        local panelList = {}
        local statOrder = 0

        local function addStatTile(slabel, getter, wide)
            statOrder = statOrder + 1
            local tile = new("Frame", {
                Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = C.bg, BorderSizePixel = 0, LayoutOrder = statOrder,
            }, wide and panelHost or statGridHost)
            if not wide then
                tile.Size = UDim2.new(0.5, -4, 0, mobile and 50 or 52)
                tile.AutomaticSize = Enum.AutomaticSize.None
            end
            round(tile, 8)
            paint(tile, "BackgroundColor3", "bg")
            stroke(tile, C.line, 1)
            onTheme(function()
                local s = tile:FindFirstChildWhichIsA("UIStroke")
                if s then s.Color = C.line end
            end)
            pad(tile, 7, 7, 9, 9)
            local l1 = new("TextLabel", {
                Size = UDim2.new(1, 0, 0, 13), BackgroundTransparency = 1, Text = tostring(slabel),
                TextSize = 10, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, tile)
            paint(l1, "TextColor3", "sub")
            local l2 = new("TextLabel", {
                Size = UDim2.new(1, 0, 0, wide and 0 or (mobile and 20 or 22)),
                Position = UDim2.fromOffset(0, 15), BackgroundTransparency = 1, Text = "...",
                TextSize = wide and 11 or (mobile and 15 or 17),
                Font = wide and Enum.Font.Gotham or Enum.Font.GothamBlack,
                TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = wide,
                TextYAlignment = Enum.TextYAlignment.Top,
                AutomaticSize = wide and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
                TextTruncate = wide and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd,
            }, tile)
            paint(l2, "TextColor3", "text")
            local entry = { label = l1, value = l2, getter = getter, last = nil, wide = wide }
            if wide then panelList[#panelList + 1] = entry else statList[#statList + 1] = entry end
            return entry
        end

        function Window:RegisterStat(slabel, getter, o)
            o = o or {}
            return addStatTile(slabel, getter, false)
        end
        function Window:RegisterPanel(slabel, getter, o)
            o = o or {}
            return addStatTile(slabel, getter, true)
        end
        -- ô số liệu thô (không cần getter, tự cập nhật bằng Set)
        function Window:AddStaticStat(slabel, initial)
            local e = addStatTile(slabel, nil, false)
            e.value.Text = tostring(initial == nil and "-" or initial)
            e.set = function(v) e.value.Text = tostring(v) end
            return e
        end

        local startedAt = os.clock()
        local function refreshStats()
            for _, e in ipairs(statList) do
                if e.getter then
                    local ok, v = pcall(e.getter)
                    if ok then
                        local s
                        if type(v) == "number" then s = fmtNum(v) else s = tostring(v) end
                        if s ~= e.last then e.value.Text = s e.last = s end
                    elseif e.last ~= "n/a" then e.value.Text = "n/a" e.last = "n/a" end
                end
            end
            for _, e in ipairs(panelList) do
                if e.getter then
                    local ok, v = pcall(e.getter)
                    if ok then
                        local s = tostring(v)
                        if s ~= e.last then e.value.Text = s e.last = s end
                    end
                end
            end
            pcall(function()
                local up = math.floor(os.clock() - startedAt)
                Window._uptimeText = string.format("%02d:%02d:%02d", math.floor(up / 3600),
                    math.floor((up % 3600) / 60), up % 60)
            end)
        end
        Window.RefreshStats = refreshStats
        task.spawn(function()
            while gui.Parent ~= nil do
                refreshStats()
                task.wait(0.5)
            end
        end)

        -- số liệu mặc định (game nào cũng chạy được, mọi truy cập đều pcall)
        do
            local frames, lastT, fps = 0, os.clock(), 60
            game:GetService("RunService").RenderStepped:Connect(function()
                frames = frames + 1
                local now = os.clock()
                if now - lastT >= 0.5 then
                    fps = frames / (now - lastT)
                    frames, lastT = 0, now
                end
            end)
            Window:RegisterStat("FPS", function() return math.floor(fps + 0.5) end)
            Window:RegisterStat("Ping", function()
                local s = game:GetService("Stats").Network.ServerStatsItem["Data Ping"]
                return string.format("%d ms", math.floor(s:GetValue() + 0.5))
            end)
            Window:RegisterStat("Người chơi", function()
                return string.format("%d / %d", #Players:GetPlayers(), Players.MaxPlayers)
            end)
            Window:RegisterStat("Thời gian chạy", function()
                local up = math.floor(os.clock() - startedAt)
                return string.format("%02d:%02d:%02d", math.floor(up / 3600), math.floor((up % 3600) / 60), up % 60)
            end)
            Window:RegisterStat("Máy chủ", function()
                local id = tostring(game.JobId or "")
                return id ~= "" and string.sub(id, 1, 8) or "-"
            end)
            Window:RegisterStat("Giao diện", function() return currentThemeName end)
            Window:RegisterStat("Tổng số chức năng", function() return #registry end)
        end

        -------------------------------------------------------------- 3.12 TÌM KIẾM
        local searchOverlay = new("Frame", {
            Name = "SearchOverlay", Position = UDim2.fromOffset(SIDE_W, TOP_H),
            Size = UDim2.new(1, -SIDE_W, 1, -TOP_H), BackgroundColor3 = C.bg,
            BorderSizePixel = 0, Visible = false, ZIndex = 40,
        }, main)
        paint(searchOverlay, "BackgroundColor3", "bg")
        local soHead = new("TextLabel", {
            Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 6),
            BackgroundTransparency = 1, Text = "Ket qua tim kiem", TextSize = 12,
            Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41,
        }, searchOverlay)
        paint(soHead, "TextColor3", "accent")
        local soClose = new("TextButton", {
            Size = UDim2.fromOffset(26, 24), Position = UDim2.new(1, -32, 0, 6),
            BackgroundColor3 = C.item, BorderSizePixel = 0, Text = "x", TextSize = 13,
            Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 41,
        }, searchOverlay)
        round(soClose, 6)
        paint(soClose, "BackgroundColor3", "item")
        onTheme(function() soClose.TextColor3 = C.text end)
        local soList = new("ScrollingFrame", {
            Size = UDim2.new(1, -14, 1, -40), Position = UDim2.fromOffset(7, 34),
            BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 41,
            ScrollBarImageColor3 = C.accent,
        }, searchOverlay)
        vlist(soList, 4)
        onTheme(function() soList.ScrollBarImageColor3 = C.accent end)

        local function jumpTo(entry)
            if not entry or not entry.tab then return end
            selectTab(entry.tab)
            if entry.card and entry.card.Expand then entry.card:Expand() end
            local row = entry.row
            local page = entry.tab.page
            task.defer(function()
                pcall(function()
                    if row and page then
                        local y = row.AbsolutePosition.Y - page.AbsolutePosition.Y + page.CanvasPosition.Y
                        page.CanvasPosition = Vector2.new(0, math.max(0, y - 12))
                    end
                end)
                -- nháy sáng
                if row then
                    local flash = new("Frame", {
                        Size = UDim2.new(1, 6, 1, 4), Position = UDim2.fromOffset(-3, -2),
                        BackgroundColor3 = C.accent, BackgroundTransparency = 0.65,
                        BorderSizePixel = 0, ZIndex = 50,
                    }, row)
                    round(flash, 7)
                    tween(flash, 0.9, { BackgroundTransparency = 1 })
                    task.delay(1.1, function() pcall(function() flash:Destroy() end) end)
                end
            end)
        end

        local function runSearch(q)
            for _, c in ipairs(soList:GetChildren()) do
                if c:IsA("TextButton") or c:IsA("Frame") then c:Destroy() end
            end
            q = string.lower(tostring(q or ""))
            if q == "" then
                searchOverlay.Visible = false
                return
            end
            searchOverlay.Visible = true
            local hits = 0
            for _, e in ipairs(registry) do
                if hits >= 60 then break end
                -- đọc lại tên hiện tại (SetTitle có thể đã đổi tên ô sau khi tạo)
                if e.label then
                    local okL, live = pcall(function() return e.label.Text end)
                    if okL and type(live) == "string" and live ~= "" then
                        e.name = live
                        e.lower = string.lower(live)
                    end
                end
                if string.find(e.lower, q, 1, true) or string.find(e.tabTitle, q, 1, true) then
                    hits = hits + 1
                    local b = new("TextButton", {
                        Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = C.item, BorderSizePixel = 0,
                        Text = "", AutoButtonColor = false, LayoutOrder = hits, ZIndex = 42,
                    }, soList)
                    round(b, 7)
                    paint(b, "BackgroundColor3", "item")
                    local nl = new("TextLabel", {
                        Size = UDim2.new(1, -70, 0, 20), Position = UDim2.fromOffset(9, 4),
                        BackgroundTransparency = 1, Text = e.name, TextSize = 12,
                        Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 43,
                    }, b)
                    paint(nl, "TextColor3", "text")
                    local tl = new("TextLabel", {
                        Size = UDim2.new(1, -70, 0, 14), Position = UDim2.fromOffset(9, 23),
                        BackgroundTransparency = 1, Text = "Tab: " .. tostring(e.tab and e.tab.Title or ""),
                        TextSize = 10, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 43,
                    }, b)
                    paint(tl, "TextColor3", "sub")
                    local go = new("TextLabel", {
                        Size = UDim2.fromOffset(52, 18), Position = UDim2.new(1, -58, 0.5, -9),
                        BackgroundColor3 = C.accent, BackgroundTransparency = 0.85, BorderSizePixel = 0,
                        Text = "Toi >", TextSize = 10, Font = Enum.Font.GothamBold,
                        TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 43,
                    }, b)
                    round(go, 5)
                    paint(go, "TextColor3", "accent")
                    b.MouseButton1Click:Connect(function()
                        search.Text = ""
                        searchOverlay.Visible = false
                        jumpTo(e)
                    end)
                    b.MouseEnter:Connect(function() tween(b, 0.1, { BackgroundColor3 = C.item2 }) end)
                    b.MouseLeave:Connect(function() tween(b, 0.12, { BackgroundColor3 = C.item }) end)
                end
            end
            soHead.Text = string.format("Ket qua tim kiem  (%d)", hits)
        end
        Window.Search = function(_, q) runSearch(q) end

        search:GetPropertyChangedSignal("Text"):Connect(function() runSearch(search.Text) end)
        search.FocusLost:Connect(function(entered)
            if entered and search.Text ~= "" then runSearch(search.Text) end
        end)
        soClose.MouseButton1Click:Connect(function()
            search.Text = ""
            searchOverlay.Visible = false
        end)
        btnSearch.MouseButton1Click:Connect(function()
            if not main.Visible then setVisible(true) end
            searchOverlay.Visible = not searchOverlay.Visible
            if searchOverlay.Visible and not mobile then
                pcall(function() search:CaptureFocus() end)
            end
        end)

        -------------------------------------------------------------- 3.13 THEME nút
        function Window:SetTheme(name)
            local ok = applyTheme(name)
            if ok then
                Window.ThemeName = currentThemeName
                footer.Text = "Theme: " .. currentThemeName
            end
            return ok
        end
        function Window:GetTheme() return currentThemeName end
        function Window:CycleTheme()
            local idx = 1
            for i, n in ipairs(THEME_NAMES) do if n == currentThemeName then idx = i break end end
            local nxt = THEME_NAMES[(idx % #THEME_NAMES) + 1]
            Window:SetTheme(nxt)
            Window:Notify({ Title = "Đổi giao diện", Content = "Đang dùng: " .. nxt, Duration = 2 })
            return nxt
        end
        btnTheme.MouseButton1Click:Connect(function() Window:CycleTheme() end)

        -------------------------------------------------------------- 3.14 NOTIFY
        function Window:Notify(o)
            if type(o) == "string" then o = { Title = "Hắc Bào Hub", Content = o } end
            o = o or {}
            local dur = tonumber(o.Duration) or 4
            local f = new("Frame", {
                Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = C.bg, BorderSizePixel = 0, BackgroundTransparency = 0,
                LayoutOrder = os.clock() * 1000 % 100000,
            }, notes)
            round(f, 9)
            pad(f, 9, 9, 10, 10)
            vlist(f, 3)
            paint(f, "BackgroundColor3", "bg")
            stroke(f, C.accent, 1, 0.45)
            onTheme(function()
                local s = f:FindFirstChildWhichIsA("UIStroke")
                if s then s.Color = C.accent end
            end)

            if o.Image and tostring(o.Image) ~= "" then
                local im = new("ImageLabel", {
                    Size = UDim2.fromOffset(34, 34), BackgroundColor3 = C.item, BorderSizePixel = 0,
                    Image = tostring(o.Image), ScaleType = Enum.ScaleType.Fill,
                }, f)
                round(im, 7)
                paint(im, "BackgroundColor3", "item")
            end
            if o.Title and tostring(o.Title) ~= "" then
                local a = label(f, o.Title, 13, C.accent, Enum.Font.GothamBold)
                paint(a, "TextColor3", "accent")
            end
            if o.Content and tostring(o.Content) ~= "" then
                local b = label(f, o.Content, 12, C.text)
                paint(b, "TextColor3", "text")
            end

            f.Position = UDim2.new(0, 40, 0, 0)
            tween(f, 0.22, { Position = UDim2.new(0, 0, 0, 0) })
            task.delay(dur, function()
                tween(f, 0.25, { Position = UDim2.new(0, 40, 0, 0), BackgroundTransparency = 1 })
                task.delay(0.3, function() pcall(function() f:Destroy() end) end)
            end)
            -- giới hạn số thông báo cùng lúc
            local n = 0
            for _, c in ipairs(notes:GetChildren()) do
                if c:IsA("Frame") then n = n + 1 end
            end
            if n > 5 then
                local first = nil
                for _, c in ipairs(notes:GetChildren()) do
                    if c:IsA("Frame") and (first == nil or c.LayoutOrder < first.LayoutOrder) then first = c end
                end
                if first and first ~= f then pcall(function() first:Destroy() end) end
            end
        end

        -------------------------------------------------------------- 3.15 MINIMIZER
        Window.SetVisible = function(_, v) setVisible(v) end
        Window.Toggle = function(_) setVisible(not main.Visible) end
        Window.IsVisible = function(_) return main.Visible end

        function Window:NewMinimizer(mo)
            mo = mo or {}
            local Minimizer = {}

            if mo.KeyCode then
                UIS.InputBegan:Connect(function(i, gp)
                    if not gp and i.KeyCode == mo.KeyCode then setVisible(not main.Visible) end
                end)
            end

            function Minimizer:CreateMobileMinimizer(co)
                co = co or {}
                local size = mobile and 58 or 52
                local b = new("ImageButton", {
                    Name = "MinimizerButton", Size = UDim2.fromOffset(size, size),
                    Position = UDim2.new(0, 10, 0.5, -size / 2), BackgroundColor3 = co.BackgroundColor3 or C.bg,
                    BorderSizePixel = 0, Image = tostring(co.Image or ""), ScaleType = Enum.ScaleType.Fill,
                    AutoButtonColor = false, Active = true,
                }, gui)
                round(b, math.floor(size / 2))
                stroke(b, C.accent, 2, 0.2)
                onTheme(function()
                    local s = b:FindFirstChildWhichIsA("UIStroke")
                    if s then s.Color = C.accent end
                end)
                minimizerBtn = b

                local wasMoved = draggable(b, b)
                b.MouseButton1Click:Connect(function()
                    if not wasMoved() then setVisible(not main.Visible) end
                end)
                b.InputBegan:Connect(function(i)
                    if IS(i.UserInputType, "UserInputType.Touch") then
                        local t0 = os.clock()
                        local conn
                        conn = i.Changed:Connect(function()
                            if IS(i.UserInputState, "UserInputState.End") then
                                if conn then conn:Disconnect() end
                                if os.clock() - t0 < 0.35 and not wasMoved() then setVisible(not main.Visible) end
                            end
                        end)
                    end
                end)
                return b
            end

            function Minimizer:SetKey(kc)
                UIS.InputBegan:Connect(function(i, gp)
                    if not gp and i.KeyCode == kc then setVisible(not main.Visible) end
                end)
            end
            Minimizer.Hide = function() setVisible(false) end
            Minimizer.Show = function() setVisible(true) end
            return Minimizer
        end

        -------------------------------------------------------------- 3.16 phím tắt chung
        UIS.InputBegan:Connect(function(i, gp)
            if gp then return end
            if IS(i.KeyCode, "KeyCode.Escape") and searchOverlay.Visible then
                search.Text = ""
                searchOverlay.Visible = false
            end
        end)
        -- tự canh lại kích thước khi đổi kích cỡ cửa sổ (mobile xoay màn hình)
        pcall(function()
            if cam then
                cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
                    local v2 = cam.ViewportSize
                    local m2 = isMobile()
                    local W2 = math.clamp(math.floor(v2.X * (m2 and 0.94 or 0.52)), 320, m2 and 620 or 700)
                    local H2 = math.clamp(math.floor(v2.Y * (m2 and 0.72 or 0.66)), 260, m2 and 520 or 470)
                    main.Size = UDim2.fromOffset(W2, H2)
                    main.Position = UDim2.new(0.5, -W2 / 2, 0.5, -H2 / 2)
                    notes.Size = UDim2.fromOffset(math.min(280, W2 - 20), H2 - 20)
                    notes.Position = UDim2.new(1, -math.min(288, W2 - 12), 1, -(H2 - 10))
                end)
            end
        end)

        Window.TabCount = function() return #tabs end
        Window.ElementCount = function() return #registry end
        Window.Tabs = tabs

        -- phơi ra getgenv() để bạn chỉnh từ console:
        --   getgenv().HacBaoHubWindow:SetTheme("Huyết Nguyệt")
        --   getgenv().HacBaoHubWindow:Notify({Title="x", Content="y"})
        --   getgenv().HacBaoHubWindow:Search("chest")
        pcall(function()
            local g = getgenv and getgenv()
            if g then
                g.HacBaoHubWindow  = Window
                g.HacBaoHubLibrary = lib
            end
        end)

        return Window
    end

    ------------------------------------------------------------------ 4. API phụ
    function lib:GetThemeNames() return THEME_NAMES end
    function lib:SetTheme(name)
        local ok = applyTheme(name)
        return ok
    end
    function lib:GetTheme() return currentThemeName end
    function lib:Notify(msg)
        -- tương thích nếu chỗ nào gọi Library:Notify("...")
        warn("[HacBaoHub] " .. tostring(msg))
    end

    return lib
end)()

local _plrName     = game:GetService("Players").LocalPlayer.Name
local CONFIG_PATH  = "LAMDIEUDEzzConfig/" .. _plrName .. "_Bloxfruits.json"
local _SavedConfig = {}

local function LoadConfig()
    if not (readfile and writefile and isfolder and makefolder) then return end
    if not isfolder("LAMDIEUDEzzConfig") then makefolder("LAMDIEUDEzzConfig") end
    local ok, raw = pcall(readfile, CONFIG_PATH)
    if ok and raw and raw ~= "" then
        local ok2, parsed = pcall(function() return HttpService:JSONDecode(raw) end)
        if ok2 and type(parsed) == "table" then _SavedConfig = parsed end
    end
end

local function SaveConfig()
    if not (writefile and isfolder and makefolder) then return end
    if not isfolder("LAMDIEUDEzzConfig") then makefolder("LAMDIEUDEzzConfig") end
    pcall(writefile, CONFIG_PATH, HttpService:JSONEncode(_SavedConfig))
end

local function SetConfig(key, value)
    _SavedConfig[key] = value
    SaveConfig()
end

local function GetConfig(key, default)
    local v = _SavedConfig[key]
    if v == nil then return default end
    return v
end

LoadConfig()

local TranslateDict = {}

local ENGLISH_LABEL = "English"

local LANGUAGE_URLS = {
    ["Vietnamese"] = "https://raw.githubusercontent.com/Dev-BaconHub/hack/refs/heads/main/Translator/Vietnamses.json",
}

local function GetLanguageList()
    local list = { ENGLISH_LABEL }
    local others = {}
    for lang, _ in pairs(LANGUAGE_URLS) do
        table.insert(others, lang)
    end
    table.sort(others)
    for _, lang in ipairs(others) do
        table.insert(list, lang)
    end
    return list
end

local function LoadTranslateDict(languageName)
    if languageName == ENGLISH_LABEL then
        TranslateDict = {}
        return true
    end
    local url = LANGUAGE_URLS[languageName]
    if not url then
        TranslateDict = {}
        return false
    end
    local ok, raw = pcall(function()
        return game:HttpGet(url)
    end)
    if ok and raw and raw ~= "" then
        local ok2, decoded = pcall(function()
            return HttpService:JSONDecode(raw)
        end)
        if ok2 and type(decoded) == "table" then
            TranslateDict = decoded
            return true
        end
    end
    return false
end

getgenv().SelectedLanguage = GetConfig("SelectedLanguage", ENGLISH_LABEL)
LoadTranslateDict(getgenv().SelectedLanguage)

local function T(text)
    if type(text) ~= "string" then return text end
    return TranslateDict[text] or text
end

local TRANSLATE_KEYS = { "Title", "SubTitle", "Name", "Content", "Text" }

local function TranslateOpts(opts)
    if type(opts) ~= "table" then return opts end
    for _, key in ipairs(TRANSLATE_KEYS) do
        if type(opts[key]) == "string" then
            opts[key] = T(opts[key])
        end
    end
    return opts
end

local TAB_TABLE_METHODS = { "AddButton", "AddToggle", "AddSlider", "AddTextBox", "AddDiscordInvite" }

local function HookTab(tab)
    if type(tab) ~= "table" then return tab end
    for _, methodName in ipairs(TAB_TABLE_METHODS) do
        local original = tab[methodName]
        if type(original) == "function" then
            tab[methodName] = function(self, opts, ...)
                return original(self, TranslateOpts(opts), ...)
            end
        end
    end

    local originalAddDropdown = tab.AddDropdown
    if type(originalAddDropdown) == "function" then
        tab.AddDropdown = function(self, opts, ...)
            if type(opts) == "table" then
                if type(opts.Name) == "string" then
                    opts.Name = T(opts.Name)
                end
                if type(opts.Options) == "table" then
                    local reverseMap = {}
                    local translatedOptions = {}
                    for idx, optValue in ipairs(opts.Options) do
                        local translated = T(optValue)
                        translatedOptions[idx] = translated
                        reverseMap[translated] = optValue
                    end
                    opts.Options = translatedOptions
                    if type(opts.Default) == "string" then
                        opts.Default = T(opts.Default)
                    end
                    local originalCallback = opts.Callback
                    if type(originalCallback) == "function" then
                        opts.Callback = function(value, ...)
                            return originalCallback(reverseMap[value] or value, ...)
                        end
                    end
                end
            end
            return originalAddDropdown(self, opts, ...)
        end
    end
    local originalAddSection = tab.AddSection
    if type(originalAddSection) == "function" then
        tab.AddSection = function(self, title, ...)
            return originalAddSection(self, T(title), ...)
        end
    end
    local originalAddParagraph = tab.AddParagraph
    if type(originalAddParagraph) == "function" then
        tab.AddParagraph = function(self, title, content, ...)
            return originalAddParagraph(self, T(title), T(content), ...)
        end
    end
    return tab
end

local originalMakeWindow = Library.MakeWindow
Library.MakeWindow = function(self, opts, ...)
    return originalMakeWindow(self, TranslateOpts(opts), ...)
end

local Window = Library:MakeWindow({
    Title = "Hắc Bào Hub",
    SubTitle = "Owner: LAMDIEUDEzz",
    ScriptFolder = "LAMDIEUDEzz",
    Logo = LDZResolveAvatar(),
})

local originalMakeTab = Window.MakeTab
Window.MakeTab = function(self, opts, ...)
    return HookTab(originalMakeTab(self, TranslateOpts(opts), ...))
end

local Minimizer = Window:NewMinimizer({
    KeyCode = Enum.KeyCode.LeftControl
})

local MobileButton = Minimizer:CreateMobileMinimizer({
    Image = LDZResolveAvatar(),
    BackgroundColor3 = Color3.fromRGB(0, 0, 0)
})

--[[======================================================================================
    HẮC BÀO HUB — SẮP XẾP LẠI TAB
    Giữ nguyên tên khoá (Shop, Farm, ...) để 290 ô chức năng bên dưới không phải sửa.
    Chỉ đổi: thứ tự hiển thị (Order) + huy hiệu chữ (Icon) + tiêu đề.
    Trang "Tổng quan" do thư viện tự tạo, luôn đứng đầu.
======================================================================================]]
local Tabs = {
    -- nhóm 1: cày cuốc
    Farm      = Window:MakeTab({ Title = "Farm",          Icon = "FM",  Order = 10 }),
    Stack     = Window:MakeTab({ Title = "Stack Farm",    Icon = "SF",  Order = 20 }),
    FruitRaid = Window:MakeTab({ Title = "Fruit and Raid", Icon = "FR", Order = 30 }),
    SeaEvent  = Window:MakeTab({ Title = "Sea Event",     Icon = "SE",  Order = 40 }),
    -- nhóm 2: đồ đạc
    Get       = Window:MakeTab({ Title = "Item",          Icon = "IT",  Order = 50 }),
    Shop      = Window:MakeTab({ Title = "Shop",          Icon = "SH",  Order = 60 }),
    -- nhóm 3: di chuyển & người chơi
    Teleport  = Window:MakeTab({ Title = "Teleport",      Icon = "TP",  Order = 70 }),
    Player    = Window:MakeTab({ Title = "Player",        Icon = "PL",  Order = 80 }),
    Local     = Window:MakeTab({ Title = "Local Player",  Icon = "LP",  Order = 90 }),
    VFX       = Window:MakeTab({ Title = "VFX Skin",      Icon = "VX",  Order = 100 }),
    -- nhóm 4: theo dõi & cấu hình
    Status    = Window:MakeTab({ Title = "Status",        Icon = "ST",  Order = 110 }),
    Setting   = Window:MakeTab({ Title = "Setting",       Icon = "CF",  Order = 120 }),
}

--[[======================================================================================
    HẮC BÀO HUB — SỐ LIỆU BLOX FRUITS CHO TRANG "TỔNG QUAN"
    Mọi truy cập đều pcall/bảo vệ nil nên không bao giờ làm lỗi script.
======================================================================================]]
do
    local HBPlayers = game:GetService("Players")

    local function HBData(name)
        local lp = HBPlayers.LocalPlayer
        local d = lp and lp:FindFirstChild("Data")
        local v = d and d:FindFirstChild(name)
        if v == nil then return nil end
        local ok, val = pcall(function() return v.Value end)
        if not ok then return nil end
        return val
    end

    local function HBHumanoid()
        local lp = HBPlayers.LocalPlayer
        local c = lp and lp.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        return h
    end

    Window:RegisterStat("Cấp độ", function()
        return tonumber(HBData("Level")) or 0
    end)
    Window:RegisterStat("Beli", function()
        return tonumber(HBData("Beli")) or 0
    end)
    Window:RegisterStat("Fragments", function()
        return tonumber(HBData("Fragments")) or 0
    end)
    Window:RegisterStat("Điểm kỹ năng", function()
        return tonumber(HBData("Points")) or 0
    end)
    Window:RegisterStat("Máu", function()
        local h = HBHumanoid()
        if not h then return "-" end
        return string.format("%d / %d", math.floor(h.Health + 0.5), math.floor(h.MaxHealth + 0.5))
    end)
    Window:RegisterStat("Năng lượng", function()
        return tonumber(HBData("Energy")) or 0
    end)
    Window:RegisterStat("Trái ác quỷ", function()
        local v = HBData("DevilFruit")
        if v == nil or v == "" or v == "None" then return "Không có" end
        return tostring(v)
    end)
    Window:RegisterStat("Observation", function()
        local lp = HBPlayers.LocalPlayer
        local v = lp and lp:FindFirstChild("VisionRadius")
        if v == nil then return 0 end
        local ok, n = pcall(function() return math.floor(v.Value) end)
        return ok and n or 0
    end)
    Window:RegisterStat("Biển hiện tại", function()
        if _G.World1 then return "Biển 1 (First Sea)" end
        if _G.World2 then return "Biển 2 (Second Sea)" end
        if _G.World3 then return "Biển 3 (Third Sea)" end
        return "Không xác định"
    end)
    Window:RegisterStat("Chế độ farm", function()
        local m = getgenv().FarmMode
        return (m == nil or m == "") and "Chưa chọn" or tostring(m)
    end)

    -- ĐỢT 5: trạng thái săn sea event (redz hub) và raid (RealKidHub)
    Window:RegisterStat("Sea Event", function()
        if getgenv().AutoSeaEventAll ~= true then return "Tắt" end
        local api = getgenv().LDZSea
        if not api then return "Đang khởi động..." end
        if not api.Current then return "Đang quét..." end
        return string.format("%s (%.0f stud)", tostring(api.Current), tonumber(api.Distance) or 0)
    end)

    Window:RegisterStat("Raid", function()
        if getgenv().AutoFarmRaid ~= true then return "Tắt" end
        local s = _G.LDZRaidStatus
        if not s or s.island == 0 then return "Chờ vào raid" end
        return string.format("Đảo %s · %s", tostring(s.island), tostring(s.mode))
    end)

    Window:RegisterStat("VFX", function()
        if getgenv().VFXEnabled ~= true then return "Tắt" end
        return tostring(getgenv().LDZVFXStatus or "Đang nhuộm...")
    end)

    Window:RegisterPanel("Nhiệm vụ đang nhận", function()
        local lp = HBPlayers.LocalPlayer
        local g = lp and lp:FindFirstChild("PlayerGui")
        local m = g and g:FindFirstChild("Main")
        local q = m and m:FindFirstChild("Quest")
        if q == nil then return "Không đọc được nhiệm vụ" end
        local ok, vis = pcall(function() return q.Visible end)
        if not ok or not vis then return "Không có nhiệm vụ" end
        local c = q:FindFirstChild("Container")
        local t = c and c:FindFirstChild("QuestTitle")
        local tt = t and t:FindFirstChild("Title")
        if tt == nil then return "Đang có nhiệm vụ" end
        local ok2, txt = pcall(function() return tt.Text end)
        if not ok2 or txt == "" then return "Đang có nhiệm vụ" end
        return tostring(txt)
    end)

    -- danh sách chức năng quan trọng để hiện trên trang Tổng quan
    local HB_WATCH = {
        { "AutoFarm",             "Tự động farm cấp" },
        { "AcceptQuest",          "Tự nhận nhiệm vụ" },
        { "AutoFarmChest",        "Tự farm rương" },
        { "AutoFarmChestHop",     "Hop server khi farm rương" },
        { "AutoFarmMasteryFruit", "Farm mastery trái" },
        { "AutoFarmMasteryGun",   "Farm mastery súng" },
        { "AutoFarmMasteryAllSword", "Farm mastery kiếm" },
        { "AutoFarmRaid",         "Tự động raid" },
        { "AutoSeaEventAll",      "Tự săn mọi sea event" },
        { "UseDragonStormForSea", "M1 DragonStorm (biển)" },
        { "AutoDungeon",          "Tự động dungeon" },
        { "AutoKillBoss",         "Tự đánh boss" },
        { "AutoKillAllBoss",      "Tự đánh toàn bộ boss" },
        { "AutoEliteHunter",      "Tự săn Elite" },
        { "AutoDarkbeard",        "Tự đánh Darkbeard" },
        { "AutoDoughKing",        "Tự đánh Dough King" },
        { "AutoLaw",              "Tự đánh Law" },
        { "AutoFishing",          "Tự câu cá" },
        { "AutoGetFruit",         "Tự lấy trái" },
        { "AutoGetMelee",         "Tự lấy võ" },
        { "AutoGetCDK",           "Tự lấy CDK" },
        { "AutoBuyLegendarySword","Tự mua kiếm huyền thoại" },
        { "AutoBuyHakiColor",     "Tự mua màu Haki" },
        { "AutoAwaken",           "Tự thức tỉnh" },
        { "AutoHakiBuso",         "Tự bật Buso Haki" },
        { "AutoThirdSea",         "Tự sang biển 3" },
        { "AutoBartilo",          "Tự làm quest Bartilo" },
        { "FastAttackOn",         "Đánh nhanh" },
        { "BringMobOn",           "Kéo quái" },
        { "AntiAFK",              "Chống AFK" },
        { "AutoLoad",             "Tự tải lại sau khi hop" },
        { "VFXEnabled",           "VFX Painter (đổi màu hiệu ứng)" },
    }
    Window:RegisterPanel("Chức năng đang bật", function()
        local e = getgenv()
        local out = {}
        for _, item in ipairs(HB_WATCH) do
            local v = e[item[1]]
            if v == true then
                out[#out + 1] = item[2]
            end
        end
        if #out == 0 then return "Chưa bật chức năng nào" end
        return table.concat(out, " · ")
    end)

    Window:RegisterPanel("Ghi chú hệ thống", function()
        local e = getgenv()
        local parts = {}
        if type(e.LDZ_AutoLoadNote) == "string" and e.LDZ_AutoLoadNote ~= "" then
            parts[#parts + 1] = "AutoLoad: " .. e.LDZ_AutoLoadNote
        end
        if type(e.LDZ_UIAvatarSource) == "string" and e.LDZ_UIAvatarSource ~= "" then
            parts[#parts + 1] = "Avatar: " .. e.LDZ_UIAvatarSource
        end
        local eng = e.LDZ_Engine
        if type(eng) == "table" and type(eng.note) == "string" and eng.note ~= "" then
            parts[#parts + 1] = "Engine: " .. eng.note
        end
        if #parts == 0 then return "Mọi thứ bình thường" end
        return table.concat(parts, "\n")
    end)
end

local gg  = getrawmetatable(game)
local old = gg.__namecall
setreadonly(gg, false)
-- Hook aim skill. Bản cũ thay MỌI tham số args[2] của remote tên "RemoteEvent"
-- bằng MousePos nên làm hỏng gói tin của các remote khác. Giờ chỉ thay khi
-- tham số đầu thật sự là Vector3/CFrame (đúng dạng remote skill của game).
gg.__namecall = newcclosure(function(self, ...)
    local method = getnamecallmethod()
    local args   = {...}
    if tostring(method) == "FireServer" and self ~= nil then
        local okName, rName = pcall(function() return self.Name end)
        local aim = MousePos or getgenv().MousePos or getgenv().Mousepos
        if okName and rName == "RemoteEvent" and aim ~= nil
            and (getgenv().AutoFarmMasteryFruit or getgenv().AutoFarmMasteryGun
                 or getgenv().AutoDefendVolcano or getgenv().AutoAttackLeviathan) then
            local t  = typeof(args[1])
            local ax = aim.X
            if (t == "Vector3" or t == "CFrame") and tostring(ax) ~= "nan" then
                if t == "Vector3" then
                    args[1] = (typeof(aim) == "CFrame") and aim.Position or aim
                else
                    args[1] = (typeof(aim) == "CFrame") and aim or CFrame.new(aim)
                end
                return old(self, unpack(args))
            end
        end
    end
    return old(self, ...)
end)

local HttpService  = game:GetService("HttpService")

do
    local function GC(k, d) return GetConfig(k, d) end
    getgenv().AutoFarm             = GC("AutoFarm", false)
    getgenv().AcceptQuest          = GC("AcceptQuest", false)
    getgenv().BuddhaWhenFarming    = GC("BuddhaWhenFarming", false)
    getgenv().AutoMaterial         = GC("AutoMaterial", false)
    getgenv().AutoFarmChest        = GC("AutoFarmChest", false)
    getgenv().AutoFarmChestHop     = GC("AutoFarmChestHop", false)
    getgenv().StopOnRelic          = GC("StopOnRelic", false)
    getgenv().AutoKillMob          = GC("AutoKillMob", false)
    getgenv().AutoKillBoss         = GC("AutoKillBoss", false)
    getgenv().AutoKillAllBoss      = GC("AutoKillAllBoss", false)
    getgenv().AutoKillAllBossHop   = GC("AutoKillAllBossHop", false)
    getgenv().AutoFishing          = GC("AutoFishing", false)
    getgenv().DojoClaimQuest       = GC("DojoClaimQuest", false)
    getgenv().DragonTalonUpgrade   = GC("DragonTalonUpgrade", false)
    getgenv().AutoCollectBerry     = GC("AutoCollectBerry", false)
    getgenv().AutoHopBerry         = GC("AutoHopBerry", false)
    getgenv().AutoFarmMasteryFruit    = GC("AutoFarmMasteryFruit", false)
    getgenv().AutoFarmMasteryFruitM1  = GC("AutoFarmMasteryFruitM1", false)
    getgenv().AutoFarmMasteryGun      = GC("AutoFarmMasteryGun", false)
    getgenv().AutoFarmMasteryAllSword = GC("AutoFarmMasteryAllSword", false)
    getgenv().AutoLoad             = GC("AutoLoad", false)
    getgenv().AutoStats            = GC("ToggleAutoStats", false)
    getgenv().AutoStoreFruit       = GC("ToggleAutoStoreFruit", false)
    getgenv().AutoStartRaid        = GC("ToggleAutoStartRaid", false)
    getgenv().AutoPhoenixRaid      = GC("AutoPhoenixRaid", false)
    getgenv().AutoPirateRaid       = GC("AutoPirateRaid", false)
    getgenv().AutoDarkbeard        = GC("AutoDarkbeard", false)
    getgenv().AutoDoughKing        = GC("AutoDoughKing", false)
    getgenv().AutoAttackDoughKing  = GC("AutoAttackDoughKing", false)
    getgenv().AutoAttackRipIndra   = GC("AutoAttackRipIndra", false)
    getgenv().AutoSoulReaper       = GC("AutoSoulReaper", false)
    getgenv().AutoDarkBladev3      = GC("AutoDarkBladev3", false)
    getgenv().AutoFactory          = GC("AutoFactory", false)
    getgenv().AutoEliteHunter      = GC("AutoEliteHunter", false)
    getgenv().AutoEliteHunterHop   = GC("AutoEliteHunterHop", false)
    getgenv().AutoNewWorld         = GC("AutoNewWorld", false)
    getgenv().AutoThirdSea         = GC("AutoThirdSea", false)
    getgenv().AutoTushita          = GC("ToggleAutoTushita", false)
    getgenv().AutoYama             = GC("ToggleAutoYama", false)
    getgenv().AutoSaber            = GC("ToggleAutoSaber", false)
    getgenv().AutoLaw              = GC("ToggleAutoLaw", false)
    getgenv().AutoBartilo          = GC("AutoBartilo", false)
    getgenv().AutoGetMelee         = GC("AutoGetMelee", false)
    getgenv().AutoTradeBone        = GC("ToggleAutoTradeBone", false)
    getgenv().AutoGetFruit         = GC("ToggleGetFruitInventory", false)
    getgenv().AutoDropFruit        = GC("AutoDropFruit", false)
    getgenv().AutoBuyFruitSniper   = GC("ToggleBuyFruitSniper", false)
    getgenv().AutoBuyHakiColor     = GC("AutoBuyHakiColor", false)
    getgenv().AutoBuyLegendarySword = GC("AutoBuyLegendarySword", false)
    getgenv().AutoGetCDK           = GC("AutoGetCDK", false)
    getgenv().AutoSkullGuitar      = GC("ToggleAutoSkullGuitar", false)
    getgenv().AutoRainBowHaki      = GC("ToggleAutoRainbowHaki", false)
    getgenv().AutoQuestRainBowHaki = GC("ToggleAutoQuestRainbow", false)
    getgenv().AutoHolyTorch        = GC("AutoHolyTorch", false)
    getgenv().AutoAwaken           = GC("AutoAwaken", false)
    getgenv().AutoTurnOnV4         = GC("AutoTurnOnV4", false)
    getgenv().AutoTurnOnV3         = GC("AutoTurnOnV3", false)
    getgenv().AutoUnHaki           = GC("AutoUnHaki", false)
    getgenv().AutoTrainingDummy    = GC("AutoTrainingDummy", false)
    getgenv().AutoTeleportBaristaCousin    = GC("ToggleTeleportBaristaCousin", false)
    getgenv().AutoTeleportLab              = GC("ToggleAutoTeleportLab", false)
    getgenv().AutoTeleportLegendarySwordDealer = GC("ToggleTeleportLegendarySwordDealer", false)
    getgenv().AutoDungeon          = GC("AutoDungeon", false)
    getgenv().AutoFarmRaid         = GC("ToggleAutoFarmRaid", false)
    getgenv().NoClip               = GC("ToggleNoClip", false)
    getgenv().WalkWater            = GC("ToggleWalkOnWater", true)
    getgenv().InfiniteGeppo        = GC("ToggleInfGeppo", false)
    getgenv().InfiniteSoru         = GC("ToggleInfSoru", false)
    getgenv().DodgeNoCD            = GC("ToggleDashNoCD", false)
    getgenv().AntiAFK              = GC("AntiAFK", true)
    getgenv().BringMob             = GC("BringMob", true)
    getgenv().HopServerAdmin       = GC("HopServerAdmin", true)
    getgenv().SafeMode             = GC("SafeMode", false)
    getgenv().DistroyHit           = GC("DistroyHit", false)
    getgenv().HideMob              = GC("ToggleHideMob", false)
    getgenv().RemoveNotification   = GC("ToggleRemoveNotif", false)
    getgenv().RemoveText           = GC("ToggleRemoveDame", false)
    getgenv().StartBlackScreen     = GC("ToggleBlackScreen", false)
    getgenv().WhiteScreen          = GC("ToggleWhiteScreen", false)
    getgenv().TeleportIsland       = GC("ToggleTeleportIsland", false)
    getgenv().TeleportNPC          = GC("ToggleTeleportNPC", false)
    getgenv().TeleportToPad        = GC("ToggleTeleportToPad", false)
    getgenv().RandomDevilFruit     = GC("ToggleRandomFruit", false)
    getgenv().Berry                = GC("ToggleESPBerry", false)
    getgenv().IslandESP            = GC("ToggleESPIsland", false)
    getgenv().DevilFruitESP        = GC("ToggleESPFruit", false)
    getgenv().ESPPlayer            = GC("ToggleESPPlayer", false)
    getgenv().PosYSafeHealth       = GC("PosYSafeHealth", 100)
    getgenv().MasteryHealth        = GC("MasteryHealth", 60)
    getgenv().AutoHakiBuso         = GC("AutoHakiBuso", true)
    getgenv().SelectMaterial       = GC("SelectMaterial", nil)
    getgenv().SelectBoss           = GC("SelectBoss", nil)
    getgenv().SelectChip           = GC("SelectChip", "Ice")
    getgenv().SelectFruit          = GC("SelectFruit", "Rocket-Rocket")
    getgenv().StatsMode            = GC("StatsMode", "Melee")
    getgenv().FarmMode             = GC("FarmMode", "Level Farm")
    getgenv().GetMode              = GC("GetMode", "Superhuman")
    getgenv().SelectWP             = GC("SelectWP", "Melee")
    getgenv().SelectedRod          = GC("SelectedRod", "Fishing Rod")
    getgenv().SelectedBait         = GC("SelectedBait", "Basic Bait")
    getgenv().AutoMethodMastery    = GC("AutoMethodMastery", "Cake")
    getgenv().SelectMob            = GC("SelectMob", nil)
    getgenv().SelectNPC            = GC("SelectNPC", nil)
    getgenv().SelectIsland         = GC("SelectIsland", nil)
    getgenv().Set                  = GC("SetSpawn", false)
    getgenv().TeleportToFruit      = GC("TeleportToFruit", false)
    getgenv().TeleportToFruitHop   = GC("TeleportToFruitHop", false)
end

local Stack = Tabs.Stack
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CommF_ = Remotes:WaitForChild("CommF_")

local function FindNPC(Title)
    local npcFolder = workspace:FindFirstChild("NPCs")
    if npcFolder then
        local npc = npcFolder:FindFirstChild(Title)
        if npc then return npc end
    end
    local rsNpcFolder = game.ReplicatedStorage:FindFirstChild("NPCs")
    if rsNpcFolder then
        local npc = rsNpcFolder:FindFirstChild(Title)
        if npc then return npc end
    end
    return nil
end

if not CaculateDistance then
    function CaculateDistance(pos)
        local plr = game:GetService("Players").LocalPlayer
        local char = plr and plr.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp or not pos then return math.huge end
        return (hrp.Position - pos).Magnitude
    end
end

function BuyMeleeTween(MeleeTitle, Npc, IsDragonClaw)
    _G.BuyingMelee = true
    if not Npc then _G.BuyingMelee = false return end
    local pos
    if Npc:FindFirstChild("HumanoidRootPart") then
        pos = Npc.HumanoidRootPart.Position
    elseif Npc:FindFirstChild("Head") then
        pos = Npc.Head.Position
    elseif Npc:IsA("Model") then
        pos = Npc:GetPivot().Position
    elseif Npc:IsA("BasePart") then
        pos = Npc.Position
    end
    if not pos then _G.BuyingMelee = false return end
    pcall(function() topos(CFrame.new(pos + Vector3.new(0, 3, 3))) end)
    local start = os.clock()
    repeat task.wait(0.2)
    until CaculateDistance(pos) <= 10 or os.clock() - start > 12
    task.wait(0.6)
    if IsDragonClaw then
        pcall(function() CommF_:InvokeServer("BlackbeardReward", "DragonClaw", "2") end)
    else
        pcall(function() CommF_:InvokeServer("Buy" .. MeleeTitle) end)
    end
    task.wait(0.5)
    _G.BuyingMelee = false
end

Tabs.Shop:AddSection("Shop")

Tabs.Shop:AddButton({
    Name = "Open Devil Fruit Shop",
    Callback = function()
        local g = game.Players.LocalPlayer.PlayerGui:WaitForChild("Main"):WaitForChild("FruitShopAndDealer"):WaitForChild("Controller")
        require(g):Open()
    end
})

Tabs.Shop:AddSection("Melee")

Tabs.Shop:AddButton({ Name = "Black Leg",       Callback = function() BuyMeleeTween("BlackLeg",       FindNPC("Dark Step Teacher"))     end })
Tabs.Shop:AddButton({ Name = "Fishman Karate",  Callback = function() BuyMeleeTween("FishmanKarate",  FindNPC("Water Kung-fu Teacher")) end })
Tabs.Shop:AddButton({ Name = "Electro",         Callback = function() BuyMeleeTween("Electro",        FindNPC("Mad Scientist"))         end })
Tabs.Shop:AddButton({ Name = "Dragon Breath",   Callback = function() BuyMeleeTween("DragonClaw",     FindNPC("Sabi"), true)            end })
Tabs.Shop:AddButton({ Name = "SuperHuman",      Callback = function() BuyMeleeTween("Superhuman",     FindNPC("Martial Arts Master"))   end })
Tabs.Shop:AddButton({ Name = "Death Step",      Callback = function() BuyMeleeTween("DeathStep",      FindNPC("Phoeyu, the Reformed"))  end })
Tabs.Shop:AddButton({ Name = "Sharkman Karate", Callback = function() BuyMeleeTween("SharkmanKarate", FindNPC("Sharkman Teacher"))      end })
Tabs.Shop:AddButton({ Name = "Electric Claw",   Callback = function() BuyMeleeTween("ElectricClaw",   FindNPC("Previous Hero"))         end })
Tabs.Shop:AddButton({ Name = "Dragon Talon",    Callback = function() BuyMeleeTween("DragonTalon",    FindNPC("Uzoth"))                 end })
Tabs.Shop:AddButton({ Name = "God Human",       Callback = function() BuyMeleeTween("Godhuman",       FindNPC("Ancient Monk"))          end })
Tabs.Shop:AddButton({ Name = "Sanguine Art",    Callback = function() BuyMeleeTween("SanguineArt",    FindNPC("Sanguine Teacher"))      end })

Tabs.Shop:AddSection("Sword")

Tabs.Shop:AddButton({ Name = "Cutlass [ 1,000 Beli ]",             Callback = function() CommF_:InvokeServer("BuyItem", "Cutlass")           end })
Tabs.Shop:AddButton({ Name = "Katana [ 1,000 Beli ]",              Callback = function() CommF_:InvokeServer("BuyItem", "Katana")            end })
Tabs.Shop:AddButton({ Name = "Iron Mace [ 25,000 Beli ]",          Callback = function() CommF_:InvokeServer("BuyItem", "Iron Mace")         end })
Tabs.Shop:AddButton({ Name = "Dual Katana [ 12,000 Beli ]",        Callback = function() CommF_:InvokeServer("BuyItem", "Duel Katana")       end })
Tabs.Shop:AddButton({ Name = "Triple Katana [ 60,000 Beli ]",      Callback = function() CommF_:InvokeServer("BuyItem", "Triple Katana")     end })
Tabs.Shop:AddButton({ Name = "Pipe [ 100,000 Beli ]",              Callback = function() CommF_:InvokeServer("BuyItem", "Pipe")              end })
Tabs.Shop:AddButton({ Name = "Dual-Headed Blade [ 400,000 Beli ]", Callback = function() CommF_:InvokeServer("BuyItem", "Dual-Headed Blade") end })
Tabs.Shop:AddButton({ Name = "Bisento [ 1,200,000 Beli ]",         Callback = function() CommF_:InvokeServer("BuyItem", "Bisento")           end })
Tabs.Shop:AddButton({ Name = "Soul Cane [ 750,000 Beli ]",         Callback = function() CommF_:InvokeServer("BuyItem", "Soul Cane")         end })
Tabs.Shop:AddButton({ Name = "Pole v.2 [ 5,000 Fragments ]",       Callback = function() CommF_:InvokeServer("ThunderGodTalk")              end })

Tabs.Shop:AddSection("Gun")

Tabs.Shop:AddButton({ Name = "Slingshot [ 5,000 Beli ]",          Callback = function() CommF_:InvokeServer("BuyItem", "Slingshot")         end })
Tabs.Shop:AddButton({ Name = "Musket [ 8,000 Beli ]",             Callback = function() CommF_:InvokeServer("BuyItem", "Musket")            end })
Tabs.Shop:AddButton({ Name = "Flintlock [ 10,500 Beli ]",         Callback = function() CommF_:InvokeServer("BuyItem", "Flintlock")         end })
Tabs.Shop:AddButton({ Name = "Refined Slingshot [ 30,000 Beli ]", Callback = function() CommF_:InvokeServer("BuyItem", "Refined Flintlock") end })
Tabs.Shop:AddButton({ Name = "Refined Flintlock [ 65,000 Beli ]", Callback = function() CommF_:InvokeServer("BuyItem", "Refined Flintlock") end })
Tabs.Shop:AddButton({ Name = "Cannon [ 100,000 Beli ]",           Callback = function() CommF_:InvokeServer("BuyItem", "Cannon")            end })
Tabs.Shop:AddButton({ Name = "Kabucha [ 1,500 Fragments ]", Callback = function()
    CommF_:InvokeServer("BlackbeardReward", "Slingshot", "1")
    CommF_:InvokeServer("BlackbeardReward", "Slingshot", "2")
end })
Tabs.Shop:AddButton({ Name = "Bizarre Rifle [ 250 Ectoplasm ]", Callback = function()
    CommF_:InvokeServer("Ectoplasm", "Buy", 1)
    CommF_:InvokeServer("Ectoplasm", "Buy", 1)
end })

Tabs.Shop:AddSection("Haki")

Tabs.Shop:AddButton({ Name = "Skyjump [ 10,000 Beli ]",           Callback = function() CommF_:InvokeServer("BuyHaki", "Geppo") end })
Tabs.Shop:AddButton({ Name = "Buso Haki [ 25,000 Beli ]",         Callback = function() CommF_:InvokeServer("BuyHaki", "Buso")  end })
Tabs.Shop:AddButton({ Name = "Observation Haki [ 750,000 Beli ]", Callback = function() CommF_:InvokeServer("KenTalk", "Buy")   end })
Tabs.Shop:AddButton({ Name = "Soru [ 100,000 Beli ]",             Callback = function() CommF_:InvokeServer("BuyHaki", "Soru")  end })

Tabs.Shop:AddSection("Special")

Tabs.Shop:AddButton({ Name = "Buy Refund Stat (2500F)", Callback = function()
    CommF_:InvokeServer("BlackbeardReward", "Refund", "1")
    CommF_:InvokeServer("BlackbeardReward", "Refund", "2")
end })
Tabs.Shop:AddButton({ Name = "Buy Reroll Race (3000F)", Callback = function()
    CommF_:InvokeServer("BlackbeardReward", "Reroll", "1")
    CommF_:InvokeServer("BlackbeardReward", "Reroll", "2")
end })
Tabs.Shop:AddButton({ Name = "Buy Draco", Callback = function()
    topos(CFrame.new(5814.42724609375, 1208.3267822265625, 884.5785522460938))
    local char = game.Players.LocalPlayer.Character or game.Players.LocalPlayer.CharacterAdded:Wait()
    repeat wait() until (char.HumanoidRootPart.Position - Vector3.new(5814.42724609375, 1208.3267822265625, 884.5785522460938)).Magnitude < 1
    game:GetService("ReplicatedStorage").Modules.Net:FindFirstChild("RF/InteractDragonQuest"):InvokeServer({
        ["NPC"] = "Dragon Wizard", ["Command"] = "DragonRace"
    })
end })
Tabs.Shop:AddButton({ Name = "Buy Ghoul Race", Callback = function()
    CommF_:InvokeServer("Ectoplasm", "Change", 4)
end })
Tabs.Shop:AddButton({ Name = "Buy Cyborg Race (2500F)", Callback = function()
    CommF_:InvokeServer("CyborgTrainer", "Buy")
end })

Tabs.Farm:AddSection("Farm")

Tabs.Farm:AddDropdown({
    Name = "Select Method Farm",
    Options = {"Level Farm", "Farm Bones", "Farm Katakuri", "Farm Tyrant of the Skies"},
    Default = GetConfig("FarmMode", "Level Farm"),
    Callback = function(Value)
        getgenv().FarmMode = Value
        SetConfig("FarmMode", Value)
    end
})

getgenv().FarmMode = GetConfig("FarmMode", "Level Farm")
local Players = game:GetService("Players")
local VirtualInputManager = game:GetService("VirtualInputManager")
local plr = Players.LocalPlayer

getgenv().AutoFarm = getgenv().AutoFarm or false
getgenv().BuddhaWhenFarming = getgenv().BuddhaWhenFarming or false

local BuddhaModule = {}
BuddhaModule.Transforming = false

local function GetChar()
    return plr.Character or plr.CharacterAdded:Wait()
end

function BuddhaModule:IsTransformed()
    local hrp = GetChar():FindFirstChild("HumanoidRootPart")
    return hrp and hrp.Size.Y > 5
end

function BuddhaModule:HasFruit()
    local char = plr.Character
    if char and char:FindFirstChild("Buddha-Buddha") then return true end
    local bp = plr:FindFirstChild("Backpack")
    if bp and bp:FindFirstChild("Buddha-Buddha") then return true end
    return false
end

function BuddhaModule:Equip()
    local bp = plr:FindFirstChild("Backpack")
    local char = GetChar()
    if not bp or not char:FindFirstChild("Humanoid") then return false end
    local tool = bp:FindFirstChild("Buddha-Buddha")
    if tool then char.Humanoid:EquipTool(tool) return true end
    return false
end

function BuddhaModule:PressTransformKey()
    VirtualInputManager:SendKeyEvent(true, "Z", false, game)
    task.wait(0.12)
    VirtualInputManager:SendKeyEvent(false, "Z", false, game)
end

function BuddhaModule:EnsureTransform(timeout)
    if self:IsTransformed() then return true end
    if not self:HasFruit() then return false end
    if self.Transforming then return false end
    self.Transforming = true
    self:Equip()
    task.wait(0.25)
    local start = tick()
    timeout = timeout or 6
    while not self:IsTransformed() and (tick() - start) < timeout and getgenv().AutoFarm and getgenv().BuddhaWhenFarming do
        if not plr.Character:FindFirstChild("Buddha-Buddha") then self:Equip()
        else self:PressTransformKey() end
        task.wait(0.25)
    end
    self.Transforming = false
    return self:IsTransformed()
end

function BuddhaModule:MaybeTransform()
    if not getgenv().AutoFarm then return true end
    if not getgenv().BuddhaWhenFarming then return true end
    if not self:HasFruit() then return false end
    return self:EnsureTransform(6)
end

local QuestMobHint = {
    HauntedQuest1 = { [1] = "Reborn Skeleton", [2] = "Living Zombie" },
    HauntedQuest2 = { [1] = "Demonic Soul", [2] = "Posessed Mummy" },
    CakeQuest1 = { [1] = "Cookie Crafter", [2] = "Cake Guard" },
    CakeQuest2 = { [1] = "Baking Staff", [2] = "Head Baker" },
}

-- Đối chiếu quest với dữ liệu hiện tại của game (ReplicatedStorage.Quests)
function LDZResolveQuest(name, id, mob)
    local ok, Quests = pcall(function()
        return require(game:GetService("ReplicatedStorage"):WaitForChild("Quests", 3))
    end)
    if not ok or type(Quests) ~= "table" then return name, id end
    if not mob and QuestMobHint[name] then mob = QuestMobHint[name][id] end
    local cur = Quests[name] and Quests[name][id]
    if type(cur) == "table" and type(cur.Task) == "table" and (not mob or cur.Task[mob]) then
        return name, id
    end
    if mob then
        local lv = 0
        pcall(function() lv = game:GetService("Players").LocalPlayer.Data.Level.Value end)
        local bn, bi, br = nil, nil, -1
        for qn, list in pairs(Quests) do
            if type(list) == "table" then
                for qi, qd in pairs(list) do
                    if type(qd) == "table" and type(qd.Task) == "table" and qd.Task[mob]
                        and (qd.LevelReq or 0) <= lv and (qd.LevelReq or 0) > br then
                        bn, bi, br = qn, qi, qd.LevelReq or 0
                    end
                end
            end
        end
        if bn then return bn, bi end
    end
    return name, id
end

function LDZAcceptQuest(name, id, mob)
    local n, i = LDZResolveQuest(name, id, mob)
    if n ~= name or i ~= id then
        warn("[LAMDIEUDEzz][Quest] đổi quest " .. tostring(name) .. ":" .. tostring(id) .. " -> " .. tostring(n) .. ":" .. tostring(i))
    end
    local res = game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("StartQuest", n, i)
    if tick() - (getgenv().__QuestNotify or 0) > 10 then
        getgenv().__QuestNotify = tick()
        pcall(function()
            Window:Notify({
                Title = "Quest",
                Content = tostring(n) .. ":" .. tostring(i) .. " -> " .. tostring(res),
                Duration = 6
            })
        end)
    end
    return res
end

function GetQuestTitleSafe()
    local lp = game:GetService("Players").LocalPlayer
    local pg = lp:FindFirstChild("PlayerGui")

    -- 1) remote QuestUpdate: chính xác nhất, không phụ thuộc GUI
    local info = LDZQuestInfo()
    if info then
        local nm = info.Info.Name
        if type(nm) == "string" and nm ~= "" then return nm end
        if type(info.Info.Task) == "table" then
            for k in pairs(info.Info.Task) do
                -- ngoặc đơn: gsub trả về 2 giá trị, chỉ lấy chuỗi
                return (string.gsub(tostring(k), "_", " "))
            end
        end
    end

    if not pg then return nil end

    -- 2) GUI cũ: PlayerGui.Main.Quest.Container.QuestTitle.Title
    local main = pg:FindFirstChild("Main") or pg:FindFirstChild("Main (minimal)")
    local q = main and main:FindFirstChild("Quest")
    if q then
        local ok1, txt1 = pcall(function()
            if not q.Visible then return nil end
            local c  = q:FindFirstChild("Container")
            local qt = c and c:FindFirstChild("QuestTitle")
            local t  = qt and qt:FindFirstChild("Title")
            if t and t.Text and t.Text ~= "" then return t.Text end
            return nil
        end)
        if ok1 and txt1 then return txt1 end
    end

    -- 3) GUI mới: PlayerGui.HUDRoot.Root.HUD.CoreSafeArea.QuestWindow.Title_1
    local node = pg
    for _, childName in ipairs({ "HUDRoot", "Root", "HUD", "CoreSafeArea", "QuestWindow" }) do
        if node then node = node:FindFirstChild(childName) end
    end
    local title1 = node and node:FindFirstChild("Title_1")
    if node and title1 then
        local ok2, txt2 = pcall(function()
            if node.Visible and title1.Text and title1.Text ~= "" then return title1.Text end
            return nil
        end)
        if ok2 and txt2 then return txt2 end
    end

    -- 4) GUI cũ hơn: TrackedQuestFrame.Frame.header.textLabel
    --    (bản cũ đọc header.Text trong khi header là Frame -> error -> luôn nil)
    local tr = pg:FindFirstChild("TrackedQuestFrame")
    if tr then
        local fr  = tr:FindFirstChild("Frame")
        local h   = fr and fr:FindFirstChild("header")
        local lbl = h and (h:IsA("TextLabel") and h or h:FindFirstChild("textLabel"))
        local ok3, txt3 = pcall(function()
            local on = (tr:IsA("ScreenGui") and tr.Enabled) or (tr:IsA("GuiObject") and tr.Visible)
            if on and fr and fr.Visible and lbl and lbl.Text and lbl.Text ~= "" then
                return lbl.Text
            end
            return nil
        end)
        if ok3 and txt3 then return txt3 end
    end

    return nil
end

function FarmPcall(fn)
    local ok, err = pcall(fn)
    if not ok then
        err = tostring(err)
        if err ~= getgenv().__LastFarmErr then
            getgenv().__LastFarmErr = err
            warn("[LAMDIEUDEzz][Farm] " .. err)
        end
    end
end

-- ===== AUTO FARM LEVEL (viết lại ĐÚNG luồng của RealKidHub) =====
-- Vẫn chỉ dùng các ô UI đã có: [Farm] Select Method Farm / Auto Farm /
-- Get Quest Farm / Buddha Transform When Farm, [Setting] Bring Mob.
--
-- Lỗi "không nhận nhiệm vụ" ở bản trước:
--   * Điều kiện đi nhận quest là  (not haveQuest) and (sure or not mob) .
--     Khi không đọc được GUI quest thì sure = false, mà quái thì luôn có sẵn
--     => KHÔNG BAO GIỜ đi nhận quest. RealKidHub không hề có chốt chặn này:
--     "if v47 then <đánh quái> elseif v57 then <ra NPC nhận quest> end".
--   * Đo khoảng cách 3D <= 40 với CFrameQuest cứng của script (toạ độ NPC lệch
--     ~10 stud so với RealKidHub). RealKidHub đo khoảng cách NGANG (X,Z) <= 8
--     với bảng toạ độ NPC riêng và đứng chệch về trước NPC 5 stud.
--   * Server Blox Fruits từ chối StartQuest nếu đứng xa NPC, nên phải tới thật gần.

-- khoảng cách NGANG (X,Z) như RealKidHub đo, không đo 3D
function LDZHorizDist(a, b)
    if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then return math.huge end
    local dx, dz = a.X - b.X, a.Z - b.Z
    return math.sqrt(dx * dx + dz * dz)
end

function LDZMyRootPos()
    local c = game.Players.LocalPlayer.Character
    local r = c and c:FindFirstChild("HumanoidRootPart")
    return r and r.Position or nil
end

-- toạ độ NPC nhận quest: ƯU TIÊN bảng của RealKidHub (chính xác hơn bảng cứng
-- CFrameQuest có sẵn trong script này)
function LDZNpcCFrame(nameQuest)
    if not nameQuest then return nil end
    return LDZQuestNpc[nameQuest] or CFrameQuest
end

-- đánh một con quái tới chết (RealKidHub: vòng "while true do task.wait(0.1)")
function LDZKillMobLoop(mob, mobName)
    if not (mob and mob:FindFirstChild("HumanoidRootPart") and mob:FindFirstChildOfClass("Humanoid")) then
        return
    end
    BuddhaModule:MaybeTransform()
    if getgenv().BringMob then BringEnemy(mobName) end

    local char = game.Players.LocalPlayer.Character
    while true do
        task.wait(0.1)

        if not getgenv().AutoFarm or getgenv().FarmMode ~= "Level Farm" then break end
        if not mob.Parent then break end
        local hum = mob:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then break end
        if getgenv().AcceptQuest and not LDZQuestVisible() then break end
        if game.Players.LocalPlayer.Character ~= char then break end

        BuddhaModule:MaybeTransform()
        Attack.Kill(mob, getgenv().AutoFarm)
        if getgenv().BringMob then BringEnemy(mobName) end
    end
    LDZStopHold()
end

-- chưa thấy quái: bay tới điểm spawn rồi ĐỨNG CHỜ (RealKidHub: cách <= 20 stud
-- ngang thì return, không bay đi bay lại -> đỡ giật)
function LDZGotoSpawn(mobName)
    local dest = CFrameMon or LDZMobSpawnCFrame(mobName)
    if not dest then
        -- quái còn nằm trong ReplicatedStorage (chưa spawn ra workspace)
        local rsMon = game:GetService("ReplicatedStorage"):FindFirstChild(mobName)
        if rsMon and rsMon:FindFirstChild("HumanoidRootPart") then dest = rsMon.HumanoidRootPart.CFrame end
    end
    if not dest then task.wait(0.5) return end
    LDZStopHold()
    if LDZHorizDist(LDZMyRootPos(), dest.Position) > 20 then
        topos(dest)
    end
end

spawn(function()
    while wait() do
        if getgenv().FarmMode == "Level Farm" and getgenv().AutoFarm then
            FarmPcall(function()
                local CommF = game:GetService("ReplicatedStorage").Remotes.CommF_
                CheckQuest()
                if not Mon or Mon == "" then task.wait(0.5) return end

                local wantQuest = (getgenv().AcceptQuest == true)
                -- RealKidHub: local v47, v48 = v12()  ->  v47 = đang có quest
                local haveQuest = LDZQuestVisible()
                local questMob  = NameMon or Mon

                -- quest đang nhận có đúng con quái cần đánh không? (RealKidHub: v13())
                local questOK, questKnown = false, false
                if haveQuest then
                    local byRemote = LDZQuestHasMob(questMob)
                    local title    = GetQuestTitleSafe() or ""
                    if byRemote ~= nil then questKnown = true end
                    if title    ~= ""  then questKnown = true end
                    questOK = (byRemote == true)
                        or (title ~= "" and string.find(title, tostring(questMob), 1, true) ~= nil)

                    -- quest nhận được nhiều loại quái (Haunted/Cake...):
                    -- lấy đúng con đang nhận, tránh vòng lặp bỏ-nhận quest vô hạn
                    if not questOK and QuestMobHint[NameQuest] then
                        for _, alt in pairs(QuestMobHint[NameQuest]) do
                            local altRemote = LDZQuestHasMob(alt)
                            local altTitle  = (title ~= "") and (string.find(title, alt, 1, true) ~= nil)
                            if altRemote == true or altTitle then
                                questMob, Mon, NameMon = alt, alt, alt
                                questOK = true
                                break
                            end
                        end
                    end
                end

                -- ================= CÓ QUEST =================
                if haveQuest then
                    if questOK then
                        local mob = LDZFindMob(questMob) or LDZFindMob(Mon)
                        if mob then LDZKillMobLoop(mob, questMob) else LDZGotoSpawn(questMob) end
                        return
                    end

                    -- quest sai quái. RealKidHub để yên chờ; ta chỉ bỏ quest khi
                    -- đọc CHẮC CHẮN, nếu không sẽ kẹt trong vòng bỏ/nhận.
                    LDZStopHold()
                    if wantQuest and questKnown then
                        CommF:InvokeServer("AbandonQuest")
                        LDZQuestState = nil
                        task.wait(0.6)
                    else
                        task.wait(0.5)
                    end
                    return
                end

                -- ================= KHÔNG CÓ QUEST =================
                -- RealKidHub: elseif v57 then  ->  ra NPC nhận quest (không cần
                -- điều kiện phụ nào khác). Tắt "Get Quest Farm" thì đánh chay.
                if not wantQuest then
                    local mob = LDZFindMob(questMob) or LDZFindMob(Mon)
                    if mob then LDZKillMobLoop(mob, questMob) else LDZGotoSpawn(questMob) end
                    return
                end

                local npcCF = LDZNpcCFrame(NameQuest)
                if npcCF then
                    -- đứng chệch về trước NPC 5 stud (RealKidHub: v57 * CFrame.new(0, 0, 5))
                    local stand = npcCF * CFrame.new(0, 0, 5)
                    LDZStopHold()
                    if LDZHorizDist(LDZMyRootPos(), npcCF.Position) > 8 then
                        topos(stand)
                    else
                        task.wait(0.5)
                        LDZAcceptQuest(NameQuest, LevelQuest, questMob)
                        task.wait(1)
                        -- server chưa kịp đẩy quest xuống thì nhận lại một lần
                        if not LDZQuestVisible() then
                            task.wait(0.5)
                            LDZAcceptQuest(NameQuest, LevelQuest, questMob)
                            task.wait(1)
                        end
                    end
                    return
                end

                -- không có toạ độ NPC: ra thẳng điểm spawn quái (RealKidHub: _tp(v56))
                LDZGotoSpawn(questMob)
            end)
        end
    end
end)

local BonePos = CFrame.new(-9506.234375, 172.130615234375, 6117.0771484375)
spawn(function()
    while task.wait() do
        if getgenv().FarmMode == "Farm Bones" and getgenv().AutoFarm and World3 then
            FarmPcall(function()
                local boneMonsters = {"Reborn Skeleton","Living Zombie","Demonic Soul","Posessed Mummy"}
                local player = game.Players.LocalPlayer
                local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                local questUI = LDZQuestUI()
                local enemies = workspace:FindFirstChild("Enemies")
                if not (player and root and enemies) then return end
                local nearbyEnemies = {}
                for _, v in pairs(enemies:GetChildren()) do
                    if v:FindFirstChild("Humanoid") and v:FindFirstChild("HumanoidRootPart") and v.Humanoid.Health > 0 and table.find(boneMonsters, v.Name) then
                        local distance = (v.HumanoidRootPart.Position - root.Position).Magnitude
                        if distance <= 5000 then table.insert(nearbyEnemies, {enemy = v, distance = distance}) end
                    end
                end
                table.sort(nearbyEnemies, function(a, b) return a.distance < b.distance end)
                if #nearbyEnemies > 0 then
                    local nearestEnemy = nearbyEnemies[1].enemy
                    PosMon = nearestEnemy.HumanoidRootPart.Position
                    BringEnemy(boneMonsters)
                    if false and getgenv().AcceptQuest and not questUI.Visible then
                        local questPos = CFrame.new(-9516.99316, 172.017181, 6078.46533, 0, 0, -1, 0, 1, 0, 1, 0, 0)
                        topos(questPos)
                        while (questPos.Position - root.Position).Magnitude > 50 do task.wait(0.2) end
                        task.wait(2)
                        local randomQuest = math.random(1, 4)
                        local questData = {[1] = {"StartQuest","HauntedQuest2",2},[2] = {"StartQuest","HauntedQuest2",1},[3] = {"StartQuest","HauntedQuest1",1},[4] = {"StartQuest","HauntedQuest1",2}}
                        pcall(function() local qd = questData[randomQuest]; LDZAcceptQuest(qd[2], qd[3]) end)
                    end
                    topos(nearestEnemy.HumanoidRootPart.CFrame * CFrame.new(0, 6, 0), 4)
                    repeat
                        task.wait()
                        if root and (nearestEnemy.HumanoidRootPart.Position - root.Position).Magnitude > 15 then
                            topos(nearestEnemy.HumanoidRootPart.CFrame * CFrame.new(0, 6, 0), 4)
                        end
                        BringEnemy(boneMonsters)
                        Attack.Kill(nearestEnemy, getgenv().AutoFarm)
                    until not getgenv().AutoFarm or not nearestEnemy.Parent or nearestEnemy.Humanoid.Health <= 0
                else
                    topos(BonePos)
                end
            end)
        end
    end
end)

spawn(function()
    while wait() do
        local cakeframe = CFrame.new(-2091.911865234375, 70.00884246826172, -12142.8359375)
        if getgenv().FarmMode == "Farm Katakuri" and getgenv().AutoFarm and World3 then
            FarmPcall(function()
                topos(cakeframe)
                local cakeMonsters = {"Cookie Crafter","Cake Guard","Baking Staff","Head Baker","Cake Prince"}
                local player = game.Players.LocalPlayer
                local char = player.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                local questUI = LDZQuestUI()
                local enemies = workspace:WaitForChild("Enemies")
                local bigMirror = workspace.Map.CakeLoaf:WaitForChild("BigMirror")
                if not root then return end
                if not bigMirror:FindFirstChild("Other") then topos(CFrame.new(-2077, 252, -12373)) return end
                if bigMirror.Other.Transparency == 0 or enemies:FindFirstChild("Cake Prince") then
                    local v = GetConnectionEnemies("Cake Prince")
                    if v and v:FindFirstChild("HumanoidRootPart") then
                        PosMon = v.HumanoidRootPart.Position
                        repeat task.wait() BringEnemy("Cake Prince") Attack.Kill(v, getgenv().AutoFarm) until not getgenv().AutoFarm or not v.Parent or v.Humanoid.Health <= 0
                    else
                        if bigMirror.Other.Transparency == 0 and (CFrame.new(-1990.67, 4533, -14973.67).Position - root.Position).Magnitude >= 2000 then topos(CFrame.new(-2151.82, 149.32, -12404.91)) end
                    end
                else
                    local nearbyEnemies = {}
                    for _, v in pairs(enemies:GetChildren()) do
                        if v:FindFirstChild("Humanoid") and v:FindFirstChild("HumanoidRootPart") and v.Humanoid.Health > 0 and table.find(cakeMonsters, v.Name) then
                            local distance = (v.HumanoidRootPart.Position - root.Position).Magnitude
                            if distance <= 5000 then table.insert(nearbyEnemies, {enemy = v, distance = distance}) end
                        end
                    end
                    table.sort(nearbyEnemies, function(a, b) return a.distance < b.distance end)
                    if #nearbyEnemies > 0 then
                        local nearestEnemy = nearbyEnemies[1].enemy
                        PosMon = nearestEnemy.HumanoidRootPart.Position
                        BringEnemy(cakeMonsters)
                        if false and getgenv().AcceptQuest and not questUI.Visible then
                            local questPos = CFrame.new(-1927.92, 37.8, -12842.54)
                            topos(questPos)
                            while (questPos.Position - root.Position).Magnitude > 50 do task.wait(0.2) end
                            task.wait(2)
                            local randomQuest = math.random(1, 4)
                            local questData = {[1] = {"StartQuest","CakeQuest2",2},[2] = {"StartQuest","CakeQuest2",1},[3] = {"StartQuest","CakeQuest1",1},[4] = {"StartQuest","CakeQuest1",2}}
                            pcall(function() local qd = questData[randomQuest]; LDZAcceptQuest(qd[2], qd[3]) end)
                        end
                        repeat task.wait() BringEnemy(cakeMonsters) Attack.Kill(nearestEnemy, getgenv().AutoFarm) until not getgenv().AutoFarm or nearestEnemy.Humanoid.Health <= 0 or bigMirror.Other.Transparency == 0 or (getgenv().AcceptQuest and not LDZQuestVisible())
                    end
                end
            end)
        end
    end
end)

spawn(function()
    while wait() do
        if getgenv().FarmMode == "Farm Tyrant of the Skies" and getgenv().AutoFarm and World3 then
            FarmPcall(function()
                if game:GetService("Workspace").Enemies:FindFirstChild("Tyrant of the Skies") then
                    for i,v in pairs(game:GetService("Workspace").Enemies:GetChildren()) do
                        if v.Name == "Tyrant of the Skies" then
                            if v:FindFirstChild("Humanoid") and v:FindFirstChild("HumanoidRootPart") and v.Humanoid.Health > 0 then
                                PosMon = v.HumanoidRootPart.Position
                                repeat task.wait() BringEnemy("Tyrant of the Skies") Attack.Kill(v, getgenv().AutoFarm)
                                until not getgenv().AutoFarm or not v.Parent or v.Humanoid.Health <= 0
                            end
                        end
                    end
                else
                    if game:GetService("ReplicatedStorage"):FindFirstChild("Tyrant of the Skies") then
                        topos(game:GetService("ReplicatedStorage"):FindFirstChild("Tyrant of the Skies").HumanoidRootPart.CFrame * CFrame.new(0, 30, 0))
                    end
                end
            end)
        end
    end
end)

Tabs.Farm:AddToggle({
    Name = "Fast Attack",
    Default = GetConfig("ToggleFastAttack", true),
    Callback = function(Value)
        getgenv().FastAttackOn = Value
        SetConfig("ToggleFastAttack", Value)
    end
})

Tabs.Farm:AddToggle({
    Name = "Auto Farm",
    Default = GetConfig("AutoFarm", false),
    Callback = function(Value)
        getgenv().AutoFarm = Value
        StopTween(Value)
        SetConfig("AutoFarm", Value)
        if Value then
            pcall(function()
                local sea = World3 and 3 or (World2 and 2 or (World1 and 1 or 0))
                Window:Notify({
                    Title = "Auto Farm",
                    Content = "Mode: " .. tostring(getgenv().FarmMode) .. " | Sea: " .. tostring(sea)
                        .. " | Lv: " .. tostring(game.Players.LocalPlayer.Data.Level.Value)
                        .. " | Get Quest: " .. tostring(getgenv().AcceptQuest)
                        .. " | PlaceId: " .. tostring(game.PlaceId),
                    Duration = 8
                })
            end)
        end
    end
})

Tabs.Farm:AddToggle({
    Name = "Get Quest Farm",
    Default = GetConfig("AcceptQuest", false),
    Callback = function(Value)
        getgenv().AcceptQuest = Value
        SetConfig("AcceptQuest", Value)
    end
})

Tabs.Farm:AddToggle({
    Name = "Buddha Transform When Farm",
    Default = GetConfig("BuddhaWhenFarming", false),
    Callback = function(Value)
        getgenv().BuddhaWhenFarming = Value
        SetConfig("BuddhaWhenFarming", Value)
    end
})

task.spawn(function()
    while task.wait(0.5) do
        if getgenv().AutoFarm then BuddhaModule:MaybeTransform() end
    end
end)

MaterialList = {}
MaterialMobs = {}
if World1 then
    MaterialList = {"Leather + Scrap Metal","Angel Wings","Magma Ore","Fish Tail"}
    MaterialMobs = {
        ["Leather + Scrap Metal"] = {"Pirate","Brute"},
        ["Angel Wings"] = {"God's Guard","Shanda","Royal Squad","Royal Soldier"},
        ["Magma Ore"] = {"Military Soldier","Military Spy"},
        ["Fish Tail"] = {"Fishman Warrior","Fishman Commando"},
    }
elseif World2 then
    MaterialList = {"Leather + Scrap Metal","Radioactive Material","Ectoplasm","Mystic Droplet","Magma Ore","Vampire Fang"}
    MaterialMobs = {
        ["Leather + Scrap Metal"] = {"Mercenary"},
        ["Radioactive Material"] = {"Factory Staff"},
        ["Ectoplasm"] = {"Ship Deckhand","Ship Engineer","Ship Steward","Ship Officer"},
        ["Mystic Droplet"] = {"Sea Soldier"},
        ["Magma Ore"] = {"Magma Ninja","Lava Pirate"},
        ["Vampire Fang"] = {"Vampire"},
    }
elseif World3 then
    MaterialList = {"Scrap Metal","Demonic Wisp","Conjured Cocoa","Dragon Scale","Gunpowder","Fish Tail","Mini Tusk"}
    MaterialMobs = {
        ["Scrap Metal"] = {"Pirate Millionaire","Pistol Billionaire"},
        ["Demonic Wisp"] = {"Demonic Soul"},
        ["Conjured Cocoa"] = {"Cocoa Warrior","Chocolate Bar Battler"},
        ["Dragon Scale"] = {"Dragon Crew Warrior","Dragon Crew Archer"},
        ["Gunpowder"] = {"Pistol Billionaire"},
        ["Fish Tail"] = {"Fishman Raider","Fishman Captain"},
        ["Mini Tusk"] = {"Mythological Pirate"},
    }
end

MMon = {}
MPos = nil

function MaterialMon(materialName)
    local mobs = MaterialMobs[materialName]
    if not mobs or #mobs == 0 then
        MMon = {}
        return
    end
    MMon = mobs

    local plr = game:GetService("Players").LocalPlayer
    local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    local enemiesFolder = workspace:FindFirstChild("Enemies")
    if not root or not enemiesFolder then
        return
    end

    local nearestHRP, nearestDist = nil, math.huge
    for _, v in pairs(enemiesFolder:GetChildren()) do
        if table.find(mobs, v.Name) then
            local hum = v:FindFirstChild("Humanoid")
            local hrp = v:FindFirstChild("HumanoidRootPart")
            if hum and hrp and hum.Health > 0 then
                local dist = (hrp.Position - root.Position).Magnitude
                if dist < nearestDist then
                    nearestDist = dist
                    nearestHRP = hrp
                end
            end
        end
    end

    if nearestHRP then
        PosMon = nearestHRP.Position
        MPos = nearestHRP.CFrame * CFrame.new(0, 6, 0)
    else
        MPos = root.CFrame
    end
end

Tabs.Farm:AddSection("Material")

Tabs.Farm:AddDropdown({
    Name = "Select Material",
    Options = MaterialList,
    Default = GetConfig("SelectMaterial", MaterialList[1]),
    Callback = function(Value)
        getgenv().SelectMaterial = Value
        SetConfig("SelectMaterial", Value)
    end
})

Tabs.Farm:AddToggle({
    Name = "Farm Material",
    Default = GetConfig("AutoMaterial", false),
    Callback = function(Value)
        getgenv().AutoMaterial = Value
        StopTween(Value)
        SetConfig("AutoMaterial", Value)
    end
})

spawn(function()
    local function processEnemy(v, EnemyName)
        if v:FindFirstChild("Humanoid") and v:FindFirstChild("HumanoidRootPart") and v.Humanoid.Health > 0 then
            if v.Name == EnemyName then
                repeat task.wait() Attack.Kill(v, getgenv().AutoMaterial)
                until not getgenv().AutoMaterial or not v.Parent or v.Humanoid.Health <= 0
            end
        end
    end
    local function handleEnemySpawns()
        local Pos = CFrame.new(0, 3, 3)
        for _, v in pairs(game:GetService("Workspace")["_WorldOrigin"].EnemySpawns:GetChildren()) do
            for _, EnemyName in ipairs(MMon) do
                if string.find(v.Name, EnemyName) then
                    if (game.Players.LocalPlayer.Character.HumanoidRootPart.Position - v.Position).Magnitude >= 10 then
                        topos(v.CFrame * Pos)
                    end
                end
            end
        end
    end
    while wait() do
        if getgenv().AutoMaterial then
            pcall(function()
                if getgenv().SelectMaterial then
                    MaterialMon(getgenv().SelectMaterial)
                    if MPos then
                        topos(MPos)
                    end
                end
                for _, EnemyName in ipairs(MMon) do
                    for _, v in pairs(workspace.Enemies:GetChildren()) do
                        processEnemy(v, EnemyName)
                    end
                end
                handleEnemySpawns()
            end)
        end
    end
end)

Tabs.Farm:AddSection("Chest")

Tabs.Farm:AddToggle({
    Name = "Auto Chest",
    Default = GetConfig("AutoFarmChest", false),
    Callback = function(Value)
        getgenv().AutoFarmChest = Value
        StopTween(Value)
        SetConfig("AutoFarmChest", Value)
    end
})

Tabs.Farm:AddToggle({
    Name = "Auto Chest Hop",
    Default = GetConfig("AutoFarmChestHop", false),
    Callback = function(Value)
        getgenv().AutoFarmChestHop = Value
        SetConfig("AutoFarmChestHop", Value)
    end
})

Tabs.Farm:AddToggle({
    Name = "Stop When Have Item",
    Default = GetConfig("StopOnRelic", false),
    Callback = function(Value)
        getgenv().StopOnRelic = Value
        SetConfig("StopOnRelic", Value)
    end
})

-- ============================================================================
-- FARM RƯƠNG: port theo RealKidHub (mục "Auto Collect Chest")
--
-- Bản cũ không farm được rương vì:
--   1. Gọi Hop() khi hết rương mà Hop CHƯA TỒN TẠI -> error -> thread chết hẳn.
--   2. Không kiểm tra attribute "IsDisabled" -> cứ nhắm vào rương ĐÃ MỞ,
--      lặp 600 lần (~10 giây) cho mỗi rương chết rồi quay lại chính nó
--      (vì danh sách sắp xếp theo khoảng cách) -> đứng yên một chỗ.
--   3. hasRelic() tìm "Fist Of Darkness" (chữ O hoa) trong khi tên vật phẩm
--      thật là "Fist of Darkness" -> "Stop When Have Item" không bao giờ chạy.
--   4. firetouchinterest không được kiểm tra tồn tại -> executor thiếu hàm
--      này là error, thread chết.
--   5. Dùng chest:FindFirstChild("RootPart"); rương đời mới là Model không có
--      RootPart -> nil -> bỏ qua luôn rương đó.
--
-- Cơ chế RealKidHub: lấy CollectionService tag "_ChestTagged", bỏ qua rương
-- IsDisabled / đã ghé, chọn rương gần nhất theo GetPivot(), bay tới, khi còn
-- cách < 15 stud thì chạm + bấm Space, quá 5 giây không nhặt được thì đánh
-- dấu đã ghé và chuyển sang rương khác.
-- ============================================================================

local CollectionService = game:GetService("CollectionService")
local LDZRelicNames = { "God's Chalice", "Sweet Chalice", "Fist of Darkness" }

-- rương đã ghé mà không nhặt được (khoá yếu để không rò rỉ bộ nhớ)
local LDZChestVisited = setmetatable({}, { __mode = "k" })
local LDZChestCurrent = nil
local LDZChestSince   = 0
local LDZChestReached = false
local LDZChestDone    = 0

local function getHRP()
    local c = plr.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function hasRelic()
    for _, bag in ipairs({ plr:FindFirstChild("Backpack"), plr.Character }) do
        if bag then
            for _, itemName in ipairs(LDZRelicNames) do
                if bag:FindFirstChild(itemName) then return true end
            end
        end
    end
    return false
end

local function safeTeleportToY(y)
    local hrp = getHRP()
    if hrp then hrp.CFrame = CFrame.new(hrp.Position.X, y, hrp.Position.Z) return end
    local c = plr.Character
    local part = c and c:FindFirstChildWhichIsA("BasePart")
    if part then part.CFrame = CFrame.new(part.Position.X, y, part.Position.Z) end
end

-- phần chạm được của rương (Model đời mới không có "RootPart")
local function chestTouchPart(chest)
    if not chest then return nil end
    if chest:IsA("BasePart") then return chest end
    local p = chest:FindFirstChild("RootPart")
        or chest:FindFirstChild("Handle")
        or chest.PrimaryPart
        or chest:FindFirstChildWhichIsA("BasePart")
    return p
end

local function chestPivot(chest)
    if not chest or not chest.Parent then return nil end
    if chest:IsA("BasePart") then return chest.CFrame end
    local ok, piv = pcall(function() return chest:GetPivot() end)
    if ok and piv then return piv end
    local part = chestTouchPart(chest)
    return part and part.CFrame or nil
end

local function chestUsable(chest)
    if not chest or not chest.Parent then return false end
    if LDZChestVisited[chest] then return false end
    local ok, dis = pcall(function() return chest:GetAttribute("IsDisabled") end)
    if ok and dis then return false end          -- rương đã bị mở / đã lấy
    if chest:IsA("Model") then
        local hum = chest:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health <= 0 then return false end
    end
    return chestPivot(chest) ~= nil
end

local function LDZStopChest()
    LDZChestCurrent = nil
    LDZChestReached = false
end

local function LDZTouchChest(chest, hrp)
    local part = chestTouchPart(chest)
    if not part then return end
    if type(firetouchinterest) == "function" then
        pcall(function() firetouchinterest(hrp, part, 0) end)
        pcall(function() firetouchinterest(hrp, part, 1) end)
    end
    -- RealKidHub bấm Space để kích hoạt nhặt rương
    pcall(function()
        local vim = game:GetService("VirtualInputManager")
        vim:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
        task.wait(0.05)
        vim:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
    end)
end

task.spawn(function()
    while task.wait(0.2) do
        pcall(function()
            if not getgenv().AutoFarmChest then
                LDZStopChest()
                return
            end

            if getgenv().StopOnRelic and hasRelic() then
                getgenv().AutoFarmChest = false
                LDZStopChest()
                pcall(function() StopTween(true) end)
                safeTeleportToY(80000)
                return
            end

            local char = plr.Character
            local hrp  = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Sit then hum.Sit = false end

            -- rương đang nhắm đã mở / đã ghé / biến mất -> bỏ, chọn cái khác
            if LDZChestCurrent and not chestUsable(LDZChestCurrent) then
                if LDZChestReached then LDZChestDone = LDZChestDone + 1 end
                LDZStopChest()
            end

            local pool = {}
            for _, c in ipairs(CollectionService:GetTagged("_ChestTagged")) do
                if chestUsable(c) then table.insert(pool, c) end
            end

            if #pool == 0 then
                LDZStopChest()
                if getgenv().AutoFarmChestHop then Hop() end
                return
            end

            -- nhặt đủ số rương thì đổi server (như MaxChestHop của RealKidHub)
            if getgenv().AutoFarmChestHop
                and LDZChestDone >= (tonumber(getgenv().MaxChestHop) or 12) then
                LDZChestDone = 0
                LDZChestVisited = setmetatable({}, { __mode = "k" })
                LDZStopChest()
                Hop()
                task.wait(5)
                return
            end

            -- chọn rương gần nhất
            if not LDZChestCurrent then
                local myPos = hrp.Position
                local best, bestD = nil, math.huge
                for _, c in ipairs(pool) do
                    local piv = chestPivot(c)
                    if piv then
                        local d = (piv.Position - myPos).Magnitude
                        if d < bestD then bestD, best = d, c end
                    end
                end
                if not best then return end
                LDZChestCurrent = best
                LDZChestSince   = tick()
                LDZChestReached = false
            end

            local chest = LDZChestCurrent
            if not chestUsable(chest) then LDZStopChest() return end
            local piv = chestPivot(chest)
            if not piv then LDZStopChest() return end

            topos(piv, 2)

            if (hrp.Position - piv.Position).Magnitude < 15 then
                LDZChestReached = true
                LDZTouchChest(chest, hrp)
                if tick() - LDZChestSince > 5 then
                    -- 5 giây không nhặt được: đánh dấu đã ghé, chuyển rương khác
                    LDZChestVisited[chest] = true
                    LDZChestDone = LDZChestDone + 1
                    LDZStopChest()
                end
            else
                LDZChestSince   = tick()
                LDZChestReached = false
            end
        end)
    end
end)

Tabs.Farm:AddSection("Mob")

if World1 then
    getgenv().SelectMob = GetConfig("SelectMob", "Bandit")
    Tabs.Farm:AddDropdown({
        Name = "Select Mob",
        Options = {"Bandit","Monkey","Gorilla","Pirate","Brute","Desert Bandit","Desert Officer","Snow Bandit","Snowman","Chief Petty Officer","Sky Bandit","Dark Master","Toga Warrior","Gladiator","Military Soldier","Military Spy","Fishman Warrior","Fishman Commando","God's Guard","Shanda","Royal Squad","Royal Soldier","Galley Pirate","Galley Captain"},
        Default = GetConfig("SelectMob", "Bandit"),
        Callback = function(Value) getgenv().SelectMob = Value SetConfig("SelectMob", Value) end
    })
elseif World2 then
    getgenv().SelectMob = GetConfig("SelectMob", "Raider")
    Tabs.Farm:AddDropdown({
        Name = "Select Mob",
        Options = {"Raider","Mercenary","Swan Pirate","Factory Staff","Marine Lieutenant","Marine Captain","Zombie","Vampire","Snow Trooper","Winter Warrior","Lab Subordinate","Horned Warrior","Magma Ninja","Lava Pirate","Ship Deckhand","Ship Engineer","Ship Steward","Ship Officer","Arctic Warrior","Snow Lurker","Sea Soldier","Water Fighter"},
        Default = GetConfig("SelectMob", "Raider"),
        Callback = function(Value) getgenv().SelectMob = Value SetConfig("SelectMob", Value) end
    })
elseif World3 then
    getgenv().SelectMob = GetConfig("SelectMob", "Pirate Millionaire")
    Tabs.Farm:AddDropdown({
        Name = "Select Mob",
        Options = {"Pirate Millionaire","Dragon Crew Warrior","Dragon Crew Archer","Female Islander","Giant Islander","Marine Commodore","Marine Rear Admiral","Fishman Raider","Fishman Captain","Forest Pirate","Mythological Pirate","Jungle Pirate","Musketeer Pirate","Reborn Skeleton","Living Zombie","Demonic Soul","Posessed Mummy","Peanut Scout","Peanut President","Ice Cream Chef","Ice Cream Commander","Cookie Crafter","Cake Guard","Baking Staff","Head Baker","Cocoa Warrior","Chocolate Bar Battler","Sweet Thief","Candy Rebel","Candy Pirate","Snow Demon","Isle Outlaw","Island Boy","Sun-kissed Warrior","Isle Champion"},
        Default = GetConfig("SelectMob", "Pirate Millionaire"),
        Callback = function(Value) getgenv().SelectMob = Value SetConfig("SelectMob", Value) end
    })
end

Tabs.Farm:AddToggle({
    Name = "Kill Mob",
    Default = GetConfig("AutoKillMob", false),
    Callback = function(Value)
        getgenv().AutoKillMob = Value
        StopTween(Value)
        SetConfig("AutoKillMob", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().AutoKillMob then
            pcall(function()
                if game:GetService("Workspace").Enemies:FindFirstChild(getgenv().SelectMob) then
                    for i, v in pairs(game:GetService("Workspace").Enemies:GetChildren()) do
                        if v.Name == getgenv().SelectMob then
                            if v:FindFirstChild("Humanoid") and v:FindFirstChild("HumanoidRootPart") and v.Humanoid.Health > 0 then
                                PosMon = v.HumanoidRootPart.Position
                                BringEnemy(getgenv().SelectMob)
                                repeat game:GetService("RunService").Heartbeat:Wait() Attack.Kill(v, getgenv().AutoKillMob)
                                until not getgenv().AutoKillMob or not v.Parent or v.Humanoid.Health <= 0
                            end
                        end
                    end
                end
            end)
        end
    end
end)

Tabs.Farm:AddSection("Boss")

BossList = {}
if World1 then
    BossList = {"The Gorilla King","Bobby","Yeti","Mob Leader","Vice Admiral","Warden","Chief Warden","Swan","Magma Admiral","Fishman Lord","Wysper","Thunder God","Cyborg","Saber Expert"}
elseif World2 then
    BossList = {"Diamond","Jeremy","Orbitus","Don Swan","Smoke Admiral","Cursed Captain","Darkbeard","Order","Awakened Ice Admiral","Tide Keeper"}
elseif World3 then
    BossList = {"Stone","Island Empress","Kilo Admiral","Captain Elephant","Beautiful Pirate","rip_indra True Form","Longma","Soul Reaper","Cake Queen","Cake Prince","Dough King"}
end

Tabs.Farm:AddDropdown({
    Name = "Select Boss",
    Options = BossList,
    Default = GetConfig("SelectBoss", BossList[1]),
    Callback = function(Value)
        getgenv().SelectBoss = Value
        SetConfig("SelectBoss", Value)
    end
})

Tabs.Farm:AddToggle({
    Name = "Auto Kill Boss",
    Default = GetConfig("AutoKillBoss", false),
    Callback = function(Value)
        getgenv().AutoKillBoss = Value
        StopTween(Value)
        SetConfig("AutoKillBoss", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().AutoKillBoss then
            pcall(function()
                local boss = game:GetService("Workspace").Enemies:FindFirstChild(getgenv().SelectBoss)
                if boss then
                    for i, v in pairs(game:GetService("Workspace").Enemies:GetChildren()) do
                        if v.Name == getgenv().SelectBoss and v:FindFirstChild("Humanoid") and v:FindFirstChild("HumanoidRootPart") and v.Humanoid.Health > 0 then
                            repeat task.wait() Attack.Kill(v, getgenv().AutoKillBoss)
                            until not getgenv().AutoKillBoss or not v.Parent or v.Humanoid.Health <= 0
                        end
                    end
                else
                    local bossInRep = game:GetService("ReplicatedStorage"):FindFirstChild(getgenv().SelectBoss)
                    if bossInRep and bossInRep:FindFirstChild("HumanoidRootPart") then
                        topos(bossInRep.HumanoidRootPart.CFrame * CFrame.new(0, 30, 0))
                    end
                end
            end)
        end
    end
end)

Tabs.Farm:AddToggle({
    Name = "Auto Kill All Boss",
    Default = GetConfig("AutoKillAllBoss", false),
    Callback = function(Value)
        getgenv().AutoKillAllBoss = Value
        StopTween(Value)
        SetConfig("AutoKillAllBoss", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().AutoKillAllBoss then
            pcall(function()
                for i,v in pairs(game.ReplicatedStorage:GetChildren()) do
                    if (v.Name == "rip_indra" or v.Name == "Ice Admiral")
                        or (v.Name == "Saber Expert" or v.Name == "The Saw" or v.Name == "Greybeard" or v.Name == "Mob Leader" or v.Name == "The Gorilla King" or v.Name == "Bobby" or v.Name == "Yeti" or v.Name == "Vice Admiral" or v.Name == "Warden" or v.Name == "Chief Warden" or v.Name == "Swan" or v.Name == "Magma Admiral" or v.Name == "Fishman Lord" or v.Name == "Wysper" or v.Name == "Thunder God" or v.Name == "Cyborg")
                        or (v.Name == "Don Swan" or v.Name == "Diamond" or v.Name == "Jeremy" or v.Name == "Orbitus" or v.Name == "Smoke Admiral" or v.Name == "Awakened Ice Admiral" or v.Name == "Tide Keeper" or v.Name == "Order" or v.Name == "Darkbeard")
                        or (v.Name == "Stone" or v.Name == "Island Empress" or v.Name == "Kilo Admiral" or v.Name == "Captain Elephant" or v.Name == "Beautiful Pirate" or v.Name == "Cake Queen" or v.Name == "rip_indra True Form" or v.Name == "Longma" or v.Name == "Soul Reaper" or v.Name == "Cake Prince" or v.Name == "Dough King") then
                        if (v.HumanoidRootPart.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude < 17000 then
                            repeat task.wait() Attack.Kill(v, getgenv().AutoKillAllBoss)
                            until v.Humanoid.Health <= 0 or getgenv().AutoKillAllBoss == false or not v.Parent
                        end
                    else
                        if getgenv().AutoKillAllBossHop then Hop() end
                    end
                end
            end)
        end
    end
end)

Tabs.Farm:AddToggle({
    Name = "Auto Kill All Boss [ Hop Server ]",
    Default = GetConfig("AutoKillAllBossHop", false),
    Callback = function(Value)
        getgenv().AutoKillAllBossHop = Value
        SetConfig("AutoKillAllBossHop", Value)
    end
})

Tabs.Farm:AddSection("Fishing")

local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local Net = Modules:WaitForChild("Net")
local FishReplicated = ReplicatedStorage:WaitForChild("FishReplicated")
local FishingRequest = FishReplicated:FindFirstChild("FishingRequest")
local FishingClient = FishReplicated:WaitForChild("FishingClient")
local Config = require(FishingClient:WaitForChild("Config"))
local Util = ReplicatedStorage:WaitForChild("Util")
local GetWaterHeightAtLocation = require(Util:WaitForChild("GetWaterHeightAtLocation"))
local COMMF_ = Net:FindFirstChild("RF/JobsRemoteFunction")
local CraftRF = Net:FindFirstChild("RF/Craft")

local function EnsureRodAndBait()
    if not COMMF_ then return end
    pcall(function()
        COMMF_:InvokeServer("FishingNPC", "FirstTimeFreeRod")
        COMMF_:InvokeServer("LoadItem", getgenv().SelectedRod, {"Gear"})
    end)
    task.wait(0.5)
    local FishingData = LocalPlayer:FindFirstChild("Data") and LocalPlayer.Data:FindFirstChild("FishingData")
    if FishingData and table.find({"None", nil}, FishingData:GetAttribute("SelectedBait")) then
        local success, inventory = pcall(function() return COMMF_:InvokeServer("getInventory") end)
        if success and inventory then
            for _, v in pairs(inventory) do
                if v.Type == "Bait" and v.Name == getgenv().SelectedBait then
                    COMMF_:InvokeServer("LoadItem", v.Name, {"Usables"})
                    return
                end
            end
        end
        if CraftRF then CraftRF:InvokeServer("Craft", getgenv().SelectedBait) task.wait(2) end
    end
end

local function EquipRod()
    local Humanoid = Character:FindFirstChildOfClass("Humanoid")
    if not Character:FindFirstChild(getgenv().SelectedRod) then
        local BackpackRod = LocalPlayer.Backpack:FindFirstChild(getgenv().SelectedRod)
        if BackpackRod and Humanoid then Humanoid:EquipTool(BackpackRod) task.wait(0.3) end
    end
end

local function GetCastPosition()
    local waterY = GetWaterHeightAtLocation(HumanoidRootPart.Position)
    local direction = HumanoidRootPart.CFrame.LookVector * (Config.Rod.MaxLaunchDistance or 50)
    local _, hitPos = Workspace:FindPartOnRayWithIgnoreList(Ray.new(Character.Head.Position, direction), {Character, Workspace.Characters, Workspace.Enemies})
    if not hitPos then return HumanoidRootPart.Position + Vector3.new(0, -10, 0) end
    local _, groundHit = Workspace:FindPartOnRayWithIgnoreList(Ray.new(hitPos + Vector3.new(0, 3, 0), Vector3.new(0, -500, 0)), {Character, Workspace.Characters, Workspace.Enemies})
    if groundHit and groundHit.Y < waterY then return Vector3.new(hitPos.X, math.max(groundHit.Y, waterY), hitPos.Z) end
    return hitPos
end

local function CastLine()
    if not FishingRequest then return end
    pcall(function()
        FishingRequest:InvokeServer("StartCasting")
        task.wait(0.7)
        FishingRequest:InvokeServer("CastLineAtLocation", GetCastPosition(), 100, true)
    end)
end

local function CatchFish()
    if not FishingRequest then return end
    pcall(function()
        FishingRequest:InvokeServer("Catching", 1)
        task.wait(0.25)
        FishingRequest:InvokeServer("Catch", 1)
    end)
end

getgenv().SelectedRod = GetConfig("SelectedRod", "Fishing Rod")
Tabs.Farm:AddDropdown({
    Name = "Select Rod",
    Options = {"Fishing Rod","Gold Rod","Shark Rod","Shell Rod","Treasure Rod"},
    Default = GetConfig("SelectedRod", "Fishing Rod"),
    Callback = function(Value)
        getgenv().SelectedRod = Value
        SetConfig("SelectedRod", Value)
    end
})

getgenv().SelectedBait = GetConfig("SelectedBait", "Basic Bait")
Tabs.Farm:AddDropdown({
    Name = "Select Bait",
    Options = {"Basic Bait","Kelp Bait","Good Bait","Abyssal Bait","Frozen Bait","Epic Bait","Carnivore Bait"},
    Default = GetConfig("SelectedBait", "Basic Bait"),
    Callback = function(Value)
        getgenv().SelectedBait = Value
        SetConfig("SelectedBait", Value)
    end
})

Tabs.Farm:AddToggle({
    Name = "Auto Fishing",
    Default = GetConfig("AutoFishing", false),
    Callback = function(Value)
        getgenv().AutoFishing = Value
        SetConfig("AutoFishing", Value)
        if Value then
            task.spawn(function()
                while getgenv().AutoFishing do
                    task.wait(0.3)
                    pcall(function()
                        local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
                        local HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")
                        EnsureRodAndBait()
                        EquipRod()
                        local Rod = Character:FindFirstChild(getgenv().SelectedRod)
                        if Rod then
                            local state = Rod:GetAttribute("ServerState") or Rod:GetAttribute("State")
                            if state == "Biting" then CatchFish()
                            elseif state == "ReeledIn" or state == "Idle" or not state then CastLine() end
                        end
                    end)
                end
            end)
        end
    end
})

Tabs.Farm:AddSection("Volcano")

Tabs.Farm:AddToggle({
    Name = "Auto Claim Dojo Belt",
    Default = GetConfig("DojoClaimQuest", false),
    Callback = function(Value)
        getgenv().DojoClaimQuest = Value
        StopTween(Value)
        SetConfig("DojoClaimQuest", Value)
    end
})

local DojoQuestNpc = CFrame.new(5855.19629, 1208.32178, 872.713501, 0.606994748, -1.81058823e-09, -0.794705868, 5.72712722e-09, 1, 2.09605577e-09, 0.794705868, -5.82367621e-09, 0.606994748)

spawn(function()
    while wait() do
        if getgenv().DojoClaimQuest and World3 then
            pcall(function()
                topos(DojoQuestNpc)
                local distance = (DojoQuestNpc.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude
                if distance <= 5 then
                    game:GetService("ReplicatedStorage").Modules.Net["RF/InteractDragonQuest"]:InvokeServer({["NPC"] = "Dojo Trainer", ["Command"] = "ClaimQuest"})
                    task.wait()
                    game:GetService("ReplicatedStorage").Modules.Net["RF/InteractDragonQuest"]:InvokeServer({["NPC"] = "Dojo Trainer", ["Command"] = "RequestQuest"})
                end
            end)
        end
    end
end)

Tabs.Farm:AddToggle({
    Name = "Auto Claim Upgrade Dragon Talon",
    Default = GetConfig("DragonTalonUpgrade", false),
    Callback = function(Value)
        getgenv().DragonTalonUpgrade = Value
        StopTween(Value)
        SetConfig("DragonTalonUpgrade", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().DragonTalonUpgrade and World3 then
            local UzothNPC = CFrame.new(5661.89014, 1211.31909, 864.836731, 0.811413169, -1.36805838e-08, -0.584473014, 4.75227395e-08, 1, 4.25682458e-08, 0.584473014, -6.23161966e-08, 0.811413169)
            local distance = (UzothNPC.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude
            if distance > 5 then topos(UzothNPC)
            else game:GetService("ReplicatedStorage").Modules.Net["RF/InteractDragonQuest"]:InvokeServer({["NPC"] = "Uzoth", ["Command"] = "Upgrade"}) end
        end
    end
end)

Tabs.Farm:AddSection("Berry")

Tabs.Farm:AddToggle({
    Name = "Auto Collect Berry",
    Default = GetConfig("AutoCollectBerry", false),
    Callback = function(Value)
        getgenv().AutoCollectBerry = Value
        StopTween(Value)
        SetConfig("AutoCollectBerry", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().AutoCollectBerry then
            local Player = Players.LocalPlayer
            local Character = Player.Character or Player.CharacterAdded:Wait()
            local Position = Character:GetPivot().Position
            local CollectionService = game:GetService("CollectionService")
            local BerryBushes = CollectionService:GetTagged("BerryBush")
            local Distance, Nearest, BerryName = math.huge, nil, nil
            for i = 1, #BerryBushes do
                local Bush = BerryBushes[i]
                for AttributeName, Berry in pairs(Bush:GetAttributes()) do
                    local Magnitude = (Bush.Parent:GetPivot().Position - Position).Magnitude
                    if Magnitude < Distance then Distance, Nearest, BerryName = Magnitude, Bush, Berry end
                end
            end
            if not Nearest and getgenv().AutoHopBerry then Hop() end
            if Nearest then
                local BushPosition = Nearest.Parent:GetPivot().Position
                if (BushPosition - Position).Magnitude > 5 then topos(CFrame.new(BushPosition)) end
                for _, Berry in pairs(Nearest:GetChildren()) do
                    if Berry:FindFirstChild("ProximityPrompt") then
                        topos(Berry.WorldPivot)
                        fireproximityprompt(Berry.ProximityPrompt, math.huge)
                    end
                end
            end
        end
    end
end)

Tabs.Farm:AddToggle({
    Name = "Hop Find Berry",
    Default = GetConfig("AutoHopBerry", false),
    Callback = function(Value)
        getgenv().AutoHopBerry = Value
        SetConfig("AutoHopBerry", Value)
    end
})

Tabs.Farm:AddSection("Mastery")

getgenv().AutoMethodMastery = GetConfig("AutoMethodMastery", "Cake")
Tabs.Farm:AddDropdown({
    Name = "Select Method Mastery",
    Options = {"Cake","Bone"},
    Default = GetConfig("AutoMethodMastery", "Cake"),
    Callback = function(Value)
        getgenv().AutoMethodMastery = Value
        SetConfig("AutoMethodMastery", Value)
    end
})

getgenv().MasteryHealth = GetConfig("MasteryHealth", 60)
Tabs.Farm:AddSlider({
    Name = "Health %",
    Min = 0,
    Max = 100,
    Default = GetConfig("MasteryHealth", 60),
    Callback = function(Value)
        getgenv().MasteryHealth = Value
        SetConfig("MasteryHealth", Value)
    end
})

Tabs.Farm:AddToggle({
    Name = "Auto Farm Mastery Fruit",
    Default = GetConfig("AutoFarmMasteryFruit", false),
    Callback = function(Value)
        getgenv().AutoFarmMasteryFruit = Value
        StopTween(Value)
        SetConfig("AutoFarmMasteryFruit", Value)
    end
})

spawn(function()
    local RunService = game:GetService("RunService")
    local player = game.Players.LocalPlayer
    local playerGui = player:WaitForChild("PlayerGui")
    local notifications = playerGui:WaitForChild("Notifications")
    RunService.RenderStepped:Connect(function()
        pcall(function()
            if getgenv().AutoFarmMasteryFruit or getgenv().AutoFarmMasteryFruitM1 or getgenv().AutoFarmMasteryGun or getgenv().AutoFarmMasteryAllSword then
                for _, v in pairs(notifications:GetChildren()) do
                    if v.Name == "NotificationTemplate" then
                        local textObject = v:FindFirstChildOfClass("TextLabel")
                        if textObject and string.find(textObject.Text, "Skill locked!") then v:Destroy() end
                    end
                end
            end
        end)
    end)
end)

spawn(function()
    while wait() do
        if getgenv().AutoFarmMasteryFruit then
            pcall(function()
                if getgenv().AutoMethodMastery == "Cake" then
                    local mobNames = {"Cookie Crafter","Cake Guard","Baking Staff","Head Baker"}
                    local v = GetConnectionEnemies(mobNames)
                    if v then
                        HealthM = v.Humanoid.MaxHealth * getgenv().MasteryHealth / 100
                        repeat task.wait() MousePos = v.HumanoidRootPart.Position Attack.Mas(v, getgenv().AutoFarmMasteryFruit, mobNames)
                        until getgenv().AutoFarmMasteryFruit == false or v.Humanoid.Health <= 0 or not v.Parent
                    else topos(CFrame.new(-1943.676513671875, 251.5095672607422, -12337.880859375)) end
                elseif getgenv().AutoMethodMastery == "Bone" then
                    local mobNames = {"Reborn Skeleton","Living Zombie","Demonic Soul","Posessed Mummy"}
                    local v = GetConnectionEnemies(mobNames)
                    if v then
                        HealthM = v.Humanoid.MaxHealth * getgenv().MasteryHealth / 100
                        repeat task.wait() MousePos = v.HumanoidRootPart.Position Attack.Mas(v, getgenv().AutoFarmMasteryFruit, mobNames)
                        until getgenv().AutoFarmMasteryFruit == false or v.Humanoid.Health <= 0 or not v.Parent
                    else topos(CFrame.new(-9503.70215, 172.538528, 6042.53125, -0.995873988, -6.34736264e-09, 0.0907468647, -3.20872462e-09, 1, 3.47326292e-08, -0.0907468647, 3.4298143e-08, -0.995873988)) end
                end
            end)
        end
    end
end)

Tabs.Farm:AddToggle({
    Name = "Auto Farm Mastery Fruits M1",
    Default = GetConfig("AutoFarmMasteryFruitM1", false),
    Callback = function(Value)
        getgenv().AutoFarmMasteryFruitM1 = Value
        StopTween(Value)
        SetConfig("AutoFarmMasteryFruitM1", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().AutoFarmMasteryFruitM1 then
            pcall(function()
                if getgenv().AutoMethodMastery == "Cake" then
                    local mobNames = {"Cookie Crafter","Cake Guard","Baking Staff","Head Baker"}
                    local v = GetConnectionEnemies(mobNames)
                    if v then
                        HealthM = v.Humanoid.MaxHealth * getgenv().MasteryHealth / 100
                        weaponSc("Blox Fruit")
                        if not v:GetAttribute("Locked") then
                            v:SetAttribute("Locked", v.HumanoidRootPart.CFrame)
                        end
                        repeat
                            task.wait()
                            MousePos = v.HumanoidRootPart.Position
                            PosMon = v:GetAttribute("Locked").Position
                            BringEnemy(mobNames)
                            topos(v.HumanoidRootPart.CFrame * CFrame.new(0, 10, 0) * CFrame.Angles(0, math.rad(90), 0))
                        until getgenv().AutoFarmMasteryFruitM1 == false or v.Humanoid.Health <= 0 or not v.Parent
                    else topos(CFrame.new(-1943.676513671875, 251.5095672607422, -12337.880859375)) end
                elseif getgenv().AutoMethodMastery == "Bone" then
                    local mobNames = {"Reborn Skeleton","Living Zombie","Demonic Soul","Posessed Mummy"}
                    local v = GetConnectionEnemies(mobNames)
                    if v then
                        HealthM = v.Humanoid.MaxHealth * getgenv().MasteryHealth / 100
                        weaponSc("Blox Fruit")
                        if not v:GetAttribute("Locked") then
                            v:SetAttribute("Locked", v.HumanoidRootPart.CFrame)
                        end
                        repeat
                            task.wait()
                            MousePos = v.HumanoidRootPart.Position
                            PosMon = v:GetAttribute("Locked").Position
                            BringEnemy(mobNames)
                            topos(v.HumanoidRootPart.CFrame * CFrame.new(0, 10, 0) * CFrame.Angles(0, math.rad(90), 0))
                        until getgenv().AutoFarmMasteryFruitM1 == false or v.Humanoid.Health <= 0 or not v.Parent
                    else topos(CFrame.new(-9503.70215, 172.538528, 6042.53125, -0.995873988, -6.34736264e-09, 0.0907468647, -3.20872462e-09, 1, 3.47326292e-08, -0.0907468647, 3.4298143e-08, -0.995873988)) end
                end
            end)
        end
    end
end)

Tabs.Farm:AddToggle({
    Name = "Auto Farm Mastery Gun",
    Default = GetConfig("AutoFarmMasteryGun", false),
    Callback = function(Value)
        getgenv().AutoFarmMasteryGun = Value
        StopTween(Value)
        SetConfig("AutoFarmMasteryGun", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().AutoFarmMasteryGun then
            pcall(function()
                if getgenv().AutoMethodMastery == "Cake" then
                    local mobNames = {"Cookie Crafter","Cake Guard","Baking Staff","Head Baker"}
                    local v = GetConnectionEnemies(mobNames)
                    if v then
                        HealthM = v.Humanoid.MaxHealth * getgenv().MasteryHealth / 100
                        repeat task.wait() MousePos = v.HumanoidRootPart.Position Attack.Masgun(v, getgenv().AutoFarmMasteryGun, mobNames)
                        until getgenv().AutoFarmMasteryGun == false or v.Humanoid.Health <= 0 or not v.Parent
                    else topos(CFrame.new(-1943.6765, 251.5096, -12337.8809)) end
                elseif getgenv().AutoMethodMastery == "Bone" then
                    local mobNames = {"Reborn Skeleton","Living Zombie","Demonic Soul","Posessed Mummy"}
                    local v = GetConnectionEnemies(mobNames)
                    if v then
                        HealthM = v.Humanoid.Health * getgenv().MasteryHealth / 100
                        repeat task.wait() MousePos = v.HumanoidRootPart.Position Attack.Masgun(v, getgenv().AutoFarmMasteryGun, mobNames)
                        until getgenv().AutoFarmMasteryGun == false or v.Humanoid.Health <= 0 or not v.Parent
                    else topos(CFrame.new(-9503.70215, 172.538528, 6042.53125, -0.995873988, -6.34736264e-09, 0.0907468647, -3.20872462e-09, 1, 3.47326292e-08, -0.0907468647, 3.4298143e-08, -0.995873988)) end
                end
            end)
        end
    end
end)

Tabs.Farm:AddToggle({
    Name = "Auto Farm Mastery All Sword",
    Default = GetConfig("AutoFarmMasteryAllSword", false),
    Callback = function(Value)
        getgenv().AutoFarmMasteryAllSword = Value
        StopTween(Value)
        SetConfig("AutoFarmMasteryAllSword", Value)
    end
})

local replicated = game:GetService("ReplicatedStorage")
spawn(function()
    while wait() do
        pcall(function()
            if getgenv().AutoFarmMasteryAllSword then
                if getgenv().AutoMethodMastery == "Cake" then
                    local mobNames = {"Cookie Crafter","Cake Guard","Baking Staff","Head Baker"}
                    for _, v in next, replicated.Remotes.CommF_:InvokeServer("getInventory") do
                        if type(v) == "table" and v.Type == "Sword" then
                            SwordName = v.Name
                            if tonumber(v.Mastery) >= 1 or tonumber(v.Mastery) <= 599 then
                                local enemy = GetConnectionEnemies(mobNames)
                                if GetBP(SwordName) then
                                    if enemy then
                                        repeat task.wait() Attack.Sword(enemy, getgenv().AutoFarmMasteryAllSword, mobNames)
                                        until getgenv().AutoFarmMasteryAllSword == false or not enemy.Parent or enemy.Humanoid.Health <= 0
                                    else topos(CFrame.new(-1943.6765, 251.5096, -12337.8809)) end
                                else replicated.Remotes.CommF_:InvokeServer("LoadItem", SwordName) end
                            elseif tonumber(v.Mastery) >= 600 then
                                if not GetBP(SwordName) then replicated.Remotes.CommF_:InvokeServer("LoadItem", SwordName) end
                            end
                            break
                        end
                    end
                elseif getgenv().AutoMethodMastery == "Bone" then
                    local mobNames = {"Reborn Skeleton","Living Zombie","Demonic Soul","Posessed Mummy"}
                    for _, v in next, replicated.Remotes.CommF_:InvokeServer("getInventory") do
                        if type(v) == "table" and v.Type == "Sword" then
                            SwordName = v.Name
                            if tonumber(v.Mastery) >= 1 or tonumber(v.Mastery) <= 599 then
                                local enemy = GetConnectionEnemies(mobNames)
                                if GetBP(SwordName) then
                                    if enemy then
                                        repeat task.wait() Attack.Sword(enemy, getgenv().AutoFarmMasteryAllSword, mobNames)
                                        until getgenv().AutoFarmMasteryAllSword == false or not enemy.Parent or enemy.Humanoid.Health <= 0
                                    else topos(CFrame.new(-9495.6807, 453.5862, 5977.3486)) end
                                else replicated.Remotes.CommF_:InvokeServer("LoadItem", SwordName) end
                            elseif tonumber(v.Mastery) >= 600 then
                                if not GetBP(SwordName) then replicated.Remotes.CommF_:InvokeServer("LoadItem", SwordName) end
                            end
                            break
                        end
                    end
                end
            end
        end)
    end
end)

Tabs.Setting:AddSection("Setting")

getgenv().SelectedLanguage = GetConfig("SelectedLanguage", getgenv().SelectedLanguage)
Tabs.Setting:AddDropdown({
    Name = "Language",
    Options = GetLanguageList(),
    Default = getgenv().SelectedLanguage,
    Callback = function(Value)
        getgenv().SelectedLanguage = Value
        SetConfig("SelectedLanguage", Value)
    end
})

Tabs.Setting:AddButton({
    Name = "Auto Translate",
    Callback = function()
        local ok = LoadTranslateDict(getgenv().SelectedLanguage)
        if ok then
            Window:Notify({
                Title = "Auto Translate",
                Content = "Loaded language: " .. tostring(getgenv().SelectedLanguage) .. ". Rejoin/re-execute the script to fully apply it to the UI.",
                Image = getgenv().LDZ_UIAvatar or "rbxassetid://91483325297462",
                Duration = 6
            })
        else
            Window:Notify({
                Title = "Auto Translate",
                Content = "Failed to load translation for: " .. tostring(getgenv().SelectedLanguage),
                Image = getgenv().LDZ_UIAvatar or "rbxassetid://91483325297462",
                Duration = 6
            })
        end
    end
})

getgenv().SelectWP = GetConfig("SelectWP", "Melee")
Tabs.Setting:AddDropdown({
    Name = "Select Weapon",
    Options = {"Melee", "Sword", "Blox Fruit"},
    Default = GetConfig("SelectWP", "Melee"),
    Callback = function(Value)
        getgenv().SelectWP = Value
        SetConfig("SelectWP", Value)
    end
})

spawn(function()
    while wait() do
        pcall(function()
            if getgenv().SelectWP == "Melee" then
                for _, v in pairs(plr.Backpack:GetChildren()) do
                    if v:IsA("Tool") and v.ToolTip == "Melee" then getgenv().SelectWeapon = v.Name end
                end
            elseif getgenv().SelectWP == "Sword" then
                for _, v in pairs(plr.Backpack:GetChildren()) do
                    if v:IsA("Tool") and v.ToolTip == "Sword" then getgenv().SelectWeapon = v.Name end
                end
            elseif getgenv().SelectWP == "Blox Fruit" then
                for _, v in pairs(plr.Backpack:GetChildren()) do
                    if v:IsA("Tool") and v.ToolTip == "Blox Fruit" then getgenv().SelectWeapon = v.Name end
                end
            end
        end)
    end
end)

getgenv().AutoHakiBuso = GetConfig("AutoHakiBuso", true)
Tabs.Setting:AddToggle({
    Name = "Auto Turn On Buso",
    Default = GetConfig("AutoHakiBuso", true),
    Callback = function(Value)
        getgenv().AutoHakiBuso = Value
        SetConfig("AutoHakiBuso", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().AutoHakiBuso then
            if not game.Players.LocalPlayer.Character:FindFirstChild("HasBuso") then
                game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("Buso")
            end
        end
    end
end)

Tabs.Setting:AddToggle({
    Name = "Auto Turn On Race V4",
    Default = GetConfig("AutoTurnOnV4", false),
    Callback = function(Value)
        getgenv().AutoTurnOnV4 = Value
        SetConfig("AutoTurnOnV4", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().AutoTurnOnV4 then
            local character = game.Players.LocalPlayer.Character
            if character:FindFirstChild("RaceEnergy") and character.RaceEnergy.Value >= 1 and not character.RaceTransformed.Value then
                local be = game:GetService("VirtualInputManager")
                be:SendKeyEvent(true, "Y", false, game)
                task.wait()
                be:SendKeyEvent(false, "Y", false, game)
            end
        end
    end
end)

Tabs.Setting:AddToggle({
    Name = "Auto Turn On Race V3",
    Default = GetConfig("AutoTurnOnV3", false),
    Callback = function(Value)
        getgenv().AutoTurnOnV3 = Value
        SetConfig("AutoTurnOnV3", Value)
    end
})

spawn(function()
    pcall(function()
        while wait() do
            if getgenv().AutoTurnOnV3 then
                game:GetService("ReplicatedStorage").Remotes.CommE:FireServer("ActivateAbility")
            end
        end
    end)
end)

getgenv().AntiAFK = GetConfig("AntiAFK", true)
do
    local vu = game:GetService("VirtualUser")
    repeat task.wait() until game:IsLoaded()
    getgenv().AFKConnection = game:GetService("Players").LocalPlayer.Idled:Connect(function()
        vu:Button2Down(Vector2.new(0,0), workspace.CurrentCamera.CFrame)
        task.wait(1)
        vu:Button2Up(Vector2.new(0,0), workspace.CurrentCamera.CFrame)
    end)
end
Tabs.Setting:AddToggle({
    Name = "Anti AFK",
    Default = GetConfig("AntiAFK", true),
    Callback = function(Value)
        getgenv().AntiAFK = Value
        SetConfig("AntiAFK", Value)
        if Value and not getgenv().AFKConnection then
            local vu = game:GetService("VirtualUser")
            repeat task.wait() until game:IsLoaded()
            getgenv().AFKConnection = game:GetService("Players").LocalPlayer.Idled:Connect(function()
                vu:Button2Down(Vector2.new(0,0), workspace.CurrentCamera.CFrame)
                task.wait(1)
                vu:Button2Up(Vector2.new(0,0), workspace.CurrentCamera.CFrame)
            end)
        elseif not Value and getgenv().AFKConnection then
            getgenv().AFKConnection:Disconnect()
            getgenv().AFKConnection = nil
        end
    end
})

Tabs.Setting:AddToggle({
    Name = "Auto Load Script After Teleport",
    Default = GetConfig("AutoLoad", false),
    Callback = function(Value)
        getgenv().AutoLoad = Value
        SetConfig("AutoLoad", Value)
    end
})

Tabs.Setting:AddToggle({
    Name = "Remove Hit Effect",
    Default = GetConfig("DistroyHit", false),
    Callback = function(Value)
        getgenv().DistroyHit = Value
        SetConfig("DistroyHit", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().DistroyHit then
            pcall(function()
                local __Effect = {"SlashHit", "CurvedRing", "SwordSlash", "SlashTail"}
                for _, x in pairs(workspace["_WorldOrigin"]:GetChildren()) do
                    if table.find(__Effect, x.Name) then x:Destroy() end
                end
            end)
        end
    end
end)

Tabs.Setting:AddToggle({
    Name = "Auto Spin Position",
    Default = GetConfig("RandomCFrame", false),
    Callback = function(Value)
        RandomCFrame = Value
        SetConfig("RandomCFrame", Value)
    end
})

Tabs.Setting:AddToggle({
    Name = "Teleport Y if low Health",
    Default = GetConfig("SafeMode", false),
    Callback = function(Value)
        getgenv().SafeMode = Value
        SetConfig("SafeMode", Value)
    end
})

spawn(function()
    while wait() do
        pcall(function()
            if getgenv().SafeMode then
                local CharacterPlayer = game.Players.LocalPlayer.Character
                if CharacterPlayer and CharacterPlayer:FindFirstChild("Humanoid") and CharacterPlayer:FindFirstChild("HumanoidRootPart") then
                    local HealthMinPlayer = CharacterPlayer.Humanoid.MaxHealth * (getgenv().Safe / 100)
                    if CharacterPlayer.Humanoid.Health <= HealthMinPlayer then
                        while getgenv().SafeMode and CharacterPlayer.Humanoid.Health <= HealthMinPlayer do
                            task.wait()
                            CharacterPlayer.HumanoidRootPart.CFrame = CharacterPlayer.HumanoidRootPart.CFrame + Vector3.new(0, getgenv().PosYSafeHealth or 15, 0)
                        end
                    end
                end
            end
        end)
    end
end)

Tabs.Setting:AddTextBox({
    Name = "Health % Threshold",
    Placeholder = "input",
    Callback = function(Value)
        getgenv().Safe = tonumber(Value)
    end
})

getgenv().PosYSafeHealth = GetConfig("PosYSafeHealth", 100)
Tabs.Setting:AddSlider({
    Name = "Distance Teleport Y",
    Min = -100,
    Max = 1000,
    Default = GetConfig("PosYSafeHealth", 100),
    Callback = function(Value)
        getgenv().PosYSafeHealth = Value
        SetConfig("PosYSafeHealth", Value)
    end
})

Tabs.Setting:AddToggle({
    Name = "Auto Set Spawn Point",
    Default = GetConfig("SetSpawn", false),
    Callback = function(Value)
        getgenv().Set = Value
        SetConfig("SetSpawn", Value)
        if Value then
            pcall(function()
                game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("SetSpawnPoint")
            end)
        end
    end
})

HopDelay = GetConfig("HopDelay", 1)
Tabs.Setting:AddSlider({
    Name = "Time Hop Server",
    Min = 1,
    Max = 30,
    Default = GetConfig("HopDelay", 1),
    Callback = function(Value)
        HopDelay = Value
        SetConfig("HopDelay", Value)
    end
})

getgenv().BringMob = GetConfig("BringMob", true)
Tabs.Setting:AddToggle({
    Name = "Bring Mob",
    Default = GetConfig("BringMob", true),
    Callback = function(Value)
        getgenv().BringMob = Value
        SetConfig("BringMob", Value)
    end
})

getgenv().HopServerAdmin = GetConfig("HopServerAdmin", true)
Tabs.Setting:AddToggle({
    Name = "Auto Anti - Admin Join Server",
    Default = GetConfig("HopServerAdmin", true),
    Callback = function(Value)
        getgenv().HopServerAdmin = Value
        SetConfig("HopServerAdmin", Value)
    end
})

spawn(function()
    while wait() do
        pcall(function()
            if getgenv().HopServerAdmin then
                for _, v in pairs(game.Players:GetPlayers()) do
                    local blacklist = {
                        "red_game43","rip_indra","Axiore","Polkster","wenlocktoad",
                        "Daigrock","toilamvidamme","oofficialnoobie","Uzoth","Azarth",
                        "arlthmetic","Death_King","Lunoven","TheGreateAced","rip_fud",
                        "drip_mama","layandikit12","Hingoi"
                    }
                    if table.find(blacklist, v.Name) then Hop() end
                end
            end
        end)
    end
end)

Tabs.Setting:AddToggle({
    Name = "Remove Fog",
    Callback = function()
        local Lighting = game:GetService("Lighting")
        local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
        if atmosphere then atmosphere:Destroy() end
    end
})

Tabs.Setting:AddTextBox({
    Name = "Job ID",
    Placeholder = "Job ID",
    Callback = function(Value)
        getgenv().Job = Value
    end
})

Tabs.Setting:AddButton({
    Name = "Join Server",
    Callback = function()
        if getgenv().Job and getgenv().Job ~= "" then
            pcall(function()
                game:GetService("ReplicatedStorage"):WaitForChild("__ServerBrowser"):InvokeServer("teleport", getgenv().Job)
            end)
        end
    end
})

Tabs.Setting:AddButton({
    Name = "Rejoin Server",
    Callback = function()
        local currentJobId = game.JobId
        pcall(function()
            game:GetService("ReplicatedStorage").__ServerBrowser:InvokeServer("teleport", currentJobId)
        end)
    end
})

Tabs.Setting:AddButton({
    Name = "Hop Server",
    Callback = function()
        Hop()
    end
})

local _antiKickConn = nil
Tabs.Setting:AddToggle({
    Name = "Auto Anti Kick Rejoin Server",
    Description = "Automatically rejoins the current server when a kick/disconnect prompt appears.",
    Default = GetConfig("ToggleAntiKickRejoin", true),
    Callback = function(Value)
        SetConfig("ToggleAntiKickRejoin", Value)
        if Value then
            if _antiKickConn then _antiKickConn:Disconnect() end
            _antiKickConn = game:GetService("CoreGui").RobloxPromptGui.promptOverlay.ChildAdded:Connect(function(child)
                if child.Name == 'ErrorPrompt' and child:FindFirstChild('MessageArea') and child.MessageArea:FindFirstChild("ErrorFrame") then
                    pcall(function()
                        game:GetService("ReplicatedStorage"):WaitForChild("__ServerBrowser"):InvokeServer("teleport", game.JobId)
                    end)
                end
            end)
        else
            if _antiKickConn then
                _antiKickConn:Disconnect()
                _antiKickConn = nil
            end
        end
    end
})

local StackSection = Tabs.Stack:AddSection("Stack Farm")

getgenv().GetMode = GetConfig("GetMode", "Superhuman")
Tabs.Stack:AddDropdown({
    Name = "Select Melee",
    Options = {"Superhuman","DeathStep","Sharkman Karate","Electric Claw","Dragon Talon","GodHuman"},
    Default = GetConfig("GetMode", "Superhuman"),
    Callback = function(Value)
        getgenv().GetMode = Value
        SetConfig("GetMode", Value)
    end
})

local plr = game.Players.LocalPlayer
local replicated = game:GetService("ReplicatedStorage")
spawn(function()
    while wait() do
        pcall(function()
            if getgenv().GetMode == "Superhuman" and getgenv().AutoGetMelee and World2 then
                local M_Beli = plr.Data.Beli.Value
                local M_Frag = plr.Data.Fragments.Value
                if plr:FindFirstChild("WeaponAssetCache") then
                    if not GetBP("Superhuman") then
                        if not GetBP("Black Leg") then
                            if (M_Beli >= 150000) then BuyMeleeTween("BlackLeg", FindNPC("Dark Step Teacher")) end
                        elseif GetBP("Black Leg") and GetBP("Black Leg").Level.Value < 299 then
                            getgenv().FarmMode = "Level Farm" getgenv().AutoFarm = true
                        elseif GetBP("Black Leg") and GetBP("Black Leg").Level.Value >= 300 then
                            getgenv().FarmMode = "Level Farm" getgenv().AutoFarm = false
                        end
                        if not GetBP("Electro") then
                            if (M_Beli >= 500000) then BuyMeleeTween("Electro", FindNPC("Mad Scientist")) end
                        elseif GetBP("Electro") and GetBP("Electro").Level.Value < 299 then
                            getgenv().FarmMode = "Level Farm" getgenv().AutoFarm = true
                        elseif GetBP("Electro") and GetBP("Electro").Level.Value >= 300 then
                            getgenv().FarmMode = "Level Farm" getgenv().AutoFarm = false
                        end
                        if not GetBP("Fishman Karate") then
                            if (M_Beli >= 750000) then BuyMeleeTween("FishmanKarate", FindNPC("Water Kung-fu Teacher")) end
                        elseif GetBP("Fishman Karate") and GetBP("Fishman Karate").Level.Value < 299 then
                            getgenv().FarmMode = "Level Farm" getgenv().AutoFarm = true
                        elseif GetBP("Fishman Karate") and GetBP("Fishman Karate").Level.Value >= 300 then
                            getgenv().FarmMode = "Level Farm" getgenv().AutoFarm = false
                        end
                        if not GetBP("Dragon Claw") then
                            if (M_Frag >= 1500) then BuyMeleeTween("DragonClaw", FindNPC("Sabi"), true) end
                        elseif GetBP("Dragon Claw") and GetBP("Dragon Claw").Level.Value < 299 then
                            getgenv().FarmMode = "Level Farm" getgenv().AutoFarm = true
                        elseif GetBP("Dragon Claw") and GetBP("Dragon Claw").Level.Value >= 300 then
                            getgenv().FarmMode = "Level Farm" getgenv().AutoFarm = false
                        end
                        BuyMeleeTween("Superhuman", FindNPC("Martial Arts Master"))
                    end
                end
            end
        end)
    end
end)

local Root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
spawn(function()
    while wait() do
        if getgenv().GetMode == "DeathStep" and getgenv().AutoGetMelee and World2 then
            pcall(function()
                if plr:FindFirstChild("WeaponAssetCache") then
                    if not GetBP("Death Step") then
                        if not GetBP("Black Leg") then
                            BuyMeleeTween("BlackLeg", FindNPC("Dark Step Teacher"))
                        end
                        if GetBP("Black Leg") and GetBP("Black Leg").Level.Value >= 400 then
                            BuyMeleeTween("DeathStep", FindNPC("Phoeyu, the Reformed"))
                            getgenv().FarmMode = "Level Farm" getgenv().AutoFarm = false
                        elseif GetBP("Black Leg") and GetBP("Black Leg").Level.Value < 399 then
                            getgenv().FarmMode = "Level Farm" getgenv().AutoFarm = true
                        end
                        if GetBP("Black Leg") or GetBP("Black Leg").Level.Value >= 400 then
                            if workspace.Map.IceCastle.Hall.LibraryDoor.PhoeyuDoor.Transparency == 0 then
                                if GetBP("Library Key") then
                                    repeat task.wait()
                                        topos(CFrame.new(6371.2001953125, 296.63433837890625, -6841.18115234375))
                                    until not getgenv().AutoGetMelee or (Root.Position == CFrame.new(6371.2001953125, 296.63433837890625, -6841.18115234375).Position)
                                    if (Root.CFrame == CFrame.new(6371.2001953125, 296.63433837890625, -6841.18115234375)) then
                                        replicated.Remotes.CommF_:InvokeServer("BuyDeathStep")
                                    end
                                elseif not GetBP("Library Key") then
                                    local v = GetConnectionEnemies("Awakened Ice Admiral")
                                    if v then
                                        repeat task.wait() Attack.Kill(v, getgenv().AutoGetMelee)
                                        until not v.Parent or v.Humanoid.Health <= 0 or getgenv().AutoGetMelee == false or GetBP("Library Key") or GetBP("Death Step")
                                    else
                                        topos(CFrame.new(5668.9780273438, 28.519989013672, -6483.3520507813))
                                    end
                                end
                            end
                        end
                    end
                end
            end)
        end
    end
end)

spawn(function()
    while wait() do
        if getgenv().GetMode == "Sharkman Karate" and getgenv().AutoGetMelee and World2 then
            pcall(function()
                if plr:FindFirstChild("WeaponAssetCache") then
                    if not GetBP("Sharkman Karate") then
                        if not GetBP("Fishman Karate") then
                            BuyMeleeTween("FishmanKarate", FindNPC("Water Kung-fu Teacher"))
                        end
                        if GetBP("Fishman Karate") and GetBP("Fishman Karate").Level.Value >= 400 then
                            BuyMeleeTween("SharkmanKarate", FindNPC("Sharkman Teacher"))
                            getgenv().FarmMode = "Level Farm" getgenv().AutoFarm = false
                        elseif GetBP("Fishman Karate") and GetBP("Fishman Karate").Level.Value < 399 then
                            getgenv().FarmMode = "Level Farm" getgenv().AutoFarm = true
                        end
                        if GetBP("Fishman Karate") or GetBP("Fishman Karate").Level.Value >= 400 then
                            if GetBP("Water Key") then
                                if string.find(replicated.Remotes.CommF_:InvokeServer("BuySharkmanKarate"), "keys") then
                                    if GetBP("Water Key") then
                                        repeat task.wait()
                                            topos(CFrame.new(-2604.6958, 239.432526, -10315.1982,0.0425701365, 0, -0.999093413,0, 1, 0,0.999093413, 0, 0.0425701365))
                                        until not getgenv().AutoGetMelee or (Root.Position == CFrame.new(-2604.6958, 239.432526, -10315.1982,0.0425701365, 0, -0.999093413,0, 1, 0,0.999093413, 0, 0.0425701365).Position)
                                        replicated.Remotes.CommF_:InvokeServer("BuySharkmanKarate")
                                    end
                                end
                            elseif not GetBP("Water Key") then
                                local v = GetConnectionEnemies("Tide Keeper")
                                if v then
                                    repeat task.wait() Attack.Kill(v, getgenv().AutoGetMelee)
                                    until not v.Parent or v.Humanoid.Health <= 0 or getgenv().AutoGetMelee == false or GetBP("Water Key") or GetBP("Sharkman Karate")
                                else
                                    topos(CFrame.new(-3053.9814453125, 237.18954467773, -10145.0390625))
                                end
                            end
                        end
                    end
                end
            end)
        end
    end
end)

spawn(function()
    while wait() do
        if getgenv().GetMode == "Electric Claw" and getgenv().AutoGetMelee and World3 then
            pcall(function()
                if plr:FindFirstChild("WeaponAssetCache") then
                    if not GetBP("Electro") then
                        BuyMeleeTween("Electro", FindNPC("Mad Scientist"))
                    end
                    if GetBP("Electro") and GetBP("Electro").Level.Value >= 400 then
                        if replicated.Remotes.CommF_:InvokeServer("BuyElectricClaw", "Start") == nil then
                            topos(CFrame.new(-12548, 337, -7481))
                        end
                        BuyMeleeTween("ElectricClaw", FindNPC("Previous Hero"))
                    elseif GetBP("Electro") and GetBP("Electro").Level.Value < 400 then
                        repeat
                            getgenv().FarmMode = "Farm Bones" getgenv().AutoFarm = true task.wait()
                        until not getgenv().AutoGetMelee or GetBP("Electric Claw")
                        getgenv().FarmMode = "Farm Bones" getgenv().AutoFarm = false
                    end
                end
            end)
        end
    end
end)

spawn(function()
    while wait() do
        if getgenv().GetMode == "Dragon Talon" and getgenv().AutoGetMelee and World3 then
            pcall(function()
                if plr:FindFirstChild("WeaponAssetCache") then
                    if not GetBP("Dragon Claw") then
                        BuyMeleeTween("DragonClaw", FindNPC("Sabi"), true)
                    end
                    if GetBP("Dragon Claw") and GetBP("Dragon Claw").Level.Value >= 400 then
                        replicated.Remotes.CommF_:InvokeServer("Bones", "Buy", 1, 1)
                        BuyMeleeTween("DragonTalon", FindNPC("Uzoth"))
                    elseif GetBP("Dragon Claw") and GetBP("Dragon Claw").Level.Value < 400 then
                        repeat
                            getgenv().FarmMode = "Farm Bones" getgenv().AutoFarm = true task.wait()
                        until not getgenv().AutoGetMelee or GetBP("Dragon Talon")
                        getgenv().FarmMode = "Farm Bones" getgenv().AutoFarm = false
                    end
                end
            end)
        end
    end
end)

local Lv = plr.Data.Level.Value
spawn(function()
    while wait() do
        pcall(function()
            if getgenv().GetMode == "GodHuman" and getgenv().AutoGetMelee and World3 then
                local result = replicated.Remotes.CommF_:InvokeServer("BuyGodhuman", true)
                if result == "Bring me 20 Fish Tails, 20 Magma Ore, 10 Dragon Scales and 10 Mystic Droplets." then
                    if GetM("Dragon Scale") == false or GetM("Dragon Scale") < 10 then
                        if World3 then Lv = 1575 getgenv().FarmMode = "Level Farm" getgenv().AutoFarm = true
                        else replicated.Remotes.CommF_:InvokeServer("TravelZou") end
                    elseif GetM("Fish Tail") == false or GetM("Fish Tail") < 20 then
                        if World3 then Lv = 1775 getgenv().FarmMode = "Level Farm" getgenv().AutoFarm = true
                        else replicated.Remotes.CommF_:InvokeServer("TravelZou") end
                    elseif GetM("Mystic Droplet") == false or GetM("Mystic Droplet") < 10 then
                        if World2 then Lv = 1425 getgenv().FarmMode = "Level Farm" getgenv().AutoFarm = true
                        else replicated.Remotes.CommF_:InvokeServer("TravelDressrosa") end
                    elseif GetM("Magma Ore") == false or GetM("Magma Ore") < 20 then
                        if World2 then Lv = 1175 getgenv().FarmMode = "Level Farm" getgenv().AutoFarm = true
                        else replicated.Remotes.CommF_:InvokeServer("TravelDressrosa") end
                    end
                elseif result == 3 then
                    return nil
                else
                    BuyMeleeTween("Godhuman", FindNPC("Ancient Monk"))
                end
            end
        end)
    end
end)

Tabs.Stack:AddToggle({
    Name = "Auto Get Melee",
    Default = GetConfig("AutoGetMelee", false),
    Callback = function(Value)
        getgenv().AutoGetMelee = Value
        StopTween(Value)
        SetConfig("AutoGetMelee", Value)
    end
})

Tabs.Stack:AddToggle({
    Name = "Teleport To Fruit",
    Default = GetConfig("TeleportToFruit", false),
    Callback = function(Value)
        getgenv().TeleportToFruit = Value
        StopTween(Value)
        SetConfig("TeleportToFruit", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().TeleportToFruit then
            for i, v in pairs(game.Workspace:GetChildren()) do
                if string.find(v.Name, "Fruit") then topos(v.Handle.CFrame) end
            end
        end
    end
end)

Tabs.Stack:AddToggle({
    Name = "Teleport To Fruit [ Hop Server ]",
    Default = GetConfig("TeleportToFruitHop", false),
    Callback = function(Value)
        getgenv().TeleportToFruitHop = Value
        SetConfig("TeleportToFruitHop", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().TeleportToFruit and getgenv().TeleportToFruitHop then
            for i, v in pairs(game.Workspace:GetChildren()) do
                if string.find(v.Name, "Fruit") then
                    topos(v.Handle.CFrame)
                elseif not string.find(v.Name, "Fruit") then
                    wait(1) Hop()
                end
            end
        end
    end
end)

Tabs.Stack:AddToggle({
    Name = "Auto New World",
    Default = GetConfig("AutoNewWorld", false),
    Callback = function(Value)
        getgenv().AutoNewWorld = Value
        StopTween(Value)
        SetConfig("AutoNewWorld", Value)
    end
})

local Enemies = workspace:WaitForChild("Enemies")
spawn(function()
    while wait() do
        pcall(function()
            if getgenv().AutoNewWorld then
                if plr.Data.Level.Value >= 700 then
                    if workspace.Map.Ice.Door.CanCollide == true and workspace.Map.Ice.Door.Transparency == 0 then
                        replicated.Remotes.CommF_:InvokeServer("DressrosaQuestProgress", "Detective")
                        EquipWeapon("Key")
                        repeat task.wait()
                            topos(CFrame.new(1347.7124, 37.3751602, -1325.6488))
                        until not getgenv().AutoNewWorld or (Root.Position == CFrame.new(1347.7124, 37.3751602, -1325.6488).Position)
                    elseif workspace.Map.Ice.Door.CanCollide == false and workspace.Map.Ice.Door.Transparency == 1 then
                        if Enemies:FindFirstChild("Ice Admiral") then
                            for _, xz in pairs(Enemies:GetChildren()) do
                                if xz.Name == "Ice Admiral" and Attack.Alive(xz) then
                                    repeat task.wait() Attack.Kill(xz, getgenv().AutoNewWorld)
                                    until getgenv().AutoNewWorld == false or xz.Humanoid.Health <= 0
                                    replicated.Remotes.CommF_:InvokeServer("TravelDressrosa")
                                end
                            end
                        else
                            topos(CFrame.new(1347.7124, 37.3751602, -1325.6488))
                        end
                    else
                        replicated.Remotes.CommF_:InvokeServer("TravelDressrosa")
                    end
                end
            end
        end)
    end
end)

Tabs.Stack:AddToggle({
    Name = "Auto Third World",
    Default = GetConfig("AutoThirdSea", false),
    Callback = function(Value)
        getgenv().AutoThirdSea = Value
        StopTween(Value)
        SetConfig("AutoThirdSea", Value)
    end
})

local Root = plr.Character.HumanoidRootPart
spawn(function()
    while wait() do
        pcall(function()
            if getgenv().AutoThirdSea then
                if plr.Data.Level.Value >= 1500 then
                    if replicated.Remotes.CommF_:InvokeServer("BartiloQuestProgress","Bartilo") == 3 then
                        if replicated.Remotes.CommF_:InvokeServer("GetUnlockables").FlamingoAccess ~= nil then
                            replicated.Remotes.CommF_:InvokeServer("F_","TravelZou")
                            if replicated.Remotes.CommF_:InvokeServer("ZQuestProgress", "Check") == 0 then
                                local v = GetConnectionEnemies("rip_indra")
                                if v then
                                    repeat task.wait() Attack.Kill(v,getgenv().AutoThirdSea)
                                    until not getgenv().AutoThirdSea or not v.Parent or v.Humanoid.Health <= 0
                                    Check = 2
                                    repeat task.wait() replicated.Remotes.CommF_:InvokeServer("F_","TravelZou")
                                    until Check == 1
                                else
                                    replicated.Remotes.CommF_:InvokeServer("F_","ZQuestProgress","Check")
                                    wait(1)
                                    replicated.Remotes.CommF_:InvokeServer("F_","ZQuestProgress","Begin")
                                end
                            elseif replicated.Remotes.CommF_:InvokeServer("ZQuestProgress", "Check") == 1 then
                                replicated.Remotes.CommF_:InvokeServer("F_","TravelZou")
                            else
                                local v = GetConnectionEnemies("Don Swan")
                                if v then
                                    repeat task.wait() Attack.Kill(v,getgenv().AutoThirdSea)
                                    until not getgenv().AutoThirdSea or not v.Parent or v.Humanoid.Health <= 0
                                else
                                    repeat task.wait() topos(CFrame.new(2288.802, 15.1870775, 863.034607))
                                    until not getgenv().AutoThirdSea or (Root.Position == CFrame.new(2288.802, 15.1870775, 863.034607).Position)
                                    if Root.CFrame == CFrame.new(2288.802, 15.1870775, 863.034607) then
                                        topos(CFrame.new(2288.802, 15.1870775, 863.034607))
                                    end
                                end
                            end
                        else
                            if replicated.Remotes.CommF_:InvokeServer("GetUnlockables").FlamingoAccess == nil then
                                TabelDevilFruitStore = {}
                                TabelDevilFruitOpen = {}
                                for i,v in pairs(replicated.Remotes.CommF_:InvokeServer("getInventoryFruits")) do
                                    for i1,v1 in pairs(v) do
                                        if i1 == "Name" then table.insert(TabelDevilFruitStore,v1) end
                                    end
                                end
                                for i,v in next, replicated.Remotes.CommF_:InvokeServer("GetFruits") do
                                    if v.Price >= 1000000 then table.insert(TabelDevilFruitOpen,v.Name) end
                                end
                                for i,DevilFruitOpenDoor in pairs(TabelDevilFruitOpen) do
                                    for i1,DevilFruitStore in pairs(TabelDevilFruitStore) do
                                        if DevilFruitOpenDoor == DevilFruitStore and replicated.Remotes.CommF_:InvokeServer("GetUnlockables").FlamingoAccess == nil then
                                            if not plr.Backpack:FindFirstChild(DevilFruitStore) then
                                                replicated.Remotes.CommF_:InvokeServer("F_","LoadFruit",DevilFruitStore)
                                            else
                                                replicated.Remotes.CommF_:InvokeServer("F_","TalkTrevor","1")
                                                replicated.Remotes.CommF_:InvokeServer("F_","TalkTrevor","2")
                                                replicated.Remotes.CommF_:InvokeServer("F_","TalkTrevor","3")
                                            end
                                        end
                                    end
                                end
                                replicated.Remotes.CommF_:InvokeServer("F_","TalkTrevor","1")
                                replicated.Remotes.CommF_:InvokeServer("F_","TalkTrevor","2")
                                replicated.Remotes.CommF_:InvokeServer("F_","TalkTrevor","3")
                            end
                        end
                    else
                        if replicated.Remotes.CommF_:InvokeServer("BartiloQuestProgress","Bartilo") == 0 then
                            if string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "Swan Pirates")
                            and string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "50")
                            and plr.PlayerGui.Main.Quest.Visible == true then
                                local v = GetConnectionEnemies("Swan Pirate")
                                if v then
                                    pcall(function()
                                        repeat task.wait() Attack.Kill(v,getgenv().AutoThirdSea)
                                        until not v.Parent or v.Humanoid.Health <= 0 or getgenv().AutoThirdSea == false or plr.PlayerGui.Main.Quest.Visible == false
                                    end)
                                else
                                    topos(CFrame.new(1057.92761, 137.614319, 1242.08069))
                                end
                            else
                                topos(CFrame.new(-456.28952, 73.0200958, 299.895966))
                            end
                        elseif replicated.Remotes.CommF_:InvokeServer("BartiloQuestProgress","Bartilo") == 1 then
                            local v = GetConnectionEnemies("Jeremy")
                            if v then
                                repeat task.wait() Attack.Kill(v,getgenv().AutoThirdSea)
                                until not v.Parent or v.Humanoid.Health <= 0 or getgenv().AutoThirdSea == false
                            else
                                topos(CFrame.new(2099.88159, 448.931, 648.997375))
                            end
                        elseif replicated.Remotes.CommF_:InvokeServer("BartiloQuestProgress","Bartilo") == 2 then
                            repeat task.wait() topos(CFrame.new(-1836, 11, 1714))
                            until not getgenv().AutoThirdSea or (Root.Position == CFrame.new(-1836, 11, 1714).Position)
                            if Root.CFrame == CFrame.new(-1836, 11, 1714) then topos(CFrame.new(-1836, 11, 1714)) end
                            topos(CFrame.new(-1850.49329, 13.1789551, 1750.89685)) wait(1)
                            topos(CFrame.new(-1858.87305, 19.3777466, 1712.01807)) wait(1)
                            topos(CFrame.new(-1803.94324, 16.5789185, 1750.89685)) wait(1)
                            topos(CFrame.new(-1858.55835, 16.8604317, 1724.79541)) wait(1)
                            topos(CFrame.new(-1869.54224, 15.987854, 1681.00659)) wait(1)
                            topos(CFrame.new(-1800.0979, 16.4978027, 1684.52368)) wait(1)
                            topos(CFrame.new(-1819.26343, 14.795166, 1717.90625)) wait(1)
                            topos(CFrame.new(-1813.51843, 14.8604736, 1724.79541))
                        end
                    end
                end
            end
        end)
    end
end)

Tabs.Stack:AddToggle({
    Name = "Auto Bartilo",
    Default = GetConfig("AutoBartilo", false),
    Callback = function(Value)
        getgenv().AutoBartilo = Value
        StopTween(Value)
        SetConfig("AutoBartilo", Value)
    end
})

local Lv = plr.Data.Level.Value
spawn(function()
    while wait() do
        pcall(function()
            if getgenv().AutoBartilo and Lv >= 850 then
                local Qbart = plr.PlayerGui.Main.Quest
                if replicated.Remotes.CommF_:InvokeServer("BartiloQuestProgress", "Bartilo") == 0 then
                    if Qbart.Visible == true then
                        local v = GetConnectionEnemies("Swan Pirate")
                        if v then
                            local x = GetConnectionEnemies{"Swan Pirate", "Jeremy"}
                            if x then
                                repeat task.wait()
                                    if not string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "Swan Pirate") then
                                        replicated.Remotes.CommF_:InvokeServer("AbandonQuest")
                                    else
                                        Attack.Kill(x, getgenv().AutoBartilo)
                                    end
                                until getgenv().AutoBartilo == false or not x.Parent or x.Humanoid.Health <= 0 or Qbart.Visible == false or not x:FindFirstChild("HumanoidRootPart")
                            end
                        else
                            topos(CFrame.new(970.369446, 142.653198, 1217.3667,0.162079468, -4.85452638e-08, -0.986777723,1.03357589e-08, 1, -4.74980872e-08,0.986777723, -2.50063148e-09, 0.162079468))
                        end
                    else
                        repeat task.wait()
                            topos(CFrame.new(-461.533203, 72.3478546, 300.311096,0.050853312, 0, -0.998706102,0, 1, 0,0.998706102, 0, 0.050853312))
                        until ((CFrame.new(-461.533203, 72.3478546, 300.311096,0.050853312, 0, -0.998706102,0, 1, 0,0.998706102, 0, 0.050853312).Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 20) or getgenv().AutoBartilo == false
                        if ((CFrame.new(-461.533203, 72.3478546, 300.311096,0.050853312, 0, -0.998706102,0, 1, 0,0.998706102, 0, 0.050853312).Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 1) then
                            replicated.Remotes.CommF_:InvokeServer("StartQuest", "BartiloQuest", 1)
                        end
                    end
                elseif replicated.Remotes.CommF_:InvokeServer("BartiloQuestProgress", "Bartilo") == 1 then
                    local je = GetConnectionEnemies("Jeremy")
                    if je then
                        repeat task.wait() Attack.Kill(je, getgenv().AutoBartilo)
                        until getgenv().AutoBartilo == false or not je.Parent or je.Humanoid.Health <= 0 or Qbart.Visible == false or not je:FindFirstChild("HumanoidRootPart")
                    else
                        topos(CFrame.new(2158.97412, 449.056244, 705.411682,-0.754199564, -4.17389057e-09, -0.656645238,-4.47752875e-08, 1, 4.50709301e-08,0.656645238, 6.3393955e-08, -0.754199564))
                    end
                elseif replicated.Remotes.CommF_:InvokeServer("BartiloQuestProgress", "Bartilo") == 2 then
                    repeat task.wait()
                        topos(CFrame.new(-1830.83972, 10.5578213, 1680.60229,0.979988456, -2.02152783e-08, -0.199054286,2.20792113e-08, 1, 7.1442483e-09,0.199054286, -1.13962431e-08, 0.979988456))
                    until ((CFrame.new(-1830.83972, 10.5578213, 1680.60229,0.979988456, -2.02152783e-08, -0.199054286,2.20792113e-08, 1, 7.1442483e-09,0.199054286, -1.13962431e-08, 0.979988456).Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 1) or getgenv().AutoBartilo == false
                    task.wait(0.5)
                    plr.Character.HumanoidRootPart.CFrame = workspace.Map.Dressrosa.BartiloPlates.Plate1.CFrame task.wait(0.5)
                    plr.Character.HumanoidRootPart.CFrame = workspace.Map.Dressrosa.BartiloPlates.Plate2.CFrame task.wait(0.5)
                    plr.Character.HumanoidRootPart.CFrame = workspace.Map.Dressrosa.BartiloPlates.Plate3.CFrame task.wait(0.5)
                    plr.Character.HumanoidRootPart.CFrame = workspace.Map.Dressrosa.BartiloPlates.Plate4.CFrame task.wait(0.5)
                    plr.Character.HumanoidRootPart.CFrame = workspace.Map.Dressrosa.BartiloPlates.Plate5.CFrame task.wait(0.5)
                    plr.Character.HumanoidRootPart.CFrame = workspace.Map.Dressrosa.BartiloPlates.Plate6.CFrame task.wait(0.5)
                    plr.Character.HumanoidRootPart.CFrame = workspace.Map.Dressrosa.BartiloPlates.Plate7.CFrame task.wait(0.5)
                    plr.Character.HumanoidRootPart.CFrame = workspace.Map.Dressrosa.BartiloPlates.Plate8.CFrame task.wait(2.5)
                end
            end
        end)
    end
end)

Tabs.Stack:AddToggle({
    Name = "Auto Training Dummy",
    Default = GetConfig("AutoTrainingDummy", false),
    Callback = function(Value)
        getgenv().AutoTrainingDummy = Value
        StopTween(Value)
        SetConfig("AutoTrainingDummy", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().AutoTrainingDummy then
            pcall(function()
                if plr.PlayerGui.Main.Quest.Visible == false then
                    replicated:WaitForChild("Remotes"):WaitForChild("CommF_"):InvokeServer("ArenaTrainer")
                else
                    local v = GetConnectionEnemies("Training Dummy")
                    if v then
                        repeat task.wait() Attack.Kill(v, getgenv().AutoTrainingDummy)
                        until not getgenv().AutoTrainingDummy or not v.Parent or v.Humanoid.Health <= 0
                    else
                        topos(CFrame.new(3688.005126953125, 12.746943473815918, 170.20953369140625))
                    end
                end
            end)
        end
    end
end)

Tabs.Stack:AddToggle({
    Name = "Auto Factory",
    Default = GetConfig("AutoFactory", false),
    Callback = function(Value)
        getgenv().AutoFactory = Value
        StopTween(Value)
        SetConfig("AutoFactory", Value)
    end
})

spawn(function()
    while wait() do
        pcall(function()
            if getgenv().AutoFactory and World2 then
                local v = GetConnectionEnemies("Core")
                if v then
                    repeat task.wait()
                        EquipWeapon(getgenv().SelectWeapon)
                        topos(CFrame.new(448.46756, 199.356781, -441.389252))
                    until not v.Parent or v.Humanoid.Health <= 0 or getgenv().AutoFactory == false
                else
                    topos(CFrame.new(448.46756, 199.356781, -441.389252))
                end
            end
        end)
    end
end)

Tabs.Stack:AddToggle({
    Name = "Auto Pirate Raid",
    Default = GetConfig("AutoPirateRaid", false),
    Callback = function(Value)
        getgenv().AutoPirateRaid = Value
        StopTween(Value)
        SetConfig("AutoPirateRaid", Value)
    end
})

local Root = Players.LocalPlayer.Character and Players.LocalPlayer.Character:WaitForChild("HumanoidRootPart")
spawn(function()
    while wait() do
        if getgenv().AutoPirateRaid then
            pcall(function()
                local CFrameCastleRaid = CFrame.new(-5496.17432, 313.768921, -2841.53027,0.924894512, 7.37058015e-09, 0.380223751,3.5881019e-08, 1, -1.06665446e-07,-0.380223751, 1.12297109e-07, 0.924894512)
                local CastlePos = CFrame.new(-5539.3115234375, 313.800537109375, -2972.372314453125)
                if (CastlePos.Position - Root.Position).Magnitude <= 500 then
                    for i, v in pairs(workspace.Enemies:GetChildren()) do
                        if v:FindFirstChild("HumanoidRootPart") and v:FindFirstChild("Humanoid") and v.Humanoid.Health > 0 then
                            if v.Name then
                                if (v.HumanoidRootPart.Position - Root.Position).Magnitude <= 2000 then
                                    repeat task.wait() Attack.Kill(v, getgenv().AutoPirateRaid)
                                    until not getgenv().AutoPirateRaid or not v.Parent or v.Humanoid.Health <= 0 or not workspace.Enemies:FindFirstChild(v.Name)
                                end
                            end
                        end
                    end
                else
                    local Castle_Mob = {"Galley Pirate","Galley Captain","Raider","Mercenary","Vampire","Zombie","Snow Trooper","Winter Warrior","Lab Subordinate","Horned Warrior","Magma Ninja","Lava Pirate","Ship Deckhand","Ship Engineer","Ship Steward","Ship Officer","Arctic Warrior","Snow Lurker","Sea Soldier","Water Fighter"}
                    for i = 1, #Castle_Mob do
                        if replicated:FindFirstChild(Castle_Mob[i]) then
                            for _, v in pairs(replicated:GetChildren()) do
                                if table.find(Castle_Mob, v.Name) then topos(CFrameCastleRaid) end
                            end
                        end
                    end
                end
            end)
        end
    end
end)

Tabs.Stack:AddToggle({
    Name = "Auto Elite Hunter",
    Default = GetConfig("AutoEliteHunter", false),
    Callback = function(Value)
        getgenv().AutoEliteHunter = Value
        StopTween(Value)
        SetConfig("AutoEliteHunter", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().AutoEliteHunter and World3 then
            pcall(function()
                local playerGui = game:GetService("Players").LocalPlayer.PlayerGui
                local questGui = playerGui.Main.Quest
                local questText = playerGui.Main.Quest.Container.QuestTitle.Title.Text
                if questGui.Visible == true then
                    if string.find(questText, "Diablo") or string.find(questText, "Deandre") or string.find(questText, "Urban") then
                        local enemies = game:GetService("Workspace").Enemies
                        if enemies:FindFirstChild("Diablo") or enemies:FindFirstChild("Deandre") or enemies:FindFirstChild("Urban") then
                            for i, v in pairs(enemies:GetChildren()) do
                                if (v.Name == "Diablo" or v.Name == "Deandre" or v.Name == "Urban") and
                                   v:FindFirstChild("Humanoid") and v:FindFirstChild("HumanoidRootPart") and v.Humanoid.Health > 0 then
                                    repeat task.wait() Attack.Kill(v, getgenv().AutoEliteHunter)
                                    until getgenv().AutoEliteHunter == false or v.Humanoid.Health <= 0 or not v.Parent
                                end
                            end
                        else
                            local rs = game:GetService("ReplicatedStorage")
                            if rs:FindFirstChild("Diablo") then topos(rs.Diablo.HumanoidRootPart.CFrame * CFrame.new(2, 20, 2))
                            elseif rs:FindFirstChild("Deandre") then topos(rs.Deandre.HumanoidRootPart.CFrame * CFrame.new(2, 20, 2))
                            elseif rs:FindFirstChild("Urban") then topos(rs.Urban.HumanoidRootPart.CFrame * CFrame.new(2, 20, 2)) end
                        end
                    end
                else
                    if getgenv().AutoEliteHunterHop and
                       game:GetService("ReplicatedStorage").Remotes["CommF_"]:InvokeServer("EliteHunter") ==
                       "I don't have anything for you right now. Come back later." then
                        Hop()
                    else
                        game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("EliteHunter")
                    end
                end
            end)
        end
    end
end)

Tabs.Stack:AddToggle({
    Name = "Hop Server Elite Hunter",
    Default = GetConfig("AutoEliteHunterHop", false),
    Callback = function(Value)
        getgenv().AutoEliteHunterHop = Value
        SetConfig("AutoEliteHunterHop", Value)
    end
})

Tabs.Stack:AddToggle({
    Name = "Auto Open Haki Pad",
    Default = GetConfig("AutoUnHaki", false),
    Callback = function(Value)
        getgenv().AutoUnHaki = Value
        StopTween(Value)
        SetConfig("AutoUnHaki", Value)
    end
})

local replicated = game:GetService("ReplicatedStorage")
local function AuraSkin(HakiID)
    if not HakiID then return end
    local args = {[1] = {["StorageName"] = HakiID, ["Type"] = "AuraSkin", ["Context"] = "Equip"}}
    replicated:WaitForChild("Modules"):WaitForChild("Net"):WaitForChild("RF/FruitCustomizerRF"):InvokeServer(args[1])
end
local function ValidColor(Part)
    return Part and Part.BrickColor and tostring(Part.BrickColor) == "Lime green"
end
local function HakiCalculate(Part)
    local ID = {["Really red"] = "Pure Red", ["Oyster"] = "Snow White", ["Hot pink"] = "Winter Sky"}
    if Part and Part.BrickColor then return ID[tostring(Part.BrickColor)] end
end

spawn(function()
    while wait() do
        if getgenv().AutoUnHaki and World3 then
            pcall(function()
                local Summoner = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Boat Castle"):FindFirstChild("Summoner")
                if Summoner and Summoner:FindFirstChild("Circle") then
                    for _, v in pairs(Summoner.Circle:GetChildren()) do
                        if v.Name == "Part" then
                            local TogglesPart = v:FindFirstChild("Part")
                            if not ValidColor(TogglesPart) then
                                AuraSkin(HakiCalculate(v))
                                repeat task.wait() topos(v.CFrame)
                                until ValidColor(TogglesPart) or not getgenv().AutoUnHaki
                            end
                        end
                    end
                end
            end)
        end
    end
end)

Tabs.Stack:AddToggle({
    Name = "Auto Attack Rip Indra",
    Default = GetConfig("AutoAttackRipIndra", false),
    Callback = function(Value)
        getgenv().AutoAttackRipIndra = Value
        StopTween(Value)
        SetConfig("AutoAttackRipIndra", Value)
    end
})

local AdminPos = CFrame.new(-5344.822265625, 423.98541259766, -2725.0930175781)
spawn(function()
    pcall(function()
        while wait() do
            if getgenv().AutoAttackRipIndra and World3 then
                local enemies = game:GetService("Workspace").Enemies
                local ripIndra = enemies:FindFirstChild("rip_indra True Form") or enemies:FindFirstChild("rip_indra")
                if ripIndra then
                    for i, v in pairs(enemies:GetChildren()) do
                        if (v.Name == "rip_indra True Form" or v.Name == "rip_indra")
                        and v:IsA("Model") and v:FindFirstChild("Humanoid") and v:FindFirstChild("HumanoidRootPart") and v.Humanoid.Health > 0 then
                            repeat task.wait() pcall(function() Attack.Kill(v, getgenv().AutoAttackRipIndra) end)
                            until getgenv().AutoAttackRipIndra == false or v.Humanoid.Health <= 0
                        end
                    end
                else
                    topos(AdminPos)
                end
            end
        end
    end)
end)

Tabs.Stack:AddToggle({
    Name = "Auto Soul Reaper",
    Default = GetConfig("AutoSoulReaper", false),
    Callback = function(Value)
        getgenv().AutoSoulReaper = Value
        StopTween(Value)
        SetConfig("AutoSoulReaper", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().AutoSoulReaper and World3 then
            pcall(function()
                local v = GetConnectionEnemies("Soul Reaper")
                if v then
                    repeat task.wait() Attack.Kill(v, getgenv().AutoSoulReaper)
                    until v.Humanoid.Health <= 0 or not getgenv().AutoSoulReaper
                else
                    if not GetBP("Hallow Essence") then
                        repeat task.wait(0.1) replicated.Remotes.CommF_:InvokeServer("Bones", "Buy", 1, 1)
                        until not getgenv().AutoSoulReaper or GetBP("Hallow Essence")
                    else
                        local summonPos = CFrame.new(-8932.322, 146.8315, 6062.550)
                        repeat task.wait(0.1) topos(summonPos)
                        until not getgenv().AutoSoulReaper or (plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") and (plr.Character.HumanoidRootPart.Position - summonPos.Position).Magnitude < 5)
                        EquipWeapon("Hallow Essence")
                    end
                end
            end)
        end
    end
end)

Tabs.Stack:AddToggle({
    Name = "Auto Dough King",
    Default = GetConfig("AutoDoughKing", false),
    Callback = function(Value)
        getgenv().AutoDoughKing = Value
        StopTween(Value)
        SetConfig("AutoDoughKing", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().AutoDoughKing then
            pcall(function()
                if not workspace.Map.CakeLoaf:FindFirstChild("RedDoor") then
                    if GetBP("Red Key") then
                        replicated.Remotes.CommF_:InvokeServer("CakeScientist", "Check")
                        replicated.Remotes.CommF_:InvokeServer("RaidsNpc", "Check")
                    end
                elseif workspace.Map.CakeLoaf:FindFirstChild("RedDoor") then
                    if GetBP("Red Key") then
                        repeat task.wait()
                            topos(CFrame.new(-2681.97998, 64.3921585, -12853.7363,0.149007782, -1.87902192e-08, 0.98883605,3.60619588e-08, 1, 1.35681812e-08,-0.98883605, 3.36376011e-08, 0.149007782))
                        until not getgenv().AutoDoughKing or (plr.Character.HumanoidRootPart.CFrame - CFrame.new(-2681.97998, 64.3921585, -12853.7363,0.149007782, -1.87902192e-08, 0.98883605,3.60619588e-08, 1, 1.35681812e-08,-0.98883605, 3.36376011e-08, 0.149007782)).Magnitude <= 5
                        EquipWeapon("Red Key")
                    end
                elseif GetConnectionEnemies("Dough King") then
                    local v = GetConnectionEnemies("Dough King")
                    if v then
                        repeat task.wait() Attack.Kill(v, getgenv().AutoDoughKing)
                        until not getgenv().AutoDoughKing or not v.Parent or v.Humanoid.Health <= 0
                    else
                        topos(CFrame.new(-1943.676513671875, 251.5095672607422, -12337.880859375))
                    end
                end
                if GetBP("Sweet Chalice") then
                    replicated.Remotes.CommF_:InvokeServer("CakePrinceSpawner", true)
                    getgenv().AutoAttackDoughKing = true
                else
                    getgenv().AutoAttackDoughKing = false
                end
                if GetBP("God's Chalice") and GetM("Conjured Cocoa") >= 10 then
                    replicated.Remotes.CommF_:InvokeServer("SweetChaliceNpc")
                end
                if not plr.Backpack:FindFirstChild("God's Chalice") or plr.Character:FindFirstChild("God's Chalice") then
                    getgenv().AutoEliteHunter = true
                else
                    getgenv().AutoEliteHunter = false
                end
                if GetM("Conjured Cocoa") <= 10 then
                    local v = GetConnectionEnemies{"Cocoa Warrior", "Chocolate Bar Battler"}
                    if v then
                        repeat task.wait() Attack.Kill(v, getgenv().AutoDoughKing)
                        until getgenv().AutoDoughKing == false or not v.Parent or v.Humanoid.Health <= 0
                    else
                        topos(CFrame.new(402.7189025878906, 81.06050109863281, -12259.54296875))
                    end
                end
            end)
        end
    end
end)

Tabs.Stack:AddToggle({
    Name = "Auto Attack Dough King",
    Default = GetConfig("AutoAttackDoughKing", false),
    Callback = function(Value)
        getgenv().AutoAttackDoughKing = Value
        StopTween(Value)
        SetConfig("AutoAttackDoughKing", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().AutoAttackDoughKing and World3 then
            pcall(function()
                local v = GetConnectionEnemies("Dough King")
                if v then
                    repeat task.wait() Attack.Kill(v, getgenv().AutoAttackDoughKing)
                    until not getgenv().AutoAttackDoughKing or not v.Parent or v.Humanoid.Health <= 0
                else
                    topos(CFrame.new(-1943.6765, 251.5095, -12337.8809))
                end
            end)
        end
    end
end)

Tabs.Stack:AddToggle({
    Name = "Auto Phoenix Raid",
    Default = GetConfig("AutoPhoenixRaid", false),
    Callback = function(Value)
        getgenv().AutoPhoenixRaid = Value
        StopTween(Value)
        SetConfig("AutoPhoenixRaid", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().AutoPhoenixRaid then
            pcall(function()
                if GetBP("Bird-Bird: Phoenix") then
                    if plr.Backpack:FindFirstChild(plr.Data.DevilFruit.Value) then
                        if plr.Backpack[plr.Data.DevilFruit.Value].Level.Value >= 400 then
                            topos(CFrame.new(-2812.76708984375, 254.803466796875, -12595.560546875))
                            if (CFrame.new(-2812.76708984375, 254.803466796875, -12595.560546875).Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 10 then
                                replicated.Remotes.CommF_:InvokeServer("SickScientist", "Check")
                                replicated.Remotes.CommF_:InvokeServer("SickScientist", "Heal")
                            end
                        end
                    elseif plr.Character:FindFirstChild(plr.Data.DevilFruit.Value) then
                        if plr.Character[plr.Data.DevilFruit.Value].Level.Value >= 400 then
                            topos(CFrame.new(-2812.76708984375, 254.803466796875, -12595.560546875))
                            if (CFrame.new(-2812.76708984375, 254.803466796875, -12595.560546875).Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 10 then
                                replicated.Remotes.CommF_:InvokeServer("SickScientist", "Check")
                                replicated.Remotes.CommF_:InvokeServer("SickScientist", "Heal")
                            end
                        end
                    end
                end
            end)
        end
    end
end)

Tabs.Stack:AddToggle({
    Name = "Auto Dark Blade V3",
    Default = GetConfig("AutoDarkBladev3", false),
    Callback = function(Value)
        getgenv().AutoDarkBladev3 = Value
        StopTween(Value)
        SetConfig("AutoDarkBladev3", Value)
    end
})

spawn(function()
    while wait() do
        pcall(function()
            if getgenv().AutoDarkBladev3 and World2 then
                if not GetBP("Dark Blade") then
                    replicated.Remotes.CommF_:InvokeServer("LoadItem", "Dark Blade")
                end
                if GetBP("Fist of Darkness") > 1 then
                    if not workspace.Enemies:FindFirstChild("Darkbeard") then
                        topos(CFrame.new(3677.08203125, 62.751937866211, -3144.8332519531))
                    elseif GetConnectionEnemies("Darkbeard") and GetBP("Fist of Darkness") >= 1 then
                        repeat task.wait()
                            topos(CFrame.new(-5719.36376953125, 48.50590515136719, -782.9759521484375))
                        until not getgenv().AutoDarkBladev3 or (Root.Position == CFrame.new(-5719.36376953125, 48.50590515136719, -782.9759521484375).Position)
                        fireclickdetector(workspace.Map.GraveIsland.Mountain.Rocks.Button.ClickDetector)
                    end
                else
                    getgenv().AutoFarmChest = true
                end
            end
        end)
    end
end)

Tabs.Stack:AddToggle({
    Name = "Auto Darkbeard",
    Default = GetConfig("AutoDarkbeard", false),
    Callback = function(Value)
        getgenv().AutoDarkbeard = Value
        StopTween(Value)
        SetConfig("AutoDarkbeard", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().AutoDarkbeard and World2 then
            pcall(function()
                if GetBP("Fist of Darkness") and not workspace.Enemies:FindFirstChild("Darkbeard") then
                    topos(CFrame.new(3677.08203125, 62.751937866211, -3144.8332519531))
                elseif GetConnectionEnemies("Darkbeard") then
                    local v = GetConnectionEnemies("Darkbeard")
                    if v then
                        repeat task.wait() Attack.Kill(v, getgenv().AutoDarkbeard)
                        until getgenv().AutoDarkbeard == false or not v.Parent or v.Humanoid.Health <= 0
                    end
                elseif not GetBP("Fist of Darkness") and not GetConnectionEnemies("Darkbeard") then
                    repeat task.wait() getgenv().AutoFarmChest = true
                    until not getgenv().AutoDarkbeard or GetBP("Fist of Darkness") or GetConnectionEnemies("Darkbeard")
                    getgenv().AutoFarmChest = false
                end
            end)
        end
    end
end)

Tabs.Status:AddSection("Status")

local obsLabel = Tabs.Status:AddParagraph("Observation", "Observation Range Level: 0")
spawn(function()
    while task.wait(1) do
        pcall(function()
            local value = math.floor(game:GetService("Players").LocalPlayer.VisionRadius.Value)
            obsLabel:SetDescription("Observation Range Level: " .. value)
        end)
    end
end)

local LocalizationService = game:GetService("LocalizationService")
local player = game:GetService("Players").LocalPlayer
local countryCode = "Unknown"
task.spawn(function()
    local ok, result = pcall(function()
        return LocalizationService:GetCountryRegionForPlayerAsync(player)
    end)
    if ok and result then countryCode = result end
end)

local clockLabel = Tabs.Status:AddParagraph("Clock", "--/--/---- --:--:-- -- [ -- ]")
spawn(function()
    while task.wait(1) do
        local date = os.date("*t")
        local hour = date.hour % 24
        local hour12 = ((hour - 1) % 12) + 1
        local ampm = hour < 12 and "AM" or "PM"
        clockLabel:SetDescription(string.format("%02d/%02d/%04d - %02d:%02d:%02d %s [ %s ]",
            date.day, date.month, date.year, hour12, date.min, date.sec, ampm, countryCode))
    end
end)

local timeLabel = Tabs.Status:AddParagraph("Game Time", "0 Hour(s) 0 Minute(s) 0 Second(s)")
spawn(function()
    while task.wait(1) do
        local t = math.floor(workspace.DistributedGameTime + 0.5)
        timeLabel:SetDescription(string.format("%d Hour(s) %d Minute(s) %d Second(s)",
            math.floor(t / 3600) % 24, math.floor(t / 60) % 60, t % 60))
    end
end)

local islandLabel = Tabs.Status:AddParagraph("Islands", "No Special Islands Spawned")
spawn(function()
    while task.wait(1) do
        pcall(function()
            local islands = {}
            if workspace._WorldOrigin.Locations:FindFirstChild("Mirage Island") then table.insert(islands, "Mirage ✅") end
            if workspace.Map:FindFirstChild("KitsuneIsland") then table.insert(islands, "Kitsune ✅") end
            if workspace._WorldOrigin.Locations:FindFirstChild("Prehistoric Island") then table.insert(islands, "Prehistoric ✅") end
            if workspace._WorldOrigin.Locations:FindFirstChild("Frozen Dimension") then table.insert(islands, "Frozen ✅") end
            islandLabel:SetDescription(#islands > 0 and table.concat(islands, " | ") or "No Special Islands Spawned")
        end)
    end
end)

local cakeLabel = Tabs.Status:AddParagraph("Cake Prince", "Cake Prince : --")
spawn(function()
    while task.wait(1) do
        pcall(function()
            local response = game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("CakePrinceSpawner")
            local len = string.len(response)
            if len == 88 then cakeLabel:SetDescription("Kill : " .. string.sub(response, 39, 41))
            elseif len == 87 then cakeLabel:SetDescription("Kill : " .. string.sub(response, 39, 40))
            elseif len == 86 then cakeLabel:SetDescription("Kill : " .. string.sub(response, 39, 39))
            else cakeLabel:SetDescription("Cake Prince : ✅") end
        end)
    end
end)

local bossLabel = Tabs.Status:AddParagraph("Boss", "No Boss Spawned")
spawn(function()
    while task.wait(1) do
        pcall(function()
            local bosses = {}
            local rs = game:GetService("ReplicatedStorage")
            local ws = game:GetService("Workspace").Enemies
            if ws:FindFirstChild("Tyrant of the Skies") then table.insert(bosses, "Tyrant ✅") end
            if rs:FindFirstChild("rip_indra True Form") or ws:FindFirstChild("rip_indra") then table.insert(bosses, "Rip_Indra ✅") end
            if rs:FindFirstChild("Dough King") or ws:FindFirstChild("Dough King") then table.insert(bosses, "Dough King ✅") end
            local progress = rs.Remotes.CommF_:InvokeServer("EliteHunter", "Progress")
            if rs:FindFirstChild("Diablo") or rs:FindFirstChild("Deandre") or rs:FindFirstChild("Urban")
            or ws:FindFirstChild("Diablo") or ws:FindFirstChild("Deandre") or ws:FindFirstChild("Urban") then
                table.insert(bosses, "Elite ✅(" .. progress .. ")")
            end
            bossLabel:SetDescription(#bosses > 0 and table.concat(bosses, " | ") or "No Boss Spawned")
        end)
    end
end)

local leverLabel = Tabs.Status:AddParagraph("Lever", "Pull Lever: --")
spawn(function()
    while task.wait(1) do
        pcall(function()
            if game.ReplicatedStorage.Remotes.CommF_:InvokeServer("CheckTempleDoor") then
                leverLabel:SetDescription("Pull Lever: ✅")
            else
                leverLabel:SetDescription("Pull Lever: ❌")
            end
        end)
    end
end)

local moonLabel = Tabs.Status:AddParagraph("Moon", "Moon: 0/5")
spawn(function()
    while task.wait(1) do
        local moonId = game:GetService("Lighting").Sky.MoonTextureId
        local phases = {
            ["http://www.roblox.com/asset/?id=9709149431"] = "Moon: 5/5",
            ["http://www.roblox.com/asset/?id=9709149052"] = "Moon: 4/5",
            ["http://www.roblox.com/asset/?id=9709143733"] = "Moon: 3/5",
            ["http://www.roblox.com/asset/?id=9709150401"] = "Moon: 2/5",
            ["http://www.roblox.com/asset/?id=9709149680"] = "Moon: 1/5",
        }
        moonLabel:SetDescription(phases[moonId] or "Moon: 0/5")
    end
end)

local swordLabel = Tabs.Status:AddParagraph("Legend Swords", "Not Found Legend Swords")
spawn(function()
    while task.wait(1) do
        pcall(function()
            local rs = game:GetService("ReplicatedStorage").Remotes.CommF_
            if rs:InvokeServer("LegendarySwordDealer", "1") then swordLabel:SetDescription("Shisui")
            elseif rs:InvokeServer("LegendarySwordDealer", "2") then swordLabel:SetDescription("Wando")
            elseif rs:InvokeServer("LegendarySwordDealer", "3") then swordLabel:SetDescription("Saddi")
            else swordLabel:SetDescription("Not Found Legend Swords") end
        end)
    end
end)

local bonesLabel = Tabs.Status:AddParagraph("Bones", "You Have : 0 Bones")
spawn(function()
    while task.wait(1) do
        pcall(function()
            local bones = tostring(game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("Bones", "Check"))
            bonesLabel:SetDescription("You Have : " .. bones .. " Bones")
        end)
    end
end)

Tabs.Local:AddButton({
    Name = "Stop Tween",
    Callback = function() StopTween() end
})

Tabs.Local:AddButton({
    Name = "Open Title",
    Callback = function()
        local args = {[1] = "getTitles"}
        game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer(unpack(args))
        game.Players.LocalPlayer.PlayerGui.Main.Titles.Visible = true
    end
})

Tabs.Local:AddButton({
    Name = "Open Awakening",
    Callback = function()
        game:GetService("Players").LocalPlayer.PlayerGui.Main.AwakeningToggler.Visible = true
    end
})

Tabs.Local:AddButton({
    Name = "Boost FPS",
    Callback = function() FPSBooster() end
})

Tabs.Local:AddSection("Haki")

Tabs.Local:AddDropdown({
    Name = "Select Haki State",
    Options = {"State 0", "State 1", "State 2", "State 3", "State 4", "State 5"},
    Default = "State 0",
    Callback = function(Value)
        getgenv().SelectStateHaki = Value
    end
})

Tabs.Local:AddButton({
    Name = "Change Buso Haki State",
    Callback = function()
        local stageMap = {
            ["State 0"] = 0, ["State 1"] = 1, ["State 2"] = 2,
            ["State 3"] = 3, ["State 4"] = 4, ["State 5"] = 5
        }
        local stage = stageMap[getgenv().SelectStateHaki]
        if stage then
            game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("ChangeBusoStage", stage)
        end
    end
})

Tabs.Local:AddSection("Stats")

getgenv().StatsMode = GetConfig("StatsMode", "Melee")

Tabs.Local:AddDropdown({
    Name = "Select Stats",
    Options = {"Melee", "Defense", "Sword", "Gun", "Fruit"},
    Default = GetConfig("StatsMode", "Melee"),
    Callback = function(Value)
        getgenv().StatsMode = Value
        SetConfig("StatsMode", Value)
    end
})

spawn(function()
    while wait() do
        wait()
        local player = game.Players.LocalPlayer
        if player and player:FindFirstChild("Data") and player.Data:FindFirstChild("Points") then
            if player.Data.Points.Value >= 1 and getgenv().AutoStats then
                local statTypes = {
                    Melee = "Melee", Defense = "Defense",
                    Sword = "Sword", Gun = "Gun", Fruit = "Demon Fruit"
                }
                local selectedStat = statTypes[getgenv().StatsMode]
                if selectedStat then
                    game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("AddPoint", selectedStat, PointStats)
                end
            end
        end
    end
end)

Tabs.Local:AddToggle({
    Name = "Auto Stats",
    Default = GetConfig("ToggleAutoStats", false),
    Callback = function(Value)
        getgenv().AutoStats = Value
        SetConfig("ToggleAutoStats", Value)
    end
})

Tabs.Local:AddSection("Misc")

local HttpService = game:GetService("HttpService")
local Codes = {}
pcall(function()
    Codes = HttpService:JSONDecode(game:HttpGet("https://raw.githubusercontent.com/Dev-BaconHub/hack/refs/heads/main/Moduel/Codes.json"))
end)

Tabs.Local:AddButton({
    Name = "Redeem Code",
    Callback = function()
        local function RedeemCode(Value)
            game:GetService("ReplicatedStorage").Remotes.Redeem:InvokeServer(Value)
        end
        for i, v in pairs(Codes) do
            RedeemCode(v)
        end
    end
})

Tabs.Local:AddToggle({
    Name = "Beautiful Graphics",
    Default = GetConfig("ToggleGraphics", false),
    Callback = function(Value)
        SetConfig("ToggleGraphics", Value)
        local Lighting = game:GetService("Lighting")
        local effectsToRemove = {
            "BloomEffect_Graphic", "ColorCorrectionEffect1_Graphic",
            "ColorCorrectionEffect2_Graphic", "ColorCorrectionEffect3_Graphic",
            "SunRaysEffect_Graphic", "DepthOfFieldEffect_Graphic"
        }
        for _, v in pairs(effectsToRemove) do
            local obj = Lighting:FindFirstChild(v)
            if obj then obj:Destroy() end
        end
        if Value then
            getgenv().mode = "Autumn"
            Lighting.Ambient = Color3.fromRGB(33, 33, 33)
            Lighting.Brightness = 0.3
            Lighting.ColorShift_Bottom = Color3.fromRGB(0, 0, 0)
            Lighting.ColorShift_Top = Color3.fromRGB(255, 247, 237)
            Lighting.EnvironmentDiffuseScale = 0.105
            Lighting.EnvironmentSpecularScale = 0.522
            Lighting.GlobalShadows = true
            Lighting.OutdoorAmbient = Color3.fromRGB(51, 54, 67)
            Lighting.ShadowSoftness = 0.04
            Lighting.GeographicLatitude = -15.525
            Lighting.ExposureCompensation = 0.75
            local bloom = Instance.new("BloomEffect")
            bloom.Name = "BloomEffect_Graphic"
            bloom.Intensity = 0.04
            bloom.Size = 1900
            bloom.Threshold = 0.915
            bloom.Parent = Lighting
            local cc1 = Instance.new("ColorCorrectionEffect")
            cc1.Name = "ColorCorrectionEffect1_Graphic"
            cc1.Brightness = 0.176
            cc1.Contrast = 0.39
            cc1.Saturation = 0.2
            cc1.Enabled = true
            cc1.TintColor = getgenv().mode == "Summer"
                and Color3.fromRGB(255, 220, 148)
                or Color3.fromRGB(242, 193, 79)
            cc1.Parent = Lighting
            local dof = Instance.new("DepthOfFieldEffect")
            dof.Name = "DepthOfFieldEffect_Graphic"
            dof.Enabled = true
            dof.FarIntensity = 0.077
            dof.FocusDistance = 21.54
            dof.InFocusRadius = 20.77
            dof.NearIntensity = 0.277
            dof.Parent = Lighting
            local cc2 = Instance.new("ColorCorrectionEffect")
            cc2.Name = "ColorCorrectionEffect2_Graphic"
            cc2.Brightness = 0
            cc2.Contrast = -0.07
            cc2.Saturation = 0
            cc2.TintColor = Color3.fromRGB(255, 247, 239)
            cc2.Parent = Lighting
            local cc3 = Instance.new("ColorCorrectionEffect")
            cc3.Name = "ColorCorrectionEffect3_Graphic"
            cc3.Brightness = 0.2
            cc3.Contrast = 0.45
            cc3.Saturation = -0.1
            cc3.TintColor = Color3.fromRGB(255, 255, 255)
            cc3.Parent = Lighting
            local sun = Instance.new("SunRaysEffect")
            sun.Name = "SunRaysEffect_Graphic"
            sun.Enabled = false
            sun.Intensity = 0.01
            sun.Spread = 0.146
            sun.Parent = Lighting
        else
            Lighting.Ambient = Color3.fromRGB(170, 170, 170)
            Lighting.Brightness = 2
            Lighting.ColorShift_Bottom = Color3.fromRGB(0, 0, 0)
            Lighting.ColorShift_Top = Color3.fromRGB(0, 0, 0)
            Lighting.EnvironmentDiffuseScale = 0.105
            Lighting.EnvironmentSpecularScale = 0.522
            Lighting.GlobalShadows = false
            Lighting.OutdoorAmbient = Color3.fromRGB(127, 127, 127)
            Lighting.ShadowSoftness = 0
            Lighting.GeographicLatitude = 66
            Lighting.ExposureCompensation = 0.2
        end
    end
})

Tabs.Local:AddToggle({
    Name = "White Screen",
    Default = GetConfig("ToggleWhiteScreen", false),
    Callback = function(Value)
        getgenv().WhiteScreen = Value
        SetConfig("ToggleWhiteScreen", Value)
        if Value then
            game:GetService("RunService"):Set3dRenderingEnabled(false)
        else
            game:GetService("RunService"):Set3dRenderingEnabled(true)
        end
    end
})

Tabs.Local:AddToggle({
    Name = "Black Screen",
    Default = GetConfig("ToggleBlackScreen", false),
    Callback = function(Value)
        getgenv().StartBlackScreen = Value
        SetConfig("ToggleBlackScreen", Value)
    end
})

-- Nút "Black Screen" ở bản gốc là NÚT CHẾT: vòng lặp truy cập thẳng
-- PlayerGui.Main.Blackscreen mỗi khung hình, không pcall. HUD đổi sang
-- Main (minimal)/HUDRoot là error ngay khung hình đầu -> thread chết luôn.
spawn(function()
    local bsNode = nil
    while wait() do
        pcall(function()
            local pg = game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui")
            if not pg then return end
            if not (bsNode and bsNode.Parent) then
                local main = pg:FindFirstChild("Main") or pg:FindFirstChild("Main (minimal)")
                bsNode = (main and main:FindFirstChild("Blackscreen"))
                    or pg:FindFirstChild("Blackscreen", true)
            end
            if not bsNode then return end
            local want = getgenv().StartBlackScreen
                and UDim2.new(500, 0, 500, 500)
                or  UDim2.new(1, 0, 500, 500)
            if bsNode.Size ~= want then bsNode.Size = want end
        end)
    end
end)

local StarterGui = game:GetService("StarterGui")
Tabs.Local:AddSection("UI / Display")

Tabs.Local:AddToggle({
    Name = "Hide Chat",
    Default = GetConfig("ToggleHideChat", false),
    Callback = function(Value)
        SetConfig("ToggleHideChat", Value)
        StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, not Value)
    end
})

Tabs.Local:AddToggle({
    Name = "Hide LeaderBoard",
    Default = GetConfig("ToggleHideLeaderboard", false),
    Callback = function(Value)
        SetConfig("ToggleHideLeaderboard", Value)
        StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not Value)
    end
})

Tabs.Local:AddToggle({
    Name = "Hide Mob",
    Default = GetConfig("ToggleHideMob", false),
    Callback = function(Value)
        getgenv().HideMob = Value
        SetConfig("ToggleHideMob", Value)
    end
})

spawn(function()
    while wait() do
        if getgenv().HideMob then
            pcall(function()
                for _, v in pairs(game:GetService("Workspace").Enemies:GetDescendants()) do
                    if v.ClassName == "MeshPart" then v.Transparency = 1 end
                end
                for _, v in pairs(game:GetService("Workspace").Enemies:GetDescendants()) do
                    if v.Name == "Head" then v.Transparency = 1 end
                end
                for _, v in pairs(game:GetService("Workspace").Enemies:GetDescendants()) do
                    if v.ClassName == "Accessory" then v.Handle.Transparency = 1 end
                end
                for _, v in pairs(game:GetService("Workspace").Enemies:GetDescendants()) do
                    if v.ClassName == "Decal" then v.Transparency = 1 end
                end
            end)
        end
    end
end)

Tabs.Local:AddToggle({
    Name = "Remove Dame Text",
    Default = GetConfig("ToggleRemoveDame", false),
    Callback = function(Value)
        getgenv().RemoveText = Value
        SetConfig("ToggleRemoveDame", Value)
        game:GetService("ReplicatedStorage").Assets.GUI.DamageCounter.Enabled = not getgenv().RemoveText
    end
})

Tabs.Local:AddToggle({
    Name = "Remove Notification",
    Default = GetConfig("ToggleRemoveNotif", false),
    Callback = function(Value)
        getgenv().RemoveNotification = Value
        SetConfig("ToggleRemoveNotif", Value)
        game.Players.LocalPlayer.PlayerGui.Notifications.Enabled = not getgenv().RemoveNotification
    end
})

Tabs.Local:AddSection("System")

Tabs.Teleport:AddSection("Sea")

Tabs.Teleport:AddButton({
    Name = "Teleport To Sea 1",
    Callback = function()
        game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("TravelMain")
    end
})

Tabs.Teleport:AddButton({
    Name = "Teleport To Sea 2",
    Callback = function()
        game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("TravelDressrosa")
    end
})

Tabs.Teleport:AddButton({
    Name = "Teleport To Sea 3",
    Callback = function()
        game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("TravelZou")
    end
})

Tabs.Teleport:AddSection("Island")

if World1 then
    getgenv().SelectIsland = GetConfig("SelectIsland", "WindMill")
    Tabs.Teleport:AddDropdown({
        Name = "Select Island",
        Options = {
            "WindMill", "Marine", "Middle Town", "Jungle", "Pirate Village",
            "Desert", "Snow Island", "MarineFord", "Colosseum", "Sky Island 1",
            "Sky Island 2", "Sky Island 3", "Prison", "Magma Village",
            "Under Water Island", "Fountain City", "Shank Room", "Mob Island",
        },
        Default = GetConfig("SelectIsland", "WindMill"),
        Callback = function(Value)
            getgenv().SelectIsland = Value
            SetConfig("SelectIsland", Value)
        end
    })
end

if World2 then
    getgenv().SelectIsland = GetConfig("SelectIsland", "The Cafe")
    Tabs.Teleport:AddDropdown({
        Name = "Select Island",
        Options = {
            "The Cafe", "Frist Spot", "Dark Area", "Flamingo Mansion", "Flamingo Room",
            "Green Zone", "Factory", "Colossuim", "Zombie Island", "Two Snow Mountain",
            "Punk Hazard", "Cursed Ship", "Ice Castle", "Forgotten Island",
            "Ussop Island", "Mini Sky Island",
        },
        Default = GetConfig("SelectIsland", "The Cafe"),
        Callback = function(Value)
            getgenv().SelectIsland = Value
            SetConfig("SelectIsland", Value)
        end
    })
end

if World3 then
    getgenv().SelectIsland = GetConfig("SelectIsland", "Mansion")
    Tabs.Teleport:AddDropdown({
        Name = "Select Island",
        Options = {
            "Mansion", "Port Town", "Great Tree", "Castle On The Sea", "MiniSky",
            "Hydra Island", "Floating Turtle", "Haunted Castle", "Ice Cream Island",
            "Peanut Island", "Cake Island", "Cocoa Island", "Candy Island",
            "Tiki Outpost", "Submerged Island",
        },
        Default = GetConfig("SelectIsland", "Mansion"),
        Callback = function(Value)
            getgenv().SelectIsland = Value
            SetConfig("SelectIsland", Value)
        end
    })
end

Tabs.Teleport:AddToggle({
    Name = "Teleport Island",
    Default = GetConfig("ToggleTeleportIsland", false),
    Callback = function(Value)
        getgenv().TeleportIsland = Value
        SetConfig("ToggleTeleportIsland", Value)
        local Players = game:GetService("Players")
        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local plr = Players.LocalPlayer
        local function hrp()
            local c = plr.Character
            if c then return c:FindFirstChild("HumanoidRootPart") end
            return nil
        end
        local function waitForArrival(targetPos, timeout)
            local h0 = hrp()
            local dist = h0 and (h0.Position - targetPos).Magnitude or 0

            local autoTimeout = (dist / 275) + 5
            timeout = timeout and math.max(timeout, autoTimeout) or autoTimeout
            local t0 = tick()
            while tick() - t0 < timeout do
                local h = hrp()
                if h and (h.Position - targetPos).Magnitude < 40 then return true end
                task.wait(0.15)
            end
            return false
        end
        local islandActions = {
            ["WindMill"] = {type="cframe", cf=CFrame.new(979.79895019531, 16.516613006592, 1429.0466308594)},
            ["Marine"] = {type="cframe", cf=CFrame.new(-2566.4296875, 6.8556680679321, 2045.2561035156)},
            ["Middle Town"] = {type="cframe", cf=CFrame.new(-690.33081054688, 15.09425163269, 1582.2380371094)},
            ["Jungle"] = {type="cframe", cf=CFrame.new(-1612.7957763672, 36.852081298828, 149.12843322754)},
            ["Pirate Village"] = {type="cframe", cf=CFrame.new(-1181.3093261719, 4.7514905929565, 3803.5456542969)},
            ["Desert"] = {type="cframe", cf=CFrame.new(944.15789794922, 20.919729232788, 4373.3002929688)},
            ["Snow Island"] = {type="cframe", cf=CFrame.new(1347.8067626953, 104.66806030273, -1319.7370605469)},
            ["MarineFord"] = {type="cframe", cf=CFrame.new(-4914.8212890625, 50.963626861572, 4281.0278320313)},
            ["Colosseum"] = {type="cframe", cf=CFrame.new(-1427.6203613281, 7.2881078720093, -2792.7722167969)},
            ["Sky Island 1"] = {type="cframe", cf=CFrame.new(-4869.1025390625, 733.46051025391, -2667.0180664063)},
            ["Sky Island 2"] = {type="remote", remoteName="requestEntrance", vec=Vector3.new(-4607.82275, 872.54248, -1667.55688)},
            ["Sky Island 3"] = {type="remote", remoteName="requestEntrance", vec=Vector3.new(-7894.6176757813, 5547.1416015625, -380.29119873047)},
            ["Prison"] = {type="cframe", cf=CFrame.new(4875.330078125, 5.6519818305969, 734.85021972656)},
            ["Magma Village"] = {type="cframe", cf=CFrame.new(-5247.7163085938, 12.883934020996, 8504.96875)},
            ["Under Water Island"] = {type="remote", remoteName="requestEntrance", vec=Vector3.new(61163.8515625, 11.6796875, 1819.7841796875)},
            ["Fountain City"] = {type="cframe", cf=CFrame.new(5127.1284179688, 59.501365661621, 4105.4458007813)},
            ["Shank Room"] = {type="cframe", cf=CFrame.new(-1442.16553, 29.8788261, -28.3547478)},
            ["Mob Island"] = {type="cframe", cf=CFrame.new(-2850.20068, 7.39224768, 5354.99268)},
            ["The Cafe"] = {type="cframe", cf=CFrame.new(-380.47927856445, 77.220390319824, 255.82550048828)},
            ["Frist Spot"] = {type="cframe", cf=CFrame.new(-11.311455726624, 29.276733398438, 2771.5224609375)},
            ["Dark Area"] = {type="cframe", cf=CFrame.new(3780.0302734375, 22.652164459229, -3498.5859375)},
            ["Flamingo Mansion"] = {type="cframe", cf=CFrame.new(-483.73370361328, 332.0383605957, 595.32708740234)},
            ["Flamingo Room"] = {type="cframe", cf=CFrame.new(2284.4140625, 15.152037620544, 875.72534179688)},
            ["Green Zone"] = {type="cframe", cf=CFrame.new(-2448.5300292969, 73.016105651855, -3210.6306152344)},
            ["Factory"] = {type="cframe", cf=CFrame.new(424.12698364258, 211.16171264648, -427.54049682617)},
            ["Colossuim"] = {type="cframe", cf=CFrame.new(-1503.6224365234, 219.7956237793, 1369.3101806641)},
            ["Zombie Island"] = {type="cframe", cf=CFrame.new(-5622.033203125, 492.19604492188, -781.78552246094)},
            ["Two Snow Mountain"] = {type="cframe", cf=CFrame.new(753.14288330078, 408.23559570313, -5274.6147460938)},
            ["Punk Hazard"] = {type="cframe", cf=CFrame.new(-6127.654296875, 15.951762199402, -5040.2861328125)},
            ["Cursed Ship"] = {type="cframe", cf=CFrame.new(923.40197753906, 125.05712890625, 32885.875)},
            ["Ice Castle"] = {type="cframe", cf=CFrame.new(6148.4116210938, 294.38687133789, -6741.1166992188)},
            ["Forgotten Island"] = {type="cframe", cf=CFrame.new(-3032.7641601563, 317.89672851563, -10075.373046875)},
            ["Ussop Island"] = {type="cframe", cf=CFrame.new(4816.8618164063, 8.4599885940552, 2863.8195800781)},
            ["Mini Sky Island"] = {type="cframe", cf=CFrame.new(-288.74060058594, 49326.31640625, -35248.59375)},
            ["Great Tree"] = {type="cframe", cf=CFrame.new(2681.2736816406, 1682.8092041016, -7190.9853515625)},
            ["Castle On The Sea"] = {type="cframe", cf=CFrame.new(-5074.45556640625, 314.5155334472656, -2991.054443359375)},
            ["MiniSky"] = {type="cframe", cf=CFrame.new(-260.65557861328, 49325.8046875, -35253.5703125)},
            ["Port Town"] = {type="cframe", cf=CFrame.new(-95, 11, 5455)},
            ["Hydra Island"] = {type="cframe", cf=CFrame.new(5433, 1062, 290)},
            ["Floating Turtle"] = {type="cframe", cf=CFrame.new(-13274.528320313, 531.82073974609, -7579.22265625)},
            ["Mansion"] = {type="cframe", cf=CFrame.new(-12551, 337, -7476)},
            ["Haunted Castle"] = {type="cframe", cf=CFrame.new(-9516, 142, 5537)},
            ["Ice Cream Island"] = {type="cframe", cf=CFrame.new(-874, 66, -10915)},
            ["Peanut Island"] = {type="cframe", cf=CFrame.new(-2062.7475585938, 50.473892211914, -10232.568359375)},
            ["Cake Island"] = {type="cframe", cf=CFrame.new(-1884.7747802734375, 19.327526092529297, -11666.8974609375)},
            ["Cocoa Island"] = {type="cframe", cf=CFrame.new(87.94276428222656, 73.55451202392578, -12319.46484375)},
            ["Candy Island"] = {type="cframe", cf=CFrame.new(-1014.4241943359375, 149.11068725585938, -14555.962890625)},
            ["Tiki Outpost"] = {type="cframe", cf=CFrame.new(-16101.1885, 12.8422165, 380.942291)},
            ["Submerged Island"] = {type="submerged"},
        }
        if getgenv().TeleportIsland == true then
            task.spawn(function()
                repeat
                    task.wait(0.2)
                    local sel = getgenv().SelectIsland
                    local act = islandActions[sel]
                    if not act then
                        task.wait(0.5)
                    else
                        if act.type == "cframe" then
                            topos(act.cf)
                            local ok = waitForArrival(act.cf.Position, 10)
                            if not ok then
                                StopTween(false)
                                instantTeleport = instantTeleport or function() end
                            end
                        elseif act.type == "remote" then
                            pcall(function()
                                ReplicatedStorage.Remotes.CommF_:InvokeServer(act.remoteName, act.vec)
                            end)
                            task.wait(0.7)
                            if act.vec then
                                topos(CFrame.new(act.vec))
                                waitForArrival(act.vec, 10)
                            end
                        elseif act.type == "submerged" then
                            topos(CFrame.new(-16269.7041, 25.2288494, 1373.65955))
                            task.wait(2)
                            pcall(function()
                                local rf = ReplicatedStorage.Modules.Net:FindFirstChild("RF/SubmarineWorkerSpeak")
                                if rf then rf:InvokeServer({"TravelToSubmergedIsland"}) end
                            end)
                        end
                    end
                until not getgenv().TeleportIsland
            end)
        end
        StopTween(getgenv().TeleportIsland)
    end
})

Tabs.Teleport:AddSection("NPC")

if World1 then
    getgenv().SelectNPC = GetConfig("SelectNPC", "Random Devil Fruit")
    Tabs.Teleport:AddDropdown({
        Name = "Select NPC",
        Options = {
            "Random Devil Fruit", "Blox Fruits Dealer", "Remove Devil Fruit",
            "Ability Teacher", "Dark Step", "Electro", "Fishman Karate"
        },
        Default = GetConfig("SelectNPC", "Random Devil Fruit"),
        Callback = function(Value)
            getgenv().SelectNPC = Value
            SetConfig("SelectNPC", Value)
        end
    })
end

if World2 then
    getgenv().SelectNPC = GetConfig("SelectNPC", "Dargon Berath")
    Tabs.Teleport:AddDropdown({
        Name = "Select NPC",
        Options = {
            "Dargon Berath", "Mtsterious Man", "Mysterious Scientist",
            "Awakening Expert", "Nerd", "Bar Manager", "Blox Fruits Dealer",
            "Trevor", "Enhancement Editor", "Pirate Recruiter",
            "Marines Recruiter", "Chemist", "Cyborg", "Ghoul Mark",
            "Guashiem", "El Admin", "El Rodolfo", "Arowe"
        },
        Default = GetConfig("SelectNPC", "Dargon Berath"),
        Callback = function(Value)
            getgenv().SelectNPC = Value
            SetConfig("SelectNPC", Value)
        end
    })
end

if World3 then
    getgenv().SelectNPC = GetConfig("SelectNPC", "Blox Fruits Dealer")
    Tabs.Teleport:AddDropdown({
        Name = "Select NPC",
        Options = {
            "Blox Fruits Dealer", "Remove Devil Fruit", "Horned Man",
            "Hungey Man", "Previous Hero", "Butler", "Lunoven",
            "Trevor", "Elite Hunter", "Player Hunter", "Uzoth"
        },
        Default = GetConfig("SelectNPC", "Blox Fruits Dealer"),
        Callback = function(Value)
            getgenv().SelectNPC = Value
            SetConfig("SelectNPC", Value)
        end
    })
end

Tabs.Teleport:AddToggle({
    Name = "Teleport NPC",
    Default = GetConfig("ToggleTeleportNPC", false),
    Callback = function(Value)
        getgenv().TeleportNPC = Value
        SetConfig("ToggleTeleportNPC", Value)
        if getgenv().TeleportNPC == true then
            repeat wait()
                if getgenv().SelectNPC == "Dargon Berath" then
                    topos(CFrame.new(703.372986, 186.985519, 654.522034))
                elseif getgenv().SelectNPC == "Mtsterious Man" then
                    topos(CFrame.new(-2574.43335, 1627.92371, -3739.35767))
                elseif getgenv().SelectNPC == "Mysterious Scientist" then
                    topos(CFrame.new(-6437.87793, 250.645355, -4498.92773))
                elseif getgenv().SelectNPC == "Awakening Expert" then
                    topos(CFrame.new(-408.098846, 16.0459061, 247.432846))
                elseif getgenv().SelectNPC == "Nerd" then
                    topos(CFrame.new(-401.783722, 73.0859299, 262.306702))
                elseif getgenv().SelectNPC == "Bar Manager" then
                    topos(CFrame.new(-385.84726, 73.0458984, 316.088806))
                elseif getgenv().SelectNPC == "Blox Fruits Dealer" then
                    topos(CFrame.new(-12511, 337, -7448))
                elseif getgenv().SelectNPC == "Trevor" then
                    topos(CFrame.new(-341.498322, 331.886444, 643.024963))
                elseif getgenv().SelectNPC == "Plokster" then
                    topos(CFrame.new(-1885.16016, 88.3838196, -1912.28723))
                elseif getgenv().SelectNPC == "Enhancement Editor" then
                    topos(CFrame.new(-346.820221, 72.9856339, 1194.36218))
                elseif getgenv().SelectNPC == "Pirate Recruiter" then
                    topos(CFrame.new(-428.072998, 72.9495239, 1445.32422))
                elseif getgenv().SelectNPC == "Marines Recruiter" then
                    topos(CFrame.new(-1349.77295, 72.9853363, -1045.12964))
                elseif getgenv().SelectNPC == "Chemist" then
                    topos(CFrame.new(-2777.45288, 72.9919434, -3572.25732))
                elseif getgenv().SelectNPC == "Ghoul Mark" then
                    topos(CFrame.new(635.172546, 125.976357, 33219.832))
                elseif getgenv().SelectNPC == "Cyborg" then
                    topos(CFrame.new(629.146851, 312.307373, -531.624146))
                elseif getgenv().SelectNPC == "Guashiem" then
                    topos(CFrame.new(937.953003, 181.083359, 33277.9297))
                elseif getgenv().SelectNPC == "El Admin" then
                    topos(CFrame.new(1322.80835, 126.345039, 33135.8789))
                elseif getgenv().SelectNPC == "El Rodolfo" then
                    topos(CFrame.new(941.228699, 40.4686775, 32778.9922))
                elseif getgenv().SelectNPC == "Arowe" then
                    topos(CFrame.new(-1994.51038, 125.519142, -72.2622986))
                elseif getgenv().SelectNPC == "Random Devil Fruit" then
                    topos(CFrame.new(-12491, 337, -7449))
                elseif getgenv().SelectNPC == "Remove Devil Fruit" then
                    topos(CFrame.new(-5571, 1089, -2661))
                elseif getgenv().SelectNPC == "Ability Teacher" then
                    topos(CFrame.new(-1057.67822, 9.65220833, 1799.49146))
                elseif getgenv().SelectNPC == "Dark Step" then
                    topos(CFrame.new(-987.873047, 13.7778397, 3989.4978))
                elseif getgenv().SelectNPC == "Electro" then
                    topos(CFrame.new(-5389.49561, 13.283, -2149.80151))
                elseif getgenv().SelectNPC == "Fishman Karate" then
                    topos(CFrame.new(61581.8047, 18.8965912, 987.832703))
                elseif getgenv().SelectNPC == "Horned Man" then
                    topos(CFrame.new(-11890, 931, -8760))
                elseif getgenv().SelectNPC == "Hungey Man" then
                    topos(CFrame.new(-10919, 624, -10268))
                elseif getgenv().SelectNPC == "Previous Hero" then
                    topos(CFrame.new(-10368, 332, -10128))
                elseif getgenv().SelectNPC == "Butler" then
                    topos(CFrame.new(-5125, 316, -3130))
                elseif getgenv().SelectNPC == "Lunoven" then
                    topos(CFrame.new(-5117, 316, -3093))
                elseif getgenv().SelectNPC == "Elite Hunter" then
                    topos(CFrame.new(-5420, 314, -2828))
                elseif getgenv().SelectNPC == "Player Hunter" then
                    topos(CFrame.new(-5559, 314, -2840))
                elseif getgenv().SelectNPC == "Uzoth" then
                    topos(CFrame.new(-9785, 852, 6667))
                end
            until not getgenv().TeleportNPC
        end
        StopTween(getgenv().TeleportNPC)
    end
})

-- [HẮC BÀO HUB] Đã xoá hàm CHẾT "bxor" — code thật dùng thẳng bit32.bxor.

Tabs.FruitRaid:AddSection("Devil Fruit")

Tabs.FruitRaid:AddToggle({
    Name = "Random Devil Fruit",
    Default = GetConfig("ToggleRandomFruit", false),
    Callback = function(Value)
        getgenv().RandomDevilFruit = Value
        SetConfig("ToggleRandomFruit", Value)
    end
})
spawn(function()
    while wait() do
        if getgenv().RandomDevilFruit then
            local args = {
                "Cousin",
                "DLCBoxData"
            }
            game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("CommF_"):InvokeServer(unpack(args))
        end
    end
end)

Tabs.FruitRaid:AddToggle({
    Name = "Auto Drop Fruit",
    Default = GetConfig("ToggleAutoDropFruit", false),
    Callback = function(Value)
        getgenv().AutoDropFruit = Value
        SetConfig("ToggleAutoDropFruit", Value)
    end
})
spawn(function()
    while wait() do
        if getgenv().AutoDropFruit then
            pcall(function()
                DropFruits()
            end)
        end
    end
end)

Tabs.FruitRaid:AddToggle({
    Name = "Auto Store Fruit",
    Default = GetConfig("ToggleAutoStoreFruit", false),
    Callback = function(Value)
        getgenv().AutoStoreFruit = Value
        SetConfig("ToggleAutoStoreFruit", Value)
    end
})
spawn(function()
    while wait() do
        if getgenv().AutoStoreFruit then
            pcall(function()
                UpdStFruit()
            end)
        end
    end
end)

getgenv().SelectFruit = GetConfig("SelectFruit", "Rocket-Rocket")

Tabs.FruitRaid:AddDropdown({
    Name = "Blox Fruit Sniper Shop",
    Options = {
        "Rocket-Rocket", "Spin-Spin", "Blade-Blade", "Spring-Spring",
        "Bomb-Bomb", "Smoke-Smoke", "Spike-Spike", "Flame-Flame",
        "Ice-Ice", "Sand-Sand", "Dark-Dark", "Eagle-Eagle",
        "Diamond-Diamond", "Light-Light", "Rubber-Rubber", "Ghost-Ghost",
        "Magma-Magma", "Quake-Quake", "Buddha-Buddha", "Love-Love",
        "Creation-Creation", "Spider-Spider", "Sound-Sound", "Phoenix-Phoenix",
        "Portal-Portal", "Lightning-Lightning", "Pain-Pain", "Blizzard-Blizzard",
        "Gravity-Gravity", "T-Rex-T-Rex", "Mammoth-Mammoth", "Dough-Dough",
        "Shadow-Shadow", "Venom-Venom", "Gas-Gas", "Control-Control",
        "Spirit-Spirit", "Leopard-Leopard", "Yeti-Yeti", "Kitsune-Kitsune",
        "Dragon-Dragon"
    },
    Default = GetConfig("SelectFruit", "Rocket-Rocket"),
    Callback = function(Value)
        getgenv().SelectFruit = Value
        SetConfig("SelectFruit", Value)
    end
})

Tabs.FruitRaid:AddToggle({
    Name = "Buy Blox Fruit Sniper Shop",
    Default = GetConfig("ToggleBuyFruitSniper", false),
    Callback = function(Value)
        getgenv().AutoBuyFruitSniper = Value
        SetConfig("ToggleBuyFruitSniper", Value)
    end
})
spawn(function()
    pcall(function()
        while wait() do
            if getgenv().AutoBuyFruitSniper then
                game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("GetFruits")
                game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("PurchaseRawFruit", getgenv().SelectFruit)
            end
        end
    end)
end)

Tabs.FruitRaid:AddToggle({
    Name = "Get Fruit In Inventory Low Beli",
    Default = GetConfig("ToggleGetFruitInventory", false),
    Callback = function(Value)
        getgenv().AutoGetFruit = Value
        SetConfig("ToggleGetFruitInventory", Value)
    end
})
spawn(function()
    while wait() do
        pcall(function()
            if getgenv().AutoGetFruit then
                local fruits = {
                    "Rocket-Rocket", "Spin-Spin", "Chop-Chop", "Spring-Spring", "Bomb-Bomb", "Smoke-Smoke",
                    "Spike-Spike", "Flame-Flame", "Falcon-Falcon", "Ice-Ice", "Sand-Sand", "Dark-Dark",
                    "Ghost-Ghost", "Diamond-Diamond", "Light-Light", "Rubber-Rubber", "Barrier-Barrier"
                }
                for _, fruit in ipairs(fruits) do
                    game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("LoadFruit", fruit)
                end
            end
        end)
    end
end)

Tabs.FruitRaid:AddSection("Raid")

getgenv().SelectChip = GetConfig("SelectChip", "Ice")

Tabs.FruitRaid:AddDropdown({
    Name = "Select Raid",
    Options = {
        "Dark", "Sand", "Magma", "Flame",
        "Ice", "Light", "Quake", "Buddha",
        "Spider", "Phoenix", "Dough"
    },
    Default = GetConfig("SelectChip", "Ice"),
    Callback = function(Value)
        getgenv().SelectChip = Value
        SetConfig("SelectChip", Value)
    end
})

Tabs.FruitRaid:AddButton({
    Name = "Buy Chip",
    Callback = function()
        game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("RaidsNpc", "Select", getgenv().SelectChip)
    end
})

Tabs.FruitRaid:AddToggle({
    Name = "Auto Start Raid",
    Default = GetConfig("ToggleAutoStartRaid", false),
    Callback = function(Value)
        getgenv().AutoStartRaid = Value
        SetConfig("ToggleAutoStartRaid", Value)
        StopTween(getgenv().AutoStartRaid)
    end
})
local plr = game.Players.LocalPlayer
spawn(function()
    while wait() do
        pcall(function()
            if getgenv().AutoStartRaid then
                if plr.PlayerGui.Main.TopHUDList.RaidTimer.Visible == false then
                    if GetBP("Special Microchip") then
                        if World2 then
                            topos(CFrame.new(-6438.73535, 250.645355, -4501.50684))
                            fireclickdetector(workspace.Map.CircleIsland.RaidSummon2.Button.Main.ClickDetector)
                        elseif World3 then
                            topos(CFrame.new(-5097.93164, 316.447021, -3142.66602,-0.405007899, -4.31682743e-08, 0.914313197,-1.90943332e-08, 1, 3.8755779e-08,-0.914313197, -1.76180437e-09, -0.405007899))
                            fireclickdetector(workspace.Map["Boat Castle"].RaidSummon2.Button.Main.ClickDetector)
                        end
                    end
                end
            end
        end)
    end
end)

Tabs.FruitRaid:AddToggle({
    Name = "Auto Farm Raid",
    Default = GetConfig("ToggleAutoFarmRaid", false),
    Callback = function(Value)
        getgenv().AutoFarmRaid = Value
        SetConfig("ToggleAutoFarmRaid", Value)
        StopTween(getgenv().AutoFarmRaid)
    end
})
-- ============================================================================
-- [ĐỢT 7 · PHASE 1] HỆ SĂN SEA EVENT port từ ToshiroXzk Hub (donor5.lua)
-- ----------------------------------------------------------------------------
-- Đợt 5 lấy redz hub — bản đó bị obfuscate (0 hàm top-level đọc được) nên chỉ
-- port được phần "dò rồi bay tới rồi đánh". ToshiroXzk Hub là Luau SẠCH
-- (355 hàm top-level) và có cả một HỆ NHẬN BIẾT TRẠNG THÁI Sea Beast mà
-- Hắc Bào chưa có. Khối này port đúng phần đó:
--
--   SeaBeastWatch       móc vào Animator, đọc TÊN animation track để biết quái
--                       đang SUBMERGE (lặn) / REAPPEAR (trồi lên) / DEATH (chết)
--   SeaBeastHP/MaxHP    đọc máu từ HealthBBG.Frame.TextLabel ("1,200,000/2,5M")
--   SeaBeastDead        chết thật: HP<=0, track "death", hoặc HealthBBG biến mất
--   SeaBeastSubmerged   lặn quá 25 giây thì tự hết coi là lặn (chống kẹt)
--   SeaBeastQualified   chỉ nhận SeaBeast1 + có HRP + HealthBBG + máu tối đa
--                       >= 90.000 + trong tầm (mặc định 2000 stud)
--   SeaBeastShouldLeave **quan trọng nhất** — nếu con đang đánh đã CHẾT, hoặc
--                       đã LẶN mà ngoài biển còn con đạt chuẩn khác -> BỎ con cũ
--                       để sang con mới. Bản cũ cứ đứng chờ con đã lặn.
--   DetectSeaEvents     1 hàm dò chung: SeaBeast / Terrorshark / Ship / Shark /
--                       Piranha, có lọc "Only Farm Ship Brigade"
--   TeleportSeaEvents   độ cao đứng đúng theo từng loại + theo vũ khí đang dùng
--   DecectPartRoughSea  phát hiện "Rough Sea" (biển động) trong 3000 stud
--   DetectSeaEventDodge mục tiêu đang cần né đòn
--   Zone 1..6           toạ độ 6 vùng biển để canh tàu / sự kiện
--   checkboat/BuyBoat   tìm thuyền của mình + mua thuyền theo loại đã chọn
--   CheckMoon           "Full Moon" / "Next Night" / "Bad Moon" (săn Kitsune)
--
-- Phụ thuộc của bản gốc được ánh xạ sang Hắc Bào:
--   t:DistanceFromCharacter(p) -> S2.DistFromChar(p)
--   toTarget(cf, fast)         -> topos(cf, fast)   (hàm có sẵn của hub)
--   Settings[k]                -> getgenv().LDZSea2Set[k]
--   StackFarmOther             -> getgenv().AutoSeaEventAll
--   A.CreateNoti{...}          -> Window:Notify{...}
--   equiptool(name)            -> EquipWeapon(name) / S2.EquipTool(name)
-- ============================================================================
if getgenv().LDZSea2 == nil then
    local env = getgenv()
    local S2 = {}
    env.LDZSea2 = S2

    -- (Players đã có ở phạm vi ngoài của script — không khai báo lại để tránh
    --  cảnh báo LocalShadow của luau-analyze)
    local lp = Players.LocalPlayer

    -- ---------------------------------------------------------------- settings
    -- UI (tab Sea Event, mục "Săn Sea Event — ToshiroXzk") ghi thẳng vào bảng này
    local SET = {
        Engine             = "ToshiroXzk",  -- "ToshiroXzk" | "Hắc Bào"
        Events             = {
            SeaBeast = true, Terrorshark = true, Ship = true,
            Shark = false, Piranha = false, ["Only Farm Ship Brigade"] = false,
        },
        Zone               = "Zone 1",
        Boat               = "Beast Hunter",
        Weapons            = { Melee = false, Sword = false, Gun = true, ["Blox Fruit"] = false },
        MinSeaBeastHP      = 90000,
        DetectRange        = 2000,
        PosDodgeSkill      = 0,
        UseFruitM1         = false,
        UseSkullGuitarM1   = false,
        AutoDSkullGuitar   = false,
        AutoDSShip         = false,
        LeaveWhenSubmerged = true,
        RoughSeaTeleport   = false,
        TweenUntilEvent    = false,
        BackWhen10km       = false,
        ResetCharBuyBoat   = false,
        DodgeSeaBeast      = false,
        DodgeTerrorshark   = false,
        HopServerKitsune   = false,
        AutoKitsune        = false,
        SkillHold          = {},
    }
    S2.SET = SET
    env.LDZSea2Set = SET

    -- ---------------------------------------------------------------- hằng số
    local ZONES = {
        ["Zone 1"] = CFrame.new(-21767.4765625, 0, 5815.41259765625),
        ["Zone 2"] = CFrame.new(-26017.931640625, 0, 5657.8837890625),
        ["Zone 3"] = CFrame.new(-29545.703125, 0, 6377.98974609375),
        ["Zone 4"] = CFrame.new(-33609.7578125, 0, 7422.890625),
        ["Zone 5"] = CFrame.new(-38480.42578125, 0, 10350.943359375),
        ["Zone 6"] = CFrame.new(-32975.9921875, 0, 25963.7109375),
    }
    local ZONE_NAMES = { "Zone 1", "Zone 2", "Zone 3", "Zone 4", "Zone 5", "Zone 6" }
    local BOATS = { "Beast Hunter", "Guardian", "Lantern", "Seleigh", "Brigade", "GrandBrigade" }
    local WEAPON_KINDS = { "Melee", "Sword", "Gun", "Blox Fruit" }
    local EVENT_KINDS = {
        "SeaBeast", "Terrorshark", "Ship", "Shark", "Piranha", "Only Farm Ship Brigade",
    }
    -- donor5 dùng bảng X = tên các loại tàu brigade khi bật "Only Farm Ship Brigade"
    local BRIGADE = {
        "PirateBrigade", "PirateGrandBrigade", "Brigade", "GrandBrigade",
        "Pirate Brigade", "Pirate Grand Brigade",
    }
    S2.ZONES, S2.ZONE_NAMES = ZONES, ZONE_NAMES
    S2.BOATS, S2.WEAPON_KINDS = BOATS, WEAPON_KINDS
    S2.EVENT_KINDS, S2.BRIGADE = EVENT_KINDS, BRIGADE

    -- ---------------------------------------------------------------- helper
    local function char() return lp.Character end
    local function root()
        local c = char()
        return c and c:FindFirstChild("HumanoidRootPart")
    end
    function S2.DistFromChar(pos)
        local r = root()
        if not r or not pos then return math.huge end
        return (r.Position - pos).Magnitude
    end
    local function dist(pos) return S2.DistFromChar(pos) end

    -- IsMobAlive của donor: phải có HRP + Humanoid + Health > 0
    function S2.AliveModel(m)
        if not m or not m.Parent then return false end
        if not m:FindFirstChild("HumanoidRootPart") then return false end
        local hum = m:FindFirstChildWhichIsA("Humanoid")
        if not hum then return false end
        return hum.Health > 0
    end

    -- WarnOnce: mỗi khoá chỉ báo 1 lần / 15 giây
    function S2.WarnOnce(key, msg)
        env.__LDZWarned = env.__LDZWarned or {}
        local last = env.__LDZWarned[key]
        if last and (tick() - last) < 15 then return false end
        env.__LDZWarned[key] = tick()
        pcall(function()
            Window:Notify({ Title = "Hắc Bào Hub", Content = tostring(msg), Duration = 5 })
        end)
        return true
    end

    -- ---------------------------------------------------------------- vũ khí
    function S2.NameWeapon(kind, wantTool)
        local function scan(parent)
            if not parent then return nil end
            for _, tool in ipairs(parent:GetChildren()) do
                if tool:IsA("Tool") and tool.ToolTip == kind then
                    if wantTool then return tool end
                    return tool.Name
                end
            end
            return nil
        end
        return scan(lp:FindFirstChild("Backpack")) or scan(char())
    end

    function S2.EquipTool(name)
        if not name then return false end
        local bp = lp:FindFirstChild("Backpack")
        local c = char()
        local hum = c and c:FindFirstChildOfClass("Humanoid")
        if not (bp and hum) or hum.Sit then return false end
        local tool = bp:FindFirstChild(name)
        if not tool then return false end
        local ok = pcall(function() hum:EquipTool(tool) end)
        return ok
    end

    function S2.HoldDelay(key, toolName)
        local c = char()
        local tool = c and c:FindFirstChild(toolName)
        local tip = ""
        if tool and tool:IsA("Tool") then tip = tostring(tool.ToolTip or "") end
        local k = tostring(key) .. " " .. tip
        return tonumber(SET.SkillHold[k]) or 0.5
    end

    -- ---------------------------------------------------------------- tìm mob
    function S2.DetectMob(name)
        local en = workspace:FindFirstChild("Enemies")
        local r = root()
        if not (en and r) then return nil end
        local best, bestD = nil, math.huge
        for _, o in ipairs(en:GetChildren()) do
            local match
            if type(name) == "table" then
                match = table.find(name, o.Name) ~= nil
            else
                match = (o.Name == name)
            end
            if match and S2.AliveModel(o) then
                local d = (o.HumanoidRootPart.Position - r.Position).Magnitude
                if d < bestD then
                    bestD = d
                    best = o
                end
            end
        end
        return best
    end

    -- CheckNameBoss của donor: quét ReplicatedStorage trước rồi tới workspace.Enemies
    function S2.CheckNameBoss(name)
        local function scan(parent)
            if not parent then return nil end
            for _, o in ipairs(parent:GetChildren()) do
                local match
                if type(name) == "table" then
                    match = table.find(name, o.Name) ~= nil
                else
                    match = (o.Name == name)
                end
                if match and S2.AliveModel(o) then return o end
            end
            return nil
        end
        return scan(game:GetService("ReplicatedStorage"))
            or scan(workspace:FindFirstChild("Enemies"))
    end

    -- ------------------------------------------------ máy trạng thái Sea Beast
    local States = setmetatable({}, { __mode = "k" })
    S2.States = States

    local function applyTrack(st, track)
        local n1, n2 = "", ""
        pcall(function() n1 = tostring(track.Name):lower() end)
        pcall(function() n2 = tostring(track.Animation.Name):lower() end)
        local function has(w)
            return (n1:find(w, 1, true) ~= nil) or (n2:find(w, 1, true) ~= nil)
        end
        if has("submerge") then
            st.submerged = true
            st.submergedAt = tick()
            st.submergeCount = (st.submergeCount or 0) + 1
        elseif has("reappear") then
            st.reappearCount = (st.reappearCount or 0) + 1
            task.spawn(function()
                local t0 = tick()
                repeat
                    task.wait()
                until (not track.IsPlaying) or (tick() - t0) > 8
                st.submerged = false
            end)
        elseif has("death") then
            st.dead = true
        end
    end
    S2.ApplyTrack = applyTrack

    function S2.Watch(model)
        if not model then return nil end
        local st = States[model]
        if not st then
            st = { submerged = false, dead = false, conns = {}, animOk = false, lastTry = 0 }
            States[model] = st
            pcall(function()
                model.Destroying:Connect(function()
                    for _, c in ipairs(st.conns) do
                        pcall(function() c:Disconnect() end)
                    end
                    st.conns = {}
                end)
            end)
        end
        if model:FindFirstChild("HealthBBG") then st.hadHBG = true end
        if not st.animOk and (tick() - st.lastTry) >= 1 then
            st.lastTry = tick()
            pcall(function()
                local animator = model:FindFirstChildWhichIsA("Animator", true)
                if animator then
                    st.animOk = true
                    for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
                        applyTrack(st, tr)
                    end
                    st.conns[#st.conns + 1] = animator.AnimationPlayed:Connect(function(tr)
                        applyTrack(st, tr)
                    end)
                end
            end)
        end
        return st
    end

    -- [ĐỢT 7] ToshiroXzk parse máu bằng chuỗi gsub lồng nhau
    -- ("1,200,000/2,500,000" -> ra 12.500.000, SAI). Ở đây tách theo dấu "/"
    -- trước rồi mới bỏ dấu phẩy, kèm hiểu hậu tố M/K nên bền hơn bản gốc.
    local function parseNum(txt)
        if not txt then return nil end
        local num, suffix = tostring(txt):match("([%d%.]+)%s*([MmKk]?)")
        if not num then return nil end
        local v = tonumber(num)
        if not v then return nil end
        suffix = tostring(suffix):lower()
        if suffix == "m" then v = v * 1000000
        elseif suffix == "k" then v = v * 1000 end
        return v
    end
    S2.ParseNum = parseNum

    local function splitHP(model)
        local txt = tostring(model.HealthBBG.Frame.TextLabel.Text)
        local cur, max = txt:match("^([^/]*)/(.*)$")
        if not cur then return txt, nil end
        return cur, max
    end

    function S2.HP(model)
        if not model then return nil end
        local ok, hp = pcall(function()
            local cur = splitHP(model)
            return parseNum((cur:gsub(",", "")))
        end)
        if ok then return hp end
        return nil
    end

    function S2.MaxHP(model)
        if not model then return nil end
        local ok, mx = pcall(function()
            local _, max = splitHP(model)
            if not max then return nil end
            return parseNum((max:gsub(",", "")))
        end)
        if ok then return mx end
        return nil
    end

    function S2.IsDead(model)
        if not model or not model.Parent then return true end
        local st = States[model]
        if st and st.dead then return true end
        local hbg = model:FindFirstChild("HealthBBG")
        if st and hbg then st.hadHBG = true end
        local hp = S2.HP(model)
        if (hp and hp <= 0) or (st and st.hadHBG and not hbg) then
            if st then st.dead = true end
            return true
        end
        return false
    end

    function S2.IsSubmerged(model)
        local st = States[model]
        if not st or not st.submerged then return false end
        if (tick() - (st.submergedAt or 0)) > 25 then
            st.submerged = false
            return false
        end
        return true
    end

    function S2.IsQualified(model)
        if not model or model.Name ~= "SeaBeast1" then return false end
        if not model:FindFirstChild("HumanoidRootPart") then return false end
        if not model:FindFirstChild("HealthBBG") then return false end
        local mx = S2.MaxHP(model)
        if not mx then return false end
        if mx < (tonumber(SET.MinSeaBeastHP) or 90000) then return false end
        return dist(model.HumanoidRootPart.Position) < (tonumber(SET.DetectRange) or 2000)
    end

    local leaveCache = { b = nil, t = 0, v = false }
    S2.LeaveCache = leaveCache

    function S2.ShouldLeave(b)
        if not b or b.Name ~= "SeaBeast1" then return false end
        S2.Watch(b)
        if S2.IsDead(b) then return true end
        if not S2.IsSubmerged(b) then return false end
        if SET.LeaveWhenSubmerged == false then return false end
        local now = tick()
        if leaveCache.b == b and (now - leaveCache.t) < 0.3 then return leaveCache.v end
        local v = false
        local folder = workspace:FindFirstChild("SeaBeasts")
        if folder then
            for _, c in ipairs(folder:GetChildren()) do
                if c ~= b and S2.IsQualified(c) then
                    S2.Watch(c)
                    if not S2.IsDead(c) and not S2.IsSubmerged(c) then
                        v = true
                        break
                    end
                end
            end
        end
        leaveCache.b, leaveCache.t, leaveCache.v = b, now, v
        return v
    end

    -- ---------------------------------------------------------------- dò tìm
    -- DetectSeaEvents của donor: trả về model mục tiêu, hoặc `false`
    function S2.Detect(all)
        local l = SET.Events or {}
        local range = tonumber(SET.DetectRange) or 2000

        if all or l.SeaBeast then
            local fallback
            local folder = workspace:FindFirstChild("SeaBeasts")
            if folder then
                for _, c in ipairs(folder:GetChildren()) do
                    if S2.IsQualified(c) then
                        S2.Watch(c)
                        if not S2.IsDead(c) then
                            if not S2.IsSubmerged(c) then return c end
                            fallback = fallback or c
                        end
                    end
                end
            end
            if fallback then return fallback end
        end

        if all or l.Terrorshark then
            local p = S2.CheckNameBoss("Terrorshark")
            local hrp = p and p:FindFirstChild("HumanoidRootPart")
            if hrp and dist(hrp.Position) < range then return p end
        end

        if all or l.Ship then
            local en = workspace:FindFirstChild("Enemies")
            if en then
                for _, c in ipairs(en:GetChildren()) do
                    local engine = c:FindFirstChild("Engine")
                    local health = c:FindFirstChild("Health")
                    if engine and health and (health.Value or 0) > 0
                        and dist(engine.Position) < range then
                        if l["Only Farm Ship Brigade"] then
                            if table.find(BRIGADE, c.Name) then return c end
                        else
                            return c
                        end
                    end
                end
            end
        end

        if all or l.Shark then
            local x = S2.DetectMob("Shark")
            local hrp = x and x:FindFirstChild("HumanoidRootPart")
            if hrp and dist(hrp.Position) < range then return x end
        end

        if all or l.Piranha then
            local x = S2.DetectMob("Piranha")
            local hrp = x and x:FindFirstChild("HumanoidRootPart")
            if hrp and dist(hrp.Position) < range then return x end
        end

        return false
    end

    -- DetectSeaEventDodge của donor: mục tiêu đang cần né (bỏ qua bộ lọc Events)
    function S2.DetectDodge(all)
        local range = tonumber(SET.DetectRange) or 2000
        if all then
            local folder = workspace:FindFirstChild("SeaBeasts")
            if folder then
                for _, y in ipairs(folder:GetChildren()) do
                    if S2.IsQualified(y) then return y end
                end
            end
            local p = S2.CheckNameBoss("Terrorshark")
            local hrp = p and p:FindFirstChild("HumanoidRootPart")
            if hrp and dist(hrp.Position) < range then return p end
        end
        local en = workspace:FindFirstChild("Enemies")
        if en then
            for _, c in ipairs(en:GetChildren()) do
                local engine = c:FindFirstChild("Engine")
                local health = c:FindFirstChild("Health")
                if engine and health and (health.Value or 0) > 0
                    and dist(engine.Position) < range then
                    return c
                end
            end
        end
        return false
    end

    -- ---------------------------------------------------------------- di chuyển
    -- topos() tự kiểm tra kiểu (CFrame hay tên địa điểm) nên ở đây chỉ cần chặn nil
    local function go(cf, fast)
        if cf == nil then return false end
        if type(topos) == "function" then
            local ok = pcall(topos, cf, fast)
            return ok
        end
        return false
    end
    S2.Go = go

    -- TeleportSeaEvents của donor: độ cao đứng theo từng loại mục tiêu
    function S2.TeleportTo(target)
        if not target then return false end
        local fruitY = (SET.UseFruitM1 == true)
        local dodge = tonumber(SET.PosDodgeSkill) or 0

        -- tàu: đứng ngay dưới Engine
        local engine = target:FindFirstChild("Engine")
        local health = target:FindFirstChild("Health")
        if engine and health and (health.Value or 0) > 0 then
            local y = fruitY and -25 or -15
            return go(engine.CFrame * CFrame.new(0, y, 0))
        end

        if target.Name == "SeaBeast1" and target:FindFirstChild("HumanoidRootPart") then
            local hrp = target.HumanoidRootPart
            local near = (Vector3.new(0, hrp.Position.Y, 0) - Vector3.new(0, -60, 0)).Magnitude
            if near <= 175 then
                -- Sea Beast còn nổi: đứng cao 200 stud để né đòn
                if fruitY then
                    return go(hrp.CFrame * CFrame.new(0, 200 + dodge, 0), true)
                end
                return go(hrp.CFrame * CFrame.new(0, 200 + dodge, 50), true)
            end
            -- đã lặn sâu: bay lên mốc cố định 140
            return go(CFrame.new(hrp.Position.X, 140, hrp.Position.Z), true)
        end

        local nm = target.Name
        local y = 20
        if not fruitY then
            y = (nm == "Terrorshark") and 60 or 20
        end
        if nm == "Terrorshark" and env.UseDragonStormForSea == true then
            y = 200
        end
        local hum = target:FindFirstChildWhichIsA("Humanoid")
        local hrp = target:FindFirstChild("HumanoidRootPart")
        if hum and hrp and hum.Health > 0 then
            return go(hrp.CFrame * CFrame.new(0, y, 0))
        end
        return false
    end

    -- DecectPartRoughSea của donor: "Rough Sea" trong 3000 stud
    function S2.RoughSea()
        local wo = workspace:FindFirstChild("_WorldOrigin")
        local loc = wo and wo:FindFirstChild("Locations")
        if not loc then return nil end
        local rain = wo:FindFirstChild("RainEmitterPart")
        if not rain then return nil end
        local tiny = Vector3.new(0.001, 0.001, 0.001)
        if rain.Size == tiny then return nil end
        for _, h in ipairs(loc:GetChildren()) do
            if h.Name == "Rough Sea"
                and dist(h.Position) <= 3000
                and not h:FindFirstChild("Ignored") then
                return h
            end
        end
        return nil
    end

    function S2.ZoneCFrame()
        local z = SET.Zone
        if z and ZONES[z] then return ZONES[z] end
        return ZONES["Zone 1"]
    end

    -- "Will Back When over 10km": đang săn mà bị kéo ra xa quá 10.000 stud thì về
    function S2.TooFar(target)
        if SET.BackWhen10km ~= true then return false end
        if not target then return false end
        local part = target:FindFirstChild("HumanoidRootPart")
            or target:FindFirstChild("Engine")
            or target:FindFirstChildWhichIsA("BasePart")
        if not part then return false end
        return dist(part.Position) > 10000
    end

    -- ---------------------------------------------------------------- thuyền
    -- checkboat của donor: thuyền của chính mình, còn sống
    function S2.MyBoat()
        local boats = workspace:FindFirstChild("Boats")
        if not boats then return nil end
        for _, b in ipairs(boats:GetChildren()) do
            if b:IsA("Model") and b:FindFirstChild("Owner")
                and tostring(b.Owner.Value) == lp.Name then
                local hum = b:FindFirstChild("Humanoid")
                local alive = false
                if hum then
                    if hum.Value ~= nil then
                        alive = (tonumber(hum.Value) or 0) > 0
                    elseif hum.Health ~= nil then
                        alive = hum.Health > 0
                    end
                end
                if alive then return b end
            end
        end
        return nil
    end

    -- mua thuyền theo "Select Boat"; Brigade/GrandBrigade phải thêm tiền tố "Pirate"
    function S2.BoatRemoteName(name)
        local nm = name or SET.Boat
        if nm == "Brigade" or nm == "GrandBrigade" then return "Pirate" .. nm end
        return nm
    end

    function S2.BuyBoat(name)
        local boat = S2.BoatRemoteName(name)
        if not boat then
            S2.WarnOnce("SelectBoat", "Chọn thuyền ở Sea Event > Select Boat trước đã.")
            return false
        end
        local ok = pcall(function()
            game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("BuyBoat", boat)
        end)
        return ok
    end

    -- ---------------------------------------------------------------- trăng
    function S2.MoonTextureId()
        local ok, id = pcall(function()
            local m = game:GetService("Lighting"):FindFirstChild("Sky")
            return m and m.MoonTextureId
        end)
        if ok and id then return id end
        if type(MoonTextureId) == "function" then
            local ok2, v = pcall(MoonTextureId)
            if ok2 then return v end
        end
        return nil
    end

    function S2.CheckMoon()
        local FULL  = "http://www.roblox.com/asset/?id=9709149431"
        local NEXT  = "http://www.roblox.com/asset/?id=9709149052"
        local id = S2.MoonTextureId()
        if id == FULL then return "Full Moon" end
        if id == NEXT then return "Next Night" end
        return "Bad Moon"
    end

    -- ---------------------------------------------------------------- Kitsune
    function S2.KitsuneIslandReady()
        local map = workspace:FindFirstChild("Map")
        local island = map and map:FindFirstChild("KitsuneIsland")
        local shrine = island and island:FindFirstChild("ShrineDialogPart")
        if not shrine then return false end
        local prompt = shrine:FindFirstChildOfClass("ProximityPrompt")
        return (prompt ~= nil) and (prompt.Enabled == true)
    end

    -- đến vùng Kitsune (Zone 6) — phần mua thuyền + canh trăng của donor
    function S2.ClockTime()
        local ok, v = pcall(function()
            return game:GetService("Lighting").ClockTime
        end)
        if ok and type(v) == "number" then return v end
        return 12
    end

    function S2.GotoKitsuneZone()
        local cf = ZONES["Zone 6"]
        if SET.HopServerKitsune == true and not S2.KitsuneIslandReady() then
            local moon = S2.CheckMoon()
            local clock = math.floor(S2.ClockTime())
            local window = (moon == "Full Moon" and (18 - clock) <= 5 and (18 - clock) >= 0)
                or moon == "Next Night"
                or (moon == "Full Moon" and clock <= 5)
            if not window then
                if type(Hop) == "function" then
                    pcall(Hop)
                    return "hop"
                end
                return "wait"
            end
        end
        local boat = S2.MyBoat()
        if not boat then
            S2.BuyBoat()
            return "buyboat"
        end
        local seat = boat:FindFirstChild("VehicleSeat")
        if seat then go(seat.CFrame) end
        go(cf * CFrame.new(0, 0, 1000))
        return "go"
    end

    -- ---------------------------------------------------------------- trạng thái
    function S2.StatusText()
        if env.AutoSeaEventAll ~= true then return "Tắt" end
        local picked = {}
        for _, k in ipairs(EVENT_KINDS) do
            if SET.Events[k] and k ~= "Only Farm Ship Brigade" then picked[#picked + 1] = k end
        end
        if #picked == 0 then return "Chưa chọn sự kiện nào" end
        return string.format("%s · %s · %s",
            table.concat(picked, "+"), tostring(SET.Zone), tostring(SET.Engine))
    end

    -- số liệu để trang Tổng quan / đoạn văn trạng thái đọc
    function S2.Stats()
        local beasts, qualified, submerged, dead = 0, 0, 0, 0
        local folder = workspace:FindFirstChild("SeaBeasts")
        if folder then
            for _, c in ipairs(folder:GetChildren()) do
                if c.Name == "SeaBeast1" then
                    beasts = beasts + 1
                    S2.Watch(c)
                    if S2.IsQualified(c) then qualified = qualified + 1 end
                    if S2.IsSubmerged(c) then submerged = submerged + 1 end
                    if S2.IsDead(c) then dead = dead + 1 end
                end
            end
        end
        return {
            beasts = beasts, qualified = qualified,
            submerged = submerged, dead = dead,
            roughSea = S2.RoughSea() ~= nil,
            moon = S2.CheckMoon(),
            kitsune = S2.KitsuneIslandReady(),
        }
    end
end
-- ============================================================================
-- [ĐỢT 7 · PHASE 2] LEVIATHAN (nhiều khúc) + AUTO FIND MIRAGE
-- port từ ToshiroXzk Hub (donor5.lua): AutoFindLeviathan 21968,
-- DetectLeviathan 22404, MultiSegmentLeviathan 22426, AutoAttackLeviathan 22467,
-- Auto Start Leviathan 22331, Auto Find Mirage 21586.
-- ----------------------------------------------------------------------------
-- Hắc Bào TRƯỚC đây chỉ có:
--   · "Auto Teleport Frozen Dimension" — CHỜ Frozen Dimension tự hiện rồi bay tới,
--     không hề đi TÌM (không có tàu, không chạy vòng vòng ngoài biển).
--   · "Auto Attack Leviathan" (_G.Leviathan1) — chỉ đánh model tên đúng "Leviathan"
--     và ngắm DUY NHẤT một part "Leviathan Segment"; không biết Leviathan Tail,
--     không biết thuộc tính Armored, không đánh lần lượt các khúc 2→3→4.
--   · `_G.FindMirage` được vòng noclip tàu đọc nhưng KHÔNG CÓ CHỖ NÀO GÁN
--     ⇒ cờ chết, hub chưa từng có tính năng tìm Mirage Island.
-- Khối này thêm: đi tàu tìm Frozen Dimension / Mirage Island, tự mua thuyền,
-- tự mở cổng Leviathan (Frozen Watcher), và đánh Leviathan theo từng khúc.
--
-- Khác bản gốc (cố ý, để không đụng hệ tween sẵn có và để chạy tốt trên mobile):
--   · KHÔNG port `manageTween`/`TweenBoat`/`NoclipBoat` gốc — thay bằng
--     `MoveBoat()` dùng `CFrame:Lerp` mỗi nhịp + tự tắt CanCollide của thuyền.
--   · KHÔNG dùng hook `DmgCounter` (bản gốc cần biến toàn cục X/l/b do hook
--     namecall sinh ra). Thay bằng tự trừ máu của khúc: ghi máu lúc bắt đầu
--     đánh, so với máu hiện tại ⇒ biết đã gây bao nhiêu sát thương.
--   · `toTarget(cf)` → `topos(cf)` / `_tp(cf)` của Hắc Bào.
--   · `getgenv().ShootGunDS(part)` → `getgenv().LDZ_ShootGun(part, "Dragonstorm")`.
--   · `A.CreateNoti{...}` → `Window:Notify{...}`.
-- ============================================================================
if getgenv().LDZSea3 == nil then
    local S3 = {}
    getgenv().LDZSea3 = S3
    local env = getgenv()

    -- Players / ReplicatedStorage đã có ở phạm vi ngoài của script — không khai báo
    -- lại (tránh cảnh báo LocalShadow của luau-analyze). ReplicatedStorage lấy qua
    -- GetService mỗi lần dùng để không phụ thuộc biến ngoài có được gán hay chưa.
    local lp = Players.LocalPlayer
    local function RSvc() return game:GetService("ReplicatedStorage") end

    -- dùng chung với engine đợt 7 phase 1 nếu có
    local function S2()
        local s = env.LDZSea2
        if type(s) == "table" and s.Detect then return s end
        return nil
    end
    S3.Sea2 = S2

    local SET = {
        Engine            = "ToshiroXzk", -- "ToshiroXzk" | "Hắc Bào"
        AutoFindLeviathan = false,
        AutoFindMirage    = false,
        AutoStart         = false,
        AutoAttack        = false,
        MultiSegments     = false,
        SegmentDamage     = 30000,   -- gây đủ số sát thương này thì sang khúc kế
        SegmentOrder      = { 2, 3, 4 },
        UseM1Dragonstorm  = true,
        UseM1Fruit        = false,
        SkillRange        = 400,
        StandY            = 142,     -- bản gốc: 142 cho khúc, 140 cho thân
        SailAlpha         = 0.05,    -- tốc độ dời thuyền mỗi nhịp (0..1)
        BackAfter         = 10000,   -- "Will Back When over 10km"
        ResumeAt          = 4800,
        BoatForSearch     = "PirateBrigade",
        BuyBoatWhenMissing = true,
        SuicideIfTiki     = false,   -- bản gốc tự chết để về Tiki khi ở quá xa
        TeleportWhenFound = false,
        Notify            = true,
    }
    S3.SET = SET
    env.LDZSea3Set = SET

    -- hai mốc tàu chạy của bản gốc: một điểm cực xa (chạy thẳng ra khơi)
    -- và Zone 6 làm mốc quay về
    local SAIL_FAR  = CFrame.new(-118834.515625, 160, -78.9505844116211) * CFrame.new(0, 0, 99999999)
    local SAIL_BACK = CFrame.new(-32975.9921875, 160, 25963.7109375)
    local BUY_BOAT_CF = CFrame.new(-16204.0810546875, 9.0863618850708, 479.2259521484375)
    S3.SAIL_FAR, S3.SAIL_BACK, S3.BUY_BOAT_CF = SAIL_FAR, SAIL_BACK, BUY_BOAT_CF

    -- ---------------------------------------------------------------- helper
    local function char() return lp.Character end
    local function root()
        local c = char()
        return c and c:FindFirstChild("HumanoidRootPart")
    end
    local function hum()
        local c = char()
        return c and c:FindFirstChildOfClass("Humanoid")
    end
    function S3.Dist(pos)
        local r = root()
        if not (r and pos) then return math.huge end
        return (r.Position - pos).Magnitude
    end

    function S3.Notify(msg)
        if SET.Notify ~= true then return false end
        local s2 = S2()
        if s2 and s2.WarnOnce then
            return s2.WarnOnce(tostring(msg), msg)
        end
        pcall(function()
            Window:Notify({ Title = "Hắc Bào Hub", Content = tostring(msg), Duration = 5 })
        end)
        return true
    end

    local function tp(cf)
        if cf == nil then return false end
        if type(_tp) == "function" then
            return pcall(_tp, cf)
        end
        if type(topos) == "function" then
            return pcall(topos, cf)
        end
        return false
    end
    S3.TP = tp

    -- ---------------------------------------------------------------- sự kiện
    -- Frozen Dimension = dấu hiệu khu Leviathan đã xuất hiện
    function S3.FrozenDimension()
        local wo = workspace:FindFirstChild("_WorldOrigin")
        local loc = wo and wo:FindFirstChild("Locations")
        return loc and loc:FindFirstChild("Frozen Dimension") or nil
    end

    -- Mirage Island: model thật là workspace.Map.MysticIsland,
    -- còn Locations["Mirage Island"] là mốc dịch chuyển
    function S3.Mirage()
        local map = workspace:FindFirstChild("Map")
        local mystic = map and map:FindFirstChild("MysticIsland")
        if mystic then return mystic end
        local wo = workspace:FindFirstChild("_WorldOrigin")
        local loc = wo and wo:FindFirstChild("Locations")
        local mi = loc and loc:FindFirstChild("Mirage Island")
        if mi then return mi end
        return nil
    end

    -- ---------------------------------------------------------------- thuyền
    function S3.Boat()
        local s2 = S2()
        if s2 and s2.MyBoat then
            local b = s2.MyBoat()
            if b then return b end
        end
        local boats = workspace:FindFirstChild("Boats")
        if not boats then return nil end
        for _, b in ipairs(boats:GetChildren()) do
            if b:FindFirstChild("Owner") and tostring(b.Owner.Value) == lp.Name
                and b:FindFirstChild("VehicleSeat") then
                return b
            end
        end
        return nil
    end

    function S3.Seat(boat)
        return boat and boat:FindFirstChild("VehicleSeat")
    end

    -- NoclipBoat của bản gốc: tắt va chạm mọi part của thuyền
    function S3.NoclipBoat(boat)
        if not boat then return 0 end
        local n = 0
        local ok = pcall(function()
            for _, d in ipairs(boat:GetDescendants()) do
                if d:IsA("BasePart") and d.CanCollide then
                    d.CanCollide = false
                    n = n + 1
                end
            end
        end)
        if not ok then return 0 end
        return n
    end

    -- thay cho manageTween: dời thuyền dần về mốc bằng CFrame:Lerp
    function S3.MoveBoat(boat, goal, alpha)
        local seat = S3.Seat(boat)
        if not (seat and goal) then return false end
        local a = tonumber(alpha or SET.SailAlpha) or 0.05
        if a <= 0 then a = 0.05 elseif a > 1 then a = 1 end
        local ok = pcall(function()
            seat.CFrame = seat.CFrame:Lerp(goal, a)
        end)
        return ok
    end

    function S3.Sit(boat)
        local seat = S3.Seat(boat)
        local h = hum()
        if not (seat and h) then return false end
        if h.Sit then return true end
        tp(seat.CFrame * CFrame.new(0, 1, 0))
        pcall(function() h.Sit = true end)
        return h.Sit == true
    end

    function S3.BuyBoat(name)
        local boatName = name or SET.BoatForSearch or "PirateBrigade"
        local ok = pcall(function()
            RSvc().Remotes.CommF_:InvokeServer("BuyBoat", boatName)
        end)
        return ok, boatName
    end

    -- LastSpawnPoint == "Tiki" thì bản gốc tự chết để hồi sinh gần biển hơn
    function S3.LastSpawnIsTiki()
        local ok, v = pcall(function()
            return tostring(lp.Data.LastSpawnPoint.Value)
        end)
        return ok and v == "Tiki"
    end

    -- ------------------------------------------------------- trạng thái tìm kiếm
    -- mốc để tính "đã đi bao xa" (thay cho DistanceFindLeviathan của bản gốc —
    -- hàm đó đo khoảng cách tới NPC gần nhất nên không ổn định)
    S3.Origin = nil
    S3.Heading = "far"     -- "far" = chạy ra khơi, "back" = quay về Zone 6

    function S3.ResetSearch()
        S3.Origin = nil
        S3.Heading = "far"
    end

    function S3.FarFromOrigin()
        local r = root()
        if not r then return 0 end
        if not S3.Origin then
            S3.Origin = r.Position
            return 0
        end
        return (r.Position - S3.Origin).Magnitude
    end

    -- chọn mốc thuyền cần chạy tới, có logic "Will Back When over 10km"
    function S3.NextGoal()
        local d = S3.FarFromOrigin()
        local back = tonumber(SET.BackAfter) or 0
        local resume = tonumber(SET.ResumeAt) or 4800
        if back > 0 then
            if S3.Heading == "far" and d >= back then
                S3.Heading = "back"
            elseif S3.Heading == "back" and d <= resume then
                S3.Heading = "far"
            end
        end
        return (S3.Heading == "back") and SAIL_BACK or SAIL_FAR
    end

    -- một nhịp của vòng tìm kiếm. kind = "Leviathan" | "Mirage"
    -- trả về: "found" / "sail" / "sit" / "buyboat" / "gotoBuy" / "off"
    function S3.SearchStep(kind)
        local found = (kind == "Mirage") and S3.Mirage() or S3.FrozenDimension()
        if found then
            if SET.TeleportWhenFound == true then
                local cf = found:IsA("BasePart") and found.CFrame
                    or (found.PrimaryPart and found.PrimaryPart.CFrame)
                if cf then tp(cf * CFrame.new(0, 60, 0)) end
            end
            S3.ResetSearch()
            return "found", found
        end

        local boat = S3.Boat()
        if not boat then
            if SET.BuyBoatWhenMissing ~= true then return "noboat" end
            -- chưa có thuyền: ra chỗ mua thuyền (bản gốc: nếu spawn point là Tiki
            -- và đang ở quá xa thì tự chết để hồi sinh gần hơn)
            local r = root()
            if r and S3.Dist(BUY_BOAT_CF.Position) > 1000 and SET.SuicideIfTiki == true
                and S3.LastSpawnIsTiki() then
                local h = hum()
                if h then pcall(function() h.Health = 0 end) end
                return "respawn"
            end
            if r and S3.Dist(BUY_BOAT_CF.Position) > 8 then
                tp(BUY_BOAT_CF)
                return "gotoBuy"
            end
            S3.BuyBoat()
            return "buyboat"
        end

        local h = hum()
        if not (h and h.Sit) then
            if S3.Dist(S3.Seat(boat) and S3.Seat(boat).Position) > 40 then
                tp(S3.Seat(boat).CFrame * CFrame.new(0, 1, 0))
                return "sit"
            end
            S3.Sit(boat)
            return "sit"
        end

        S3.NoclipBoat(boat)
        S3.MoveBoat(boat, S3.NextGoal())
        return "sail", boat
    end

    -- ------------------------------------------------ Leviathan: cấu trúc thật
    -- workspace.SeaBeasts chứa: "Leviathan" (thân, có thuộc tính Armored),
    -- "Leviathan Tail" (đuôi, có thuộc tính HealthEnabled),
    -- "Leviathan Segment" ×N (mỗi khúc có thuộc tính SegmentId + Health + Hitbox11)
    function S3.PartHealth(p)
        if not p then return nil end
        local h = p:FindFirstChild("Health")
        if not h then return nil end
        return tonumber(h.Value)
    end

    -- DetectLeviathan của bản gốc, giữ đúng thứ tự ưu tiên:
    -- đuôi (đang bật máu) -> thân (khi đã PHÁ GIÁP) -> khúc theo SegmentId
    function S3.DetectLeviathan(folder, segId)
        if not folder then return nil end
        for _, p in ipairs(folder:GetChildren()) do
            if p.Name == "Leviathan Tail" and p:GetAttribute("HealthEnabled") then
                local hp = S3.PartHealth(p)
                if hp and hp > 0 then return p end
            end
        end
        for _, p in ipairs(folder:GetChildren()) do
            if p.Name == "Leviathan" and not p:GetAttribute("Armored") then
                local hp = S3.PartHealth(p)
                if hp and hp > 0 then return p end
            end
        end
        if segId then
            for _, p in ipairs(folder:GetChildren()) do
                if p.Name == "Leviathan Segment" and p:GetAttribute("SegmentId") == segId then
                    local hp = S3.PartHealth(p)
                    if hp and hp > 0 then return p end
                end
            end
        end
        return nil
    end

    -- đếm sát thương đã gây lên khúc (thay cho hook DmgCounter của bản gốc)
    S3.DmgBase = setmetatable({}, { __mode = "k" })

    function S3.DamageDealt(part)
        if not part then return 0 end
        local hp = S3.PartHealth(part)
        if not hp then return 0 end
        local base = S3.DmgBase[part]
        if not base or hp > base then
            S3.DmgBase[part] = hp     -- máu hồi/đổi khúc thì lấy mốc mới
            return 0
        end
        return base - hp
    end

    -- MultiSegmentLeviathan: khúc còn máu và CHƯA bị mình đánh đủ ngưỡng
    function S3.MultiSegmentLeviathan(folder, segId)
        if not segId then return nil end
        local limit = tonumber(SET.SegmentDamage) or 30000
        if not folder then return nil end
        for _, p in ipairs(folder:GetChildren()) do
            if p.Name == "Leviathan Segment" and p:GetAttribute("SegmentId") == segId then
                local hp = S3.PartHealth(p)
                if hp and hp > 0 and S3.DamageDealt(p) < limit then
                    return p
                end
            end
        end
        return nil
    end

    function S3.Folder()
        return workspace:FindFirstChild("SeaBeasts")
    end

    -- loại mục tiêu suy ra từ TÊN part (thân / khúc / đuôi) để StatusText báo đúng
    function S3.KindOf(p)
        if not p then return nil end
        if p.Name == "Leviathan" then return "body" end
        if p.Name == "Leviathan Segment" then return "segment" end
        if p.Name == "Leviathan Tail" then return "tail" end
        return "part"
    end

    -- thứ tự đánh: khi bật multi-segment thì quét khúc 2 -> 3 -> 4 (đúng bản gốc),
    -- mỗi khúc đánh tới khi đủ ngưỡng sát thương mới sang khúc kế
    function S3.Target()
        local f = S3.Folder()
        if not f then return nil end
        if SET.MultiSegments == true then
            for _, id in ipairs(SET.SegmentOrder or { 2, 3, 4 }) do
                local p = S3.MultiSegmentLeviathan(f, id)
                if p then return p, S3.KindOf(p) end
            end
        end
        for _, id in ipairs(SET.SegmentOrder or { 2, 3, 4 }) do
            local p = S3.DetectLeviathan(f, id)
            if p then return p, S3.KindOf(p) end
        end
        local p = S3.DetectLeviathan(f)
        if p then return p, S3.KindOf(p) end
        return nil
    end

    -- điểm ngắm: bản gốc luôn ngắm Hitbox11 của khúc/thân
    function S3.AimPart(part)
        if not part then return nil end
        return part:FindFirstChild("Hitbox11") or part
    end

    function S3.StandCFrame(part)
        local hrp = part and part:FindFirstChild("HumanoidRootPart")
        if not hrp then return nil end
        local y = tonumber(SET.StandY) or 142
        if part.Name == "Leviathan" then y = 140 end   -- thân thấp hơn khúc 2 stud
        return CFrame.new(hrp.Position.X, y, hrp.Position.Z)
    end

    -- một nhịp đánh. trả về true nếu có đánh
    function S3.AttackStep(part)
        if not part or not part.Parent then return false end
        local hp = S3.PartHealth(part)
        if hp and hp <= 0 then return false end

        local aim = S3.AimPart(part)
        local stand = S3.StandCFrame(part)
        if stand then tp(stand) end
        if aim and aim:IsA("BasePart") then
            -- hook ngắm của hub đọc biến toàn cục MousePos
            MousePos = aim.Position
            env.MousePos = aim.Position
        end

        if SET.UseM1Dragonstorm == true and type(env.LDZ_ShootGun) == "function" then
            if aim then
                local ok = pcall(env.LDZ_ShootGun, aim, env.PreferSeaGun or "Dragonstorm")
                if ok then return true end
            end
        end

        if SET.UseM1Fruit == true then
            local nm = S2() and S2().NameWeapon and S2().NameWeapon("Blox Fruit") or nil
            if nm then
                pcall(function() EquipWeapon(nm) end)
                local c = char()
                local tool = c and c:FindFirstChild(nm)
                if tool and tool:FindFirstChild("LeftClickRemote") then
                    pcall(function()
                        tool.LeftClickRemote:FireServer(aim or part)
                    end)
                    return true
                end
            end
        end

        -- đường đánh tay: tung chiêu khi đủ gần (giống vòng Leviathan cũ của hub)
        if aim and S3.Dist(aim.Position) <= (tonumber(SET.SkillRange) or 400) then
            if type(Useskills) == "function" then
                pcall(function()
                    if type(CheckF) == "function" and CheckF() then
                        if type(weaponSc) == "function" then weaponSc("Blox Fruit") end
                        Useskills("Blox Fruit", "Z"); Useskills("Blox Fruit", "X"); Useskills("Blox Fruit", "C")
                    else
                        Useskills("Melee", "Z"); Useskills("Melee", "X"); Useskills("Melee", "C")
                        Useskills("Sword", "Z"); Useskills("Sword", "X")
                        Useskills("Blox Fruit", "Z"); Useskills("Blox Fruit", "X"); Useskills("Blox Fruit", "C")
                        Useskills("Gun", "Z"); Useskills("Gun", "X")
                    end
                end)
                return true
            end
        end
        return false
    end

    -- --------------------------------------------- Auto Start Leviathan (mở cổng)
    -- bản gốc: tìm NPC "Frozen Watcher" trong workspace.NPCs / ReplicatedStorage.NPCs,
    -- lại gần < 8 stud thì gọi remote OpenLeviathanGate
    function S3.FrozenWatcher()
        local function scan(parent)
            if not parent then return nil end
            for _, n in ipairs(parent:GetChildren()) do
                if n.Name == "Frozen Watcher" then return n end
            end
            return nil
        end
        local rs = RSvc()
        return scan(workspace:FindFirstChild("NPCs"))
            or scan(rs and rs:FindFirstChild("NPCs"))
    end

    function S3.StartStep()
        if not S3.FrozenDimension() then return "noevent" end
        local npc = S3.FrozenWatcher()
        if not npc then return "nowatcher" end
        local hrp = npc:FindFirstChild("HumanoidRootPart")
        if not hrp then return "nowatcher" end
        if S3.Dist(hrp.Position) < 8 then
            local ok = pcall(function()
                RSvc().Remotes.CommF_:InvokeServer("OpenLeviathanGate")
            end)
            return ok and "opened" or "error"
        end
        tp(hrp.CFrame)
        return "goto"
    end

    -- ---------------------------------------------------------------- trạng thái
    function S3.Stats()
        local f = S3.Folder()
        local tail, body, armored, segs = 0, 0, 0, {}
        if f then
            for _, p in ipairs(f:GetChildren()) do
                if p.Name == "Leviathan Tail" then
                    tail = tail + 1
                elseif p.Name == "Leviathan" then
                    body = body + 1
                    if p:GetAttribute("Armored") then armored = armored + 1 end
                elseif p.Name == "Leviathan Segment" then
                    local id = p:GetAttribute("SegmentId")
                    segs[id or "?"] = (segs[id or "?"] or 0) + 1
                end
            end
        end
        local segList = {}
        for id, n in pairs(segs) do segList[#segList + 1] = tostring(id) .. ":" .. n end
        table.sort(segList)
        return {
            frozen = S3.FrozenDimension() ~= nil,
            mirage = S3.Mirage() ~= nil,
            tail = tail, body = body, armored = armored,
            segments = table.concat(segList, " "),
            boat = S3.Boat() ~= nil,
            heading = S3.Heading,
            far = math.floor(S3.FarFromOrigin()),
        }
    end

    function S3.StatusText()
        local st = S3.Stats()
        local busy = {}
        if SET.AutoFindLeviathan == true then busy[#busy + 1] = "tìm Leviathan" end
        if SET.AutoFindMirage == true then busy[#busy + 1] = "tìm Mirage" end
        if SET.AutoStart == true then busy[#busy + 1] = "mở cổng" end
        if SET.AutoAttack == true then busy[#busy + 1] = "đánh Leviathan" end
        local head = (#busy > 0) and table.concat(busy, " · ") or "Tắt"
        local ev = {}
        ev[#ev + 1] = st.frozen and "Frozen Dimension: có" or "Frozen Dimension: chưa"
        ev[#ev + 1] = st.mirage and "Mirage: có" or "Mirage: chưa"
        return string.format("%s | %s | %s | thân %d (giáp %d) · đuôi %d · khúc %s | thuyền: %s",
            head, ev[1], ev[2], st.body, st.armored, st.tail,
            (st.segments == "") and "0" or st.segments,
            st.boat and "có" or "không")
    end

    -- ------------------------------------------------------- vòng chạy nền
    -- UI bật/tắt bằng SET; mỗi hàm dưới đây là MỘT nhịp để dễ kiểm thử
    function S3.TickFindLeviathan()
        if SET.AutoFindLeviathan ~= true then return "off" end
        return S3.SearchStep("Leviathan")
    end

    function S3.TickFindMirage()
        if SET.AutoFindMirage ~= true then return "off" end
        -- cờ này để vòng noclip thuyền sẵn có của hub cùng tắt va chạm
        _G.FindMirage = true
        return S3.SearchStep("Mirage")
    end

    function S3.TickStart()
        if SET.AutoStart ~= true then return "off" end
        return S3.StartStep()
    end

    function S3.TickAttack()
        if SET.AutoAttack ~= true then return "off" end
        -- ô "Auto Attack Leviathan" cũ (_G.Leviathan1) mà đang bật thì nhường nó,
        -- tránh hai vòng lặp giành nhau vị trí đứng
        if _G.Leviathan1 == true then
            S3.Notify("Đang tắt ô 'Auto Attack Leviathan' cũ thì engine mới mới chạy (tránh 2 vòng lặp giành nhau).")
            return "old-on"
        end
        local part = S3.Target()
        if not part then return "notarget" end
        S3.DamageDealt(part)             -- lấy mốc máu trước khi đánh
        if S3.AttackStep(part) then return "hit" end
        return "aim"
    end

    function S3.StopAll()
        SET.AutoFindLeviathan = false
        SET.AutoFindMirage = false
        SET.AutoStart = false
        SET.AutoAttack = false
        _G.FindMirage = false
        S3.ResetSearch()
    end
end
--[[======================================================================================
    HẮC BÀO HUB — NÂNG CẤP RACE V2 / V3  (đợt 8, port từ ToshiroXzk Hub)
    ------------------------------------------------------------------------
    Script gốc KHÔNG có gì về Race: grep "Alchemist" / "Wenlocktoad" / "CheckRace"
    = 0 kết quả. ToshiroXzk có đủ: CheckRace() (24555), UpgradeRaceV2AndV3() (24626),
    AutoMinkV2 (24468), AutoFishV2 (24525), AutoQuestBarito (11048).

    CÁCH PORT:
      * giữ nguyên DÃY REMOTE của donor (đó là phần "não", không thể đoán):
          - Alchemist   "1" -> 0 / 1 / 2 / -2 (V2 xong)
          - Wenlocktoad "1" -> 0 / 2 / -1 / 1 / -2 (V3 xong)
      * thay toàn bộ phần DI CHUYỂN + ĐÁNH bằng primitive sẵn có của Hắc Bào:
          _tp() (dòng 1878), LDZFindMob (732), LDZKillMobLoop (6108),
          LDZGotoSpawn, Attack.Kill (2696), Attack.KillSea (1942), Hop (783).
        => KHÔNG dùng toTarget/TweenManager/manageTween của donor (chúng cần
           LPH_ATTRIBUTES, FloatForce, VM(NONE) - script này không có).
      * gộp 6 nhánh V3 theo race (Human/Mink/Cyborg/Fishman/Skypiea/Ghoul) vào
        MỘT hàm StepV3() chạy theo nhịp, không spawn 6 vòng lặp.

    LỆCH CÓ CHỦ ĐÍCH SO VỚI DONOR:
      1. donor gọi InvokeServer mỗi 0.1s trong while-loop -> rất dễ bị server
         throttle/kick. Ở đây memo 2 giây mới hỏi lại trạng thái một lần.
      2. Skypiea V3 / Ghoul V3 phải GIẾT NGƯỜI THẬT (PVP). donor bật sẵn; ở đây
         mặc định TẮT (SET.AllowPvp = false) và hiện thông báo giải thích, vì tự
         động bật PVP rồi đi giết người chơi khác là thứ người dùng phải tự chọn.
      3. Race V4 (Temple of Time + trial) KHÔNG nằm ở đây - donor5 tự động phần
         vào đền (BorrowTempleOfTime/EnterTempleOfTime) nhưng phần trial là một
         khối riêng rất lớn; tách sang đợt sau.
      4. không dùng bảng BlBossHuman "nhớ boss đã giết" của donor (nó chỉ để khỏi
         đếm lại); ở đây đọc thẳng trạng thái remote nên không cần.
========================================================================================]]
do
    local RSvc = function() return game:GetService("ReplicatedStorage") end
    local VIM  = game:GetService("VirtualInputManager")
    local CollS = game:GetService("CollectionService")

    local R = {}
    R.Version = "race-2.0"

    ------------------------------------------------------------------ SETTINGS
    local SET = {
        Engine        = "ToshiroXzk",  -- "ToshiroXzk" | "Tắt"
        AutoV2        = false,         -- Alchemist: V1 -> V2
        AutoV3        = false,         -- Wenlocktoad: V2 -> V3
        AllowPvp      = false,         -- Skypiea/Ghoul V3 = giết người chơi khác
        FishSeaBeast  = true,          -- Fishman V3: tự diệt Sea Beast
        MinkChests    = 12,            -- Mink V3: số rương cần mở
        Notify        = true,
        StatusText    = true,
        PollEvery     = 2,             -- giây giữa 2 lần hỏi remote (donor: 0.1)
    }
    R.SET = SET

    ------------------------------------------------------------------ CONFIG
    local function GC(k, d)
        local ok, v = pcall(function() return GetConfig("Race" .. k, d) end)
        if ok and v ~= nil then return v end
        return d
    end
    local function SC(k, v) pcall(function() SetConfig("Race" .. k, v) end) end

    SET.Engine       = GC("Engine", SET.Engine)
    SET.AutoV2       = GC("AutoV2", false)
    SET.AutoV3       = GC("AutoV3", false)
    SET.AllowPvp     = GC("AllowPvp", false)
    SET.FishSeaBeast = GC("FishSeaBeast", true)
    SET.MinkChests   = GC("MinkChests", 12)
    SET.Notify       = GC("Notify", true)
    SET.StatusText   = GC("StatusText", true)

    getgenv().LDZRace    = R
    getgenv().LDZRaceSet = SET

    ------------------------------------------------------------- TRẠNG THÁI
    local st = {
        race = "?", version = "?", step = "chờ", last = 0, note = "",
        alch = nil, wen = nil, chests = 0, killed = {}, pvpWarned = false,
        errCount = 0, lastErr = "",
    }
    R.State = st

    ------------------------------------------------------------- TIỆN ÍCH
    local function Char()
        local p = Players.LocalPlayer
        return p and p.Character
    end
    R.Char = Char

    local function HRP()
        local c = Char()
        return c and c:FindFirstChild("HumanoidRootPart")
    end
    R.HRP = HRP

    local function CommF()
        local r = RSvc():FindFirstChild("Remotes")
        return r and r:FindFirstChild("CommF_")
    end
    R.CommF = CommF

    -- mọi InvokeServer đều qua đây: pcall + ghi log lỗi (không bao giờ crash script)
    -- LƯU Ý: không được viết pcall(function() f:InvokeServer(...) end) — hàm ẩn
    -- đó KHÔNG phải vararg nên Luau báo "Cannot use '...' outside of a vararg
    -- function". Phải đóng gói tham số ra bảng rồi unpack bên trong.
    local function Invoke(...)
        local f = CommF()
        if not f then return nil, "no CommF_" end
        local args = table.pack(...)
        local ok, res = pcall(function()
            return f:InvokeServer(table.unpack(args, 1, args.n))
        end)
        if not ok then return nil, tostring(res) end
        return res
    end
    R.Invoke = Invoke

    local function Fire(...)
        local f = CommF()
        if not f then return false end
        local args = table.pack(...)
        local ok = pcall(function() f:FireServer(table.unpack(args, 1, args.n)) end)
        return ok
    end
    R.Fire = Fire

    local function Data(name)
        local p = Players.LocalPlayer
        local d = p and p:FindFirstChild("Data")
        return d and d:FindFirstChild(name)
    end

    function R.Beli()
        local b = Data("Beli")
        return (b and tonumber(b.Value)) or 0
    end

    function R.RaceName()
        local r = Data("Race")
        local n = r and r.Value
        if type(n) == "string" and n ~= "" then return n end
        return "?"
    end

    function R.Level()
        local l = Data("Level")
        return (l and tonumber(l.Value)) or 0
    end

    -- tên vật phẩm trong Blox Fruits có thể lệch khoảng trắng ("Flower 1")
    function R.HasItem(want)
        if type(want) ~= "string" or want == "" then return false end
        local p = Players.LocalPlayer
        local c = Char()
        local low = string.lower(want)
        for _, bag in ipairs({ p:FindFirstChild("Backpack"), c }) do
            if bag then
                for _, it in ipairs(bag:GetChildren()) do
                    if it.Name == want or string.lower(it.Name) == low then return true end
                end
            end
        end
        return false
    end

    local function Notify(content, title)
        if not SET.Notify then return end
        pcall(function()
            Window:Notify({
                Title   = title or "Hắc Bào Hub",
                Content = tostring(content),
                Image   = getgenv().LDZ_UIAvatar or "rbxassetid://91483325297462",
                Duration = 4,
            })
        end)
    end
    R.Notify = Notify

    local function say(step, note)
        st.step, st.note, st.last = tostring(step), note or "", tick()
    end
    R.Say = say

    -- dịch chuyển: ưu tiên _tp của Hắc Bào (có noclip + chống kẹt), dự phòng HRP
    local function TP(cf)
        if not cf then return false end
        if type(_tp) == "function" then
            local ok = pcall(_tp, cf)
            if ok then return true end
        end
        local h = HRP()
        if h then h.CFrame = cf return true end
        return false
    end
    R.TP = TP

    local function DistTo(pos)
        local h = HRP()
        if not (h and pos) then return math.huge end
        return (h.Position - pos).Magnitude
    end
    R.DistTo = DistTo

    ------------------------------------------------------------------ RACE
    -- donor5 CheckRace() @24555: giữ nguyên luật đọc
    function R.Check(force)
        if not force and (tick() - (st.chkAt or 0)) < SET.PollEvery then
            return st.version
        end
        st.chkAt = tick()
        local c = Char()
        if c and c:FindFirstChild("RaceTransformed") then
            st.version, st.alch, st.wen = "V4", -2, -2
            return "V4"
        end
        local wen = Invoke("Wenlocktoad", "1")
        local alc = Invoke("Alchemist", "1")
        st.wen, st.alch = wen, alc
        local v = "V1"
        if wen == -2 then v = "V3"
        elseif alc == -2 then v = "V2" end
        st.version = v
        st.race = R.RaceName()
        return v
    end

    ------------------------------------------------------- DIỆT QUÁI / BOSS
    -- dùng lại engine farm sẵn có để không nhân đôi logic đánh
    function R.KillMobNamed(name, once)
        if type(name) ~= "string" or name == "" then return "noname" end
        local mob = (type(LDZFindMob) == "function") and LDZFindMob(name) or nil
        if mob and mob:FindFirstChildOfClass("Humanoid") then
            if type(LDZKillMobLoop) == "function" and not once then
                LDZKillMobLoop(mob, name)
            else
                if type(Attack) == "table" and Attack.Kill then
                    for _ = 1, 40 do
                        if not mob.Parent then break end
                        local hum = mob:FindFirstChildOfClass("Humanoid")
                        if not hum or hum.Health <= 0 then break end
                        Attack.Kill(mob, true)
                        task.wait(0.1)
                    end
                end
            end
            st.killed[name] = (st.killed[name] or 0) + 1
            return "killed"
        end
        if type(LDZGotoSpawn) == "function" then
            LDZGotoSpawn(name)
            return "goto"
        end
        return "nomob"
    end

    -- tìm boss theo tên trong workspace (Jeremy / Orbitus / Diamond ...)
    function R.FindBossNamed(names)
        local want = {}
        for _, n in ipairs(names or {}) do want[string.lower(n)] = n end
        local h = HRP()
        local best, bestD = nil, math.huge
        for _, m in ipairs(workspace:GetChildren()) do
            if m:IsA("Model") then
                local real = want[string.lower(m.Name)]
                if real then
                    local hum = m:FindFirstChildOfClass("Humanoid")
                    local root = m:FindFirstChild("HumanoidRootPart")
                    if hum and root and hum.Health > 0 then
                        local d = h and (root.Position - h.Position).Magnitude or 0
                        if d < bestD then bestD, best = d, m end
                    end
                end
            end
        end
        return best, bestD
    end

    function R.KillBossNamed(names)
        local boss = R.FindBossNamed(names)
        if not boss then return "noboss" end
        local root = boss:FindFirstChild("HumanoidRootPart")
        if root and DistTo(root.Position) > 60 then
            TP(root.CFrame * CFrame.new(0, 15, 0))
            return "gotoboss"
        end
        if type(Attack) == "table" and Attack.Kill then
            for _ = 1, 60 do
                if not boss.Parent then break end
                local hum = boss:FindFirstChildOfClass("Humanoid")
                if not hum or hum.Health <= 0 then break end
                Attack.Kill(boss, true)
                task.wait(0.1)
            end
        end
        st.killed[boss.Name] = (st.killed[boss.Name] or 0) + 1
        return "killedboss"
    end

    ------------------------------------------------------------- RƯƠNG (MINK)
    -- Auto Chest của Hắc Bào gắn tag "_ChestTagged"; nếu chưa có tag thì tự quét
    function R.NearestChest()
        local h = HRP()
        local best, bestD = nil, math.huge
        local pool = {}
        for _, c in ipairs(CollS:GetTagged("_ChestTagged")) do table.insert(pool, c) end
        if #pool == 0 then
            for _, c in ipairs(workspace:GetChildren()) do
                local n = string.lower(c.Name)
                if (string.find(n, "chest", 1, true) or n == "chest1" or n == "chest2"
                    or n == "chest3") and not c:GetAttribute("IsDisabled") then
                    table.insert(pool, c)
                end
            end
        end
        for _, c in ipairs(pool) do
            if not c:GetAttribute("IsDisabled") then
                local piv
                if c:IsA("BasePart") then piv = c.CFrame
                elseif c:IsA("Model") then
                    local ok, p = pcall(function() return c:GetPivot() end)
                    piv = ok and p or (c.PrimaryPart and c.PrimaryPart.CFrame)
                end
                if piv and h then
                    local d = (piv.Position - h.Position).Magnitude
                    if d < bestD then bestD, best = d, { obj = c, cf = piv } end
                end
            end
        end
        return best, bestD
    end

    function R.OpenChest(info)
        if not info then return "nochest" end
        local h = HRP()
        if not h then return "nochar" end
        if DistTo(info.cf.Position) > 6 then
            if type(topos) == "function" then pcall(topos, info.cf, 2) else TP(info.cf) end
            return "gotoc"
        end
        pcall(function() VIM:SendKeyEvent(true, Enum.KeyCode.Space, false, game) end)
        task.wait(0.08)
        pcall(function() VIM:SendKeyEvent(false, Enum.KeyCode.Space, false, game) end)
        st.chests = st.chests + 1
        return "opened"
    end

    ---------------------------------------------------- TRÁI ÁC QUỶ (CYBORG)
    function R.FruitInInventory()
        local p = Players.LocalPlayer
        local d = p:FindFirstChild("Data")
        local fr = d and d:FindFirstChild("Fruits")
        local inv = fr and fr:FindFirstChild("Inventory")
        if not inv then return nil end
        for _, v in ipairs(inv:GetChildren()) do
            local n = (v:IsA("StringValue") and v.Value) or v.Name
            if type(n) == "string" and n ~= "" and n ~= "Inventory" then return n end
        end
        return nil
    end

    function R.HasFruitEquipped()
        local c = Char()
        if not c then return false end
        for _, t in ipairs(c:GetChildren()) do
            if t:IsA("Tool") and (t:GetAttribute("Fruit") or t:GetAttribute("FruitPrice")
                or string.find(string.lower(t.Name), "fruit", 1, true)) then
                return true
            end
        end
        return false
    end

    function R.LoadAnyFruit()
        if R.HasFruitEquipped() then return "hasfruit" end
        local name = R.FruitInInventory()
        if not name then return "nofruit" end
        -- script này đang gọi theo dạng ("F_", "LoadFruit", tên) - giữ nguyên
        local res = Invoke("F_", "LoadFruit", name)
        if res == nil then return "loadfail" end
        return "loaded:" .. tostring(name)
    end

    ------------------------------------------------- SEA BEAST (FISHMAN V3)
    function R.FindSeaBeast()
        local folder = workspace:FindFirstChild("SeaBeasts")
        if not folder then return nil end
        local h = HRP()
        local best, bestD = nil, math.huge
        for _, m in ipairs(folder:GetChildren()) do
            if m:IsA("Model") then
                local hum = m:FindFirstChildOfClass("Humanoid")
                local root = m:FindFirstChild("HumanoidRootPart")
                if hum and root and hum.Health > 0 then
                    local d = h and (root.Position - h.Position).Magnitude or 0
                    if d < bestD then bestD, best = d, m end
                end
            end
        end
        return best, bestD
    end

    function R.KillSeaBeast()
        if not SET.FishSeaBeast then return "disabled" end
        local sb = R.FindSeaBeast()
        if not sb then
            -- chưa có Sea Beast: gọi engine săn biển nếu người dùng đang bật
            return "nobeast"
        end
        local root = sb:FindFirstChild("HumanoidRootPart")
        if root and DistTo(root.Position) > 120 then
            TP(root.CFrame * CFrame.new(0, 40, 0))
            return "gotosb"
        end
        local killer = (type(Attack) == "table" and Attack.KillSea) or (type(Attack) == "table" and Attack.Kill)
        if killer then
            for _ = 1, 60 do
                if not sb.Parent then break end
                local hum = sb:FindFirstChildOfClass("Humanoid")
                if not hum or hum.Health <= 0 then break end
                pcall(killer, sb, true)
                task.wait(0.1)
            end
        end
        st.killed[sb.Name] = (st.killed[sb.Name] or 0) + 1
        return "killedsb"
    end

    ------------------------------------------------ PVP (SKYPIEA / GHOUL V3)
    -- donor5: DetectPlayerAngel / DetectPlayerGhoul + EnablePvp + AutoAllSkill.
    -- Ở đây mặc định TẮT vì đây là giết người chơi thật.
    -- Players:GetPlayers() luon co trong Roblox that, nhung mock/executor la co
    -- the thieu -> du phong bang GetChildren de engine khong bao gio nil-call
    local function AllPlayers()
        local gp = Players.GetPlayers
        if type(gp) == "function" then
            local ok, list = pcall(function() return Players:GetPlayers() end)
            if ok and type(list) == "table" then return list end
        end
        return Players:GetChildren()
    end

    function R.FindPlayerOfRace(race)
        local seen = st.pvpSkip or {}
        for _, p in ipairs(AllPlayers()) do
            if p ~= Players.LocalPlayer and not seen[p.Name] then
                local d = p:FindFirstChild("Data")
                local rv = d and d:FindFirstChild("Race")
                local c = p.Character
                local hum = c and c:FindFirstChildOfClass("Humanoid")
                if rv and rv.Value == race and hum and hum.Health > 0 then
                    return p
                end
            end
        end
        return nil
    end

    function R.KillPlayerOfRace(race)
        if not SET.AllowPvp then
            if not st.pvpWarned then
                st.pvpWarned = true
                Notify("Race " .. tostring(race) .. " V3 phải GIẾT NGƯỜI CHƠI khác. "
                    .. "Bật ô \"Cho phép PVP\" nếu bạn muốn tự động làm.", "Cần bạn quyết")
            end
            return "needpvp"
        end
        local target = R.FindPlayerOfRace(race)
        if not target then
            if type(Hop) == "function" then pcall(Hop) end
            return "hop"
        end
        Invoke("EnablePvp")
        local c = target.Character
        local root = c and c:FindFirstChild("HumanoidRootPart")
        if not root then return "nopos" end
        local t0 = tick()
        while tick() - t0 < 70 and SET.AllowPvp do
            c = target.Character
            root = c and c:FindFirstChild("HumanoidRootPart")
            local hum = c and c:FindFirstChildOfClass("Humanoid")
            if not (root and hum) or hum.Health <= 0 then break end
            if DistTo(root.Position) < 50 then
                pcall(function() hum.Parent.HumanoidRootPart.CFrame = root.CFrame * CFrame.new(0, 0, 3) end)
                if type(Attack) == "table" and Attack.Kill then pcall(Attack.Kill, hum.Parent, true) end
            else
                TP(root.CFrame * CFrame.new(0, 0, 3))
            end
            task.wait(0.2)
        end
        st.pvpSkip = st.pvpSkip or {}
        st.pvpSkip[target.Name] = true
        return "pvpdone"
    end

    ------------------------------------------------------------------ V1 -> V2
    -- donor5: UpgradeRaceV2AndV3() nhánh m == " V1" (dòng 24637-24712)
    local FLOWER_CF = {
        [1] = "Flower1", [2] = "Flower2", [3] = "Flower3",
    }
    local ALCH_END = CFrame.new(-2777.6001, 72.9661407, -3571.42285)

    function R.StepV2()
        local a = Invoke("Alchemist", "1")
        st.alch = a
        if a == nil then return say("v2:loi", "không gọi được Alchemist") end
        if a == -2 then return say("v2:xong", "đã là Race V2") end

        if not World2 then
            Invoke("TravelDressrosa")
            return say("v2:sangbien2", "Alchemist ở Biển 2 - đang di chuyển")
        end

        if a == 0 then
            if R.Beli() < 500000 then
                Notify("Cần ít nhất 500.000 Beli để lên Race V2 (đang có "
                    .. tostring(R.Beli()) .. ").", "Race V2")
                return say("v2:thiubeli", "cần 500k Beli")
            end
            Invoke("Alchemist", "2")
            return say("v2:trả500k", "đã trả 500k Beli")
        end

        if a == 1 then
            for i = 1, 3 do
                if not R.HasItem("Flower " .. i) then
                    local f = workspace:FindFirstChild(FLOWER_CF[i])
                    if not f then
                        return say("v2:hoa" .. i, "chưa thấy Flower" .. i .. " trong map")
                    end
                    local cf = (f:IsA("BasePart") and f.CFrame)
                        or (f:IsA("Model") and select(2, pcall(function() return f:GetPivot() end)))
                    if cf then TP(cf * CFrame.new(0, 3, 0)) end
                    return say("v2:layhoa" .. i, "đi hái Flower " .. i)
                end
            end
            -- đủ 3 hoa: diệt Swan Pirate
            local r = R.KillMobNamed("Swan Pirate")
            return say("v2:swan", "diệt Swan Pirate (" .. tostring(r) .. ")")
        end

        if a == 2 then
            if DistTo(ALCH_END.Position) < 8 then
                Invoke("Alchemist", "3")
                return say("v2:hoanthanh", "đã nộp cho Alchemist")
            end
            TP(ALCH_END)
            return say("v2:denalch", "đi tới Alchemist")
        end

        -- a == 3 (hoặc khác): cần quest Bartilo - Hắc Bào đã có sẵn "Auto Bartilo"
        if getgenv().AutoBartilo ~= true then
            Notify("Race V2 đang chờ quest Bartilo. Bật ô \"Auto Bartilo\" (tab Farm) "
                .. "để script tự làm.", "Race V2")
        end
        return say("v2:bartilo", "chờ quest Bartilo (Alchemist=" .. tostring(a) .. ")")
    end

    ------------------------------------------------------------------ V2 -> V3
    -- donor5: nhánh else của UpgradeRaceV2AndV3() (dòng 24713-24845)
    local HUMAN_BOSSES = { "Jeremy", "Orbitus", "Diamond" }

    function R.StepV3()
        local w = Invoke("Wenlocktoad", "1")
        st.wen = w
        if w == nil then return say("v3:loi", "không gọi được Wenlocktoad") end
        if w == -2 then return say("v3:xong", "đã là Race V3") end

        if w == 0 then
            Invoke("Wenlocktoad", "2")
            return say("v3:nhanquest", "đã nhận quest V3")
        end
        if w == 2 then
            Invoke("Wenlocktoad", "3")
            return say("v3:traquest", "đã nộp quest V3")
        end
        if w == -1 then
            Notify("Race V3 cần ít nhất 2.000.000 Beli (đang có " .. tostring(R.Beli()) .. ").",
                "Race V3")
            return say("v3:thiubeli", "cần 2 triệu Beli")
        end

        local race = R.RaceName()
        st.race = race

        if race == "Human" then
            local r = R.KillBossNamed(HUMAN_BOSSES)
            return say("v3:human", "diệt boss Jeremy/Orbitus/Diamond (" .. tostring(r) .. ")")
        end

        if race == "Mink" then
            if st.chests >= SET.MinkChests then
                return say("v3:mink:du", "đã mở " .. st.chests .. " rương, chờ server cập nhật")
            end
            local info = R.NearestChest()
            if not info then
                if type(Hop) == "function" then pcall(Hop) end
                return say("v3:mink:hop", "hết rương - đổi server")
            end
            local r = R.OpenChest(info)
            return say("v3:mink", "mở rương " .. st.chests .. "/" .. SET.MinkChests
                .. " (" .. tostring(r) .. ")")
        end

        if race == "Cyborg" then
            local r = R.LoadAnyFruit()
            return say("v3:cyborg", "cần 1 trái ác quỷ trong túi (" .. tostring(r) .. ")")
        end

        if race == "Fishman" then
            local r = R.KillSeaBeast()
            return say("v3:fishman", "diệt Sea Beast (" .. tostring(r) .. ")")
        end

        if race == "Skypiea" then
            local r = R.KillPlayerOfRace("Skypiea")
            return say("v3:skypiea", "diệt người chơi Skypiea (" .. tostring(r) .. ")")
        end

        if race == "Ghoul" then
            local r = R.KillPlayerOfRace("Ghoul")
            return say("v3:ghoul", "diệt người chơi Ghoul (" .. tostring(r) .. ")")
        end

        return say("v3:cho", "race " .. tostring(race) .. " - chưa có nhánh tự động")
    end

    ------------------------------------------------------------------ VÒNG LẶP
    function R.Tick()
        if SET.Engine ~= "ToshiroXzk" then return "off" end
        local v = R.Check()
        st.race = R.RaceName()
        if v == "V4" then
            if not st.v4Said then
                st.v4Said = true
                Notify("Bạn đã là Race V4. Phần Temple of Time / trial chưa tự động "
                    .. "(sẽ làm ở đợt sau).", "Race V4")
            end
            return say("v4", "đã là V4")
        end
        if v == "V1" then
            if SET.AutoV2 then return R.StepV2() end
            return say("idle:v1", "đang là V1 - bật \"Tự lên Race V2\" để tự làm")
        end
        if v == "V2" then
            if SET.AutoV3 then return R.StepV3() end
            return say("idle:v2", "đang là V2 - bật \"Tự lên Race V3\" để tự làm")
        end
        return say("idle:v3", "đã là V3")
    end

    function R.Stop()
        SET.AutoV2, SET.AutoV3 = false, false
        SC("AutoV2", false) SC("AutoV3", false)
        st.chests = 0
        say("stopped", "đã dừng nâng cấp Race")
        return true
    end

    function R.Stats()
        return {
            version = st.version, race = st.race, step = st.step, note = st.note,
            alch = st.alch, wen = st.wen, chests = st.chests, beli = R.Beli(),
            engine = SET.Engine, autoV2 = SET.AutoV2, autoV3 = SET.AutoV3,
            pvp = SET.AllowPvp, killed = st.killed, lastErr = st.lastErr,
        }
    end

    function R.StatusText()
        local s = R.Stats()
        return string.format("Race: %s (%s) · Alch=%s · Wen=%s · rương=%s · %s%s",
            tostring(s.version), tostring(s.race), tostring(s.alch), tostring(s.wen),
            tostring(s.chests), tostring(s.step),
            (s.note ~= "" and (": " .. s.note) or ""))
    end

    -- Vòng chạy nền nằm ở blocks_race2_ui.lua (giống khối Leviathan của đợt 7):
    -- engine chỉ là hàm thuần, UI mới là nơi bật/tắt -> dễ test, không spawn thừa.
end
-- ============================================================================
-- SEA EVENT AUTO ALL   (cơ chế port từ redz hub : Blox Fruits)
-- ----------------------------------------------------------------------------
-- Mục Sea Event cũ của Hắc Bào Hub chỉ "dò rồi bay tới", mỗi loại sự kiện một
-- công tắc riêng và không hề biết dùng súng. Khối này thêm:
--   * Săn TẤT CẢ sự kiện biển trong MỘT vòng lặp duy nhất (auto all)
--   * M1 súng + Dragonstorm cho Sea Beast và các loại tàu (redz fn17 ShootGun)
--   * Vị trí đứng né đòn đúng theo redz: Sea Beast 250/400 stud trên mặt nước,
--     tàu đứng trên Engine +25, Terror Shark 250 hoặc né (0,150,30)
--   * Nhận biết mục tiêu đã chết/chìm để bỏ qua (Health / Humanoid / thuộc tính
--     Dead, Sunk / Engine.Y < -15)
--   * Tự né đòn: DodgeSeabeast + TerrorDodge của redz
--
-- Công tắc (nằm ở tab "Sea Event", mục "Auto Sea Event (All)"):
--   getgenv().AutoSeaEventAll      bật/tắt săn tất cả
--   getgenv().UseDragonStormForSea dùng M1 súng Dragonstorm cho SeaBeast/tàu
--   getgenv().DragonStormMode      "Spread Damage" | "Single Damage"
--   getgenv().SeaEventPick         { ["Sea Beast"] = true, ... } loại muốn săn
--   getgenv().SeaEventRange        tầm quét (stud)
--   getgenv().AutoDodgeSeaEvent    tự né kỹ năng của Sea Beast / Terror Shark
--   getgenv().PreferSeaGun         khẩu súng ưu tiên (mặc định "Dragonstorm")
-- ============================================================================
do
    local env = getgenv()
    local lp  = game:GetService("Players").LocalPlayer
    local LDZSea = {}
    env.LDZSea = LDZSea

    -- redz hub tbl15: tên hiển thị -> tên model thật trong workspace
    local ALIAS = {
        ["Sea Beast"]            = "SeaBeast",
        ["Terror Shark"]         = "Terrorshark",
        ["Shark"]                = "Shark",
        ["Piranha"]              = "Piranha",
        ["Fish Crew Member"]     = "Fish Crew Member",
        ["Haunted Crew Member"]  = "Haunted Crew Member",
        ["Pirate Brigade"]       = "PirateBrigade",
        ["Pirate Grand Brigade"] = "PirateGrandBrigade",
        ["Ghost Ship"]           = "FishBoat",
    }
    local REV = {}
    for disp, intern in pairs(ALIAS) do REV[intern] = disp end

    -- redz hub tbl17.BoatList: model TÀU (máu nằm ở Engine, không có Humanoid)
    local SHIP = {
        PirateBrigade = true, PirateGrandBrigade = true, FishBoat = true,
        Guardian = true, ["Grand Brigade"] = true, Sloop = true, ["The Sentinel"] = true,
    }

    -- danh sách đầy đủ để UI tạo công tắc cho từng loại
    local ALL = {
        "Sea Beast", "Terror Shark", "Shark", "Piranha",
        "Fish Crew Member", "Haunted Crew Member",
        "Pirate Brigade", "Pirate Grand Brigade", "Ghost Ship",
    }
    LDZSea.ALL = ALL

    local function folder(nm) return workspace:FindFirstChild(nm) end

    -- mặt nước: redz hub đọc workspace.Map["WaterBase-Plane"]
    local function waterY()
        local mp = folder("Map")
        local pl = mp and mp:FindFirstChild("WaterBase-Plane")
        if pl then return pl.Position.Y end
        return 0
    end

    -- loại sự kiện này người dùng có muốn săn không?
    local function isWanted(disp)
        local pick = env.SeaEventPick
        if type(pick) ~= "table" then return true end
        local any = false
        for _ in pairs(pick) do any = true; break end
        if not any then return true end          -- chưa chọn gì = săn tất cả
        return pick[disp] == true
    end
    LDZSea.Wanted = isWanted

    -- model này thuộc sự kiện nào?
    -- [ĐỢT 7 · SỬA LỖI ĐỢT 5] trong game thật model Sea Beast tên "SeaBeast1"
    -- (xem workspace.SeaBeasts:FindFirstChild("SeaBeast1") ở dòng 3063/11727 của
    -- script gốc, và cả realkid lẫn ToshiroXzk đều so `Name == "SeaBeast1"`).
    -- Bảng REV cũ chỉ có "SeaBeast" nên dispOf trả nil -> LDZSea.Find bỏ qua
    -- Sea Beast, engine cũ KHÔNG BAO GIỜ săn được Sea Beast. Thêm alias ở đây.
    local SEA_ALIAS = { SeaBeast1 = "Sea Beast", SeaBeast = "Sea Beast" }

    local function dispOf(m)
        if not m or not m.Parent then return nil end
        local d = REV[m.Name] or SEA_ALIAS[m.Name]
        if d then return d end
        if SHIP[m.Name] or m:FindFirstChild("Engine") then return m.Name end
        return nil
    end
    LDZSea.DispOf = dispOf

    -- redz hub: mục tiêu đã chết / đã chìm?
    function LDZSea.IsDead(m)
        if not m or not m.Parent then return true end
        if m:GetAttribute("Dead") == true or m:GetAttribute("Sunk") == true then return true end
        local h = m:FindFirstChild("Health")
        if h and (tonumber(h.Value) or 1) <= 0 then return true end
        local hum = m:FindFirstChild("Humanoid")
        if hum then
            if hum:IsA("Humanoid") then
                if hum.Health <= 0 then return true end
            elseif (tonumber(hum.Value) or 1) <= 0 then
                return true
            end
        end
        local eng = m:FindFirstChild("Engine")
        if eng and eng.Position.Y < -15 then return true end
        return false
    end

    -- redz hub gameData:IsEntityAttacking
    local ATTACK_WORDS = { "attack", "slam", "roar", "bite", "charge", "spin", "beam" }
    local function isEntityAttacking(m)
        local hum = m:FindFirstChild("Humanoid")
        if not (hum and hum:IsA("Humanoid")) then return false end
        local ok, tracks = pcall(function() return hum:GetPlayingAnimationTracks() end)
        if not (ok and tracks) then return false end
        for _, t in ipairs(tracks) do
            local a = t.Animation
            local nm = (a and a.Name) and string.lower(tostring(a.Name)) or ""
            for _, w in ipairs(ATTACK_WORDS) do
                if nm:find(w, 1, true) then return true end
            end
        end
        return false
    end

    -- redz hub gameData:DodgeSeabeast - phát hiện Sea Beast đang tung chiêu
    function LDZSea.DodgeSeabeast()
        local sb = folder("SeaBeasts")
        if sb then
            for _, c in ipairs(sb:GetChildren()) do
                if c:FindFirstChild("HumanoidRootPart") and isEntityAttacking(c) then return true end
            end
        end
        local wo = folder("_WorldOrigin")
        if wo then
            for _, c in ipairs(wo:GetChildren()) do
                if c:IsA("BasePart") then
                    local nm = string.lower(c.Name)
                    if nm:find("lightbullet", 1, true) or nm:find("waterbeam", 1, true)
                        or nm:find("beastroar", 1, true) then
                        return true
                    end
                    local okb, hit = pcall(function()
                        return c.BrickColor == BrickColor.new("Toothpaste") and c.Size.Magnitude > 15
                    end)
                    if okb and hit then return true end
                end
            end
        end
        for _, c in ipairs(workspace:GetChildren()) do
            if c:IsA("BasePart") then
                local nm = string.lower(c.Name)
                if nm:find("waterbeam", 1, true) or nm:find("lightbullet", 1, true) then return true end
            end
        end
        return false
    end

    -- redz hub gameData:TerrorDodge - phát hiện Terror Shark đang tung chiêu
    function LDZSea.TerrorDodge()
        local wo = folder("_WorldOrigin")
        if not wo then return false end
        for _, c in ipairs(wo:GetChildren()) do
            local nm = string.lower(c.Name)
            if nm:find("sharkslam", 1, true) or nm:find("spin", 1, true)
                or nm:find("chargemodel", 1, true) then
                return true
            end
        end
        return false
    end

    -- tìm sự kiện gần nhất, còn sống, đúng loại đang bật
    function LDZSea.Find(maxDist)
        local char = lp.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return nil end
        maxDist = tonumber(maxDist) or tonumber(env.SeaEventRange) or 5000
        local best, bestD, bestDisp = nil, maxDist + 1, nil
        local function scan(f)
            if not f then return end
            for _, m in ipairs(f:GetChildren()) do
                local d = dispOf(m)
                if d and isWanted(d) and not LDZSea.IsDead(m) then
                    local part = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Engine")
                        or m:FindFirstChildWhichIsA("BasePart")
                    if part then
                        local dist = (part.Position - hrp.Position).Magnitude
                        if dist < bestD then best, bestD, bestDisp = m, dist, d end
                    end
                end
            end
        end
        scan(folder("Enemies"))
        scan(folder("SeaBeasts"))
        return best, (best and bestD) or nil, bestDisp
    end

    -- bộ phận gần mình nhất (cho chế độ "Single Damage"), có cache 0.5s
    local singleCache = { m = nil, part = nil, t = 0 }
    local function closestPart(m)
        local now = tick()
        if singleCache.m == m and (now - singleCache.t) < 0.5 then return singleCache.part end
        local char = lp.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local best, bestD = nil, nil
        if hrp then
            local ok, list = pcall(function() return m:GetDescendants() end)
            if ok and list then
                for _, c in ipairs(list) do
                    if c:IsA("BasePart") then
                        local d = (c.Position - hrp.Position).Magnitude
                        if not bestD or d < bestD then best, bestD = c, d end
                    end
                end
            end
        end
        singleCache.m, singleCache.part, singleCache.t = m, best, now
        return best
    end

    -- điểm ngắm: "Spread Damage" ngắm giữa model để đạn nổ lan,
    --            "Single Damage" ngắm bộ phận gần nhất để dồn sát thương
    local function gunTarget(m, aimPart)
        -- "Single Damage": ngắm bộ phận gần mình nhất -> dồn sát thương một mục tiêu
        if env.DragonStormMode == "Single Damage" then
            local p = closestPart(m)
            if p then return p end
        end
        -- "Spread Damage": ngắm giữa mục tiêu để đạn nổ lan sang quái đứng cạnh
        if aimPart then return aimPart end
        return m:FindFirstChild("Engine") or m:FindFirstChild("HumanoidRootPart") or m
    end

    -- aimPart: điểm ngắm mặc định (Engine với tàu, HumanoidRootPart với quái)
    local function shootGun(m, aimPart)
        local fn = env.LDZ_ShootGun
        if type(fn) ~= "function" then return false end
        local ok, res = pcall(fn, gunTarget(m, aimPart), env.PreferSeaGun or "Dragonstorm")
        return ok and res == true
    end

    -- redz hub 14360-14520: vị trí đứng + cách đánh cho từng loại sự kiện
    function LDZSea.Engage(m, disp)
        local char = lp.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not (hrp and m and m.Parent) then return false end

        local intern  = ALIAS[disp] or m.Name
        local isShip  = (SHIP[intern] == true) or (m:FindFirstChild("Engine") ~= nil)
        local isBeast = (intern == "SeaBeast") or (m.Name == "SeaBeast1") or (disp == "Sea Beast")
        local useGun  = (env.UseDragonStormForSea == true) and (isShip or isBeast)
        local dodgeOn = (env.AutoDodgeSeaEvent ~= false)

        if useGun then
            local part
            if isShip then
                part = m:FindFirstChild("Engine") or m:FindFirstChildWhichIsA("BasePart")
            else
                part = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart")
            end
            if not part then return false end

            if type(env.LDZ_EquipGun) == "function" then
                pcall(env.LDZ_EquipGun, env.PreferSeaGun or "Dragonstorm")
            end

            local dodge = dodgeOn and LDZSea.DodgeSeabeast()
            local high  = dodge and 400 or 250
            local zoff  = dodge and 20 or 2
            if isShip then
                -- redz: đứng ngay trên Engine của tàu
                topos(part.CFrame * CFrame.new(0, 25, 0))
            elseif math.abs(part.Position.Y - waterY()) <= 175 then
                topos(part.CFrame * CFrame.new(0, high, zoff))
            else
                topos(CFrame.new(part.Position.X, waterY() + high, part.Position.Z))
            end
            return shootGun(m, part)
        end

        -- đường đánh tay: Terror Shark đang tung chiêu thì bay lên né
        local part = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart")
        if part and dodgeOn and intern == "Terrorshark" and LDZSea.TerrorDodge() then
            topos(part.CFrame * CFrame.new(0, 150, 30))
        elseif typeof(Attack) == "table" and typeof(Attack.KillSea) == "function" then
            pcall(function() Attack.KillSea(m, true) end)
        elseif part then
            topos(part.CFrame * CFrame.new(0, 15, 0))
        end
        if typeof(Attack) == "table" and typeof(Attack.Kill) == "function" then
            pcall(function() Attack.Kill(m, true) end)
        end
        return true
    end

    -- ========================================================================
    -- [ĐỢT 7] nối với engine ToshiroXzk (blocks_sea2.lua) khi người dùng chọn
    -- ========================================================================
    local function sea2()
        local S = env.LDZSea2
        if type(S) ~= "table" or not S.Detect then return nil end
        if S.SET and S.SET.Engine ~= "ToshiroXzk" then return nil end
        return S
    end
    LDZSea.Sea2 = sea2

    -- Vị trí đứng lấy theo TeleportSeaEvents của ToshiroXzk (Sea Beast 200+dodge,
    -- tàu -15/-25 ngay dưới Engine, Terrorshark 60 hoặc 200 khi dùng Dragonstorm,
    -- quái đã lặn thì bay lên mốc 140). Cách đánh vẫn dùng engine đợt 5.
    function LDZSea.Engage2(m, disp, S)
        local char = lp.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not (hrp and m and m.Parent) then return false end

        local intern  = ALIAS[disp] or m.Name
        local isShip  = (SHIP[intern] == true) or (m:FindFirstChild("Engine") ~= nil)
        local isBeast = (intern == "SeaBeast") or (m.Name == "SeaBeast1") or (disp == "Sea Beast")
        local useGun  = (env.UseDragonStormForSea == true) and (isShip or isBeast)

        if env.AutoDodgeSeaEvent ~= false then
            if isBeast then
                LDZSea.DodgeSeabeast()
            elseif intern == "Terrorshark" then
                LDZSea.TerrorDodge()
            end
        end

        S.TeleportTo(m)

        if useGun then
            if type(env.LDZ_EquipGun) == "function" then
                pcall(env.LDZ_EquipGun, env.PreferSeaGun or "Dragonstorm")
            end
            local part = m:FindFirstChild("Engine") or m:FindFirstChild("HumanoidRootPart")
                or m:FindFirstChildWhichIsA("BasePart")
            return shootGun(m, part)
        end

        if typeof(Attack) == "table" and typeof(Attack.KillSea) == "function" then
            pcall(function() Attack.KillSea(m, true) end)
        end
        if typeof(Attack) == "table" and typeof(Attack.Kill) == "function" then
            pcall(function() Attack.Kill(m, true) end)
        end
        return true
    end

    -- ---------- vòng lặp chính ----------
    LDZSea.Current, LDZSea.Distance, LDZSea.LastHit = nil, 0, 0
    local cached, cachedAt, cachedDisp = nil, 0, nil

    local function currentTarget()
        local now = tick()
        local S = sea2()

        if S then
            -- điểm khác biệt lớn nhất so với bản cũ: con đang đánh mà CHẾT hoặc
            -- LẶN (và ngoài biển còn con đạt chuẩn khác) thì BỎ NGAY, không đứng chờ
            if cached and S.ShouldLeave(cached) then
                cached, cachedAt, cachedDisp = nil, 0, nil
            end
            if cached and cached.Parent and (now - cachedAt) < 1.5 and not S.IsDead(cached) then
                return cached, cachedDisp
            end
            local m = S.Detect()
            if m and m ~= false and m.Parent then
                cached = m
                cachedAt = now
                cachedDisp = dispOf(m) or m.Name
                return cached, cachedDisp
            end
            cached, cachedAt, cachedDisp = nil, 0, nil
            return nil, nil
        end

        if cached and cached.Parent and (now - cachedAt) < 1.5 and not LDZSea.IsDead(cached) then
            return cached, cachedDisp
        end
        local m, _, disp = LDZSea.Find()
        cached, cachedAt, cachedDisp = m, now, disp
        return m, disp
    end

    task.spawn(function()
        while task.wait() do
            if env.AutoSeaEventAll == true then
                pcall(function()
                    local S = sea2()
                    local m, disp = currentTarget()
                    if not m then
                        LDZSea.Current, LDZSea.Distance = nil, 0
                        if S then
                            local anyOn = false
                            for k, v in pairs(S.SET.Events or {}) do
                                if v == true and k ~= "Only Farm Ship Brigade" then
                                    anyOn = true
                                    break
                                end
                            end
                            if not anyOn then
                                S.WarnOnce("NoSeaEvent",
                                    "Chưa chọn sự kiện nào ở Sea Event > Chọn loại sự kiện.")
                            elseif S.SET.TweenUntilEvent == true then
                                -- "Tween Until Have Sea Event": cứ bay tuần tra
                                -- vùng đã chọn (hoặc Rough Sea) tới khi có sự kiện
                                local rs = (S.SET.RoughSeaTeleport == true) and S.RoughSea() or nil
                                if rs then
                                    S.Go(rs.CFrame * CFrame.new(0, 60, 0))
                                else
                                    S.Go(S.ZoneCFrame())
                                end
                            end
                        end
                        return
                    end
                    LDZSea.Current = disp
                    local char = lp.Character
                    local hrp  = char and char:FindFirstChild("HumanoidRootPart")
                    local part = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Engine")
                        or m:FindFirstChildWhichIsA("BasePart")
                    LDZSea.Distance = (hrp and part) and (part.Position - hrp.Position).Magnitude or 0
                    if S then
                        if S.TooFar(m) then
                            -- "Will Back When over 10km": bị kéo ra xa quá thì về vùng
                            LDZSea.Current = tostring(disp) .. " (quá 10km - quay về)"
                            S.Go(S.ZoneCFrame())
                            return
                        end
                        if LDZSea.Engage2(m, disp, S) then LDZSea.LastHit = tick() end
                    elseif LDZSea.Engage(m, disp) then
                        LDZSea.LastHit = tick()
                    end
                end)
            else
                cached = nil
                LDZSea.Current = nil
                task.wait(0.5)
            end
        end
    end)

    -- để tab "Tổng quan" / đoạn văn trạng thái đọc được
    function LDZSea.StatusText()
        if env.AutoSeaEventAll ~= true then return "Tắt" end
        local S = sea2()
        local mode = (env.UseDragonStormForSea == true) and "M1 DragonStorm" or "Đánh tay"
        if not LDZSea.Current then
            if S and S.SET.TweenUntilEvent == true then
                return string.format("Đang tuần tra %s  ·  %s", tostring(S.SET.Zone), mode)
            end
            return "Đang quét... (không thấy mục tiêu)"
        end
        local extra = tostring(env.DragonStormMode or "Spread Damage")
        if S then
            local st = S.Stats()
            extra = string.format("%s · %d/%d SeaBeast đạt chuẩn · %s",
                tostring(S.SET.Zone), st.qualified, st.beasts, mode)
            if st.roughSea then extra = extra .. " · biển động" end
        end
        return string.format("%s  ·  %.0f stud  ·  %s",
            tostring(LDZSea.Current), LDZSea.Distance or 0, extra)
    end
end
-- ============================================================================
-- RAID — port từ RealKidHub (hàm v284 / v285 + vòng lặp _G.Auto_StartRaid)
-- ----------------------------------------------------------------------------
-- Bản cũ của Hắc Bào Hub tự "khoá" số đảo bằng biến lockedIsland: một khi đã
-- nhận island 4/5 thì giữ nguyên cho tới khi hết quái, không cập nhật lại khi
-- người chơi bị đẩy sang đảo khác; kill aura thì dùng SimulationRadius =
-- math.huge (rất dễ bị server phát hiện) và đổi luôn trạng thái Dead.
--
-- RealKidHub làm gọn và chuẩn hơn, khối này port nguyên cơ chế đó:
--   * v284 -> LDZRaidIslands(): quét workspace._WorldOrigin.Locations, lấy
--     - số đảo GẦN NHẤT  (quyết định chế độ đánh)
--     - đảo có số LỚN NHẤT trong 2000 stud (để bay tới khi hết quái)
--   * v285 -> LDZRaidNearestEnemy(): quái gần nhất trong 1000 stud
--   * đảo 1 -> 3 : Attack.Kill (M1) + BringEnemy() kéo quái về
--   * đảo 4 -> 5 : KILL AURA = Humanoid:ChangeState(15)
--                               + sethiddenproperty(SimulationRadius, 2000)
--
-- Công tắc (tab "Fruit Raid", mục "Raid Attack Mode"):
--   getgenv().RaidAttackMode  "Auto (1-3 M1, 4-5 Kill Aura)" | "M1 All Islands"
--                             | "Kill Aura All Islands"
--   getgenv().RaidSimRadius   bán kính mô phỏng của kill aura (mặc định 2000)
--   getgenv().RaidScanRange   tầm quét quái (mặc định 1000)
--   getgenv().RaidBringEnemy  có kéo quái về khi đánh M1 không (mặc định true)
-- ============================================================================

-- root của nhân vật mình
function LDZRaidMyRoot()
    local c = game.Players.LocalPlayer.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

-- folder chứa các mốc "Island 1".."Island 5" của raid
local function LDZRaidLocations()
    local wo = workspace:FindFirstChild("_WorldOrigin")
    return wo and wo:FindFirstChild("Locations")
end

-- RealKidHub v284: (đảo có số lớn nhất trong 2000 stud), (số đảo gần nhất)
function LDZRaidIslands()
    local hrp  = LDZRaidMyRoot()
    local locs = LDZRaidLocations()
    if not (hrp and locs) then return nil, 0 end

    local minDist, nearNum = math.huge, 0
    local goPart,  goNum   = nil, 0

    for _, c in pairs(locs:GetChildren()) do
        local num = tonumber(string.match(c.Name, "Island (%d+)"))
        if num then
            local d = (c.Position - hrp.Position).Magnitude
            if d < minDist then
                minDist, nearNum = d, num
            end
            if d <= 2000 and goNum < num then
                goPart, goNum = c, num
            end
        end
    end

    return goPart, nearNum
end

-- API cũ của Hắc Bào Hub: part "Island n" gần mình nhất
function IsIslandRaid(cu)
    local hrp  = LDZRaidMyRoot()
    local locs = LDZRaidLocations()
    if not (hrp and locs) then return nil end
    local best, minD = nil, math.huge
    for _, v in pairs(locs:GetChildren()) do
        if v.Name == "Island " .. tostring(cu) then
            local d = (v.Position - hrp.Position).Magnitude
            if d < minD then minD, best = d, v end
        end
    end
    return best
end

-- API cũ: đảo kế tiếp cần bay tới (số lớn nhất còn trong 2000 stud)
function getNextIsland()
    local hrp = LDZRaidMyRoot()
    if not hrp then return nil end
    local bestIsland, bestNum = nil, 0
    for num = 1, 5 do
        local island = IsIslandRaid(num)
        if island and num > bestNum
            and (island.Position - hrp.Position).Magnitude <= 2000 then
            bestNum, bestIsland = num, island
        end
    end
    return bestIsland
end

-- API cũ: số đảo mình đang đứng gần nhất (1..5), nil nếu không có
function getCurrentRaidIsland()
    local _, nearNum = LDZRaidIslands()
    if nearNum == 0 then return nil end
    return nearNum
end

-- RealKidHub v285: quái gần nhất trong `range` stud
function LDZRaidNearestEnemy(range)
    local hrp = LDZRaidMyRoot()
    local ef  = workspace:FindFirstChild("Enemies")
    if not (hrp and ef) then return nil end
    range = tonumber(range) or tonumber(getgenv().RaidScanRange) or 1000

    local best, bestD = nil, range
    for _, c in pairs(ef:GetChildren()) do
        local h   = c:FindFirstChild("HumanoidRootPart")
        local hum = c:FindFirstChild("Humanoid")
        if h and hum and hum.Health > 0 then
            local d = (h.Position - hrp.Position).Magnitude
            if d < bestD then best, bestD = c, d end
        end
    end
    return best
end

-- RealKidHub: kill aura cho đảo 4-5 (ChangeState 15 + SimulationRadius 2000)
function LDZRaidKillAura(enemy)
    if not (enemy and enemy.Parent) then return end
    pcall(function()
        local hum = enemy:FindFirstChild("Humanoid")
        if hum then hum:ChangeState(15) end
    end)
    if sethiddenproperty then
        pcall(function()
            sethiddenproperty(game.Players.LocalPlayer, "SimulationRadius",
                tonumber(getgenv().RaidSimRadius) or 2000)
        end)
    end
end

-- kill aura diện rộng: dọn mọi quái trong tầm (nút "Kill Aura Once" trên UI)
function killAuraAllEnemies()
    local hrp = LDZRaidMyRoot()
    if not hrp then return end
    local ef = workspace:FindFirstChild("Enemies")
    if not ef then return end
    local range = tonumber(getgenv().RaidScanRange) or 1000
    for _, enemy in pairs(ef:GetChildren()) do
        local h   = enemy:FindFirstChild("HumanoidRootPart")
        local hum = enemy:FindFirstChild("Humanoid")
        if h and hum and hum.Health > 0
            and (h.Position - hrp.Position).Magnitude <= range then
            LDZRaidKillAura(enemy)
        end
    end
end

-- chế độ đánh theo số đảo: Auto = đảo 1-3 M1, đảo 4-5 kill aura
function LDZRaidModeWantsM1(islandNum)
    local mode = getgenv().RaidAttackMode or "Auto (1-3 M1, 4-5 Kill Aura)"
    if mode == "M1 All Islands" then return true end
    if mode == "Kill Aura All Islands" then return false end
    return (tonumber(islandNum) or 1) <= 3
end

-- RealKidHub: đánh M1 quái gần nhất rồi kéo phần còn lại về phía mình
-- (nút "Attack Nearby Once" trên UI cũng gọi hàm này)
function attackNearbyEnemies()
    local hrp = LDZRaidMyRoot()
    if not hrp then return false end
    local enemy = LDZRaidNearestEnemy()
    if not enemy then return false end

    if LDZRaidModeWantsM1(getCurrentRaidIsland()) then
        pcall(function() Attack.Kill(enemy, true) end)
        if getgenv().RaidBringEnemy ~= false then
            pcall(function() BringEnemy(nil, hrp.Position, true) end)
        end
    else
        LDZRaidKillAura(enemy)
    end
    return true
end

-- trạng thái cho UI đọc
_G.LDZRaidStatus = { island = 0, mode = "-", enemy = nil, distance = 0 }

spawn(function()
    while task.wait(0.1) do
        if getgenv().AutoFarmRaid then
            pcall(function()
                local hrp = LDZRaidMyRoot()
                if not hrp then return end

                local gui   = game.Players.LocalPlayer:FindFirstChild("PlayerGui")
                local main  = gui and gui:FindFirstChild("Main")
                local hud   = main and main:FindFirstChild("TopHUDList")
                local timer = hud and hud:FindFirstChild("RaidTimer")

                local nearNum  = getCurrentRaidIsland() or 0
                local goIsland = getNextIsland()
                local inRaid   = (timer and timer.Visible) or (goIsland ~= nil)
                if not inRaid then
                    _G.LDZRaidStatus.island, _G.LDZRaidStatus.enemy = 0, nil
                    return
                end

                _G.LDZRaidStatus.island = nearNum
                _G.LDZRaidStatus.mode   = LDZRaidModeWantsM1(nearNum) and "M1" or "Kill Aura"

                local enemy = LDZRaidNearestEnemy()
                if enemy then
                    _G.LDZRaidStatus.enemy = enemy.Name
                    local h = enemy:FindFirstChild("HumanoidRootPart")
                    _G.LDZRaidStatus.distance = h and (h.Position - hrp.Position).Magnitude or 0

                    if LDZRaidModeWantsM1(nearNum) then
                        -- đảo 1 -> 3: đánh M1 như RealKidHub
                        Attack.Kill(enemy, getgenv().AutoFarmRaid)
                        if getgenv().RaidBringEnemy ~= false then
                            BringEnemy(nil, hrp.Position, true)
                        end
                    else
                        -- đảo 4 -> 5: kill aura của RealKidHub
                        LDZRaidKillAura(enemy)
                    end
                else
                    _G.LDZRaidStatus.enemy, _G.LDZRaidStatus.distance = nil, 0
                    -- hết quái ở đảo hiện tại -> bay sang đảo kế tiếp
                    if goIsland and (goIsland.Position - hrp.Position).Magnitude > 150 then
                        topos(goIsland.CFrame * CFrame.new(0, 60, 0))
                    end
                end
            end)
        else
            _G.LDZRaidStatus.island, _G.LDZRaidStatus.enemy = 0, nil
            task.wait(1)
        end
    end
end)

Tabs.FruitRaid:AddToggle({
    Name = "Auto Awaken Fruit",
    Default = GetConfig("ToggleAutoAwakenFruit", false),
    Callback = function(Value)
        getgenv().AutoAwaken = Value
        SetConfig("ToggleAutoAwakenFruit", Value)
    end
})
spawn(function()
    pcall(function()
        while wait() do
            if getgenv().AutoAwaken then
                game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("Awakener", "Check")
                game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("Awakener", "Awaken")
            end
        end
    end)
end)

Tabs.FruitRaid:AddToggle({
    Name = "Auto Teleport To Lab",
    Default = GetConfig("ToggleAutoTeleportLab", false),
    Callback = function(Value)
        getgenv().AutoTeleportLab = Value
        SetConfig("ToggleAutoTeleportLab", Value)
        StopTween(getgenv().AutoTeleportLab)
        while getgenv().AutoTeleportLab do
            wait()
            if World2 and getgenv().AutoTeleportLab then
                topos(CFrame.new(-6438.73535, 250.645355, -4501.50684))
            elseif World3 and getgenv().AutoTeleportLab then
                topos(CFrame.new(-5017.40869, 314.844055, -2823.0127,-0.925743818, 4.48217499e-08, -0.378151238,4.55503146e-09, 1, 1.07377559e-07,0.378151238, 9.7681621e-08, -0.925743818))
            end
        end
    end
})

Tabs.FruitRaid:AddToggle({
    Name = "Auto Buy Chip And Attack Law",
    Default = GetConfig("ToggleAutoLaw", false),
    Callback = function(Value)
        getgenv().AutoLaw = Value
        SetConfig("ToggleAutoLaw", Value)
        StopTween(getgenv().AutoLaw)
    end
})
spawn(function()
    pcall(function()
        while wait() do
            if getgenv().AutoLaw and World2 then
                local player = game:GetService("Players").LocalPlayer
                local char = player.Character
                local backpack = player.Backpack
                local enemies = game:GetService("Workspace").Enemies
                local replicated = game:GetService("ReplicatedStorage")
                if not char:FindFirstChild("Microchip") and
                   not backpack:FindFirstChild("Microchip") and
                   not enemies:FindFirstChild("Order") and
                   not replicated:FindFirstChild("Order") then
                    wait(0.3)
                    replicated.Remotes.CommF_:InvokeServer("BlackbeardReward", "Microchip", "1")
                    replicated.Remotes.CommF_:InvokeServer("BlackbeardReward", "Microchip", "2")
                end
                if not enemies:FindFirstChild("Order") and
                   not replicated:FindFirstChild("Order") then
                    if char:FindFirstChild("Microchip") or backpack:FindFirstChild("Microchip") then
                        fireclickdetector(game:GetService("Workspace").Map.CircleIsland.RaidSummon.Button.Main.ClickDetector)
                    end
                end
                if replicated:FindFirstChild("Order") or enemies:FindFirstChild("Order") then
                    if enemies:FindFirstChild("Order") then
                        for _, i in pairs(enemies:GetChildren()) do
                            if i.Name == "Order" then
                                repeat task.wait()
                                    Attack.Kill(i, getgenv().AutoLaw)
                                until not i.Parent or i.Humanoid.Health <= 0 or getgenv().AutoLaw == false
                            end
                        end
                    elseif replicated:FindFirstChild("Order") then
                        topos(CFrame.new(-6217.2021484375, 28.047645568848, -5053.1357421875))
                    end
                end
            end
        end
    end)
end)

local LP = Players.LocalPlayer
local Char, HRP, Humanoid
local CurrentTween

local SPEED = 300
local SEARCH_DIST = 3000
local MAX_MOB = 6

local function SetChar(c)
    Char = c
    HRP = c:WaitForChild("HumanoidRootPart")
    Humanoid = c:WaitForChild("Humanoid")
    Humanoid.Died:Connect(function()
        getgenv().AutoDungeon = false
        getgenv().AutoFarmRaid = false
        if CurrentTween then
            CurrentTween:Cancel()
            CurrentTween = nil
        end
    end)
end

SetChar(LP.Character or LP.CharacterAdded:Wait())
LP.CharacterAdded:Connect(SetChar)

local function StopVel()
    if HRP then
        HRP.AssemblyLinearVelocity = Vector3.zero
        HRP.AssemblyAngularVelocity = Vector3.zero
    end
end

local function EquipWeapon(name)
    if not name then return end
    local c = LP.Character
    if not c then return end
    local h = c:FindFirstChildOfClass("Humanoid")
    if not h then return end
    local current = c:FindFirstChildOfClass("Tool")
    if current and current.Name == name then return end
    for _, v in ipairs(LP.Backpack:GetChildren()) do
        if v:IsA("Tool") and v.Name == name then
            pcall(function() h:EquipTool(v) end)
            break
        end
    end
end

local function TweenObject(Object, Pos, Speed)
    Speed = Speed or 300
    if not Object or not Pos then return end
    local Distance = (Pos.Position - Object.Position).Magnitude
    local info = TweenInfo.new(Distance / Speed, Enum.EasingStyle.Linear)
    local tween = TweenService:Create(Object, info, {CFrame = Pos})
    tween:Play()
end

local function TweenTo(cf)
    if not HRP or not Humanoid or Humanoid.Health <= 0 then return end
    StopVel()
    EquipWeapon(getgenv().SelectWeapon)
    if CurrentTween then CurrentTween:Cancel() end
    local t = (HRP.Position - cf.Position).Magnitude / SPEED
    CurrentTween = TweenService:Create(
        HRP,
        TweenInfo.new(t, Enum.EasingStyle.Linear),
        {CFrame = cf}
    )
    CurrentTween:Play()
    if HRP:FindFirstChild("AntiGravity") then
        HRP.AntiGravity:Destroy()
    end
    local bv = Instance.new("BodyVelocity", HRP)
    bv.Name = "AntiGravity"
    bv.MaxForce = Vector3.new(0, math.huge, 0)
    bv.Velocity = Vector3.zero
    CurrentTween.Completed:Connect(function()
        if bv and bv.Parent then bv:Destroy() end
    end)
end

local PlayerNameList = {}

local function UpdatePlayerList()
    table.clear(PlayerNameList)
    for _, plr in ipairs(Players:GetPlayers()) do
        PlayerNameList[plr.Name] = true
    end
end

UpdatePlayerList()
Players.PlayerAdded:Connect(UpdatePlayerList)
Players.PlayerRemoving:Connect(UpdatePlayerList)

local function IsPlayerMob(mob)
    if not mob or not mob:IsA("Model") then return false end
    local owner = mob.Name:match("^(.-)'s Shadow$")
    if owner and PlayerNameList[owner] and owner ~= LP.Name then return true end
    for name in pairs(PlayerNameList) do
        if name ~= LP.Name and string.find(mob.Name, name, 1, true) then return true end
    end
    return false
end

local function GetNearestMobs()
    local list = {}
    for _, v in ipairs(workspace.Enemies:GetChildren()) do
        if v:IsA("Model")
        and v:FindFirstChild("Humanoid")
        and v:FindFirstChild("HumanoidRootPart")
        and v.Humanoid.Health > 0
        and not IsPlayerMob(v) then
            local d = (HRP.Position - v.HumanoidRootPart.Position).Magnitude
            if d <= SEARCH_DIST then
                table.insert(list, {mob = v, dist = d})
            end
        end
    end
    table.sort(list, function(a, b) return a.dist < b.dist end)
    local result = {}
    for i = 1, math.min(MAX_MOB, #list) do
        table.insert(result, list[i].mob)
    end
    return result
end

local function BringMobUsingTween(mob, targetCF)
    local hrp = mob:FindFirstChild("HumanoidRootPart")
    local humanoid = mob:FindFirstChild("Humanoid")
    if not hrp or not humanoid then return end
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    local Distance = (hrp.Position - targetCF.Position).Magnitude
    if Distance > 3 and Distance <= 280 then
        TweenObject(hrp, targetCF, 300)
        hrp.CanCollide = false
        if humanoid:FindFirstChild("Animator") then humanoid.Animator:Destroy() end
        pcall(function()
            if LP then sethiddenproperty(LP, "SimulationRadius", math.huge) end
        end)
    else
        hrp.CanCollide = false
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end
end

local function GetNearestExit()
    if not workspace:FindFirstChild("Map") then return end
    if not workspace.Map:FindFirstChild("Dungeon") then return end
    local nearest, minDist = nil, math.huge
    for _, d in ipairs(workspace.Map.Dungeon:GetChildren()) do
        local e = d:FindFirstChild("ExitTeleporter", true)
        if e then
            local pos = e:IsA("BasePart") and e.Position or e.PrimaryPart and e.PrimaryPart.Position
            if pos then
                local dist = (HRP.Position - pos).Magnitude
                if dist < minDist then
                    minDist = dist
                    nearest = e
                end
            end
        end
    end
    return nearest
end

getgenv().AutoDungeon = false

-- ============================================================================
-- UI: RAID ATTACK MODE (port RealKidHub) — chèn CUỐI mục Raid, trước Dungeon
-- ============================================================================
Tabs.FruitRaid:AddSection("Raid Attack Mode")

Tabs.FruitRaid:AddParagraph("How It Works",
    "Port từ RealKidHub. Chế độ Auto: ĐẢO 1 -> 3 đánh M1 + kéo quái về, ĐẢO 4 -> 5 dùng Kill Aura (Humanoid:ChangeState(15) + SimulationRadius). Số đảo đọc trực tiếp từ workspace._WorldOrigin.Locations nên không bao giờ nhận nhầm.")

local LDZRaidStatus = Tabs.FruitRaid:AddParagraph("Raid Status", "Chưa bật Auto Farm Raid")
spawn(function()
    while task.wait(0.5) do
        pcall(function()
            local s = _G.LDZRaidStatus
            if not s then return end
            if getgenv().AutoFarmRaid ~= true then
                LDZRaidStatus:Set("Chưa bật Auto Farm Raid")
            else
                LDZRaidStatus:Set(string.format(
                    "Đảo: %s  ·  Chế độ: %s  ·  Quái: %s  ·  %.0f stud",
                    tostring((s.island ~= 0 and s.island) or "-"),
                    tostring(s.mode or "-"),
                    tostring(s.enemy or "không có"),
                    tonumber(s.distance) or 0))
            end
        end)
    end
end)

getgenv().RaidAttackMode = GetConfig("RaidAttackMode", "Auto (1-3 M1, 4-5 Kill Aura)")
Tabs.FruitRaid:AddDropdown({
    Name = "Attack Mode Per Island",
    Options = { "Auto (1-3 M1, 4-5 Kill Aura)", "M1 All Islands", "Kill Aura All Islands" },
    Default = GetConfig("RaidAttackMode", "Auto (1-3 M1, 4-5 Kill Aura)"),
    Callback = function(Value)
        getgenv().RaidAttackMode = Value
        SetConfig("RaidAttackMode", Value)
    end
})

getgenv().RaidSimRadius = GetConfig("RaidSimRadius", 2000)
Tabs.FruitRaid:AddSlider({
    Name = "Kill Aura Simulation Radius",
    Min = 200,
    Max = 10000,
    Default = GetConfig("RaidSimRadius", 2000),
    Callback = function(Value)
        getgenv().RaidSimRadius = Value
        SetConfig("RaidSimRadius", Value)
    end
})

getgenv().RaidScanRange = GetConfig("RaidScanRange", 1000)
Tabs.FruitRaid:AddSlider({
    Name = "Raid Enemy Scan Range",
    Min = 100,
    Max = 3000,
    Default = GetConfig("RaidScanRange", 1000),
    Callback = function(Value)
        getgenv().RaidScanRange = Value
        SetConfig("RaidScanRange", Value)
    end
})

getgenv().RaidBringEnemy = GetConfig("RaidBringEnemy", true)
Tabs.FruitRaid:AddToggle({
    Name = "Bring Enemies When M1 (Raid)",
    Description = "Kéo quái về phía mình khi đánh M1 ở đảo 1-3",
    Default = GetConfig("RaidBringEnemy", true),
    Callback = function(Value)
        getgenv().RaidBringEnemy = Value
        SetConfig("RaidBringEnemy", Value)
    end
})

Tabs.FruitRaid:AddButton({
    Name = "Attack Nearby Enemies Once",
    Callback = function()
        attackNearbyEnemies()
    end
})

Tabs.FruitRaid:AddButton({
    Name = "Kill Aura Once (Clear Island)",
    Callback = function()
        killAuraAllEnemies()
    end
})
Tabs.FruitRaid:AddSection("Dungeon")

Tabs.FruitRaid:AddButton({
    Name = "Teleport Dungeon Hub",
    Callback = function()
        ReplicatedStorage.Modules.Net["RF/DungeonNPCNetworkFunction"]:InvokeServer("TeleportToDungeonHub")
    end
})

Tabs.FruitRaid:AddToggle({
    Name = "Auto Dungeon",
    Default = GetConfig("ToggleAutoDungeon", false),
    Callback = function(v)
        getgenv().AutoDungeon = v
        SetConfig("ToggleAutoDungeon", v)
    end
})

task.spawn(function()
    while task.wait(0.2) do
        if getgenv().AutoDungeon and HRP and Humanoid and Humanoid.Health > 0 then
            local mobs = GetNearestMobs()
            if #mobs > 0 then
                local baseCF = mobs[1].HumanoidRootPart.CFrame
                for i, mob in ipairs(mobs) do
                    local target = baseCF * CFrame.new(i * 2, 0, 0)
                    BringMobUsingTween(mob, target)
                end
                TweenTo(baseCF * CFrame.new(0, 25, 0))
            else
                local exit = GetNearestExit()
                if exit then
                    if exit:IsA("BasePart") then
                        TweenTo(exit.CFrame)
                    elseif exit.PrimaryPart then
                        TweenTo(exit.PrimaryPart.CFrame)
                    end
                end
            end
        end
    end
end)

Tabs.FruitRaid:AddDropdown({
    Name = "Select Dungeon Pad",
    Options = {"Pad 1", "Pad 2", "Pad 3", "Pad 4"},
    Default = GetConfig("DropdownDungeonPad", "Pad 1"),
    Callback = function(Value)
        SetConfig("DropdownDungeonPad", Value)
        if Value == "Pad 1" then
            getgenv().SelectedDungeonPad = workspace.Map["Simulation Hub"].Pads.DUNGEON_TELEPORTER1.Pad
        elseif Value == "Pad 2" then
            getgenv().SelectedDungeonPad = workspace.Map["Simulation Hub"].Pads.DUNGEON_TELEPORTER2.Pad
        elseif Value == "Pad 3" then
            getgenv().SelectedDungeonPad = workspace.Map["Simulation Hub"].Pads.DUNGEON_TELEPORTER3.Pad
        elseif Value == "Pad 4" then
            getgenv().SelectedDungeonPad = workspace.Map["Simulation Hub"].Pads.DUNGEON_TELEPORTER4.Pad
        end
    end
})

Tabs.FruitRaid:AddToggle({
    Name = "Teleport to Selected Pad",
    Default = GetConfig("ToggleTeleportToPad", false),
    Callback = function(Value)
        getgenv().TeleportToPad = Value
        SetConfig("ToggleTeleportToPad", Value)
    end
})

spawn(function()
    while task.wait(0.1) do
        if getgenv().TeleportToPad and getgenv().SelectedDungeonPad then
            pcall(function()
                if not CurrentTween or CurrentTween.PlaybackState == Enum.PlaybackState.Completed then
                    local padCF = getgenv().SelectedDungeonPad.CFrame
                    TweenTo(padCF)
                end
            end)
        end
        if CurrentTween and CurrentTween.PlaybackState == Enum.PlaybackState.Playing then
            if HRP then
                HRP.AssemblyLinearVelocity = Vector3.zero
                HRP.AssemblyAngularVelocity = Vector3.zero
            end
        end
    end
end)

Tabs.Get:AddSection("Bones / Haki")

Tabs.Get:AddToggle({
    Name = "Auto Trade Bones",
    Default = GetConfig("ToggleAutoTradeBone", false),
    Callback = function(Value)
        getgenv().AutoTradeBone = Value
        SetConfig("ToggleAutoTradeBone", Value)
    end
})
spawn(function()
    while wait() do
        if getgenv().AutoTradeBone then
            local args = {
                "Bones",
                "Buy",
                1,
                1
            }
            game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("CommF_"):InvokeServer(unpack(args))
        end
    end
end)

Tabs.Get:AddToggle({
    Name = "Auto Buy Haki Color",
    Default = GetConfig("ToggleAutoBuyHakiColor", false),
    Callback = function(Value)
        getgenv().AutoBuyHakiColor = Value
        SetConfig("ToggleAutoBuyHakiColor", Value)
    end
})
spawn(function()
    while wait() do
        if getgenv().AutoBuyHakiColor then
            game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("ColorsDealer", "2")
        end
    end
end)

Tabs.Get:AddToggle({
    Name = "Auto Get Rainbow Haki",
    Default = GetConfig("ToggleAutoRainbowHaki", false),
    Callback = function(Value)
        getgenv().AutoRainBowHaki = Value
        SetConfig("ToggleAutoRainbowHaki", Value)
        StopTween(getgenv().AutoRainBowHaki)
    end
})
local plr = game.Players.LocalPlayer
spawn(function()
    pcall(function()
        while wait() do
            if getgenv().AutoRainBowHaki then
                if plr.PlayerGui.Main.Quest.Visible == false then
                    if getgenv().AutoQuestRainBowHaki then
                        replicated.Remotes.CommF_:InvokeServer("HornedMan","Bet")
                    else
                        local Rainbow1 = CFrame.new(-11892.0703125, 930.57672119141, -8760.1591796875)
                        if (plr.Character.HumanoidRootPart.CFrame ~= Rainbow1) then
                            topos(Rainbow1)
                        else
                            wait(1)
                            replicated.Remotes.CommF_:InvokeServer("HornedMan","Bet")
                        end
                    end
                elseif plr.PlayerGui.Main.Quest.Visible == true
                    and string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "Stone") then
                    local v = GetConnectionEnemies("Stone")
                    if v then
                        repeat wait()
                            Attack.Kill(v,getgenv().AutoRainBowHaki)
                        until getgenv().AutoRainBowHaki == false or v.Humanoid.Health <= 0 or not v.Parent or plr.PlayerGui.Main.Quest.Visible == false
                    else
                        topos(CFrame.new(-1086.11621, 38.8425903, 6768.71436))
                    end
                elseif plr.PlayerGui.Main.Quest.Visible == true
                    and string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "Hydra Leader") then
                    local v = GetConnectionEnemies("Hydra Leader")
                    if v then
                        repeat task.wait()
                            Attack.Kill(v,getgenv().AutoRainBowHaki)
                        until getgenv().AutoRainBowHaki == false or v.Humanoid.Health <= 0 or not v.Parent or plr.PlayerGui.Main.Quest.Visible == false
                    else
                        topos(CFrame.new(5821.89794921875, 1019.0950927734375, -73.71923065185547))
                    end
                elseif plr.PlayerGui.Main.Quest.Visible == true
                    and string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "Kilo Admiral") then
                    local v = GetConnectionEnemies("Kilo Admiral")
                    if v then
                        repeat task.wait()
                            Attack.Kill(v,getgenv().AutoRainBowHaki)
                        until getgenv().AutoRainBowHaki == false or v.Humanoid.Health <= 0 or not v.Parent or plr.PlayerGui.Main.Quest.Visible == false
                    else
                        topos(CFrame.new(2877.61743, 423.558685, -7207.31006))
                    end
                elseif plr.PlayerGui.Main.Quest.Visible == true
                    and string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "Captain Elephant") then
                    local v = GetConnectionEnemies("Captain Elephant")
                    if v then
                        repeat task.wait()
                            Attack.Kill(v,getgenv().AutoRainBowHaki)
                        until getgenv().AutoRainBowHaki == false or v.Humanoid.Health <= 0 or not v.Parent or plr.PlayerGui.Main.Quest.Visible == false
                    else
                        topos(CFrame.new(-13376.7578125, 433.28689575195, -8071.392578125))
                    end
                elseif plr.PlayerGui.Main.Quest.Visible == true
                    and string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "Beautiful Pirate") then
                    local v = GetConnectionEnemies("Captain Elephant")
                    if v then
                        repeat task.wait()
                            Attack.Kill(v,getgenv().AutoRainBowHaki)
                        until getgenv().AutoRainBowHaki == false or v.Humanoid.Health <= 0 or not v.Parent or plr.PlayerGui.Main.Quest.Visible == false
                    else
                        topos(CFrame.new(5314.54638671875, 22.562219619750977, -127.06755065917969))
                    end
                end
            end
        end
    end)
end)

Tabs.Get:AddToggle({
    Name = "Auto Quest Get Rainbow Haki",
    Default = GetConfig("ToggleAutoQuestRainbow", false),
    Callback = function(Value)
        getgenv().AutoQuestRainBowHaki = Value
        SetConfig("ToggleAutoQuestRainbow", Value)
    end
})

Tabs.Get:AddSection("Sword")

Tabs.Get:AddToggle({
    Name = "Auto Buy Legendary Sword",
    Default = GetConfig("ToggleAutoBuyLegendarySword", false),
    Callback = function(Value)
        getgenv().AutoBuyLegendarySword = Value
        SetConfig("ToggleAutoBuyLegendarySword", Value)
    end
})
spawn(function()
    while wait() do
        if getgenv().AutoBuyLegendarySword then
            pcall(function()
                game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("LegendarySwordDealer", "1")
                game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("LegendarySwordDealer", "2")
                game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("LegendarySwordDealer", "3")
            end)
        end
    end
end)

Tabs.Get:AddToggle({
    Name = "Auto Teleport Legendary Sword Dealer",
    Default = GetConfig("ToggleTeleportLegendarySwordDealer", false),
    Callback = function(Value)
        getgenv().AutoTeleportLegendarySwordDealer = Value
        SetConfig("ToggleTeleportLegendarySwordDealer", Value)
        StopTween(getgenv().AutoTeleportLegendarySwordDealer)
    end
})
local replicated = game:GetService("ReplicatedStorage")
spawn(function()
    while wait() do
        if getgenv().AutoTeleportLegendarySwordDealer and World2 then
            pcall(function()
                for _, v in pairs(replicated.NPCs:GetChildren()) do
                    if v.Name == "Legendary Sword Dealer" then
                        topos(v.HumanoidRootPart.CFrame)
                    end
                end
            end)
        end
    end
end)

Tabs.Get:AddToggle({
    Name = "Auto Teleport Barista Cousin",
    Default = GetConfig("ToggleTeleportBaristaCousin", false),
    Callback = function(Value)
        getgenv().AutoTeleportBaristaCousin = Value
        SetConfig("ToggleTeleportBaristaCousin", Value)
        StopTween(getgenv().AutoTeleportBaristaCousin)
    end
})
spawn(function()
    while wait() do
        if getgenv().AutoTeleportBaristaCousin then
            pcall(function()
                for _, v in pairs(replicated.NPCs:GetChildren()) do
                    if v.Name == "Barista Cousin" then
                        topos(v.HumanoidRootPart.CFrame)
                    end
                end
            end)
        end
    end
end)

Tabs.Get:AddToggle({
    Name = "Auto Skull Guitar",
    Default = GetConfig("ToggleAutoSkullGuitar", false),
    Callback = function(Value)
        getgenv().AutoSkullGuitar = Value
        SetConfig("ToggleAutoSkullGuitar", Value)
        StopTween(getgenv().AutoSkullGuitar)
    end
})
spawn(function()
    while wait() do
        pcall(function()
            if getgenv().AutoSkullGuitar and World3 then
                local CommF_ = ReplicatedStorage.Remotes.CommF_
                CommF_:InvokeServer("gravestoneEvent", 2)
                CommF_:InvokeServer("gravestoneEvent", 2, true)
                local progress = CommF_:InvokeServer("GuitarPuzzleProgress", "Check")
                if not progress then
                    CommF_:InvokeServer("gravestoneEvent", 2)
                    CommF_:InvokeServer("gravestoneEvent", 2, true)
                elseif not progress.Swamp then
                    local Enemies = workspace.Enemies
                    if Enemies:FindFirstChild("Living Zombie") then
                        for _, v in pairs(Enemies:GetChildren()) do
                            if v.Name == "Living Zombie" and v:FindFirstChild("HumanoidRootPart") and v:FindFirstChild("Humanoid") and v.Humanoid.Health > 0 then
                                repeat task.wait()
                                    Attack.Kill(v,getgenv().AutoSkullGuitar)
                                until not getgenv().AutoSkullGuitar or v.Humanoid.Health <= 0 or not v.Parent or workspace.Map["Haunted Castle"].SwampWater.Color ~= Color3.fromRGB(117, 0, 0)
                            end
                        end
                    else
                        topos(CFrame.new(-10170.73, 138.65, 5934.26))
                    end
                elseif not progress.Gravestones then
                    GetFirePlacard("7", "Left")
                    GetFirePlacard("6", "Left")
                    GetFirePlacard("5", "Left")
                    GetFirePlacard("4", "Right")
                    GetFirePlacard("3", "Left")
                    GetFirePlacard("2", "Right")
                    GetFirePlacard("1", "Right")
                elseif not progress.Ghost then
                    CommF_:InvokeServer("GuitarPuzzleProgress", "Ghost")
                    CommF_:InvokeServer("GuitarPuzzleProgress", "Ghost", true)
                elseif not progress.Trophies then
                    local Tablet = workspace.Map["Haunted Castle"].Tablet
                    local function clickSegment(segment)
                        local seg = Tablet[segment]
                        local line = seg.Line
                        repeat task.wait()
                            fireclickdetector(seg:FindFirstChild("ClickDetector"))
                        until line.Position.Y == -1000 or not getgenv().AutoSkullGuitar
                    end
                    clickSegment("Segment2")
                    clickSegment("Segment5")
                    clickSegment("Segment6")
                    clickSegment("Segment8")
                    clickSegment("Segment9")
                    for i = 1, 5 do
                        local segMap = {1, 3, 4, 7, 10}
                        local seg = Tablet["Segment" .. segMap[i]]
                        local rotation = seg.Line.Rotation.Z
                        local data = getTrophies(i)
                        if data[1] then
                            repeat task.wait()
                                fireclickdetector(seg:FindFirstChild("ClickDetector"))
                                rotation = seg.Line.Rotation.Z
                            until rotation == data[2] or rotation == getTrophies(1)[3] or not getgenv().AutoSkullGuitar or CommF_:InvokeServer("GuitarPuzzleProgress", "Check").Trophies
                        end
                    end
                elseif not progress.Pipes then
                    local pipesPos = CFrame.new(-9628.027, 6.131, 6157.478)
                    topos(pipesPos)
                    repeat task.wait() until not getgenv().AutoSkullGuitar or GetDistance(pipesPos) <= 10
                    local Puzzle = workspace.Map["Haunted Castle"]["Lab Puzzle"]
                    local Floor = Puzzle.ColorFloor.Model
                    local Pipe = Puzzle.Pipes
                    local function solvePipe(partIndex)
                        local partName = "Part" .. tostring(partIndex)
                        local part = Floor[partName]
                        local pipePart = Pipe[partName][partName]
                        if part.BrickColor ~= pipePart.BrickColor then
                            repeat task.wait()
                                fireclickdetector(part.ClickDetector)
                            until part.BrickColor == pipePart.BrickColor or not getgenv().AutoSkullGuitar or CommF_:InvokeServer("GuitarPuzzleProgress", "Check").Pipes
                        end
                    end
                    solvePipe(10)
                    solvePipe(8)
                    solvePipe(6)
                    solvePipe(4)
                    solvePipe(2)
                end
            end
        end)
    end
end)

Tabs.Get:AddToggle({
    Name = "Auto CDK",
    Default = GetConfig("ToggleAutoCDK", false),
    Callback = function(Value)
        getgenv().AutoGetCDK = Value
        SetConfig("ToggleAutoCDK", Value)
        StopTween(getgenv().AutoGetCDK)
    end
})
spawn(function()
    repeat task.wait() until getgenv().AutoGetCDK
    local player = game.Players.LocalPlayer
    local replicatedStorage = game:GetService("ReplicatedStorage")
    local enemies = workspace.Enemies
    while getgenv().AutoGetCDK do
        task.wait()
        pcall(function()
            replicatedStorage.Remotes.CommF_:InvokeServer("CDKQuest", "Progress", "Good")
            task.wait()
            replicatedStorage.Remotes.CommF_:InvokeServer("CDKQuest", "Progress", "Evil")
            task.wait()
            replicatedStorage.Remotes.CommF_:InvokeServer("CDKQuest", "StartTrial", "Boss")
            task.wait()
            local boss = enemies:FindFirstChild("Cursed Skeleton Boss")
            if boss then
                for _, v in pairs(enemies:GetChildren()) do
                    if v.Name == "Cursed Skeleton Boss"
                        and v:FindFirstChild("Humanoid")
                        and v:FindFirstChild("HumanoidRootPart")
                        and v.Humanoid.Health > 0
                    then
                        local char = player.Character
                        local backpack = player.Backpack
                        if char:FindFirstChild("Yama") or backpack:FindFirstChild("Yama") then
                            EquipWeapon("Yama")
                        elseif char:FindFirstChild("Tushita") or backpack:FindFirstChild("Tushita") then
                            EquipWeapon("Tushita")
                        end
                        topos(v.HumanoidRootPart.CFrame * CFrame.new(0, 30, 0))
                        if syn and not getgenv().SimulationSet then
                            sethiddenproperty(player, "SimulationRadius", math.huge)
                            getgenv().SimulationSet = true
                        end
                        repeat task.wait()
                        until not getgenv().AutoGetCDK or not v.Parent or v.Humanoid.Health <= 0
                    end
                end
            else
                topos(CFrame.new(-12318.193, 601.951, -6538.662))
                task.wait()
                topos(workspace.Map.Turtle.Cursed.BossDoor.CFrame)
            end
        end)
    end
end)

Tabs.Get:AddToggle({
    Name = "Auto Yama",
    Default = GetConfig("ToggleAutoYama", false),
    Callback = function(Value)
        getgenv().AutoYama = Value
        SetConfig("ToggleAutoYama", Value)
    end
})
spawn(function()
    while wait() do
        if getgenv().AutoYama then
            local progress = game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("EliteHunter", "Progress")
            if progress >= 30 then
                repeat
                    task.wait()
                    fireclickdetector(game:GetService("Workspace").Map.Waterfall.SealedKatana.Handle.ClickDetector)
                until game:GetService("Players").LocalPlayer.Backpack:FindFirstChild("Yama") or not getgenv().AutoYama
            end
        end
    end
end)

Tabs.Get:AddToggle({
    Name = "Auto Tushita",
    Default = GetConfig("ToggleAutoTushita", false),
    Callback = function(Value)
        getgenv().AutoTushita = Value
        SetConfig("ToggleAutoTushita", Value)
        StopTween(getgenv().AutoTushita)
    end
})
spawn(function()
    while wait() do
        if getgenv().AutoTushita then
            pcall(function()
                local enemies = game:GetService("Workspace").Enemies
                local replicated = game:GetService("ReplicatedStorage")
                if enemies:FindFirstChild("Longma") then
                    for _, v in pairs(enemies:GetChildren()) do
                        if v.Name == "Longma" and v:FindFirstChild("Humanoid") and v:FindFirstChild("HumanoidRootPart") and v.Humanoid.Health > 0 then
                            repeat task.wait()
                                Attack.Kill(v,getgenv().AutoTushita)
                            until not getgenv().AutoTushita or not v.Parent or v.Humanoid.Health <= 0
                        end
                    end
                else
                    topos(CFrame.new(-10238.875976563, 389.7912902832, -9549.7939453125))
                    local boss = replicated:FindFirstChild("Longma")
                    if boss then
                        topos(boss.HumanoidRootPart.CFrame * CFrame.new(2, 20, 2))
                    end
                end
            end)
        end
    end
end)

Tabs.Get:AddSection("Special Item")

Tabs.Get:AddToggle({
    Name = "Auto Holy Torch",
    Default = GetConfig("ToggleAutoHolyTorch", false),
    Callback = function(Value)
        getgenv().AutoHolyTorch = Value
        SetConfig("ToggleAutoHolyTorch", Value)
        StopTween(getgenv().AutoHolyTorch)
    end
})
spawn(function()
    while wait() do
        if getgenv().AutoHolyTorch and World3 then
            pcall(function()
                topos(CFrame.new(5711.87451171875, 45.82802963256836, 254.17005920410156))
                wait(15)
                EquipWeapon("Holy Torch")
                repeat topos(CFrame.new(-10752, 417, -9366)) wait()
                until not getgenv().AutoHolyTorch or (game.Players.LocalPlayer.Character.HumanoidRootPart.Position - Vector3.new(-10752, 417, -9366)).Magnitude <= 10
                wait(1)
                repeat topos(CFrame.new(-11672, 334, -9474)) wait()
                until not getgenv().AutoHolyTorch or (game.Players.LocalPlayer.Character.HumanoidRootPart.Position - Vector3.new(-11672, 334, -9474)).Magnitude <= 10
                wait(1)
                repeat topos(CFrame.new(-12132, 521, -10655)) wait()
                until not getgenv().AutoHolyTorch or (game.Players.LocalPlayer.Character.HumanoidRootPart.Position - Vector3.new(-12132, 521, -10655)).Magnitude <= 10
                wait(1)
                repeat topos(CFrame.new(-13336, 486, -6985)) wait()
                until not getgenv().AutoHolyTorch or (game.Players.LocalPlayer.Character.HumanoidRootPart.Position - Vector3.new(-13336, 486, -6985)).Magnitude <= 10
                wait(1)
                repeat topos(CFrame.new(-13489, 332, -7925)) wait()
                until not getgenv().AutoHolyTorch or (game.Players.LocalPlayer.Character.HumanoidRootPart.Position - Vector3.new(-13489, 332, -7925)).Magnitude <= 10
            end)
        end
    end
end)

Tabs.Get:AddToggle({
    Name = "Auto Saber",
    Default = GetConfig("ToggleAutoSaber", false),
    Callback = function(Value)
        getgenv().AutoSaber = Value
        SetConfig("ToggleAutoSaber", Value)
        StopTween(getgenv().AutoSaber)
    end
})
spawn(function()
    while wait() do
        if getgenv().AutoSaber and game.Players.LocalPlayer.Data.Level.Value >= 200 then
            pcall(function()
                local Workspace = game:GetService("Workspace")
                local LocalPlayer = Players.LocalPlayer
                if Workspace.Map.Jungle.Final.Part.Transparency == 0 then
                    if Workspace.Map.Jungle.QuestPlates.Door.Transparency == 0 then
                        local junglePos = CFrame.new(-1612.55884, 36.9774132, 148.719543).Position
                        if (junglePos - LocalPlayer.Character.HumanoidRootPart.Position).Magnitude <= 100 then
                            topos(LocalPlayer.Character.HumanoidRootPart.CFrame)
                            wait(1)
                            for i = 1, 5 do
                                LocalPlayer.Character.HumanoidRootPart.CFrame = Workspace.Map.Jungle.QuestPlates["Plate"..i].Button.CFrame
                                wait(1)
                            end
                        else
                            topos(CFrame.new(-1612.55884, 36.9774132, 148.719543))
                        end
                    else
                        if Workspace.Map.Desert.Burn.Part.Transparency == 0 then
                            if LocalPlayer.Backpack:FindFirstChild("Torch") or LocalPlayer.Character:FindFirstChild("Torch") then
                                EquipWeapon("Torch")
                                topos(CFrame.new(1114.61475, 5.04679728, 4350.22803))
                            else
                                topos(CFrame.new(-1610.00757, 11.5049858, 164.001587))
                            end
                        else
                            if ReplicatedStorage.Remotes.CommF_:InvokeServer("ProQuestProgress", "SickMan") ~= 0 then
                                ReplicatedStorage.Remotes.CommF_:InvokeServer("ProQuestProgress", "GetCup")
                                wait(0.5)
                                EquipWeapon("Cup")
                                wait(0.5)
                                ReplicatedStorage.Remotes.CommF_:InvokeServer("ProQuestProgress", "FillCup", LocalPlayer.Character.Cup)
                                wait(0)
                                ReplicatedStorage.Remotes.CommF_:InvokeServer("ProQuestProgress", "SickMan")
                            else
                                local richSon = ReplicatedStorage.Remotes.CommF_:InvokeServer("ProQuestProgress", "RichSon")
                                if richSon == nil then
                                    ReplicatedStorage.Remotes.CommF_:InvokeServer("ProQuestProgress", "RichSon")
                                elseif richSon == 0 then
                                    if Workspace.Enemies:FindFirstChild("Mob Leader") or ReplicatedStorage:FindFirstChild("Mob Leader") then
                                        topos(CFrame.new(-2967.59521, -4.91089821, 5328.70703))
                                        for _, v in pairs(Workspace.Enemies:GetChildren()) do
                                            if v.Name == "Mob Leader" and v:FindFirstChild("Humanoid") and v:FindFirstChild("HumanoidRootPart") and v.Humanoid.Health > 0 then
                                                repeat task.wait()
                                                    Attack.Kill(v, getgenv().AutoSaber)
                                                until v.Humanoid.Health <= 0 or not getgenv().AutoSaber
                                            end
                                        end
                                    end
                                elseif richSon == 1 then
                                    ReplicatedStorage.Remotes.CommF_:InvokeServer("ProQuestProgress", "RichSon")
                                    wait(0.5)
                                    EquipWeapon("Relic")
                                    wait(0.5)
                                    topos(CFrame.new(-1404.91504, 29.9773273, 3.80598116))
                                end
                            end
                        end
                    end
                else
                    if Workspace.Enemies:FindFirstChild("Saber Expert") or ReplicatedStorage:FindFirstChild("Saber Expert") then
                        for _, v in pairs(Workspace.Enemies:GetChildren()) do
                            if v.Name == "Saber Expert" and v:FindFirstChild("Humanoid") and v:FindFirstChild("HumanoidRootPart") and v.Humanoid.Health > 0 then
                                repeat task.wait()
                                    Attack.Kill(v, getgenv().AutoSaber)
                                until v.Humanoid.Health <= 0 or not getgenv().AutoSaber
                                if v.Humanoid.Health <= 0 then
                                    ReplicatedStorage.Remotes.CommF_:InvokeServer("ProQuestProgress", "PlaceRelic")
                                end
                            end
                        end
                    end
                end
            end)
        end
    end
end)

local ListSeaBoat = {"Guardian","PirateGrandBrigade","MarineGrandBrigade","PirateBrigade","MarineBrigade","PirateSloop","MarineSloop","Beast Hunter"}
local ListSeaZone = {"Lv 1","Lv 2","Lv 3","Lv 4","Lv 5","Lv 6","Lv Infinite"}

-- ============================================================================
-- UI: AUTO SEA EVENT (ALL) — chèn ngay ĐẦU tab Sea Event
-- ============================================================================
Tabs.SeaEvent:AddSection("Auto Sea Event (All)")

Tabs.SeaEvent:AddParagraph("What It Does",
    "Săn TẤT CẢ sự kiện biển trong MỘT vòng lặp: Sea Beast, Terror Shark, Shark, Piranha, Fish Crew Member, Haunted Crew Member, Pirate Brigade, Pirate Grand Brigade, Ghost Ship. Tự dò -> tự bay tới -> tự đánh. Cơ chế lấy từ redz hub.")

local LDZSeaStatus = Tabs.SeaEvent:AddParagraph("Target", "Tắt")
spawn(function()
    while task.wait(0.5) do
        pcall(function()
            local api = getgenv().LDZSea
            if api and api.StatusText then LDZSeaStatus:Set(api.StatusText()) end
        end)
    end
end)

getgenv().AutoSeaEventAll = GetConfig("AutoSeaEventAll", false)
_G.AutoSeaEventAll = getgenv().AutoSeaEventAll

Tabs.SeaEvent:AddToggle({
    Name = "Auto Sea Event All",
    Description = "Tự săn tất cả sự kiện biển (một công tắc cho tất cả)",
    Default = GetConfig("AutoSeaEventAll", false),
    Callback = function(Value)
        getgenv().AutoSeaEventAll = Value
        _G.AutoSeaEventAll = Value        -- để SeaEventActive() bật noclip/tween biển
        SetConfig("AutoSeaEventAll", Value)
    end
})

getgenv().UseDragonStormForSea = GetConfig("UseDragonStormForSea", true)
Tabs.SeaEvent:AddToggle({
    Name = "Use M1 DragonStorm For SeaBeast/Ships",
    Description = "Bắn Sea Beast và tàu bằng M1 súng Dragonstorm thay vì đánh tay",
    Default = GetConfig("UseDragonStormForSea", true),
    Callback = function(Value)
        getgenv().UseDragonStormForSea = Value
        SetConfig("UseDragonStormForSea", Value)
    end
})

getgenv().DragonStormMode = GetConfig("DragonStormMode", "Spread Damage")
Tabs.SeaEvent:AddDropdown({
    Name = "Dragonstorm Mode",
    Options = { "Spread Damage", "Single Damage" },
    Default = GetConfig("DragonStormMode", "Spread Damage"),
    Callback = function(Value)
        getgenv().DragonStormMode = Value
        SetConfig("DragonStormMode", Value)
    end
})

getgenv().PreferSeaGun = GetConfig("PreferSeaGun", "Dragonstorm")
Tabs.SeaEvent:AddTextBox({
    Name = "Prefer Gun Name",
    Placeholder = "Dragonstorm",
    Default = GetConfig("PreferSeaGun", "Dragonstorm"),
    Callback = function(Value)
        if Value and tostring(Value) ~= "" then
            getgenv().PreferSeaGun = tostring(Value)
            SetConfig("PreferSeaGun", getgenv().PreferSeaGun)
        end
    end
})

getgenv().SeaEventRange = GetConfig("SeaEventRange", 5000)
Tabs.SeaEvent:AddSlider({
    Name = "Sea Event Scan Range",
    Min = 500,
    Max = 20000,
    Default = GetConfig("SeaEventRange", 5000),
    Callback = function(Value)
        getgenv().SeaEventRange = Value
        SetConfig("SeaEventRange", Value)
    end
})

getgenv().AutoDodgeSeaEvent = GetConfig("AutoDodgeSeaEvent", true)
Tabs.SeaEvent:AddToggle({
    Name = "Auto Dodge Sea Beast / Terror Shark",
    Description = "Bay lên cao né chiêu khi Sea Beast / Terror Shark tung đòn",
    Default = GetConfig("AutoDodgeSeaEvent", true),
    Callback = function(Value)
        getgenv().AutoDodgeSeaEvent = Value
        SetConfig("AutoDodgeSeaEvent", Value)
    end
})

Tabs.SeaEvent:AddSection("Sea Event Targets")

Tabs.SeaEvent:AddParagraph("Choose Targets",
    "Chọn loại sự kiện muốn săn khi bật Auto Sea Event All. Để nguyên tất cả = săn mọi loại.")

do
    local savedPick = GetConfig("SeaEventPick", nil)
    getgenv().SeaEventPick = (type(savedPick) == "table") and savedPick or {}
    for _, seaName in ipairs({
        "Sea Beast", "Terror Shark", "Shark", "Piranha",
        "Fish Crew Member", "Haunted Crew Member",
        "Pirate Brigade", "Pirate Grand Brigade", "Ghost Ship",
    }) do
        Tabs.SeaEvent:AddToggle({
            Name = "Hunt " .. seaName,
            Default = (getgenv().SeaEventPick[seaName] ~= false),
            Callback = function(Value)
                -- phòng thủ: config cũ/JSON lạ có thể để SeaEventPick không phải bảng
                if type(getgenv().SeaEventPick) ~= "table" then getgenv().SeaEventPick = {} end
                getgenv().SeaEventPick[seaName] = Value
                SetConfig("SeaEventPick", getgenv().SeaEventPick)
            end
        })
    end
end
-- ============================================================================
-- [ĐỢT 7 · PHASE 1] UI cho engine săn Sea Event của ToshiroXzk
-- Chèn vào tab "Sea Event", ngay sau mục "Auto Sea Event (All)" của đợt 5.
-- Tối ưu mobile: gộp 22 ô vào 3 thẻ, mô tả ngắn, dropdown multi-select cho
-- danh sách dài thay vì tạo hàng chục toggle.
-- ============================================================================
do
    local S2 = getgenv().LDZSea2
    if S2 then
        local SET = S2.SET

        Tabs.SeaEvent:AddSection("Engine ToshiroXzk")

        Tabs.SeaEvent:AddParagraph("Engine này thêm gì",
            "Đọc trạng thái Sea Beast qua animation: biết con nào đang LẶN / TRỒI LÊN / CHẾT. "
            .. "Con đang đánh mà lặn hoặc chết thì BỎ NGAY để sang con đạt chuẩn khác thay vì đứng chờ. "
            .. "Chỉ nhận Sea Beast máu tối đa >= ngưỡng, có độ cao đứng riêng cho từng loại mục tiêu, "
            .. "tuần tra theo 6 vùng biển, phát hiện biển động (Rough Sea) và canh trăng để săn đảo Kitsune.")

        local sea2Status = Tabs.SeaEvent:AddParagraph("Trạng thái engine", "—")
        local sea2Stats  = Tabs.SeaEvent:AddParagraph("Thống kê biển", "—")
        spawn(function()
            while task.wait(1) do
                pcall(function()
                    sea2Status:Set(S2.StatusText())
                    local st = S2.Stats()
                    sea2Stats:Set(string.format(
                        "SeaBeast %d (đạt chuẩn %d · lặn %d · chết %d) · Trăng: %s · Kitsune: %s · Biển động: %s",
                        st.beasts, st.qualified, st.submerged, st.dead,
                        tostring(st.moon), st.kitsune and "sẵn sàng" or "chưa",
                        st.roughSea and "có" or "không"))
                end)
            end
        end)

        -- đọc cấu hình đã lưu, ghi ngược vào SET
        SET.Engine = GetConfig("Sea2Engine", "ToshiroXzk")
        Tabs.SeaEvent:AddDropdown({
            Name = "Engine săn Sea Event",
            Description = "ToshiroXzk = bộ dò + máy trạng thái mới. Hắc Bào = cơ chế đợt 5 (redz hub)",
            Options = { "ToshiroXzk", "Hắc Bào" },
            Default = SET.Engine,
            Callback = function(v)
                SET.Engine = tostring(v)
                SetConfig("Sea2Engine", SET.Engine)
            end
        })

        -- các loại sự kiện muốn săn (multi-select, giống "Select Sea Events" bản gốc)
        local savedEvents = GetConfig("Sea2Events", nil)
        if type(savedEvents) == "table" then
            for k, v in pairs(savedEvents) do SET.Events[k] = (v == true) end
        end
        local evDefault = {}
        for _, k in ipairs(S2.EVENT_KINDS) do
            if SET.Events[k] then evDefault[#evDefault + 1] = k end
        end
        Tabs.SeaEvent:AddDropdown({
            Name = "Chọn loại sự kiện",
            Description = "SeaBeast · Terrorshark · Ship · Shark · Piranha. Dòng cuối chỉ săn tàu Brigade",
            Options = S2.EVENT_KINDS,
            Multi = true,
            Default = evDefault,
            Callback = function(selSet)
                for _, k in ipairs(S2.EVENT_KINDS) do SET.Events[k] = (selSet[k] == true) end
                SetConfig("Sea2Events", SET.Events)
            end
        })

        SET.Zone = GetConfig("Sea2Zone", "Zone 1")
        Tabs.SeaEvent:AddDropdown({
            Name = "Vùng biển (Zone)",
            Description = "Vùng sẽ bay tới tuần tra khi chưa có sự kiện",
            Options = S2.ZONE_NAMES,
            Default = SET.Zone,
            Callback = function(v)
                SET.Zone = tostring(v)
                SetConfig("Sea2Zone", SET.Zone)
            end
        })

        SET.Boat = GetConfig("Sea2Boat", "Beast Hunter")
        Tabs.SeaEvent:AddDropdown({
            Name = "Chọn thuyền",
            Description = "Brigade / GrandBrigade sẽ tự đổi thành PirateBrigade / PirateGrandBrigade",
            Options = S2.BOATS,
            Default = SET.Boat,
            Callback = function(v)
                SET.Boat = tostring(v)
                SetConfig("Sea2Boat", SET.Boat)
            end
        })

        local savedWeapons = GetConfig("Sea2Weapons", nil)
        if type(savedWeapons) == "table" then
            for k, v in pairs(savedWeapons) do SET.Weapons[k] = (v == true) end
        end
        local wpDefault = {}
        for _, k in ipairs(S2.WEAPON_KINDS) do
            if SET.Weapons[k] then wpDefault[#wpDefault + 1] = k end
        end
        Tabs.SeaEvent:AddDropdown({
            Name = "Vũ khí dùng kỹ năng",
            Description = "Loại vũ khí được phép tung chiêu khi đánh sự kiện biển",
            Options = S2.WEAPON_KINDS,
            Multi = true,
            Default = wpDefault,
            Callback = function(selSet)
                for _, k in ipairs(S2.WEAPON_KINDS) do SET.Weapons[k] = (selSet[k] == true) end
                SetConfig("Sea2Weapons", SET.Weapons)
            end
        })

        -- thông số
        SET.MinSeaBeastHP = GetConfig("Sea2MinHP", 90000)
        Tabs.SeaEvent:AddSlider({
            Name = "Máu Sea Beast tối thiểu",
            Description = "Bỏ qua Sea Beast có máu tối đa thấp hơn ngưỡng này (mặc định 90.000)",
            Min = 0, Max = 500000, Default = SET.MinSeaBeastHP,
            Callback = function(v)
                SET.MinSeaBeastHP = tonumber(v) or 90000
                SetConfig("Sea2MinHP", SET.MinSeaBeastHP)
            end
        })

        SET.DetectRange = GetConfig("Sea2Range", 2000)
        Tabs.SeaEvent:AddSlider({
            Name = "Tầm phát hiện sự kiện",
            Description = "Xa hơn tầm này thì coi như không thấy (mặc định 2.000 stud)",
            Min = 100, Max = 8000, Default = SET.DetectRange,
            Callback = function(v)
                SET.DetectRange = tonumber(v) or 2000
                SetConfig("Sea2Range", SET.DetectRange)
            end
        })

        SET.PosDodgeSkill = GetConfig("Sea2DodgeY", 0)
        Tabs.SeaEvent:AddSlider({
            Name = "Cộng thêm độ cao né chiêu",
            Description = "Cộng vào mốc 200 stud khi đứng trên Sea Beast (âm = hạ thấp xuống)",
            Min = -150, Max = 300, Default = SET.PosDodgeSkill,
            Callback = function(v)
                SET.PosDodgeSkill = tonumber(v) or 0
                SetConfig("Sea2DodgeY", SET.PosDodgeSkill)
            end
        })

        -- công tắc hành vi
        local function sea2Toggle(name, desc, key, cfgKey, default)
            SET[key] = GetConfig(cfgKey, default)
            Tabs.SeaEvent:AddToggle({
                Name = name, Description = desc, Default = SET[key],
                Callback = function(v)
                    SET[key] = (v == true)
                    SetConfig(cfgKey, SET[key])
                end
            })
        end

        Tabs.SeaEvent:AddSection("Hành vi khi săn")

        sea2Toggle("Bỏ con đã lặn để sang con khác",
            "Sea Beast đang đánh mà lặn xuống và ngoài biển còn con đạt chuẩn -> bỏ ngay, không đứng chờ",
            "LeaveWhenSubmerged", "Sea2LeaveSubmerged", true)
        sea2Toggle("M1 trái ác quỷ cho Sea Event",
            "Đổi độ cao đứng sang chế độ đánh bằng M1 trái ác quỷ (tàu -25, quái +20)",
            "UseFruitM1", "Sea2FruitM1", false)
        sea2Toggle("M1 Skull Guitar cho Sea Event",
            "Ưu tiên M1 của Skull Guitar khi đánh sự kiện biển",
            "UseSkullGuitarM1", "Sea2SkullM1", false)
        sea2Toggle("Tự đổi Dragonstorm + Skull Guitar",
            "Tự nạp Dragonstorm rồi đổi sang Skull Guitar theo đúng thứ tự bản gốc",
            "AutoDSkullGuitar", "Sea2DSkull", false)
        sea2Toggle("Tự đổi Dragonstorm khi phá tàu",
            "Đang phá tàu thì tự chuyển sang Dragonstorm",
            "AutoDSShip", "Sea2DSShip", false)
        sea2Toggle("Né chiêu Sea Beast",
            "Bật thêm bộ né kỹ năng riêng của Sea Beast (ngoài né của đợt 5)",
            "DodgeSeaBeast", "Sea2DodgeBeast", false)
        sea2Toggle("Né chiêu Terrorshark",
            "Bật thêm bộ né kỹ năng riêng của Terrorshark",
            "DodgeTerrorshark", "Sea2DodgeTerror", false)
        sea2Toggle("Tuần tra tới khi có sự kiện",
            "Chưa thấy sự kiện thì cứ bay tới vùng đã chọn, thấy là đánh ngay",
            "TweenUntilEvent", "Sea2TweenUntil", false)
        sea2Toggle("Bay sang toạ độ khác khi biển động",
            "Có Rough Sea trong 3.000 stud thì ưu tiên bay ra đó tuần tra",
            "RoughSeaTeleport", "Sea2RoughSea", false)
        sea2Toggle("Quay về khi bị kéo quá 10km",
            "Mục tiêu bị kéo ra xa quá 10.000 stud thì bỏ và bay về vùng đã chọn",
            "BackWhen10km", "Sea2Back10km", false)
        sea2Toggle("Reset nhân vật khi mua thuyền",
            "Reset nhân vật trước khi mua thuyền (tránh kẹt seat)",
            "ResetCharBuyBoat", "Sea2ResetChar", false)

        Tabs.SeaEvent:AddButton({
            Name = "Mua thuyền đã chọn",
            Description = "Gọi remote BuyBoat với loại thuyền ở ô 'Chọn thuyền'",
            Callback = function()
                local okBuy = S2.BuyBoat()
                Window:Notify({
                    Title = "Hắc Bào Hub",
                    Content = okBuy and ("Đã gửi lệnh mua thuyền: " .. tostring(S2.BoatRemoteName()))
                        or "Không mua được thuyền (thiếu remote CommF_).",
                    Duration = 4,
                })
            end
        })

        Tabs.SeaEvent:AddButton({
            Name = "Bay tới vùng đã chọn",
            Description = "Bay ngay tới Zone đang chọn (không cần bật auto)",
            Callback = function() S2.Go(S2.ZoneCFrame()) end
        })

        -- ------------------------------------------------ đảo Kitsune / trăng
        Tabs.SeaEvent:AddSection("Đảo Kitsune & trăng")

        Tabs.SeaEvent:AddParagraph("Điều kiện đảo Kitsune",
            "Đảo chỉ hiện khi Full Moon và trong khung giờ 18h-23h hoặc 0h-5h (giờ trong game). "
            .. "Bật auto rồi hub sẽ tự canh: sai giờ thì hop server (nếu bạn cho phép), đúng giờ thì "
            .. "mua thuyền và chạy ra Zone 6.")

        SET.AutoKitsune = GetConfig("Sea2AutoKitsune", false)
        getgenv().AutoSpawnKitsune = SET.AutoKitsune
        Tabs.SeaEvent:AddToggle({
            Name = "Tự săn đảo Kitsune",
            Description = "Canh trăng + giờ, tự mua thuyền và chạy ra Zone 6",
            Default = SET.AutoKitsune,
            Callback = function(v)
                SET.AutoKitsune = (v == true)
                getgenv().AutoSpawnKitsune = SET.AutoKitsune
                SetConfig("Sea2AutoKitsune", SET.AutoKitsune)
            end
        })

        sea2Toggle("Hop server khi sai giờ trăng",
            "Không phải Full Moon / đúng khung giờ thì tự hop server khác",
            "HopServerKitsune", "Sea2HopKitsune", false)

        Tabs.SeaEvent:AddButton({
            Name = "Tới Zone 6 (Kitsune) ngay",
            Description = "Chạy một lần chuỗi: kiểm tra trăng -> mua thuyền -> ra Zone 6",
            Callback = function()
                local res = S2.GotoKitsuneZone()
                local msg = {
                    hop     = "Sai giờ trăng - đã hop server.",
                    wait    = "Sai giờ trăng - đang chờ (không hop vì bạn chưa bật).",
                    buyboat = "Chưa có thuyền - đã gửi lệnh mua, bấm lại sau 3 giây.",
                    go      = "Đang chạy ra Zone 6.",
                }
                Window:Notify({
                    Title = "Hắc Bào Hub",
                    Content = msg[res] or tostring(res),
                    Duration = 4,
                })
            end
        })

        -- vòng lặp auto Kitsune
        spawn(function()
            while task.wait(3) do
                pcall(function()
                    if SET.AutoKitsune ~= true then return end
                    if S2.KitsuneIslandReady() then return end     -- đảo đã hiện, khỏi làm gì
                    S2.GotoKitsuneZone()
                end)
            end
        end)
    end
end
-- ============================================================================
-- [ĐỢT 7 · PHASE 2] UI cho Leviathan (nhiều khúc) + Auto Find Mirage
-- Chèn vào tab "Sea Event", sau 3 thẻ của phase 1 và trước "Choose Sea Event".
-- Một vòng chạy nền DUY NHẤT cho cả 4 tính năng (đỡ tốn coroutine trên mobile).
-- ============================================================================
do
    local S3 = getgenv().LDZSea3
    if S3 then
        local SET = S3.SET

        Tabs.SeaEvent:AddSection("Leviathan & Mirage")

        Tabs.SeaEvent:AddParagraph("Hub cũ thiếu gì",
            "Ô 'Auto Teleport Frozen Dimension' chỉ CHỜ Frozen Dimension tự hiện rồi bay tới, "
            .. "không hề đi tìm. Ô 'Auto Attack Leviathan' chỉ đánh model tên đúng 'Leviathan' "
            .. "và ngắm một part duy nhất, không biết đuôi / giáp / các khúc. "
            .. "Cờ _G.FindMirage thì chưa từng được bật ở đâu cả. "
            .. "Phần dưới đây port từ ToshiroXzk: tự mua thuyền, tự chạy tàu ra khơi tìm "
            .. "Frozen Dimension (Leviathan) hoặc Mirage Island, tự tìm NPC Frozen Watcher để mở cổng, "
            .. "và đánh Leviathan lần lượt từng khúc.")

        local levStatus = Tabs.SeaEvent:AddParagraph("Trạng thái Leviathan/Mirage", "Tắt")

        SET.Engine = GetConfig("Lev3Engine", "ToshiroXzk")
        Tabs.SeaEvent:AddDropdown({
            Name = "Engine Leviathan",
            Description = "ToshiroXzk = đuôi/giáp/từng khúc. Hắc Bào = ô 'Auto Attack Leviathan' cũ",
            Options = { "ToshiroXzk", "Hắc Bào" },
            Default = SET.Engine,
            Callback = function(v)
                SET.Engine = tostring(v)
                SetConfig("Lev3Engine", SET.Engine)
                if SET.Engine ~= "ToshiroXzk" then S3.StopAll() end
            end
        })

        Tabs.SeaEvent:AddSection("Đi tìm sự kiện")

        local function levToggle(name, desc, key, cfgKey, default)
            SET[key] = GetConfig(cfgKey, default)
            Tabs.SeaEvent:AddToggle({
                Name = name, Description = desc, Default = SET[key],
                Callback = function(v)
                    SET[key] = (v == true)
                    SetConfig(cfgKey, SET[key])
                    if key == "AutoFindMirage" and SET[key] ~= true then
                        _G.FindMirage = false
                    end
                end
            })
        end

        levToggle("Tự tìm Leviathan (chạy tàu)",
            "Tự mua thuyền -> ngồi lên -> chạy ra khơi tới khi Frozen Dimension xuất hiện",
            "AutoFindLeviathan", "Lev3Find", false)
        levToggle("Tự tìm đảo Mirage",
            "Chạy tàu tới khi Mirage Island (MysticIsland) xuất hiện thì báo và dừng",
            "AutoFindMirage", "Lev3Mirage", false)
        levToggle("Tự mở cổng Leviathan",
            "Tìm NPC Frozen Watcher, bay lại gần rồi gọi remote OpenLeviathanGate",
            "AutoStart", "Lev3Start", false)
        levToggle("Bay tới ngay khi tìm thấy",
            "Tìm thấy Frozen Dimension / Mirage thì dịch chuyển tới luôn",
            "TeleportWhenFound", "Lev3TpFound", false)
        levToggle("Tự mua thuyền khi chưa có",
            "Chưa có thuyền thì tự chạy ra điểm mua và gọi remote BuyBoat",
            "BuyBoatWhenMissing", "Lev3BuyBoat", true)
        levToggle("Tự chết để về Tiki khi ở quá xa",
            "Đang ở xa điểm mua thuyền >1000 stud và spawn point là Tiki thì tự chết cho hồi sinh gần biển (bản gốc có, mặc định tắt cho an toàn)",
            "SuicideIfTiki", "Lev3Suicide", false)

        SET.BoatForSearch = GetConfig("Lev3Boat", "PirateBrigade")
        Tabs.SeaEvent:AddDropdown({
            Name = "Thuyền dùng để đi tìm",
            Description = "Bản gốc dùng PirateBrigade cho Mirage và Beast Hunter cho Leviathan",
            Options = { "PirateBrigade", "PirateGrandBrigade", "Beast Hunter", "Guardian", "Lantern", "Seleigh" },
            Default = SET.BoatForSearch,
            Callback = function(v)
                SET.BoatForSearch = tostring(v)
                SetConfig("Lev3Boat", SET.BoatForSearch)
            end
        })

        SET.BackAfter = GetConfig("Lev3Back", 10000)
        Tabs.SeaEvent:AddSlider({
            Name = "Quay về khi đã đi xa",
            Description = "Đi xa mốc xuất phát quá số này thì quay về Zone 6, về gần 4.800 stud lại chạy ra (0 = không bao giờ quay về)",
            Min = 0, Max = 50000, Default = SET.BackAfter,
            Callback = function(v)
                SET.BackAfter = tonumber(v) or 0
                SetConfig("Lev3Back", SET.BackAfter)
            end
        })

        local sailPct = math.floor((tonumber(SET.SailAlpha) or 0.05) * 100)
        Tabs.SeaEvent:AddSlider({
            Name = "Tốc độ dời thuyền (%)",
            Description = "Mỗi nhịp dời thuyền về mốc bao nhiêu % khoảng cách. Cao = nhanh nhưng dễ va đảo, thấp = mượt",
            Min = 1, Max = 100, Default = sailPct,
            Callback = function(v)
                SET.SailAlpha = (tonumber(v) or 5) / 100
                SetConfig("Lev3Sail", tonumber(v) or 5)
            end
        })
        SET.SailAlpha = (tonumber(GetConfig("Lev3Sail", 5)) or 5) / 100

        Tabs.SeaEvent:AddSection("Đánh Leviathan")

        levToggle("Tự đánh Leviathan (engine mới)",
            "Đánh theo thứ tự: đuôi -> thân (khi đã phá giáp) -> khúc 2, 3, 4. Phải TẮT ô 'Auto Attack Leviathan' cũ",
            "AutoAttack", "Lev3Attack", false)
        levToggle("Đánh lần lượt nhiều khúc",
            "Đánh mỗi khúc tới khi gây đủ sát thương ở slider dưới rồi mới sang khúc kế",
            "MultiSegments", "Lev3Multi", false)
        levToggle("Bắn Leviathan bằng M1 Dragonstorm",
            "Ngắm Hitbox11 của khúc và bắn bằng súng (engine M1 của đợt 5)",
            "UseM1Dragonstorm", "Lev3DS", true)
        levToggle("Bấm M1 trái ác quỷ cho Leviathan",
            "Dùng LeftClickRemote của trái ác quỷ thay vì súng",
            "UseM1Fruit", "Lev3Fruit", false)

        SET.SegmentDamage = GetConfig("Lev3Dmg", 30000)
        Tabs.SeaEvent:AddSlider({
            Name = "Sát thương mỗi khúc rồi sang khúc kế",
            Description = "Hub tự trừ máu của khúc để tính sát thương đã gây (không cần hook DmgCounter như bản gốc)",
            Min = 0, Max = 1000000, Default = SET.SegmentDamage,
            Callback = function(v)
                SET.SegmentDamage = tonumber(v) or 30000
                SetConfig("Lev3Dmg", SET.SegmentDamage)
            end
        })

        SET.StandY = GetConfig("Lev3StandY", 142)
        Tabs.SeaEvent:AddSlider({
            Name = "Độ cao đứng khi đánh Leviathan",
            Description = "Bản gốc đứng ở 142 stud (thân Leviathan thì 140)",
            Min = 0, Max = 400, Default = SET.StandY,
            Callback = function(v)
                SET.StandY = tonumber(v) or 142
                SetConfig("Lev3StandY", SET.StandY)
            end
        })

        SET.SkillRange = GetConfig("Lev3Range", 400)
        Tabs.SeaEvent:AddSlider({
            Name = "Tầm tung chiêu vào Leviathan",
            Description = "Xa hơn tầm này thì chỉ ngắm, không tung chiêu (đỡ phí chiêu)",
            Min = 0, Max = 1500, Default = SET.SkillRange,
            Callback = function(v)
                SET.SkillRange = tonumber(v) or 400
                SetConfig("Lev3Range", SET.SkillRange)
            end
        })

        Tabs.SeaEvent:AddButton({
            Name = "Mở cổng Leviathan ngay",
            Description = "Chạy một nhịp: tìm Frozen Watcher -> lại gần -> OpenLeviathanGate",
            Callback = function()
                local res = S3.StartStep()
                local msg = {
                    noevent   = "Chưa có Frozen Dimension — bật 'Tự tìm Leviathan' trước.",
                    nowatcher = "Không tìm thấy NPC Frozen Watcher.",
                    goto      = "Đang bay tới Frozen Watcher, bấm lại khi đã tới gần.",
                    opened    = "Đã gửi lệnh mở cổng Leviathan.",
                    error     = "Không gọi được remote OpenLeviathanGate.",
                }
                Window:Notify({
                    Title = "Hắc Bào Hub",
                    Content = msg[res] or tostring(res),
                    Duration = 4,
                })
            end
        })

        Tabs.SeaEvent:AddButton({
            Name = "Chạy thử một nhịp tìm kiếm",
            Description = "Hữu ích để kiểm tra: trả về found / sail / sit / buyboat / gotoBuy / noboat",
            Callback = function()
                local kind = (SET.AutoFindMirage == true) and "Mirage" or "Leviathan"
                local res = S3.SearchStep(kind)
                Window:Notify({
                    Title = "Hắc Bào Hub",
                    Content = "Tìm " .. kind .. ": " .. tostring(res),
                    Duration = 4,
                })
            end
        })

        Tabs.SeaEvent:AddButton({
            Name = "Dừng Leviathan + Mirage",
            Description = "Tắt cả 4 công tắc của khối này và trả cờ noclip thuyền về ban đầu",
            Callback = function()
                S3.StopAll()
                Window:Notify({ Title = "Hắc Bào Hub", Content = "Đã dừng Leviathan + Mirage.", Duration = 3 })
            end
        })

        -- MỘT vòng chạy nền cho cả 4 tính năng (đánh mỗi khung hình,
        -- tìm kiếm/mở cổng mỗi ~10 khung hình, cập nhật chữ mỗi ~30 khung hình)
        spawn(function()
            local n = 0
            while task.wait() do
                n = n + 1
                pcall(function()
                    if SET.Engine ~= "ToshiroXzk" then return end
                    if SET.AutoAttack == true then S3.TickAttack() end
                    if n % 10 == 0 then
                        if SET.AutoFindLeviathan == true then S3.TickFindLeviathan() end
                        if SET.AutoFindMirage == true then S3.TickFindMirage() end
                        if SET.AutoStart == true then S3.TickStart() end
                    end
                    if n % 30 == 0 then levStatus:Set(S3.StatusText()) end
                end)
            end
        end)

        levStatus:Set(S3.StatusText())
    end
end
Tabs.SeaEvent:AddSection("Choose Sea Event")

Tabs.SeaEvent:AddToggle({
    Name = "Ship Speed Modifier",
    Default = GetConfig("ToggleShipSpeedMod", false),
    Callback = function(Value)
        getgenv().SpeedBoat = Value
        SetConfig("ToggleShipSpeedMod", Value)
    end
})
getgenv().SpeedBoat = GetConfig("ToggleShipSpeedMod", false)
game:GetService("RunService").RenderStepped:Connect(function()
    if getgenv().SpeedBoat then
        local plrChar = plr.Character
        if plrChar and plrChar:FindFirstChild("Humanoid") then
            if plrChar.Humanoid.Sit then
                for _, boat in pairs(game:GetService("Workspace").Boats:GetChildren()) do
                    local seat = boat:FindFirstChildWhichIsA("VehicleSeat")
                    if seat then
                        seat.MaxSpeed = SetSpeedBoat
                    end
                end
            end
        end
    end
end)

Tabs.SeaEvent:AddSlider({
    Name = "Ship Speed",
    Min = 0,
    Max = 1000,
    Default = GetConfig("ShipSpeedValue", 300),
    Callback = function(Value)
        SetSpeedBoat = Value
        SetConfig("ShipSpeedValue", Value)
    end
})
SetSpeedBoat = GetConfig("ShipSpeedValue", 300)

Tabs.SeaEvent:AddToggle({
    Name = "Auto Press W",
    Default = GetConfig("ToggleAutoPressW", false),
    Callback = function(Value)
        getgenv().AutoPressW = Value
        SetConfig("ToggleAutoPressW", Value)
    end
})
getgenv().AutoPressW = GetConfig("ToggleAutoPressW", false)
spawn(function()
    while wait() do
        pcall(function()
            if getgenv().AutoPressW then
                local humanoid = plr.Character and plr.Character:WaitForChild("Humanoid")
                if humanoid and humanoid.Sit == true then
                    game:GetService("VirtualInputManager"):SendKeyEvent(true, "W", false, game)
                end
            end
        end)
    end
end)

Tabs.SeaEvent:AddToggle({
    Name = "No Clip Ship",
    Default = GetConfig("ToggleNoClipShip", false),
    Callback = function(Value)
        getgenv().NoClipShip = Value
        SetConfig("ToggleNoClipShip", Value)
    end
})

Tabs.SeaEvent:AddToggle({
    Name = "M1 Fruits Sea Beast",
    Default = GetConfig("ToggleM1FruitSeaBeast", false),
    Callback = function(Value)
        getgenv().M1FruitSeaBeast = Value
        SetConfig("ToggleM1FruitSeaBeast", Value)
    end
})
getgenv().M1FruitSeaBeast = GetConfig("ToggleM1FruitSeaBeast", false)
getgenv().NoClipShip = GetConfig("ToggleNoClipShip", false)
spawn(function()
    while wait() do
        pcall(function()
            for i, boat in pairs(game:GetService("Workspace").Boats:GetChildren()) do
                for _, v in pairs(boat:GetDescendants()) do
                    if v:IsA("BasePart") then
                        if getgenv().NoClipShip or getgenv().FindPrehistoric then
                            v.CanCollide = false
                        else
                            v.CanCollide = true
                        end
                    end
                end
            end
        end)
    end
end)

Tabs.Get:AddSection("Crafting Items")

Tabs.Get:AddButton({ Name = "Craft SharkTooth", Callback = function()
    replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "SharkTooth")
end })
Tabs.Get:AddButton({ Name = "Craft TerrorJaw", Callback = function()
    replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "TerrorJaw")
end })
Tabs.Get:AddButton({ Name = "Craft SharkAnchor", Callback = function()
    replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "SharkAnchor")
end })
Tabs.Get:AddButton({ Name = "Craft LeviathanCrown", Callback = function()
    replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "LeviathanCrown")
end })
Tabs.Get:AddButton({ Name = "Craft LeviathanShield", Callback = function()
    replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "LeviathanShield")
end })
Tabs.Get:AddButton({ Name = "Craft LeviathanBoat", Callback = function()
    replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "LeviathanBoat")
end })
Tabs.Get:AddButton({ Name = "Craft LegendaryScroll", Callback = function()
    replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "LegendaryScroll")
end })
Tabs.Get:AddButton({ Name = "Craft MythicalScroll", Callback = function()
    replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "MythicalScroll")
end })

Tabs.SeaEvent:AddDropdown({
    Name = "Select Boats",
    Options = ListSeaBoat,
    Default = GetConfig("SelectSeaBoat", ListSeaBoat[1]),
    Callback = function(Value)
        _G.SelectedBoat = Value
        SetConfig("SelectSeaBoat", Value)
    end
})
_G.SelectedBoat = GetConfig("SelectSeaBoat", ListSeaBoat[1])

Tabs.SeaEvent:AddDropdown({
    Name = "Select Sea Level",
    Options = ListSeaZone,
    Default = GetConfig("SelectSeaLevel", ListSeaZone[1]),
    Callback = function(Value)
        _G.DangerSc = Value
        SetConfig("SelectSeaLevel", Value)
    end
})
_G.DangerSc = GetConfig("SelectSeaLevel", ListSeaZone[1])

Tabs.SeaEvent:AddToggle({
    Name = "Auto Sail Boat",
    Default = GetConfig("ToggleAutoSailBoat", false),
    Callback = function(Value)
        _G.SailBoats = Value
        SetConfig("ToggleAutoSailBoat", Value)
    end
})
_G.SailBoats = GetConfig("ToggleAutoSailBoat", false)
spawn(function()
    while wait() do
        if _G.SailBoats then
            pcall(function()
                local myBoat = CheckBoat()
                if not myBoat and not (CheckShark() and _G.Shark or CheckTerrorShark() and _G.TerrorShark or CheckFishCrew() and _G.MobCrew or CheckPiranha() and _G.Piranha) and not (CheckEnemiesBoat() and _G.FishBoat) and not (CheckSeaBeast() and _G.SeaBeast1) and not (_G.PGB and CheckPirateGrandBrigade()) and not (_G.HCM and CheckHauntedCrew()) and not (_G.Leviathan1 and CheckLeviathan()) then
                    local buyBoatCFrame = CFrame.new(-16927.451, 9.086, 433.864)
                    TeleportToTarget(buyBoatCFrame)
                    if (buyBoatCFrame.Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 10 then
                        replicated.Remotes.CommF_:InvokeServer("BuyBoat", _G.SelectedBoat)
                    end
                elseif myBoat and not (CheckShark() and _G.Shark or CheckTerrorShark() and _G.TerrorShark or CheckFishCrew() and _G.MobCrew or CheckPiranha() and _G.Piranha) and not (CheckEnemiesBoat() and _G.FishBoat) and not (CheckSeaBeast() and _G.SeaBeast1) and not (_G.PGB and CheckPirateGrandBrigade()) and not (_G.HCM and CheckHauntedCrew()) and not (_G.Leviathan1 and CheckLeviathan()) then
                    if plr.Character.Humanoid.Sit == false then
                        local boatSeatCFrame = myBoat.VehicleSeat.CFrame * CFrame.new(0, 1, 0)
                        _tp(boatSeatCFrame)
                    else
                        local CFrameSelectedZone
                        if _G.DangerSc == "Lv 1" then CFrameSelectedZone = CFrame.new(-21998.375, 30.0006084, -682.309143)
                        elseif _G.DangerSc == "Lv 2" then CFrameSelectedZone = CFrame.new(-26779.5215, 30.0005474, -822.858032)
                        elseif _G.DangerSc == "Lv 3" then CFrameSelectedZone = CFrame.new(-31171.957, 30.0001011, -2256.93774)
                        elseif _G.DangerSc == "Lv 4" then CFrameSelectedZone = CFrame.new(-34054.6875, 30.2187767, -2560.12012)
                        elseif _G.DangerSc == "Lv 5" then CFrameSelectedZone = CFrame.new(-38887.5547, 30.0004578, -2162.99023)
                        elseif _G.DangerSc == "Lv 6" then CFrameSelectedZone = CFrame.new(-44541.7617, 30.0003204, -1244.8584)
                        elseif _G.DangerSc == "Lv Infinite" then CFrameSelectedZone = CFrame.new(-10000000, 31, 37016.25)
                        end
                        repeat
                            wait()
                            if (not _G.FishBoat and CheckEnemiesBoat()) or (not _G.PGB and CheckPirateGrandBrigade()) or (not _G.TerrorShark and CheckTerrorShark()) then
                                _tp(CFrameSelectedZone * CFrame.new(0, 150, 0))
                            else
                                _tp(CFrameSelectedZone)
                            end
                        until _G.SailBoats == false or (CheckShark() and _G.Shark or CheckTerrorShark() and _G.TerrorShark or CheckFishCrew() and _G.MobCrew or CheckPiranha() and _G.Piranha) or CheckSeaBeast() and _G.SeaBeast1 or CheckEnemiesBoat() and _G.FishBoat or _G.Leviathan1 and CheckLeviathan() or _G.HCM and CheckHauntedCrew() or _G.PGB and CheckPirateGrandBrigade() or plr.Character:WaitForChild("Humanoid").Sit == false
                        plr.Character.Humanoid.Sit = false
                    end
                end
            end)
        end
    end
end)
spawn(function()
    while wait(0.1) do
        pcall(function()
            for a, b in pairs(workspace.Boats:GetChildren()) do
                for c, d in pairs(workspace.Boats[b.Name]:GetDescendants()) do
                    if d:IsA("BasePart") then
                        if _G.SailBoats or _G.Prehis_Find or _G.FindMirage or _G.SailBoat_Hydra or _G.AutofindKitIs then
                            d.CanCollide = false
                        else
                            d.CanCollide = true
                        end
                    end
                end
            end
        end)
    end
end)

Tabs.SeaEvent:AddSection("Entity Sea Event")

Tabs.SeaEvent:AddToggle({ Name = "Auto Shark", Default = GetConfig("ToggleAutoShark", false), Callback = function(Value)
    _G.Shark = Value
    SetConfig("ToggleAutoShark", Value)
end })
_G.Shark = GetConfig("ToggleAutoShark", false)
Tabs.SeaEvent:AddToggle({ Name = "Auto Piranha", Default = GetConfig("ToggleAutoPiranha", false), Callback = function(Value)
    _G.Piranha = Value
    SetConfig("ToggleAutoPiranha", Value)
end })
_G.Piranha = GetConfig("ToggleAutoPiranha", false)
Tabs.SeaEvent:AddToggle({ Name = "Auto Terror Shark", Default = GetConfig("ToggleAutoTerrorShark", false), Callback = function(Value)
    _G.TerrorShark = Value
    SetConfig("ToggleAutoTerrorShark", Value)
end })
_G.TerrorShark = GetConfig("ToggleAutoTerrorShark", false)
Tabs.SeaEvent:AddToggle({ Name = "Auto Fish Crew Member", Default = GetConfig("ToggleAutoFishCrew", false), Callback = function(Value)
    _G.MobCrew = Value
    SetConfig("ToggleAutoFishCrew", Value)
end })
_G.MobCrew = GetConfig("ToggleAutoFishCrew", false)
Tabs.SeaEvent:AddToggle({ Name = "Auto Haunted Crew Member", Default = GetConfig("ToggleAutoHauntedCrew", false), Callback = function(Value)
    _G.HCM = Value
    SetConfig("ToggleAutoHauntedCrew", Value)
end })
_G.HCM = GetConfig("ToggleAutoHauntedCrew", false)
Tabs.SeaEvent:AddToggle({ Name = "Auto Attack PirateGrandBrigade", Default = GetConfig("ToggleAutoPGB", false), Callback = function(Value)
    _G.PGB = Value
    SetConfig("ToggleAutoPGB", Value)
end })
_G.PGB = GetConfig("ToggleAutoPGB", false)
Tabs.SeaEvent:AddToggle({ Name = "Auto Attack Fish Boat", Default = GetConfig("ToggleAutoFishBoat", false), Callback = function(Value)
    _G.FishBoat = Value
    SetConfig("ToggleAutoFishBoat", Value)
end })
_G.FishBoat = GetConfig("ToggleAutoFishBoat", false)
Tabs.SeaEvent:AddToggle({ Name = "Auto Attack Sea Beast", Default = GetConfig("ToggleAutoSeaBeast", false), Callback = function(Value)
    _G.SeaBeast1 = Value
    SetConfig("ToggleAutoSeaBeast", Value)
end })
_G.SeaBeast1 = GetConfig("ToggleAutoSeaBeast", false)

spawn(function()
    while wait() do
        pcall(function()
            if _G.Shark then
                if CheckShark() then
                    for b, c in pairs(workspace.Enemies:GetChildren()) do
                        if c.Name == "Shark" then
                            if Attack.Alive(c) then
                                repeat task.wait() Attack.Kill(c, _G.Shark) until _G.Shark == false or not c.Parent or c.Humanoid.Health <= 0
                            end
                        end
                    end
                end
            end
            if _G.TerrorShark then
                if CheckTerrorShark() then
                    for b, c in pairs(workspace.Enemies:GetChildren()) do
                        if c.Name == "Terrorshark" then
                            if Attack.Alive(c) then
                                repeat task.wait() Attack.KillSea(c, _G.TerrorShark) until _G.TerrorShark == false or not c.Parent or c.Humanoid.Health <= 0
                            end
                        end
                    end
                end
            end
            if _G.Piranha then
                if CheckPiranha() then
                    for b, c in pairs(workspace.Enemies:GetChildren()) do
                        if c.Name == "Piranha" then
                            if Attack.Alive(c) then
                                repeat task.wait() Attack.Kill(c, _G.Piranha) until _G.Piranha == false or not c.Parent or c.Humanoid.Health <= 0
                            end
                        end
                    end
                end
            end
            if _G.MobCrew then
                if CheckFishCrew() then
                    for b, c in pairs(workspace.Enemies:GetChildren()) do
                        if c.Name == "Fish Crew Member" then
                            if Attack.Alive(c) then
                                repeat task.wait() Attack.Kill(c, _G.MobCrew) until _G.MobCrew == false or not c.Parent or c.Humanoid.Health <= 0
                            end
                        end
                    end
                end
            end
            if _G.HCM then
                if CheckHauntedCrew() then
                    for b, c in pairs(workspace.Enemies:GetChildren()) do
                        if c.Name == "Haunted Crew Member" then
                            if Attack.Alive(c) then
                                repeat task.wait() Attack.Kill(c, _G.HCM) until _G.HCM == false or not c.Parent or c.Humanoid.Health <= 0
                            end
                        end
                    end
                end
            end
            if _G.SeaBeast1 then
                if workspace.SeaBeasts:FindFirstChild("SeaBeast1") then
                    for a, b in pairs(workspace.SeaBeasts:GetChildren()) do
                        if b:FindFirstChild("HumanoidRootPart") and b:FindFirstChild("Health") and b.Health.Value > 0 then
                            repeat
                                task.wait()
                                spawn(function()
                                    _tp(CFrame.new(b.HumanoidRootPart.Position.X, game:GetService("Workspace").Map["WaterBase-Plane"].Position.Y + 200, b.HumanoidRootPart.Position.Z))
                                end)
                                if plr:DistanceFromCharacter(b.HumanoidRootPart.CFrame.Position) <= 500 then
                                    MousePos = b.HumanoidRootPart.CFrame.Position
                                    if getgenv().M1FruitSeaBeast then
                                        weaponSc("Blox Fruit")
                                    elseif CheckF() then
                                        weaponSc("Blox Fruit")
                                        Useskills("Blox Fruit", "Z"); Useskills("Blox Fruit", "X"); Useskills("Blox Fruit", "C")
                                    else
                                        Useskills("Melee", "Z"); Useskills("Melee", "X"); Useskills("Melee", "C")
                                        wait(.1)
                                        Useskills("Sword", "Z"); Useskills("Sword", "X")
                                        wait(.1)
                                        Useskills("Blox Fruit", "Z"); Useskills("Blox Fruit", "X"); Useskills("Blox Fruit", "C")
                                        wait(.1)
                                        Useskills("Gun", "Z"); Useskills("Gun", "X")
                                    end
                                end
                            until _G.SeaBeast1 == false or not b:FindFirstChild("HumanoidRootPart") or not b.Parent or b.Health.Value <= 0
                        end
                    end
                end
            end
            if _G.Leviathan1 then
                if workspace.SeaBeasts:FindFirstChild("Leviathan") then
                    for a, b in pairs(workspace.SeaBeasts:GetChildren()) do
                        if b:FindFirstChild("HumanoidRootPart") and b:FindFirstChild("Leviathan Segment") and b:FindFirstChild("Health") and b.Health.Value > 0 then
                            repeat
                                task.wait()
                                spawn(function()
                                    _tp(CFrame.new(b.HumanoidRootPart.Position.X, game:GetService("Workspace").Map["WaterBase-Plane"].Position.Y + 200, b.HumanoidRootPart.Position.Z))
                                end)
                                if plr:DistanceFromCharacter(b.HumanoidRootPart.CFrame.Position) <= 500 then
                                    MousePos = b:FindFirstChild("Leviathan Segment").Position
                                    if CheckF() then
                                        weaponSc("Blox Fruit")
                                        Useskills("Blox Fruit", "Z"); Useskills("Blox Fruit", "X"); Useskills("Blox Fruit", "C")
                                    else
                                        Useskills("Melee", "Z"); Useskills("Melee", "X"); Useskills("Melee", "C")
                                        wait(.1)
                                        Useskills("Sword", "Z"); Useskills("Sword", "X")
                                        wait(.1)
                                        Useskills("Blox Fruit", "Z"); Useskills("Blox Fruit", "X"); Useskills("Blox Fruit", "C")
                                        wait(.1)
                                        Useskills("Gun", "Z"); Useskills("Gun", "X")
                                    end
                                end
                            until _G.Leviathan1 == false or not b:FindFirstChild("HumanoidRootPart") or not b.Parent or b.Health.Value <= 0
                        end
                    end
                end
            end
            if _G.FishBoat then
                if CheckEnemiesBoat() then
                    for a, b in pairs(workspace.Enemies:GetChildren()) do
                        if b:FindFirstChild("Health") and b.Health.Value > 0 and b:FindFirstChild("VehicleSeat") then
                            repeat
                                task.wait()
                                spawn(function()
                                    if b.Name == "FishBoat" then _tp(b.Engine.CFrame * CFrame.new(0, -50, -25)) end
                                end)
                                if plr:DistanceFromCharacter(b.Engine.CFrame.Position) <= 150 then
                                    MousePos = b.Engine.CFrame.Position
                                    if CheckF() then
                                        weaponSc("Blox Fruit")
                                        Useskills("Blox Fruit", "Z"); Useskills("Blox Fruit", "X"); Useskills("Blox Fruit", "C")
                                    else
                                        Useskills("Melee", "Z"); Useskills("Melee", "X"); Useskills("Melee", "C")
                                        wait(.1)
                                        Useskills("Sword", "Z"); Useskills("Sword", "X")
                                        wait(.1)
                                        Useskills("Blox Fruit", "Z"); Useskills("Blox Fruit", "X"); Useskills("Blox Fruit", "C")
                                        wait(.1)
                                        Useskills("Gun", "Z"); Useskills("Gun", "X")
                                    end
                                end
                            until _G.FishBoat == false or not b:FindFirstChild("VehicleSeat") or b.Health.Value <= 0
                        end
                    end
                end
            end
            if _G.PGB then
                if CheckPirateGrandBrigade() then
                    for a, b in pairs(workspace.Enemies:GetChildren()) do
                        if b:FindFirstChild("Health") and b.Health.Value > 0 and b:FindFirstChild("VehicleSeat") then
                            repeat
                                task.wait()
                                spawn(function()
                                    if b.Name == "PirateBrigade" then _tp(b.Engine.CFrame * CFrame.new(0, -30, -10))
                                    elseif b.Name == "PirateGrandBrigade" then _tp(b.Engine.CFrame * CFrame.new(0, -50, -50)) end
                                end)
                                if plr:DistanceFromCharacter(b.Engine.CFrame.Position) <= 150 then
                                    MousePos = b.Engine.CFrame.Position
                                    if CheckF() then
                                        weaponSc("Blox Fruit")
                                        Useskills("Blox Fruit", "Z"); Useskills("Blox Fruit", "X"); Useskills("Blox Fruit", "C")
                                    else
                                        Useskills("Melee", "Z"); Useskills("Melee", "X"); Useskills("Melee", "C")
                                        wait(.1)
                                        Useskills("Sword", "Z"); Useskills("Sword", "X")
                                        wait(.1)
                                        Useskills("Blox Fruit", "Z"); Useskills("Blox Fruit", "X"); Useskills("Blox Fruit", "C")
                                        wait(.1)
                                        Useskills("Gun", "Z"); Useskills("Gun", "X")
                                    end
                                end
                            until _G.PGB == false or not b:FindFirstChild("VehicleSeat") or b.Health.Value <= 0
                        end
                    end
                end
            end
        end)
    end
end)

Tabs.SeaEvent:AddSection("Kitsune Island / Event")

local Check_Kitsu = Tabs.SeaEvent:AddParagraph("Kitsune Island", "Kitsune Island Status")
spawn(function()
    while wait(0.2) do
        pcall(function()
            if workspace.Map:FindFirstChild("KitsuneIsland") or workspace._WorldOrigin.Locations:FindFirstChild("Kitsune Island") then
                Check_Kitsu:SetDescription("Kitsune Island : True")
            else
                Check_Kitsu:SetDescription("Kitsune Island : False")
            end
        end)
    end
end)

Tabs.SeaEvent:AddToggle({ Name = "Auto Find Kitsune Island", Default = GetConfig("ToggleAutoFindKitsune", false), Callback = function(Value)
    _G.AutofindKitIs = Value
    SetConfig("ToggleAutoFindKitsune", Value)
end })
_G.AutofindKitIs = GetConfig("ToggleAutoFindKitsune", false)
spawn(function()
    while wait() do
        if _G.AutofindKitIs then
            pcall(function()
                if not workspace["_WorldOrigin"].Locations:FindFirstChild("Kitsune Island", true) then
                    local myBoat = CheckBoat()
                    if not myBoat then
                        local buyBoatCFrame = CFrame.new(-16927.451, 9.086, 433.864)
                        TeleportToTarget(buyBoatCFrame)
                        if (buyBoatCFrame.Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 10 then
                            replicated.Remotes.CommF_:InvokeServer("BuyBoat", _G.SelectedBoat)
                        end
                    else
                        if plr.Character.Humanoid.Sit == false then
                            local boatSeatCFrame = myBoat.VehicleSeat.CFrame * CFrame.new(0, 1, 0)
                            _tp(boatSeatCFrame)
                        else
                            local targetDestination = CFrame.new(-10000000, 31, 37016.25)
                            repeat
                                wait()
                                if CheckEnemiesBoat() or CheckTerrorShark() or CheckPirateGrandBrigade() then
                                    _tp(CFrame.new(-10000000, 150, 37016.25))
                                else
                                    _tp(CFrame.new(-10000000, 31, 37016.25))
                                end
                            until not _G.AutofindKitIs or (targetDestination.Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 10 or workspace["_WorldOrigin"].Locations:FindFirstChild("Kitsune Island") or plr.Character.Humanoid.Sit == false
                            plr.Character.Humanoid.Sit = false
                        end
                    end
                else
                    _tp(workspace._WorldOrigin.Locations:FindFirstChild("Kitsune Island").CFrame * CFrame.new(0, 500, 0))
                end
            end)
        end
    end
end)

Tabs.SeaEvent:AddToggle({ Name = "Auto Teleport to Shrine Actived", Default = GetConfig("ToggleTweenShrine", false), Callback = function(Value)
    _G.tweenShrine = Value
    SetConfig("ToggleTweenShrine", Value)
end })
_G.tweenShrine = GetConfig("ToggleTweenShrine", false)
spawn(function()
    while wait(.1) do
        if _G.tweenShrine then
            pcall(function()
                local kit_is = workspace.Map:FindFirstChild("KitsuneIsland") or workspace._WorldOrigin.Locations:FindFirstChild("Kitsune Island")
                local shrineActive = kit_is and kit_is:FindFirstChild("ShrineActive")
                if shrineActive then
                    for _, v in next, shrineActive:GetDescendants() do
                        if v:IsA("BasePart") and v.Name:find("NeonShrinePart") then
                            replicated.Modules.Net:FindFirstChild("RE/TouchKitsuneStatue"):FireServer()
                            repeat wait() _tp(v.CFrame * CFrame.new(0, 2, 0)) until _G.tweenShrine == false or not kit_is
                        end
                    end
                elseif kit_is then
                    _tp(kit_is.CFrame * CFrame.new(0, 500, 0))
                end
            end)
        end
    end
end)

Tabs.SeaEvent:AddToggle({ Name = "Auto Collect Azure Ember", Default = GetConfig("ToggleCollectEmber", false), Callback = function(Value)
    _G.Collect_Ember = Value
    SetConfig("ToggleCollectEmber", Value)
end })
_G.Collect_Ember = GetConfig("ToggleCollectEmber", false)
spawn(function()
    while wait(.1) do
        if _G.Collect_Ember then
            pcall(function()
                if workspace:WaitForChild("AttachedAzureEmber") or workspace:WaitForChild("EmberTemplate") then
                    notween(workspace:WaitForChild("EmberTemplate"):FindFirstChild("Part").CFrame)
                else
                    local kit_is = workspace._WorldOrigin.Locations:FindFirstChild("Kitsune Island")
                    if kit_is then
                        _tp(kit_is.CFrame * CFrame.new(0, 500, 0))
                        replicated.Modules.Net["RF/KitsuneStatuePray"]:InvokeServer()
                    end
                end
            end)
        end
    end
end)

Tabs.SeaEvent:AddToggle({ Name = "Auto Trade Azure Ember", Default = GetConfig("ToggleTradeEmber", false), Callback = function(Value)
    _G.Trade_Ember = Value
    SetConfig("ToggleTradeEmber", Value)
end })
_G.Trade_Ember = GetConfig("ToggleTradeEmber", false)
spawn(function()
    while wait(.1) do
        if _G.Trade_Ember then
            pcall(function()
                if workspace["_WorldOrigin"].Locations:FindFirstChild("Kitsune Island", true) then
                    replicated.Modules.Net:FindFirstChild("RF/KitsuneStatuePray"):InvokeServer()
                end
            end)
        end
    end
end)

Tabs.SeaEvent:AddButton({ Name = "Trade Items Azure", Callback = function()
    replicated.Modules.Net:FindFirstChild("RF/KitsuneStatuePray"):InvokeServer()
end })

Tabs.SeaEvent:AddButton({ Name = "Talk with kitsune statue", Callback = function()
    replicated.Modules.Net:FindFirstChild("RE/TouchKitsuneStatue"):FireServer()
end })

Tabs.SeaEvent:AddSection("Frozen Dimension Event")

local FloD = Tabs.SeaEvent:AddParagraph("Frozen Dimension", "FrozenDimension Status")
spawn(function()
    while wait(0.2) do
        pcall(function()
            if workspace._WorldOrigin.Locations:FindFirstChild('Frozen Dimension') then
                FloD:SetDescription('Frozen Dimension : True')
            else
                FloD:SetDescription('Frozen Dimension : False')
            end
        end)
    end
end)

local SPYING = Tabs.SeaEvent:AddParagraph("Spy Status", "Spy Status")
spawn(function()
    while wait(0.2) do
        pcall(function()
            local spycheck = string.match(replicated.Remotes.CommF_:InvokeServer("InfoLeviathan", "1"), "%d+")
            if spycheck then
                SPYING:SetDescription("Spy Leviathan : " .. tostring(spycheck))
                if tonumber(spycheck) == 5 then
                    SPYING:SetDescription("Spy Leviathan : Already Done!!")
                end
            end
        end)
    end
end)

Tabs.SeaEvent:AddButton({ Name = "Buy Spy", Callback = function()
    replicated.Remotes.CommF_:InvokeServer("InfoLeviathan", "2")
end })

Tabs.SeaEvent:AddToggle({ Name = "Auto Teleport Frozen Dimension", Default = GetConfig("ToggleFrozenTP", false), Callback = function(Value)
    _G.FrozenTP = Value
    SetConfig("ToggleFrozenTP", Value)
end })
_G.FrozenTP = GetConfig("ToggleFrozenTP", false)
spawn(function()
    while wait(.1) do
        if _G.FrozenTP then
            pcall(function()
                if workspace.Map:FindFirstChild("LeviathanGate") then
                    _tp(workspace.Map.LeviathanGate.CFrame)
                    replicated:WaitForChild("Remotes"):WaitForChild("CommF_"):InvokeServer("OpenLeviathanGate")
                end
            end)
        end
    end
end)

Tabs.SeaEvent:AddToggle({ Name = "Auto Drive To Hydra Island", Default = GetConfig("ToggleSailHydra", false), Callback = function(Value)
    _G.SailBoat_Hydra = Value
    SetConfig("ToggleSailHydra", Value)
end })
_G.SailBoat_Hydra = GetConfig("ToggleSailHydra", false)
spawn(function()
    while wait() do
        if _G.SailBoat_Hydra then
            pcall(function()
                local myBoat = CheckBoat()
                if not myBoat then
                    local buyBoatCFrame = CFrame.new(-16927.451, 9.086, 433.864)
                    TeleportToTarget(buyBoatCFrame)
                    if (buyBoatCFrame.Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 10 then
                        replicated.Remotes.CommF_:InvokeServer("BuyBoat", _G.SelectedBoat)
                    end
                elseif myBoat then
                    if plr.Character.Humanoid.Sit == false then
                        local boatSeatCFrame = myBoat.VehicleSeat.CFrame * CFrame.new(0, 1, 0)
                        _tp(boatSeatCFrame)
                    else
                        repeat
                            wait()
                            if CheckEnemiesBoat() or CheckPirateGrandBrigade() or CheckTerrorShark() then
                                _tp(CFrame.new(5433, 150, 290))
                            else
                                _tp(CFrame.new(5433, 35, 290))
                            end
                        until _G.SailBoat_Hydra == false or plr.Character:WaitForChild("Humanoid").Sit == false
                        plr.Character.Humanoid.Sit = false
                    end
                end
            end)
        end
    end
end)

Tabs.SeaEvent:AddToggle({ Name = "Auto Attack Leviathan", Default = GetConfig("ToggleAutoLeviathan", false), Callback = function(Value)
    _G.Leviathan1 = Value
    SetConfig("ToggleAutoLeviathan", Value)
end })
_G.Leviathan1 = GetConfig("ToggleAutoLeviathan", false)

-- ============================================================================
-- [ĐỢT 8] UI cho NÂNG CẤP RACE V2 / V3 — chèn vào tab "Player",
-- ngay TRƯỚC section "Movement" (dòng 8322 của script gốc).
-- Thư viện UI giữ nguyên 100%, chỉ thêm dòng.
-- ============================================================================
do
    local RC = getgenv().LDZRace
    if RC then
        local SET = RC.SET

        Tabs.Player:AddSection("Nâng cấp Race (V2 → V3)")

        Tabs.Player:AddParagraph("Hub cũ thiếu gì",
            "Script gốc KHÔNG có một dòng nào về Race: grep 'Alchemist' / 'Wenlocktoad' / "
            .. "'CheckRace' = 0 kết quả. Nghĩa là muốn lên V2/V3 bạn phải tự đi hái 3 bông hoa, "
            .. "tự tìm Swan Pirate, tự nộp cho Alchemist, rồi tự làm quest V3 theo từng tộc "
            .. "(Human diệt boss, Mink mở rương, Cyborg cần trái ác quỷ, Fishman diệt Sea Beast, "
            .. "Skypiea/Ghoul phải giết người chơi). Phần dưới đây port từ ToshiroXzk Hub, "
            .. "nhưng dùng engine di chuyển + đánh sẵn có của Hắc Bào nên không phụ thuộc "
            .. "TweenManager/FloatForce của bản đó.")

        local raceStatus = Tabs.Player:AddParagraph("Trạng thái Race", "Tắt")

        Tabs.Player:AddDropdown({
            Name = "Engine Race",
            Description = "ToshiroXzk = dãy remote Alchemist/Wenlocktoad. Tắt = không làm gì",
            Options = { "ToshiroXzk", "Tắt" },
            Default = SET.Engine,
            Callback = function(v)
                SET.Engine = tostring(v)
                SetConfig("RaceEngine", SET.Engine)
                if SET.Engine ~= "ToshiroXzk" then RC.Stop() end
            end
        })

        local function raceToggle(name, desc, key, cfgKey, default)
            SET[key] = GetConfig(cfgKey, default)
            Tabs.Player:AddToggle({
                Name = name, Description = desc, Default = SET[key],
                Callback = function(v)
                    SET[key] = (v == true)
                    SetConfig(cfgKey, SET[key])
                end
            })
        end

        raceToggle("Tự lên Race V2 (Alchemist)",
            "V1 → V2: trả 500k Beli, hái Flower 1/2/3, diệt Swan Pirate rồi nộp cho Alchemist",
            "AutoV2", "RaceAutoV2", false)
        raceToggle("Tự lên Race V3 (Wenlocktoad)",
            "V2 → V3: nhận/nộp quest rồi làm điều kiện riêng của tộc bạn (xem trạng thái bên dưới)",
            "AutoV3", "RaceAutoV3", false)
        raceToggle("Cho phép PVP (Skypiea / Ghoul V3)",
            "V3 của Skypiea và Ghoul BẮT BUỘC giết người chơi khác. Tắt mặc định: script sẽ "
            .. "chỉ báo cho bạn biết chứ không tự bật PVP",
            "AllowPvp", "RacePvp", false)
        raceToggle("Fishman V3: tự diệt Sea Beast",
            "Tộc Fishman cần diệt Sea Beast — dùng engine đánh biển sẵn có của hub",
            "FishSeaBeast", "RaceFish", true)
        raceToggle("Hiện thông báo",
            "Báo khi thiếu Beli, khi cần PVP, khi đã lên V2/V3",
            "Notify", "RaceNotify", true)

        Tabs.Player:AddSlider({
            Name = "Số rương cần mở (Mink V3)",
            Description = "Tộc Mink lên V3 bằng cách mở rương. Đủ số này thì dừng và chờ server cập nhật",
            Min = 1, Max = 50, Default = SET.MinkChests,
            Callback = function(v)
                SET.MinkChests = tonumber(v) or 12
                SetConfig("RaceMinkChests", SET.MinkChests)
            end
        })

        Tabs.Player:AddButton({
            Name = "Kiểm tra Race ngay",
            Description = "Đọc V1/V2/V3/V4 + tộc + số Beli rồi báo ra màn hình",
            Callback = function()
                local v = RC.Check(true)
                Window:Notify({
                    Title = "Hắc Bào Hub",
                    Content = "Race: " .. tostring(v) .. " · tộc " .. tostring(RC.RaceName())
                        .. " · Beli " .. tostring(RC.Beli())
                        .. " · Alchemist=" .. tostring(RC.State.alch)
                        .. " · Wenlocktoad=" .. tostring(RC.State.wen),
                    Image = getgenv().LDZ_UIAvatar or "rbxassetid://91483325297462",
                    Duration = 5,
                })
                raceStatus:Set(RC.StatusText())
            end
        })

        Tabs.Player:AddButton({
            Name = "Dừng nâng cấp Race",
            Description = "Tắt cả V2 lẫn V3, reset bộ đếm rương",
            Callback = function()
                RC.Stop()
                raceStatus:Set(RC.StatusText())
                Window:Notify({ Title = "Hắc Bào Hub", Content = "Đã dừng nâng cấp Race.", Duration = 3 })
            end
        })

        -- MỘT vòng chạy nền: hỏi remote theo nhịp SET.PollEvery (mặc định 2 giây,
        -- bản donor hỏi 0.1 giây -> dễ bị server chặn), cập nhật chữ mỗi ~30 khung hình.
        spawn(function()
            local n, lastPoll = 0, 0
            while task.wait() do
                n = n + 1
                pcall(function()
                    if SET.Engine ~= "ToshiroXzk" then return end
                    if not (SET.AutoV2 or SET.AutoV3) then return end
                    if tick() - lastPoll >= (SET.PollEvery or 2) then
                        lastPoll = tick()
                        RC.Tick()
                    end
                    if n % 30 == 0 then raceStatus:Set(RC.StatusText()) end
                end)
            end
        end)

        raceStatus:Set(RC.StatusText())
    end
end
Tabs.Player:AddSection("Movement")

Tabs.Player:AddToggle({
    Name = "Speed Run Player",
    Default = GetConfig("ToggleSpeedRun", false),
    Callback = function(Value)
        InfAbility = Value
        SetConfig("ToggleSpeedRun", Value)
        if Value == false then
            local hrp = game:GetService("Players").LocalPlayer.Character.HumanoidRootPart
            if hrp:FindFirstChild("Agility") then
                hrp.Agility:Destroy()
            end
        end
    end
})
spawn(function()
    while wait() do
        if InfAbility then
            InfAb()
        end
    end
end)

Tabs.Player:AddToggle({
    Name = "Dash no Cd",
    Default = GetConfig("ToggleDashNoCD", false),
    Callback = function(Value)
        getgenv().DodgeNoCD = Value
        SetConfig("ToggleDashNoCD", Value)
    end
})
local function NoCooldown()
    local dodgeScript = game.Players.LocalPlayer.Character:WaitForChild("Dodge")
    for i, v in next, getgc() do
        if typeof(v) == "function" then
            local funcEnv = getfenv(v)
            if funcEnv.script == dodgeScript then
                for i2, v2 in next, getupvalues(v) do
                    if tostring(v2) == "0.4" then
                        setupvalue(v, i2, 0)
                    end
                end
            end
        end
    end
end
spawn(function()
    while wait() do
        if getgenv().DodgeNoCD then
            pcall(NoCooldown)
        end
        wait()
    end
end)

Tabs.Player:AddToggle({
    Name = "Inf Soru",
    Default = GetConfig("ToggleInfSoru", false),
    Callback = function(Value)
        getgenv().InfiniteSoru = Value
        SetConfig("ToggleInfSoru", Value)
    end
})
local function InfiniteSoruLoop()
    while getgenv().InfiniteSoru do
        local character = game:GetService("Players").LocalPlayer.Character
        if character and character:FindFirstChild("HumanoidRootPart") then
            for i, v in next, getgc() do
                if typeof(v) == "function" and getfenv(v).script == character:WaitForChild("Soru") then
                    for i2, v2 in pairs(debug.getupvalues(v)) do
                        if type(v2) == "table" and v2.LastUse then
                            repeat
                                setupvalue(v, i2, { LastAfter = 0, LastUse = 0 })
                                task.wait()
                            until not getgenv().InfiniteSoru or character.Humanoid.Health <= 0
                        end
                    end
                end
            end
        end
        task.wait()
    end
end
spawn(function()
    while wait() do
        if getgenv().InfiniteSoru then
            pcall(function()
                InfiniteSoruLoop()
            end)
        end
        task.wait()
    end
end)

Tabs.Player:AddToggle({
    Name = "Inf Geppo",
    Default = GetConfig("ToggleInfGeppo", false),
    Callback = function(Value)
        getgenv().InfiniteGeppo = Value
        SetConfig("ToggleInfGeppo", Value)
    end
})
local function InfiniteGeppoLoop()
    while getgenv().InfiniteGeppo do
        for i, v in next, getgc() do
            if typeof(v) == "function" and getfenv(v).script == game.Players.LocalPlayer.Character:WaitForChild("Geppo") then
                for i2, v2 in next, getupvalues(v) do
                    if tostring(v2) == "0" then
                        repeat
                            setupvalue(v, i2, 0)
                            wait()
                        until not getgenv().InfiniteGeppo
                        or game:GetService("Players").LocalPlayer.Character.Humanoid.Health <= 0
                    end
                end
            end
        end
        wait()
    end
end
spawn(function()
    while wait() do
        if getgenv().InfiniteGeppo then
            pcall(function()
                InfiniteGeppoLoop()
            end)
        end
        wait()
    end
end)

Tabs.Player:AddToggle({
    Name = "No Clip",
    Default = GetConfig("ToggleNoClip", false),
    Callback = function(Value)
        getgenv().NoClip = Value
        SetConfig("ToggleNoClip", Value)
    end
})
spawn(function()
    pcall(function()
        game:GetService("RunService").Stepped:Connect(function()
            if getgenv().NoClip then
                for _, v in pairs(game.Players.LocalPlayer.Character:GetDescendants()) do
                    if v:IsA("BasePart") or v:IsA("Part") then
                        v.CanCollide = false
                    end
                end
            end
        end)
    end)
end)

Tabs.Player:AddToggle({
    Name = "Walk On Water",
    Default = GetConfig("ToggleWalkOnWater", true),
    Callback = function(Value)
        getgenv().WalkWater = Value
        SetConfig("ToggleWalkOnWater", Value)
    end
})
spawn(function()
    while wait() do
        pcall(function()
            if getgenv().WalkWater then
                game:GetService("Workspace").Map["WaterBase-Plane"].Size = Vector3.new(1000, 112, 1000)
            else
                game:GetService("Workspace").Map["WaterBase-Plane"].Size = Vector3.new(1000, 80, 1000)
            end
        end)
    end
end)

Tabs.Player:AddSection("ESP")

Tabs.Player:AddToggle({
    Name = "ESP Berry",
    Default = GetConfig("ToggleESPBerry", false),
    Callback = function(Value)
        Berry = Value
        SetConfig("ToggleESPBerry", Value)
        while Berry do
            wait()
            UpdateBerriesESP()
        end
    end
})
spawn(function()
    while wait() do
        if Berry then UpdateBerriesESP() end
    end
end)

Tabs.Player:AddToggle({
    Name = "ESP Island",
    Default = GetConfig("ToggleESPIsland", false),
    Callback = function(Value)
        IslandESP = Value
        SetConfig("ToggleESPIsland", Value)
        while IslandESP do
            wait()
            UpdateIslandESP()
        end
    end
})
spawn(function()
    while wait() do
        if IslandESP then UpdateIslandESP() end
    end
end)

Tabs.Player:AddToggle({
    Name = "ESP Fruit",
    Default = GetConfig("ToggleESPFruit", false),
    Callback = function(Value)
        DevilFruitESP = Value
        SetConfig("ToggleESPFruit", Value)
        while DevilFruitESP do
            wait()
            UpdateDevilChams()
        end
    end
})
spawn(function()
    while wait() do
        if DevilFruitESP then UpdateDevilChams() end
    end
end)

Tabs.Player:AddToggle({
    Name = "ESP Player",
    Default = GetConfig("ToggleESPPlayer", false),
    Callback = function(Value)
        ESPPlayer = Value
        SetConfig("ToggleESPPlayer", Value)
        while ESPPlayer do
            wait()
            UpdatePlayerChams()
        end
    end
})

-- ===== Utility (LAMDIEUDEzz) =====
Tabs.Local:AddSection("Utility")

Tabs.Local:AddButton({
    Name = "Copy Job ID",
    Callback = function()
        local ok = pcall(function() setclipboard(tostring(game.JobId)) end)
        Window:Notify({
            Title = "Job ID",
            Content = ok and "Đã copy Job ID" or "Executor không hỗ trợ copy",
            Duration = 4
        })
    end
})

local UtilJobId = ""
Tabs.Local:AddTextBox({
    Name = "Job ID",
    Placeholder = "dán Job ID vào đây",
    Callback = function(v)
        UtilJobId = (tostring(v or ""):gsub("%s+", ""))
    end
})

Tabs.Local:AddButton({
    Name = "Join Job ID",
    Callback = function()
        if UtilJobId == "" then
            Window:Notify({ Title = "Job ID", Content = "Bạn chưa nhập Job ID", Duration = 4 })
            return
        end
        pcall(function()
            game:GetService("TeleportService"):TeleportToPlaceInstance(
                game.PlaceId, UtilJobId, game:GetService("Players").LocalPlayer
            )
        end)
    end
})

Tabs.Local:AddButton({
    Name = "FPS Boost",
    Callback = function()
        task.spawn(function()
            pcall(function()
                settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
                local light = game:GetService("Lighting")
                light.GlobalShadows = false
                light.FogEnd = 9e9
                for _, v in ipairs(light:GetChildren()) do
                    if v:IsA("BlurEffect") or v:IsA("SunRaysEffect") or v:IsA("BloomEffect") or v:IsA("DepthOfFieldEffect") then
                        v.Enabled = false
                    end
                end
            end)
            local n = 0
            for _, v in ipairs(workspace:GetDescendants()) do
                pcall(function()
                    if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Smoke") or v:IsA("Fire") or v:IsA("Sparkles") then
                        v.Enabled = false
                    elseif v:IsA("Decal") or v:IsA("Texture") then
                        v.Transparency = 1
                    elseif v:IsA("BasePart") and not v:IsA("Terrain") then
                        v.Material = Enum.Material.SmoothPlastic
                        v.CastShadow = false
                    end
                end)
                n = n + 1
                if n % 1500 == 0 then task.wait() end
            end
            Window:Notify({ Title = "FPS Boost", Content = "Đã giảm đồ họa", Duration = 4 })
        end)
    end
})

Tabs.Local:AddToggle({
    Name = "White Screen (tắt render 3D)",
    Default = false,
    Callback = function(Value)
        pcall(function()
            game:GetService("RunService"):Set3dRenderingEnabled(not Value)
        end)
    end
})

-- ===== VFX Painter engine (mod skin) =====
local VFXPainter = (function()
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    warn("[VFX Painter] LocalPlayer not found. Run this inside a Roblox game.")
    return
end

--=============================================================================
-- 1. CONFIG — Giữ nguyên 100% cấu hình lõi
--=============================================================================

local CONFIG = {
    TOGGLE_KEY = Enum.KeyCode.RightShift,
    START_ENABLED = true,

    SCAN_CHARACTER = true,
    SCAN_BACKPACK = true,
    WATCH_WORKSPACE = true,

    SCAN_PARTS = true,
    SCAN_LIGHTS = true,
    SCAN_HIGHLIGHTS = true,
    SCAN_FIRE = true,
    SCAN_SMOKE = true,
    SCAN_SPARKLES = true,

    SCAN_WEAPON_PARTS = true,
    LOCK_COLORS = true,
    WATCH_WORKSPACE_VFX = true,

    EFFECT_HUBS = { "_WorldOrigin" },

    HUB_EXCLUDE = {
        "PlayerAccessoriesProxy", "LightningCache", "WaterCFrame",
        "Posters", "Locations", "EnemySpawns", "EnemyRegions",
        "PermanentCampfires", "LightingZones", "BoatSpawns",
        "PlayerSpawns", "SubmarineLocations", "SafeZones",
        "InteractiveEffects", "Sounds", "FruitSpawns",
        "SkinnedCylinders", "Fireflies", "RespawnMarker",
        "CutParts", "WINDOW",
    },

    GLOW_MATERIALS = {
        [Enum.Material.Neon] = true,
        [Enum.Material.ForceField] = true,
    },

    EXTRA_WORKSPACE_ROOTS = {},

    EFFECT_KEYWORDS = {
        "effect", "vfx", "fx", "skill", "ability", "slash", "aura",
        "trail", "beam", "projectile", "explosion", "impact", "shockwave",
        "energy", "glow", "spark", "flash", "magic", "flame", "fire",
        "burn", "ice", "frost", "lightning", "thunder", "shock", "wind",
        "shadow", "void", "orb", "summon", "crescent", "claw", "kitsune",
        "dragon", "demon", "angel", "cosmic", "galaxy", "star", "burst",
        "wave", "smash", "punch", "kick", "muzzle", "hitbox",
        "weapon", "sword", "katana", "blade", "gun", "pistol", "rifle",
        "staff", "trident", "scythe", "dagger", "axe", "storm", "meteor",
        "tornado", "vortex", "ring", "portal", "spirit", "beast",
        "buddha", "godhuman", "superhuman", "sanguine", "sharkman",
        "leopard", "dough", "mochi", "venom", "rumble", "phoenix",
        "magma", "quake", "paw", "blizzard", "gravity", "barrier",
        "chop", "bomb", "spring", "sand", "falcon", "ghost", "revive",
        "awaken", "transform", "tail", "wing", "halo", "crown", "pulse",
    },

    SKIP_INVISIBLE_PARTS = false,
    DEBUG = false,
}

local GENERIC_EFFECT_ROOTS = {
    effects = true, effect = true, vfx = true, fx = true,
    visualeffects = true, ["skill effects"] = true, ["skilleffects"] = true,
    ["skill fx"] = true, skillfx = true, characters = true,
}

local function normalizeName(value)
    return string.lower(value):gsub("%s+", ""):gsub("_", "")
end

local EFFECT_HUBS = {}
for _, hubName in ipairs(CONFIG.EFFECT_HUBS) do
    EFFECT_HUBS[normalizeName(hubName)] = true
end

local HUB_EXCLUDE = {}
local HUB_EXCLUDE_SUBSTRINGS = {}
for _, excludedName in ipairs(CONFIG.HUB_EXCLUDE) do
    local key = normalizeName(excludedName)
    HUB_EXCLUDE[key] = true
    if #key >= 4 then
        table.insert(HUB_EXCLUDE_SUBSTRINGS, key)
    end
end

local function debugLog(...)
    if CONFIG.DEBUG then
        print("[VFX Painter]", ...)
    end
end

--=============================================================================
-- 2. PRESETS & STATE (Hỗ trợ cấu hình riêng từng nhóm Melee / Sword / Fruit / Gun)
--=============================================================================

local PRESETS = {
    {
        name = "Kitsune Đỏ",
        primary = Color3.fromRGB(255, 45, 85),
        secondary = Color3.fromRGB(255, 159, 199),
        core = Color3.fromRGB(255, 255, 255),
    },
    {
        name = "Galaxy",
        primary = Color3.fromRGB(27, 42, 110),
        secondary = Color3.fromRGB(91, 33, 182),
        core = Color3.fromRGB(255, 77, 240),
    },
    {
        name = "Lôi Tím",
        primary = Color3.fromRGB(91, 33, 182),
        secondary = Color3.fromRGB(192, 132, 252),
        core = Color3.fromRGB(255, 106, 213),
    },
    {
        name = "Super Pain",
        primary = Color3.fromRGB(56, 189, 248),
        secondary = Color3.fromRGB(255, 215, 0),
        core = Color3.fromRGB(255, 255, 255),
    },
    {
        name = "Ngọc Bích",
        primary = Color3.fromRGB(16, 185, 129),
        secondary = Color3.fromRGB(124, 255, 155),
        core = Color3.fromRGB(5, 6, 10),
    },
    {
        name = "Thái Cực",
        primary = Color3.fromRGB(16, 16, 18),
        secondary = Color3.fromRGB(244, 244, 246),
        core = Color3.fromRGB(255, 255, 255),
    },
}

local PRESET_MAP = {}
local PRESET_NAMES = {}
for _, p in ipairs(PRESETS) do
    PRESET_MAP[p.name] = p
    table.insert(PRESET_NAMES, p.name)
end

local function clonePalette(p)
    return {
        primary = p.primary,
        secondary = p.secondary,
        core = p.core,
    }
end

local state = {
    enabled = false,
    -- Bảng màu chung (Global / Mặc định cho hiệu ứng khác)
    global = clonePalette(PRESETS[1]),

    -- Cấu hình riêng cho 4 hệ vũ khí / trái ác quỷ
    categories = {
        Melee = {
            enabled = true,
            useCustom = false, -- false = dùng theo màu chung, true = dùng màu riêng
            palette = clonePalette(PRESETS[1]),
        },
        Sword = {
            enabled = true,
            useCustom = false,
            palette = clonePalette(PRESETS[2]),
        },
        Fruit = {
            enabled = true,
            useCustom = false,
            palette = clonePalette(PRESETS[3]),
        },
        Gun = {
            enabled = true,
            useCustom = false,
            palette = clonePalette(PRESETS[4]),
        },
    },
}

local UI = nil

--=============================================================================
-- 3. NHẬN DIỆN LOẠI VŨ KHÍ (Melee / Sword / Fruit / Gun)
--=============================================================================

local MELEE_KEYWORDS = {
    "combat", "dark step", "electric", "water kung fu", "dragon breath",
    "superhuman", "death step", "sharkman karate", "electric claw",
    "dragon talon", "godhuman", "sanguine art", "melee", "fist", "kick", "punch",
}

local GUN_KEYWORDS = {
    "slingshot", "musket", "flintlock", "refined", "cannon", "kabucha",
    "bizarre", "acidum", "serpent bow", "soul guitar", "skull guitar",
    "dragonstorm", "gun", "rifle", "pistol", "bow", "bazooka",
}

local SWORD_KEYWORDS = {
    "katana", "cutlass", "dual", "iron mace", "shark saw", "triple",
    "pipe", "wardens", "jitte", "bisento", "pole", "soul cane",
    "saber", "rengoku", "buddy", "canvander", "yama", "tushita",
    "dark blade", "yoru", "true triple", "ttk", "cdk", "cursed dual",
    "hallow scythe", "spikey trident", "fox lamp", "shark anchor",
    "dragonheart", "sword", "blade", "scythe", "trident", "axe", "mace",
}

local function detectCategoryFromTool(tool)
    if not tool then
        return nil
    end

    -- Blox Fruits gán thuộc tính ToolTip trên mỗi Tool ("Melee", "Sword", "Blox Fruit", "Gun")
    local tip = ""
    pcall(function()
        tip = string.lower(tostring(tool.ToolTip or ""))
    end)

    if tip:find("melee", 1, true) then
        return "Melee"
    elseif tip:find("sword", 1, true) then
        return "Sword"
    elseif tip:find("fruit", 1, true) then
        return "Fruit"
    elseif tip:find("gun", 1, true) then
        return "Gun"
    end

    local name = string.lower(tool.Name)
    for _, kw in ipairs(MELEE_KEYWORDS) do
        if name:find(kw, 1, true) then return "Melee" end
    end
    for _, kw in ipairs(GUN_KEYWORDS) do
        if name:find(kw, 1, true) then return "Gun" end
    end
    for _, kw in ipairs(SWORD_KEYWORDS) do
        if name:find(kw, 1, true) then return "Sword" end
    end
    if name:find("fruit", 1, true) then
        return "Fruit"
    end

    return nil
end

local lastEquippedCategory = nil

local function getEquippedCategory()
    local char = LocalPlayer.Character
    if char then
        local tool = char:FindFirstChildOfClass("Tool")
        if tool then
            local cat = detectCategoryFromTool(tool)
            if cat then
                lastEquippedCategory = cat
                return cat
            end
        end
    end
    return lastEquippedCategory
end

local function resolveCategoryForInstance(instance)
    -- 1. Kiểm tra nếu hiệu ứng nằm trực tiếp bên trong một Tool
    local node = instance
    for _ = 1, 14 do
        if not node or node == Workspace then
            break
        end
        if node:IsA("Tool") then
            local cat = detectCategoryFromTool(node)
            if cat then
                return cat
            end
        end
        node = node.Parent
    end

    -- 2. Kiểm tra từ khóa tên của hiệu ứng / model
    local lower = string.lower(instance.Name)
    if instance.Parent then
        lower = lower .. " " .. string.lower(instance.Parent.Name)
    end

    for _, kw in ipairs(MELEE_KEYWORDS) do
        if lower:find(kw, 1, true) then return "Melee" end
    end
    for _, kw in ipairs(GUN_KEYWORDS) do
        if lower:find(kw, 1, true) then return "Gun" end
    end
    for _, kw in ipairs(SWORD_KEYWORDS) do
        if lower:find(kw, 1, true) then return "Sword" end
    end

    -- 3. Lấy theo vũ khí/trái người chơi đang cầm trên tay
    return getEquippedCategory()
end

local function getActivePaletteForCategory(category)
    if category and state.categories[category] then
        local catCfg = state.categories[category]
        if not catCfg.enabled then
            return nil -- Nhóm này đang tắt -> trả về nil để dùng màu gốc
        end
        if catCfg.useCustom then
            return catCfg.palette
        end
    end
    return state.global
end

--=============================================================================
-- 4. COLOR PIPELINE — Giữ nguyên thuật toán 3-layer ColorSequence
--=============================================================================

local function buildColorSequence(primary, secondary, core)
    return ColorSequence.new({
        ColorSequenceKeypoint.new(0.00, core),
        ColorSequenceKeypoint.new(0.10, core:Lerp(primary, 0.55)),
        ColorSequenceKeypoint.new(0.28, primary),
        ColorSequenceKeypoint.new(0.50, primary),
        ColorSequenceKeypoint.new(0.72, primary),
        ColorSequenceKeypoint.new(0.84, primary:Lerp(secondary, 0.75)),
        ColorSequenceKeypoint.new(0.93, secondary),
        ColorSequenceKeypoint.new(1.00, secondary:Lerp(core, 0.70)),
    })
end

--=============================================================================
-- 5. TRACKING ENGINE — Giữ nguyên 100% logic gốc + áp dụng bảng màu theo nhóm
--=============================================================================

local tracked = setmetatable({}, { __mode = "k" })

local activeConnections = {}
local watchedRoots = setmetatable({}, { __mode = "k" })
local watchedGenericFolders = setmetatable({}, { __mode = "k" })
local watchedEffectHubs = setmetatable({}, { __mode = "k" })

local scheduleApply

local function countTracked()
    local count = 0
    for _ in pairs(tracked) do
        count = count + 1
    end
    return count
end

------------ Scope helpers -----------------------------------------------------

local function lowerName(instance)
    return string.lower(instance.Name)
end

local function isEffectName(name)
    local lower = string.lower(name)
    for _, keyword in ipairs(CONFIG.EFFECT_KEYWORDS) do
        if string.find(lower, keyword, 1, true) then
            return true
        end
    end
    return false
end

local function isWordByte(byte)
    return (byte >= 48 and byte <= 57)
        or (byte >= 65 and byte <= 90)
        or (byte >= 97 and byte <= 122)
        or byte == 95
end

local function isWordCharAt(text, index)
    if index < 1 or index > #text then
        return false
    end
    return isWordByte(string.byte(text, index))
end

local function containsToken(rootName, token)
    if token == "" then
        return false
    end
    if rootName == token then
        return true
    end
    if #token >= 4 then
        return string.find(rootName, token, 1, true) ~= nil
    end

    local searchFrom = 1
    while searchFrom <= #rootName do
        local first, lastIndex = string.find(rootName, token, searchFrom, true)
        if not first then
            return false
        end
        if not isWordCharAt(rootName, first - 1) and not isWordCharAt(rootName, lastIndex + 1) then
            return true
        end
        searchFrom = first + 1
    end
    return false
end

local function isPlayerNamed(instance)
    local name = lowerName(instance)
    local username = string.lower(LocalPlayer.Name)

    if containsToken(name, username) then
        return true
    end

    local display = string.lower(LocalPlayer.DisplayName)
    if display ~= username and containsToken(name, display) then
        return true
    end

    local userId = tostring(LocalPlayer.UserId)
    if userId ~= "0" and containsToken(name, userId) then
        return true
    end

    return false
end

local function isExtraRoot(instance)
    for _, rootName in ipairs(CONFIG.EXTRA_WORKSPACE_ROOTS) do
        if instance.Name == rootName then
            return true
        end
    end
    return false
end

local function isGenericEffectRoot(instance)
    return GENERIC_EFFECT_ROOTS[string.lower(instance.Name)] == true
end

local BODY_PART_NAMES = {
    head = true, torso = true, humanoidrootpart = true,
    ["left arm"] = true, ["right arm"] = true, ["left leg"] = true, ["right leg"] = true,
    uppertorso = true, lowertorso = true,
    leftupperarm = true, leftlowerarm = true, lefthand = true,
    rightupperarm = true, rightlowerarm = true, righthand = true,
    leftupperleg = true, leftlowerleg = true, leftfoot = true,
    rightupperleg = true, rightlowerleg = true, rightfoot = true,
}

local BODY_NAME_TOKENS = {}
for bodyName in pairs(BODY_PART_NAMES) do
    BODY_NAME_TOKENS[normalizeName(bodyName)] = true
end

local function nameHasBodyToken(name)
    local normalized = normalizeName(name)
    for token in pairs(BODY_NAME_TOKENS) do
        if string.find(normalized, token, 1, true) then
            return true
        end
    end
    return false
end

local WEAPON_NAME_PARTS = {
    "weapon", "equipped", "unequipped", "sword", "katana", "blade", "gun",
}

local function isWeaponContainer(instance)
    local name = string.lower(instance.Name)
    for _, part in ipairs(WEAPON_NAME_PARTS) do
        if string.find(name, part, 1, true) then
            return true
        end
    end
    return false
end

local function isInsideWeapon(part)
    local node = part.Parent
    for _ = 1, 16 do
        if not node or node == Workspace then
            return false
        end
        if node:IsA("Tool") or isWeaponContainer(node) then
            return true
        end
        if node:IsA("Accessory") then
            return false
        end
        if node == LocalPlayer.Character then
            return false
        end
        node = node.Parent
    end
    return false
end

local function isBodyOrAccessory(part)
    local character = LocalPlayer.Character
    if not character or not part:IsDescendantOf(character) then
        return false
    end

    if isInsideWeapon(part) then
        return false
    end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if humanoid and part:IsDescendantOf(humanoid) then
        return true
    end

    if nameHasBodyToken(part.Name) then
        return true
    end

    local node = part.Parent
    for _ = 1, 16 do
        if not node or node == character then
            break
        end
        if node:IsA("Accessory") then
            return true
        end
        if node:IsA("Tool") then
            return false
        end
        if node:IsA("BasePart") and BODY_PART_NAMES[string.lower(node.Name)] then
            return true
        end
        node = node.Parent
    end

    if part.Parent == character then
        if not BODY_PART_NAMES[string.lower(part.Name)] and isEffectName(part.Name) then
            return false
        end
        return true
    end

    return false
end

local function hasEffectAncestor(instance)
    local node = instance
    for _ = 1, 10 do
        node = node.Parent
        if not node then
            return false
        end
        if node:IsA("Tool") then
            return false
        end
        if isEffectName(node.Name) then
            return true
        end
    end
    return false
end

local function isPartEligible(part, scope)
    if isBodyOrAccessory(part) then
        return false
    end

    if scope == "workspace" then
        return true
    end

    if CONFIG.SCAN_WEAPON_PARTS and isInsideWeapon(part) then
        return true
    end

    if scope == "player" then
        local character = LocalPlayer.Character
        local node = part.Parent
        for _ = 1, 10 do
            if not node or node == character then
                break
            end
            if node:IsA("Model") then
                return true
            end
            node = node.Parent
        end
    end

    if CONFIG.GLOW_MATERIALS[part.Material] then
        return true
    end
    if isEffectName(part.Name) then
        return true
    end
    if hasEffectAncestor(part) then
        return true
    end

    return false
end

------------ Class routing -----------------------------------------------------

local function classify(instance)
    if instance:IsA("ParticleEmitter") then
        return "emitter"
    end
    if instance:IsA("Trail") then
        return "trail"
    end
    if instance:IsA("Beam") then
        return "beam"
    end
    if instance:IsA("Fire") then
        return CONFIG.SCAN_FIRE and "fire" or nil
    end
    if instance:IsA("Smoke") then
        return CONFIG.SCAN_SMOKE and "smoke" or nil
    end
    if instance:IsA("Sparkles") then
        return CONFIG.SCAN_SPARKLES and "sparkles" or nil
    end
    if instance:IsA("PointLight") or instance:IsA("SurfaceLight") or instance:IsA("SpotLight") then
        return CONFIG.SCAN_LIGHTS and "light" or nil
    end
    if instance:IsA("Highlight") then
        return CONFIG.SCAN_HIGHLIGHTS and "highlight" or nil
    end
    if instance:IsA("BasePart") then
        return CONFIG.SCAN_PARTS and "part" or nil
    end
    return nil
end

------------ Apply / restore ---------------------------------------------------

local function restoreInstance(instance, data)
    if data.kind == "highlight" then
        instance.FillColor = data.originalFill
        instance.OutlineColor = data.originalOutline
        return
    end

    if data.kind == "fire" then
        instance.Color = data.originalColor
        instance.SecondaryColor = data.originalSecondary
        return
    end

    if data.kind == "sparkles" then
        instance.SparkleColor = data.originalSparkle
        return
    end

    instance.Color = data.originalColor
end

local function applyToInstance(instance, data)
    local palette = getActivePaletteForCategory(data.category)
    if not palette then
        -- Nếu nhóm vũ khí này đang bị tắt, trả về màu gốc
        restoreInstance(instance, data)
        return
    end

    local kind = data.kind

    if kind == "highlight" then
        instance.FillColor = palette.primary
        instance.OutlineColor = palette.core
        return
    end

    if kind == "fire" then
        instance.Color = palette.primary
        instance.SecondaryColor = palette.secondary
        return
    end

    if kind == "sparkles" then
        instance.SparkleColor = palette.primary
        return
    end

    if kind == "smoke" or kind == "part" or kind == "light" then
        instance.Color = palette.primary
        return
    end

    if data.originalType == "Color3" then
        instance.Color = palette.primary
    else
        instance.Color = buildColorSequence(palette.primary, palette.secondary, palette.core)
    end
end

local function disconnectLocks(data)
    if data.lockSignal then
        pcall(function() data.lockSignal:Disconnect() end)
        data.lockSignal = nil
    end
    if data.lockSignal2 then
        pcall(function() data.lockSignal2:Disconnect() end)
        data.lockSignal2 = nil
    end
end

local function applyOne(instance, data)
    data.applying = true
    local ok = pcall(applyToInstance, instance, data)
    data.applying = false
    return ok
end

local function lockColor(instance, data)
    if not CONFIG.LOCK_COLORS or data.lockSignal then
        return
    end

    local function relock()
        if not state.enabled or data.applying then
            return
        end
        if applyOne(instance, data) and instance.Parent == nil then
            disconnectLocks(data)
            tracked[instance] = nil
        end
    end

    pcall(function()
        if data.kind == "fire" then
            data.lockSignal = instance:GetPropertyChangedSignal("Color"):Connect(relock)
            data.lockSignal2 = instance:GetPropertyChangedSignal("SecondaryColor"):Connect(relock)
        elseif data.kind == "sparkles" then
            data.lockSignal = instance:GetPropertyChangedSignal("SparkleColor"):Connect(relock)
        elseif data.kind == "highlight" then
            data.lockSignal = instance:GetPropertyChangedSignal("FillColor"):Connect(relock)
            data.lockSignal2 = instance:GetPropertyChangedSignal("OutlineColor"):Connect(relock)
        else
            data.lockSignal = instance:GetPropertyChangedSignal("Color"):Connect(relock)
        end
    end)
end

local function applyAll()
    if not state.enabled then
        return
    end

    local alive = 0

    for instance, data in pairs(tracked) do
        if instance.Parent == nil then
            disconnectLocks(data)
            tracked[instance] = nil
        else
            local ok = applyOne(instance, data)
            if ok then
                alive = alive + 1
            else
                disconnectLocks(data)
                tracked[instance] = nil
            end
        end
    end

    if UI and UI.refreshCount then
        UI.refreshCount(alive)
    end
end

local function restoreAll()
    for instance, data in pairs(tracked) do
        disconnectLocks(data)
        pcall(restoreInstance, instance, data)
    end
    table.clear(tracked)

    if UI and UI.refreshCount then
        UI.refreshCount(0)
    end
end

local applyQueued = false
scheduleApply = function()
    if not state.enabled or applyQueued then
        return
    end

    applyQueued = true
    task.defer(function()
        applyQueued = false
        if state.enabled then
            applyAll()
        end
    end)
end

------------ Discovery ---------------------------------------------------------

local function processInstance(instance, scope)
    if not state.enabled or not instance or tracked[instance] then
        return
    end

    local kind = classify(instance)
    if not kind then
        return
    end

    if kind == "part" then
        if CONFIG.SKIP_INVISIBLE_PARTS and instance.Transparency >= 0.98 then
            return
        end
        if not isPartEligible(instance, scope) then
            return
        end
    end

    local data = {
        kind = kind,
        category = resolveCategoryForInstance(instance),
    }

    local ok = pcall(function()
        if kind == "highlight" then
            data.originalFill = instance.FillColor
            data.originalOutline = instance.OutlineColor
        elseif kind == "fire" then
            data.originalColor = instance.Color
            data.originalSecondary = instance.SecondaryColor
        elseif kind == "sparkles" then
            data.originalSparkle = instance.SparkleColor
        else
            data.originalColor = instance.Color
            data.originalType = typeof(instance.Color)
        end
    end)

    if not ok then
        return
    end

    tracked[instance] = data
    lockColor(instance, data)
    scheduleApply()
end

local function processSubtree(root, scope)
    if not root then
        return
    end

    processInstance(root, scope)
    for _, descendant in ipairs(root:GetDescendants()) do
        if not state.enabled then
            return
        end
        processInstance(descendant, scope)
    end
end

local function connectActive(signal, callback)
    local connection = signal:Connect(callback)
    if state.enabled then
        table.insert(activeConnections, connection)
    else
        connection:Disconnect()
    end
    return connection
end

local function watchRoot(root, scope)
    if not state.enabled or not root or watchedRoots[root] then
        return
    end

    watchedRoots[root] = true
    debugLog("watching root:", root:GetFullName(), "scope:", scope)

    connectActive(root.DescendantAdded, function(descendant)
        if state.enabled then
            processInstance(descendant, scope)
        end
    end)

    connectActive(root.ChildAdded, function(child)
        if state.enabled then
            if child:IsA("Tool") then
                local cat = detectCategoryFromTool(child)
                if cat then
                    lastEquippedCategory = cat
                end
            end
            processSubtree(child, scope)
            if child:IsA("Tool") or isWeaponContainer(child) then
                scheduleApply()
            end
        end
    end)

    processSubtree(root, scope)
end

local function attachGenericFolder(folder)
    if not state.enabled or watchedGenericFolders[folder] then
        return
    end

    watchedGenericFolders[folder] = true

    for _, child in ipairs(folder:GetChildren()) do
        if not child:FindFirstChildOfClass("Humanoid")
            and (isPlayerNamed(child) or isExtraRoot(child)) then
            watchRoot(child, "workspace")
        end
    end

    connectActive(folder.ChildAdded, function(child)
        if not state.enabled then
            return
        end
        if child:FindFirstChildOfClass("Humanoid") then
            return
        end
        if isPlayerNamed(child) or isExtraRoot(child) then
            watchRoot(child, "workspace")
        end
    end)
end

local function looksLikeEffectRoot(root)
    if isEffectName(root.Name) or isWeaponContainer(root) then
        return true
    end

    for _, descendant in ipairs(root:GetDescendants()) do
        if descendant:IsA("BasePart") and CONFIG.GLOW_MATERIALS[descendant.Material] then
            return true
        end
        local kind = classify(descendant)
        if kind and kind ~= "part" then
            return true
        end
    end

    return false
end

local function isEffectHub(instance)
    return EFFECT_HUBS[normalizeName(instance.Name)] == true
end

local function hubExcluded(instance, hub)
    local node = instance
    for _ = 1, 12 do
        if not node or node == hub then
            return false
        end
        local key = normalizeName(node.Name)
        if HUB_EXCLUDE[key] then
            return true
        end
        for _, token in ipairs(HUB_EXCLUDE_SUBSTRINGS) do
            if string.find(key, token, 1, true) then
                return true
            end
        end
        node = node.Parent
    end
    return false
end

local function attachEffectHub(hub)
    if not state.enabled or watchedEffectHubs[hub] then
        return
    end

    watchedEffectHubs[hub] = true

    connectActive(hub.ChildAdded, function(child)
        if not state.enabled or hubExcluded(child, hub) then
            return
        end
        if child:FindFirstChildOfClass("Humanoid") then
            return
        end

        local directPart = child:IsA("BasePart")
            and not (CONFIG.SKIP_INVISIBLE_PARTS and child.Transparency >= 0.98)
        if directPart or looksLikeEffectRoot(child) then
            processSubtree(child, "workspace")
            scheduleApply()
        end
    end)

    connectActive(hub.DescendantAdded, function(descendant)
        if not state.enabled or not classify(descendant) then
            return
        end
        if hubExcluded(descendant, hub) then
            return
        end
        processInstance(descendant, "workspace")
    end)
end

local function checkWorkspaceChild(child, allowGlobal)
    if child == LocalPlayer.Character or child:FindFirstChildOfClass("Humanoid") then
        return
    end

    if isEffectHub(child) then
        attachEffectHub(child)
    elseif isPlayerNamed(child) or isExtraRoot(child) then
        watchRoot(child, "workspace")
    elseif isGenericEffectRoot(child) then
        attachGenericFolder(child)
    elseif allowGlobal and CONFIG.WATCH_WORKSPACE_VFX and looksLikeEffectRoot(child) then
        watchRoot(child, "workspace")
    end
end

------------ Start / stop ------------------------------------------------------

local function stopWatching()
    for _, connection in ipairs(activeConnections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(activeConnections)
    table.clear(watchedRoots)
    table.clear(watchedGenericFolders)
    table.clear(watchedEffectHubs)
end

local function startWatching()
    if not state.enabled then
        return
    end

    stopWatching()

    if CONFIG.SCAN_CHARACTER then
        local character = LocalPlayer.Character
        if character then
            watchRoot(character, "player")
        end
    end

    if CONFIG.SCAN_BACKPACK then
        local backpack = LocalPlayer:FindFirstChild("Backpack")
        if backpack then
            watchRoot(backpack, "player")
        end
    end

    if CONFIG.WATCH_WORKSPACE then
        for _, child in ipairs(Workspace:GetChildren()) do
            checkWorkspaceChild(child, false)
        end

        connectActive(Workspace.ChildAdded, function(child)
            if state.enabled then
                checkWorkspaceChild(child, true)
            end
        end)
    end

    connectActive(LocalPlayer.CharacterAdded, function(newCharacter)
        if state.enabled and CONFIG.SCAN_CHARACTER then
            watchRoot(newCharacter, "player")
        end
    end)

    connectActive(LocalPlayer.ChildAdded, function(child)
        if state.enabled and CONFIG.SCAN_BACKPACK and child.Name == "Backpack" then
            watchRoot(child, "player")
        end
    end)

    scheduleApply()
end

local function setFeatureEnabled(enabled)
    enabled = not not enabled
    if state.enabled == enabled then
        return
    end

    state.enabled = enabled

    if enabled then
        startWatching()
        scheduleApply()
    else
        stopWatching()
        restoreAll()
    end

    if UI and UI.refreshCount then
        UI.refreshCount(enabled and countTracked() or 0)
    end
end


return {
    state = state,
    CONFIG = CONFIG,
    PRESET_NAMES = PRESET_NAMES,
    PRESET_MAP = PRESET_MAP,
    scheduleApply = scheduleApply,
    setFeatureEnabled = setFeatureEnabled,
    restoreAll = restoreAll,
    startWatching = startWatching,
    countTracked = countTracked,
}
end)()

-- ===== VFX Skin (VFX Painter) =====
-- ============================================================================
-- [ĐỢT 6] VFX Painter UI — dựng lại theo bản "Hắc Bào • VFX Painter" bạn gửi:
--   • khung xem trước "Pha Lê" động: Glow → Orbit → Crystal (xoay 45°) →
--     Center → 12 Spark bay quanh → dải Spectrum dưới đáy, nhãn Nhóm (trái)
--     và nhãn VFX/Gốc (phải)
--   • hàng swatch bấm được: mỗi chip là dải chuyển sắc 3 màu của preset,
--     chip đang chọn có viền sáng
--   • nhóm hiệu ứng chọn bằng dropdown (Chung/Melee/Sword/Fruit/Gun) thay cho
--     4 thẻ rời trước đây → một chỗ chỉnh, áp cho đúng nhóm đang chọn
--   • bảng màu nhập bằng mã hex (#RGB / #RRGGBB) thay cho 9 thanh trượt R-G-B
--   • preset "Thái Cực" đen trắng được thêm ở khối PRESETS của engine
-- ============================================================================
if VFXPainter then
    local V = VFXPainter
    local st = V.state
    local function reapply()
        if st.enabled then V.scheduleApply() end
    end

    local GROUPS = { "Chung", "Melee", "Sword", "Fruit", "Gun" }
    -- preset mặc định của từng nhóm, dùng cho nút "Đặt lại bảng màu nhóm"
    local GROUP_DEFAULT = {
        Chung = "Kitsune Đỏ",
        Melee = "Kitsune Đỏ",
        Sword = "Galaxy",
        Fruit = "Lôi Tím",
        Gun   = "Super Pain",
    }
    local syncing = false          -- chống dropdown/toggle gọi ngược lại chính nó
    local currentGroup = "Chung"

    local refreshPreview, refreshAll

    ---------------------------------------------------------- helper bảng màu
    local function catOf(group)
        if group == "Chung" then return nil end
        return st.categories[group]
    end
    local function paletteOf(group)
        local cat = catOf(group)
        if cat and cat.palette then return cat.palette end
        return st.global
    end
    -- màu thật đang áp lên nhóm: màu riêng nếu bật, còn không thì theo "Chung"
    local function effective(group)
        local cat = catOf(group)
        if cat and cat.useCustom and cat.palette then return cat.palette, group end
        return st.global, "Chung"
    end
    local function presetNameOf(pal)
        if not pal then return "Tùy chỉnh" end
        for name, p in pairs(V.PRESET_MAP) do
            if pal.primary == p.primary and pal.secondary == p.secondary
                and pal.core == p.core then
                return name
            end
        end
        return "Tùy chỉnh"
    end
    local function applyPreset(pal, name)
        local p = V.PRESET_MAP[name]
        if not p or not pal then return false end
        pal.primary, pal.secondary, pal.core = p.primary, p.secondary, p.core
        reapply()
        return true
    end
    -- chọn preset thì bật luôn "màu riêng" + bật nhóm đó (giống bản gốc)
    local function pickPreset(name)
        local cat = catOf(currentGroup)
        if cat then
            cat.useCustom = true
            cat.enabled = true
        end
        return applyPreset(paletteOf(currentGroup), name)
    end
    local function statusText()
        local cat = catOf(currentGroup)
        local state
        if not st.enabled then
            state = "Tắt"
        elseif cat and not cat.enabled then
            state = "Nhóm tắt"
        elseif currentGroup == "Chung" then
            state = "Chung"
        elseif cat and cat.useCustom then
            state = "Màu riêng"
        else
            state = "Theo màu chung"
        end
        local eff, src = effective(currentGroup)
        local tracked = ""
        if st.enabled then
            local okCount, cnt = pcall(function() return V.countTracked() end)
            tracked = " • " .. tostring(okCount and cnt or 0) .. " VFX"
        end
        return string.format("%s • %s • %s%s", state, presetNameOf(eff), src, tracked)
    end

    ---------------------------------------------------------- hex <-> Color3
    local function parseHex(text)
        local h = (tostring(text or ""):gsub("^%s*#?", "")):gsub("%s+$", "")
        if #h == 3 then
            h = h:sub(1, 1) .. h:sub(1, 1) .. h:sub(2, 2) .. h:sub(2, 2)
                .. h:sub(3, 3) .. h:sub(3, 3)
        end
        if #h ~= 6 or h:find("[^0-9a-fA-F]") then return nil end
        return Color3.fromRGB(
            tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16))
    end
    local function toHex(c)
        if not c then return "#FFFFFF" end
        return string.format("#%02X%02X%02X",
            math.floor((c.R or 0) * 255 + 0.5),
            math.floor((c.G or 0) * 255 + 0.5),
            math.floor((c.B or 0) * 255 + 0.5))
    end

    --------------------------------------------------- 1) Mod Skin • VFX Painter
    Tabs.VFX:AddSection("Mod Skin • VFX Painter")

    local vfxStatus = Tabs.VFX:AddParagraph("Trạng thái VFX", "Tắt • — • Chung")

    local chips = {}
    for _, name in ipairs(V.PRESET_NAMES) do
        local p = V.PRESET_MAP[name]
        if p then
            chips[#chips + 1] = {
                Name = name, Primary = p.primary, Secondary = p.secondary, Core = p.core,
            }
        end
    end

    local preview = Tabs.VFX:AddVFXPreview({
        Name = "VFX Preview",
        Presets = chips,
        OnPreset = function(name)
            if syncing then return end
            pickPreset(name)
            refreshAll()
        end,
    })

    Tabs.VFX:AddToggle({
        Name = "Áp dụng VFX",
        Description = "Nhuộm màu hiệu ứng trong game theo bảng màu ở trên",
        Default = GetConfig("VFXEnabled", false),
        Callback = function(Value)
            SetConfig("VFXEnabled", Value)
            V.setFeatureEnabled(Value)
            if refreshPreview then refreshPreview() end
        end
    })

    local groupDD = Tabs.VFX:AddDropdown({
        Name = "Nhóm hiệu ứng",
        Description = "Khung xem trước và bảng màu bên dưới áp cho nhóm này",
        Options = GROUPS,
        Default = currentGroup,
        Callback = function(g)
            if syncing then return end
            g = tostring(g)
            if g == currentGroup then return end
            local known = false
            for _, x in ipairs(GROUPS) do
                if x == g then
                    known = true
                    break
                end
            end
            if not known then return end
            currentGroup = g
            refreshAll()
        end
    })

    local catEnableTG = Tabs.VFX:AddToggle({
        Name = "Đổi màu nhóm này",
        Description = "Tắt để nhóm đang chọn giữ màu gốc của game",
        Default = true,
        Callback = function(v)
            if syncing then return end
            local cat = catOf(currentGroup)
            if not cat then return end
            cat.enabled = v and true or false
            reapply()
            refreshAll()
        end
    })

    local catCustomTG = Tabs.VFX:AddToggle({
        Name = "Dùng bảng màu riêng",
        Description = "Tắt để nhóm này dùng màu của nhóm Chung",
        Default = false,
        Callback = function(v)
            if syncing then return end
            local cat = catOf(currentGroup)
            if not cat then return end
            cat.useCustom = v and true or false
            reapply()
            refreshAll()
        end
    })

    local presetDD = Tabs.VFX:AddDropdown({
        Name = "Preset màu nhanh",
        Description = "Bấm chip ở khung xem trước hoặc chọn trong danh sách này",
        Options = V.PRESET_NAMES,
        Callback = function(name)
            if syncing then return end
            pickPreset(tostring(name))
            refreshAll()
        end
    })

    ------------------------------------------------------------- 2) Bảng màu
    Tabs.VFX:AddSection("Bảng màu")
    Tabs.VFX:AddParagraph("Bảng màu của nhóm", "Đang chỉnh: Chung")

    local hexFields = {}
    for _, slot in ipairs({
        { key = "primary",   title = "Màu chủ đạo" },
        { key = "secondary", title = "Màu phụ" },
        { key = "core",      title = "Màu lõi" },
    }) do
        local key, ttl = slot.key, slot.title
        hexFields[key] = Tabs.VFX:AddTextBox({
            Name = ttl,
            Description = "Nhập #RGB hoặc #RRGGBB rồi bấm Enter/Xong",
            Placeholder = "#RRGGBB",
            ClearTextOnFocus = false,
            Callback = function(text)
                if syncing then return end
                local col = parseHex(text)
                if not col then return end
                local cat = catOf(currentGroup)
                if cat then
                    cat.useCustom = true
                    cat.enabled = true
                end
                local pal = paletteOf(currentGroup)
                pal[key] = col
                reapply()
                refreshAll()
            end,
        })
    end

    Tabs.VFX:AddButton({
        Name = "Đặt lại bảng màu nhóm",
        Description = "Trả nhóm đang chọn về preset mặc định của nó",
        Callback = function()
            pickPreset(GROUP_DEFAULT[currentGroup] or "Kitsune Đỏ")
            refreshAll()
        end
    })

    Tabs.VFX:AddButton({
        Name = "Khôi phục màu gốc",
        Description = "Tắt bộ lọc và trả màu gốc cho mọi hiệu ứng, giữ lại bảng màu",
        Callback = function()
            SetConfig("VFXEnabled", false)
            V.setFeatureEnabled(false)
            st.enabled = false
            pcall(function() V.restoreAll() end)
            refreshAll()
            pcall(function()
                Window:Notify({
                    Title = "VFX Painter",
                    Content = "Đã trả màu gốc cho mẫu.",
                    Duration = 4,
                })
            end)
        end
    })

    ------------------------------------------- 3) Bộ lọc & chuyển động
    Tabs.VFX:AddSection("Bộ lọc & chuyển động")

    Tabs.VFX:AddToggle({
        Name = "Chuyển động trong mẫu",
        Description = "Quay tinh thể và 12 tia lửa ở khung xem trước",
        Default = true,
        Callback = function(v)
            if preview then preview:SetSwitches({ motion = v and true or false }) end
        end
    })
    Tabs.VFX:AddToggle({
        Name = "Ánh sáng",
        Description = "Quét và nhuộm PointLight/SpotLight trong hiệu ứng",
        Default = V.CONFIG.SCAN_LIGHTS,
        Callback = function(v)
            V.CONFIG.SCAN_LIGHTS = v and true or false
            if preview then preview:SetSwitches({ light = v and true or false }) end
            if st.enabled then
                V.restoreAll()
                V.startWatching()
            end
        end
    })
    Tabs.VFX:AddToggle({
        Name = "Viền sáng",
        Description = "Quét và nhuộm Highlight/Outline của hiệu ứng",
        Default = V.CONFIG.SCAN_HIGHLIGHTS,
        Callback = function(v)
            V.CONFIG.SCAN_HIGHLIGHTS = v and true or false
            if preview then preview:SetSwitches({ outline = v and true or false }) end
            if st.enabled then
                V.restoreAll()
                V.startWatching()
            end
        end
    })
    Tabs.VFX:AddToggle({
        Name = "Bề mặt mẫu",
        Description = "Đổ dải chuyển sắc lên thân tinh thể trong khung xem trước",
        Default = true,
        Callback = function(v)
            if preview then preview:SetSwitches({ surface = v and true or false }) end
        end
    })
    Tabs.VFX:AddToggle({
        Name = "Nhuộm thân vũ khí",
        Description = "Quét cả Part/Handle của vũ khí đang cầm",
        Default = V.CONFIG.SCAN_WEAPON_PARTS,
        Callback = function(v)
            V.CONFIG.SCAN_WEAPON_PARTS = v and true or false
            if st.enabled then
                V.restoreAll()
                V.startWatching()
            end
        end
    })
    Tabs.VFX:AddToggle({
        Name = "Khóa màu (chống game reset)",
        Description = "Giữ màu đã nhuộm kể cả khi game ghi đè lại",
        Default = V.CONFIG.LOCK_COLORS,
        Callback = function(v) V.CONFIG.LOCK_COLORS = v and true or false end
    })
    Tabs.VFX:AddParagraph("Phạm vi", "Chỉ đổi màu hiệu ứng trong khung này.")

    ---------------------------------------------------------- đồng bộ giao diện
    function refreshPreview()
        -- xuất trạng thái ra ngoài để trang Tổng quan + panel "Chức năng đang bật" đọc
        pcall(function()
            getgenv().VFXEnabled = (st.enabled == true)
            getgenv().LDZVFXStatus = statusText()
        end)
        local cat = catOf(currentGroup)
        local live = st.enabled and (not cat or cat.enabled)
        local eff = live and effective(currentGroup) or nil
        if eff then
            preview:SetPalette(eff.primary, eff.secondary, eff.core, true)
        else
            preview:SetPalette(nil, nil, nil, false)
        end
        preview:SetGroup(currentGroup)
        preview:SetSelectedPreset(presetNameOf(eff))
        if vfxStatus then vfxStatus:SetDescription(statusText()) end
    end

    function refreshAll()
        refreshPreview()
        syncing = true
        local cat = catOf(currentGroup)
        pcall(function() groupDD:Set(currentGroup) end)
        pcall(function() presetDD:Set(presetNameOf(effective(currentGroup))) end)
        pcall(function() catEnableTG:Set(cat and cat.enabled or true) end)
        pcall(function() catCustomTG:Set(cat and cat.useCustom or false) end)
        -- 2 toggle của nhóm "Chung" không có ý nghĩa → khoá mờ phần mô tả
        pcall(function()
            catEnableTG:SetDescription(cat and "Tắt để nhóm đang chọn giữ màu gốc của game"
                or "Nhóm Chung luôn bật (đây là bảng màu gốc của hub)")
            catCustomTG:SetDescription(cat and "Tắt để nhóm này dùng màu của nhóm Chung"
                or "Nhóm Chung chính là bảng màu dùng chung")
        end)
        local pal = paletteOf(currentGroup)
        for key, field in pairs(hexFields) do
            pcall(function() field:Set(toHex(pal[key])) end)
        end
        syncing = false
    end

    refreshAll()

    -- số đối tượng VFX đang theo dõi thay đổi liên tục → cập nhật 2 giây/lần
    task.spawn(function()
        while task.wait(2) do
            pcall(function()
                if refreshPreview then refreshPreview() end
            end)
        end
    end)
end
