local function __tfor_prep(f, s, v)
    if type(f) ~= "function" then
        local mt = getmetatable(f)
        if type(mt) == "table" and mt.__iter ~= nil then
            return mt.__iter(f)
        elseif not (type(mt) == "table" and mt.__call ~= nil) then
            return next, f, nil
        end
    end
    return f, s, v
end

local Main, EnvCheck_DataModel_54, fn_55, fn_56, Jy9, ieS, fn_59, p9q, Helper_WorldOrigin_61, qzu, Helper_Night_63, HAM, fn_65, wu0, PZF, Helper_IslandType_70, Helper_Fruit_72, Helper_Rocket_Fruit_73, Rbi, dKW, EnvCheck_Players_76, EnvCheck_CollectionService_78, Awakened, Helper_The_Gorilla_King_80
local Loader_RF_RequestNextRaidHint_81, Y5i, Factory, P2m, bz1, fn_87, fn_88, Build_Ce, Build_Ce_2, Helper_Full_Moon_91, Build_Ce_3, Helper_normalboss_105, Helper_bosses_93, fn_106, Helper_Spawned_94, Build_Ce_4, Helper_CollectionService_96, Helper_legendarysword_107, Helper_LegendarySwordDealer_97, Helper_gendaryhaki_108, Helper_ColorsDealer_98, Helper_TimeIn_99, fn_100, fn_101
local Loader_Fn_102, fn_67, fn_68, Helper_Lair_71, fn_77, fn_82

fn_82 = function(__up)
    return function()
        local r14
        r14 = __up[1]
        return r14.InvokeServer(r14)
    end
end

fn_77 = function(__up)
    return function(p1, p2)
        local r52
        if (p1.distance < p2.distance) then
            r52 = true
        else
            r52 = false
        end
        return r52
    end
end

