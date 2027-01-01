local _F = {}

_F[215] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local C
        if __up[1][1] then
            __up[2][1]()
            __up[3][1]:Destroy()
            C = __up[4][1](__up[5][1])
            __up[6][1].new(("<Color=Green>Blox Fruit " .. (C .. " activated.<Color=/>"))):Display()
            task.wait(.5)
            __up[7][1](__up[1][1], __up[5][1])
        else
            __up[2][1]()
            task.wait(.5)
            __up[3][1]:Destroy()
            C = __up[4][1](__up[5][1])
            __up[6][1].new(("<Color=Green>Blox Fruit " .. (C .. " activated. <Color=/>"))):Display()
        end
    end
end

_F[214] = function(__up)
    return function(arg_1)
        __up[1][1] = false
    end
end

_F[213] = function(__up)
    return function()
        __up[1][1] = false
    end
end

_F[212] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, I, N, Z, __st_tmp, k, y
        __up[1][1](__up[2][1], false)
        if __up[3][1] then
            __up[3][1]:UnequipTools()
        end
        task.wait()
        if __up[4][1] then
            C = __up[4][1]:FindFirstChild("HumanoidRootPart")
            if C then
                __up[2][1].Parent = workspace
                Z = C.Position + Vector3.new(0, 3, 0)
                if __up[2][1]:IsA("Model") then
                    if __up[2][1].PrimaryPart then
                        __st_tmp = __up[2][1]
                        I = __st_tmp.SetPrimaryPartCFrame
                        y = { CFrame.new(Z) }
                        I(__st_tmp, table.unpack(y))
                    end
                elseif __up[2][1]:IsA("Tool") then
                    k = __up[2][1]:FindFirstChild("Handle")
                    if k then
                        N = CFrame.new(Z)
                        k.CFrame = N
                    end
                end
                __up[5][1](__up[2][1])
            end
        end
        return { Text = { "[Blox Fruit dropped.]" } }
    end
end

_F[211] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, I, Z, __st_tmp, k
        if __up[1][1][__up[2][1]] then
            __up[1][1][__up[2][1]]:Disconnect()
            __up[1][1][__up[2][1]] = nil
        end
        C = { nil }
        C[1] = __up[2][1].Name
        Z = { nil }
        I = __up[3][1]()
        Z[1] = I
        __st_tmp = task.spawn
        k = _F[215]({ Z, __up[4], __up[2], __up[5], C, __up[6], __up[7] })
        __st_tmp(k)
        return { Text = { "[Eating Blox Fruit...]" } }
    end
end

_F[210] = function(__up)
    return function()
        local C
        __up[1][1](__up[2][1], false)
        if __up[3][1] then
            __up[3][1]:UnequipTools()
        end
        task.wait()
        C = __up[4][1]:FindFirstChild("Backpack")
        if C then
            __up[2][1].Parent = C
            __up[1][1](__up[2][1], true)
        end
        return { Text = { "[Blox Fruit stored.]" } }
    end
end

_F[209] = function(__up)
    return function(arg_1)
        __up[1][1].Image = __up[2][1]
    end
end

_F[208] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, D, I, W, X, Y, Z, __st_tmp, a, l, y
        C = arg_1
        C.Parent = workspace
        Z = C:FindFirstChild("Spawnpos", true)
        if Z then
            y = C:GetModelCFrame().Position - Z.Position
            W = Vector3.new(__up[1][1].Position.X, (__up[1][1].Position.Y + 99999), __up[1][1].Position.Z)
            I = CFrame.new
            Y = W + y
            __st_tmp = C.PivotTo
            l = { I(Y) }
            __st_tmp(C, table.unpack(l))
            Y = 3
            a = 1
            X = a < 0
            l = 1 - a
            while true do
                l = l + a
                if not ((X and (l >= Y)) or ((not X) and (l <= Y))) then
                    break
                end
                __st_tmp = __up[1][1]
                D = CFrame.new(Z.Position)
                __st_tmp.CFrame = D
                task.wait(.05)
            end
            __up[2][1](Z.Position)
            __up[3][1](C, "<Pocket Dimension>", "<Sea>", nil, nil)
        end
    end
end

_F[207] = function(__up)
    return function(arg_1, arg_2)
        local C, D, I, W, X, Y, Z, __st_tmp, a, g, l, y
        C = arg_1
        C.Parent = workspace
        Z = C:FindFirstChild("Spawn", true)
        if Z then
            I = Vector3
            y = C:GetModelCFrame().Position - Z.Position
            W = I.new(__up[1][1].Position.X, (__up[1][1].Position.Y + 99999), __up[1][1].Position.Z)
            I = CFrame.new
            Y = W + y
            __st_tmp = C.PivotTo
            l = { I(Y) }
            __st_tmp(C, table.unpack(l))
            Y = 3
            a = 1
            X = a < 0
            l = 1 - a
            while true do
                g = not X
                l = l + a
                if not ((X and (l >= Y)) or (g and (l <= Y))) then
                    break
                end
                __st_tmp = __up[1][1]
                D = CFrame.new(Z.Position)
                __st_tmp.CFrame = D
                task.wait(.05)
            end
            __up[2][1](Z.Position)
            __up[3][1](C, "<Pakistan Dimension>", "<Sea>", nil, nil)
        end
    end
end

_F[206] = function(__up)
    return function(arg_1)
        local C, I, N, V, W, X, Y, Z, __st_tmp, a, l
        C = arg_1
        C.Parent = workspace
        Z = C:FindFirstChild("Spawn", true)
        if Z then
            N = C:GetModelCFrame():ToObjectSpace(Z.CFrame)
            I = CFrame.new(__up[1][1].Position.X, (__up[1][1].Position.Y + 99999), __up[1][1].Position.Z)
            W = N:Inverse()
            C:PivotTo((I * W))
            l = 3
            Y = 1
            a = Y < 0
            W = 1 - Y
            while true do
                X = not a
                W = W + Y
                if not ((a and (W >= l)) or (X and (W <= l))) then
                    break
                end
                __st_tmp = __up[1][1]
                V = CFrame.new(Z.Position)
                __st_tmp.CFrame = V
                task.wait(.05)
            end
            __up[2][1](Z.Position)
            __up[3][1](C, "<Red_Legion Hideout>", "<Sea>", nil, nil)
        end
    end
end

_F[205] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, I, N, V, W, X, Y, Z, __st_tmp, a, l, y
        C = arg_1
        if not C then
            return
        else
            C.Parent = workspace
            Z = C:FindFirstChild("Spawn", true)
            if not Z then
                return
            else
                N = C:GetModelCFrame():ToObjectSpace(Z.CFrame)
                y = CFrame.new(__up[1][1].Position.X, (__up[1][1].Position.Y + 99999), __up[1][1].Position.Z)
                __st_tmp = C.PivotTo
                I = y * N:Inverse()
                __st_tmp(C, I)
                l = 3
                Y = 1
                a = Y < 0
                W = 1 - Y
                while true do
                    X = not a
                    W = W + Y
                    if not ((a and (W >= l)) or (X and (W <= l))) then
                        break
                    end
                    __st_tmp = __up[1][1]
                    V = CFrame.new(Z.Position)
                    __st_tmp.CFrame = V
                    task.wait(.05)
                end
                __up[2][1](Z.Position)
                __up[3][1](C, "<Rip_Family x Red_Legion Arena>", "<Sea>", nil, nil)
                return
            end
        end
    end
end

_F[204] = function(__up)
    return function(arg_1)
        local C, D, I, W, X, Y, Z, __st_tmp, a, l, y
        C = arg_1
        C.Parent = workspace
        Z = C:FindFirstChild("Spawnpos", true)
        if Z then
            I = Vector3
            y = C:GetModelCFrame().Position - Z.Position
            W = I.new(__up[1][1].Position.X, (__up[1][1].Position.Y + 99999), __up[1][1].Position.Z)
            I = CFrame.new
            __st_tmp = C.PivotTo
            l = { I((W + y)) }
            __st_tmp(C, table.unpack(l))
            Y = 3
            a = 1
            X = a < 0
            l = 1 - a
            while true do
                l = l + a
                if not ((X and (l >= Y)) or ((not X) and (l <= Y))) then
                    break
                end
                __st_tmp = __up[1][1]
                D = CFrame.new(Z.Position)
                __st_tmp.CFrame = D
                task.wait(.05)
            end
            __up[2][1](Z.Position)
            __up[3][1](C, "<Rip_Family Hideout>", "<Sea>", nil, nil)
        end
    end
end

_F[203] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, I, W, Z, k
        C = arg_1
        Z = __up[1][1].Character
        if not Z then
            return
        elseif C ~= Z:FindFirstChild("HumanoidRootPart") then
            return
        else
            k = not __up[2][1]
            I = k
            if not k then
                I = __up[3][1]
            end
            if I then
                return
            else
                task.wait(.15)
                k = not __up[4][1]()
                I = k
                if k then
                    I = __up[2][1]
                end
                if I then
                    __up[3][1] = true
                    __up[2][1] = false
                    if __up[5][1] then
                        __up[5][1]()
                    end
                    k = task.delay
                    W = _F[214]({ __up[3] })
                    k(.5, W)
                end
                return
            end
        end
    end
end

_F[202] = function(__up)
    return function(arg_1)
        local C, I, W, Z, k
        C = arg_1
        Z = __up[1][1].Character
        if not Z then
            return
        elseif C ~= Z:FindFirstChild("HumanoidRootPart") then
            return
        else
            k = __up[2][1]
            I = k
            if not k then
                I = __up[3][1]
            end
            if I then
                return
            else
                __up[3][1] = true
                __up[2][1] = true
                if __up[4][1] then
                    __up[4][1]()
                end
                W = _F[213]({ __up[3] })
                task.delay(.5, W)
                return
            end
        end
    end
end

_F[201] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local g
        g = _F[210]({ __up[8], __up[2], __up[9], __up[12] })
        return { Text = { "What do you wish to do with this Blox Fruit?" }, Option1 = { Label = "Eat", JumpTo = _F[211]({ __up[1], __up[2], __up[3], __up[4], __up[5], __up[6], __up[7] }) }, Option2 = { Label = "Drop", JumpTo = _F[212]({ __up[8], __up[2], __up[9], __up[10], __up[11] }) }, Option3 = { Label = "Store", JumpTo = g } }
    end
end

_F[200] = function(__up)
    return function()
        local Z, __st_tmp
        __up[1][1].Image = __up[2][1].id
        __up[1][1].ImageRectOffset = __up[2][1].offset
        __st_tmp = __up[1][1]
        Z = Vector2.new(150, 150)
        __st_tmp.ImageRectSize = Z
    end
end

_F[199] = function(__up)
    return function(arg_1, arg_2)
        __up[1][1] = true
    end
end

_F[198] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, I, N, X, Y, Z, a, k, l, y
        C = arg_1
        if __up[1][1] then
            return
        elseif not C:IsDescendantOf(__up[2][1]) then
            return
        else
            __up[1][1] = true
            Z = __up[3][1].Name:lower()
            l = { pairs(__up[4][1]) }
            y = l[3]
            k = l[1]
            N = l[2]
            while true do
                y, l = k(N, y)
                if not y then
                    break
                end
                I = { nil }
                I[1] = l
                l = I
                if string.find(Z, y) then
                    Y = __up[3][1]:FindFirstChild("ToolIcon")
                    a = { nil }
                    a[1] = Y
                    X = a[1]
                    I = X
                    if X then
                        I = a[1]:IsA("ImageLabel")
                    end
                    if I then
                        X = _F[209]({ a, l })
                        pcall(X)
                        break
                    else
                        break
                    end
                end
            end
            __up[3][1].Parent = __up[5][1]
            __up[6][1](__up[3][1], true)
            task.wait()
            __up[7][1]:EquipTool(__up[3][1])
            task.wait(1)
            __up[1][1] = false
            return
        end
    end
end

_F[197] = function(__up)
    return function(arg_1)
        __up[1][1]({ Origin = __up[2][1], Position = __up[3][1] })
    end
end

_F[196] = function(__up)
    return function(arg_1)
        __up[1][1] = false
    end
end

_F[195] = function(__up)
    return function()
        local C, D, N, Q, V, __st_tmp, m
        __st_tmp = task.wait
        C = math.random() * .2
        __st_tmp(C)
        __st_tmp = __up[1][1].new
        N = CFrame.new(__up[2][1])
        V = Color3.fromRGB(0, 0, 0)
        D = ColorSequence.new
        Q = Color3.fromRGB(0, 0, 0)
        m = { Color3.fromRGB(80, 80, 80) }
        C = { CFrame = N, Duration = 3, POW = 2.5, Size = 650, InnerColor = V, OuterColor = D(Q, table.unpack(m)) }
        __st_tmp(C):Run()
    end
end

_F[194] = function(__up)
    return function(arg_1, arg_2)
        local C, __st_tmp
        __st_tmp = __up[1][1]
        C = { Position0 = __up[2][1], Position1 = __up[2][1], Length = 60, Offset = 80, Thickness = 16, Lifetime = .3, Color = Color3.fromRGB(255, 255, 255) }
        __st_tmp(C)
    end
end

_F[193] = function(__up)
    return function(arg_1)
        __up[1][1]({ player = __up[2][1], hrp = __up[3][1], origin = __up[4][1], fireDir = __up[5][1], Stage = 3 })
        __up[6][1]({ player = __up[2][1], hrp = __up[3][1], origin = __up[4][1], fireDir = __up[5][1], targetPos =(__up[4][1] + (__up[5][1] * 800)), fliesFor = 3.5, ClockTime = __up[7][1], specialActivated = false })
    end
end

_F[192] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        __up[1][1](__up[2][1])
    end
end

_F[191] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, k, y
        k = { nil }
        C = { nil }
        C[1] = arg_1
        k[1] = arg_3
        __up[1][1]()
        y = _F[208]({ C, k, __up[3] })
        __up[2][1](1.2647101806872e+14, y)
    end
end

_F[190] = function(__up)
    return function(arg_1)
        __up[1][1](__up[2][1])
    end
end

_F[189] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5, arg_6)
        local C, k, y
        C = { nil }
        C[1] = arg_1
        k = { nil }
        k[1] = arg_3
        y = _F[207]({ C, k, __up[3] })
        __up[1][1]()
        __up[2][1](87737109817581, y)
    end
end

_F[188] = function(__up)
    return function(arg_1, arg_2)
        __up[1][1](__up[2][1])
    end
end

_F[187] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5, arg_6, arg_7)
        local C, k, y
        k = { nil }
        C = { nil }
        C[1] = arg_1
        k[1] = arg_3
        y = _F[206]({ C, k, __up[3] })
        __up[1][1]()
        __up[2][1](83204770964519, y)
    end
end

_F[186] = function(__up)
    return function(arg_1)
        __up[1][1](__up[2][1])
    end
end

_F[185] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, __st_tmp, k, y
        C = { nil }
        k = { nil }
        C[1] = arg_1
        k[1] = arg_3
        __st_tmp = __up[1][1]
        y = _F[205]({ C, k, __up[3] })
        __st_tmp()
        __up[2][1](95297968392131, y)
    end
end

_F[184] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        __up[1][1](__up[2][1])
    end
end

_F[183] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5, arg_6)
        local C, k, y
        k = { nil }
        C = { nil }
        C[1] = arg_1
        y = _F[204]({ C, k, __up[3] })
        k[1] = arg_3
        __up[1][1]()
        __up[2][1](1.2577049825842e+14, y)
    end
end

_F[182] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local C, N, W, Y, Z, a, k, l, t, y
        C = arg_1
        Z = __up[1][1] - __up[2][1]
        if math.abs(Z) < 1 then
            __up[2][1] = __up[1][1]
            __up[3][1]:Disconnect()
            if __up[4][1] then
                __up[4][1]:Disconnect()
                __up[4][1] = nil
            end
            y = __up[5][1]
            k = y
            if y then
                k = __up[5][1].Parent
            end
            if k then
                k = __up[5][1]
                W = CFrame.new(__up[6][1])
                k.CFrame = W
            end
            __up[7][1](__up[8][1])
            if __up[9][1] then
                __up[9][1].WalkSpeed = 16
                __up[9][1].JumpPower = 50
                __up[9][1].PlatformStand = false
            end
            __up[10][1].isActive = false
        else
            y = math.sign(Z)
            N = math.min
            l = __up[11][1] * C
            a = { math.abs(Z) }
            k = y * N(l, table.unpack(a))
            __up[2][1] = __up[2][1] + k
            l = __up[5][1]
            y = l
            if l then
                y = __up[5][1].Parent
            end
            if y then
                y = __up[5][1]
                a = CFrame.new(__up[6][1])
                Y = CFrame.Angles
                t = { math.rad(__up[2][1]) }
                l = a * Y(0, 0, table.unpack(t))
                y.CFrame = l
                l = __up[8][1]
                y = l
                if l then
                    y = __up[8][1].Parent
                end
                if y then
                    __up[8][1].CFrame = __up[5][1].CFrame
                end
            end
        end
    end
end

_F[181] = function(__up)
    return function(arg_1)
        local N, W, Z, k, l, y
        __up[1][1] = arg_1
        __up[2][1] = false
        task.wait(.15)
        N = __up[3][1]
        Z = N
        if N then
            Z = __up[3][1].Parent
        end
        if Z then
            Z = ipairs
            l = { __up[3][1]:GetDescendants() }
            W = { Z(table.unpack(l)) }
            y = W[3]
            N = W[2]
            k = W[1]
            while true do
                y, W = k(N, y)
                if not y then
                    break
                end
                if W:IsA("BasePart") then
                    W.CanCollide = true
                end
            end
        end
    end
end

_F[180] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5, arg_6)
        local C
        C = arg_1
        __up[1][1] = __up[1][1] + (__up[2][1] * C)
        __up[3][1] = __up[3][1] + (__up[2][1] * C)
        if __up[4][1].guiImage then
            __up[4][1].guiImage.Rotation = __up[3][1]
        end
    end
end

_F[179] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, I, N, Z, __st_tmp, k, y
        while true do
            C = __up[1][1]
            I = C
            if C then
                k = __up[2][1]
                C = k
                if k then
                    C = __up[2][1].Parent
                end
                I = C
            end
            if I then
                __st_tmp = ipairs
                N = { __up[2][1]:GetDescendants() }
                k = { __st_tmp(table.unpack(N)) }
                C = k[2]
                Z = k[3]
                k = k[1]
                while true do
                    Z, y = k(C, Z)
                    if not Z then
                        break
                    end
                    if y:IsA("BasePart") then
                        y.CanCollide = false
                    end
                end
                task.wait(.1)
            end
        end
    end
end

_F[178] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local C, I, Y, Z, __st_tmp, k
        C = __up[1][1]
        I = C
        if C then
            k = __up[1][1].Parent
            C = k
            if k then
                C = __up[2][1]
            end
            I = C
        end
        if I then
            __st_tmp = __up[1][1]
            k = CFrame.new(__up[2][1])
            Z = CFrame.Angles
            Y = { math.rad(__up[3][1]) }
            C = k * Z(0, 0, table.unpack(Y))
            __st_tmp.CFrame = C
            C = __up[4][1]
            I = C
            if C then
                I = __up[4][1].Parent
            end
            if I then
                __up[4][1].CFrame = __up[1][1].CFrame
            end
        end
    end
end

_F[177] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        __up[1][1] = 400
    end
end

_F[176] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        if arg_1:lower() == __up[1][1] then
            __up[2][1]()
        end
    end
end

_F[175] = function(__up)
    return function(arg_1)
        if __up[1][1] then
            __up[2][1]()
        end
    end
end

_F[174] = function(__up)
    return function()
        __up[1][1] = false
    end
end

_F[173] = function(__up)
    return function(arg_1)
        __up[1][1] = true
    end
end

_F[172] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, N, Z, k, y
        k = arg_3
        Z = arg_2
        C = arg_1
        N = Instance.new("Part")
        N.Name = C
        N.Size = k
        N.CFrame = Z
        N.Anchored = true
        N.CanCollide = false
        y = _F[202]({ __up[2], __up[3], __up[4], __up[5] })
        N.Transparency = 1
        N.Parent = __up[1][1]
        N.Touched:Connect(y)
        y = _F[203]({ __up[2], __up[3], __up[4], __up[6], __up[7] })
        N.TouchEnded:Connect(y)
    end
end

