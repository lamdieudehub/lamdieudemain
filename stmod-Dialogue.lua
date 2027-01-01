local Dialogue = {}

function Dialogue.DialogueHandler(Link)
    local Exec, Services, Use = Link.Exec, Link.Services, Link.Use
    local Handler = { Controller = nil, Cached = false, CachedAt = 0 }
    function Handler:GetController()
        if self.Controller then return self.Controller end
        local Node = Services.ReplicatedStorage:FindFirstChild("DialogueController")
        if not Node then return nil end
        local Passed, Controller = pcall(Exec.Require, Node)
        if Passed and type(Controller) == "table" then self.Controller = Controller end
        return self.Controller
    end

    function Handler:IsOpen()
        local Engine = Use("Tween")
        if Engine and Engine.DialogueOpen then return Engine:DialogueOpen() end
        local Now = os.clock()
        if Now - self.CachedAt < 0.25 then return self.Cached end
        self.CachedAt = Now
        local Controller = self:GetController()
        local Passed, Active = pcall(function() return Controller and Controller.Active end)
        self.Cached = Passed and Active ~= nil and Active ~= false
        return self.Cached
    end

    function Handler:Close(Controller)
        Controller = Controller or self:GetController()
        if not Controller then return end
        pcall(function() if Controller.Active and type(Controller.close) == "function" then Controller.close() end end)
        local ReadPassed, Active = pcall(function() return Controller.Active end)
        if ReadPassed and Active then
            local Node = Services.ReplicatedStorage:FindFirstChild("DialogueController")
            local CloseEvent = Node and Node:FindFirstChild("_Close")
            if CloseEvent then pcall(CloseEvent.Fire, CloseEvent) end
        end
        self.Cached, self.CachedAt = false, os.clock()
    end

    function Handler:HandleFishing()
        local Controller = self:GetController()
        if not (Controller and Controller.Active) then self.Cached = false; return false end
        local Passed, Dialogue = pcall(Controller.getActiveDialogue)
        if not (Passed and type(Dialogue) == "table") then self:Close(Controller); return true end
        local Stack = Dialogue._pageStack or Dialogue._stack
        local Page = (type(Stack) == "table" and Stack[#Stack]) or Dialogue._current or Dialogue._topPage
        local Options = Page and Page._options
        if type(Options) == "table" then
            for _, Option in ipairs(Options) do
                local RawText = Option and Option._text
                local Text = type(RawText) == "table" and table.concat(RawText, " ") or tostring(RawText or "")
                if Text:lower():find("learn", 1, true) and type(Controller.select) == "function" then
                    local Selected = pcall(Controller.select, Option)
                    if Selected then
                        self.Cached = false
                        task.wait(0.2)
                        return true
                    end
                    break
                end
            end
        end
        self:Close(Controller)
        task.wait(0.15)
        return true
    end

    return Handler
end

function Dialogue.ChristmasDialogue(Link)
    local Exec, LocalPlayer, Core, SafeMethod, Use = Link.Exec, Link.LocalPlayer, Link.Core, Link.SafeMethod, Link.Use
    local Handler = Use("DialogueHandler")
    local Dialogue = { QueuedAt = 0, ActedAt = 0, Seen = setmetatable({}, { __mode = "k" }) }

    function Dialogue.Declines(Text: string): boolean
        return Text == "no" or (Text:find("not yet", 1, true) or Text:find("cancel", 1, true) or Text:find("decline", 1, true)) ~= nil
    end

    function Dialogue:Queue(Kind: string, Reply: any) self.Kind, self.Reply, self.QueuedAt = Kind, Reply, os.clock() end

    function Dialogue:Forget() self.Kind, self.Reply = nil, nil end

    function Dialogue:Close(Talk: any)
        if type(Talk.Reply) == "function" then pcall(Talk.Reply, true) end
        if Talk.Session and type(Talk.Session._close) == "function" then pcall(Talk.Session._close, false) end
        Handler:Close(Talk.Controller)
    end

    function Dialogue:Current(): any
        local Controller = Handler:GetController()
        local Talk = { Controller = Controller, Reply = self.Reply }
        if type(Controller) ~= "table" or type(Controller.getActiveDialogue) ~= "function" then return Talk end
        local Called, Session = pcall(Controller.getActiveDialogue)
        if not (Called and type(Session) == "table") or Session._isClosed then return Talk end
        local _, Active = pcall(function() return Controller.Active end)
        if Active ~= true and Session._topPage == nil then return Talk end
        local Page = Session._current or Session._topPage or (type(Session._stack) == "table" and Session._stack[#Session._stack])
        if type(Page) == "table" then Talk.Session, Talk.Page = Session, Page end
        return Talk
    end

    function Dialogue:Jump(Talk: any, Jump: any): boolean
        local Session, Builder = Talk.Session, Talk.Session._dialogue
        if type(Jump) ~= "table" then return false end
        local Inline = Jump.kind == "inline" and type(Jump.build) == "function"
        local Method = Inline and "_buildPage" or (Jump.kind == "id" and "_buildById")
        if not Method then return false end
        if type(Builder) ~= "table" or type(Builder[Method]) ~= "function" then return Inline and (pcall(Jump.build, Talk.Page)) or false end
        local Called, Next = pcall(Builder[Method], Builder, Session, Inline and Jump.build or Jump.id)
        if not Called then return false end
        if Session._isClosed then return true end
        if Next == nil or (type(Next._isFiller) == "function" and Next:_isFiller()) or Next._closeRequested == true or Next._closed == true then
            self:Close({ Session = Session, Controller = Talk.Controller })
            return true
        end
        if type(Session._replace) == "function" then
            pcall(Session._replace, Next)
        else
            Session._current = Next
            if type(Session._stack) == "table" then Session._stack[#Session._stack + 1] = Next end
        end
        if type(Session._onLine) == "function" then pcall(Session._onLine, Next) end
        if type(Session._terminate) == "function" then pcall(Session._terminate) end
        return true
    end

    function Dialogue:CloseIfStuck(Talk: any)
        local Session = Talk.Session
        if Core.Dead or Session._isClosed then return end
        local Called, Active = pcall(Talk.Controller.getActiveDialogue)
        if Called and Active == Session and (Session._current == Talk.Page or Session._topPage == Talk.Page) then self:Close(Talk) end
    end

    function Dialogue:Follow(Talk: any, Option: any, Jump: any, Watch: boolean)
        task.spawn(function()
            if Option and type(Option._selectedFn) == "function" then pcall(Option._selectedFn, Option) end
            if not self:Jump(Talk, Jump) then return self:Close(Talk) end
            if Watch then task.delay(1.5, self.CloseIfStuck, self, Talk) end
        end)
    end

    function Dialogue:Choose(Page: any): any
        local First
        for _, v in ipairs(type(Page._options) == "table" and Page._options or {}) do
            local Raw = v._text or v.Text or v.text or ""
            local Text = (type(Raw) == "table" and table.concat(Raw, " ") or tostring(Raw)):lower()
            if not v._locked and not self.Declines(Text) then
                First = First or v
                if (Text:find("yes", 1, true) and Text:find("here you go", 1, true)) or Text == "..." or Text:find("deliver", 1, true) or Text:find("gift", 1, true) or Text:find("sure", 1, true) then return v end
            end
        end
        return First
    end

    function Dialogue:NextLine(Talk: any): boolean
        local Session, Page = Talk.Session, Talk.Page
        if type(Page._textIndex) ~= "number" or type(Page._textSources) ~= "table" or Page._textIndex >= #Page._textSources then return false end
        Page._textIndex = Page._textIndex + 1
        if type(Session._onLine) == "function" then pcall(Session._onLine, Page) end
        if type(Page._notify) == "function" then pcall(Page._notify, Page) end
        if type(Session._terminate) == "function" then pcall(Session._terminate) end
        return true
    end

    function Dialogue:Turn(Talk: any, Now: number)
        local Page, SeenAt = Talk.Page, self.Seen[Talk.Page]
        if self:NextLine(Talk) then self.ActedAt = Now; return end
        if SeenAt and Now - SeenAt < 2 then return end
        if SeenAt and not (type(Page._options) == "table" and #Page._options > 0) then
            self.Seen[Page] = nil
            return self:Close(Talk)
        end
        self.Seen[Page], self.ActedAt = Now, Now
        local Option = self:Choose(Page)
        if Option then return self:Follow(Talk, Option, Option._jump, false) end
        if type(Page._advancePage) == "table" then return self:Follow(Talk, nil, Page._advancePage, true) end
        local _, Cancel = SafeMethod(Page, "getCancelOption")
        if type(Cancel) == "table" and (type(Cancel._selectedFn) == "function" or type(Cancel._jump) == "table") then return self:Follow(Talk, Cancel, Cancel._jump, true) end
        self:Close(Talk)
    end

    function Dialogue:PressLegacy(Now: number): boolean
        local Gui = LocalPlayer.PlayerGui:FindFirstChild("Main")
        local Frame = Gui and Gui:FindFirstChild("Dialogue")
        if not (Frame and Frame.Visible) then return false end
        self.ActedAt = Now
        local Panel = Frame:FindFirstChild("Background") or Frame
        local Option, Cancel = Panel:FindFirstChild("Option1") or Panel:FindFirstChild("Option2"), Panel:FindFirstChild("Cancel")
        local Button = (Option and Option.Visible and Option) or (Cancel and Cancel.Visible and Cancel)
        if Button and Button:IsA("GuiButton") then
            Exec.firesignal(Button.Activated)
        else
            if type(self.Reply) == "function" then pcall(self.Reply, true) end
            Frame.Visible = false
        end
        return true
    end

    function Dialogue:Advance(Now: number): boolean
        if Now - self.ActedAt < 0.25 then return false end
        local Character = LocalPlayer.Character
        if Character and Character:FindFirstChild("EatRemote", true) then
            self.ActedAt = Now
            Character.Humanoid:UnequipTools()
            return true
        end
        local Talk = self:Current()
        if Talk.Page then self:Turn(Talk, Now); return true end
        if self:PressLegacy(Now) then return true end
        if self.Kind and Talk.Reply and Now - self.QueuedAt >= 3 then
            self.ActedAt = Now
            self:Close(Talk)
            return true
        end
        if self.Kind and not Talk.Reply and Now - self.QueuedAt >= 1.2 then self.Kind = nil end
        return false
    end

    return Dialogue
end

return Dialogue