Helper_Lair_71 = function(__up)
    return function(p1, p2, p3)
        local r24, r25, r26, r33, r34, r35
        r24 = p1
        r25 = p2
        r26 = p3
        if not (not r24) then
            if not (not r25) then
                r34 = __up[3]
                r33 = r34[r24]
                if not r33 then
                    r33 = __up[3]
                    r33[r24] = true
                    r34 = r24:gsub("(%l)(%u)", "%1 %2")
                    r35 = " Lair"
                    r33 = r34 .. r35
                    if not (not r26) then
                        r34 = __up[2]
                        r35 = (#__up[2]) + 1
                        r34[r35] = {
                            T6J = r33,
                            nj = r26,
                            vPF = {
                                island = r33,
                                state = r26,
                                sea = __up[1].Q7,
                                timeOfDay = __up[1]:DR(),
                                distanceFromTiki = __up[1]:qzu(r25),
                            },
                        }
                    end
                    return
                end
            end
        end
    end
end

fn_68 = function(__up)
    return function(p1)
        return p1.Text
    end
end

fn_67 = function(__up)
    return function()
        return require(__up[1].AutoLocalizer)
    end
end

Loader_Fn_102 = function(__up)
    return function()
        local r60, r61, r62, r63, r64, r65
        local _pc = 1
        while _pc do
            if _pc == 1 then
                _pc = 22
            elseif _pc == 22 then
                r60 = __up[1].__QO_API_RUN
                r61 = __up[3]
                if (r60 ~= r61) then
                    return
                end
                r60 = pcall
                r62 = __up[2]
                r61 = r62.Ce
                r60, r61 = r60(r61)
                if not r60 then
                    _pc = 38
                else
                    _pc = 31
                end
            elseif _pc == 31 then
                r63 = __up[4]
                r62 = r63.bz1
                r64 = __up[2]
                if r61 then
                    r65 = r61
                    _pc = 36
                else
                    _pc = 35
                end
            elseif _pc == 35 then
                r65 = {}
                _pc = 36
            elseif _pc == 36 then
                r62(r63, r64, r65)
                _pc = 38
            elseif _pc == 38 then
                r63 = task
                r62 = r63.wait
                r65 = __up[2]
                r64 = r65.Wait
                if r64 then
                    r63 = r64
                    _pc = 44
                else
                    _pc = 43
                end
            elseif _pc == 43 then
                r63 = 5
                _pc = 44
            elseif _pc == 44 then
                r62(r63)
                _pc = 22
            else
                break
            end
        end
    end
end

fn_101 = function(__up)
    return function()
        local r8, r10, r16, r17, r18, r19, r20, r21, r22, r23, r24
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r17 = __up[2]
                r18 = __up[1][3]
                r8 = __up[1]
                r19 = r8[2]
                r16 = r17:Dd(r18, r19)
                if not r16 then
                    r18 = r16
                    _pc = 62
                else
                    _pc = 15
                end
            elseif _pc == 5 then
                return r17
            elseif _pc == 6 then
                return nil
            elseif _pc == 15 then
                r18 = {}
                r19 = { T6J = __up[1][2] }
                r10 = __up[1]
                r19.nj = r10[2]
                r8 = { island = __up[1][2], timeOfDay = __up[2]:DR() }
                r21 = __up[2]
                r20 = r21.qzu
                r24 = r16
                r23 = r24:GetPivot()
                r22 = r23.Position
                r20 = r20(r21, r22)
                r8.distanceFromTiki = r20
                r19.vPF = r8
                r18[1] = r19
                _pc = 62
            elseif _pc == 62 then
                if r18 then
                    r17 = r18
                    _pc = 5
                else
                    _pc = 6
                end
            else
                break
            end
        end
    end
end

fn_100 = function(__up)
    return function()
        local r48, r49, r52, r53, r54, r55
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r54 = __up[1]
                r49 = __up[2]
                r55 = r49[2]
                r53 = r54:tt(r55)
                if not r53 then
                    r52 = r53
                    _pc = 32
                else
                    _pc = 16
                end
            elseif _pc == 5 then
                return r48
            elseif _pc == 16 then
                r52 = {}
                r53 = { T6J = __up[2][2] }
                r55 = __up[2]
                r53.nj = r55[2]
                r54 = {}
                r53.vPF = r54
                r52[1] = r53
                _pc = 32
            elseif _pc == 30 then
                return nil
            elseif _pc == 32 then
                if r52 then
                    r48 = r52
                    _pc = 5
                else
                    _pc = 30
                end
            else
                break
            end
        end
    end
end

Helper_TimeIn_99 = function(__up)
    return function()
        local r32, r36, r37, r38, r39, r40, r41, r42, r43, r44, r45, r46, r50
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r32 = math.huge
                r36 = ipairs
                r40 = __up[1].Ctj
                if (r40 ~= 1) then
                    r39 = true
                else
                    r39 = false
                end
                if not r39 then
                    r38 = r39
                    _pc = 47
                else
                    _pc = 34
                end
            elseif _pc == 34 then
                r43 = __up[2]
                r42 = r43.Workspace
                r41 = r42._WorldOrigin
                r40 = r41.Locations
                r39 = r40
                r38 = r39:GetChildren()
                _pc = 47
            elseif _pc == 47 then
                if r38 then
                    r37 = r38
                    _pc = 49
                else
                    _pc = 48
                end
            elseif _pc == 48 then
                r37 = {}
                _pc = 49
            elseif _pc == 49 then
                r36, r37, r38 = r36(r37)
                r36, r37, r38 = __tfor_prep(r36, r37, r38)
                while true do
                    r39, r40 = r36(r37, r38)
                    if r39 == nil then
                        break
                    end
                    r38 = r39
                    r41 = r40:GetAttribute("TimeIn")
                    r43 = r41
                    r42 = type(r43)
                    if not ((r42 ~= "number")) then
                        r50 = r41
                        if not (not (1700000000 < r50)) then
                            r43 = r32
                            r44 = r41
                            r42 = math.min(r43, r44)
                            r32 = r42
                        end
                    end
                end
                r37 = os.time()
                r36 = r37 - r32
                r50 = r36
                if (14400 <= r50) then
                    r40 = true
                else
                    r40 = false
                end
                if not r40 then
                    r39 = r40
                    _pc = 93
                else
                    _pc = 83
                end
            elseif _pc == 83 then
                r50 = r36
                if (r50 < 18000) then
                    r39 = true
                else
                    r39 = false
                end
                _pc = 93
            elseif _pc == 93 then
                if not r39 then
                    r38 = r39
                    _pc = 125
                else
                    _pc = 94
                end
            elseif _pc == 94 then
                r38 = {}
                r39 = { T6J = "uptime", nj = "4" }
                r40 = {}
                r44 = (r36 % 3600) // 60
                r46 = r36 % 60
                r45 = r46 // 1
                r40.uptime = string.format("4h %dm %ds", r44, r45)
                r44 = __up[1]
                r43 = r44.Ctj
                r42 = tostring(r43)
                r40.sea = r42
                r39.vPF = r40
                r38[1] = r39
                _pc = 125
            elseif _pc == 125 then
                if r38 then
                    r37 = r38
                    _pc = 127
                else
                    _pc = 126
                end
            elseif _pc == 126 then
                return nil
            elseif _pc == 127 then
                return r37
            else
                break
            end
        end
    end
end

Helper_ColorsDealer_98 = function(__up)
    return function()
        local r44, r46, r51, r52, r53, r54
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r44 = __up[2]
                r46 = r44.ReplicatedStorage
                r54 = "1"
                r51 = r46.Remotes.CommF_:InvokeServer("ColorsDealer", r54)
                r52 = __up[1][1]
                r53 = nil
                if not ((r52 ~= r53)) then
                    r52 = {
                        ["Snow White"] = true,
                        ["Pure Red"] = true,
                        ["Winter Sky"] = true,
                    }
                    __up[1][1] = r52
                end
                r46 = __up[1][1]
                r54 = r46[r51]
                if not r54 then
                    r53 = r54
                    _pc = 46
                else
                    _pc = 70
                end
            elseif _pc == 3 then
                return nil
            elseif _pc == 46 then
                if r53 then
                    r52 = r53
                    _pc = 49
                else
                    _pc = 3
                end
            elseif _pc == 49 then
                return r52
            elseif _pc == 70 then
                r53 = {}
                r54 = { T6J = "haki", nj = r51 }
                r46 = { haki = r51 }
                r54.vPF = r46
                r53[1] = r54
                _pc = 46
            else
                break
            end
        end
    end
end

Helper_gendaryhaki_108 = function(__up)
    return function(p1, p2, p3)
        local r27, r28, r29, r30
        r27 = p1
        r28 = p2
        r29 = p3
        r30 = r27
        r30.gj = r28 .. "gendaryhaki"
        return ";\143\161%-\218\193\189\255", ":\160"
    end
end

Helper_LegendarySwordDealer_97 = function(__up)
    return function()
        local r32, r35, r41, r42, r43, r44
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r32 = __up[1]
                r42 = r32.ReplicatedStorage.Remotes.CommF_
                r43 = "LegendarySwordDealer"
                r44 = "1"
                r41 = r42:InvokeServer(r43, r44)
                r35 = type(r41)
                if (r35 == "string") then
                    r44 = true
                else
                    r44 = false
                end
                if not r44 then
                    r43 = r44
                    _pc = 41
                else
                    _pc = 62
                end
            elseif _pc == 5 then
                return r42
            elseif _pc == 6 then
                return nil
            elseif _pc == 41 then
                if r43 then
                    r42 = r43
                    _pc = 5
                else
                    _pc = 6
                end
            elseif _pc == 62 then
                r43 = {}
                r44 = { T6J = "sword", nj = r41 }
                r35 = { sword = r41 }
                r44.vPF = r35
                r43[1] = r44
                _pc = 41
            else
                break
            end
        end
    end
end

Helper_legendarysword_107 = function(__up)
    return function(p1, p2)
        local r15, r16, r17
        r15 = p1
        r16 = p2
        r17 = r15
        r17.gj = "legendarysword"
        r17.Ctj = 2
        return 41, "+\155n\005\008\005\136"
    end
end

Helper_CollectionService_96 = function(__up)
    return function()
        local r26, r27, r30, r31, r32, r33, r34, r35, r36, r37, r38, r39, r40, r41, r42, r43
        local _open
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r26 = {}
                r27 = {}
                r30 = ipairs
                r36 = 1
                r35 = "CollectionService"
                r32 = __up[1].CollectionService
                r31 = r32.GetTagged
                r34 = 4
                r33 = "BerryBush"
                _open = table.pack(r31(r32, r33))
                r30, r31, r32 = r30(table.unpack(_open, 1, _open.n))
                r30, r31, r32 = __tfor_prep(r30, r31, r32)
                while true do
                    r33, r34 = r30(r31, r32)
                    if r33 == nil then
                        break
                    end
                    r32 = r33
                    r35 = pairs
                    r37 = r34
                    r36 = r37.GetAttributes
                    _open = table.pack(r36(r37))
                    r35, r36, r37 = r35(table.unpack(_open, 1, _open.n))
                    r35, r36, r37 = __tfor_prep(r35, r36, r37)
                    while true do
                        r38, r39 = r35(r36, r37)
                        if r38 == nil then
                            break
                        end
                        r37 = r38
                        r41 = r39
                        r40 = type(r41)
                        if not ((r40 ~= "string")) then
                            r41 = r39
                            r42 = "Berry$"
                            r40 = r41:find(r42)
                            if not (not r40) then
                                r40 = r27[r39]
                                if not r40 then
                                    r27[r39] = true
                                    r40 = r26
                                    r43 = 1
                                    r41 = (#r26) + 1
                                    r42 = r39
                                    r40[r41] = r42
                                end
                            end
                        end
                    end
                end
                r30 = table.sort
                r31 = r26
                r30(r31)
                r33 = #r26
                if (0 < r33) then
                    r32 = true
                else
                    r32 = false
                end
                if not r32 then
                    r31 = r32
                    _pc = 91
                else
                    _pc = 71
                end
            elseif _pc == 71 then
                r31 = {}
                r32 = { T6J = "berry" }
                r34 = r26
                r32.nj = table.concat(r34, "|")
                r33 = {}
                r35 = r26[1]
                r33.berry = r35
                r33.berries = r26
                r32.vPF = r33
                r31[1] = r32
                _pc = 91
            elseif _pc == 91 then
                if r31 then
                    r30 = r31
                    _pc = 93
                else
                    _pc = 92
                end
            elseif _pc == 92 then
                return nil
            elseif _pc == 93 then
                return r30
            else
                break
            end
        end
    end
end

Build_Ce_4 = function(__up)
    return function()
        local r42, r45, r46, r47, r48, r49, r50, r51, r52, r53, r54
        local _open
        r42 = {}
        r45 = ipairs
        r48 = __up[2]
        r47 = r48
        r46 = r47.HAM
        _open = table.pack(r46(r47))
        r45, r46, r47 = r45(table.unpack(_open, 1, _open.n))
        r45, r46, r47 = __tfor_prep(r45, r46, r47)
        while true do
            r48, r49 = r45(r46, r47)
            if r48 == nil then
                break
            end
            r47 = r48
            r51 = __up[1]
            r52 = r49.Name
            r50 = r51[r52]
            if not (not r50) then
                r50 = r42
                r51 = (#r42) + 1
                r52 = { T6J = r49.Name, nj = r49.Name }
                r53 = {}
                r54 = r49.Name
                r53.eliteName = r54
                r52.vPF = r53
                r50[r51] = r52
            end
        end
        return r42
    end
end

Helper_Spawned_94 = function(__up)
    return function()
        local r62, r69, r70, r71, r72, r73, r74, r75, r76, r77, r78, r79, r80
        local _open
        r62 = {}
        r69 = ipairs
        r71 = __up[1]
        r70 = r71.Jq
        r72 = true
        _open = table.pack(r70(r71, r72))
        r69, r70, r71 = r69(table.unpack(_open, 1, _open.n))
        r69, r70, r71 = __tfor_prep(r69, r70, r71)
        while true do
            r72, r73 = r69(r70, r71)
            if r72 == nil then
                break
            end
            r71 = r72
            r74 = r62
            r75 = (#r62) + 1
            r76 = { T6J = r73, nj = r73 }
            r77 = { boss = r73 }
            r79 = __up[1]
            r80 = r73
            r78 = r79:k3(r80)
            r77.island = r78
            r77.state = "Spawned"
            r77.sea = "Sea 1"
            r76.vPF = r77
            r74[r75] = r76
        end
        return r62
    end
end

fn_106 = function(__up)
    return function(p1, p2, p3)
        local r25, r26, r27, r28
        r25 = p1
        r26 = p2
        r27 = p3
        r28 = r25
        r28.gj = r26 .. "ss"
        r28.Ctj = 1
        return 41
    end
end

Helper_bosses_93 = function(__up)
    return function()
        local r31, r34, r35, r36, r37, r38, r39, r40
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r35 = __up[2]
                r36 = false
                r34 = r35:Jq(r36)
                r38 = #r34
                if (0 < r38) then
                    r37 = true
                else
                    r37 = false
                end
                if not r37 then
                    r36 = r37
                    _pc = 34
                else
                    _pc = 7
                end
            elseif _pc == 6 then
                return r35
            elseif _pc == 7 then
                r36 = {}
                r37 = { T6J = "bosses" }
                r39 = r34
                r37.nj = table.concat(r39, "|")
                r38 = { bosses = r34 }
                r31 = __up[1]
                r40 = r31.Q7
                r38.sea = r40
                r37.vPF = r38
                r36[1] = r37
                _pc = 34
            elseif _pc == 30 then
                return nil
            elseif _pc == 34 then
                if r36 then
                    r35 = r36
                    _pc = 6
                else
                    _pc = 30
                end
            else
                break
            end
        end
    end
end

Helper_normalboss_105 = function(__up)
    return function(p1)
        local r48
        r48 = p1
        return "normalboss", "J~"
    end
end

Build_Ce_3 = function(__up)
    return function()
        local r26, r27, r28, r29, r34, r35, r36, r37, r38, r39, r40
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r35 = __up[1]
                r34 = r35.PZF
                r34, r35 = r34(r35)
                r37 = __up[2]
                r28 = r37.Lighting
                r36 = r28.ClockTime
                if (r34 == "Full Moon") then
                    r39 = true
                else
                    r39 = false
                end
                if not r39 then
                    r29 = r39
                    _pc = 33
                else
                    _pc = 100
                end
            elseif _pc == 6 then
                if (r36 < 18) then
                    r26 = true
                else
                    r26 = false
                end
                _pc = 26
            elseif _pc == 21 then
                if (r34 == "Next Night") then
                    r26 = true
                else
                    r26 = false
                end
                if not r26 then
                    r38 = r26
                    _pc = 104
                else
                    _pc = 53
                end
            elseif _pc == 26 then
                if r26 then
                    r38 = r26
                    _pc = 104
                else
                    _pc = 21
                end
            elseif _pc == 29 then
                return nil
            elseif _pc == 33 then
                if not r29 then
                    r26 = r29
                    _pc = 26
                else
                    _pc = 6
                end
            elseif _pc == 53 then
                if (r36 < 12) then
                    r38 = true
                else
                    r38 = false
                end
                _pc = 104
            elseif _pc == 81 then
                r37 = {}
                r38 = { T6J = "moon", nj = r34 }
                r26 = { moonStatus = r34, cycleInfo = r35 }
                r27 = __up[1]
                r40 = r27
                r39 = r40:DR()
                r26.timeOfDay = r39
                r38.vPF = r26
                r37[1] = r38
                _pc = 119
            elseif _pc == 100 then
                if (12 <= r36) then
                    r29 = true
                else
                    r29 = false
                end
                _pc = 33
            elseif _pc == 104 then
                if not r38 then
                    r37 = r38
                    _pc = 119
                else
                    _pc = 81
                end
            elseif _pc == 119 then
                if r37 then
                    r28 = r37
                    _pc = 124
                else
                    _pc = 29
                end
            elseif _pc == 124 then
                return r28
            else
                break
            end
        end
    end
end

Helper_Full_Moon_91 = function(__up)
    return function()
        local r9, r10, r11, r15, r16, r17, r18, r19, r20, r21
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r16 = __up[1]
                r15 = r16.PZF
                r15, r16 = r15(r16)
                r18 = __up[2]
                r9 = r18.Lighting
                r17 = r9.ClockTime
                if (r15 == "Full Moon") then
                    r10 = true
                else
                    r10 = false
                end
                if not r10 then
                    r19 = r10
                    _pc = 7
                else
                    _pc = 97
                end
            elseif _pc == 7 then
                if not r19 then
                    r18 = r19
                    _pc = 39
                else
                    _pc = 17
                end
            elseif _pc == 17 then
                r18 = {}
                r19 = { T6J = "moon", nj = r15 }
                r10 = { moonStatus = r15, cycleInfo = r16 }
                r11 = __up[1]
                r21 = r11
                r20 = r21:DR()
                r10.timeOfDay = r20
                r19.vPF = r10
                r18[1] = r19
                _pc = 39
            elseif _pc == 39 then
                if r18 then
                    r9 = r18
                    _pc = 103
                else
                    _pc = 49
                end
            elseif _pc == 45 then
                if (r17 < 5) then
                    r19 = true
                else
                    r19 = false
                end
                _pc = 7
            elseif _pc == 49 then
                return nil
            elseif _pc == 97 then
                if (18 <= r17) then
                    r10 = true
                else
                    r10 = false
                end
                if r10 then
                    r19 = r10
                    _pc = 7
                else
                    _pc = 45
                end
            elseif _pc == 103 then
                return r9
            else
                break
            end
        end
    end
end

Build_Ce_2 = function(__up)
    return function()
        return __up[1].Factory(__up[1])
    end
end

Build_Ce = function(__up)
    return function()
        local r24
        r24 = __up[1]
        return r24.Y5i(r24)
    end
end

fn_88 = function(__up)
    return function()
        local r26
        r26 = __up[1]
        return r26.g6(r26)
    end
end

fn_87 = function(__up)
    return function()
        local r47
        r47 = __up[1]
        return r47.Ce(r47)
    end
end

bz1 = function(__up)
    return function(p1, p2, p3)
        local r35, r36, r37, r38, r39, r40, r41, r42, r43, r44, r45, r46, r47, r48, r49, r50, r51, r52
        r35 = p1
        r36 = p2
        r37 = p3
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r40 = r35.K5
                r41 = r36.gj
                r39 = r40[r41]
                if r39 then
                    r38 = r39
                    _pc = 7
                else
                    _pc = 6
                end
            elseif _pc == 6 then
                r38 = {}
                _pc = 7
            elseif _pc == 7 then
                r39 = {}
                r40 = r35.K5
                r41 = r36.gj
                r40[r41] = r38
                r40 = ipairs
                r41 = r37
                r40, r41, r42 = r40(r41)
                r40, r41, r42 = __tfor_prep(r40, r41, r42)
                _pc = 55
            elseif _pc == 18 then
                r45 = r38[r44.T6J]
                r46 = r44.T6J
                r39[r46] = true
                if not r45 then
                    _pc = 41
                else
                    _pc = 24
                end
            elseif _pc == 24 then
                r47 = os.clock()
                r48 = r45.qA
                r46 = r47 - r48
                r51 = r45.nj
                r52 = r44.nj
                if (r51 == r52) then
                    r50 = true
                else
                    r50 = false
                end
                if not r50 then
                    r49 = r50
                    _pc = 36
                else
                    _pc = 35
                end
            elseif _pc == 35 then
                r49 = 60
                _pc = 36
            elseif _pc == 36 then
                if r49 then
                    r48 = r49
                    _pc = 38
                else
                    _pc = 37
                end
            elseif _pc == 37 then
                r48 = r36.rl
                _pc = 38
            elseif _pc == 38 then
                if r48 then
                    r47 = r48
                    _pc = 40
                else
                    _pc = 39
                end
            elseif _pc == 39 then
                r47 = 10
                _pc = 40
            elseif _pc == 40 then
                if not (r47 <= r46) then
                    _pc = 55
                else
                    _pc = 41
                end
            elseif _pc == 41 then
                r47 = r35
                r48 = r36.gj
                r49 = r44.vPF
                r46 = r47:P2m(r48, r49)
                if not (not r46) then
                    r46 = r38
                    r47 = r44.T6J
                    r48 = { qA = os.clock() }
                    r49 = r44.nj
                    r48.nj = r49
                    r46[r47] = r48
                end
                _pc = 55
            elseif _pc == 55 then
                r43, r44 = r40(r41, r42)
                if r43 ~= nil then
                    r42 = r43
                    _pc = 18
                else
                    _pc = 56
                end
            elseif _pc == 56 then
                r40 = pairs
                r41 = r38
                r40, r41, r42 = r40(r41)
                r40, r41, r42 = __tfor_prep(r40, r41, r42)
                while true do
                    r43 = r40(r41, r42)
                    if r43 == nil then
                        break
                    end
                    r42 = r43
                    r44 = r39[r43]
                    if not r44 then
                        r44 = nil
                        r38[r43] = r44
                    end
                end
                return
            else
                break
            end
        end
    end
end

P2m = function(__up)
    return function(p1, p2, p3)
        local r44, r45, r46, r49, r50, r51, r52, r53, r54, r55, r56, r57
        r44 = p1
        r45 = p2
        r46 = p3
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r49 = { placeId = tostring(game.PlaceId), jobId = r44.O7H }
                r55 = __up[2]
                r54 = r55.Players
                r49.players = #r54:GetPlayers()
                r53 = __up[2]
                r49.maxPlayers = r53.Players.MaxPlayers
                r50 = pairs
                r51 = r46
                r50, r51, r52 = r50(r51)
                r50, r51, r52 = __tfor_prep(r50, r51, r52)
                while true do
                    r53, r54 = r50(r51, r52)
                    if r53 == nil then
                        break
                    end
                    r52 = r53
                    r55 = r49
                    r56 = r53
                    r57 = r54
                    r55[r56] = r57
                end
                r50 = pcall
                r51 = __up[1]
                r52 = {
                    Url = "https://api.quantumonyx.cc" .. "/api/" .. r45,
                    Method = "POST",
                    Headers = {
                        ["Content-Type"] = "application/json",
                        ["x-qo-token"] = "secretkey-wqe231weqweqweqweqweqwe",
                    },
                }
                r57 = __up[2]
                r55 = r57.HttpService
                r56 = r49
                r54 = r55:JSONEncode(r56)
                r52.Body = r54
                r50, r51 = r50(r51, r52)
                if not r50 then
                    r54 = r50
                    _pc = 145
                else
                    _pc = 131
                end
            elseif _pc == 131 then
                r56 = r51
                r55 = type(r56)
                if (r55 == "table") then
                    r54 = true
                else
                    r54 = false
                end
                _pc = 145
            elseif _pc == 145 then
                if not r54 then
                    r53 = r54
                    _pc = 160
                else
                    _pc = 146
                end
            elseif _pc == 146 then
                r55 = r51.StatusCode
                if r55 then
                    r54 = r55
                    _pc = 151
                else
                    _pc = 150
                end
            elseif _pc == 150 then
                r54 = 0
                _pc = 151
            elseif _pc == 151 then
                if (200 <= r54) then
                    r53 = true
                else
                    r53 = false
                end
                _pc = 160
            elseif _pc == 160 then
                if not r53 then
                    r52 = r53
                    _pc = 172
                else
                    _pc = 161
                end
            elseif _pc == 161 then
                r53 = r51.StatusCode
                if (r53 < 300) then
                    r52 = true
                else
                    r52 = false
                end
                return r52
            elseif _pc == 172 then
                return r52
            else
                break
            end
        end
    end
end

Factory = function(__up)
    return function(p1)
        local r53, r62, r63, r64, r65, r66, r67, r68
        r53 = p1
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r63 = __up[1]
                r62 = r63.wu0
                r64 = "Factory"
                r62, r63 = r62(r63, r64)
                r67 = __up[1]
                r68 = "Core"
                r66 = r67:tt(r68)
                if not r66 then
                    r65 = r66
                    _pc = 67
                else
                    _pc = 63
                end
            elseif _pc == 31 then
                if not r62 then
                    r65 = r62
                    _pc = 80
                else
                    _pc = 36
                end
            elseif _pc == 34 then
                r62 = nil
                _pc = 31
            elseif _pc == 36 then
                r65 = {}
                r66 = { T6J = "factory", nj = r62 }
                r67 = {
                    state = r62,
                    notification = r63,
                    island = "Factory",
                    sea = "Sea 2",
                }
                r66.vPF = r67
                r65[1] = r66
                _pc = 80
            elseif _pc == 57 then
                return r64
            elseif _pc == 58 then
                if r64 then
                    r62 = r64
                    _pc = 31
                else
                    _pc = 34
                end
            elseif _pc == 63 then
                r65 = "Active"
                _pc = 67
            elseif _pc == 67 then
                if r65 then
                    r64 = r65
                    _pc = 58
                else
                    _pc = 73
                end
            elseif _pc == 73 then
                if (r62 ~= "Ended") then
                    r65 = true
                else
                    r65 = false
                end
                if not r65 then
                    r64 = r65
                    _pc = 58
                else
                    _pc = 78
                end
            elseif _pc == 78 then
                r64 = r62
                _pc = 58
            elseif _pc == 80 then
                if r65 then
                    r64 = r65
                    _pc = 57
                else
                    _pc = 83
                end
            elseif _pc == 83 then
                return nil
            else
                break
            end
        end
    end
end

Y5i = function(__up)
    return function(p1)
        local r60, r62, r63, r64, r65, r66, r76, r77, r78, r79, r80, r81, r82, r83, r84, r85, r86, r95
        local _open
        r60 = p1
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r63 = __up[1]
                r62 = r63.wu0
                r64 = "Y5i"
                r62, r63 = r62(r63, r64)
                if not ((r62 ~= "Ended")) then
                    r60.NX = 0
                    return nil
                end
                r64 = {}
                r65 = {}
                r66 = 0
                r76 = ipairs
                r79 = __up[1]
                r78 = r79
                r77 = r78.HAM
                _open = table.pack(r77(r78))
                r76, r77, r78 = r76(table.unpack(_open, 1, _open.n))
                r76, r77, r78 = __tfor_prep(r76, r77, r78)
                while true do
                    r79, r80 = r76(r77, r78)
                    if r79 == nil then
                        break
                    end
                    r78 = r79
                    r81 = r80.Name:lower()
                    r83 = r80
                    r86 = __up[2]
                    r85 = r86.Workspace
                    r84 = r85.Characters
                    r82 = r83:IsDescendantOf(r84)
                    if not r82 then
                        r86 = r80
                        r84 = r86:GetPivot().Position
                        r85 = r60.EN
                        r83 = r84 - r85
                        r82 = r83.Magnitude
                        if not (not (r82 <= 1600)) then
                            r83 = r81
                            r84 = "indra"
                            r85 = 1
                            r86 = true
                            r82 = r83:find(r84, r85, r86)
                            if not r82 then
                                r83 = r81
                                r84 = "boss"
                                r85 = 1
                                r86 = true
                                r82 = r83:find(r84, r85, r86)
                                if not r82 then
                                    if not ((r81 == "blank buddy")) then
                                        r66 = r66 + 1
                                        r83 = r80.Name
                                        r82 = r65[r83]
                                        if not r82 then
                                            r82 = r80.Name
                                            r65[r82] = true
                                            r82 = r64
                                            r83 = (#r64) + 1
                                            r84 = r80.Name
                                            r82[r83] = r84
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
                if not (not (0 < r66)) then
                    r76 = r60
                    r95 = os.clock()
                    r77 = r95
                    r76.NX = r77
                end
                r76 = r60.NX
                if not (not (0 < r76)) then
                    r77 = os.clock()
                    r78 = r60.NX
                    r76 = r77 - r78
                    if not (not (r76 < 90)) then
                        r62 = "Active"
                    end
                end
                if not r62 then
                    r77 = r62
                    _pc = 143
                else
                    _pc = 120
                end
            elseif _pc == 120 then
                r77 = {}
                r78 = { T6J = "pirate", nj = r62 }
                r79 = {
                    state = r62,
                    message = r63,
                    enemyCount = r66,
                    enemyNames = r64,
                    island = "Castle on the Sea",
                    sea = "Sea 3",
                }
                r78.vPF = r79
                r77[1] = r78
                _pc = 143
            elseif _pc == 143 then
                if r77 then
                    r76 = r77
                    _pc = 145
                else
                    _pc = 144
                end
            elseif _pc == 144 then
                return nil
            elseif _pc == 145 then
                return r76
            else
                break
            end
        end
    end
end

Loader_RF_RequestNextRaidHint_81 = function(__up)
    return function(p1, p2)
        local r27, r28, r33, r37, r44, r45, r46, r47, r48, r49, r50
        r27 = p1
        r28 = p2
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r47 = __up[2]
                r44 = r47.ReplicatedStorage.Modules.Net:FindFirstChild("RF/RequestNextRaidHint")
                r45 = pcall
                r46 = fn_82({ r44 })
                r45, r46 = r45(r46)
                r37 = __up[3][1]
                r33 = nil
                if not ((r37 ~= r33)) then
                    r37 = {
                        ["Gorilla King"] = "The Gorilla King",
                        ["Magma Admiral"] = "Magma General",
                        Wysper = "Sky Warlord",
                        ["Thunder God"] = "Lightning God",
                    }
                    __up[3][1] = r37
                end
                if not r45 then
                    r48 = r45
                    _pc = 37
                else
                    _pc = 152
                end
            elseif _pc == 16 then
                r48 = r46.Island
                r47 = tostring(r48)
                if (r47 ~= "") then
                    r33 = true
                else
                    r33 = false
                end
                _pc = 185
            elseif _pc == 26 then
                if (r33 == r28) then
                    r37 = true
                else
                    r37 = false
                end
                _pc = 221
            elseif _pc == 33 then
                return r33
            elseif _pc == 37 then
                if not r48 then
                    r47 = r48
                    _pc = 252
                else
                    _pc = 247
                end
            elseif _pc == 53 then
                r33 = r46.Boss
                _pc = 26
            elseif _pc == 137 then
                r48 = __up[3][1]
                r49 = r46.Boss
                r47 = r48[r49]
                if r47 then
                    r33 = r47
                    _pc = 26
                else
                    _pc = 53
                end
            elseif _pc == 152 then
                r50 = r46
                r49 = type(r50)
                if (r49 == "table") then
                    r48 = true
                else
                    r48 = false
                end
                _pc = 37
            elseif _pc == 181 then
                return __up[1][1][r28]
            elseif _pc == 185 then
                if not r33 then
                    r37 = r33
                    _pc = 221
                else
                    _pc = 137
                end
            elseif _pc == 204 then
                r48 = r46.Island
                r47 = tostring(r48)
                _pc = 231
            elseif _pc == 221 then
                r33 = __up[1][1]
                r47 = nil
                if not ((r33 ~= r47)) then
                    r33 = {
                        ["The Gorilla King"] = "Jungle",
                        Chef = "Pirate Village",
                        Yeti = "Frozen Village",
                        ["Red Yeti"] = "Frozen Village",
                        ["Awakened Yeti"] = "Frozen Village",
                        ["Frost Yeti"] = "Frozen Village",
                        ["Vice Admiral"] = "Marine Fortress",
                        Warden = "Prison",
                        ["Magma General"] = "Magma Village",
                        ["Fishman Lord"] = "Underwater City",
                        ["Sky Warlord"] = "Upper Skylands",
                        ["Lightning God"] = "Upper Skylands",
                        Cyborg = "Fountain City",
                    }
                    __up[1][1] = r33
                end
                if not r37 then
                    r47 = r37
                    _pc = 231
                else
                    _pc = 204
                end
            elseif _pc == 231 then
                if r47 then
                    r33 = r47
                    _pc = 33
                else
                    _pc = 181
                end
            elseif _pc == 247 then
                r47 = r46.Island
                _pc = 252
            elseif _pc == 252 then
                if not r47 then
                    r33 = r47
                    _pc = 185
                else
                    _pc = 16
                end
            else
                break
            end
        end
    end
end

Helper_The_Gorilla_King_80 = function(__up)
    return function(p1, p2)
        local r40, r41, r44, r45, r46, r47, r48, r49, r52, r53, r54, r55, r56, r57, r58, r59, r60, r61, r62
        local _open
        r40 = p1
        r41 = p2
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r44 = {}
                r45 = {}
                r46 = __up[3][1]
                r47 = nil
                if not ((r46 ~= r47)) then
                    r46 = {}
                    r47 = {
                        ["The Gorilla King"] = true,
                        Chef = true,
                        Yeti = true,
                        ["Mob Leader"] = true,
                        ["Vice Admiral"] = true,
                        Warden = true,
                        ["Chief Warden"] = true,
                        Swan = true,
                        ["Magma General"] = true,
                        ["Fishman Lord"] = true,
                        ["Sky Warlord"] = true,
                        ["Lightning God"] = true,
                        Cyborg = true,
                        ["Saber Expert"] = true,
                        ["The Saw"] = true,
                        ["Ice Admiral"] = true,
                    }
                    r48 = {
                        Diamond = true,
                        Jeremy = true,
                        Orbitus = true,
                        ["Don Swan"] = true,
                        ["Smoke Admiral"] = true,
                        ["Awakened Ice Admiral"] = true,
                        ["Tide Keeper"] = true,
                    }
                    r49 = {
                        Stone = true,
                        ["Hydra Leader"] = true,
                        ["Kilo Admiral"] = true,
                        ["Captain Elephant"] = true,
                        ["Beautiful Pirate"] = true,
                        Longma = true,
                        ["Cake Queen"] = true,
                    }
                    r46[1] = r47
                    r46[2] = r48
                    r46[3] = r49
                    __up[3][1] = r46
                end
                r46 = __up[2][1]
                r47 = nil
                if not ((r46 ~= r47)) then
                    r46 = {
                        ["Gorilla King"] = "The Gorilla King",
                        ["Magma Admiral"] = "Magma General",
                        Wysper = "Sky Warlord",
                        ["Thunder God"] = "Lightning God",
                    }
                    __up[2][1] = r46
                end
                r52 = ipairs
                r55 = __up[1]
                r54 = r55
                r53 = r54.HAM
                _open = table.pack(r53(r54))
                r52, r53, r54 = r52(table.unpack(_open, 1, _open.n))
                r52, r53, r54 = __tfor_prep(r52, r53, r54)
                _pc = 226
            elseif _pc == 180 then
                r59 = __up[2][1]
                r60 = r56.Name
                r58 = r59[r60]
                if r58 then
                    r57 = r58
                    _pc = 185
                else
                    _pc = 184
                end
            elseif _pc == 184 then
                r57 = r56.Name
                _pc = 185
            elseif _pc == 185 then
                r58 = r45[r57]
                if r58 then
                    _pc = 226
                else
                    _pc = 187
                end
            elseif _pc == 187 then
                if not r41 then
                    _pc = 194
                else
                    _pc = 188
                end
            elseif _pc == 188 then
                r59 = r40
                r60 = r56
                r61 = r57
                r58 = r40.Awakened(r59, r60, r61)
                if r58 then
                    _pc = 207
                else
                    _pc = 194
                end
            elseif _pc == 194 then
                if r41 then
                    _pc = 226
                else
                    _pc = 195
                end
            elseif _pc == 195 then
                r60 = __up[3][1]
                r62 = __up[1]
                r61 = r62.Ctj
                r59 = r60[r61]
                r58 = r59[r57]
                if not r58 then
                    _pc = 226
                else
                    _pc = 201
                end
            elseif _pc == 201 then
                r59 = r40
                r60 = r56
                r61 = r57
                r58 = r40.Awakened(r59, r60, r61)
                if r58 then
                    _pc = 226
                else
                    _pc = 207
                end
            elseif _pc == 207 then
                r59 = r56
                r60 = "IsBoss"
                r58 = r59:GetAttribute(r60)
                if (r58 == true) then
                    _pc = 218
                else
                    _pc = 212
                end
            elseif _pc == 212 then
                r60 = r56
                r61 = "Humanoid"
                r59 = r60:FindFirstChildOfClass(r61)
                r58 = r59.MaxHealth
                if not (500 < r58) then
                    _pc = 226
                else
                    _pc = 218
                end
            elseif _pc == 218 then
                r45[r57] = true
                r58 = r44
                r59 = (#r44) + 1
                r60 = r57
                r58[r59] = r60
                _pc = 226
            elseif _pc == 226 then
                r55, r56 = r52(r53, r54)
                if r55 ~= nil then
                    r54 = r55
                    _pc = 180
                else
                    _pc = 227
                end
            elseif _pc == 227 then
                r53 = r44
                table.sort(r53)
                return r44
            else
                break
            end
        end
    end
end

Awakened = function(__up)
    return function(p1, p2, p3)
        local r26, r27, r28, r35, r36, r37, r38, r39, r40
        r26 = p1
        r27 = p2
        r28 = p3
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r35 = __up[2][1]
                r36 = nil
                if not ((r35 ~= r36)) then
                    r35 = {
                        ["Red Yeti"] = true,
                        ["Awakened Yeti"] = true,
                        ["Frost Yeti"] = true,
                    }
                    __up[2][1] = r35
                end
                r35 = __up[1][1]
                r36 = nil
                if not ((r35 ~= r36)) then
                    r35 = {
                        ["The Gorilla King"] = "Jungle",
                        Chef = "Pirate Village",
                        Yeti = "Frozen Village",
                        ["Red Yeti"] = "Frozen Village",
                        ["Awakened Yeti"] = "Frozen Village",
                        ["Frost Yeti"] = "Frozen Village",
                        ["Vice Admiral"] = "Marine Fortress",
                        Warden = "Prison",
                        ["Magma General"] = "Magma Village",
                        ["Fishman Lord"] = "Underwater City",
                        ["Sky Warlord"] = "Upper Skylands",
                        ["Lightning God"] = "Upper Skylands",
                        Cyborg = "Fountain City",
                    }
                    __up[1][1] = r35
                end
                r37 = __up[1][1][r28]
                r38 = nil
                if (r37 ~= r38) then
                    r36 = true
                else
                    r36 = false
                end
                if not r36 then
                    r35 = r36
                    _pc = 67
                else
                    _pc = 85
                end
            elseif _pc == 21 then
                r38 = r27
                r39 = "Awakened"
                r37 = r38:GetAttribute(r39)
                if (r37 == true) then
                    r36 = true
                else
                    r36 = false
                end
                _pc = 140
            elseif _pc == 67 then
                return r35
            elseif _pc == 85 then
                r39 = r27
                r40 = "BossIndicatorAwakened"
                r38 = r39:GetAttribute(r40)
                if (r38 == true) then
                    r37 = true
                else
                    r37 = false
                end
                if r37 then
                    r36 = r37
                    _pc = 140
                else
                    _pc = 21
                end
            elseif _pc == 140 then
                if r36 then
                    r35 = r36
                    _pc = 67
                else
                    _pc = 143
                end
            elseif _pc == 143 then
                r37 = __up[2][1]
                r36 = r37[r28]
                if (r36 == true) then
                    r35 = true
                else
                    r35 = false
                end
                return r35
            else
                break
            end
        end
    end
end

EnvCheck_CollectionService_78 = function(__up)
    return function(p1)
        local r35, r38, r39, r40, r61, r62, r63, r64, r65, r66, r67, r68, r69, r70, r71, r72, r73, r74, r75, r76, r77, r78, r79, r80
        local r81, r83
        local _open
        r35 = p1
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r38 = {}
                r39 = {}
                r40 = {}
                r83 = -786747
                r61 = ipairs
                r62 = {}
                r63 = __up[1].Workspace:GetChildren()
                r69 = 2
                r68 = "CollectionService"
                r65 = __up[1].CollectionService
                r64 = r65.GetTagged
                r67 = 5
                r66 = "Fruit"
                _open = table.pack(r64(r65, r66))
                r62[1] = r63
                for _i = 1, _open.n do r62[1 + _i] = _open[_i] end
                r61, r62, r63 = r61(r62)
                r61, r62, r63 = __tfor_prep(r61, r62, r63)
                _pc = 198
            elseif _pc == 82 then
                r66 = ipairs
                r67 = r65
                r66, r67, r68 = r66(r67)
                r66, r67, r68 = __tfor_prep(r66, r67, r68)
                _pc = 197
            elseif _pc == 86 then
                r76 = r40[r70]
                r75 = not r76
                if not r75 then
                    r74 = r75
                    _pc = 96
                else
                    _pc = 89
                end
            elseif _pc == 89 then
                r76 = r70
                r77 = "Model"
                r75 = r76:IsA(r77)
                if r75 then
                    r74 = r75
                    _pc = 96
                else
                    _pc = 93
                end
            elseif _pc == 93 then
                r75 = r70
                r76 = "Tool"
                r74 = r75:IsA(r76)
                _pc = 96
            elseif _pc == 96 then
                if not r74 then
                    r73 = r74
                    _pc = 101
                else
                    _pc = 97
                end
            elseif _pc == 97 then
                r74 = r70
                r76 = __up[1]
                r75 = r76.Workspace
                r73 = r74:IsDescendantOf(r75)
                _pc = 101
            elseif _pc == 101 then
                if not r73 then
                    r72 = r73
                    _pc = 110
                else
                    _pc = 102
                end
            elseif _pc == 102 then
                r74 = r70
                r75 = "Fruit"
                r73 = r74:HasTag(r75)
                if r73 then
                    r72 = r73
                    _pc = 110
                else
                    _pc = 106
                end
            elseif _pc == 106 then
                r73 = r70.Name
                r74 = "Fruit"
                r72 = r73:find(r74)
                _pc = 110
            elseif _pc == 110 then
                if not r72 then
                    r71 = r72
                    _pc = 116
                else
                    _pc = 111
                end
            elseif _pc == 111 then
                r72 = r70.Name
                if (r72 ~= "Fruit1") then
                    r71 = true
                else
                    r71 = false
                end
                _pc = 116
            elseif _pc == 116 then
                r40[r70] = true
                if not r71 then
                    _pc = 197
                else
                    _pc = 119
                end
            elseif _pc == 119 then
                r73 = r70.Name
                r74 = "Dealer"
                r72 = r73:find(r74)
                if r72 then
                    _pc = 197
                else
                    _pc = 124
                end
            elseif _pc == 124 then
                r73 = r70.Name
                r74 = "Shop"
                r72 = r73:find(r74)
                if r72 then
                    _pc = 197
                else
                    _pc = 129
                end
            elseif _pc == 129 then
                r73 = r70.Name
                r74 = "Gacha"
                r72 = r73:find(r74)
                if r72 then
                    _pc = 197
                else
                    _pc = 134
                end
            elseif _pc == 134 then
                r75 = r70.Name
                r78 = r70
                r77 = r78.GetAttribute
                r79 = "OriginalName"
                _open = table.pack(r77(r78, r79))
                r76 = tostring(table.unpack(_open, 1, _open.n))
                r73 = r75 .. r76
                r74 = "PhysicalMoveset"
                r72 = r73:find(r74)
                if r72 then
                    _pc = 197
                else
                    _pc = 145
                end
            elseif _pc == 145 then
                r73 = r70
                r74 = "Humanoid"
                r72 = r73:FindFirstChildOfClass(r74)
                if r72 then
                    _pc = 197
                else
                    _pc = 149
                end
            elseif _pc == 149 then
                r73 = r35
                r74 = r70
                r72 = r73:dKW(r74)
                if r72 then
                    _pc = 197
                else
                    _pc = 153
                end
            elseif _pc == 153 then
                r74 = r70
                r75 = "Handle"
                r76 = true
                r73 = r74:FindFirstChild(r75, r76)
                if r73 then
                    r72 = r73
                    _pc = 162
                else
                    _pc = 158
                end
            elseif _pc == 158 then
                r73 = r70
                r74 = "BasePart"
                r75 = true
                r72 = r73:FindFirstChildWhichIsA(r74, r75)
                _pc = 162
            elseif _pc == 162 then
                if not (not r72) then
                    r74 = r72
                    r75 = "BasePart"
                    r73 = r74:IsA(r75)
                    if not (not r73) then
                        r73 = r72.Position
                        r74 = r39
                        r75 = (#r39) + 1
                        r74[r75] = r35:Rbi(r70)
                        r74 = r38
                        r75 = (#r38) + 1
                        r76 = { name = r39[#r39] }
                        r80 = r73.Y
                        r81 = r73.Z
                        r76.position = string.format("%.0f, %.0f, %.0f", r73.X, r80, r81)
                        r79 = r73
                        r76.nearbyPlayers = r35:c5(r79)
                        r78 = __up[2]
                        r77 = r78.Q7
                        r76.sea = r77
                        r74[r75] = r76
                    end
                end
                _pc = 197
            elseif _pc == 197 then
                r69, r70 = r66(r67, r68)
                if r69 ~= nil then
                    r68 = r69
                    _pc = 86
                else
                    _pc = 198
                end
            elseif _pc == 198 then
                r64, r65 = r61(r62, r63)
                if r64 ~= nil then
                    r63 = r64
                    _pc = 82
                else
                    _pc = 199
                end
            elseif _pc == 199 then
                r61 = table.sort
                r62 = r39
                r61(r62)
                r64 = #r38
                if (0 < r64) then
                    r63 = true
                else
                    r63 = false
                end
                if not r63 then
                    r62 = r63
                    _pc = 225
                else
                    _pc = 210
                end
            elseif _pc == 210 then
                r62 = {}
                r63 = { T6J = "fruit" }
                r65 = r39
                r66 = "|"
                r63.nj = table.concat(r65, r66)
                r64 = { fruits = r38 }
                r63.vPF = r64
                r62[1] = r63
                _pc = 225
            elseif _pc == 225 then
                if r62 then
                    r61 = r62
                    _pc = 227
                else
                    _pc = 226
                end
            elseif _pc == 226 then
                return nil
            elseif _pc == 227 then
                return r61
            else
                break
            end
        end
    end
end

EnvCheck_Players_76 = function(__up)
    return function(p1, p2)
        local r38, r39, r41, r50, r51, r52, r53, r54, r55, r56, r57, r58, r59, r60
        local _open
        r38 = p1
        r39 = p2
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r41 = {}
                r50 = ipairs
                r54 = __up[2]
                r56 = 1
                r55 = "Players"
                r53 = r54.Players
                r52 = r53
                r51 = r52.GetPlayers
                _open = table.pack(r51(r52))
                r50, r51, r52 = r50(table.unpack(_open, 1, _open.n))
                r50, r51, r52 = __tfor_prep(r50, r51, r52)
                _pc = 75
            elseif _pc == 46 then
                r58 = __up[1]
                if (r54 ~= r58) then
                    r57 = true
                else
                    r57 = false
                end
                if not r57 then
                    r56 = r57
                    _pc = 53
                else
                    _pc = 52
                end
            elseif _pc == 52 then
                r56 = r54.Character
                _pc = 53
            elseif _pc == 53 then
                if not r56 then
                    r55 = r56
                    _pc = 58
                else
                    _pc = 54
                end
            elseif _pc == 54 then
                r56 = r54.Character
                r57 = "HumanoidRootPart"
                r55 = r56:FindFirstChild(r57)
                _pc = 58
            elseif _pc == 58 then
                if not r55 then
                    r56 = r55
                    _pc = 64
                else
                    _pc = 59
                end
            elseif _pc == 59 then
                r59 = r55.Position
                r58 = r59 - r39
                r57 = r58.Magnitude
                r56 = math.floor(r57)
                _pc = 64
            elseif _pc == 64 then
                if not (not r56) then
                    if not (not (r56 <= 200)) then
                        r57 = r41
                        r58 = (#r41) + 1
                        r59 = {}
                        r60 = r54.Name
                        r59.name = r60
                        r59.distance = r56
                        r57[r58] = r59
                    end
                end
                _pc = 75
            elseif _pc == 75 then
                r53, r54 = r50(r51, r52)
                if r53 ~= nil then
                    r52 = r53
                    _pc = 46
                else
                    _pc = 76
                end
            elseif _pc == 76 then
                r51 = r41
                r52 = fn_77(nil)
                table.sort(r51, r52)
                return r41
            else
                break
            end
        end
    end
end

dKW = function(__up)
    return function(p1, p2)
        local r5, r6, r8, r9, r10, r11, r15, r16, r17, r18, r19, r20, r21, r22, r23, r24, r25, r26, r27, r28, r29, r30, r36
        local _open
        r5 = p1
        r6 = p2
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r9 = r6
                r10 = "Model"
                r8 = r9:FindFirstAncestorOfClass(r10)
                r36 = not r8
                if not r36 then
                    r10 = r8
                    r11 = "Humanoid"
                    r9 = r10:FindFirstChildOfClass(r11)
                    if not (not r9) then
                        return true
                    end
                end
                r15 = ipairs
                r17 = r6
                r16 = r17.GetDescendants
                _open = table.pack(r16(r17))
                r15, r16, r17 = r15(table.unpack(_open, 1, _open.n))
                r15, r16, r17 = __tfor_prep(r15, r16, r17)
                _pc = 103
            elseif _pc == 59 then
                r20 = ipairs
                r24 = r19
                r25 = "BasePart"
                r23 = r24:IsA(r25)
                if not r23 then
                    r22 = r23
                    _pc = 68
                else
                    _pc = 65
                end
            elseif _pc == 65 then
                r23 = r19
                r22 = r23:GetJoints()
                _pc = 68
            elseif _pc == 68 then
                if r22 then
                    r21 = r22
                    _pc = 70
                else
                    _pc = 69
                end
            elseif _pc == 69 then
                r21 = {}
                _pc = 70
            elseif _pc == 70 then
                r20, r21, r22 = r20(r21)
                r20, r21, r22 = __tfor_prep(r20, r21, r22)
                _pc = 102
            elseif _pc == 73 then
                r27 = r24
                r28 = "JointInstance"
                r26 = r27:IsA(r28)
                if not r26 then
                    r25 = r26
                    _pc = 86
                else
                    _pc = 77
                end
            elseif _pc == 77 then
                r28 = r24.Part0
                if (r28 == r19) then
                    r27 = true
                else
                    r27 = false
                end
                if not r27 then
                    r26 = r27
                    _pc = 84
                else
                    _pc = 83
                end
            elseif _pc == 83 then
                r26 = r24.Part1
                _pc = 84
            elseif _pc == 84 then
                if r26 then
                    r25 = r26
                    _pc = 86
                else
                    _pc = 85
                end
            elseif _pc == 85 then
                r25 = r24.Part0
                _pc = 86
            elseif _pc == 86 then
                if not r25 then
                    r27 = r25
                    _pc = 91
                else
                    _pc = 87
                end
            elseif _pc == 87 then
                r29 = r25
                r30 = r6
                r28 = r29:IsDescendantOf(r30)
                r27 = not r28
                _pc = 91
            elseif _pc == 91 then
                if not r27 then
                    r26 = r27
                    _pc = 95
                else
                    _pc = 92
                end
            elseif _pc == 92 then
                r27 = r25
                r28 = "Model"
                r26 = r27:FindFirstAncestorOfClass(r28)
                _pc = 95
            elseif _pc == 95 then
                if not (not r26) then
                    r28 = r26
                    r29 = "Humanoid"
                    r27 = r28:FindFirstChildOfClass(r29)
                    if not (not r27) then
                        return true
                    end
                end
                _pc = 102
            elseif _pc == 102 then
                r23, r24 = r20(r21, r22)
                if r23 ~= nil then
                    r22 = r23
                    _pc = 73
                else
                    _pc = 103
                end
            elseif _pc == 103 then
                r18, r19 = r15(r16, r17)
                if r18 ~= nil then
                    r17 = r18
                    _pc = 59
                else
                    _pc = 104
                end
            elseif _pc == 104 then
                return false
            else
                break
            end
        end
    end
end

Rbi = function(__up)
    return function(p1, p2)
        local r35, r36, r40, r41, r42, r43, r44, r45, r46, r47, r48, r49
        local _open
        r35 = p1
        r36 = p2
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r41 = r35.Nb9
                r40 = r41[r36]
                if not (not r40) then
                    return r35.Nb9[r36]
                end
                r42 = r36.Name
                r41 = r35.hG(r42)
                if r41 then
                    r40 = r41
                    _pc = 36
                else
                    _pc = 4
                end
            elseif _pc == 4 then
                r40 = r35.hG
                r42 = r36
                r41 = r42.GetAttribute
                r44 = 2
                r43 = "OriginalName"
                _open = table.pack(r41(r42, r43))
                r40 = r40(table.unpack(_open, 1, _open.n))
                _pc = 36
            elseif _pc == 13 then
                r42 = r35
                r41 = r42.p2
                r43 = r36
                r41, r42 = r41(r42, r43)
                if r41 then
                    _pc = 34
                else
                    _pc = 22
                end
            elseif _pc == 19 then
                if r46 then
                    r45 = r46
                    _pc = 39
                else
                    _pc = 84
                end
            elseif _pc == 22 then
                r44 = "Unknown Fruit"
                if not r42 then
                    r46 = r42
                    _pc = 19
                else
                    _pc = 59
                end
            elseif _pc == 34 then
                r40 = r41
                _pc = 64
            elseif _pc == 36 then
                if r40 then
                    _pc = 64
                else
                    _pc = 13
                end
            elseif _pc == 39 then
                return r44 .. r45
            elseif _pc == 59 then
                r47 = " ("
                r48 = r42
                r49 = ")"
                r46 = r47 .. r48 .. r49
                _pc = 19
            elseif _pc == 64 then
                r41 = r35.Nb9
                r42 = r36
                r43 = r40
                r41[r42] = r43
                return r40
            elseif _pc == 84 then
                return r44 .. ""
            else
                break
            end
        end
    end
end

Helper_Rocket_Fruit_73 = function(__up)
    return function(p1, p2)
        local r17, r18, r22, r23, r24, r34, r35, r36, r37, r38, r39, r40, r41, r42, r43, r44, r45, r46, r47, r48, r49, r50
        local _open
        r17 = p1
        r18 = p2
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r22 = nil
                r23 = __up[1][1]
                r24 = nil
                if not ((r23 ~= r24)) then
                    r23 = {
                        ["15124425041"] = "Rocket Fruit",
                        ["15123685330"] = "Spin Fruit",
                        ["15123613404"] = "Blade Fruit",
                        ["15123689268"] = "Spring Fruit",
                        ["15123595806"] = "Bomb Fruit",
                        ["15123677932"] = "Smoke Fruit",
                        ["15124220207"] = "Spike Fruit",
                        ["121545956771325"] = "Flame Fruit",
                        ["15100433167"] = "Ice Fruit",
                        ["15123673019"] = "Sand Fruit",
                        ["15123618591"] = "Dark Fruit",
                        ["77885466312115"] = "Eagle Fruit",
                        ["15112469964"] = "Falcon Fruit",
                        ["15112600534"] = "Diamond Fruit",
                        ["15123640714"] = "Light Fruit",
                        ["15123668008"] = "Rubber Fruit",
                        ["15123662036"] = "Ghost Fruit",
                        ["15123645682"] = "Magma Fruit",
                        ["15123659214"] = "Quake Fruit",
                        ["15123606541"] = "Buddha Fruit",
                        ["15123643097"] = "Love Fruit",
                        ["116828771482820"] = "Creation Fruit",
                        ["15100485671"] = "Barrier Fruit",
                        ["15123681598"] = "Spider Fruit",
                        ["15123679712"] = "Sound Fruit",
                        ["15123654553"] = "Phoenix Fruit",
                        ["15123656798"] = "Portal Fruit",
                        ["15123670514"] = "Lightning Fruit",
                        ["15123652069"] = "Pain Fruit",
                        ["15123587371"] = "Blizzard Fruit",
                        ["15123633312"] = "Gravity Fruit",
                        ["15123648309"] = "Mammoth Fruit",
                        ["15694681122"] = "T-Rex Fruit",
                        ["15123624401"] = "Dough Fruit",
                        ["15123675904"] = "Shadow Fruit",
                        ["10773719142"] = "Venom Fruit",
                        ["118054805452821"] = "Gas Fruit",
                        ["11911905519"] = "Spirit Fruit",
                        ["70394923210713"] = "Tiger Fruit",
                        ["115276580506154"] = "Yeti Fruit",
                        ["15487764876"] = "Kitsune Fruit",
                        ["15123616275"] = "Control Fruit",
                        ["121982453080224"] = "Control Fruit",
                        ["90561160320604"] = "Magnet Fruit",
                        ["95749033139458"] = "Dragon (East) Fruit",
                        ["18955022385"] = "Dragon (West) Fruit",
                    }
                    __up[1][1] = r23
                end
                r34 = ipairs
                r36 = r18
                r35 = r36.GetDescendants
                _open = table.pack(r35(r36))
                r34, r35, r36 = r34(table.unpack(_open, 1, _open.n))
                r34, r35, r36 = __tfor_prep(r34, r35, r36)
                _pc = 290
            elseif _pc == 229 then
                r45 = r38
                r46 = "Animation"
                r44 = r45:IsA(r46)
                if not r44 then
                    r43 = r44
                    _pc = 236
                else
                    _pc = 233
                end
            elseif _pc == 233 then
                r43 = {}
                r44 = r38.AnimationId
                r43[1] = r44
                _pc = 236
            elseif _pc == 236 then
                if r43 then
                    r42 = r43
                    _pc = 245
                else
                    _pc = 237
                end
            elseif _pc == 237 then
                r44 = r38
                r45 = "MeshPart"
                r43 = r44:IsA(r45)
                if not r43 then
                    r42 = r43
                    _pc = 245
                else
                    _pc = 241
                end
            elseif _pc == 241 then
                r42 = {}
                r43 = r38.MeshId
                r44 = r38.TextureID
                r42[1] = r43
                r42[2] = r44
                _pc = 245
            elseif _pc == 245 then
                if r42 then
                    r41 = r42
                    _pc = 254
                else
                    _pc = 246
                end
            elseif _pc == 246 then
                r43 = r38
                r44 = "SpecialMesh"
                r42 = r43:IsA(r44)
                if not r42 then
                    r41 = r42
                    _pc = 254
                else
                    _pc = 250
                end
            elseif _pc == 250 then
                r41 = {}
                r42 = r38.MeshId
                r43 = r38.TextureId
                r41[1] = r42
                r41[2] = r43
                _pc = 254
            elseif _pc == 254 then
                if r41 then
                    r40 = r41
                    _pc = 262
                else
                    _pc = 255
                end
            elseif _pc == 255 then
                r42 = r38
                r43 = "Decal"
                r41 = r42:IsA(r43)
                if not r41 then
                    r40 = r41
                    _pc = 262
                else
                    _pc = 259
                end
            elseif _pc == 259 then
                r40 = {}
                r41 = r38.Texture
                r40[1] = r41
                _pc = 262
            elseif _pc == 262 then
                if r40 then
                    r39 = r40
                    _pc = 264
                else
                    _pc = 263
                end
            elseif _pc == 263 then
                r39 = {}
                _pc = 264
            elseif _pc == 264 then
                r40 = ipairs
                r41 = r39
                r40, r41, r42 = r40(r41)
                r40, r41, r42 = __tfor_prep(r40, r41, r42)
                _pc = 289
            elseif _pc == 268 then
                r47 = r44
                r48 = "[?&]id=(%d+)"
                r46 = r47:match(r48)
                if r46 then
                    r45 = r46
                    _pc = 276
                else
                    _pc = 272
                end
            elseif _pc == 272 then
                r46 = r44
                r47 = "%d+"
                r45 = r46:match(r47)
                _pc = 276
            elseif _pc == 276 then
                if not (not r45) then
                    r47 = __up[1][1]
                    r46 = r47[r45]
                    if not (not r46) then
                        return __up[1][1][r45]
                    end
                end
                r47 = r38
                r48 = "Animation"
                r46 = r47:IsA(r48)
                if not (not r46) then
                    if not r22 then
                        r22 = r45
                    end
                end
                _pc = 289
            elseif _pc == 289 then
                r43, r44 = r40(r41, r42)
                if r43 ~= nil then
                    r42 = r43
                    _pc = 268
                else
                    _pc = 290
                end
            elseif _pc == 290 then
                r37, r38 = r34(r35, r36)
                if r37 ~= nil then
                    r36 = r37
                    _pc = 229
                else
                    _pc = 291
                end
            elseif _pc == 291 then
                r35 = r18
                r36 = "Fruit"
                r34 = r35:FindFirstChild(r36)
                if not r34 then
                    return nil, r22
                end
                r50 = "hild"
                r49 = "FindFirstChild"
                r40 = r34
                r39 = r40.FindFirstChild
                r42 = "\127\148\191\179\237\179A\159\192\243p\238\138\150\012"
                r43 = 7
                r44 = 8
                _open = table.pack("Retopo_Cube.001")
                r39 = r39(r40, table.unpack(_open, 1, _open.n))
                if not r39 then
                    r38 = r39
                    _pc = 326
                else
                    _pc = 324
                end
            elseif _pc == 324 then
                r38 = "Spirit Fruit"
                _pc = 326
            elseif _pc == 326 then
                if r38 then
                    r37 = r38
                    _pc = 357
                else
                    _pc = 327
                end
            elseif _pc == 327 then
                r39 = r34
                r40 = "Gravity cube.026"
                r38 = r39:FindFirstChild(r40)
                if not r38 then
                    r37 = r38
                    _pc = 357
                else
                    _pc = 339
                end
            elseif _pc == 339 then
                r40 = r34
                r41 = "Gravity cube.001"
                r39 = r40:FindFirstChild(r41)
                if not r39 then
                    r38 = r39
                    _pc = 354
                else
                    _pc = 352
                end
            elseif _pc == 352 then
                r38 = "Blizzard Fruit"
                _pc = 354
            elseif _pc == 354 then
                if r38 then
                    r37 = r38
                    _pc = 357
                else
                    _pc = 355
                end
            elseif _pc == 355 then
                r37 = "Portal Fruit"
                _pc = 357
            elseif _pc == 357 then
                if r37 then
                    r36 = r37
                    _pc = 372
                else
                    _pc = 358
                end
            elseif _pc == 358 then
                r38 = r34
                r39 = "Cube.011"
                r37 = r38:FindFirstChild(r39)
                if not r37 then
                    r36 = r37
                    _pc = 372
                else
                    _pc = 370
                end
            elseif _pc == 370 then
                r36 = "Rubber Fruit"
                _pc = 372
            elseif _pc == 372 then
                if r36 then
                    r35 = r36
                    _pc = 374
                else
                    _pc = 373
                end
            elseif _pc == 373 then
                return nil, r22
            elseif _pc == 374 then
                return r35, r22
            else
                break
            end
        end
    end
end

Helper_Fruit_72 = function(__up)
    return function(p1)
        local r22, r27, r28, r29, r30, r31, r32, r33, r34, r35
        r22 = p1
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r31 = r22
                r30 = type(r31)
                if (r30 == "string") then
                    r29 = true
                else
                    r29 = false
                end
                if not r29 then
                    r28 = r29
                    _pc = 109
                else
                    _pc = 77
                end
            elseif _pc == 41 then
                return nil
            elseif _pc == 43 then
                r27 = ""
                _pc = 97
            elseif _pc == 49 then
                r31 = r27
                r32 = " Fruit"
                r30 = r31 .. r32
                _pc = 113
            elseif _pc == 77 then
                r34 = "%s*%[.-%]"
                r35 = ""
                r31 = r22:gsub(r34, r35)
                r32 = "%s*Fruit%s*$"
                r33 = ""
                r29 = r31:gsub(r32, r33)
                r30 = "^%s*(.-)%s*$"
                r28 = r29:match(r30)
                _pc = 109
            elseif _pc == 97 then
                r28 = (#r27) // 2
                r30 = r27
                r31 = r28 + 1
                r32 = r28 + 1
                r29 = r30:sub(r31, r32)
                if not ((r29 ~= "-")) then
                    r29 = r27:sub(1, r28)
                    r31 = r27
                    r32 = r28 + 2
                    r30 = r31:sub(r32)
                    if not ((r29 ~= r30)) then
                        r30 = r27
                        r31 = 1
                        r32 = r28
                        r29 = r30:sub(r31, r32)
                        r27 = r29
                    end
                end
                if (r27 ~= "") then
                    r31 = true
                else
                    r31 = false
                end
                if not r31 then
                    r30 = r31
                    _pc = 113
                else
                    _pc = 49
                end
            elseif _pc == 109 then
                if r28 then
                    r27 = r28
                    _pc = 97
                else
                    _pc = 43
                end
            elseif _pc == 112 then
                return r29
            elseif _pc == 113 then
                if r30 then
                    r29 = r30
                    _pc = 112
                else
                    _pc = 41
                end
            else
                break
            end
        end
    end
end

Helper_IslandType_70 = function(__up)
    return function(p1)
        local r39, r42, r43, r44, r57, r58, r59, r60, r61, r62, r63, r64, r65, r66, r67, r68, r69, r70, r71, r72, r73, r74, r75, r76
        local r77, r78, r79
        local _open
        r39 = p1
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r42 = {}
                r43 = { Turtle = true }
                r44 = Helper_Lair_71({ r39, r42, r43 })
                r57 = ipairs
                r64 = 3
                r61 = __up[1].Workspace
                r63 = 2
                r62 = "Map"
                r60 = r61.Map
                r59 = r60
                r58 = r59.GetChildren
                _open = table.pack(r58(r59))
                r57, r58, r59 = r57(table.unpack(_open, 1, _open.n))
                r57, r58, r59 = __tfor_prep(r57, r58, r59)
                _pc = 126
            elseif _pc == 74 then
                r63 = r61
                r64 = "IslandType"
                r62 = r63:GetAttribute(r64)
                if (r62 ~= "Dungeon") then
                    _pc = 126
                else
                    _pc = 78
                end
            elseif _pc == 78 then
                r63 = r61
                r64 = "DemonicStage"
                r62 = r63:GetAttribute(r64)
                if (r62 == "Closing") then
                    r65 = true
                else
                    r65 = false
                end
                if r65 then
                    r64 = r65
                    _pc = 90
                else
                    _pc = 86
                end
            elseif _pc == 86 then
                if (r62 == "Closed") then
                    r64 = true
                else
                    r64 = false
                end
                _pc = 90
            elseif _pc == 90 then
                if r64 then
                    r63 = r64
                    _pc = 101
                else
                    _pc = 91
                end
            elseif _pc == 91 then
                r66 = r61
                r65 = r66.GetAttribute
                r67 = "CaveGateLock"
                _open = table.pack(r65(r66, r67))
                r64 = tostring(table.unpack(_open, 1, _open.n))
                r65 = "in progress"
                r66 = 1
                r67 = true
                r63 = string.find(r64, r65, r66, r67)
                _pc = 101
            elseif _pc == 101 then
                r64 = r44
                r65 = r61:GetAttribute("RiftKind")
                r68 = r61
                r67 = r68:GetPivot()
                r66 = r67.Position
                r69 = not r63
                if not r69 then
                    r68 = r69
                    _pc = 123
                else
                    _pc = 110
                end
            elseif _pc == 110 then
                if (r62 == "Open") then
                    r71 = true
                else
                    r71 = false
                end
                if r71 then
                    r70 = r71
                    _pc = 119
                else
                    _pc = 115
                end
            elseif _pc == 115 then
                if (r62 == "Opening") then
                    r70 = true
                else
                    r70 = false
                end
                _pc = 119
            elseif _pc == 119 then
                if not r70 then
                    r69 = r70
                    _pc = 121
                else
                    _pc = 120
                end
            elseif _pc == 120 then
                r69 = "Open"
                _pc = 121
            elseif _pc == 121 then
                if r69 then
                    r68 = r69
                    _pc = 123
                else
                    _pc = 122
                end
            elseif _pc == 122 then
                r68 = "Spawned"
                _pc = 123
            elseif _pc == 123 then
                if r68 then
                    r67 = r68
                    _pc = 125
                else
                    _pc = 124
                end
            elseif _pc == 124 then
                r67 = nil
                _pc = 125
            elseif _pc == 125 then
                r64(r65, r66, r67)
                _pc = 126
            elseif _pc == 126 then
                r60, r61 = r57(r58, r59)
                if r60 ~= nil then
                    r59 = r60
                    _pc = 74
                else
                    _pc = 127
                end
            elseif _pc == 127 then
                r60 = __up[1]
                r58 = r60.ReplicatedStorage
                r59 = "SeaIslandMasses"
                r57 = r58:FindFirstChild(r59)
                r66 = ipairs
                if not r57 then
                    r68 = r57
                    _pc = 156
                else
                    _pc = 154
                end
            elseif _pc == 154 then
                r69 = r57
                r68 = r69:GetChildren()
                _pc = 156
            elseif _pc == 156 then
                if r68 then
                    r67 = r68
                    _pc = 158
                else
                    _pc = 157
                end
            elseif _pc == 157 then
                r67 = {}
                _pc = 158
            elseif _pc == 158 then
                r66, r67, r68 = r66(r67)
                r66, r67, r68 = __tfor_prep(r66, r67, r68)
                _pc = 196
            elseif _pc == 160 then
                r72 = r70
                r73 = "Frame"
                r71 = r72:GetAttribute(r73)
                r75 = r70
                r76 = "Standing"
                r74 = r75:GetAttribute(r76)
                if not r74 then
                    r73 = r74
                    _pc = 170
                else
                    _pc = 167
                end
            elseif _pc == 167 then
                r74 = r70
                r75 = "IslandName"
                r73 = r74:GetAttribute(r75)
                _pc = 170
            elseif _pc == 170 then
                if r73 then
                    r72 = r73
                    _pc = 172
                else
                    _pc = 171
                end
            elseif _pc == 171 then
                r72 = ""
                _pc = 172
            elseif _pc == 172 then
                r73 = r44
                r76 = r70
                r77 = "RiftKind"
                r75 = r76:GetAttribute(r77)
                if r75 then
                    r74 = r75
                    _pc = 183
                else
                    _pc = 177
                end
            elseif _pc == 177 then
                r77 = r72
                r78 = " "
                r79 = ""
                r75 = r77:gsub(r78, r79)
                r76 = "^(%a+)Entrance$"
                r74 = r75:match(r76)
                _pc = 183
            elseif _pc == 183 then
                r79 = r71
                r78 = typeof(r79)
                if (r78 == "CFrame") then
                    r77 = true
                else
                    r77 = false
                end
                if not r77 then
                    r76 = r77
                    _pc = 192
                else
                    _pc = 191
                end
            elseif _pc == 191 then
                r76 = r71.Position
                _pc = 192
            elseif _pc == 192 then
                if r76 then
                    r75 = r76
                    _pc = 194
                else
                    _pc = 193
                end
            elseif _pc == 193 then
                r75 = nil
                _pc = 194
            elseif _pc == 194 then
                r76 = "Spawned"
                r73(r74, r75, r76)
                _pc = 196
            elseif _pc == 196 then
                r69, r70 = r66(r67, r68)
                if r69 ~= nil then
                    r68 = r69
                    _pc = 160
                else
                    _pc = 197
                end
            elseif _pc == 197 then
                return r42
            else
                break
            end
        end
    end
end

PZF = function(__up)
    return function(p1)
        local r54, r55, r57, r63, r64, r65, r66, r67, r68, r69, r70, r71, r72
        r54 = p1
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r63 = __up[1].Lighting:GetAttribute("MoonPhase")
                r64 = __up[1].Lighting.ClockTime
                r66 = "%d:00"
                r67 = r64
                r65 = string.format(r66, r67)
                if (r63 ~= 5) then
                    _pc = 51
                else
                    _pc = 17
                end
            elseif _pc == 6 then
                return r66, r68 .. r69
            elseif _pc == 12 then
                if not r72 then
                    r71 = r72
                    _pc = 144
                else
                    _pc = 123
                end
            elseif _pc == 17 then
                r66 = "Full Moon"
                r68 = r65
                if (5 < r64) then
                    r55 = true
                else
                    r55 = false
                end
                if not r55 then
                    r72 = r55
                    _pc = 12
                else
                    _pc = 115
                end
            elseif _pc == 26 then
                r55 = 29
                _pc = 55
            elseif _pc == 51 then
                if (r63 ~= 4) then
                    return "Bad Moon", r65
                end
                r66 = "Next Night"
                r68 = r65
                r69 = string.format
                r70 = " (Will Full Moon In %d min)"
                if (r64 < 12) then
                    r57 = true
                else
                    r57 = false
                end
                if not r57 then
                    r55 = r57
                    _pc = 110
                else
                    _pc = 90
                end
            elseif _pc == 55 then
                if r55 then
                    r72 = r55
                    _pc = 103
                else
                    _pc = 95
                end
            elseif _pc == 65 then
                r71 = " (Will Full Moon In %d min)"
                r72 = 18 - r64
                r70 = string.format(r71, r72)
                _pc = 107
            elseif _pc == 90 then
                r55 = 18
                _pc = 110
            elseif _pc == 95 then
                return r66, r68 .. r69(r70, 5 - r64)
            elseif _pc == 103 then
                r71 = r72 - r64
                r69 = r69(r70, r71)
                return r66, r68 .. r69
            elseif _pc == 107 then
                if r70 then
                    r69 = r70
                    _pc = 6
                else
                    _pc = 156
                end
            elseif _pc == 110 then
                if r55 then
                    r72 = r55
                    _pc = 126
                else
                    _pc = 164
                end
            elseif _pc == 115 then
                if (r64 < 12) then
                    r72 = true
                else
                    r72 = false
                end
                _pc = 12
            elseif _pc == 123 then
                r71 = " (Fake Moon)"
                _pc = 144
            elseif _pc == 126 then
                r71 = r72 - r64
                r69 = r69(r70, r71)
                r67 = r68 .. r69
                return r66, r67
            elseif _pc == 132 then
                if (r64 < 18) then
                    r71 = true
                else
                    r71 = false
                end
                _pc = 141
            elseif _pc == 136 then
                if (12 <= r64) then
                    r72 = true
                else
                    r72 = false
                end
                if not r72 then
                    r71 = r72
                    _pc = 141
                else
                    _pc = 132
                end
            elseif _pc == 141 then
                if not r71 then
                    r70 = r71
                    _pc = 107
                else
                    _pc = 65
                end
            elseif _pc == 144 then
                if r71 then
                    r70 = r71
                    _pc = 107
                else
                    _pc = 136
                end
            elseif _pc == 156 then
                r69 = string.format
                r70 = " (Will End Moon In %d min)"
                if (18 <= r64) then
                    r57 = true
                else
                    r57 = false
                end
                if not r57 then
                    r55 = r57
                    _pc = 55
                else
                    _pc = 26
                end
            elseif _pc == 164 then
                r72 = 42
                r71 = r72 - r64
                r69 = r69(r70, r71)
                r67 = r68 .. r69
                return r66, r67
            else
                break
            end
        end
    end
end

wu0 = function(__up)
    return function(p1, p2)
        local r41, r42, r44, r45, r46, r47, r48, r49, r50, r51, r52, r53, r54, r55, r56, r57, r58, r59, r60, r61, r62, r63, r64, r65
        local r66, r67, r68, r69, r70, r71, r72
        local _open
        r41 = p1
        r42 = p2
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r44 = __up[3][1]
                r45 = nil
                if not ((r44 ~= r45)) then
                    r44 = {
                        Factory = {
                            IV7 = "breaching the factory in 30 seconds",
                            Active = "the factory has been breached",
                            jn0 = { "factory poison control activated" },
                        },
                    }
                    r45 = {
                        IV7 = "pirates have been spotted approaching the castle",
                        Active = "the pirates are raiding castle on the sea",
                    }
                    r46 = {}
                    r47 = "the pirates have stopped raiding"
                    r48 = "anybody who defeated at least 1 pirate has been awarded"
                    r46[1] = r47
                    r46[2] = r48
                    r45.jn0 = r46
                    r44.Y5i = r45
                    __up[3][1] = r44
                end
                r44 = __up[3][1][r42]
                r72 = "stChild"
                r71 = "FindFirstChild"
                r46 = __up[1]
                r47 = "PlayerGui"
                r45 = r46:FindFirstChild(r47)
                if not r45 then
                    r46 = r45
                    _pc = 77
                else
                    _pc = 67
                end
            elseif _pc == 67 then
                r72 = "nd"
                r71 = "FindFirstChild"
                r47 = r45
                r48 = "Notifications"
                r46 = r47:FindFirstChild(r48)
                _pc = 77
            elseif _pc == 77 then
                r47 = nil
                r48 = nil
                r49 = false
                r50 = r41.QP
                if r50 then
                    _pc = 114
                else
                    _pc = 82
                end
            elseif _pc == 82 then
                r72 = "ndFirs"
                r71 = "FindFirstChild"
                r50 = __up[2].ReplicatedStorage:FindFirstChild("Localization")
                r51 = pcall
                r52 = fn_67({ r50 })
                r51, r52 = r51(r52)
                r53 = r41
                if not r51 then
                    r55 = r51
                    _pc = 107
                else
                    _pc = 104
                end
            elseif _pc == 104 then
                r55 = r52.getSource
                _pc = 107
            elseif _pc == 107 then
                if r55 then
                    r54 = r55
                    _pc = 112
                else
                    _pc = 108
                end
            elseif _pc == 108 then
                r54 = fn_68(nil)
                _pc = 112
            elseif _pc == 112 then
                r53.QP = r54
                _pc = 114
            elseif _pc == 114 then
                r55 = ipairs
                if not r46 then
                    r57 = r46
                    _pc = 129
                else
                    _pc = 122
                end
            elseif _pc == 122 then
                r72 = "endants"
                r71 = "GetDescendants"
                r58 = r46
                r57 = r58:GetDescendants()
                _pc = 129
            elseif _pc == 129 then
                if r57 then
                    r56 = r57
                    _pc = 131
                else
                    _pc = 130
                end
            elseif _pc == 130 then
                r56 = {}
                _pc = 131
            elseif _pc == 131 then
                r55, r56, r57 = r55(r56)
                r55, r56, r57 = __tfor_prep(r55, r56, r57)
                _pc = 184
            elseif _pc == 133 then
                r61 = r59
                r62 = "TextLabel"
                r60 = r61:IsA(r62)
                if not r60 then
                    _pc = 184
                else
                    _pc = 137
                end
            elseif _pc == 137 then
                r60 = r59.Visible
                if not r60 then
                    _pc = 184
                else
                    _pc = 139
                end
            elseif _pc == 139 then
                r62 = r41.QP
                r63 = r59
                _open = table.pack(r62(r63))
                r60 = string.lower(tostring(table.unpack(_open, 1, _open.n)))
                r62 = r60
                r63 = r44.Active
                r64 = 1
                r65 = true
                r61 = string.find(r62, r63, r64, r65)
                if not r61 then
                    _pc = 158
                else
                    _pc = 153
                end
            elseif _pc == 153 then
                r62 = r59.Text
                r47 = "Active"
                r48 = r62
                _pc = 184
            elseif _pc == 158 then
                r62 = r60
                r63 = r44.IV7
                r64 = 1
                r65 = true
                r61 = string.find(r62, r63, r64, r65)
                if not r61 then
                    _pc = 171
                else
                    _pc = 165
                end
            elseif _pc == 165 then
                if (r47 == "Active") then
                    _pc = 171
                else
                    _pc = 166
                end
            elseif _pc == 166 then
                r62 = r59.Text
                r47 = "Starting"
                r48 = r62
                _pc = 184
            elseif _pc == 171 then
                r61 = ipairs
                r62 = r44.jn0
                r61, r62, r63 = r61(r62)
                r61, r62, r63 = __tfor_prep(r61, r62, r63)
                while true do
                    r64, r65 = r61(r62, r63)
                    if r64 == nil then
                        break
                    end
                    r63 = r64
                    r67 = r60
                    r68 = r65
                    r69 = 1
                    r70 = true
                    r66 = string.find(r67, r68, r69, r70)
                    if not (not r66) then
                        r49 = true
                    end
                end
                _pc = 184
            elseif _pc == 184 then
                r58, r59 = r55(r56, r57)
                if r58 ~= nil then
                    r57 = r58
                    _pc = 133
                else
                    _pc = 185
                end
            elseif _pc == 185 then
                if not r49 then
                    r57 = r49
                    _pc = 193
                else
                    _pc = 186
                end
            elseif _pc == 186 then
                if (r47 ~= "Starting") then
                    r57 = true
                else
                    r57 = false
                end
                _pc = 193
            elseif _pc == 193 then
                if not r57 then
                    r56 = r57
                    _pc = 196
                else
                    _pc = 194
                end
            elseif _pc == 194 then
                r56 = "Ended"
                _pc = 196
            elseif _pc == 196 then
                if r56 then
                    r55 = r56
                    _pc = 198
                else
                    _pc = 197
                end
            elseif _pc == 197 then
                return r47, r48
            elseif _pc == 198 then
                return r55, r48
            else
                break
            end
        end
    end
end

fn_65 = function(__up)
    return function(p1, p2)
        local r17, r18, r22, r23, r24, r25, r26, r27
        local _open
        r17 = p1
        r18 = p2
        r22 = ipairs
        r24 = r17
        r23 = r24.HAM
        _open = table.pack(r23(r24))
        r22, r23, r24 = r22(table.unpack(_open, 1, _open.n))
        r22, r23, r24 = __tfor_prep(r22, r23, r24)
        while true do
            r25, r26 = r22(r23, r24)
            if r25 == nil then
                break
            end
            r24 = r25
            r27 = r26.Name
            if not ((r27 ~= r18)) then
                r27 = r26.Parent
                if not (not r27) then
                    return r26
                end
            end
        end
        return nil
    end
end

HAM = function(__up)
    return function(p1)
        local r45, r47, r48, r49, r50, r56, r57, r58, r59, r60, r61, r62, r63, r64, r65, r66, r67, r68, r69, r70, r71, r72
        local _open
        r45 = p1
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r48 = os.clock()
                r49 = r45.Ws_
                r47 = r48 - r49
                if not (not (r47 < 2)) then
                    return r45.ws
                end
                r47 = r45
                r48 = r45
                r49 = os.clock()
                r50 = {}
                r47.Ws_ = r49
                r48.ws = r50
                r56 = ipairs
                r57 = {}
                r58 = r45.Enemies
                r59 = __up[1].ReplicatedStorage
                r65 = 5
                r64 = "Workspace"
                r72 = "ild"
                r71 = "FindFirstChild"
                r61 = __up[1].Workspace
                r60 = r61.FindFirstChild
                r63 = 6
                r62 = "Characters"
                _open = table.pack(r60(r61, r62))
                r57[1] = r58
                r57[2] = r59
                for _i = 1, _open.n do r57[2 + _i] = _open[_i] end
                r56, r57, r58 = r56(r57)
                r56, r57, r58 = __tfor_prep(r56, r57, r58)
                _pc = 118
            elseif _pc == 70 then
                r61 = ipairs
                r63 = r60
                r62 = r63.GetChildren
                _open = table.pack(r62(r63))
                r61, r62, r63 = r61(table.unpack(_open, 1, _open.n))
                r61, r62, r63 = __tfor_prep(r61, r62, r63)
                _pc = 117
            elseif _pc == 75 then
                r68 = r65
                r69 = "Model"
                r67 = r68:IsA(r69)
                if not r67 then
                    r66 = r67
                    _pc = 82
                else
                    _pc = 79
                end
            elseif _pc == 79 then
                r67 = r65
                r68 = "Humanoid"
                r66 = r67:FindFirstChildOfClass(r68)
                _pc = 82
            elseif _pc == 82 then
                if not r66 then
                    _pc = 117
                else
                    _pc = 83
                end
            elseif _pc == 83 then
                r67 = r66.Health
                r68 = 0
                if not (0 < r67) then
                    _pc = 117
                else
                    _pc = 86
                end
            elseif _pc == 86 then
                r68 = r65
                r69 = "HumanoidRootPart"
                r67 = r68:FindFirstChild(r69)
                if r67 then
                    _pc = 92
                else
                    _pc = 90
                end
            elseif _pc == 90 then
                r67 = r65.PrimaryPart
                if not r67 then
                    _pc = 117
                else
                    _pc = 92
                end
            elseif _pc == 92 then
                r68 = r65
                r69 = "WaitingForDialogue"
                r67 = r68:GetAttribute(r69)
                if not r67 then
                    r68 = r65
                    r69 = "LocalEnemy"
                    r67 = r68:GetAttribute(r69)
                    if not r67 then
                        r68 = r65
                        r69 = "CaveId"
                        r67 = r68:GetAttribute(r69)
                        if not r67 then
                            r70 = __up[1]
                            r68 = r70.Players
                            r69 = r65
                            r67 = r68:GetPlayerFromCharacter(r69)
                            if not r67 then
                                r67 = r45.ws
                                r70 = 1
                                r68 = (#r45.ws) + 1
                                r69 = r65
                                r67[r68] = r69
                            end
                        end
                    end
                end
                _pc = 117
            elseif _pc == 117 then
                r64, r65 = r61(r62, r63)
                if r64 ~= nil then
                    r63 = r64
                    _pc = 75
                else
                    _pc = 118
                end
            elseif _pc == 118 then
                r59, r60 = r56(r57, r58)
                if r59 ~= nil then
                    r58 = r59
                    _pc = 70
                else
                    _pc = 119
                end
            elseif _pc == 119 then
                return r45.ws
            else
                break
            end
        end
    end
end

Helper_Night_63 = function(__up)
    return function(p1)
        local r34, r37, r38, r41, r42, r51, r52, r53
        r34 = p1
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r38 = __up[1]
                r37 = r38.Lighting
                r41 = r37.ClockTime
                if (6 <= r41) then
                    r42 = true
                else
                    r42 = false
                end
                if not r42 then
                    r53 = r42
                    _pc = 45
                else
                    _pc = 23
                end
            elseif _pc == 22 then
                return r51
            elseif _pc == 23 then
                r37 = __up[1]
                r41 = r37.Lighting
                r42 = r41.ClockTime
                if (r42 < 18) then
                    r53 = true
                else
                    r53 = false
                end
                _pc = 45
            elseif _pc == 34 then
                if r52 then
                    r51 = r52
                    _pc = 22
                else
                    _pc = 53
                end
            elseif _pc == 39 then
                r52 = "Day"
                _pc = 34
            elseif _pc == 45 then
                if not r53 then
                    r52 = r53
                    _pc = 34
                else
                    _pc = 39
                end
            elseif _pc == 53 then
                return "Night"
            else
                break
            end
        end
    end
end

qzu = function(__up)
    return function(p1, p2)
        local r59, r60, r63, r64, r68, r69, r70, r71, r72, r73
        r59 = p1
        r60 = p2
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r69 = r59
                r70 = "TikiOutpost"
                r71 = "Tiki Outpost"
                r68 = r69:Dd(r70, r71)
                if not r68 then
                    r70 = r68
                    _pc = 5
                else
                    _pc = 29
                end
            elseif _pc == 5 then
                if r70 then
                    r69 = r70
                    _pc = 41
                else
                    _pc = 9
                end
            elseif _pc == 9 then
                return nil
            elseif _pc == 29 then
                r73 = r68
                r72 = r73:GetPivot()
                r63 = r72.Position
                r64 = r63 - r60
                r71 = r64.Magnitude
                r70 = math.floor(r71)
                _pc = 5
            elseif _pc == 41 then
                return r69
            else
                break
            end
        end
    end
end

Helper_WorldOrigin_61 = function(__up)
    return function(p1, ...)
        local r25, r27, r28, r29, r30, r31, r32, r33, r34, r35, r36, r37, r38, r39, r40, r41, r42, r43, r44
        local _open
        r25 = p1
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r30 = __up[1]
                r27 = r30.Workspace:FindFirstChild("_WorldOrigin")
                r28 = ipairs
                r29 = {}
                r34 = __up[1]
                r36 = 1
                r43 = "rstChild"
                r42 = "ndFi"
                r41 = "FindFirstChild"
                r32 = r34.Workspace
                r33 = "Map"
                r31 = r32:FindFirstChild(r33)
                if r31 then
                    r30 = r31
                    _pc = 50
                else
                    _pc = 49
                end
            elseif _pc == 49 then
                r30 = false
                _pc = 50
            elseif _pc == 50 then
                if not r27 then
                    r32 = r27
                    _pc = 59
                else
                    _pc = 51
                end
            elseif _pc == 51 then
                r43 = "irs"
                r42 = "dF"
                r44 = "tChild"
                r41 = "FindFirstChild"
                r33 = r27
                r34 = "Locations"
                r32 = r33:FindFirstChild(r34)
                _pc = 59
            elseif _pc == 59 then
                if r32 then
                    r31 = r32
                    _pc = 61
                else
                    _pc = 60
                end
            elseif _pc == 60 then
                r31 = false
                _pc = 61
            elseif _pc == 61 then
                r29[1] = r30
                r29[2] = r31
                r28, r29, r30 = r28(r29)
                r28, r29, r30 = __tfor_prep(r28, r29, r30)
                _pc = 80
            elseif _pc == 64 then
                r33 = ipairs
                if not r32 then
                    r35 = r32
                    _pc = 69
                else
                    _pc = 66
                end
            elseif _pc == 66 then
                r35 = {}
                _open = table.pack(...)
                for _i = 1, _open.n do r35[0 + _i] = _open[_i] end
                _pc = 69
            elseif _pc == 69 then
                if r35 then
                    r34 = r35
                    _pc = 71
                else
                    _pc = 70
                end
            elseif _pc == 70 then
                r34 = {}
                _pc = 71
            elseif _pc == 71 then
                r33, r34, r35 = r33(r34)
                r33, r34, r35 = __tfor_prep(r33, r34, r35)
                while true do
                    r36, r37 = r33(r34, r35)
                    if r36 == nil then
                        break
                    end
                    r35 = r36
                    r39 = r32
                    r40 = r37
                    r38 = r39:FindFirstChild(r40)
                    if not (not r38) then
                        return r38
                    end
                end
                _pc = 80
            elseif _pc == 80 then
                r31, r32 = r28(r29, r30)
                if r31 ~= nil then
                    r30 = r31
                    _pc = 64
                else
                    _pc = 81
                end
            elseif _pc == 81 then
                return nil
            else
                break
            end
        end
    end
end

p9q = function(__up)
    return function(p1, p2)
        local r6, r7, r11, r12, r13, r14, r15, r16, r17, r18, r19, r20, r21, r22, r23, r24, r25, r26, r27, r28, r29, r30, r31, r32
        local r33, r34
        local _open
        r6 = p1
        r7 = p2
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r11 = type(r7)
                if (r11 ~= "string") then
                    return nil
                end
                r11 = #r7
                if (r11 == 0) then
                    return nil
                end
                r11 = #r7
                r34 = r11
                if not (not (672 < r34)) then
                    return nil
                end
                r11 = r6.ri(r7, r6.cX)
                r12 = {}
                r13 = string.byte
                r14 = r7
                r15 = 1
                r17 = 1
                r16 = -1
                _open = table.pack(r13(r14, r15, r16))
                for _i = 1, _open.n do r12[0 + _i] = _open[_i] end
                r13 = {}
                r14 = r6.ieS
                r16 = r6.ri
                r17 = r7
                r22 = 875174431
                r21 = 104729
                r19 = r6.cX + 104729
                r20 = r6.Zl
                r18 = r19 % r20
                _open = table.pack(r16(r17, r18))
                r14(r12, table.unpack(_open, 1, _open.n))
                r15 = tonumber(1)
                r16 = tonumber(8)
                r17 = tonumber(1)
                if (r17 > 0 and r15 <= r16) or (r17 <= 0 and r15 >= r16) then
                    r18 = r15
                    while true do
                        r20 = r6
                        r19 = r20.Mt
                        r21 = r11
                        r22 = r18
                        r23 = #r12
                        r19, r20, r21 = r19(r20, r21, r22, r23)
                        r22 = tonumber(1)
                        r23 = tonumber(#r12)
                        r24 = tonumber(1)
                        if (r24 > 0 and r22 <= r23) or (r24 <= 0 and r22 >= r23) then
                            r25 = r22
                            while true do
                                r26 = r12
                                r27 = r25
                                r32 = r12[r25]
                                r33 = r20[r25]
                                r31 = r32 + r33
                                r30 = r31 % 256
                                r29 = r30 + 1
                                r28 = r19[r29]
                                r26[r27] = r28
                                r22 = r22 + r24
                                if (r24 > 0 and r22 <= r23) or (r24 <= 0 and r22 >= r23) then
                                    r25 = r22
                                else
                                    break
                                end
                            end
                        end
                        r22 = tonumber(#r12)
                        r23 = tonumber(2)
                        r24 = tonumber(-1)
                        if (r24 > 0 and r22 <= r23) or (r24 <= 0 and r22 >= r23) then
                            r25 = r22
                            while true do
                                r26 = r12
                                r27 = r25
                                r28 = r12
                                r29 = r21[r25]
                                r30 = r12[r21[r25]]
                                r31 = r12[r25]
                                r26[r27] = r30
                                r28[r29] = r31
                                r22 = r22 + r24
                                if (r24 > 0 and r22 <= r23) or (r24 <= 0 and r22 >= r23) then
                                    r25 = r22
                                else
                                    break
                                end
                            end
                        end
                        r15 = r15 + r17
                        if (r17 > 0 and r15 <= r16) or (r17 <= 0 and r15 >= r16) then
                            r18 = r15
                        else
                            break
                        end
                    end
                end
                r6.ieS(r13, r11)
                r17 = 1
                r18 = #r12
                r19 = (#r13) + 1
                table.move(r12, r17, r18, r19, r13)
                r15 = {}
                r16 = "QO4"
                r21 = #r13
                r20 = r21 % 2
                if (r20 == 1) then
                    r19 = true
                else
                    r19 = false
                end
                if not r19 then
                    r18 = r19
                    _pc = 133
                else
                    _pc = 132
                end
            elseif _pc == 132 then
                r18 = "1"
                _pc = 133
            elseif _pc == 133 then
                if r18 then
                    r17 = r18
                    _pc = 135
                else
                    _pc = 134
                end
            elseif _pc == 134 then
                r17 = "0"
                _pc = 135
            elseif _pc == 135 then
                r15[1] = r16
                r15[2] = r17
                r18 = tonumber(1)
                r19 = tonumber(#r13)
                r20 = tonumber(2)
                if not ((r20 > 0 and r18 <= r19) or (r20 <= 0 and r18 >= r19)) then
                    return table.concat(r15)
                end
                r21 = r18
                _pc = 145
            elseif _pc == 145 then
                r24 = r13[r21]
                r23 = r24 * 256
                r26 = r21 + 1
                r25 = r13[r26]
                if r25 then
                    r24 = r25
                    _pc = 153
                else
                    _pc = 152
                end
            elseif _pc == 152 then
                r24 = 0
                _pc = 153
            elseif _pc == 153 then
                r22 = r23 + r24
                r23 = ipairs
                r24 = {}
                r25 = math.floor(r22 / 3844) + 1
                r29 = r22 / 62
                r26 = (math.floor(r29) % 62) + 1
                r28 = r22 % 62
                r27 = r28 + 1
                r24[1] = r25
                r24[2] = r26
                r24[3] = r27
                r23, r24, r25 = r23(r24)
                r23, r24, r25 = __tfor_prep(r23, r24, r25)
                while true do
                    r26, r27 = r23(r24, r25)
                    if r26 == nil then
                        break
                    end
                    r25 = r26
                    r28 = r15
                    r29 = (#r15) + 1
                    r31 = r6.HiV
                    r32 = r27
                    r33 = r27
                    r30 = r31:sub(r32, r33)
                    r28[r29] = r30
                end
                r18 = r18 + r20
                if not ((r20 > 0 and r18 <= r19) or (r20 <= 0 and r18 >= r19)) then
                    return table.concat(r15)
                end
                r21 = r18
                _pc = 145
            else
                break
            end
        end
    end
end

fn_59 = function(__up)
    return function(p1, p2, p3, p4)
        local r3, r4, r5, r6, r8, r9, r10, r11, r12, r13, r14, r15, r16, r17, r18, r19, r20, r21, r22
        r3 = p1
        r4 = p2
        r5 = p3
        r6 = p4
        r8 = ((r4 + r3.cX) + (r5 * 104729)) % r3.Zl
        r9 = {}
        r10 = {}
        r11 = {}
        if not ((r8 ~= 0)) then
            r8 = 1
        end
        r12 = tonumber(1)
        r13 = tonumber(256)
        r14 = tonumber(1)
        if (r14 > 0 and r12 <= r13) or (r14 <= 0 and r12 >= r13) then
            r15 = r12
            while true do
                r16 = r9
                r17 = r15
                r18 = r15 - 1
                r16[r17] = r18
                r12 = r12 + r14
                if (r14 > 0 and r12 <= r13) or (r14 <= 0 and r12 >= r13) then
                    r15 = r12
                else
                    break
                end
            end
        end
        r12 = tonumber(256)
        r13 = tonumber(2)
        r14 = tonumber(-1)
        if (r14 > 0 and r12 <= r13) or (r14 <= 0 and r12 >= r13) then
            r15 = r12
            while true do
                r8 = r3.Jy9(r8)
                r16 = (r8 % r15) + 1
                r17 = r9
                r18 = r15
                r19 = r9
                r20 = r16
                r21 = r9[r16]
                r22 = r9[r15]
                r17[r18] = r21
                r19[r20] = r22
                r12 = r12 + r14
                if (r14 > 0 and r12 <= r13) or (r14 <= 0 and r12 >= r13) then
                    r15 = r12
                else
                    break
                end
            end
        end
        r13 = tonumber(1)
        r14 = tonumber(r6)
        r15 = tonumber(1)
        if (r15 > 0 and r13 <= r14) or (r15 <= 0 and r13 >= r14) then
            r16 = r13
            while true do
                r8 = r3.Jy9(r8)
                r17 = r10
                r18 = r16
                r19 = r8 % 256
                r17[r18] = r19
                r13 = r13 + r15
                if (r15 > 0 and r13 <= r14) or (r15 <= 0 and r13 >= r14) then
                    r16 = r13
                else
                    break
                end
            end
        end
        r13 = tonumber(r6)
        r14 = tonumber(2)
        r15 = tonumber(-1)
        if (r15 > 0 and r13 <= r14) or (r15 <= 0 and r13 >= r14) then
            r16 = r13
            while true do
                r8 = r3.Jy9(r8)
                r17 = r11
                r18 = r16
                r20 = r8 % r16
                r19 = r20 + 1
                r17[r18] = r19
                r13 = r13 + r15
                if (r15 > 0 and r13 <= r14) or (r15 <= 0 and r13 >= r14) then
                    r16 = r13
                else
                    break
                end
            end
        end
        return r9, r10, r11
    end
end

ieS = function(__up)
    return function(p1, p2)
        local r15, r16, r19, r20, r21, r22, r23, r24, r25, r26, r27, r28
        r15 = p1
        r16 = p2
        r19 = ipairs
        r20 = {}
        r22 = 65536
        r23 = 256
        r24 = 1
        r20[1] = 16777216
        r20[2] = r22
        r20[3] = r23
        r20[4] = r24
        r19, r20, r21 = r19(r20)
        r19, r20, r21 = __tfor_prep(r19, r20, r21)
        while true do
            r22, r23 = r19(r20, r21)
            if r22 == nil then
                break
            end
            r21 = r22
            r24 = r15
            r25 = (#r15) + 1
            r28 = r16 / r23
            r27 = math.floor(r28)
            r26 = r27 % 256
            r24[r25] = r26
        end
    end
end

Jy9 = function(__up)
    return function(p1)
        return (p1 * 48271) % __up[1].Zl
    end
end

fn_56 = function(__up)
    return function(p1, p2)
        local r13, r14, r17, r18, r19, r20, r21, r22, r23, r24, r25, r26
        r13 = p1
        r14 = p2
        r17 = tonumber(1)
        r18 = tonumber(#r13)
        r19 = tonumber(1)
        if (r19 > 0 and r17 <= r18) or (r19 <= 0 and r17 >= r18) then
            r20 = r17
            while true do
                r25 = r13
                r26 = r20
                r24 = string.byte(r25, r26)
                r21 = ((r14 * 65599) + r24) + r20
                r23 = __up[1]
                r22 = r23.Zl
                r14 = r21 % r22
                r17 = r17 + r19
                if (r19 > 0 and r17 <= r18) or (r19 <= 0 and r17 >= r18) then
                    r20 = r17
                else
                    break
                end
            end
        end
        return r14
    end
end

fn_55 = function(__up)
    return function(p1, p2)
        local r8, r9, r10
        r8 = p1
        r9 = p2
        r10 = game:GetService(r9)
        rawset(r8, r9, r10)
        return r10
    end
end

EnvCheck_DataModel_54 = function(__up)
    return function()
        local r14, r15, r16, r17, r18
        local _pc = 1
        while _pc do
            if _pc == 1 then
                r14 = game
                r15 = nil
                if (r14 == r15) then
                    return false
                end
                r15 = game
                r14 = r15.ClassName
                if (r14 ~= "DataModel") then
                    return false
                end
                r14 = typeof
                if not (not r14) then
                    r16 = game
                    r15 = r16.Players
                    r14 = typeof(r15)
                    if not ((r14 == "Instance")) then
                        return false
                    end
                end
                r18 = type
                if not r18 then
                    r17 = r18
                    _pc = 26
                else
                    _pc = 66
                end
            elseif _pc == 26 then
                if not r17 then
                    r16 = r17
                    _pc = 59
                else
                    _pc = 101
                end
            elseif _pc == 47 then
                r15 = rawset
                _pc = 55
            elseif _pc == 55 then
                r16 = nil
                if (r15 ~= r16) then
                    r14 = true
                else
                    r14 = false
                end
                return r14
            elseif _pc == 59 then
                if not r16 then
                    r15 = r16
                    _pc = 55
                else
                    _pc = 47
                end
            elseif _pc == 66 then
                r17 = pcall
                _pc = 26
            elseif _pc == 101 then
                r16 = rawget
                _pc = 59
            else
                break
            end
        end
    end
end

Main = function(__up)
    return function(...)
        local r31, r32, r33, r34, r35, r36, r37, r38, r39, r40, r41, r43, r44, r45, r52, r53, r54, r55, r56, r57, r58, r59, r60, r61
        local r62, r63, r64, r65, r66, r67, r68, r69, r70, r71, r72, r99, r100, r101, r102, r114, r117, r118, r119, r120, r121, r122
        local _C42 = { nil }
        local _C46 = { nil }
        local _C47 = { nil }
        local _C48 = { nil }
        local _C49 = { nil }
        local _C50 = { nil }
        local _C51 = { nil }
        local _open
        local _pc = 746
        while _pc do
            if _pc == 746 then
                r36 = EnvCheck_DataModel_54(nil)
                r114 = r35
                r35 = r31
                r31 = r114
                r117 = r36()
                r36 = r117
                if not r36 then
                    return
                end
                r37 = {}
                r38 = {}
                r40 = fn_55(nil)
                r38.__index = r40
                r36 = setmetatable(r37, r38)
                r114 = r35
                r31 = r114
                _C42[1] = getgenv
                r118 = type(_C42[1])
                r41 = r118
                _C47[1] = 2
                _C46[1] = "\194\223\150"
                _C47[1] = 19
                _C48[1] = 13
                _C46[1] = 21
                _C47[1] = 6
                _C42[1] = "function"
                if (r41 == "function") then
                    r40 = true
                else
                    r40 = false
                end
                if not r40 then
                    r39 = r40
                    _pc = 830
                else
                    _pc = 825
                end
            elseif _pc == 825 then
                r120 = getgenv()
                r39 = r120
                _pc = 830
            elseif _pc == 830 then
                if r39 then
                    r38 = r39
                    _pc = 832
                else
                    _pc = 831
                end
            elseif _pc == 831 then
                r38 = _G
                _pc = 832
            elseif _pc == 832 then
                _C42[1] = "ReplicatedStorage"
                r41 = r36.ReplicatedStorage
                r40 = r41
                _C42[1] = 30
                r121 = 30
                r120 = "PrivateServerOwnerId"
                r119 = r40
                r118 = r40.WaitForChild(r119, r120, r121)
                r39 = r118
                r114 = not r39
                if r114 then
                    return
                end
                _C42[1] = 13
                r40 = r39.Value
                if not ((r40 == 0)) then
                    return
                end
                r45 = syn
                if not r45 then
                    r44 = r45
                    _pc = 884
                else
                    _pc = 880
                end
            elseif _pc == 880 then
                r45 = syn
                _C47[1] = 15
                _C46[1] = "request"
                r44 = r45.request
                _pc = 884
            elseif _pc == 884 then
                if r44 then
                    r43 = r44
                    _pc = 890
                else
                    _pc = 889
                end
            elseif _pc == 889 then
                r43 = http_request
                _pc = 890
            elseif _pc == 890 then
                if r43 then
                    _C42[1] = r43
                    _pc = 897
                else
                    _pc = 891
                end
            elseif _pc == 891 then
                r43 = http
                if not r43 then
                    _C42[1] = r43
                    _pc = 897
                else
                    _pc = 893
                end
            elseif _pc == 893 then
                r43 = http
                _C42[1] = r43.request
                _pc = 897
            elseif _pc == 897 then
                if _C42[1] then
                    r35 = _C42[1]
                    _pc = 899
                else
                    _pc = 898
                end
            elseif _pc == 898 then
                r35 = request
                _pc = 899
            elseif _pc == 899 then
                if r35 then
                    r40 = r35
                    _pc = 901
                else
                    _pc = 900
                end
            elseif _pc == 900 then
                _pc = 901
            elseif _pc == 901 then
                r39 = {
                    [2753915549] = 1,
                    [85211729168715] = 1,
                    [4442272183] = 2,
                    [79091703265657] = 2,
                    [7449423635] = 3,
                    [100117331123089] = 3,
                }
                _C42[1] = nil
                r43 = {}
                r44 = {}
                _C51[1] = "'\219\128\189\247\144"
                _C50[1] = "greybe"
                _C46[1] = "greybe"
                _C51[1] = 38
                _C50[1] = 53
                _C47[1] = "a"
                _C51[1] = 235
                _C50[1] = 231
                _C48[1] = "r"
                _C51[1] = 3
                _C50[1] = 50
                _C49[1] = "d"
                _C46[1] = "greybe"
                _C47[1] = "a"
                _C48[1] = "r"
                _C49[1] = "d"
                _C48[1] = 2
                _C47[1] = "\006\216\137\186\000\141\"\216\195"
                _C48[1] = 19
                _C49[1] = 15
                r44[1] = "greybeard"
                r44[2] = "Greybeard"
                r44[3] = 1
                r45 = {}
                _C47[1] = "d"
                _C48[1] = "a"
                _C49[1] = "r"
                _C50[1] = "k"
                _C51[1] = "b"
                _C47[1] = "d"
                _C48[1] = "a"
                _C49[1] = "r"
                _C50[1] = "k"
                _C51[1] = "b"
                _C48[1] = "D"
                _C49[1] = "a"
                _C50[1] = "r"
                _C51[1] = "k"
                r31 = r39
                _C48[1] = "D"
                _C49[1] = "a"
                _C50[1] = "r"
                _C51[1] = "k"
                r45[1] = "darkbeard"
                r45[2] = "Darkbeard"
                r45[3] = 2
                _C46[1] = {}
                _C49[1] = 4
                _C48[1] = "\164\2040\188\239+\170(xQ\195\200\139"
                _C49[1] = 5
                _C50[1] = 2
                _C49[1] = "\143\222\207g\132$\221\153\174\177?\242Of"
                _C50[1] = 24
                _C51[1] = 14
                _C46[1][1] = "cursedcaptain"
                _C46[1][2] = "Cursed Captain"
                _C46[1][3] = 2
                _C47[1] = {}
                _C49[1] = "rip"
                _C50[1] = "i"
                _C51[1] = "n"
                _C49[1] = "rip"
                _C50[1] = "i"
                _C51[1] = "n"
                _C50[1] = "rip_indra"
                _C51[1] = " "
                r41 = r31
                _C50[1] = "rip_indra"
                _C51[1] = " "
                _C47[1][1] = "ripindra"
                _C47[1][2] = "rip_indra True Form"
                _C47[1][3] = 3
                _C48[1] = {}
                _C51[1] = 2
                _C50[1] = "a\170\216\178\211\139!\227&\159"
                _C51[1] = "S"
                _C48[1][1] = "soulreaper"
                _C48[1][2] = "Soul Reaper"
                _C48[1][3] = 3
                _C49[1] = {}
                _C51[1] = "cak"
                _C49[1][1] = "cakeprince"
                _C49[1][2] = "Cake Prince"
                _C49[1][3] = 3
                _C50[1] = {
                    "doughking",
                    "Dough King",
                    3,
                }
                _C51[1] = {}
                r35 = r41
                _C51[1][1] = "tyrant"
                _C51[1][2] = "Tyrant of the Skies"
                _C51[1][3] = 3
                r43[1] = r44
                r43[2] = r45
                r43[3] = _C46[1]
                r43[4] = _C47[1]
                r43[5] = _C48[1]
                r43[6] = _C49[1]
                r43[7] = _C50[1]
                r43[8] = _C51[1]
                r44 = {}
                r45 = {}
                _C47[1] = "m"
                _C48[1] = "i"
                _C49[1] = "r"
                _C50[1] = "a"
                _C51[1] = "g"
                _C47[1] = "m"
                _C48[1] = "i"
                _C49[1] = "r"
                _C50[1] = "a"
                _C51[1] = "g"
                _C46[1] = "mirage"
                _C51[1] = "M"
                r31 = r35
                _C51[1] = "M"
                r54 = "a"
                r55 = "g"
                r56 = "e"
                r39 = r31
                _C48[1] = "Mirage Isla"
                r53 = 13
                _C51[1] = 169
                _C49[1] = "n"
                r52 = 3
                _C51[1] = 50
                _C50[1] = "d"
                _C48[1] = "Mirage Isla"
                _C49[1] = "n"
                _C50[1] = "d"
                _C47[1] = "Mirage Island"
                _C50[1] = 2
                _C49[1] = "f\179[\176\188\153\150_*\216\016\213"
                r114 = r39
                r41 = r114
                _C50[1] = 26
                _C51[1] = 22
                _open = table.pack("MysticIsland")
                r45[1] = _C46[1]
                r45[2] = _C47[1]
                for _i = 1, _open.n do r45[2 + _i] = _open[_i] end
                _C46[1] = {}
                _C48[1] = "pr"
                _C49[1] = "e"
                _C50[1] = "h"
                _C51[1] = "i"
                r35 = r41
                r41 = r43
                _C48[1] = "pr"
                _C49[1] = "e"
                _C50[1] = "h"
                _C51[1] = "i"
                r31 = r41
                _C50[1] = 2
                _C49[1] = "6\206\140\177\198\\\182\162}zE\153F\025Y\2170\164"
                _C50[1] = 16
                _C51[1] = 25
                r58 = 16
                _C50[1] = "PrehistoricIs"
                _C51[1] = "l"
                r56 = 38
                r57 = 12
                r55 = 50
                _C50[1] = "PrehistoricIs"
                _C51[1] = "l"
                r114 = r35
                r39 = r114
                r54 = "d"
                _C46[1][1] = "prehistoric"
                _C46[1][2] = "Prehistoric Island"
                _C46[1][3] = "PrehistoricIsland"
                _C47[1] = {}
                _C50[1] = 4
                _C49[1] = "\127\161\207m\169\206M"
                _C50[1] = 29
                _C51[1] = 8
                _C48[1] = "kitsune"
                _C51[1] = 2
                _C50[1] = "\021\212\167s\205\167}\243\018O%\015\011\012"
                _C51[1] = 31
                _C49[1] = "Kitsune Island"
                _C51[1] = ",\211\190r\228\166\148\173I\177\t\151\006"
                r52 = 8
                r53 = 3
                _open = table.pack("KitsuneIsland")
                _C47[1][1] = _C48[1]
                _C47[1][2] = _C49[1]
                for _i = 1, _open.n do _C47[1][2 + _i] = _open[_i] end
                r44[1] = r45
                r44[2] = _C46[1]
                r44[3] = _C47[1]
                r45 = {}
                _C47[1] = 19
                _C46[1] = "Urban"
                _C47[1] = true
                r45.Urban = true
                _C47[1] = 23
                _C46[1] = "Deandre"
                _C47[1] = true
                r45.Deandre = true
                _C47[1] = 25
                _C46[1] = "Diablo"
                _C47[1] = true
                r45.Diablo = true
                _C46[1] = nil
                _C47[1] = nil
                _C48[1] = nil
                _C49[1] = nil
                _C50[1] = nil
                _C51[1] = nil
                r52 = {
                    HiV = "K3qmeWYXN0dQtcvgorTAjRDbwEP42IUsSku9CMy6i7zJ1pVBFxHGfh5anO8ZLl",
                    Zl = 2147483647,
                }
                r52.ri = fn_56({ r52 })
                r52.Jy9 = Jy9({ r52 })
                r53 = r52
                r54 = r52.ri
                r56 = {}
                r43 = r31
                r70 = 169
                r69 = "n"
                r56[1] = "vin"
                r56[2] = "flazhy"
                r56[3] = "quantum"
                r56[4] = "onyx"
                r56[5] = "cudal"
                r56[6] = "nasaktan"
                r56[7] = "naiwan"
                r55 = table.concat(r56, "|")
                r53.cX = r54(r55, 16777619)
                r52.ieS = ieS(nil)
                r52.Mt = fn_59(nil)
                r52.p9q = p9q(nil)
                r53 = {}
                r35 = r43
                r41 = r39
                r53.Ws_ = 0
                r54 = {}
                r53.ws = r54
                r54 = r53
                r57 = r36.Workspace
                r68 = 12
                r67 = 26
                r66 = 117
                r114 = r44
                r34 = r114
                r65 = "s"
                r120 = "Enemies"
                r119 = r57
                r118 = r57.WaitForChild(r119, r120)
                r54.Enemies = r118
                r54 = r53
                r57 = string.match
                r61 = r36.Workspace
                r60 = r61
                r59 = r60.GetAttribute
                r62 = "6ap"
                r63 = 16
                r64 = 4
                _open = table.pack("MAP")
                _open = table.pack(r59(r60, table.unpack(_open, 1, _open.n)))
                r58 = tostring(table.unpack(_open, 1, _open.n))
                r59 = "%d"
                _open = table.pack(r57(r58, r59))
                r56 = tonumber(table.unpack(_open, 1, _open.n))
                if r56 then
                    r55 = r56
                    _pc = 2466
                else
                    _pc = 2461
                end
            elseif _pc == 2461 then
                r57 = game
                r56 = r57.PlaceId
                r55 = r41[r56]
                _pc = 2466
            elseif _pc == 2466 then
                r54.Ctj = r55
                r54 = r53
                r57 = r53.Ctj
                if not r57 then
                    r56 = r57
                    _pc = 2499
                else
                    _pc = 2473
                end
            elseif _pc == 2473 then
                r65 = 10
                r57 = "Sea "
                r58 = r53.Ctj
                r56 = r57 .. r58
                _pc = 2499
            elseif _pc == 2499 then
                if r56 then
                    r55 = r56
                    _pc = 2539
                else
                    _pc = 2504
                end
            elseif _pc == 2504 then
                r65 = 25
                r55 = "Unknown"
                _pc = 2539
            elseif _pc == 2539 then
                r32 = r34
                r54.Q7 = r55
                r53.Dd = Helper_WorldOrigin_61({ r36 })
                r53.qzu = qzu(nil)
                r53.DR = Helper_Night_63({ r36 })
                r53.HAM = HAM({ r36 })
                r53.tt = fn_65(nil)
                r53.wu0 = wu0({ r37, r36, _C51 })
                r53.PZF = PZF({ r36 })
                r53.g6 = Helper_IslandType_70({ r36 })
                r54 = {}
                r56 = {}
                r54.Nb9 = setmetatable(r56, { __mode = "k" })
                r54.hG = Helper_Fruit_72(nil)
                r54.p2 = Helper_Rocket_Fruit_73({ _C42 })
                r54.Rbi = Rbi(nil)
                r54.dKW = dKW(nil)
                r54.c5 = EnvCheck_Players_76({ r37, r36 })
                r54.Ce = EnvCheck_CollectionService_78({ r36, r53 })
                r55 = {}
                r56 = r55
                r56.Awakened = Awakened({ _C49, _C50 })
                r39 = r32
                r55.Jq = Helper_The_Gorilla_King_80({ r53, _C47, _C48 })
                r55.k3 = Loader_RF_RequestNextRaidHint_81({ _C49, r36, _C47 })
                r56 = {}
                r43 = r39
                r56.EN = Vector3.new(-5542, 314, -2971)
                r56.NX = 0
                r56.Y5i = Y5i({ r53, r36 })
                r57 = r56
                r57.Factory = Factory({ r53 })
                r57 = {}
                r58 = {}
                r57.K5 = r58
                r59 = r52
                r58 = r59.p9q
                r60 = tostring
                r64 = 40
                r63 = "JobId"
                r61 = game.JobId
                _open = table.pack(r60(r61))
                r57.O7H = r58(r59, table.unpack(_open, 1, _open.n))
                r57.P2m = P2m({ r40, r36 })
                r57.bz1 = bz1(nil)
                r58 = {}
                r59 = { gj = "fruit", Ce = fn_87({ r54 }) }
                r60 = { gj = "lair", Ce = fn_88({ r53 }) }
                r61 = {
                    gj = "pirate",
                    Ctj = 3,
                    rl = 0,
                    Ce = Build_Ce({ r56 }),
                }
                r62 = {
                    gj = "factory",
                    Ctj = 2,
                    rl = 0,
                    Ce = Build_Ce_2({ r56 }),
                }
                r63 = {}
                r33 = r43
                r63.gj = "fullmoon"
                r63.Ctj = 3
                r63.Ce = Helper_Full_Moon_91({ r53, r36 })
                r64 = {
                    gj = "nearfullmoon",
                    Ctj = 3,
                    Ce = Build_Ce_3({ r53, r36 }),
                }
                r65 = {}
                r99 = Helper_normalboss_105(nil)
                r120 = "\151\167\169\r\177\175\218\193x\230-Z"
                r119 = r99
                r119, r120 = r119(r120)
                r65.gj = "normalboss"
                r65.rl = 15
                r65.Ce = Helper_bosses_93({ r53, r55 })
                r66 = {}
                r99 = fn_106(nil)
                r101 = "secretbo"
                r102 = 169
                r99 = r99(r66, r101, r102)
                r66.Wait = 10
                r66.Ce = Helper_Spawned_94({ r55 })
                r67 = {
                    gj = "elites",
                    Ctj = 3,
                    Ce = Build_Ce_4({ r45, r53 }),
                }
                r68 = { gj = "berry", Ce = Helper_CollectionService_96({ r36 }) }
                r69 = {}
                r120 = Helper_legendarysword_107(nil)
                r122 = "\171\220\201\145\245"
                r121 = r69
                r120, r121 = r120(r121, r122)
                r69.Wait = 10
                r69.Ce = Helper_LegendarySwordDealer_97({ r36 })
                r70 = {}
                r99 = Helper_gendaryhaki_108(nil)
                r100 = r70
                r117 = r99
                r119 = "le"
                r120 = "e"
                r118 = r100
                r117, r118 = r117(r118, r119, r120)
                r70.Wait = 10
                r70.Ce = Helper_ColorsDealer_98({ _C46, r36 })
                r71 = {}
                r114 = r35
                r35 = r33
                r33 = r114
                r71.gj = "fourhours"
                r72 = Helper_TimeIn_99({ r53, r36 })
                r71.Ce = r72
                r58[1] = r59
                r58[2] = r60
                r58[3] = r61
                r58[4] = r62
                r58[5] = r63
                r58[6] = r64
                r58[7] = r65
                r58[8] = r66
                r58[9] = r67
                r58[10] = r68
                r58[11] = r69
                r58[12] = r70
                r58[13] = r71
                r118 = r33
                r117 = ipairs
                r117, r118, r119 = r117(r118)
                r59 = r117
                r61 = r119
                r60 = r118
                r59, r60, r61 = __tfor_prep(r59, r60, r61)
                while true do
                    r62, r63 = r59(r60, r61)
                    if r62 == nil then
                        break
                    end
                    r61 = r62
                    r64 = r58
                    r65 = (#r58) + 1
                    r66 = { gj = r63[1], Ctj = r63[3] }
                    r67 = fn_100({ r53, r63 })
                    r66.Ce = r67
                    r64[r65] = r66
                end
                r121 = r35
                r120 = ipairs
                r120, r121, r122 = r120(r121)
                r61 = r122
                r59 = r120
                r60 = r121
                r59, r60, r61 = __tfor_prep(r59, r60, r61)
                while true do
                    r62, r63 = r59(r60, r61)
                    if r62 == nil then
                        break
                    end
                    r61 = r62
                    r64 = r58
                    r65 = (#r58) + 1
                    r66 = { gj = r63[1], Ctj = 3 }
                    r67 = fn_101({ r63, r53 })
                    r66.Ce = r67
                    r64[r65] = r66
                end
                r59 = {}
                r60 = r38
                r60.__QO_API_RUN = r59
                r60 = ipairs
                r61 = r58
                r60, r61, r62 = r60(r61)
                r60, r61, r62 = __tfor_prep(r60, r61, r62)
                while true do
                    r63, r64 = r60(r61, r62)
                    if r63 == nil then
                        break
                    end
                    r62 = r63
                    r65 = r64.Ctj
                    if not r65 then
                        r65 = task.spawn
                        r66 = Loader_Fn_102({ r38, r64, r59, r57 })
                        r65(r66)
                    else
                        r65 = r64.Ctj
                        r66 = r53.Ctj
                        if not ((r65 ~= r66)) then
                            r65 = task.spawn
                            r66 = Loader_Fn_102({ r38, r64, r59, r57 })
                            r65(r66)
                        end
                    end
                end
                return
            else
                break
            end
        end
    end
end

return Main(nil)(...)