_F[171] = function(__up)
    return function()
        local C, D, I, N, W, X, Y, Z, __st_tmp, a, g, k, l, y
        C = __up[1][1].Character
        I = C
        if C then
            I = C:FindFirstChild("HumanoidRootPart")
        end
        Z = I
        if not Z then
            return false
        else
            __st_tmp = ipairs
            W = { __up[2][1]:GetDescendants() }
            y = { __st_tmp(table.unpack(W)) }
            k = y[2]
            N = y[3]
            y = y[1]
            while true do
                N, l = y(k, N)
                if not N then
                    break
                end
                X = l.Name:find("Hitbox")
                Y = X
                if X then
                    Y = l:IsA("BasePart")
                end
                if Y then
                    Y = l.CFrame:PointToObjectSpace(Z.Position)
                    a = l.Size / 2
                    g = math.abs(Y.X) < a.X
                    X = g
                    if g then
                        D = math.abs(Y.Y) < a.Y
                        g = D
                        if D then
                            g = math.abs(Y.Z) < a.Z
                        end
                        X = g
                    end
                    if X then
                        return true
                    end
                end
            end
            return false
        end
    end
end

_F[170] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        __up[1][1]:Destroy()
    end
end

_F[169] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, I
        C = __up[1][1]
        I = C
        if C then
            I = __up[1][1].Parent
        end
        if I then
            __up[1][1]:Destroy()
        end
    end
end

_F[168] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, I, N, W, Y, Z, k, y
        C = arg_1
        Z = arg_2
        k = Instance.new("ParticleEmitter")
        k.Name = C
        W = { pairs(Z) }
        I = W[1]
        y = W[3]
        N = W[2]
        W = I
        while true do
            y, Y = W(N, y)
            if not y then
                break
            end
            k[y] = Y
        end
        k.Parent = __up[1][1]
    end
end

_F[167] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5, arg_6)
        local C, I, Z
        C = arg_1
        Z = C:IsA("Tool")
        I = Z
        if Z then
            I = __up[1][1]:HasTag(C, "VisualFruit")
        end
        if I then
            if C.Parent == workspace then
                __up[2][1](C, false)
                __up[3][1](C)
            elseif C.Parent ~= __up[4][1] then
                __up[2][1](C, false)
                if C.Parent == workspace then
                    __up[3][1](C)
                end
            end
        end
    end
end

_F[166] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, I, Z
        C = arg_1
        Z = C:IsA("Tool")
        I = Z
        if Z then
            I = __up[1][1]:HasTag(C, "VisualFruit")
        end
        if I then
            __up[2][1](C, true)
        end
    end
end

_F[165] = function(__up)
    return function(arg_1, arg_2)
        local C, I, Z
        C = arg_1
        Z = C:IsA("Tool")
        I = Z
        if Z then
            I = __up[1][1]:HasTag(C, "VisualFruit")
        end
        if I then
            if C.Parent == __up[2][1] then
                __up[3][1](C, true)
            else
                __up[3][1](C, false)
                if C.Parent == workspace then
                    __up[4][1](C)
                end
            end
        end
    end
end

_F[164] = function(__up)
    return function(arg_1, arg_2)
        local C, I, Z
        C = arg_1
        Z = C:IsA("Tool")
        I = Z
        if Z then
            I = __up[1][1]:HasTag(C, "VisualFruit")
        end
        if I then
            __up[2][1](C, true)
        end
    end
end

_F[163] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C
        C = arg_1
        if __up[1][1][C] then
            __up[1][1][C]:Disconnect()
            __up[1][1][C] = nil
        end
    end
end

_F[162] = function(__up)
    return function(arg_1, arg_2)
        local C, I, Z
        C = __up[1][1].Target
        I = C
        if C then
            I = C:IsA("GuiObject")
        end
        if I then
            return
        else
            Z = __up[2][1]:FindFirstChildOfClass("Tool")
            I = Z
            if Z then
                I = __up[3][1]:HasTag(Z, "VisualFruit")
            end
            if I then
                __up[4][1](Z)
            end
            return
        end
    end
end

_F[161] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, I, N, Z, __st_tmp, k, y
        C = { nil }
        C[1] = arg_1
        __st_tmp = require
        Z = game:GetService("ReplicatedStorage").DialogueController
        Z = __st_tmp(Z)
        k = __up[1][1].Character
        I = k
        if k then
            I = k:FindFirstChild("Humanoid")
        end
        N = { nil }
        N[1] = I
        y = { Title = "Blox Fruit", Get = _F[201]({ __up[2], C, __up[3], __up[4], __up[5], __up[6], __up[7], __up[8], N, __up[9], __up[10], __up[1] }) }
        Z:Start(y)
    end
end

_F[160] = function(__up)
    return function(arg_1, arg_2)
        local C, N, W, X, Y, __st_tmp, a, g, k, l, y
        C = arg_1
        k = arg_2:lower()
        l = { pairs(__up[1][1]) }
        y = l[3]
        N = l[2]
        W = l[1]
        while true do
            y, Y = W(N, y)
            if y then
                __st_tmp = { nil }
                __st_tmp[1] = Y
                Y = __st_tmp
            else
                return
            end
        end
        __st_tmp = C:FindFirstChild("ToolIcon")
        a = { nil }
        a[1] = __st_tmp
        g = a[1]
        X = g
        if g then
            X = a[1]:IsA("ImageLabel")
        end
        if X then
            __st_tmp = pcall
            g = _F[200]({ a, Y })
            __st_tmp(g)
        end
    end
end

_F[159] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, N, Z, k
        k = { nil }
        C = Instance.new("Animation")
        C.AnimationId = "rbxassetid://101774616593808"
        Z = __up[1][1]:LoadAnimation(C)
        Z:AdjustSpeed(2)
        Z:Play()
        k[1] = false
        N = _F[199]({ k })
        Z.Stopped:Connect(N)
        while not k[1] do
            task.wait()
        end
        Z:Destroy()
        C:Destroy()
    end
end

_F[158] = function(__up)
    return function(arg_1)
        local C, I, N, W, Z, __st_tmp, k, l, y
        __st_tmp = ipairs
        N = { __up[1][1]:GetChildren() }
        k = { __st_tmp(table.unpack(N)) }
        C = k[2]
        I = k[1]
        Z = k[3]
        k = I
        while true do
            Z, y = k(C, Z)
            if not Z then
                break
            end
            l = y:IsA("Tool")
            W = l
            if l then
                W = y.ToolTip == "Blox Fruit"
            end
            if W then
                return y
            end
        end
        __st_tmp = ipairs
        y = { __up[2][1]:GetChildren() }
        N = { __st_tmp(table.unpack(y)) }
        Z = N[2]
        k = N[3]
        C = N[1]
        while true do
            k, y = C(Z, k)
            if k then
                l = y:IsA("Tool")
                W = l
                if l then
                    W = y.ToolTip == "Blox Fruit"
                end
            else
                return
            end
        end
        return y
    end
end

_F[157] = function(_)
    return function(arg_1, arg_2, arg_3)
        return "<" .. (arg_1:gsub("%s*[Ff]ruit%s*$", ""):match("^%s*(.-)%s*$") .. ">")
    end
end

_F[156] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local C, I, W, Z, __st_tmp, k, y
        C = { nil }
        C[1] = arg_1
        k = C[1]:FindFirstChild("Handle")
        I = k
        if not k then
            I = C[1]:FindFirstChildWhichIsA("BasePart")
        end
        Z = I
        if not Z then
            return
        else
            if __up[1][1][C[1]] then
                __up[1][1][C[1]]:Disconnect()
                __up[1][1][C[1]] = nil
            end
            k = { nil }
            k[1] = false
            W = _F[198]({ k, __up[2], C, __up[3], __up[4], __up[5], __up[6] })
            __st_tmp = __up[1][1]
            I = C[1]
            y = Z.Touched:Connect(W)
            __st_tmp[I] = y
            return
        end
    end
end

_F[155] = function(_)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5, arg_6, arg_7)
        local I, N, W, Z, __st_tmp, k, l, y
        Z = arg_2
        __st_tmp = ipairs
        y = { arg_1:GetDescendants() }
        W = { __st_tmp(table.unpack(y)) }
        I = W[1]
        k = W[2]
        N = W[3]
        y = I
        while true do
            N, l = y(k, N)
            if not N then
                break
            end
            if l:IsA("BasePart") then
                l.CanCollide = not Z
            end
        end
    end
end

_F[154] = function(__up)
    return function(arg_1, arg_2)
        __up[1][1]()
    end
end

_F[153] = function(__up)
    return function(arg_1)
        local C, I, k, y
        C = __up[1][1]
        I = C
        if C then
            k = not __up[2][1]
            C = k
            if k then
                y = not __up[3][1]
                k = y
                if y then
                    k = not __up[4][1]
                end
                C = k
            end
            I = C
        end
        if I then
            __up[5][1]()
        end
    end
end

_F[152] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, I, k, y
        C = __up[1][1]
        I = C
        if C then
            k = not __up[2][1]
            C = k
            if k then
                y = not __up[3][1]
                k = y
                if y then
                    k = not __up[4][1]
                end
                C = k
            end
            I = C
        end
        if I then
            __up[5][1]()
        end
    end
end

_F[151] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, I, N, Z, k, l, y
        N = { pairs(__up[1][1]) }
        C = N[2]
        I = N[1]
        Z = N[3]
        k = I
        while true do
            Z, y = k(C, Z)
            if not Z then
                break
            end
            l = y[1]:FindFirstChild("HumanoidRootPart")
            if l then
                __up[2][1]:Play("Angel B- Enemy Chains", l.Position, nil, 1.1, 1)
            end
        end
    end
end

_F[150] = function(__up)
    return function()
        if __up[1][1] then
            __up[1][1]:Destroy()
        end
    end
end

_F[149] = function(__up)
    return function(arg_1, arg_2, arg_3)
        __up[1][1]({ Root = __up[2][1], Holding = __up[3][1], Victims = nil, Scale = 1 })
    end
end

_F[148] = function(__up)
    return function(arg_1)
        if __up[1][1] then
            __up[1][1]({ hrp = __up[2][1], lastsFor = 3 })
        end
    end
end

_F[147] = function(__up)
    return function()
        local C, I, k, y
        C = __up[1][1]
        I = C
        if C then
            k = not __up[2][1]
            C = k
            if k then
                y = not __up[3][1]
                k = y
                if y then
                    k = not __up[4][1]
                end
                C = k
            end
            I = C
        end
        if I then
            __up[5][1]()
        end
    end
end

_F[146] = function(__up)
    return function(arg_1, arg_2, arg_3)
        __up[1][1]:Play("Angel B- Enemy Chains", __up[2][1].Position, nil, .7, .5)
    end
end

_F[145] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        __up[1][1]:Play("Angel B- Explosion", __up[2][1].Position, nil, .75, 1)
    end
end

_F[144] = function(__up)
    return function()
        if __up[1][1] then
            __up[1][1]({ Character = __up[2][1], Holding = __up[3][1] })
        end
    end
end

_F[143] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, I, k, y
        C = __up[1][1]
        I = C
        if C then
            k = not __up[2][1]
            C = k
            if k then
                y = not __up[3][1]
                k = y
                if y then
                    k = not __up[4][1]
                end
                C = k
            end
            I = C
        end
        if I then
            __up[5][1]()
        end
    end
end

_F[142] = function(__up)
    return function(arg_1)
        local C, I, k, y
        C = __up[1][1]
        I = C
        if C then
            k = not __up[2][1]
            C = k
            if k then
                y = not __up[3][1]
                k = y
                if y then
                    k = not __up[4][1]
                end
                C = k
            end
            I = C
        end
        if I then
            __up[5][1](__up[6][1].Grab, false)
        end
    end
end

_F[141] = function(__up)
    return function(arg_1, arg_2)
        __up[1][1]:Play("AngelZDisappear2", __up[2][1].Position, nil, .6, 1)
        __up[1][1]:Play("Angel A- Body Disappear", __up[2][1].Position, nil, .65, 1)
        __up[1][1]:Play("Angel A- Body Disappear_2", __up[2][1].Position, nil, .6, 1.1)
    end
end

_F[140] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local C, N, W, Z, k
        C = "Angel A- Explosion"
        W = __up[2][1]
        N = W
        k = __up[1][1]
        if W then
            N = __up[2][1].Position
        end
        Z = N
        if not N then
            Z = __up[3][1].Position
        end
        k:Play(C, Z, nil, .8, 1)
        C = "AngelZExplosion"
        k = __up[1][1]
        W = __up[2][1]
        N = W
        if W then
            N = __up[2][1].Position
        end
        Z = N
        if not N then
            Z = __up[3][1].Position
        end
        k:Play(C, Z, nil, .75, 1.1)
    end
end

_F[139] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, I
        task.wait(.5)
        C = __up[1][1]
        I = C
        if C then
            I = __up[2][1]
        end
        if I then
            __up[3][1](__up[4][1].Charge, true)
            __up[5][1]:Play("AngelZChains", __up[6][1].Position, nil, .7, .5)
        end
    end
end

_F[138] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, I, Z
        while true do
            C = __up[1][1]
            I = C
            if C then
                I = __up[2][1]
            end
            if I then
                C = __up[3][1].Character
                if not (not C) then
                    Z = C:FindFirstChild("HumanoidRootPart")
                    if not (not Z) then
                        __up[4][1]({ Root = Z, Holding = __up[5][1] })
                        task.wait()
                    end
                end
            end
        end
    end
end

_F[137] = function(__up)
    return function(arg_1, arg_2)
        local C, k, l, y
        __up[1][1] = nil
        __up[2][1] = true
        k = __up[3][1]
        C = k
        if k then
            y = not __up[4][1]
            k = y
            if y then
                l = not __up[5][1]
                y = l
                if l then
                    y = not __up[6][1]
                end
                k = y
            end
            C = k
        end
        if C then
            __up[7][1]()
        end
        __up[8][1]()
    end
end

_F[136] = function(__up)
    return function(arg_1)
        __up[1][1] = 0
        __up[2][1] = nil
    end
end

_F[135] = function(__up)
    return function(arg_1, arg_2)
        __up[1][1]()
    end
end

_F[134] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local C, I, k, y
        C = __up[1][1]
        I = C
        if C then
            k = not __up[2][1]
            C = k
            if k then
                y = not __up[3][1]
                k = y
                if y then
                    k = not __up[4][1]
                end
                C = k
            end
            I = C
        end
        if I then
            __up[5][1]()
        end
    end
end

_F[133] = function(__up)
    return function()
        local C, I, k, y
        C = __up[1][1]
        I = C
        if C then
            k = not __up[2][1]
            C = k
            if k then
                y = not __up[3][1]
                k = y
                if y then
                    k = not __up[4][1]
                end
                C = k
            end
            I = C
        end
        if I then
            __up[5][1]()
        end
    end
end

_F[132] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local C, I, N, Z, k, l, y
        N = { pairs(__up[1][1]) }
        C = N[2]
        I = N[1]
        Z = N[3]
        k = I
        while true do
            Z, y = k(C, Z)
            if not Z then
                break
            end
            l = y[1]:FindFirstChild("HumanoidRootPart")
            if l then
                __up[2][1]:Play("Angel B- Enemy Chains", l.Position, nil, 1.1, 1)
            end
        end
    end
end

_F[131] = function(__up)
    return function(arg_1)
        if __up[1][1] then
            __up[1][1]:Destroy()
        end
    end
end

_F[130] = function(__up)
    return function(arg_1, arg_2)
        __up[1][1]({ Root = __up[2][1], Holding = __up[3][1], Victims = nil, Scale = 1 })
    end
end

_F[129] = function(__up)
    return function(arg_1, arg_2)
        if __up[1][1] then
            __up[1][1]({ hrp = __up[2][1], lastsFor = 3 })
        end
    end
end

_F[128] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, I, k, y
        C = __up[1][1]
        I = C
        if C then
            k = not __up[2][1]
            C = k
            if k then
                y = not __up[3][1]
                k = y
                if y then
                    k = not __up[4][1]
                end
                C = k
            end
            I = C
        end
        if I then
            __up[5][1]()
        end
    end
end

_F[127] = function(__up)
    return function(arg_1)
        __up[1][1]:Play("Angel B- Enemy Chains", __up[2][1].Position, nil, .7, .5)
    end
end

_F[126] = function(__up)
    return function(arg_1)
        __up[1][1]:Play("Angel B- Explosion", __up[2][1].Position, nil, .75, 1)
    end
end

_F[125] = function(__up)
    return function(arg_1, arg_2, arg_3)
        if __up[1][1] then
            __up[1][1]({ Character = __up[2][1], Holding = __up[3][1] })
        end
    end
end

_F[124] = function(__up)
    return function(arg_1)
        local C, I, k, y
        C = __up[1][1]
        I = C
        if C then
            k = not __up[2][1]
            C = k
            if k then
                y = not __up[3][1]
                k = y
                if y then
                    k = not __up[4][1]
                end
                C = k
            end
            I = C
        end
        if I then
            __up[5][1]()
        end
    end
end

_F[123] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, I, k, y
        C = __up[1][1]
        I = C
        if C then
            k = not __up[2][1]
            C = k
            if k then
                y = not __up[3][1]
                k = y
                if y then
                    k = not __up[4][1]
                end
                C = k
            end
            I = C
        end
        if I then
            __up[5][1](__up[6][1].Grab, false)
        end
    end
end

_F[122] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        __up[1][1]:Play("AngelZDisappear2", __up[2][1].Position, nil, .6, 1)
        __up[1][1]:Play("Angel A- Body Disappear", __up[2][1].Position, nil, .65, 1)
        __up[1][1]:Play("Angel A- Body Disappear_2", __up[2][1].Position, nil, .6, 1.1)
    end
end

_F[121] = function(__up)
    return function(arg_1)
        local C, N, W, Z, k
        W = __up[2][1]
        k = __up[1][1]
        N = W
        C = "Angel A- Explosion"
        if W then
            N = __up[2][1].Position
        end
        Z = N
        if not N then
            Z = __up[3][1].Position
        end
        k:Play(C, Z, nil, .8, 1)
        k = __up[1][1]
        C = "AngelZExplosion"
        W = __up[2][1]
        N = W
        if W then
            N = __up[2][1].Position
        end
        Z = N
        if not N then
            Z = __up[3][1].Position
        end
        k:Play(C, Z, nil, .75, 1.1)
    end
end

_F[120] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, I
        task.wait(.5)
        C = __up[1][1]
        I = C
        if C then
            I = __up[2][1]
        end
        if I then
            __up[3][1](__up[4][1].Charge, true)
            __up[5][1]:Play("AngelZChains", __up[6][1].Position, nil, .7, .5)
        end
    end
end

_F[119] = function(__up)
    return function(arg_1, arg_2)
        local C, I, Z
        while true do
            C = __up[1][1]
            I = C
            if C then
                I = __up[2][1]
            end
            if I then
                C = __up[3][1].Character
                if not (not C) then
                    Z = C:FindFirstChild("HumanoidRootPart")
                    if not (not Z) then
                        __up[4][1]({ Root = Z, Holding = __up[5][1] })
                        task.wait()
                    end
                end
            end
        end
    end
end

_F[118] = function(__up)
    return function(arg_1)
        local C, k, l, y
        __up[1][1] = nil
        __up[2][1] = true
        k = __up[3][1]
        C = k
        if k then
            y = not __up[4][1]
            k = y
            if y then
                l = not __up[5][1]
                y = l
                if l then
                    y = not __up[6][1]
                end
                k = y
            end
            C = k
        end
        if C then
            __up[7][1]()
        end
        __up[8][1]()
    end
end

_F[117] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        __up[1][1] = 0
        __up[2][1] = nil
    end
end

_F[116] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, I, N, W, Z, __st_tmp, k, y
        __up[1][1].equipped = false
        C = __up[1][1].idleTrack
        I = C
        if C then
            I = __up[1][1].idleTrack.IsPlaying
        end
        if I then
            __up[1][1].idleTrack:Stop()
        end
        C = __up[2][1].Character
        I = C
        if C then
            N = __up[2][1].Character:FindFirstChildOfClass("Humanoid")
            C = N
            if N then
                C = __up[2][1].Character:FindFirstChildOfClass("Humanoid"):FindFirstChild("Animator")
            end
            I = C
        end
        C = I
        if C then
            __st_tmp = pairs
            N = { C:GetPlayingAnimationTracks() }
            y = { __st_tmp(table.unpack(N)) }
            N = y[1]
            Z = y[2]
            k = y[3]
            while true do
                k, W = N(Z, k)
                if not k then
                    break
                end
                W:Stop()
            end
        end
        __up[1][1].currentAnim = nil
        __up[1][1].idleTrack = nil
        k = __up[2][1].Character
        Z = k
        if not k then
            Z = __up[2][1].CharacterAdded:Wait()
        end
        __up[3][1](Z, false)
        __up[1][1].holdZ = false
        __up[1][1].holdZFlag.Value = false
        __up[1][1].holdX = false
        __up[1][1].holdXFlag.Value = false
    end
end

