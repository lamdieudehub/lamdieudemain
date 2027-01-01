local Flags = {}

function Flags:FlagFor(Code: any)
    local Text = tostring(Code or "")
    if #Text ~= 2 or not Text:match("^%a%a$") then return nil end
    local Upper = string.upper(Text)
    local Symbols = {}
    for i = 1, 2 do
        Symbols[i] = utf8.char(0x1F1E6 + (string.byte(Upper, i) - 65))
    end
    return table.concat(Symbols)
end

return Flags
