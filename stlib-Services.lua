local Services = setmetatable({}, {
    __index = function(self, Name: string)
        local Service = game:GetService(Name)
        rawset(self, Name, Service)
        return Service
    end,
})

return Services