_F[115] = function(__up)
    return function(arg_1)
        local C, I
        __up[1][1].equipped = true
        C = __up[2][1].Character
        I = C
        if not C then
            I = __up[2][1].CharacterAdded:Wait()
        end
        __up[3][1](I, true)
        __up[1][1].comboStep = 1
        if __up[1][1].resetTimer then
            __up[1][1].resetTimer:Disconnect()
            __up[1][1].resetTimer = nil
        end
        task.wait(.2)
        __up[4][1]()
    end
end

_F[114] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        if __up[1][1].equipped then
            __up[2][1]()
        end
    end
end

_F[113] = function(__up)
    return function(arg_1, arg_2)
        local I, Z
        Z = __up[1][1]:FindFirstChild("Right")
        I = Z
        if Z then
            I = __up[1][1].Right:FindFirstChild("Hidden")
        end
        if I then
            __up[1][1].Right.Hidden:Destroy()
        end
    end
end

_F[112] = function(__up)
    return function()
        __up[1][1]({ player = __up[2][1], hrp = __up[3][1], origin = __up[4][1], fireDir = __up[5][1], Stage = 2 })
        __up[6][1]({ player = __up[2][1], hrp = __up[3][1], origin = __up[4][1], fireDir = __up[5][1], targetPos =(__up[4][1] + (__up[5][1] * 800)), fliesFor = 2.5, ClockTime = __up[7][1], specialActivated = false })
    end
end

_F[111] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, I
        C = __up[1][1].equipped
        I = C
        if C then
            I = not __up[1][1].holdX
        end
        if I then
            __up[2][1]()
        end
    end
end

_F[110] = function(__up)
    return function()
        __up[1][1]({ player = __up[2][1], hrp = __up[3][1], chargeTime = 1.5, special = false, skill1Held = __up[4][1].holdXFlag })
    end
end

_F[109] = function(__up)
    return function(arg_1)
        local C, I
        C = __up[1][1].equipped
        I = C
        if C then
            I = not __up[1][1].holdZ
        end
        if I then
            __up[2][1]()
        end
    end
end

_F[108] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, I, k
        __up[1][1].canM1 = true
        C = __up[1][1].equipped
        I = C
        if C then
            k = not __up[1][1].currentAnim
            C = k
            if not k then
                C = not __up[1][1].currentAnim.IsPlaying
            end
            I = C
        end
        if I then
            __up[2][1]()
        end
    end
end

_F[107] = function(__up)
    return function(arg_1, arg_2, arg_3)
        if (tick() - __up[1][1].lastAttack) >= 1.5 then
            __up[1][1].comboStep = 1
            __up[1][1].resetTimer:Disconnect()
            __up[1][1].resetTimer = nil
        end
    end
end

_F[106] = function(__up)
    return function(arg_1, arg_2, arg_3)
        __up[1][1] = false
        __up[2][1] = false
    end
end

_F[105] = function(__up)
    return function(arg_1)
        __up[1][1] = true
    end
end

_F[104] = function(__up)
    return function(arg_1, arg_2, arg_3)
        if __up[1][1] then
            __up[2][1]()
        end
    end
end

_F[103] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, I, k
        C = arg_1
        if __up[1][1]:GetFocusedTextBox() then
            return
        elseif not __up[2][1] then
            return
        else
            k = C.UserInputType == Enum.UserInputType.Touch
            I = k
            if not k then
                I = C.UserInputType == Enum.UserInputType.MouseButton1
            end
            if I then
                __up[3][1]()
            end
            return
        end
    end
end

_F[102] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local C, I, Z, k, y
        C = not __up[1][1]
        I = C
        if not C then
            I = __up[2][1]
        end
        if I then
            return
        else
            C = __up[3][1]()
            if not C then
                return
            else
                __up[2][1] = true
                Z = { nil }
                Z[1] = C.Position
                k = { nil }
                k[1] = Z[1] + (C.CFrame.LookVector * 600)
                I = task.spawn
                y = _F[197]({ __up[4], Z, k })
                I(y)
                __up[2][1] = false
                return
            end
        end
    end
end

_F[101] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, I
        C = __up[1][1].Character
        I = C
        if C then
            I = C:FindFirstChild("HumanoidRootPart")
        end
        return I
    end
end

_F[100] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        __up[1][1] = false
        __up[2][1] = false
    end
end

_F[99] = function(__up)
    return function(arg_1, arg_2)
        __up[1][1] = true
    end
end

_F[98] = function(__up)
    return function(arg_1)
        if __up[1][1] then
            __up[2][1]()
        end
    end
end

_F[97] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local C, I, k
        C = arg_1
        if __up[1][1]:GetFocusedTextBox() then
            return
        elseif not __up[2][1] then
            return
        else
            k = C.UserInputType == Enum.UserInputType.Touch
            I = k
            if not k then
                I = C.UserInputType == Enum.UserInputType.MouseButton1
            end
            if I then
                __up[3][1]()
            end
            return
        end
    end
end

_F[96] = function(__up)
    return function()
        local C, I, N, W, Z, a, k, l, y
        C = not __up[1][1]
        I = C
        if not C then
            I = __up[2][1]
        end
        if I then
            return
        else
            C = __up[3][1]()
            if not C then
                return
            else
                __up[2][1] = true
                Z = { nil }
                Z[1] = C.Position
                N = 3
                y = 1
                W = y < 0
                k = 1 - y
                while true do
                    l = not W
                    k = k + y
                    if not ((W and (k >= N)) or (l and (k <= N))) then
                        break
                    end
                    I = task.spawn
                    a = _F[194]({ __up[4], Z })
                    I(a)
                end
                N = 7
                y = 1
                W = y < 0
                k = 1 - y
                while true do
                    k = k + y
                    if not ((W and (k >= N)) or ((not W) and (k <= N))) then
                        break
                    end
                    I = task.spawn
                    a = _F[195]({ __up[5], Z })
                    I(a)
                end
                y = _F[196]({ __up[2] })
                task.delay(4, y)
                return
            end
        end
    end
end

_F[95] = function(__up)
    return function()
        local C, I
        C = __up[1][1].Character
        I = C
        if C then
            I = C:FindFirstChild("HumanoidRootPart")
        end
        return I
    end
end

_F[94] = function(__up)
    return function(arg_1, arg_2, arg_3)
        __up[1][1] = false
        __up[2][1] = false
        __up[3][1] = false
    end
end

_F[93] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        __up[1][1] = true
        __up[2][1] = true
    end
end

_F[92] = function(__up)
    return function()
        if __up[1][1] then
            __up[2][1]()
        end
    end
end

_F[91] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        if __up[1][1]:GetFocusedTextBox() then
            return
        elseif not __up[2][1] then
            return
        else
            __up[3][1]()
            return
        end
    end
end

_F[90] = function(__up)
    return function(arg_1, arg_2)
        local C, I, k
        C = arg_1
        if __up[1][1]:GetFocusedTextBox() then
            return
        elseif not __up[2][1] then
            return
        else
            k = C.UserInputType == Enum.UserInputType.Touch
            I = k
            if not k then
                I = C.UserInputType == Enum.UserInputType.MouseButton1
            end
            if I then
                __up[3][1]()
            end
            return
        end
    end
end

_F[89] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, D, I, N, W, X, Y, Z, a, g, k, l, t, y
        C = not __up[1][1]
        I = C
        if not C then
            I = __up[2][1]
        end
        if I then
            return
        elseif __up[3][1] then
            __up[3][1] = false
            return
        else
            Z = { nil }
            C = __up[4][1]()
            Z[1] = C
            if not Z[1] then
                return
            else
                __up[2][1] = true
                Y = 5
                k = { nil }
                k[1] = Z[1].Position
                C = Z[1].CFrame.LookVector
                y = workspace:GetServerTimeNow()
                N = { nil }
                N[1] = y
                a = 1
                y = { C }
                X = a < 0
                l = 1 - a
                while true do
                    g = not X
                    l = l + a
                    if not ((X and (l >= Y)) or (g and (l <= Y))) then
                        break
                    end
                    W = l
                    g = table.insert
                    t = { __up[5][1](C, (10 * W)) }
                    g(y, table.unpack(t))
                    g = table.insert
                    t = { __up[5][1](C, ((-10) * W)) }
                    g(y, table.unpack(t))
                end
                X = { ipairs(y) }
                l = X[1]
                Y = X[2]
                a = X[3]
                while true do
                    a, X = l(Y, a)
                    if not a then
                        break
                    end
                    g = { nil }
                    g[1] = X
                    X = g
                    g = task.spawn
                    D = _F[193]({ __up[6], __up[7], Z, k, X, __up[8], N })
                    g(D)
                end
                task.wait(.5)
                __up[2][1] = false
                return
            end
        end
    end
end

_F[88] = function(_)
    return function(arg_1, arg_2)
        return (CFrame.new(Vector3.zero, arg_1) * CFrame.Angles(0, math.rad(arg_2), 0)).LookVector
    end
end

_F[87] = function(__up)
    return function()
        local C, I
        C = __up[1][1].Character
        I = C
        if C then
            I = C:FindFirstChild("HumanoidRootPart")
        end
        return I
    end
end

_F[86] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, I, N, W, X, Y, Z, __st_tmp, a, g, k, l, y
        if not __up[1][1] then
            return
        else
            C = __up[2][1].Character
            I = C
            if not C then
                I = __up[2][1].CharacterAdded:Wait()
            end
            C = I
            __st_tmp = C:WaitForChild("HumanoidRootPart")
            y = __up[3][1].Hit
            Z = __st_tmp
            k = y
            if y then
                k = __up[3][1].Hit.Position
            end
            I = k
            if not k then
                I = Z.Position + (Z.CFrame.LookVector * 50)
            end
            k = I
            if (k - Z.Position).Magnitude > 450 then
                return
            else
                N = k + Vector3.new(0, 115, 0)
                y = CFrame.new(N)
                I = CFrame.Angles
                Y = math.rad((-90))
                W = I(Y, 0, 0)
                Y = "target"
                l = "char"
                y = y * W
                X = __up[4][1]
                g = __up[3][1].Target
                a = g
                if not g then
                    a = workspace.Terrain
                end
                X({[l] = C, [Y] = a, max = 20, targetCF = y })
                return
            end
        end
    end
end

_F[85] = function(__up)
    return function(arg_1, arg_2)
        __up[1][1] = false
    end
end

_F[84] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        __up[1][1] = true
    end
end

_F[83] = function(__up)
    return function(arg_1, arg_2)
        local I, N, W, Y, Z, __st_tmp, a, g, k, l, y
        __st_tmp = ipairs
        N = { arg_1:GetChildren() }
        y = { __st_tmp(table.unpack(N)) }
        I = y[1]
        Z = y[2]
        k = y[3]
        N = I
        while true do
            k, W = N(Z, k)
            if not k then
                break
            end
            if W:IsA("Tool") then
                g = { ipairs(__up[1][1]) }
                l = g[1]
                Y = g[2]
                a = g[3]
                while true do
                    a, g = l(Y, a)
                    if not a then
                        break
                    end
                    if W.Name:lower() == g then
                        W:Destroy()
                        break
                    end
                end
            end
        end
    end
end

_F[82] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, N, Z, __st_tmp
        __st_tmp = { isActive = false, gui = nil, guiImage = nil, guiName = "PocketKamui", imageId = "rbxassetid://101774616593808" }
        Z = _F[191]({ __up[1], __up[2], __up[3] })
        C = { nil }
        C[1] = __st_tmp
        N = _F[192]({ __up[5], C })
        C[1].loadModelAndTeleport = Z
        __up[4][1]("kamui", "kamui", N)
    end
end

_F[81] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, N, Z
        C = { nil }
        C[1] = { isActive = false, gui = nil, guiImage = nil, guiName = "PakistanKamui", imageId = "rbxassetid://101774616593808" }
        Z = _F[189]({ __up[1], __up[2], __up[3] })
        N = _F[190]({ __up[5], C })
        C[1].loadModelAndTeleport = Z
        __up[4][1]("pakistan kamui", "kamui5", N)
    end
end

_F[80] = function(__up)
    return function()
        local C, N, Z, __st_tmp
        __st_tmp = { isActive = false, gui = nil, guiImage = nil, guiName = "HeavenKamui", imageId = "rbxassetid://101774616593808" }
        Z = _F[187]({ __up[1], __up[2], __up[3] })
        C = { nil }
        C[1] = __st_tmp
        __st_tmp = C[1]
        N = _F[188]({ __up[5], C })
        __st_tmp.loadModelAndTeleport = Z
        __up[4][1]("heaven kamui", "kamui3", N)
    end
end

_F[79] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local C, N, Z, __st_tmp
        __st_tmp = { isActive = false, gui = nil, guiImage = nil, guiName = "ArenaKamui", imageId = "rbxassetid://101774616593808" }
        Z = _F[185]({ __up[1], __up[2], __up[3] })
        C = { nil }
        C[1] = __st_tmp
        __st_tmp = C[1]
        N = _F[186]({ __up[5], C })
        __st_tmp.loadModelAndTeleport = Z
        __up[4][1]("arena kamui", "kamui4", N)
    end
end

_F[78] = function(__up)
    return function(arg_1, arg_2)
        local C, N, Z
        C = { nil }
        C[1] = { isActive = false, gui = nil, guiImage = nil, guiName = "RipKamui", imageId = "rbxassetid://101774616593808" }
        Z = _F[183]({ __up[1], __up[2], __up[3] })
        C[1].loadModelAndTeleport = Z
        N = _F[184]({ __up[5], C })
        __up[4][1]("rip kamui", "kamui2", N)
    end
end

_F[77] = function(__up)
    return function(arg_1)
        local C, D, F, H, I, M, N, P, Q, R, V, W, X, Y, Z, __st_tmp
        local a, f, g, k, l, m, n, q, v, y
        C = { nil }
        C[1] = arg_1
        if C[1].isActive then
            return
        else
            C[1].isActive = true
            Z = __up[1][1].Character
            I = Z
            if not Z then
                I = __up[1][1].CharacterAdded:Wait()
            end
            Z = { nil }
            Z[1] = I
            I = Z[1]:WaitForChild("HumanoidRootPart")
            k = { nil }
            k[1] = I
            C[1].character = Z[1]
            C[1].hrp = k[1]
            I = Z[1]:FindFirstChild("Humanoid")
            N = { nil }
            N[1] = I
            if N[1] then
                N[1].WalkSpeed = 0
                N[1].JumpPower = 0
                N[1].PlatformStand = true
            end
            y = k[1].Position + Vector3.new(0, 2, 0)
            __st_tmp = k[1]
            a = { nil }
            l = CFrame.new(y)
            Y = { nil }
            __st_tmp.CFrame = l
            I = __up[2][1]()
            W = { nil }
            W[1] = I
            __st_tmp = C[1]
            l = W[1]
            m = _F[177]({ a })
            __st_tmp.vfxPart = l
            l = { nil }
            l[1] = y
            X = { nil }
            Y[1] = 0
            a[1] = 200
            X[1] = nil
            __st_tmp = __up[3][1].Heartbeat
            I = __st_tmp.Connect
            g = _F[178]({ k, l, Y, W })
            I = I(__st_tmp, g)
            X[1] = I
            g = { nil }
            g[1] = true
            __st_tmp = task.spawn
            D = _F[179]({ g, Z })
            __st_tmp(D)
            V = { nil }
            V[1] = 0
            __st_tmp = __up[3][1].Heartbeat
            P = _F[180]({ Y, a, V, C })
            D = __st_tmp:Connect(P)
            task.delay(.5, m)
            P = {}
            __up[4][1](P)
            __up[5][1]()
            if C[1].gui then
                C[1].gui:Destroy()
            end
            Q = Instance.new("ScreenGui")
            Q.Name = C[1].guiName
            Q.ResetOnSpawn = false
            M = __up[1][1]:WaitForChild("PlayerGui")
            Q.Parent = M
            m = Instance.new("ImageLabel")
            m.BackgroundTransparency = 1
            m.Parent = Q
            R = Vector2.new(.5, .5)
            m.AnchorPoint = R
            R = UDim2.new(.5, 0, .45, 0)
            m.Position = R
            R = UDim2.new(0, 250, 0, 250)
            m.Size = R
            m.Image = C[1].imageId
            M = game:GetService("TweenService")
            n = TweenInfo
            R = { Size = UDim2.new(0, 350, 0, 350) }
            n = n.new(.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            F = _F[181]({ l, g, Z })
            M:Create(m, n, R):Play()
            C[1].gui = Q
            C[1].guiImage = m
            task.wait(1)
            C[1].loadModelAndTeleport(k[1], Z[1], F)
            task.wait(.5)
            if C[1].guiImage then
                v = { Size = UDim2.new(0, 250, 0, 250), ImageTransparency = 1 }
                q = TweenInfo.new(.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
                f = game:GetService("TweenService"):Create(C[1].guiImage, q, v)
                f:Play()
                f.Completed:Wait()
            end
            __up[6][1](P)
            task.wait(1)
            if D then
                D:Disconnect()
            end
            v = math.round((Y[1] / 360)) * 360
            f = { nil }
            q = { nil }
            q[1] = v
            f[1] = nil
            v = __up[3][1].Heartbeat
            H = _F[182]({ q, Y, f, X, k, l, __up[7], W, N, C, a })
            F = v:Connect(H)
            f[1] = F
            return
        end
    end
end

_F[76] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5, arg_6, arg_7, arg_8)
        local C, I, N, W, Y, Z, k, l, y
        Z = { nil }
        k = { nil }
        Z[1] = arg_2
        C = arg_1
        k[1] = arg_3
        N = Instance.new("Tool")
        N.Name = C
        l = C.lower
        N.RequiresHandle = false
        y = __up[1][1][l(C)] or 1173
        N:SetAttribute("ItemId", y)
        N.ToolTip = "Tool"
        N.Parent = __up[2][1].Backpack
        W = { nil }
        Y = _F[173]({ W })
        W[1] = false
        N.Equipped:Connect(Y)
        Y = _F[174]({ W })
        N.Unequipped:Connect(Y)
        Y = _F[175]({ W, k })
        N.Activated:Connect(Y)
        I = __up[2][1].Chatted
        Y = _F[176]({ Z, k })
        I:Connect(Y)
        return N
    end
end

_F[75] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5, arg_6)
        local C, I, N, Z, __st_tmp, k, y
        C = arg_1
        __st_tmp = __up[1][1]
        Z = arg_2
        N = "rbxassetid://" .. tostring(C)
        y = { __st_tmp(N) }
        k = y[2]
        N = y[1]
        I = N
        if N then
            I = N[1]
        end
        if I then
            Z(N[1])
        else
            warn("[Visuals] Failed to load Kamui model asset:", C, k)
        end
    end
end

_F[74] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5, arg_6, arg_7, arg_8)
        local C, D, N, P, V, W, X, Y, __st_tmp, a, g, l, y
        C = { nil }
        g = { nil }
        N = { nil }
        C[1] = arg_1
        N[1] = arg_4
        y = { nil }
        a = { nil }
        y[1] = arg_5
        X = { nil }
        W = C[1]:GetExtentsSize()
        l = C[1]:GetModelCFrame()
        Y = W / 2
        a[1] = false
        X[1] = false
        __st_tmp = _F[171]({ __up[1], C })
        g[1] = __st_tmp
        V = _F[172]({ C, __up[1], a, X, N, g, y })
        V("HitboxCenter", l, W)
        D = l * CFrame.new(0, Y.Y, 0)
        P = { Vector3.new(W.X, (W.Y / 2), W.Z) }
        V("HitboxTop", D, table.unpack(P))
        D = l * CFrame.new(0, (-Y.Y), 0)
        P = { Vector3.new(W.X, (W.Y / 2), W.Z) }
        V("HitboxBottom", D, table.unpack(P))
        D = l * CFrame.new((-Y.X), 0, 0)
        P = { Vector3.new((W.X / 2), W.Y, W.Z) }
        V("HitboxLeft", D, table.unpack(P))
        D = l * CFrame.new(Y.X, 0, 0)
        P = { Vector3.new((W.X / 2), W.Y, W.Z) }
        V("HitboxRight", D, table.unpack(P))
        D = l * CFrame.new(0, 0, (-Y.Z))
        P = { Vector3.new(W.X, W.Y, (W.Z / 2)) }
        V("HitboxFront", D, table.unpack(P))
        D = l * CFrame.new(0, 0, Y.Z)
        P = { Vector3.new(W.X, W.Y, (W.Z / 2)) }
        V("HitboxBack", D, table.unpack(P))
    end
end

_F[73] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, N, Z, k
        C = arg_1
        __up[1][1](C)
        Z = Instance.new("ColorCorrectionEffect")
        Z.Parent = __up[2][1]
        k = Color3.fromRGB(255, 80, 80)
        Z.TintColor = k
        Z.Brightness = .3
        Z.Contrast = .5
        Z.Saturation = 1
        table.insert(C, Z)
        k = Instance.new("BlurEffect")
        k.Parent = __up[2][1]
        k.Size = 10
        table.insert(C, k)
        N = Instance.new("BloomEffect")
        N.Parent = __up[2][1]
        N.Intensity = 1
        N.Size = 24
        N.Threshold = 0
        table.insert(C, N)
    end
