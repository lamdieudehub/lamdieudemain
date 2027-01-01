local Media = {}

function Media.PathToAsset(Path: any, FolderName: string?)
    if type(Path) ~= "string" or Path == "" then return nil end
    local Trimmed = Path:gsub("^%s+", ""):gsub("%s+$", "")
    if Trimmed == "" then return nil end
    if Trimmed:match("^%d+$") then
        return "rbxassetid://" .. Trimmed
    end
    if Trimmed:find("^rbxassetid://") or Trimmed:find("^rbxasset://")
        or Trimmed:find("^http://") or Trimmed:find("^https://") then
        return Trimmed
    end
    local CustomAssetCallback = getcustomasset or (getgenv and getgenv().getcustomasset)
        or getsynasset or (getgenv and getgenv().getsynasset)
    if CustomAssetCallback then
        local Passed, Asset = pcall(CustomAssetCallback, Trimmed)
        if Passed and type(Asset) == "string" and Asset ~= "" then return Asset end
        if FolderName then
            local FolderPath1 = FolderName .. "/" .. Trimmed
            Passed, Asset = pcall(CustomAssetCallback, FolderPath1)
            if Passed and type(Asset) == "string" and Asset ~= "" then return Asset end
            local FolderPath2 = FolderName .. "\\" .. Trimmed
            Passed, Asset = pcall(CustomAssetCallback, FolderPath2)
            if Passed and type(Asset) == "string" and Asset ~= "" then return Asset end
        end
        Passed, Asset = pcall(function() return CustomAssetCallback(Trimmed, true) end)
        if Passed and type(Asset) == "string" and Asset ~= "" then return Asset end
    end
    return Trimmed
end

function Media.ListImages(Folder: string)
    local Images = {}
    if not (isfolder and listfiles and isfolder(Folder)) then return Images end
    local Passed, Files = pcall(listfiles, Folder)
    if not Passed or not Files then return Images end
    for _, v in ipairs(Files) do
        local Lower = string.lower(v)
        if Lower:find("%.png") or Lower:find("%.jpe?g") or Lower:find("%.webp")
            or Lower:find("%.gif") or Lower:find("%.bmp") then
            table.insert(Images, v)
        end
    end
    table.sort(Images)
    return Images
end

function Media.ListVideos(Folder: string)
    local Videos = {}
    if not (isfolder and listfiles and isfolder(Folder)) then return Videos end
    local Passed, Files = pcall(listfiles, Folder)
    if not Passed or not Files then return Videos end
    for _, v in ipairs(Files) do
        local Lower = string.lower(v)
        if Lower:find("%.webm") or Lower:find("%.mp4") or Lower:find("%.mov")
            or Lower:find("%.mkv") or Lower:find("%.avi") then
            table.insert(Videos, v)
        end
    end
    table.sort(Videos)
    return Videos
end

function Media.IsVideo(Path: any): boolean
    if type(Path) ~= "string" then return false end
    local Lower = string.lower(Path):gsub("%s+$", "")
    return Lower:find("%.webm") ~= nil or Lower:find("%.mp4") ~= nil
        or Lower:find("%.mov") ~= nil or Lower:find("%.mkv") ~= nil
        or Lower:find("%.avi") ~= nil or Lower:find("%[vid%]") ~= nil
end

return Media