end

_F[72] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, N, W, X, Y, Z, __st_tmp, k, l, y
        C = arg_1
        __st_tmp = pairs
        y = { __up[1][1]:GetChildren() }
        N = { __st_tmp(table.unpack(y)) }
        k = N[3]
        Z = N[2]
        N = N[1]
        while true do
            k, W = N(Z, k)
            if not k then
                break
            end
            Y = W:IsA("ColorCorrectionEffect")
            l = Y
            if not Y then
                X = W:IsA("BlurEffect")
                Y = X
                if not X then
                    Y = W:IsA("BloomEffect")
                end
                l = Y
            end
            if l then
                W:Destroy()
            end
        end
        if C then
            table.clear(C)
        end
    end
end

_F[71] = function(_)
    return function(arg_1, arg_2, arg_3)
        local C, I, Z, __st_tmp
        I = Instance.new("Sound")
        C = { nil }
        C[1] = I
        C[1].SoundId = "rbxassetid://101774616593808"
        C[1].Volume = 10
        C[1].Parent = workspace
        C[1]:Play()
        __st_tmp = C[1].Ended
        Z = _F[170]({ C })
        __st_tmp:Connect(Z)
    end
end

_F[70] = function(_)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, I, N, W, Z, __st_tmp, k, y
        C = { nil }
        C[1] = arg_1
        if C[1] then
            __st_tmp = ipairs
            y = { C[1]:GetChildren() }
            N = { __st_tmp(table.unpack(y)) }
            I = N[1]
            k = N[3]
            Z = N[2]
            N = I
            while true do
                k, W = N(Z, k)
                if not k then
                    break
                end
                if W:IsA("ParticleEmitter") then
                    W.Enabled = false
                end
            end
            Z = task
            N = _F[169]({ C })
            Z.delay(1.5, N)
        end
    end
end

_F[69] = function(_)
    return function(arg_1, arg_2)
        local C, D, I, M, P, R, V, W, X, Y, Z, __st_tmp, a, k, l, m
        I = Instance.new("Part")
        C = { nil }
        C[1] = I
        C[1].Name = "vfxkamui"
        C[1].Transparency = 1
        __st_tmp = C[1]
        k = Vector3.new(1, 1, 1)
        __st_tmp.Size = k
        C[1].Anchored = true
        C[1].CanCollide = false
        C[1].Parent = workspace
        Z = _F[168]({ C })
        W = NumberRange.new(0, 0)
        Y = NumberRange.new((-360), 360)
        a = ColorSequence.new
        V = { Color3.new(.509804, 0, .564706) }
        X = a(table.unpack(V))
        D = NumberSequence.new
        m = NumberSequenceKeypoint.new(0, 1)
        M = NumberSequenceKeypoint.new(.5, 0)
        R = { NumberSequenceKeypoint.new(1, 1) }
        P = { m, M, table.unpack(R) }
        k = { Speed = W, Rotation = Y, Color = X, Texture = "rbxassetid://101774616593808", Transparency = D(P), ZOffset = 1, Size = NumberSequence.new(4.6875, 0), Lifetime = NumberRange.new(.4, .4), Rate = 60, RotSpeed = NumberRange.new(30, 30) }
        Z("Hole", k)
        W = NumberRange.new(10, 10)
        l = ColorSequence.new
        X = { Color3.new(.388235, 0, .584314) }
        k = { Speed = W, Color = l(table.unpack(X)), LightInfluence = 1, Texture = "rbxassetid://101774616593808", Size = NumberSequence.new(0, .1875), Lifetime = NumberRange.new(.25, 1), Rate = 100, SpreadAngle = Vector2.new(180, (-180)), VelocitySpread = 180 }
        Z("Particle1", k)
        W = NumberRange.new(10, 10)
        l = ColorSequence.new
        X = { Color3.new(.266667, 0, .407843) }
        k = { Speed = W, Color = l(table.unpack(X)), LightInfluence = 1, Texture = "rbxassetid://101774616593808", Size = NumberSequence.new(0, .3), Lifetime = NumberRange.new(.25, 1), Rate = 100, SpreadAngle = Vector2.new(170, (-170)), VelocitySpread = 170 }
        Z("Particle2", k)
        Instance.new("PointLight").Parent = C[1]
        return C[1]
    end
end

_F[68] = function(_)
    return function(arg_1, arg_2, arg_3)
        local I, N, W, Z, k, l
        N = { ipairs({ "RipFamilyHideout", "Dimension", "Arena", "Pakistan Dimension", "RedLegionHideout" }) }
        k = N[3]
        I = N[1]
        Z = N[2]
        N = I
        while true do
            k, W = N(Z, k)
            if not k then
                break
            end
            l = workspace:FindFirstChild(W)
            if l then
                l:Destroy()
            end
        end
    end
end

_F[67] = function(__up)
    return function(arg_1, arg_2)
        local Oy = {}
        local A, C, D, E, F, H, I, Ly, M, N, Ny, P, Q, R, T, V
        local W, X, Y, Z, __st_tmp, a, b, cy, ey, f, g, h, i, k, ky, l
        local m, n, py, q, ry, sy, t, uy, v, wy, y, zy
        C = __up[1][1].Character
        I = C
        if not C then
            I = __up[1][1].CharacterAdded:Wait()
        end
        C = { nil }
        C[1] = I
        y = { nil }
        Z = C[1]:WaitForChild("HumanoidRootPart")
        I = C[1]:WaitForChild("Humanoid")
        k = { nil }
        k[1] = I
        I = __up[1][1]:WaitForChild("Backpack")
        N = { nil }
        N[1] = I
        I = __up[1][1]:GetMouse()
        y[1] = I
        W = __up[2][1]("rbxassetid://101774616593808")
        l = not W
        I = l
        if not l then
            I = not W[1]
        end
        if I then
            return
        else
            Y = W[1]:FindFirstChild("Fruits")
            I = Y
            if not Y then
                I = W[1]:GetChildren()[1]
            end
            l = I
            if not l then
                return
            else
                Oy[4] = "Vector2"
                Oy[1] = "rbxassetid://101774616593808"
                Oy[5] = 609
                Oy[11] = 761
                Oy[7] = 305
                __st_tmp = { blade = "rbxassetid://101774616593808", blizzard = "rbxassetid://101774616593808", bomb = "rbxassetid://101774616593808", buddha = "rbxassetid://101774616593808", control = "rbxassetid://101774616593808", creation = "rbxassetid://101774616593808", dark = "rbxassetid://101774616593808", diamond = "rbxassetid://101774616593808", dough = "rbxassetid://101774616593808", east = "rbxassetid://101774616593808", west = "rbxassetid://101774616593808", flame = "rbxassetid://101774616593808", falcon = "rbxassetid://101774616593808", gas = "rbxassetid://101774616593808", ghost = "rbxassetid://101774616593808", gravity = "rbxassetid://101774616593808", ice = "rbxassetid://101774616593808", kitsune = "rbxassetid://101774616593808", light = "rbxassetid://101774616593808", Lighting = "rbxassetid://101774616593808", love = "rbxassetid://101774616593808", magma = Oy[1] }
                Y = { nil }
                Y[1] = __st_tmp
                a = { id = "rbxassetid://101774616593808", offset = Vector2.new(1, 457) }
                P = Vector2.new
                Oy[18] = "Vector2"
                Oy[1] = 457
                g = { id = "rbxassetid://101774616593808", offset = P(457, 1) }
                m = Vector2.new
                Oy[12] = "Vector2"
                D = { id = "rbxassetid://101774616593808", offset = m(1, 609) }
                Oy[13] = 153
                q = Vector2
                P = { id = "rbxassetid://101774616593808", offset = Vector2.new(609, 153) }
                q = q.new(609, 1)
                Oy[22] = "Vector2"
                m = { id = "rbxassetid://101774616593808", offset = q }
                R = { id = "rbxassetid://101774616593808", offset = Vector2.new(153, 305) }
                v = { id = "rbxassetid://101774616593808", offset = Vector2.new(305, 457) }
                b = Vector2
                Oy[6] = "Vector2"
                py = b.new
                Oy[2] = "Vector2"
                f = { id = "rbxassetid://101774616593808", offset = py(609, 305) }
                H = { id = "rbxassetid://101774616593808", offset = Vector2.new(1, 153) }
                uy = Vector2.new
                Oy[25] = 153
                py = { id = "rbxassetid://101774616593808", offset = uy(305, 305) }
                E = Vector2.new
                Oy[19] = 1
                A = { id = "rbxassetid://101774616593808", offset = E(1, 305) }
                sy = Vector2.new
                Oy[3] = 457
                uy = { id = "rbxassetid://101774616593808", offset = sy(457, 457) }
                E = { id = "rbxassetid://101774616593808", offset = Vector2.new(761, 305) }
                sy = { id = "rbxassetid://101774616593808", offset = Vector2.new(457, 457) }
                ry = { id = "rbxassetid://101774616593808", offset = Vector2.new(761, 153) }
                wy = { id = "rbxassetid://101774616593808", offset = Vector2.new(305, 761) }
                Ny = Vector2
                Oy[20] = "Vector2"
                Ny = Ny.new(305, 609)
                Oy[23] = 609
                zy = { id = "rbxassetid://101774616593808", offset = Ny }
                ey = { id = "rbxassetid://101774616593808", offset = Vector2.new(1, Oy[1]) }
                Oy[1] = Vector2
                Oy[2] = "new"
                Ly = Oy[1].new
                Oy[15] = 457
                Oy[2] = 153
                Oy[1] = Ly(Oy[2], Oy[3])
                ky = { id = "rbxassetid://101774616593808", offset = Oy[1] }
                Oy[3] = Vector2
                Oy[10] = "Vector2"
                Oy[4] = "new"
                Oy[8] = "Vector2"
                Oy[2] = Oy[3].new
                Oy[9] = 761
                Oy[4] = 609
                Oy[3] = Oy[2](Oy[4], Oy[5])
                Oy[1] = "offset"
                Oy[24] = "Vector2"
                cy = { id = "rbxassetid://101774616593808", offset = Oy[3] }
                Oy[21] = 1
                Oy[1] = "id"
                Oy[2] = "rbxassetid://101774616593808"
                Oy[5] = Vector2
                Oy[6] = "new"
                Oy[4] = Oy[5].new
                Oy[3] = "offset"
                Oy[6] = 609
                Oy[17] = 761
                Oy[5] = Oy[4](Oy[6], Oy[7])
                Ly = { id = Oy[2], offset = Oy[5] }
                Oy[5] = "offset"
                Oy[1] = "dough"
                Oy[4] = "rbxassetid://101774616593808"
                Oy[7] = Vector2
                Oy[3] = "id"
                Oy[8] = "new"
                Oy[6] = Oy[7].new
                Oy[8] = 1
                Oy[7] = Oy[6](Oy[8], Oy[9])
                Oy[2] = { id = Oy[4], offset = Oy[7] }
                Oy[7] = "offset"
                Oy[9] = Vector2
                Oy[5] = "id"
                Oy[3] = "venom"
                Oy[10] = "new"
                Oy[8] = Oy[9].new
                Oy[14] = "Vector2"
                Oy[6] = "rbxassetid://101774616593808"
                Oy[10] = 609
                Oy[9] = Oy[8](Oy[10], Oy[11])
                Oy[4] = { id = Oy[6], offset = Oy[9] }
                Oy[9] = "offset"
                Oy[11] = Vector2
                Oy[5] = "gas"
                Oy[8] = "rbxassetid://101774616593808"
                Oy[7] = "id"
                Oy[12] = "new"
                Oy[10] = Oy[11].new
                Oy[12] = 153
                Oy[11] = Oy[10](Oy[12], Oy[13])
                Oy[6] = { id = Oy[8], offset = Oy[11] }
                Oy[13] = Vector2
                Oy[10] = "rbxassetid://101774616593808"
                Oy[7] = "spirit"
                Oy[14] = "new"
                Oy[12] = Oy[13].new
                Oy[9] = "id"
                Oy[14] = 609
                Oy[11] = "offset"
                Oy[13] = Oy[12](Oy[14], Oy[15])
                Oy[8] = { id = Oy[10], offset = Oy[13] }
                Oy[12] = "rbxassetid://101774616593808"
                Oy[11] = "id"
                Oy[16] = "Vector2"
                Oy[13] = "offset"
                Oy[15] = Vector2
                Oy[16] = "new"
                Oy[9] = "control"
                Oy[14] = Oy[15].new
                Oy[16] = 1
                Oy[15] = Oy[14](Oy[16], Oy[17])
                Oy[10] = { id = Oy[12], offset = Oy[15] }
                Oy[11] = "east"
                Oy[13] = "id"
                Oy[15] = "offset"
                Oy[17] = Vector2
                Oy[18] = "new"
                Oy[14] = "rbxassetid://101774616593808"
                Oy[16] = Oy[17].new
                Oy[18] = 153
                Oy[17] = Oy[16](Oy[18], Oy[19])
                Oy[16] = "rbxassetid://101774616593808"
                Oy[12] = { id = Oy[14], offset = Oy[17] }
                Oy[15] = "id"
                Oy[17] = "offset"
                Oy[19] = Vector2
                Oy[13] = "west"
                Oy[20] = "new"
                Oy[18] = Oy[19].new
                Oy[20] = 305
                Oy[19] = Oy[18](Oy[20], Oy[21])
                Oy[14] = { id = Oy[16], offset = Oy[19] }
                Oy[21] = Vector2
                Oy[22] = "new"
                Oy[17] = "id"
                Oy[20] = Oy[21].new
                Oy[18] = "rbxassetid://101774616593808"
                Oy[22] = 761
                Oy[15] = "yeti"
                Oy[19] = "offset"
                Oy[21] = Oy[20](Oy[22], Oy[23])
                Oy[23] = Vector2
                Oy[16] = { id = Oy[18], offset = Oy[21] }
                Oy[21] = "offset"
                Oy[20] = "rbxassetid://101774616593808"
                Oy[17] = "kitsune"
                Oy[19] = "id"
                Oy[24] = "new"
                Oy[22] = Oy[23].new
                Oy[24] = 305
                Oy[23] = Oy[22](Oy[24], Oy[25])
                Oy[18] = { id = Oy[20], offset = Oy[23] }
                __st_tmp = { dark = a, eagle = g, diamond = D, light = P, rubber = m, ghost = R, magma = v, quake = f, buddha = H, love = py, creation = A, spider = uy, sound = E, phoenix = sy, lightning = ry, pain = wy, mammoth = zy, blizzard = ey, gravity = ky, trex = cy, shadow = Ly, dough = Oy[2], venom = Oy[4], gas = Oy[6], spirit = Oy[8], control = Oy[10], east = Oy[12], west = Oy[14], yeti = Oy[16], kitsune = Oy[18] }
                a = { nil }
                a[1] = __st_tmp
                P = { nil }
                V = { nil }
                X = { nil }
                g = { nil }
                Q = { nil }
                X[1] = {}
                D = { nil }
                __st_tmp = _F[155]({})
                g[1] = __st_tmp
                __st_tmp = _F[156]({ X, C, Y, N, g, k })
                m = { nil }
                t = { nil }
                V[1] = __st_tmp
                __st_tmp = _F[157]({})
                D[1] = __st_tmp
                __st_tmp = _F[158]({ N, C })
                t[1] = __st_tmp
                __st_tmp = _F[159]({ k })
                P[1] = __st_tmp
                __st_tmp = _F[160]({ a })
                v = l.GetChildren
                Q[1] = __st_tmp
                __st_tmp = _F[161]({ __up[1], X, t, P, D, __up[3], Q, g, C, V })
                m[1] = __st_tmp
                __st_tmp = y[1].Button1Down
                M = _F[162]({ y, C, __up[4], m })
                __st_tmp:Connect(M)
                __st_tmp = ipairs
                n = { v(l) }
                v = { __st_tmp(table.unpack(n)) }
                M = v[2]
                n = v[1]
                R = v[3]
                while true do
                    R, q = n(M, R)
                    if not R then
                        break
                    end
                    __st_tmp = ipairs
                    i = { q:GetDescendants() }
                    py = { __st_tmp(table.unpack(i)) }
                    H = py[3]
                    f = py[1]
                    F = py[2]
                    while true do
                        H, py = f(F, H)
                        if not H then
                            break
                        end
                        if py:IsA("BasePart") then
                            py.CanCollide = true
                            py.CanTouch = true
                        end
                    end
                    __up[4][1]:AddTag(q, "VisualFruit")
                    q:SetAttribute("ItemId", 20)
                    q.ToolTip = "Blox Fruit"
                    q.Parent = workspace
                    f = CFrame.new
                    i = Z.Position
                    py = Vector3.new
                    h = math.random((-50), 50)
                    T = { math.random((-50), 50) }
                    H = i + py(h, 10, table.unpack(T))
                    F = { f(H) }
                    q:PivotTo(table.unpack(F))
                    V[1](q)
                end
                __st_tmp = game.DescendantRemoving
                R = _F[163]({ X })
                __st_tmp:Connect(R)
                __st_tmp = C[1].ChildAdded
                M = __st_tmp.Connect
                R = _F[164]({ __up[4], g })
                M(__st_tmp, R)
                __st_tmp = C[1].ChildRemoved
                R = _F[165]({ __up[4], N, g, V })
                __st_tmp:Connect(R)
                __st_tmp = N[1].ChildAdded
                R = _F[166]({ __up[4], g })
                __st_tmp:Connect(R)
                __st_tmp = N[1].ChildRemoved
                M = __st_tmp.Connect
                R = _F[167]({ __up[4], g, V, C })
                M(__st_tmp, R)
                return
            end
        end
    end
end

_F[66] = function(__up)
    return function(arg_1, arg_2)
        local C
        C = arg_1
        if not __up[1][1] then
            return
        else
            if C.KeyCode == Enum.KeyCode.Z then
                __up[2][1]()
            end
            if C.KeyCode == Enum.KeyCode.X then
                __up[3][1]()
            end
            if C.KeyCode == Enum.KeyCode.C then
                __up[4][1]()
            end
            return
        end
    end
end

_F[65] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, I, k
        C = arg_1
        if __up[1][1]:GetFocusedTextBox() then
            return
        elseif not __up[2][1] then
            return
        else
            if C.KeyCode == Enum.KeyCode.Z then
                __up[3][1]()
            end
            if C.KeyCode == Enum.KeyCode.X then
                __up[4][1]()
            end
            if C.KeyCode == Enum.KeyCode.C then
                __up[5][1]()
            end
            k = C.UserInputType == Enum.UserInputType.MouseButton1
            I = k
            if not k then
                I = C.UserInputType == Enum.UserInputType.Touch
            end
            if I then
                __up[6][1]()
            end
            return
        end
    end
end

_F[64] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        __up[1][1] = false
        __up[2][1]()
        if __up[3][1] then
            __up[3][1]:Stop()
            __up[3][1] = nil
        end
        if __up[4][1] then
            __up[4][1]:Stop()
            __up[4][1] = nil
        end
        if __up[5][1] then
            __up[5][1]:Stop()
            __up[5][1] = nil
        end
        __up[6][1]()
        __up[7][1]()
        __up[8][1] = true
        if __up[9][1] then
            __up[9][1]:Disconnect()
            __up[9][1] = nil
        end
        __up[10][1] = false
        __up[11][1].Value = false
        __up[12][1] = false
        __up[13][1].Value = false
        __up[14][1] = false
        __up[15][1].Value = false
    end
end

_F[63] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, I, N, Z, k, y
        __up[1][1] = true
        C = __up[2][1].Character
        if C then
            Z = C:FindFirstChild("Humanoid")
            if Z then
                N = Z:FindFirstChild("Animator")
                I = N
                if not N then
                    I = Instance.new("Animator", Z)
                end
                __up[3][1] = I
            end
        end
        __up[4][1]()
        __up[5][1]()
        k = __up[2][1]:GetMouse()
        if __up[6][1] then
            __up[6][1]:Disconnect()
        end
        y = _F[154]({ __up[7] })
        N = k.Button1Down:Connect(y)
        __up[6][1] = N
    end
end

_F[62] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local C, I, N, W, Y, Z, k, l, y
        C = not __up[1][1]
        I = C
        if not C then
            I = not __up[2][1]
        end
        if I then
            return
        else
            __up[2][1] = false
            __up[3][1].Value = false
            C = __up[4][1].Character
            if not C then
                return
            else
                Z = C:FindFirstChild("HumanoidRootPart")
                if not Z then
                    return
                else
                    __up[5][1]()
                    if __up[6][1] then
                        __up[6][1]:Stop()
                        __up[6][1] = nil
                    end
                    __up[7][1]()
                    N = __up[8][1](Z, 120)
                    k = { nil }
                    k[1] = N
                    if (#k[1]) > 0 then
                        __up[9][1](__up[10][1].Execute, false)
                        y = Instance.new("BoolValue")
                        N = { nil }
                        N[1] = y
                        N[1].Name = "atLeastOneVictim"
                        N[1].Value = true
                        N[1].Parent = Z
                        W = task
                        Y = _F[150]({ N })
                        W.delay(10, Y)
                        __up[11][1]:Play("Angel C-Release", Z.Position, nil, .75, 1)
                        __up[11][1]:Play("Angel C- Time Stop", Z.Position, nil, .7, 1.2)
                        __up[11][1]:Play("Angel C- Time Ball Break", Z.Position, nil, .65, 1)
                        y = task.delay
                        Y = _F[151]({ k, __up[11] })
                        y(2.5, Y)
                        __up[12][1]({ Root = Z, Holding = nil, Victims = k[1], Scale = 1.5, Character = C, player = __up[4][1], HoldDuration = 3 })
                        y = task.delay
                        Y = _F[152]({ __up[1], __up[13], __up[14], __up[2], __up[15] })
                        y(.5, Y)
                    else
                        y = __up[9][1](__up[16][1], false)
                        __up[6][1] = y
                        if __up[6][1] then
                            N = __up[6][1].Stopped
                            l = _F[153]({ __up[1], __up[13], __up[14], __up[2], __up[15] })
                            N:Connect(l)
                        end
                        __up[12][1]({ Root = Z, Holding = nil, Victims = nil, Scale = 1, Character = C, player = __up[4][1], HoldDuration = 0 })
                    end
                    return
                end
            end
        end
    end
end

_F[61] = function(__up)
    return function()
        local C, I, N, W, X, Y, Z, __st_tmp, a, g, l, y
        C = not __up[1][1]
        I = C
        if not C then
            I = __up[2][1]
        end
        if I then
            return
        else
            C = __up[3][1].Character
            if not C then
                return
            else
                Z = { nil }
                __st_tmp = C:FindFirstChild("HumanoidRootPart")
                Z[1] = __st_tmp
                if not Z[1] then
                    return
                else
                    __up[4][1]()
                    __up[2][1] = true
                    __up[5][1].Value = true
                    __up[6][1]()
                    if __up[7][1] then
                        __up[7][1]:Stop()
                        __up[7][1] = nil
                    end
                    if __up[8][1] then
                        __up[8][1]:Stop()
                        __up[8][1] = nil
                    end
                    y = __up[9][1](__up[10][1], false)
                    __up[8][1] = y
                    N = table.insert
                    l = __up[11][1]
                    Y = __up[12][1]
                    g = Z[1].Position + Vector3.new(0, 160, 0)
                    a = { Y:Play("Angel C- Angel Flames", g, nil, .65, 1.5) }
                    N(l, table.unpack(a))
                    N = table.insert
                    l = __up[11][1]
                    a = { __up[12][1]:Play("Angel C- Circle Hold", Z[1].Position, nil, .7, 1) }
                    N(l, table.unpack(a))
                    task.wait(.5)
                    l = __up[2][1]
                    N = l
                    if l then
                        N = __up[1][1]
                    end
                    if N then
                        W = __up[9][1](__up[13][1], true)
                        __up[8][1] = W
                        N = table.insert
                        Y = __up[11][1]
                        X = { __up[12][1]:Play("Angel C- Arrow Fire", Z[1].Position, nil, .8, 1) }
                        N(Y, table.unpack(X))
                    end
                    N = task.spawn
                    Y = _F[149]({ __up[14], Z, __up[5] })
                    N(Y)
                    return
                end
            end
        end
    end
end

_F[60] = function(__up)
    return function()
        local C, I, N, V, W, X, Y, Z, k, l, y
        C = not __up[1][1]
        I = C
        if not C then
            I = not __up[2][1]
        end
        if I then
            return
        else
            __up[2][1] = false
            __up[3][1].Value = false
            C = __up[4][1].Character
            if not C then
                return
            else
                I = C:FindFirstChild("HumanoidRootPart")
                Z = { nil }
                Z[1] = I
                if not Z[1] then
                    return
                else
                    __up[5][1]()
                    __up[6][1](__up[7][1], false)
                    __up[8][1]:Play("Angel B- Attack", Z[1].Position, nil, .8, 1)
                    I = task.delay
                    y = _F[145]({ __up[8], Z })
                    I(.2, y)
                    k = task
                    y = _F[146]({ __up[8], Z })
                    k.delay(.5, y)
                    k = __up[9][1](Z[1], 120)
                    if (#k) > 0 then
                        l = { pairs(k) }
                        N = l[1]
                        W = l[3]
                        y = l[2]
                        while true do
                            W, Y = N(y, W)
                            if not W then
                                break
                            end
                            I = Y[1]:FindFirstChild("HumanoidRootPart")
                            X = { nil }
                            X[1] = I
                            if X[1] then
                                I = task.spawn
                                V = _F[148]({ __up[10], X })
                                I(V)
                            end
                        end
                    end
                    if __up[10][1] then
                        __up[10][1]({ hrp = Z[1], lastsFor = 2 })
                    end
                    if __up[11][1] then
                        __up[11][1]({ hrp = Z[1], lastsFor = 2 })
                    end
                    W = _F[147]({ __up[1], __up[12], __up[2], __up[13], __up[14] })
                    task.delay(.5, W)
                    return
                end
            end
        end
    end
end

_F[59] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local C, I, k, y
        C = not __up[1][1]
        I = C
        if not C then
            I = __up[2][1]
        end
        if I then
            return
        else
            C = { nil }
            C[1] = __up[3][1].Character
            if not C[1] then
                return
            elseif not C[1]:FindFirstChild("HumanoidRootPart") then
                return
            else
                __up[2][1] = true
                __up[4][1].Value = true
                __up[5][1]()
                if __up[6][1] then
                    __up[6][1]:Stop()
                    __up[6][1] = nil
                end
                __up[7][1](__up[8][1], true)
                k = task.spawn
                y = _F[144]({ __up[9], C, __up[4] })
                k(y)
                return
            end
        end
    end
end

_F[58] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local C, D, I, N, P, Q, R, V, W, X, Y, Z, a, g, k, l
        local m, t, v
        C = not __up[1][1]
        I = C
        if not C then
            I = not __up[2][1]
        end
        if I then
            return
        else
            __up[2][1] = false
            __up[3][1].Value = false
            C = __up[4][1].Character
            if not C then
                return
            else
                I = C:FindFirstChild("HumanoidRootPart")
                Z = { nil }
                Z[1] = I
                if not Z[1] then
                    return
                else
                    k = __up[5][1](Z[1])
                    N = { nil }
                    N[1] = k
                    __up[6][1]()
                    __up[7][1](__up[8][1].Execute, false)
                    __up[9][1]:Play("Angel A- Angel Release", Z[1].Position, nil, .75, 1)
                    __up[9][1]:Play("Angel A- Angel Release_2", Z[1].Position, nil, .7, 1.2)
                    Y = "CFrame"
                    I = task.delay
                    Q = "ExplosionPos"
                    W = _F[140]({ __up[9], N, Z })
                    I(.3, W)
                    k = task
                    W = _F[141]({ __up[9], Z })
                    k.delay(.5, W)
                    I = __up[10][1]
                    l = Z[1]
                    W = "Root"
                    a = Z[1].CFrame * CFrame.new(0, 0, (-5))
                    P = true
                    t = "Hakai"
                    V = "Holding"
                    X = "EnemyRoot"
                    D = nil
                    g = N[1]
                    v = N[1]
                    R = v
                    if v then
                        R = N[1].Position
                    end
                    m = R
                    if not R then
                        m = Z[1].Position + (Z[1].CFrame.LookVector * 10)
                    end
                    I({[W] = l, [Y] = a, [X] = g, [V] = D, [t] = P, [Q] = m })
                    k = task
                    W = _F[142]({ __up[1], __up[2], __up[11], __up[12], __up[7], __up[8] })
                    k.delay(.3, W)
                    I = task.delay
                    W = _F[143]({ __up[1], __up[2], __up[11], __up[12], __up[13] })
                    I(.8, W)
                    return
                end
            end
        end
    end
end

_F[57] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, I, Z, __st_tmp, k, y
        C = not __up[1][1]
        I = C
        if not C then
            I = __up[2][1]
        end
        if I then
            return
        else
            C = __up[3][1].Character
            if not C then
                return
            else
                Z = { nil }
                __st_tmp = C:FindFirstChild("HumanoidRootPart")
                Z[1] = __st_tmp
                if not Z[1] then
                    return
                else
                    __up[2][1] = true
                    __up[4][1].Value = true
                    __up[5][1]()
                    if __up[6][1] then
                        __up[6][1]:Stop()
                        __up[6][1] = nil
                    end
                    __up[7][1](__up[8][1].Z, false)
                    __up[9][1]:Play("Angel A- Angel Hold", Z[1].Position, nil, .8, 1)
                    k = task.spawn
                    y = _F[138]({ __up[2], __up[1], __up[3], __up[10], __up[4] })
                    k(y)
                    k = task.spawn
                    y = _F[139]({ __up[2], __up[1], __up[7], __up[8], __up[9], Z })
                    k(y)
                    return
                end
            end
        end
    end
end

_F[56] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, D, I, W, Y, Z, a, g, l, y
        C = not __up[1][1]
        I = C
        if not C then
            I = not __up[2][1]
        end
        if I then
            return
        else
            C = __up[3][1].Character
            if not C then
                return
            else
                Z = C:FindFirstChild("HumanoidRootPart")
                if not Z then
                    return
                else
                    if __up[4][1] then
                        task.cancel(__up[4][1])
                        __up[4][1] = nil
                    end
                    __up[5][1] = __up[5][1] + 1
                    if __up[5][1] > 4 then
                        __up[5][1] = 1
                    end
                    __up[6][1]()
                    __up[2][1] = false
                    if __up[7][1] then
                        __up[7][1]:Stop()
                    end
                    W = __up[8][1](__up[9][1][__up[5][1]], false)
                    __up[7][1] = W
                    __up[10][1]({ hrp = Z, index = __up[5][1] })
                    if __up[7][1] then
                        y = __up[7][1].Stopped
                        l = y.Connect
                        Y = _F[137]({ __up[7], __up[2], __up[1], __up[11], __up[12], __up[13], __up[14], __up[15] })
                        l(y, Y)
                    else
                        __up[2][1] = true
                        a = __up[1][1]
                        l = a
                        if a then
                            g = not __up[11][1]
                            a = g
                            if g then
                                D = not __up[12][1]
                                g = D
                                if D then
                                    g = not __up[13][1]
                                end
                                a = g
                            end
                            l = a
                        end
                        if l then
                            __up[14][1]()
                        end
                        __up[15][1]()
                    end
                    return
                end
            end
        end
    end
end

_F[55] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        if __up[1][1] then
            __up[2][1]()
        end
    end
end

_F[54] = function(__up)
    return function(arg_1)
        if __up[1][1] then
            __up[1][1]:Stop()
            __up[1][1] = nil
        end
    end
end

_F[53] = function(__up)
    return function(arg_1)
        local C, __st_tmp
        C = __up[1][1]()
        if not C then
            return
        else
            if __up[2][1] then
                __up[2][1]:Stop()
            end
            __st_tmp = C:LoadAnimation(__up[3][1])
            __up[2][1] = __st_tmp
            __up[2][1]:Play()
            __up[2][1].Looped = true
            return
        end
    end
end

_F[52] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, N, Z, __st_tmp, k
        C = arg_1
        Z = arg_2
        k = __up[1][1]()
        if not k then
            return nil
        else
            if __up[2][1] then
                __up[2][1]:Stop()
            end
            N = Instance.new("Animation")
            N.AnimationId = "rbxassetid://" .. C
            __st_tmp = k:LoadAnimation(N)
            __up[2][1] = __st_tmp
            __up[2][1]:Play()
            if Z then
                __up[2][1].Looped = true
            end
            return __up[2][1]
        end
    end
end

_F[51] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, I, Z, k
        C = not __up[1][1]
        I = C
        if not C then
            I = not __up[1][1].Parent
        end
        if I then
            C = __up[2][1].Character
            I = C
            if C then
                I = C:FindFirstChildOfClass("Humanoid")
            end
            Z = I
            if Z then
                k = Z:FindFirstChild("Animator")
                I = k
                if not k then
                    I = Instance.new("Animator", Z)
                end
                __up[1][1] = I
            end
        end
        return __up[1][1]
    end
end

_F[50] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local I, Z
        if __up[1][1] then
            task.cancel(__up[1][1])
        end
        Z = _F[136]({ __up[2], __up[1] })
        I = task.delay(1.5, Z)
        __up[1][1] = I
    end
end

_F[49] = function(__up)
    return function(arg_1)
        __up[1][1] = 0
        if __up[2][1] then
            task.cancel(__up[2][1])
            __up[2][1] = nil
        end
    end
end

_F[48] = function(__up)
    return function(arg_1)
        local C, I, N, Z, k, y
        N = { pairs(__up[1][1]) }
        I = N[1]
        C = N[2]
        k = I
        Z = N[3]
        while true do
            Z, y = k(C, Z)
            if not Z then
                break
            end
            if y then
                y:Stop()
            end
        end
        __up[1][1] = {}
    end
end

_F[47] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, D, N, P, V, W, X, Y, Z, __st_tmp, a, g, k, l, y
        Z = arg_2
        k = {}
        C = arg_1
        N = workspace:FindFirstChild("Enemies")
        if not N then
            return k
        else
            __st_tmp = pairs
            l = { N:GetChildren() }
            Y = { __st_tmp(table.unpack(l)) }
            y = Y[2]
            W = Y[3]
            l = Y[1]
            while true do
                W, a = l(y, W)
                if not W then
                    break
                end
                g = a:IsA("Model")
                X = g
                if g then
                    X = a ~= __up[1][1].Character
                end
                if X then
                    X = a:FindFirstChildOfClass("Humanoid")
                    V = X
                    g = a:FindFirstChild("HumanoidRootPart")
                    if X then
                        P = X.Health > 0
                        D = P
                        if P then
                            D = g
                        end
                        V = D
                    end
                    if V then
                        if (g.Position - C.Position).Magnitude < Z then
                            table.insert(k, { a, g.Position })
                        end
                    end
                end
            end
            return k
        end
    end
end

_F[46] = function(__up)
    return function(arg_1, arg_2)
        local C, D, N, V, W, X, Y, Z, __st_tmp, a, g, k, l, t, y
        C = arg_1
        Z = workspace:FindFirstChild("Enemies")
        if not Z then
            return nil
        else
            k = nil
            N = math.huge
            __st_tmp = pairs
            l = { Z:GetChildren() }
            Y = { __st_tmp(table.unpack(l)) }
            W = Y[3]
            l = Y[1]
            y = Y[2]
            while true do
                W, a = l(y, W)
                if not W then
                    break
                end
                g = a:IsA("Model")
                X = g
                if g then
                    X = a ~= __up[1][1].Character
                end
                if X then
                    X = a:FindFirstChild("HumanoidRootPart")
                    V = X
                    g = a:FindFirstChildOfClass("Humanoid")
                    if X then
                        D = g
                        if g then
                            D = g.Health > 0
                        end
                        V = D
                    end
                    if V then
                        V =(X.Position - C.Position).Magnitude
                        t = V < N
                        D = t
                        if t then
                            D = V < 80
                        end
                        if D then
                            N = V
                            k = X
                        end
                    end
                end
            end
            return k
        end
    end
end

_F[45] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5, arg_6, arg_7)
        local C
        C = arg_1
        if not __up[1][1] then
            return
        else
            if C.KeyCode == Enum.KeyCode.Z then
                __up[2][1]()
            end
            if C.KeyCode == Enum.KeyCode.X then
                __up[3][1]()
            end
            if C.KeyCode == Enum.KeyCode.C then
                __up[4][1]()
            end
            return
        end
    end
end

_F[44] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, I, k
        C = arg_1
        if __up[1][1]:GetFocusedTextBox() then
            return
        elseif not __up[2][1] then
            return
        else
            if C.KeyCode == Enum.KeyCode.Z then
                __up[3][1]()
            end
            if C.KeyCode == Enum.KeyCode.X then
                __up[4][1]()
            end
            if C.KeyCode == Enum.KeyCode.C then
                __up[5][1]()
            end
            k = C.UserInputType == Enum.UserInputType.MouseButton1
            I = k
            if not k then
                I = C.UserInputType == Enum.UserInputType.Touch
            end
            if I then
                __up[6][1]()
            end
            return
        end
    end
end

_F[43] = function(__up)
    return function()
        __up[1][1] = false
        __up[2][1]()
        if __up[3][1] then
            __up[3][1]:Stop()
            __up[3][1] = nil
        end
        if __up[4][1] then
            __up[4][1]:Stop()
            __up[4][1] = nil
        end
        if __up[5][1] then
            __up[5][1]:Stop()
            __up[5][1] = nil
        end
        __up[6][1]()
        __up[7][1]()
        __up[8][1] = true
        if __up[9][1] then
            __up[9][1]:Disconnect()
            __up[9][1] = nil
        end
        __up[10][1] = false
        __up[11][1].Value = false
        __up[12][1] = false
        __up[13][1].Value = false
        __up[14][1] = false
        __up[15][1].Value = false
    end
end

_F[42] = function(__up)
    return function()
        local C, I, N, Z, k, y
        __up[1][1] = true
        C = __up[2][1].Character
        if C then
            Z = C:FindFirstChild("Humanoid")
            if Z then
                N = Z:FindFirstChild("Animator")
                I = N
                if not N then
                    I = Instance.new("Animator", Z)
                end
                __up[3][1] = I
            end
        end
        __up[4][1]()
        __up[5][1]()
        k = __up[2][1]:GetMouse()
        if __up[6][1] then
            __up[6][1]:Disconnect()
        end
        y = _F[135]({ __up[7] })
        N = k.Button1Down:Connect(y)
        __up[6][1] = N
    end
end

_F[41] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local C, I, N, Y, Z, k, l, y
        C = not __up[1][1]
        I = C
        if not C then
            I = not __up[2][1]
        end
        if I then
            return
        else
            __up[2][1] = false
            __up[3][1].Value = false
            C = __up[4][1].Character
            if not C then
                return
            else
                Z = C:FindFirstChild("HumanoidRootPart")
                if not Z then
                    return
                else
                    __up[5][1]()
                    if __up[6][1] then
                        __up[6][1]:Stop()
                        __up[6][1] = nil
                    end
                    __up[7][1]()
                    N = __up[8][1](Z, 120)
                    k = { nil }
                    k[1] = N
                    if (#k[1]) > 0 then
                        __up[9][1](__up[10][1].Execute, false)
                        y = Instance.new("BoolValue")
                        N = { nil }
                        N[1] = y
                        N[1].Name = "atLeastOneVictim"
                        Y = _F[131]({ N })
                        N[1].Value = true
                        N[1].Parent = Z
                        task.delay(10, Y)
                        __up[11][1]:Play("Angel C-Release", Z.Position, nil, .75, 1)
                        __up[11][1]:Play("Angel C- Time Stop", Z.Position, nil, .7, 1.2)
                        __up[11][1]:Play("Angel C- Time Ball Break", Z.Position, nil, .65, 1)
                        y = task.delay
                        Y = _F[132]({ k, __up[11] })
                        y(2.5, Y)
                        y = __up[12][1]
                        l = { Root = Z, Holding = nil, Victims = k[1], Scale = 1.5, Character = C, player = __up[4][1], HoldDuration = 3 }
                        Y = _F[133]({ __up[1], __up[13], __up[14], __up[2], __up[15] })
                        y(l)
                        task.delay(.5, Y)
                    else
                        y = __up[9][1](__up[16][1], false)
                        __up[6][1] = y
                        if __up[6][1] then
                            N = __up[6][1].Stopped
                            l = _F[134]({ __up[1], __up[13], __up[14], __up[2], __up[15] })
                            N:Connect(l)
                        end
                        __up[12][1]({ Root = Z, Holding = nil, Victims = nil, Scale = 1, Character = C, player = __up[4][1], HoldDuration = 0 })
                    end
                    return
                end
            end
        end
    end
end

_F[40] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, I, N, W, X, Y, Z, __st_tmp, a, g, l, y
        C = not __up[1][1]
        I = C
        if not C then
            I = __up[2][1]
        end
        if I then
            return
        else
            C = __up[3][1].Character
            if not C then
                return
            else
                Z = { nil }
                __st_tmp = C:FindFirstChild("HumanoidRootPart")
                Z[1] = __st_tmp
                if not Z[1] then
                    return
                else
                    __up[4][1]()
                    __up[2][1] = true
                    __up[5][1].Value = true
                    __up[6][1]()
                    if __up[7][1] then
                        __up[7][1]:Stop()
                        __up[7][1] = nil
                    end
                    if __up[8][1] then
                        __up[8][1]:Stop()
                        __up[8][1] = nil
                    end
                    y = __up[9][1](__up[10][1], false)
                    __up[8][1] = y
                    N = table.insert
                    l = __up[11][1]
                    Y = __up[12][1]
                    g = Z[1].Position + Vector3.new(0, 160, 0)
                    a = { Y:Play("Angel C- Angel Flames", g, nil, .65, 1.5) }
                    N(l, table.unpack(a))
                    N = table.insert
                    l = __up[11][1]
                    a = { __up[12][1]:Play("Angel C- Circle Hold", Z[1].Position, nil, .7, 1) }
                    N(l, table.unpack(a))
                    task.wait(.5)
                    l = __up[2][1]
                    N = l
                    if l then
                        N = __up[1][1]
                    end
                    if N then
                        W = __up[9][1](__up[13][1], true)
                        __up[8][1] = W
                        N = table.insert
                        Y = __up[11][1]
                        X = { __up[12][1]:Play("Angel C- Arrow Fire", Z[1].Position, nil, .8, 1) }
                        N(Y, table.unpack(X))
                    end
                    N = task.spawn
                    Y = _F[130]({ __up[14], Z, __up[5] })
                    N(Y)
                    return
                end
            end
        end
    end
end

_F[39] = function(__up)
    return function()
        local C, I, N, V, W, X, Y, Z, k, l, y
        C = not __up[1][1]
        I = C
        if not C then
            I = not __up[2][1]
        end
        if I then
            return
        else
            __up[2][1] = false
            __up[3][1].Value = false
            C = __up[4][1].Character
            if not C then
                return
            else
                I = C:FindFirstChild("HumanoidRootPart")
                Z = { nil }
                Z[1] = I
                if not Z[1] then
                    return
                else
                    __up[5][1]()
                    __up[6][1](__up[7][1], false)
                    __up[8][1]:Play("Angel B- Attack", Z[1].Position, nil, .8, 1)
                    I = task.delay
                    y = _F[126]({ __up[8], Z })
                    I(.2, y)
                    y = _F[127]({ __up[8], Z })
                    task.delay(.5, y)
                    k = __up[9][1](Z[1], 120)
                    if (#k) > 0 then
                        l = { pairs(k) }
                        N = l[1]
                        W = l[3]
                        y = l[2]
                        while true do
                            W, Y = N(y, W)
                            if not W then
                                break
                            end
                            I = Y[1]:FindFirstChild("HumanoidRootPart")
                            X = { nil }
                            X[1] = I
                            if X[1] then
                                I = task.spawn
                                V = _F[129]({ __up[10], X })
                                I(V)
                            end
                        end
                    end
                    if __up[10][1] then
                        __up[10][1]({ hrp = Z[1], lastsFor = 2 })
                    end
                    if __up[11][1] then
                        __up[11][1]({ hrp = Z[1], lastsFor = 2 })
                    end
                    I = task.delay
                    W = _F[128]({ __up[1], __up[12], __up[2], __up[13], __up[14] })
                    I(.5, W)
                    return
                end
            end
        end
    end
end

_F[38] = function(__up)
    return function(arg_1)
        local C, I, k, y
        C = not __up[1][1]
        I = C
        if not C then
            I = __up[2][1]
        end
        if I then
            return
        else
            C = { nil }
            C[1] = __up[3][1].Character
            if not C[1] then
                return
            elseif not C[1]:FindFirstChild("HumanoidRootPart") then
                return
            else
                __up[2][1] = true
                __up[4][1].Value = true
                __up[5][1]()
                if __up[6][1] then
                    __up[6][1]:Stop()
                    __up[6][1] = nil
                end
                __up[7][1](__up[8][1], true)
                k = task.spawn
                y = _F[125]({ __up[9], C, __up[4] })
                k(y)
                return
            end
        end
    end
end

_F[37] = function(__up)
    return function(arg_1, arg_2)
        local C, D, I, N, P, Q, R, V, W, X, Y, Z, a, g, k, l
        local m, t, v
        C = not __up[1][1]
        I = C
        if not C then
            I = not __up[2][1]
        end
        if I then
            return
        else
            __up[2][1] = false
            __up[3][1].Value = false
            C = __up[4][1].Character
            if not C then
                return
            else
                I = C:FindFirstChild("HumanoidRootPart")
                Z = { nil }
                Z[1] = I
                if not Z[1] then
                    return
                else
                    k = __up[5][1](Z[1])
                    N = { nil }
                    N[1] = k
                    __up[6][1]()
                    __up[7][1](__up[8][1].Execute, false)
                    __up[9][1]:Play("Angel A- Angel Release", Z[1].Position, nil, .75, 1)
                    __up[9][1]:Play("Angel A- Angel Release_2", Z[1].Position, nil, .7, 1.2)
                    I = task.delay
                    W = _F[121]({ __up[9], N, Z })
                    I(.3, W)
                    k = task
                    W = _F[122]({ __up[9], Z })
                    k.delay(.5, W)
                    Y = "CFrame"
                    W = "Root"
                    I = __up[10][1]
                    l = Z[1]
                    Q = "ExplosionPos"
                    a = Z[1].CFrame * CFrame.new(0, 0, (-5))
                    X = "EnemyRoot"
                    V = "Holding"
                    t = "Hakai"
                    g = N[1]
                    v = N[1]
                    R = v
                    P = true
                    D = nil
                    if v then
                        R = N[1].Position
                    end
                    m = R
                    if not R then
                        m = Z[1].Position + (Z[1].CFrame.LookVector * 10)
                    end
                    I({[W] = l, [Y] = a, [X] = g, [V] = D, [t] = P, [Q] = m })
                    I = task.delay
                    W = _F[123]({ __up[1], __up[2], __up[11], __up[12], __up[7], __up[8] })
                    I(.3, W)
                    k = task
                    W = _F[124]({ __up[1], __up[2], __up[11], __up[12], __up[13] })
                    k.delay(.8, W)
                    return
                end
            end
        end
    end
end

_F[36] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local C, I, Z, __st_tmp, k, y
        C = not __up[1][1]
        I = C
        if not C then
            I = __up[2][1]
        end
        if I then
            return
        else
            C = __up[3][1].Character
            if not C then
                return
            else
                __st_tmp = C:FindFirstChild("HumanoidRootPart")
                Z = { nil }
                Z[1] = __st_tmp
                if not Z[1] then
                    return
                else
                    __up[2][1] = true
                    __up[4][1].Value = true
                    __up[5][1]()
                    if __up[6][1] then
                        __up[6][1]:Stop()
                        __up[6][1] = nil
                    end
                    __up[7][1](__up[8][1].Z, false)
                    __up[9][1]:Play("Angel A- Angel Hold", Z[1].Position, nil, .8, 1)
                    k = task.spawn
                    y = _F[119]({ __up[2], __up[1], __up[3], __up[10], __up[4] })
                    k(y)
                    k = task.spawn
                    y = _F[120]({ __up[2], __up[1], __up[7], __up[8], __up[9], Z })
                    k(y)
                    return
                end
            end
        end
    end
end

_F[35] = function(__up)
    return function()
        if __up[1][1] then
            __up[2][1]()
        end
    end
end

_F[34] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, D, I, W, Y, Z, a, g, l, y
        C = not __up[1][1]
        I = C
        if not C then
            I = not __up[2][1]
        end
        if I then
            return
        else
            C = __up[3][1].Character
            if not C then
                return
            else
                Z = C:FindFirstChild("HumanoidRootPart")
                if not Z then
                    return
                else
                    if __up[4][1] then
                        task.cancel(__up[4][1])
                        __up[4][1] = nil
                    end
                    __up[5][1] = __up[5][1] + 1
                    if __up[5][1] > 4 then
                        __up[5][1] = 1
                    end
                    __up[6][1]()
                    __up[2][1] = false
                    if __up[7][1] then
                        __up[7][1]:Stop()
                    end
                    W = __up[8][1](__up[9][1][__up[5][1]], false)
                    __up[7][1] = W
                    __up[10][1]({ hrp = Z, index = __up[5][1] })
                    if __up[7][1] then
                        y = __up[7][1].Stopped
                        Y = _F[118]({ __up[7], __up[2], __up[1], __up[11], __up[12], __up[13], __up[14], __up[15] })
                        y:Connect(Y)
                    else
                        __up[2][1] = true
                        a = __up[1][1]
                        l = a
                        if a then
                            g = not __up[11][1]
                            a = g
                            if g then
                                D = not __up[12][1]
                                g = D
                                if D then
                                    g = not __up[13][1]
                                end
                                a = g
                            end
                            l = a
                        end
                        if l then
                            __up[14][1]()
                        end
                        __up[15][1]()
                    end
                    return
                end
            end
        end
    end
end

_F[33] = function(__up)
    return function(arg_1)
        if __up[1][1] then
            __up[1][1]:Stop()
            __up[1][1] = nil
        end
    end
end

_F[32] = function(__up)
    return function(arg_1)
        local C, __st_tmp
        C = __up[1][1]()
        if not C then
            return
        else
            if __up[2][1] then
                __up[2][1]:Stop()
            end
            __st_tmp = C:LoadAnimation(__up[3][1])
            __up[2][1] = __st_tmp
            __up[2][1]:Play()
            __up[2][1].Looped = true
            return
        end
    end
end

_F[31] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local C, N, Z, __st_tmp, k
        Z = arg_2
        k = __up[1][1]()
        C = arg_1
        if not k then
            return nil
        else
            if __up[2][1] then
                __up[2][1]:Stop()
            end
            N = Instance.new("Animation")
            N.AnimationId = "rbxassetid://" .. C
            __st_tmp = k:LoadAnimation(N)
            __up[2][1] = __st_tmp
            __up[2][1]:Play()
            if Z then
                __up[2][1].Looped = true
            end
            return __up[2][1]
        end
    end
end

_F[30] = function(__up)
    return function(arg_1)
        local C, I, Z, k
        C = not __up[1][1]
        I = C
        if not C then
            I = not __up[1][1].Parent
        end
        if I then
            C = __up[2][1].Character
            I = C
            if C then
                I = C:FindFirstChildOfClass("Humanoid")
            end
            Z = I
            if Z then
                k = Z:FindFirstChild("Animator")
                I = k
                if not k then
                    I = Instance.new("Animator", Z)
                end
                __up[1][1] = I
            end
        end
        return __up[1][1]
    end
end

_F[29] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local I, Z, __st_tmp
        if __up[1][1] then
            task.cancel(__up[1][1])
        end
        __st_tmp = task.delay
        Z = _F[117]({ __up[2], __up[1] })
        I = __st_tmp(1.5, Z)
        __up[1][1] = I
    end
end

_F[28] = function(__up)
    return function(arg_1, arg_2)
        __up[1][1] = 0
        if __up[2][1] then
            task.cancel(__up[2][1])
            __up[2][1] = nil
        end
    end
end

_F[27] = function(__up)
    return function()
        local C, N, Z, k, y
        N = { pairs(__up[1][1]) }
        k = N[1]
        Z = N[3]
        C = N[2]
        while true do
            Z, y = k(C, Z)
            if not Z then
                break
            end
            if y then
                y:Stop()
            end
        end
        __up[1][1] = {}
    end
end

_F[26] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local C, D, I, N, P, V, W, X, Y, Z, __st_tmp, a, g, k, l, y
        C = arg_1
        Z = arg_2
        k = {}
        N = workspace:FindFirstChild("Enemies")
        if not N then
            return k
        else
            __st_tmp = pairs
            l = { N:GetChildren() }
            Y = { __st_tmp(table.unpack(l)) }
            W = Y[3]
            I = Y[1]
            y = Y[2]
            l = I
            while true do
                W, a = l(y, W)
                if not W then
                    break
                end
                g = a:IsA("Model")
                X = g
                if g then
                    X = a ~= __up[1][1].Character
                end
                if X then
                    X = a:FindFirstChildOfClass("Humanoid")
                    V = X
                    g = a:FindFirstChild("HumanoidRootPart")
                    if X then
                        P = X.Health > 0
                        D = P
                        if P then
                            D = g
                        end
                        V = D
                    end
                    if V then
                        if (g.Position - C.Position).Magnitude < Z then
                            table.insert(k, { a, g.Position })
                        end
                    end
                end
            end
            return k
        end
    end
end

_F[25] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local C, D, N, V, W, X, Y, Z, __st_tmp, a, g, k, l, t, y
        C = arg_1
        Z = workspace:FindFirstChild("Enemies")
        if not Z then
            return nil
        else
            k = nil
            N = math.huge
            __st_tmp = pairs
            l = { Z:GetChildren() }
            Y = { __st_tmp(table.unpack(l)) }
            y = Y[2]
            W = Y[3]
            l = Y[1]
            while true do
                W, a = l(y, W)
                if not W then
                    break
                end
                g = a:IsA("Model")
                X = g
                if g then
                    X = a ~= __up[1][1].Character
                end
                if X then
                    X = a:FindFirstChild("HumanoidRootPart")
                    V = X
                    g = a:FindFirstChildOfClass("Humanoid")
                    if X then
                        D = g
                        if g then
                            D = g.Health > 0
                        end
                        V = D
                    end
                    if V then
                        V =(X.Position - C.Position).Magnitude
                        t = V < N
                        D = t
                        if t then
                            D = V < 80
                        end
                        if D then
                            k = X
                            N = V
                        end
                    end
                end
            end
            return k
        end
    end
end

_F[24] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local C, Z, __st_tmp
        C = arg_1
        if C.Name == "Triple Dark Blade" then
            Z = _F[114]({ __up[1], __up[2] })
            C.Activated:Connect(Z)
            __st_tmp = C.Equipped
            Z = _F[115]({ __up[1], __up[3], __up[4], __up[5] })
            __st_tmp:Connect(Z)
            Z = _F[116]({ __up[1], __up[3], __up[4] })
            C.Unequipped:Connect(Z)
        end
    end
end

_F[23] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5, arg_6, arg_7)
        local C, D, F, H, M, N, P, Q, R, V, W, X, Y, Z, a, b
        local f, g, i, k, l, m, n, py, q, t, v, y
        Z = arg_2
        C = arg_1
        W = { pairs({ "TDB_WEAR", "TDB_EQUIP" }) }
        N = W[3]
        y = W[1]
        k = W[2]
        while true do
            N, l = y(k, N)
            if not N then
                break
            end
            Y = C:FindFirstChild(l)
            if Y then
                Y:Destroy()
            end
        end
        y = __up[1][1]:FindFirstChild("TEST SWORD")
        k = y
        if not y then
            k = __up[2][1]
        end
        if not k then
            return
        else
            N =(Z and "TDB_EQUIP") or "TDB_WEAR"
            y = k:FindFirstChild(N)
            if not y then
                return
            else
                W = y:Clone()
                a = C.FindFirstChild
                W.Name = N
                a = a(C, "UpperTorso")
                l = a
                if not a then
                    l = C:FindFirstChild("Torso")
                end
                X = C:FindFirstChild("RightHand")
                Y = X
                if not X then
                    Y = C:FindFirstChild("Right Arm")
                end
                g = C:FindFirstChild("LeftHand")
                a = g
                if not g then
                    a = C:FindFirstChild("Left Arm")
                end
                X = C:FindFirstChild("Head")
                if Z then
                    V = "DarkBladeR"
                    m = Y
                    P = W:FindFirstChild("RightHand")
                    t = "dummy"
                    Q = "target"
                    if not Y then
                        m = l
                    end
                    R = a
                    D = {[t] = P, [Q] = m }
                    t = "DarkBladeL"
                    Q = "dummy"
                    m = W:FindFirstChild("LeftHand")
                    M = "target"
                    if not a then
                        R = l
                    end
                    P = {[Q] = m, [M] = R }
                    M = "dummy"
                    Q = "DarkBladeH"
                    v = X
                    R = W:FindFirstChild("Head")
                    n = "target"
                    if not X then
                        v = l
                    end
                    Q = { pairs({[V] = D, [t] = P, [Q] = {[M] = R, [n] = v } }) }
                    t = Q[2]
                    P = Q[3]
                    D = Q[1]
                    while true do
                        P, Q = D(t, P)
                        if not P then
                            break
                        end
                        M = { nil }
                        m = W:FindFirstChild(P)
                        M[1] = m
                        n = M[1]
                        m = n
                        if n then
                            m = M[1]:FindFirstChild("Handle", true)
                        end
                        v = M[1]
                        R = v
                        if v then
                            v = m
                            if m then
                                H = Q.dummy
                                f = H
                                if H then
                                    f = Q.target
                                end
                                v = f
                            end
                            R = v
                        end
                        if R then
                            q = {}
                            v =(Q.target.CFrame * Q.dummy.CFrame:ToObjectSpace(m.CFrame)) * m.CFrame:Inverse()
                            f = pairs
                            b = { M[1]:GetDescendants() }
                            py = { f(table.unpack(b)) }
                            H = py[2]
                            i = py[3]
                            F = py[1]
                            while true do
                                i, py = F(H, i)
                                if not i then
                                    break
                                end
                                if py:IsA("WeldConstraint") then
                                    py.Enabled = false
                                    table.insert(q, py)
                                    if py.Parent.Name == "Handle" then
                                        py.Part0 = Q.target
                                    end
                                end
                            end
                            f = pairs
                            b = { M[1]:GetDescendants() }
                            py = { f(table.unpack(b)) }
                            i = py[3]
                            H = py[2]
                            F = py[1]
                            while true do
                                i, py = F(H, i)
                                if not i then
                                    break
                                end
                                if py:IsA("BasePart") then
                                    py.CFrame = v * py.CFrame
                                end
                            end
                            py = { ipairs(q) }
                            H = py[2]
                            i = py[3]
                            F = py[1]
                            while true do
                                i, py = F(H, i)
                                if not i then
                                    break
                                end
                                py.Enabled = true
                            end
                            f = pcall
                            H = _F[113]({ M })
                            f(H)
                        end
                    end
                    m = { pairs({ "RightHand", "LeftHand", "Head", "UpperTorso" }) }
                    P = m[3]
                    t = m[2]
                    D = m[1]
                    while true do
                        P, Q = D(t, P)
                        if not P then
                            break
                        end
                        m = W:FindFirstChild(Q)
                        if m then
                            m:Destroy()
                        end
                    end
                else
                    g = W:FindFirstChild("UpperTorso")
                    V = g
                    if g then
                        V = l
                    end
                    if V then
                        m = { pairs({ "DarkBlade1", "DarkBlade2", "DarkBlade3" }) }
                        P = m[3]
                        t = m[2]
                        D = m[1]
                        while true do
                            P, Q = D(t, P)
                            if not P then
                                break
                            end
                            m = W:FindFirstChild(Q)
                            M = m
                            if m then
                                M = m:FindFirstChild("Handle", true)
                            end
                            R = m
                            if m then
                                R = M
                            end
                            if R then
                                q = {}
                                v =(l.CFrame * g.CFrame:ToObjectSpace(M.CFrame)) * M.CFrame:Inverse()
                                f = pairs
                                py = { m:GetDescendants() }
                                b = { f(table.unpack(py)) }
                                i = b[3]
                                H = b[2]
                                F = b[1]
                                while true do
                                    i, py = F(H, i)
                                    if not i then
                                        break
                                    end
                                    if py:IsA("WeldConstraint") then
                                        py.Enabled = false
                                        table.insert(q, py)
                                        if py.Parent.Name == "Handle" then
                                            py.Part0 = l
                                        end
                                    end
                                end
                                f = pairs
                                py = { m:GetDescendants() }
                                b = { f(table.unpack(py)) }
                                F = b[1]
                                H = b[2]
                                i = b[3]
                                while true do
                                    i, py = F(H, i)
                                    if not i then
                                        break
                                    end
                                    if py:IsA("BasePart") then
                                        py.CFrame = v * py.CFrame
                                    end
                                end
                                py = { ipairs(q) }
                                i = py[3]
                                F = py[1]
                                H = py[2]
                                while true do
                                    i, py = F(H, i)
                                    if not i then
                                        break
                                    end
                                    py.Enabled = true
                                end
                            end
                        end
                        g:Destroy()
                    end
                end
                W.Parent = C
                return W
            end
        end
    end
end

_F[22] = function(__up)
    return function(arg_1, arg_2)
        local C, I, k
        C = arg_1
        if __up[1][1].equipped then
            if C.KeyCode == Enum.KeyCode.Z then
                __up[2][1]()
            else
                k = C.KeyCode == Enum.KeyCode.X
                I = k
                if k then
                    I = __up[1][1].holdX
                end
                if I then
                    __up[3][1]()
                end
            end
        end
    end
end

_F[21] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, I, k
        C = arg_1
        if __up[1][1]:GetFocusedTextBox() then
            return
        else
            if __up[2][1].equipped then
                if C.KeyCode == Enum.KeyCode.Z then
                    __up[3][1]()
                elseif C.KeyCode == Enum.KeyCode.X then
                    __up[4][1]()
                else
                    k = C.UserInputType == Enum.UserInputType.MouseButton1
                    I = k
                    if not k then
                        I = C.UserInputType == Enum.UserInputType.Touch
                    end
                    if I then
                        __up[5][1]()
                    end
                end
            end
            return
        end
    end
end

_F[20] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local C, I, N, V, W, X, Y, Z, __st_tmp, g, k, l, y
        C = __up[1][1].equipped
        I = C
        if C then
            I = __up[1][1].holdX
        end
        if I then
            __up[1][1].holdX = false
            __up[1][1].holdXFlag.Value = false
            C = __up[2][1].Character
            I = C
            if C then
                I = __up[2][1].Character:FindFirstChild("HumanoidRootPart")
            end
            C = { nil }
            C[1] = I
            if C[1] then
                Z = { nil }
                Z[1] = C[1].Position
                N = { nil }
                k = C[1].CFrame.LookVector
                I = workspace:GetServerTimeNow()
                N[1] = I
                l = CFrame.new(Vector3.zero, k)
                W = CFrame.Angles
                g = math.rad((-35))
                I =(l * W(0, g, 0)).LookVector
                Y = CFrame.new(Vector3.zero, k)
                l = CFrame.Angles
                V = math.rad(35)
                y = { k, I, (Y * l(0, V, 0)).LookVector }
                Y = { ipairs(y) }
                W = Y[2]
                l = Y[3]
                Y = Y[1]
                while true do
                    l, X = Y(W, l)
                    if not l then
                        break
                    end
                    __st_tmp = { nil }
                    __st_tmp[1] = X
                    X = __st_tmp
                    __st_tmp = task.spawn
                    V = _F[112]({ __up[3], __up[2], C, Z, X, __up[4], N })
                    __st_tmp(V)
                end
                task.wait(.2)
                if __up[1][1].equipped then
                    __up[5][1]()
                end
            end
        end
    end
end

_F[19] = function(__up)
    return function(arg_1)
        local C, I, N, W, Z, __st_tmp, k, y
        C = __up[1][1].equipped
        I = C
        if C then
            I = not __up[1][1].holdX
        end
        if I then
            C = __up[2][1].Character
            I = C
            if C then
                I = __up[2][1].Character:FindFirstChild("HumanoidRootPart")
            end
            C = { nil }
            C[1] = I
            if C[1] then
                Z = __up[1][1].idleTrack
                I = Z
                if Z then
                    I = __up[1][1].idleTrack.IsPlaying
                end
                if I then
                    __up[1][1].idleTrack:Stop()
                    __up[1][1].idleTrack = nil
                end
                if __up[1][1].currentAnim then
                    __up[1][1].currentAnim:Stop()
                end
                __up[1][1].holdX = true
                __up[1][1].holdXFlag.Value = true
                Z = __up[2][1].Character:FindFirstChildOfClass("Humanoid")
                if Z then
                    k = Z:FindFirstChild("Animator")
                    I = k
                    if not k then
                        I = Instance.new("Animator", Z)
                    end
                    N = Instance.new("Animation")
                    N.AnimationId = "rbxassetid://101774616593808"
                    y = I:LoadAnimation(N)
                    y.Looped = false
                    y:Play()
                    __up[1][1].currentAnim = y
                    W = _F[111]({ __up[1], __up[3] })
                    y.Stopped:Connect(W)
                end
                __st_tmp = task.spawn
                k = _F[110]({ __up[4], __up[2], C, __up[1] })
                __st_tmp(k)
            end
        end
    end
end

_F[18] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        if __up[1][1].equipped then
            __up[1][1].holdZ = false
            __up[1][1].holdZFlag.Value = false
            __up[2][1]()
        end
    end
end

_F[17] = function(__up)
    return function(arg_1)
        local C, I, N, W, Z, k, y
        C = __up[1][1].equipped
        I = C
        if C then
            I = not __up[1][1].holdZ
        end
        if I then
            C = __up[2][1].Character
            I = C
            if C then
                I = __up[2][1].Character:FindFirstChild("HumanoidRootPart")
            end
            C = I
            if C then
                Z = __up[1][1].idleTrack
                I = Z
                if Z then
                    I = __up[1][1].idleTrack.IsPlaying
                end
                if I then
                    __up[1][1].idleTrack:Stop()
                    __up[1][1].idleTrack = nil
                end
                if __up[1][1].currentAnim then
                    __up[1][1].currentAnim:Stop()
                end
                __up[1][1].holdZ = true
                __up[1][1].holdZFlag.Value = true
                Z = __up[2][1].Character:FindFirstChildOfClass("Humanoid")
                if Z then
                    k = Z:FindFirstChild("Animator")
                    I = k
                    if not k then
                        I = Instance.new("Animator", Z)
                    end
                    N = Instance.new("Animation")
                    N.AnimationId = "rbxassetid://101774616593808"
                    y = I:LoadAnimation(N)
                    y.Looped = false
                    y:Play()
                    __up[1][1].currentAnim = y
                    W = _F[109]({ __up[1], __up[3] })
                    y.Stopped:Connect(W)
                end
                __up[4][1]({ player = __up[2][1], hrp = C, startSlicesPosition = C.Position, endSlicesPosition =(C.Position + (C.CFrame.LookVector * 60)), duration = 1 })
            end
        end
    end
end

_F[16] = function(__up)
    return function()
        local C, I, N, Z, __st_tmp, k
        C = __up[1][1].equipped
        I = C
        if C then
            k = __up[1][1].canM1
            C = k
            if k then
                C =(tick() - __up[1][1].lastAttack) >= __up[1][1].m1CD
            end
            I = C
        end
        if I then
            __up[1][1].canM1 = false
            __st_tmp = __up[1][1]
            Z = tick()
            __st_tmp.lastAttack = Z
            C = __up[1][1].idleTrack
            I = C
            if C then
                I = __up[1][1].idleTrack.IsPlaying
            end
            if I then
                __up[1][1].idleTrack:Stop()
                __up[1][1].idleTrack = nil
            end
            C = __up[1][1].currentAnim
            I = C
            if C then
                I = __up[1][1].currentAnim.IsPlaying
            end
            if I then
                __up[1][1].currentAnim:Stop(0)
            end
            C = __up[2][1].Character
            I = C
            if C then
                I = __up[2][1].Character:FindFirstChildOfClass("Humanoid")
            end
            C = I
            if C then
                Z = C:FindFirstChild("Animator")
                I = Z
                if not Z then
                    I = Instance.new("Animator", C)
                end
                k = Instance.new("Animation")
                k.AnimationId = "rbxassetid://" .. __up[3][1][__up[1][1].comboStep]
                N = I:LoadAnimation(k)
                N.Looped = false
                N:Play()
                __up[1][1].currentAnim = N
            end
            __up[1][1].comboStep =(__up[1][1].comboStep % 4) + 1
            if __up[1][1].resetTimer then
                __up[1][1].resetTimer:Disconnect()
            end
            __st_tmp = __up[1][1]
            Z = __up[4][1].Stepped
            N = _F[107]({ __up[1] })
            k = Z:Connect(N)
            __st_tmp.resetTimer = k
            __st_tmp = task.delay
            Z = __up[1][1].m1CD
            k = _F[108]({ __up[1], __up[5] })
            __st_tmp(Z, k)
        end
    end
end

_F[15] = function(__up)
    return function(arg_1)
        local C, I, N, Z, k
        if __up[1][1].equipped then
            C = __up[2][1].Character
            I = C
            if C then
                I = __up[2][1].Character:FindFirstChildOfClass("Humanoid")
            end
            C = I
            if C then
                Z = C:FindFirstChild("Animator")
                I = Z
                if not Z then
                    I = Instance.new("Animator", C)
                end
                Z = I
                N = __up[1][1].idleTrack
                I = N
                if N then
                    I = __up[1][1].idleTrack.IsPlaying
                end
                if not I then
                    k = __up[1][1].currentAnim
                    I = k
                    if k then
                        I = __up[1][1].currentAnim.IsPlaying
                    end
                    if I then
                        __up[1][1].currentAnim:Stop()
                    end
                    k = Instance.new("Animation")
                    k.AnimationId = "rbxassetid://" .. __up[3][1]
                    N = Z:LoadAnimation(k)
                    N.Looped = true
                    N:Play()
                    __up[1][1].idleTrack = N
                end
            end
        end
    end
end

_F[14] = function(__up)
    return function()
        setthreadidentity(__up[1][1])
    end
end

_F[13] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        return table.unpack({ game:GetObjects(__up[1][1]) })
    end
end

_F[12] = function(__up)
    return function(arg_1, arg_2, arg_3)
        local I
        I = getthreadidentity()
        __up[1][1] = I
        setthreadidentity(8)
    end
end

_F[11] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local C, I, N, W, X, Y, Z, __st_tmp, a, g, k, l
        Z = arg_2
        k = not Z
        C = arg_1
        I = k
        if not k then
            I = type(Z) ~= "string"
        end
        if I then
            warn("[Visuals] SummonIsland requires a valid island name string.")
            return
        else
            __up[1][1].new("<Color=Purple>Sở Tân Điếu: Summon Access<Color=/>"):Display()
            k = 1200
            N = { heavendimension = { id = "112019130454374", name = "Heaven Dimension" }, pakistandimension = { id = "114643395007104", name = "Pakistan Dimension" }, redlegionhideout = { id = "92464509449341", name = "Red Legion Hideout" }, ripfamilyarena = { id = "126583730809783", name = "Rip Family Arena" }, pocketdimension = { id = "140099625700765", name = "Pocket Dimension" }, ripfamilyhideout = { id = "130904141033359", name = "Rip Family Hideout" } }
            if not C.SpawnedIslands then
                C.SpawnedIslands = {}
            end
            W = N[string.lower(Z):gsub("[%s_%-]", "")]
            if not W then
                __st_tmp = warn
                l = "[Visuals] Island not found for: " .. tostring(Z)
                __st_tmp(l)
                return
            else
                l = W.name
                Y = C.SpawnedIslands[l]
                I = Y
                if Y then
                    I = C.SpawnedIslands[l].Parent
                end
                if I then
                    return C.SpawnedIslands[l]
                else
                    X = { __up[2][1](("rbxassetid://" .. W.id)) }
                    a = X[1]
                    Y = X[2]
                    X = not a
                    I = X
                    if not X then
                        I = not a[1]
                    end
                    if I then
                        warn(("[Visuals] Failed to load island model for " .. (l .. (" (ID: " .. (W.id .. "):")))), Y)
                        return
                    else
                        X = a[1]
                        X.Parent = workspace
                        I = CFrame.new
                        __st_tmp = X.PivotTo
                        g = { I(0, k, 0) }
                        __st_tmp(X, table.unpack(g))
                        C.SpawnedIslands[l] = X
                        return X
                    end
                end
            end
        end
    end
end

_F[10] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5)
        local I, N, W, Y, Z, __st_tmp, a, k, l, y
        k = { nil }
        __up[1][1].new("<Color=Purple>Sở Tân Điếu: Gifted you Rouge Fruit<Color=/>"):Display()
        Z = { nil }
        Z[1] = false
        k[1] = false
        __st_tmp = require
        N = { __up[2][1]:WaitForChild("Effect"):WaitForChild("Container"):WaitForChild("Buddy"):WaitForChild("X") }
        I = __st_tmp(table.unpack(N))
        N = { nil }
        y = { nil }
        __st_tmp = _F[101]({ __up[3] })
        N[1] = I
        W = { nil }
        y[1] = __st_tmp
        __st_tmp = _F[102]({ k, Z, y, N })
        W[1] = __st_tmp
        __st_tmp = __up[4][1].InputBegan
        l = _F[103]({ __up[4], k, W })
        __st_tmp:Connect(l)
        Y = __up[3][1].Backpack:FindFirstChild("Rogue-Rogue")
        I = Y
        if not Y then
            a = __up[3][1].Character
            l = a
            if a then
                l = __up[3][1].Character:FindFirstChild("Rogue-Rogue")
            end
            I = l
        end
        l = I
        if l then
            l:Destroy()
        end
        Y = Instance.new("Tool")
        Y.Name = "Rogue-Rogue"
        Y.RequiresHandle = false
        Y:SetAttribute("ItemId", 1165)
        Y.ToolTip = "Blox Fruit"
        __st_tmp = Y.Activated
        I = __st_tmp.Connect
        a = _F[104]({ k, W })
        I(__st_tmp, a)
        a = _F[105]({ k })
        Y.Equipped:Connect(a)
        __st_tmp = Y.Unequipped
        a = _F[106]({ k, Z })
        __st_tmp:Connect(a)
        Y.Parent = __up[3][1].Backpack
    end
end

_F[9] = function(__up)
    return function(arg_1)
        local I, N, W, X, Y, Z, __st_tmp, a, k, l, y
        k = { nil }
        __up[1][1].new("<Color=Purple>Sở Tân Điếu: Gifted you Black Nuke<Color=/>"):Display()
        Z = { nil }
        Z[1] = false
        k[1] = false
        __st_tmp = require
        y = { __up[2][1]:WaitForChild("Effect"):WaitForChild("Container"):WaitForChild("FastLightning2") }
        N = { nil }
        I = __st_tmp(table.unpack(y))
        N[1] = I
        __st_tmp = require
        W = { __up[2][1]:WaitForChild("Effect"):WaitForChild("Container"):WaitForChild("Nuke") }
        y = { nil }
        I = __st_tmp(table.unpack(W))
        __st_tmp = _F[95]({ __up[3] })
        y[1] = I
        W = { nil }
        W[1] = __st_tmp
        __st_tmp = _F[96]({ k, Z, W, N, y })
        l = { nil }
        l[1] = __st_tmp
        __st_tmp = __up[4][1].InputBegan
        Y = _F[97]({ __up[4], k, l })
        __st_tmp:Connect(Y)
        a = __up[3][1].Backpack:FindFirstChild("Black Nuke")
        I = a
        if not a then
            X = __up[3][1].Character
            Y = X
            if X then
                Y = __up[3][1].Character:FindFirstChild("Black Nuke")
            end
            I = Y
        end
        Y = I
        if Y then
            Y:Destroy()
        end
        a = Instance.new("Tool")
        a.Name = "Black Nuke"
        a.RequiresHandle = false
        a:SetAttribute("ItemId", 1164)
        X = _F[98]({ k, l })
        a.ToolTip = "Tool"
        a.Activated:Connect(X)
        X = _F[99]({ k })
        a.Equipped:Connect(X)
        X = _F[100]({ k, Z })
        a.Unequipped:Connect(X)
        a.Parent = __up[3][1].Backpack
    end
end

_F[8] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local I, N, W, X, Y, Z, __st_tmp, a, g, k, l, y
        __up[1][1].new("<Color=Purple>Sở Tân Điếu: Gifted you Black Blast<Color=/>"):Display()
        I = require(__up[2][1].Effect.Container.Yoru2.SlashV3)
        Z = { nil }
        Z[1] = I
        l = { nil }
        W = { nil }
        I = require(__up[2][1].Effect.Container.Yoru2.InitialSlash)
        N = { nil }
        k = { nil }
        k[1] = I
        N[1] = false
        y = { nil }
        y[1] = false
        W[1] = false
        __st_tmp = _F[87]({ __up[3] })
        Y = { nil }
        a = { nil }
        l[1] = __st_tmp
        __st_tmp = _F[88]({})
        Y[1] = __st_tmp
        __st_tmp = _F[89]({ y, N, W, l, Y, k, __up[3], Z })
        a[1] = __st_tmp
        __st_tmp = __up[4][1].InputBegan
        X = _F[90]({ __up[4], y, a })
        __st_tmp:Connect(X)
        __st_tmp = __up[4][1].TouchTap
        X = _F[91]({ __up[4], y, a })
        __st_tmp:Connect(X)
        X = Instance.new("Tool")
        X.Name = "Black Blast"
        X.RequiresHandle = false
        X:SetAttribute("ItemId", 1166)
        X.ToolTip = "Tool"
        __st_tmp = X.Activated
        g = _F[92]({ y, a })
        __st_tmp:Connect(g)
        g = _F[93]({ y, W })
        X.Equipped:Connect(g)
        g = _F[94]({ y, N, W })
        X.Unequipped:Connect(g)
        X.Parent = __up[3][1].Backpack
    end
end

_F[7] = function(__up)
    return function(arg_1)
        local I, N, W, Z, __st_tmp, k, l, y
        __up[1][1].new("<Color=Purple>Sở Tân Điếu: Gifted you Tensei<Color=/>"):Display()
        Z = __up[2][1].Effect.Container.tensei.orb.Part
        if not Z:FindFirstChild("sfx") then
            k = Instance.new("Sound")
            k.Name = "sfx"
            k.SoundId = "rbxassetid://101774616593808"
            k.Parent = Z
        end
        I = require(__up[2][1].Effect.Container.tensei)
        k = { nil }
        k[1] = I
        N = Instance.new("Tool")
        N.Name = "tensei"
        N.RequiresHandle = false
        N.CanBeDropped = false
        N:SetAttribute("ItemId", 1183)
        N.ToolTip = "Tool"
        N.Parent = __up[3][1].Backpack
        y = { nil }
        I = __up[3][1]:GetMouse()
        W = { nil }
        y[1] = I
        l = _F[84]({ W })
        W[1] = false
        N.Equipped:Connect(l)
        l = _F[85]({ W })
        N.Unequipped:Connect(l)
        __st_tmp = N.Activated
        I = __st_tmp.Connect
        l = _F[86]({ W, __up[3], y, k })
        I(__st_tmp, l)
    end
end

_F[6] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local D, I, M, N, P, Q, R, V, W, X, Y, Z, __st_tmp, a, g, k
        local l, m, n, t, v, y
        y = { nil }
        __up[1][1].new("<Color=Purple>Sở Tân Điếu: Gifted you All Kamui<Color=/>"):Display()
        a = { nil }
        X = { nil }
        I = game:GetService("Lighting")
        __st_tmp = _F[68]({})
        N = { nil }
        k = { nil }
        Y = { nil }
        Z = { nil }
        Z[1] = I
        k[1] = __st_tmp
        __st_tmp = _F[69]({})
        N[1] = __st_tmp
        __st_tmp = _F[70]({})
        l = { nil }
        W = { nil }
        y[1] = __st_tmp
        __st_tmp = _F[71]({})
        W[1] = __st_tmp
        __st_tmp = _F[72]({ Z })
        l[1] = __st_tmp
        __st_tmp = _F[73]({ l, Z })
        Y[1] = __st_tmp
        __st_tmp = _F[74]({ __up[2] })
        a[1] = __st_tmp
        __st_tmp = _F[75]({ __up[3] })
        X[1] = __st_tmp
        V = { nil }
        g = { nil }
        D = { nil }
        g[1] = {["rip kamui"] = 1191, ["arena kamui"] = 1235, ["heaven kamui"] = 1236, ["pakistan kamui"] = 1173, kamui = 1173 }
        __st_tmp = _F[76]({ g, __up[2] })
        V[1] = __st_tmp
        __st_tmp = _F[77]({ __up[2], N, __up[4], Y, W, l, y })
        D[1] = __st_tmp
        t = _F[78]({ k, X, a, V, D })
        P = _F[79]({ k, X, a, V, D })
        Q = _F[80]({ k, X, a, V, D })
        m = _F[81]({ k, X, a, V, D })
        M = _F[82]({ k, X, a, V, D })
        R = { nil }
        R[1] = { "pakistan kamui", "arena kamui", "heaven kamui", "rip kamui", "kamui" }
        n = _F[83]({ R })
        n(__up[2][1].Backpack)
        v = __up[2][1].Character
        if v then
            n(v)
        end
        t()
        P()
        Q()
        m()
        M()
    end
end

_F[5] = function(__up)
    return function(arg_1, arg_2)
        local Z, __st_tmp
        __up[1][1].new("<Color=Purple>Sở Tân Điếu: Rain Fruits<Color=/>"):Display()
        __st_tmp = task.spawn
        Z = _F[67]({ __up[2], __up[3], __up[1], __up[4] })
        __st_tmp(Z)
    end
end

_F[4] = function(__up)
    return function(arg_1)
        local Oy = {}
        local A, Cy, D, E, F, Gy, H, I, Iy, Ly, M, N, Ny, P, Q, R
        local T, V, W, X, Y, Z, Zy, __st_tmp, a, b, cy, ey, f, g, h, i
        local k, ky, l, m, n, oy, py, q, ry, sy, t, uy, v, wy, xy, y
        local yy, zy
        __up[1][1].new("<Color=Purple>Sở Tân Điếu: Gifted you Celestial Art<Color=/>"):Display()
        I = require
        N = { __up[2][1]:WaitForChild("Util") }
        k = { nil }
        Z = I(table.unpack(N))
        N = { nil }
        __st_tmp = Z.Sound
        Z = { nil }
        Z[1] = __st_tmp
        __st_tmp = _F[46]({ __up[3] })
        k[1] = __st_tmp
        __st_tmp = _F[47]({ __up[3] })
        N[1] = __st_tmp
        I = require(__up[2][1].Effect.Container.Angel2.M1)
        y = { nil }
        y[1] = I
        h = { nil }
        I = require(__up[2][1].Effect.Container.Angel2.Z)
        W = { nil }
        W[1] = I
        I = require(__up[2][1].Effect.Container.Angel2.XCharge)
        l = { nil }
        b = { nil }
        l[1] = I
        I = require(__up[2][1].Effect.Container.Angel2.XCharChains)
        Y = { nil }
        H = { nil }
        Y[1] = I
        E = { nil }
        I = require(__up[2][1].Effect.Container.Angel2.XCameraChains)
        a = { nil }
        a[1] = I
        t = { nil }
        I = require(__up[2][1].Effect.Container.Angel2.C)
        D = { nil }
        X = { nil }
        g = { nil }
        X[1] = I
        V = { nil }
        g[1] = 0
        V[1] = true
        D[1] = nil
        t[1] = false
        P = { nil }
        P[1] = nil
        Q = { nil }
        Q[1] = { 18699539486, 18699541378, 18699542775, 18699545564 }
        m = { nil }
        M = { nil }
        R = { nil }
        m[1] = { Z = 18637207623, Charge = 18686496907, Execute = 18637209873, Grab = 18637217215 }
        M[1] = 18686500373
        v = { nil }
        R[1] = 18686502223
        f = { nil }
        i = { nil }
        n = { nil }
        n[1] = 18637214138
        v[1] = 18637218777
        F = { nil }
        q = { nil }
        q[1] = nil
        f[1] = nil
        F[1] = nil
        H[1] = nil
        i[1] = false
        I = Instance.new("BoolValue")
        T = { nil }
        py = { nil }
        py[1] = I
        b[1] = false
        I = Instance.new("BoolValue")
        A = { nil }
        A[1] = I
        h[1] = false
        I = Instance.new("BoolValue")
        uy = { nil }
        __st_tmp = {}
        uy[1] = I
        T[1] = __st_tmp
        E[1] = nil
        I = Instance.new("Animation")
        oy = { nil }
        oy[1] = I
        oy[1].AnimationId = "rbxassetid://101774616593808"
        xy = __up[3][1].Backpack:FindFirstChild("Celestial Art")
        I = xy
        if not xy then
            ry = __up[3][1].Character
            sy = ry
            if ry then
                sy = __up[3][1].Character:FindFirstChild("Celestial Art")
            end
            I = sy
        end
        sy = I
        if sy then
            sy:Destroy()
        end
        yy = { nil }
        Oy[1] = { nil }
        Ly = { nil }
        Zy = { nil }
        xy = Instance.new("Tool")
        xy.Name = "Celestial Art"
        xy.RequiresHandle = false
        xy:SetAttribute("ItemId", 603)
        xy.ToolTip = "Melee"
        Cy = { nil }
        Iy = { nil }
        xy.TextureId = "rbxassetid://101774616593808"
        cy = { nil }
        ry = { nil }
        wy = { nil }
        xy.Parent = __up[3][1].Backpack
        __st_tmp = _F[48]({ T })
        ey = { nil }
        Gy = { nil }
        zy = { nil }
        ry[1] = __st_tmp
        __st_tmp = _F[49]({ g, D })
        Gy[1] = __st_tmp
        __st_tmp = _F[50]({ D, g })
        wy[1] = __st_tmp
        __st_tmp = _F[51]({ H, __up[3] })
        Iy[1] = __st_tmp
        __st_tmp = _F[52]({ Iy, q })
        ky = { nil }
        zy[1] = __st_tmp
        __st_tmp = _F[53]({ Iy, E, oy })
        Cy[1] = __st_tmp
        Ny = { nil }
        __st_tmp = _F[54]({ E })
        ey[1] = __st_tmp
        Oy[2] = _F[55]({ t, Zy })
        __st_tmp = _F[56]({ t, V, __up[3], D, g, ey, f, zy, Q, y, i, b, h, Cy, wy })
        Zy[1] = __st_tmp
        __st_tmp = _F[57]({ t, i, __up[3], py, ey, f, zy, m, Z, W })
        ky[1] = __st_tmp
        __st_tmp = _F[58]({ t, i, py, __up[3], k, ey, zy, m, Z, W, b, h, Cy })
        Ny[1] = __st_tmp
        __st_tmp = _F[59]({ t, b, __up[3], A, ey, f, zy, M, l })
        cy[1] = __st_tmp
        __st_tmp = _F[60]({ t, b, A, __up[3], ey, zy, R, Z, N, Y, a, i, h, Cy })
        yy[1] = __st_tmp
        __st_tmp = _F[61]({ t, h, __up[3], ry, uy, ey, f, F, zy, v, T, Z, n, X })
        Ly[1] = __st_tmp
        __st_tmp = _F[62]({ t, h, uy, __up[3], ey, F, ry, N, zy, m, Z, X, i, b, Cy, v })
        Oy[1][1] = __st_tmp
        xy.Activated:Connect(Oy[2])
        Oy[2] = _F[63]({ t, __up[3], H, Cy, Gy, P, Zy })
        xy.Equipped:Connect(Oy[2])
        __st_tmp = xy.Unequipped
        Oy[2] = _F[64]({ t, ey, q, f, F, ry, Gy, V, P, i, py, b, A, h, uy })
        __st_tmp:Connect(Oy[2])
        I = __up[4][1]
        Oy[2] = "InputBegan"
        __st_tmp = I.InputBegan
        I = __st_tmp.Connect
        Oy[2] = _F[65]({ __up[4], t, ky, cy, Ly, Zy })
        I(__st_tmp, Oy[2])
        I = __up[4][1]
        Oy[2] = "InputEnded"
        __st_tmp = I.InputEnded
        Oy[2] = _F[66]({ t, Ny, yy, Oy[1] })
        __st_tmp:Connect(Oy[2])
    end
end

_F[3] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4)
        local Oy = {}
        local A, Cy, D, E, F, Gy, H, I, Iy, Ly, M, N, Ny, P, Q, R
        local T, V, W, X, Y, Z, Zy, __st_tmp, a, b, cy, ey, f, g, h, i
        local k, ky, l, m, n, oy, py, q, ry, sy, t, uy, v, wy, xy, y
        local yy, zy
        __up[1][1].new("<Color=Purple>Sở Tân Điếu: Gifted you Divine Art<Color=/>"):Display()
        I = require
        N = { __up[2][1]:WaitForChild("Util") }
        k = { nil }
        __st_tmp = I(table.unpack(N)).Sound
        N = { nil }
        F = { nil }
        Z = { nil }
        Z[1] = __st_tmp
        __st_tmp = _F[25]({ __up[3] })
        k[1] = __st_tmp
        __st_tmp = _F[26]({ __up[3] })
        N[1] = __st_tmp
        i = { nil }
        I = require(__up[2][1].Effect.Container.Angel.M1)
        y = { nil }
        y[1] = I
        I = require(__up[2][1].Effect.Container.Angel.Z)
        W = { nil }
        W[1] = I
        H = { nil }
        I = require(__up[2][1].Effect.Container.Angel.XCharge)
        l = { nil }
        l[1] = I
        I = require(__up[2][1].Effect.Container.Angel.XCharChains)
        Y = { nil }
        Y[1] = I
        I = require(__up[2][1].Effect.Container.Angel.XCameraChains)
        a = { nil }
        a[1] = I
        h = { nil }
        D = { nil }
        V = { nil }
        t = { nil }
        I = require(__up[2][1].Effect.Container.Angel.C)
        X = { nil }
        X[1] = I
        g = { nil }
        g[1] = 0
        V[1] = true
        D[1] = nil
        t[1] = false
        P = { nil }
        P[1] = nil
        Q = { nil }
        Q[1] = { 18699539486, 18699541378, 18699542775, 18699545564 }
        R = { nil }
        E = { nil }
        m = { nil }
        m[1] = { Z = 18637207623, Charge = 18686496907, Execute = 18637209873, Grab = 18637217215 }
        n = { nil }
        b = { nil }
        M = { nil }
        M[1] = 18686500373
        R[1] = 18686502223
        v = { nil }
        q = { nil }
        n[1] = 18637214138
        f = { nil }
        v[1] = 18637218777
        q[1] = nil
        f[1] = nil
        F[1] = nil
        H[1] = nil
        i[1] = false
        I = Instance.new("BoolValue")
        py = { nil }
        T = { nil }
        py[1] = I
        b[1] = false
        I = Instance.new("BoolValue")
        A = { nil }
        A[1] = I
        h[1] = false
        I = Instance.new("BoolValue")
        __st_tmp = {}
        uy = { nil }
        uy[1] = I
        T[1] = __st_tmp
        E[1] = nil
        I = Instance.new("Animation")
        oy = { nil }
        oy[1] = I
        oy[1].AnimationId = "rbxassetid://101774616593808"
        xy = __up[3][1].Backpack:FindFirstChild("Divine Art")
        I = xy
        if not xy then
            ry = __up[3][1].Character
            sy = ry
            if ry then
                sy = __up[3][1].Character:FindFirstChild("Divine Art")
            end
            I = sy
        end
        sy = I
        if sy then
            sy:Destroy()
        end
        xy = Instance.new("Tool")
        ey = { nil }
        xy.Name = "Divine Art"
        Iy = { nil }
        Oy[1] = { nil }
        cy = { nil }
        xy.RequiresHandle = false
        xy:SetAttribute("ItemId", 1262)
        wy = { nil }
        zy = { nil }
        xy.ToolTip = "Melee"
        ky = { nil }
        xy.TextureId = "rbxassetid://101774616593808"
        xy.Parent = __up[3][1].Backpack
        __st_tmp = _F[27]({ T })
        ry = { nil }
        Gy = { nil }
        ry[1] = __st_tmp
        Zy = { nil }
        __st_tmp = _F[28]({ g, D })
        Gy[1] = __st_tmp
        Ny = { nil }
        __st_tmp = _F[29]({ D, g })
        wy[1] = __st_tmp
        __st_tmp = _F[30]({ H, __up[3] })
        Cy = { nil }
        Iy[1] = __st_tmp
        __st_tmp = _F[31]({ Iy, q })
        zy[1] = __st_tmp
        __st_tmp = _F[32]({ Iy, E, oy })
        Cy[1] = __st_tmp
        __st_tmp = _F[33]({ E })
        ey[1] = __st_tmp
        __st_tmp = _F[34]({ t, V, __up[3], D, g, ey, f, zy, Q, y, i, b, h, Cy, wy })
        Oy[2] = _F[35]({ t, Zy })
        Ly = { nil }
        Zy[1] = __st_tmp
        yy = { nil }
        __st_tmp = _F[36]({ t, i, __up[3], py, ey, f, zy, m, Z, W })
        ky[1] = __st_tmp
        __st_tmp = _F[37]({ t, i, py, __up[3], k, ey, zy, m, Z, W, b, h, Cy })
        Ny[1] = __st_tmp
        __st_tmp = _F[38]({ t, b, __up[3], A, ey, f, zy, M, l })
        cy[1] = __st_tmp
        __st_tmp = _F[39]({ t, b, A, __up[3], ey, zy, R, Z, N, Y, a, i, h, Cy })
        yy[1] = __st_tmp
        __st_tmp = _F[40]({ t, h, __up[3], ry, uy, ey, f, F, zy, v, T, Z, n, X })
        Ly[1] = __st_tmp
        __st_tmp = _F[41]({ t, h, uy, __up[3], ey, F, ry, N, zy, m, Z, X, i, b, Cy, v })
        Oy[1][1] = __st_tmp
        xy.Activated:Connect(Oy[2])
        Oy[2] = _F[42]({ t, __up[3], H, Cy, Gy, P, Zy })
        xy.Equipped:Connect(Oy[2])
        Oy[2] = _F[43]({ t, ey, q, f, F, ry, Gy, V, P, i, py, b, A, h, uy })
        xy.Unequipped:Connect(Oy[2])
        I = __up[4][1]
        Oy[2] = "InputBegan"
        __st_tmp = I.InputBegan
        I = __st_tmp.Connect
        Oy[2] = _F[44]({ __up[4], t, ky, cy, Ly, Zy })
        I(__st_tmp, Oy[2])
        I = __up[4][1]
        Oy[2] = "InputEnded"
        __st_tmp = I.InputEnded
        Oy[2] = _F[45]({ t, Ny, yy, Oy[1] })
        __st_tmp:Connect(Oy[2])
    end
end

_F[2] = function(__up)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5, arg_6)
        local D, F, H, I, M, N, P, Q, R, V, W, X, Y, Z, __st_tmp, a
        local f, g, k, l, m, n, q, t, v, y
        __up[1][1].new("<Color=Purple>Sở Tân Điếu: Gifted you Triple Darkblade<Color=/>"):Display()
        I = require(__up[2][1].Effect.Container.Yoru2.SphereSlicesV2)
        Z = { nil }
        Z[1] = I
        I = require(__up[2][1].Effect.Container.WeaponReworks.DarkBladeHeld)
        k = { nil }
        k[1] = I
        I = require(__up[2][1].Effect.Container.Yoru2.SlashV2)
        N = { nil }
        N[1] = I
        I = require(__up[2][1].Effect.Container.Yoru2.InitialSlash)
        y = { nil }
        y[1] = I
        if not __up[2][1]:FindFirstChild("TEST SWORD") then
            W = __up[3][1]("rbxassetid://101774616593808")
            I = W
            if W then
                I = W[1]
            end
            l = I
            if l then
                l.Name = "TEST SWORD"
                l.Parent = __up[2][1]
            end
        end
        W = { nil }
        W[1] = { 9897433972, 9897434364, 9897435270, 9897435626 }
        l = { nil }
        l[1] = "10432912847"
        I = __up[2][1]:FindFirstChild("TEST SWORD")
        Y = { nil }
        Y[1] = I
        __st_tmp = { comboStep = 1, lastAttack = 0, resetTimer = nil, equipped = false, canM1 = true, m1CD = .5, holdZ = false, holdX = false, currentAnim = nil, idleTrack = nil, holdZFlag = Instance.new("BoolValue"), holdXFlag = Instance.new("BoolValue") }
        D = { nil }
        X = { nil }
        a = { nil }
        V = { nil }
        a[1] = __st_tmp
        __st_tmp = _F[15]({ a, __up[4], l })
        t = { nil }
        g = { nil }
        X[1] = __st_tmp
        __st_tmp = _F[16]({ a, __up[4], W, __up[5], X })
        g[1] = __st_tmp
        __st_tmp = _F[17]({ a, __up[4], X, Z })
        V[1] = __st_tmp
        __st_tmp = _F[18]({ a, X })
        D[1] = __st_tmp
        P = { nil }
        __st_tmp = _F[19]({ a, __up[4], X, k })
        t[1] = __st_tmp
        __st_tmp = _F[20]({ a, __up[4], y, N, X })
        P[1] = __st_tmp
        __st_tmp = __up[6][1].InputBegan
        Q = _F[21]({ __up[6], a, V, t, g })
        __st_tmp:Connect(Q)
        __st_tmp = __up[6][1].InputEnded
        Q = _F[22]({ a, D, P })
        __st_tmp:Connect(Q)
        __st_tmp = _F[23]({ __up[2], Y })
        Q = { nil }
        Q[1] = __st_tmp
        m = _F[24]({ a, g, __up[4], Q, X })
        R = __up[4][1].Backpack:FindFirstChild("Triple Dark Blade")
        I = R
        if not R then
            n = __up[4][1].Character
            M = n
            if n then
                M = __up[4][1].Character:FindFirstChild("Triple Dark Blade")
            end
            I = M
        end
        M = I
        if M then
            M:Destroy()
        end
        R = Instance.new("Tool")
        R.Name = "Triple Dark Blade"
        R.RequiresHandle = false
        R:SetAttribute("ItemId", 1190)
        R.ToolTip = "Sword"
        R.Parent = __up[4][1].Backpack
        m(R)
        n = __up[4][1].Character
        I = n
        if not n then
            I = __up[4][1].CharacterAdded:Wait()
        end
        Q[1](I, false)
        __st_tmp = pairs
        F = { __up[4][1].Backpack:GetChildren() }
        f = { __st_tmp(table.unpack(F)) }
        I = f[1]
        v = f[2]
        q = f[3]
        f = I
        while true do
            q, H = f(v, q)
            if not q then
                break
            end
            m(H)
        end
        __up[4][1].Backpack.ChildAdded:Connect(m)
    end
end

_F[1] = function(_)
    return function(arg_1, arg_2, arg_3, arg_4, arg_5, arg_6)
        local C, I, N, Z, __st_tmp, k, y
        C = { nil }
        C[1] = arg_1
        Z = { nil }
        Z[1] = nil
        k = getthreadidentity
        I = k
        if k then
            I = setthreadidentity
        end
        if I then
            k = _F[12]({ Z })
            pcall(k)
        end
        N = _F[13]({ C })
        y = { pcall(N) }
        k = y[2]
        I = y[1]
        y = Z[1]
        N = I
        I = y
        if y then
            I = setthreadidentity
        end
        if I then
            __st_tmp = pcall
            y = _F[14]({ Z })
            __st_tmp(y)
        end
        I = N
        if N then
            y = k
            if k then
                y =(#k) > 0
            end
            I = y
        end
        if I then
            return k
        else
            return nil, k
        end
    end
end

local function main(...)
    local _args = { ... }
    local D, N, P, W, X, Y, Z, a, g, k, l, n, q, y
    W = not game
    N = W
    if W then
        Y = game.GetService
        W = Y
        if Y then
            W = game:GetService("RunService")
        end
        N = W
    end
    Z = N
    if not N then
        W = game.ClassName ~= "DataModel"
        N = W
        if not W then
            X = typeof
            Y = X
            if X then
                Y = typeof(game.Players) ~= "Instance"
            end
            W = Y
            if not Y then
                g = getmetatable
                a = g
                if g then
                    D = setmetatable
                    g = D
                    if D then
                        P = type
                        D = P
                        if P then
                            n = pcall
                            P = n
                            if n then
                                q = rawget
                                n = q
                                if q then
                                    n = rawset
                                end
                                P = n
                            end
                            D = P
                        end
                        g = D
                    end
                    a = g
                end
                W = not a
            end
            N = W
        end
        Z = N
    end
    if Z then
        while true do
            task.wait()
            warn("stop skidding - flazhy")
            if false then
                break
            end
        end
    end
    g = _F[1]({})
    Z = {}
    k = require
    y = game:GetService("ReplicatedStorage").Notification
    N = k(y)
    k = { nil }
    k[1] = N
    y = game:GetService("Players")
    W = game:GetService("RunService")
    N = { nil }
    N[1] = W
    l = game:GetService("UserInputService")
    W = { nil }
    W[1] = l
    Y = game:GetService("ReplicatedStorage")
    l = { nil }
    l[1] = Y
    a = game:GetService("CollectionService")
    Y = { nil }
    Y[1] = a
    X = { nil }
    X[1] = y.LocalPlayer
    a = { nil }
    a[1] = g
    g = _F[2]({ k, l, a, X, N, W })
    Z.GiveDarkBlade = g
    g = _F[3]({ k, l, X, W })
    Z.GiveDivineArt = g
    g = _F[4]({ k, l, X, W })
    Z.GiveCelestialArt = g
    g = _F[5]({ k, X, a, Y })
    Z.GiveFruitRain = g
    g = _F[6]({ k, X, a, N })
    Z.GiveAllKamuis = g
    g = _F[7]({ k, l, X })
    Z.GiveTensei = g
    g = _F[8]({ k, l, X, W })
    Z.GiveBlackBlast = g
    g = _F[9]({ k, l, X, W })
    Z.GiveBlackNuke = g
    g = _F[10]({ k, l, X, W })
    Z.GiveRougeFruit = g
    g = _F[11]({ k, a })
    Z.SummonIsland = g
    if getgenv then
        getgenv().VisualsM = Z
    end
    _G.VisualsM = Z
    return Z
end

return main(...)
