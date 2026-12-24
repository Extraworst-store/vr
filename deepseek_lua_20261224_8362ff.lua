--[[
    SixSense x Veron Hub UI  ·  v1 (no menu key)
    Game: Violence District  ·  Places: 93978595733734 / 9245727061
    All features start OFF

    - Tidak memakai Obsidian. Library internal mem-backing UI Veron Hub
      dan menyediakan interface yang dibutuhkan modul (:Notify, :OnUnload,
      :GiveSignal, .Unloaded, .IsMobile).
    - Tidak ada licence check / HWID / phone-home.
    - Semua gate premium dihapus.
    - Menu key dihapus. UI dibuka/tutup lewat:
        * tombol '-' (minimize) dan ikon V kecil (restore) di header
        * _G.VeronHubToggle() dari key system Anda
]]

-- ============================================================
-- PLACE GATE
-- ============================================================
do
    local ALLOWED = { [93978595733734] = true, [9245727061] = true }
    if not ALLOWED[game.PlaceId] then
        warn(("[SixSense] blocked: place %s is not supported"):format(tostring(game.PlaceId)))
        return
    end
end

-- ============================================================
-- SERVICES
-- ============================================================
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService      = game:GetService("SoundService")
local CoreGui           = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do task.wait(0.1); LocalPlayer = Players.LocalPlayer end

-- ============================================================
-- PALETTE (Veron Hub)
-- ============================================================
local pal = {
    backdrop     = Color3.fromRGB(6, 6, 8),
    panel        = Color3.fromRGB(10, 10, 12),
    row          = Color3.fromRGB(15, 15, 18),
    rowHover     = Color3.fromRGB(22, 20, 24),
    inputBg      = Color3.fromRGB(5, 5, 7),
    border       = Color3.fromRGB(0, 0, 0),
    outerBorder  = Color3.fromRGB(0, 0, 0),
    accent       = Color3.fromRGB(175, 22, 44),
    accentBright = Color3.fromRGB(218, 36, 62),
    offSw        = Color3.fromRGB(26, 26, 30),
    text         = Color3.fromRGB(242, 238, 240),
    muted        = Color3.fromRGB(162, 156, 160),
    ok           = Color3.fromRGB(95, 215, 135),
    err          = Color3.fromRGB(235, 75, 95),
}

-- ============================================================
-- UI PARENT
-- ============================================================
local uiParent = LocalPlayer:FindFirstChild("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 10)
if not uiParent then
    local ok = pcall(function() local _ = CoreGui.Name end)
    if ok then uiParent = CoreGui end
end
if not uiParent then
    warn("[SixSense] no suitable UI parent")
    return
end

-- ============================================================
-- UI HELPERS
-- ============================================================
local function round(inst, px)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, px); c.Parent = inst
    return c
end

local function stroke(inst, col, thick)
    local s = Instance.new("UIStroke")
    s.Color = col; s.Thickness = thick or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = inst
    return s
end

local function dragify(win, handle)
    local dragging, dragInput, originPos, originWinPos = false, nil, nil, nil
    handle.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragInput = inp
            originPos = inp.Position; originWinPos = win.Position
            inp.Changed:Connect(function()
                if inp.UserInputState == Enum.UserInputState.End then
                    dragging = false; dragInput = nil
                end
            end)
        end
    end)
    UserInputService.InputChanged:Connect(function(inp)
        if dragging and (inp == dragInput
        or inp.UserInputType == Enum.UserInputType.MouseMovement
        or inp.UserInputType == Enum.UserInputType.Touch) then
            local d = inp.Position - originPos
            win.Position = UDim2.new(
                originWinPos.X.Scale, originWinPos.X.Offset + d.X,
                originWinPos.Y.Scale, originWinPos.Y.Offset + d.Y)
        end
    end)
end

local function makeVMark(parent, size, x, y, z, keepTint)
    local wrap = Instance.new("Frame")
    wrap.Position = UDim2.fromOffset(x, y)
    wrap.Size = UDim2.fromOffset(size, size)
    wrap.BackgroundTransparency = 1
    wrap.ZIndex = z or 8
    wrap.Parent = parent
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.fromScale(1, 1)
    lbl.BackgroundTransparency = 1
    lbl.Text = "V"
    lbl.Font = Enum.Font.GothamBlack
    lbl.TextSize = math.max(12, math.floor(size * 0.85))
    lbl.TextColor3 = keepTint and Color3.new(1, 1, 1) or pal.accentBright
    lbl.ZIndex = (z or 8) + 1
    lbl.Parent = wrap
    return wrap
end

-- ============================================================
-- ROOT ScreenGui
-- ============================================================
local sg = Instance.new("ScreenGui")
sg.Name = "VeronHubSlaySixSense"
sg.ResetOnSpawn = false
sg.DisplayOrder = 9999
sg.IgnoreGuiInset = true
sg.Parent = uiParent

-- ============================================================
-- NOTIFICATION TOAST
-- ============================================================
local toastHolder = Instance.new("Frame")
toastHolder.Name = "Toasts"
toastHolder.AnchorPoint = Vector2.new(1, 0)
toastHolder.Position = UDim2.new(1, -12, 0, 12)
toastHolder.Size = UDim2.new(0, 260, 1, -24)
toastHolder.BackgroundTransparency = 1
toastHolder.ZIndex = 200
toastHolder.Parent = sg

local toastLay = Instance.new("UIListLayout")
toastLay.Padding = UDim.new(0, 6)
toastLay.HorizontalAlignment = Enum.HorizontalAlignment.Right
toastLay.SortOrder = Enum.SortOrder.LayoutOrder
toastLay.Parent = toastHolder

local toastSeq = 0
local function showToast(text, duration)
    toastSeq += 1
    local card = Instance.new("Frame")
    card.Size = UDim2.new(0, 250, 0, 40)
    card.BackgroundColor3 = pal.panel
    card.BorderSizePixel = 0
    card.LayoutOrder = toastSeq
    card.ZIndex = 201
    card.Parent = toastHolder
    round(card, 8)
    stroke(card, pal.accent, 1.4)

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(0, 4, 1, 0)
    bar.BackgroundColor3 = pal.accentBright
    bar.BorderSizePixel = 0
    bar.ZIndex = 202
    bar.Parent = card

    local lbl = Instance.new("TextLabel")
    lbl.Position = UDim2.fromOffset(14, 0)
    lbl.Size = UDim2.new(1, -20, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 11
    lbl.TextColor3 = pal.text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextWrapped = true
    lbl.ZIndex = 202
    lbl.Parent = card

    task.delay(duration or 2, function()
        if card and card.Parent then
            pcall(function()
                local ts = game:GetService("TweenService")
                ts:Create(card, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
                ts:Create(lbl, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
            end)
            task.delay(0.3, function()
                if card and card.Parent then card:Destroy() end
            end)
        end
    end)
end

-- ============================================================
-- LIBRARY STUB
-- ============================================================
local library = {
    Unloaded = false,
    IsMobile = false,
    _unloadFns = {},
    _signals = {},
}
pcall(function()
    library.IsMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end)

function library:Notify(text, seconds)
    showToast(tostring(text or ""), tonumber(seconds) or 2)
end
function library:OnUnload(fn)
    if type(fn) == "function" then table.insert(self._unloadFns, fn) end
end
function library:GiveSignal(connection)
    if connection then table.insert(self._signals, connection) end
    return connection
end

local function libraryUnload()
    if library.Unloaded then return end
    library.Unloaded = true
    for _, fn in ipairs(library._unloadFns) do pcall(fn) end
    table.clear(library._unloadFns)
    for _, c in ipairs(library._signals) do pcall(function() c:Disconnect() end) end
    table.clear(library._signals)
end

-- ============================================================
-- TOGGLE / CONTROL FACTORY
-- ============================================================
local toggles  = {}
local options  = {}
local controls = {}
local settings = {}

local function makeToggle(name, default, onChanged)
    local t = {
        Value = default == true,
        Disabled = false,
        _onChanged = onChanged,
        _visual = nil,
    }
    function t:SetValue(v)
        v = v == true
        if self.Value == v then return end
        self.Value = v
        if self._visual then self._visual(v) end
        if self._onChanged then
            local ok, err = pcall(self._onChanged, v)
            if not ok then
                warn(("[SixSense] toggle %s error: %s"):format(tostring(name), tostring(err)))
            end
        end
    end
    function t:SetDisabled(d)
        self.Disabled = d == true
        if self._visual and self._visual.SetDisabled then
            self._visual.SetDisabled(d)
        end
    end
    toggles[name] = t
    options[name] = t
    return t
end

-- ============================================================
-- SHARED HUB / STATE
-- ============================================================
local hub = {}
_G.VDSurvivorState = _G.VDSurvivorState or { guiVaultConns = {} }
local VDSurvivorState = _G.VDSurvivorState

-- ============================================================
-- HELPERS
-- ============================================================
local function getRole()
    local plr = LocalPlayer
    if not plr then return "Unknown" end
    local team = plr.Team
    if team then
        local n = string.lower(tostring(team.Name or ""))
        if string.find(n, "survivor", 1, true) then return "Survivor" end
        if string.find(n, "killer", 1, true) then return "Killer" end
    end
    local ch = plr.Character
    if ch then
        if ch:GetAttribute("Killer") == true or ch:GetAttribute("MorphedKiller") then
            return "Killer"
        end
    end
    return "Unknown"
end

local function guard(fn)
    return function(...)
        local ok = pcall(fn, ...)
        if not ok then return end
    end
end

local function wrap(fn) return fn end

local function getScreenBox(character)
    local camera = workspace.CurrentCamera
    if not camera or not character then return Vector2.new(), Vector2.new(), false end
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then return Vector2.new(), Vector2.new(), false end
    local screen, onScreen = camera:WorldToViewportPoint(root.Position)
    if not onScreen then return Vector2.new(), Vector2.new(), false end
    return Vector2.new(screen.X - 20, screen.Y - 60), Vector2.new(40, 60), true
end

-- ============================================================
-- MODULES
-- ============================================================
local Modules = {}

-- ============ Anti-Knockeddown ============
Modules.AntiKnockeddown = function()
    local M = {}
    M.Defaults = { SurvivorGodMode = false }
    M.Tooltip = "survive longer in tight situations"
    M.EnabledMessage = "god mode: enabled"
    M.DisabledMessage = "god mode: disabled"
    M.NotifySeconds = 2

    local function fireSpectate(value)
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        if remotes then
            local g = remotes:FindFirstChild("Game")
            if g then
                local ev = g:FindFirstChild("SpectateEvent")
                if ev then ev:FireServer(value) end
            end
        end
    end

    function M.new(D)
        local state = D.state
        local F = {}
        if not state.clientGodModeConn2 then state.clientGodModeConn2 = nil end

        function F.onHeartbeat()
            local ch = D.LocalPlayer.Character
            if ch then
                local hum = ch:FindFirstChildOfClass("Humanoid")
                if hum then hum.Health = hum.MaxHealth end
                pcall(function() fireSpectate(true) end)
            end
        end

        function F.setEnabled(value)
            if value then
                local cb = D.guard and D.guard(F.onHeartbeat) or F.onHeartbeat
                state.clientGodModeConn2 = D.RunService.Heartbeat:Connect(cb)
                D.library:Notify(M.EnabledMessage, M.NotifySeconds)
                return
            end
            local conn = state.clientGodModeConn2
            if conn then
                conn:Disconnect()
                state.clientGodModeConn2 = nil
            end
            pcall(function() fireSpectate(false) end)
            D.library:Notify(M.DisabledMessage, M.NotifySeconds)
        end

        return F
    end
    return M
end

-- ============ NoSlowdown ============
Modules.NoSlowdown = function()
    local M = {}
    M.Defaults = { SurvivorNoSlowdown = false, KillerNoSlowdown = false }
    M.Interval = 0.1
    M.MinWalkSpeed = 16
    M.NotifySeconds = 2
    M.ClearedFlags = { "Hindered", "Exhausted", "Slowed", "Stunned", "IsSlowed" }

    function M.new(D)
        local LocalPlayer, hubT, toggles = D.LocalPlayer, D.hub, D.toggles
        local F = {}

        local function survivorLoop()
            while true do
                local t = toggles.SurvivorNoSlowdown
                if not t or not t.Value then return end
                local ch = LocalPlayer.Character
                local hum = ch and ch:FindFirstChild("Humanoid")
                if ch and hum then
                    if not ch:GetAttribute("Chained") then
                        if not ch:GetAttribute("ChainReeling") then
                            local locked = false
                            if hubT._isSpeedLocked then locked = hubT._isSpeedLocked() end
                            if not locked then
                                for _, name in ipairs(M.ClearedFlags) do
                                    ch:SetAttribute(name, false)
                                end
                                ch:SetAttribute("SpeedPenalty", 0)
                                if not hubT.FakeKnockEnabled then
                                    if hum.WalkSpeed < M.MinWalkSpeed then
                                        hum.WalkSpeed = M.MinWalkSpeed
                                    end
                                end
                                local mult = ch:GetAttribute("SpeedMultiplier")
                                if mult and mult < 1 then
                                    ch:SetAttribute("SpeedMultiplier", 1)
                                end
                            end
                        end
                    end
                end
                task.wait(M.Interval)
            end
        end

        local function killerPass()
            local ch = LocalPlayer.Character
            if ch then
                local hum = ch:FindFirstChild("Humanoid")
                if hum and hum.WalkSpeed < M.MinWalkSpeed then
                    hum.WalkSpeed = M.MinWalkSpeed
                end
            end
        end

        local function killerLoop()
            while true do
                local t = toggles.KillerNoSlowdown
                if not t or not t.Value then return end
                pcall(killerPass)
                task.wait(M.Interval)
            end
        end

        function F.setSurvivorEnabled(value)
            hubT.SurvivorNoSlowdownEnabled = value
            if value then task.spawn(survivorLoop) end
            D.library:Notify(value and "no slowdown: enabled" or "no slowdown: disabled", M.NotifySeconds)
        end

        function F.setKillerEnabled(value)
            hubT.KillerNoSlowdownEnabled = value
            if value then task.spawn(killerLoop) end
            D.library:Notify(value and "no slowdown: enabled" or "no slowdown: disabled", M.NotifySeconds)
        end

        return F
    end
    return M
end

-- ============ NoPalletStun ============
Modules.NoPalletStun = function()
    local M = {}
    M.Defaults = { NoPalletStun = false }
    M.Interval = 0.5
    M.NotifySeconds = 2

    function M.new(D)
        local LocalPlayer, library, hubT = D.LocalPlayer, D.library, D.hub
        local F = {}

        local function stunLoop(remote)
            while true do
                if hubT.NoPalletStunEnabled then
                    if LocalPlayer.Character then
                        local hum = LocalPlayer.Character:FindFirstChild("Humanoid")
                        if hum and hum.WalkSpeed == 0 then
                            remote:FireServer()
                        end
                    end
                end
                task.wait(M.Interval)
            end
        end

        local function locate()
            local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents") or ReplicatedStorage:FindFirstChild("Remotes")
            local pallet = remotes and remotes:FindFirstChild("Pallet")
            local jason = pallet and pallet:FindFirstChild("Jason")
            local stunover = jason and jason:FindFirstChild("Stunover")
            local stunAbility = jason and jason:FindFirstChild("StunAbility")
            if stunover and stunover:IsA("RemoteEvent") then
                if not stunAbility then
                    task.spawn(stunLoop, stunover)
                end
            end
        end

        local function setup()
            if hubT.NoPalletStunSetup then return end
            hubT.NoPalletStunSetup = true
            task.spawn(locate)
        end

        function F.setEnabled(value)
            hubT.NoPalletStunEnabled = value
            if value then setup() end
            library:Notify(value and "no pallet stun: enabled" or "no pallet stun: disabled", M.NotifySeconds)
        end

        return F
    end
    return M
end

-- ============ AntiBlind ============
Modules.AntiBlind = function()
    local M = {}
    M.Defaults = { AntiBlind = false }
    M.NotifySeconds = 2

    function M.new(D)
        local LocalPlayer, library, hubT = D.LocalPlayer, D.library, D.hub
        local F = {}
        local rootConns = {}
        local saved = {}

        function F.cleanup()
            hubT.AntiBlindEnabled = false
            for _, c in ipairs(rootConns) do c:Disconnect() end
            table.clear(rootConns)
            for inst, rec in pairs(saved) do
                for _, c in ipairs(rec.Connections) do c:Disconnect() end
                if inst.Parent then
                    for prop, val in pairs(rec.Values) do
                        pcall(function() inst[prop] = val end)
                    end
                end
            end
            table.clear(saved)
        end

        local function suppress(inst)
            if not hubT.AntiBlindEnabled then return end
            if saved[inst] then return end
            local props
            if inst:IsA("GuiObject") and inst.Name == "Blind" then
                props = { Visible = false, BackgroundTransparency = 1 }
            elseif inst:IsA("GuiObject") and inst.Name == "Overlay" and inst.Parent and inst.Parent:FindFirstChild("Flash") then
                props = { Visible = false }
            elseif (inst.Name == "FlashBlindColor" or inst.Name == "FlashBlindBlur") and inst:IsA("PostEffect") then
                props = { Enabled = false }
            end
            if not props then return end
            local rec = { Values = {}, Connections = {} }
            saved[inst] = rec
            for prop, newVal in pairs(props) do
                rec.Values[prop] = inst[prop]
                local conn = inst:GetPropertyChangedSignal(prop):Connect(function()
                    if hubT.AntiBlindEnabled and inst[prop] ~= newVal then
                        rec.Values[prop] = inst[prop]
                        inst[prop] = newVal
                    end
                end)
                rec.Connections[#rec.Connections + 1] = conn
                pcall(function() inst[prop] = newVal end)
            end
        end

        local function scan(root)
            rootConns[#rootConns + 1] = root.DescendantAdded:Connect(function(desc)
                suppress(desc)
                task.defer(function()
                    if hubT.AntiBlindEnabled and desc.Parent then
                        suppress(desc)
                    end
                end)
            end)
            for _, d in ipairs(root:GetDescendants()) do suppress(d) end
        end

        function F.setAntiBlind(value)
            F.cleanup()
            hubT.AntiBlindEnabled = value
            if value then
                scan(LocalPlayer)
                scan(workspace)
            end
        end

        function F.setEnabled(value)
            hubT.SetAntiBlind(value)
            library:Notify(value and "anti blind: enabled" or "anti blind: disabled", M.NotifySeconds)
        end

        hubT.SetAntiBlind = F.setAntiBlind
        hubT.AntiBlindEnabled = false
        library:OnUnload(F.cleanup)

        return F
    end
    return M
end

-- ============ AntiChase ============
Modules.AntiChase = function()
    local M = {}
    M.Defaults = { AntiChase = false }
    M.ChaseWords = { "chase", "suspense" }
    M.HeartbeatName = "heartbeat"
    M.ThreatBus = "ThreatMusic"
    M.ThreatFolder = "ThreatMusic"

    function M.new(D)
        local library = D.library
        local LocalPlayer = D.LocalPlayer
        local world = D.workspace or workspace
        local soundService = D.SoundService or SoundService
        local defer = D.defer or task.defer

        local enabled = false
        local connections = {}
        local records = {}
        local F = {}

        function F.isThreatMusic(inst)
            if inst:IsA("AudioFader") then
                local p = inst.Parent
                if p then return p.Name == M.ThreatFolder end
                return false
            end
            if not inst:IsA("Sound") and not inst:IsA("AudioPlayer") then
                return false
            end
            if inst:GetAttribute("Bus") == M.ThreatBus then return true end
            local name = inst.Name:lower()
            if name:find(M.ChaseWords[1], 1, true) then return true end
            if name:find(M.ChaseWords[2], 1, true) then return true end
            if name == M.HeartbeatName then return true end
            if inst:IsA("Sound") then
                if inst.SoundGroup then
                    return inst.SoundGroup.Name:lower() == "chase"
                end
            end
            return false
        end
        local isThreatMusic = F.isThreatMusic

        function F.restore()
            enabled = false
            for _, c in ipairs(connections) do c:Disconnect() end
            table.clear(connections)
            for inst, rec in pairs(records) do
                for _, c in ipairs(rec.Connections) do c:Disconnect() end
                if inst.Parent then
                    pcall(function() inst.Volume = rec.Volume end)
                end
            end
            table.clear(records)
        end
        local restore = F.restore

        function F.mute(inst)
            if not enabled then return end
            if records[inst] then return end
            if isThreatMusic(inst) then
                local rec = { Volume = inst.Volume, Connections = {} }
                records[inst] = rec
                rec.Connections[1] = inst:GetPropertyChangedSignal("Volume"):Connect(function()
                    if enabled and inst.Volume ~= 0 then
                        rec.Volume = inst.Volume
                        inst.Volume = 0
                    end
                end)
                inst.Volume = 0
            end
        end
        local mute = F.mute

        function F.onDescendantAdded(inst)
            mute(inst)
            defer(function()
                if enabled and inst.Parent then mute(inst) end
            end)
        end

        function F.setEnabled(value)
            restore()
            enabled = value
            if value then
                for _, container in ipairs({ world, soundService, LocalPlayer }) do
                    connections[#connections + 1] = container.DescendantAdded:Connect(F.onDescendantAdded)
                    for _, inst in ipairs(container:GetDescendants()) do mute(inst) end
                end
            end
        end

        library:OnUnload(restore)
        return F
    end
    return M
end

-- ============ FakeKnock ============
Modules.FakeKnock = function()
    local M = {}
    M.Defaults = { FakeKnock = false, FakeKnockKey = "None" }
    M.IdleAnimationId = "rbxassetid://126526181422628"
    M.WalkAnimationId = "rbxassetid://78719043959654"
    M.FadeTime = 0.2
    M.MoveThreshold = 0.1
    M.SpeedLockLevel = 4
    M.DefaultWalkSpeed = 16
    M.NotifySeconds = 2

    function M.new(D)
        local LocalPlayer, library, toggles, hubT = D.LocalPlayer, D.library, D.toggles, D.hub
        local getRole = D.getRole
        local RS = D.ReplicatedStorage
        local RunSvc = D.RunService
        local guardFn = D.guard or function(fn) return fn end
        local F = {}

        local function runEvent()
            local remotes = RS:FindFirstChild("Remotes")
            if not remotes then return nil end
            local chase = remotes:FindFirstChild("Chase")
            if not chase then return nil end
            return chase:FindFirstChild("Runevent")
        end

        local function tick()
            if not hubT.FakeKnockEnabled then return end
            pcall(function()
                local ch = LocalPlayer.Character
                if not ch then return end
                local hum = ch:FindFirstChildOfClass("Humanoid")
                if not hum then return end
                local idle, walk = hubT._fakeKnockIdleTrack, hubT._fakeKnockWalkTrack
                if not idle or not walk then return end
                if hum.MoveDirection.Magnitude > M.MoveThreshold then
                    if not walk.IsPlaying then walk:Play(M.FadeTime) end
                    if idle.IsPlaying then idle:Stop(M.FadeTime) end
                else
                    if not idle.IsPlaying then idle:Play(M.FadeTime) end
                    if walk.IsPlaying then walk:Stop(M.FadeTime) end
                end
            end)
        end

        local function enable()
            local ch = LocalPlayer.Character
            if not ch then return end
            local hum = ch:FindFirstChildOfClass("Humanoid")
            if not hum then return end
            local animator = hum:FindFirstChildOfClass("Animator")
            if not animator then return end
            hubT._fakeKnockOrigSpeed = hum.WalkSpeed
            local ev = runEvent()
            if ev then pcall(function() ev:FireServer(ch, false) end) end
            if hubT._setSpeedLock then hubT._setSpeedLock(M.SpeedLockLevel) end
            local idleAnim = Instance.new("Animation")
            idleAnim.AnimationId = M.IdleAnimationId
            hubT._fakeKnockIdleTrack = animator:LoadAnimation(idleAnim)
            hubT._fakeKnockIdleTrack.Priority = Enum.AnimationPriority.Action4
            hubT._fakeKnockIdleTrack.Looped = true
            local walkAnim = Instance.new("Animation")
            walkAnim.AnimationId = M.WalkAnimationId
            hubT._fakeKnockWalkTrack = animator:LoadAnimation(walkAnim)
            hubT._fakeKnockWalkTrack.Priority = Enum.AnimationPriority.Action4
            hubT._fakeKnockWalkTrack.Looped = true
            hubT._fakeKnockIdleTrack:Play(M.FadeTime)
            hubT._fakeKnockConn = RunSvc.Heartbeat:Connect(guardFn(tick))
        end

        local function cleanup()
            if hubT._clearSpeedLock then pcall(hubT._clearSpeedLock) end
            if hubT._fakeKnockIdleTrack then
                pcall(function() hubT._fakeKnockIdleTrack:Stop(0) end)
                hubT._fakeKnockIdleTrack = nil
            end
            if hubT._fakeKnockWalkTrack then
                pcall(function() hubT._fakeKnockWalkTrack:Stop(0) end)
                hubT._fakeKnockWalkTrack = nil
            end
            if hubT._fakeKnockConn then
                hubT._fakeKnockConn:Disconnect()
                hubT._fakeKnockConn = nil
            end
            local ch = LocalPlayer.Character
            if ch then
                local hum = ch:FindFirstChildOfClass("Humanoid")
                if hum then
                    local animator = hum:FindFirstChildOfClass("Animator")
                    if animator then
                        for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
                            if tr.Priority == Enum.AnimationPriority.Action4 or tr.Priority == Enum.AnimationPriority.Action then
                                pcall(function() tr:Stop(0) end)
                            end
                        end
                    end
                    hum.WalkSpeed = hubT._fakeKnockOrigSpeed or M.DefaultWalkSpeed
                    pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
                    task.delay(0.1, function()
                        if hum and hum.Parent then
                            pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
                        end
                    end)
                    local ev = runEvent()
                    if ev then pcall(function() ev:FireServer(ch, true) end) end
                end
            end
            hubT._fakeKnockOrigSpeed = nil
        end

        function F.setEnabled(value)
            hubT.FakeKnockEnabled = value
            if value then
                if getRole() ~= "Survivor" then
                    library:Notify("fake knock: you must be a survivor!", M.NotifySeconds)
                    task.spawn(function()
                        if toggles.FakeKnock then toggles.FakeKnock:SetValue(false) end
                    end)
                    return
                end
                pcall(enable)
                library:Notify("fake knock: on (crawling)", M.NotifySeconds)
            else
                pcall(cleanup)
                library:Notify("fake knock: off", M.NotifySeconds)
            end
        end

        F.enable, F.cleanup, F.tick = enable, cleanup, tick
        return F
    end
    return M
end

-- ============ AntiSlowVault ============
Modules.AntiSlowVault = function()
    local M = {}
    M.Defaults = { AntiSlowVault = false, VaultSpeedFactor = 1 }
    M.Attribute = "vaultspeed"
    M.ClimbFolders = { "climb_obsessing", "climb_collisoning", "climb_collisioning", "climb_colliding" }
    M.TickInterval = 0.1

    function M.new(D)
        local world = D.workspace or workspace
        local LocalPlayer = D.LocalPlayer
        local state = {
            enabled = false, factor = M.Defaults.VaultSpeedFactor,
            connection = nil, accumulator = 0, remembered = {},
        }
        local F = { state = state }

        function F.restoreOne(inst)
            local rec = state.remembered[inst]
            state.remembered[inst] = nil
            if rec and inst.Parent then
                if inst:GetAttribute(M.Attribute) == rec.Applied then
                    inst:SetAttribute(M.Attribute, rec.Value)
                end
            end
        end

        function F.restoreAll()
            for inst in pairs(state.remembered) do F.restoreOne(inst) end
        end

        function F.apply()
            local active = {}
            if state.enabled and D.getRole() == "Survivor" then
                local ch = LocalPlayer.Character
                if ch then
                    local hum = ch:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 then
                        active[ch] = true
                        for _, fn in ipairs(M.ClimbFolders) do
                            local folder = world:FindFirstChild(fn)
                            local model = folder and folder:FindFirstChild(LocalPlayer.Name)
                            if model and model:IsA("Model") then active[model] = true end
                        end
                    end
                end
            end
            for inst in pairs(state.remembered) do
                if not active[inst] then F.restoreOne(inst) end
            end
            for inst in pairs(active) do
                local rec = state.remembered[inst]
                local cur = inst:GetAttribute(M.Attribute)
                if rec then
                    if cur ~= rec.Applied then rec.Value = cur end
                else
                    rec = { Value = cur }
                    state.remembered[inst] = rec
                end
                rec.Applied = state.factor
                if cur ~= state.factor then
                    inst:SetAttribute(M.Attribute, state.factor)
                end
            end
        end

        function F.stop()
            state.enabled = false
            if state.connection then
                state.connection:Disconnect()
                state.connection = nil
            end
            F.restoreAll()
        end

        function F.setEnabled(value)
            F.stop()
            state.enabled = value
            if value then
                F.apply()
                state.accumulator = 0
                local function onHB(dt)
                    state.accumulator = state.accumulator + dt
                    if state.accumulator >= M.TickInterval then
                        state.accumulator = 0
                        F.apply()
                    end
                end
                local cb = D.guard and D.guard(onHB) or onHB
                state.connection = D.RunService.Heartbeat:Connect(cb)
            end
        end

        function F.setFactor(value)
            state.factor = value
            F.apply()
        end

        D.library:GiveSignal(LocalPlayer.CharacterRemoving:Connect(F.restoreAll))
        D.library:OnUnload(F.stop)
        return F
    end
    return M
end

-- ============ AutoRun ============
Modules.AutoRun = function()
    local M = {}
    M.Defaults = { AutoRun = false }
    M.ScanInterval = 0.5
    M.StepInterval = 0.1
    M.MinHealth = 50

    function M.new(D)
        local LocalPlayer, library, toggles = D.LocalPlayer, D.library, D.toggles
        local UIS, RunSvc, getRole = D.UserInputService, D.RunService, D.getRole
        local guardFn = D.guard or function(fn) return fn end
        local F = {}
        local enabled = false
        local connection = nil
        local controller = nil
        local savedShift = nil
        local nextScan = 0
        local accumulated = 0

        local function isPC()
            local platform = LocalPlayer:GetAttribute("platform")
            if D.deviceFlag then return false end
            if library.IsMobile then return false end
            return platform ~= "Mobile" and platform ~= "Console" and UIS.KeyboardEnabled
        end

        local function isControllerRaw(candidate, character, humanoid)
            if type(candidate) ~= "table" then return false end
            if rawget(candidate, "character") ~= character then return false end
            if rawget(candidate, "humanoid") ~= humanoid then return false end
            if type(candidate._syncSprint) ~= "function" then return false end
            if type(candidate._checkConditions) ~= "function" then return false end
            if type(candidate._refreshMobileButtons) ~= "function" then return false end
            local animSrc, mother = candidate.animationSource, candidate.motherscript
            local ok
            if animSrc then
                local sameP = animSrc.Parent == character
                if sameP then
                    local isLS = animSrc:IsA("LocalScript")
                    ok = if isLS then animSrc.Enabled ~= false else not isLS
                else
                    ok = sameP
                end
            else
                ok = not animSrc
            end
            return ok and (if mother then mother == character:FindFirstChild("CheckInterractable") else not mother)
        end
        local isController = guardFn(isControllerRaw)

        local function reset()
            local cur = controller
            controller = nil
            nextScan = 0
            if cur then
                if cur.character.Parent and cur.humanoid.Parent then
                    if cur.isShiftHeld == true then
                        cur.isShiftHeld = savedShift
                        pcall(function() cur:_syncSprint() end)
                        if cur.runevent then
                            pcall(function() cur.runevent:FireServer(cur.character, savedShift == true) end)
                        end
                        pcall(function() cur:_refreshMobileButtons() end)
                        pcall(function() cur:_checkConditions() end)
                    end
                end
            end
        end

        local function stepRaw()
            local ch = LocalPlayer.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if (not enabled or not isPC()) or library.Unloaded
                or getRole() ~= "Survivor" or not ch or not ch.Parent
                or not hum or hum.Health <= M.MinHealth
                or ch:GetAttribute("Knocked")
                or ch:GetAttribute("IsHooked")
                or ch:GetAttribute("IsCarried")
                or ch:GetAttribute("Chained")
                or ch:GetAttribute("ChainReeling")
                or ch:GetAttribute("RoundScriptsActive") == false then
                reset(); return
            end
            if controller and not isController(controller, ch, hum) then
                reset(); nextScan = 0
            end
            local now = os.clock()
            if not controller and now >= nextScan then
                nextScan = now + M.ScanInterval
                local found
                if type(getgc) == "function" then
                    for _, c in pairs(getgc(true)) do
                        if isController(c, ch, hum) then found = c end
                    end
                end
                if found ~= controller then
                    reset()
                    controller = found
                    savedShift = found and found.isShiftHeld
                end
            end
            local cur = controller
            if cur then
                if not cur.isCtrlHeld and not cur.isEmoting
                    and not ch:GetAttribute("Aiming")
                    and not ch:GetAttribute("Crouching") then
                    if cur.isShiftHeld ~= true or ch:GetAttribute("Sprinting") ~= true then
                        cur.isShiftHeld = true
                        pcall(function() cur:_syncSprint() end)
                        if cur.runevent then
                            pcall(function() cur.runevent:FireServer(ch, true) end)
                        end
                        pcall(function() cur:_refreshMobileButtons() end)
                        pcall(function() cur:_checkConditions() end)
                    end
                end
            end
        end
        local step = guardFn(stepRaw)

        local function heartbeat(dt)
            accumulated += dt
            if accumulated >= M.StepInterval then
                accumulated = 0
                step()
            end
        end

        local function cleanup()
            enabled = false
            if connection then connection:Disconnect(); connection = nil end
            reset(); nextScan = 0
        end

        function F.setEnabled(value)
            cleanup()
            if value then
                if isPC() then
                    if type(getgc) ~= "function" then
                        library:Notify("Auto Run: native controller unavailable", 3)
                        task.defer(function() if toggles.AutoRun then toggles.AutoRun:SetValue(false) end end)
                        return
                    end
                    enabled = true
                    step()
                    connection = RunSvc.Heartbeat:Connect(guardFn(heartbeat))
                else
                    task.defer(function()
                        if library.Unloaded then return end
                        if toggles.AutoRun then toggles.AutoRun:SetValue(false) end
                    end)
                end
            end
        end

        local function refresh()
            local pc = isPC()
            if pc then
                if toggles.AutoRun then toggles.AutoRun:SetDisabled(not pc) end
                return
            end
            cleanup()
            if toggles.AutoRun and toggles.AutoRun.Value then
                toggles.AutoRun:SetValue(false)
            end
            if toggles.AutoRun then toggles.AutoRun:SetDisabled(not pc) end
        end

        F.connect = function()
            refresh()
            library:GiveSignal(LocalPlayer:GetAttributeChangedSignal("platform"):Connect(refresh))
            library:GiveSignal(UIS:GetPropertyChangedSignal("KeyboardEnabled"):Connect(refresh))
            library:GiveSignal(UIS:GetPropertyChangedSignal("TouchEnabled"):Connect(refresh))
            library:GiveSignal(LocalPlayer.CharacterRemoving:Connect(function() reset(); nextScan = 0 end))
            library:GiveSignal(LocalPlayer.CharacterAdded:Connect(function() nextScan = 0 end))
            library:GiveSignal(LocalPlayer:GetPropertyChangedSignal("Team"):Connect(function() reset(); nextScan = 0 end))
            library:OnUnload(cleanup)
        end

        F.reset, F.cleanup, F.refresh, F.step, F.isPC = reset, cleanup, refresh, step, isPC
        return F
    end
    return M
end

-- ============ AutoVault ============
Modules.AutoVault = function()
    local M = {}
    M.Defaults = { AutoVaultGUI = false }
    M.Cooldown = 0.5
    M.SprintHoldTime = 0.15
    M.TapTime = 0.1
    M.NotifySeconds = 2

    function M.new(D)
        local LocalPlayer, library, toggles = D.LocalPlayer, D.library, D.toggles
        local UIS, RS = D.UserInputService, D.ReplicatedStorage
        local state = D.state or _G.VDSurvivorState
        local F = {}
        local generation = 0
        local lastRun = 0

        local function isPC()
            local platform = LocalPlayer:GetAttribute("platform")
            if D.deviceFlag then return false end
            if library.IsMobile then return false end
            local kb = UIS.KeyboardEnabled
            if kb then return platform ~= "Mobile" and platform ~= "Console" end
            return kb
        end

        local function cleanup()
            generation += 1
            for _, c in ipairs(state.guiVaultConns or {}) do c:Disconnect() end
            table.clear(state.guiVaultConns or {})
            if _G.InputHelper then
                pcall(function() _G.InputHelper.ReleaseKey(Enum.KeyCode.Space) end)
                pcall(function() _G.InputHelper.ReleaseKey(Enum.KeyCode.LeftShift) end)
            else
                pcall(function()
                    local vim = game:GetService("VirtualInputManager")
                    vim:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
                    vim:SendKeyEvent(false, Enum.KeyCode.LeftShift, false, game)
                end)
            end
        end

        local function vault()
            if library.Unloaded then return end
            if not isPC() then return end
            if not toggles.AutoVaultGUI or not toggles.AutoVaultGUI.Value then return end
            local mine = generation
            if os.clock() - lastRun < M.Cooldown then return end
            lastRun = os.clock()
            local ch = LocalPlayer.Character
            if not ch then return end
            if _G.InputHelper then
                pcall(function() _G.InputHelper.HoldKey(Enum.KeyCode.LeftShift) end)
            else
                pcall(function()
                    local vim = game:GetService("VirtualInputManager")
                    vim:SendKeyEvent(true, Enum.KeyCode.LeftShift, false, game)
                end)
            end
            ch:SetAttribute("IsSprinting", true)
            ch:SetAttribute("Sprinting", true)
            task.wait(M.SprintHoldTime)
            if generation ~= mine or library.Unloaded or not isPC() then return end
            if not toggles.AutoVaultGUI.Value then return end
            if LocalPlayer.Character ~= ch then return end
            local remotes = RS:FindFirstChild("Remotes")
            if remotes then
                local window = remotes:FindFirstChild("Window")
                local pallet = remotes:FindFirstChild("Pallet")
                if window then
                    if window:FindFirstChild("fastvault") then
                        pcall(function() window.fastvault:FireServer(LocalPlayer) end)
                    end
                    if window:FindFirstChild("VaultAnim") then
                        pcall(function() window.VaultAnim:FireServer("Fast", true) end)
                    end
                end
                if pallet then
                    if pallet:FindFirstChild("PalletSlideAnim") then
                        pcall(function() pallet.PalletSlideAnim:FireServer("Fast", true) end)
                    end
                    if pallet:FindFirstChild("PalletSlideEvent") then
                        pcall(function() pallet.PalletSlideEvent:FireServer(true) end)
                    end
                end
            end
            if ch then
                if _G.InputHelper then
                    pcall(function() _G.InputHelper.PressKey(Enum.KeyCode.Space, M.TapTime) end)
                else
                    pcall(function()
                        local vim = game:GetService("VirtualInputManager")
                        vim:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
                        task.wait(M.TapTime)
                        vim:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
                    end)
                end
            end
        end

        local function hook(inst)
            if not inst or not inst:IsA("GuiObject") then return end
            local name = inst.Name:lower()
            local text = ""
            if inst:IsA("TextLabel") or inst:IsA("TextButton") then
                text = tostring(inst.Text or ""):lower()
            end
            local match = name:find("vault") or text:find("vault")
                or (inst:IsA("ImageLabel") and name:find("space"))
            if not match then
                if not (name:find("slide") or text:find("slide")) then
                    return
                end
            end
            local ok = pcall(function() return inst.Visible end)
            if ok then
                local c = inst:GetPropertyChangedSignal("Visible"):Connect(function()
                    if inst.Visible and toggles.AutoVaultGUI and toggles.AutoVaultGUI.Value then
                        vault()
                    end
                end)
                table.insert(state.guiVaultConns, c)
                if inst.Visible then vault() end
            end
        end

        function F.setEnabled(value)
            if value then
                if isPC() then
                    for _, c in ipairs(state.guiVaultConns or {}) do pcall(function() c:Disconnect() end) end
                    state.guiVaultConns = {}
                    local pg = LocalPlayer:FindFirstChild("PlayerGui")
                    if pg then
                        for _, d in ipairs(pg:GetDescendants()) do hook(d) end
                        local c = pg.DescendantAdded:Connect(function(d)
                            if toggles.AutoVaultGUI and toggles.AutoVaultGUI.Value then hook(d) end
                        end)
                        table.insert(state.guiVaultConns, c)
                    end
                    library:Notify("auto vault: enabled", M.NotifySeconds)
                else
                    cleanup()
                    task.defer(function()
                        if library.Unloaded then return end
                        if toggles.AutoVaultGUI then toggles.AutoVaultGUI:SetValue(false) end
                    end)
                end
            else
                cleanup()
                library:Notify("auto vault: disabled", M.NotifySeconds)
            end
        end

        local function refresh()
            local pc = isPC()
            if pc then
                if toggles.AutoVaultGUI then toggles.AutoVaultGUI:SetDisabled(not pc) end
                return
            end
            cleanup()
            if toggles.AutoVaultGUI then
                if toggles.AutoVaultGUI.Value then toggles.AutoVaultGUI:SetValue(false) end
                toggles.AutoVaultGUI:SetDisabled(not pc)
            end
        end

        F.connect = function()
            refresh()
            library:GiveSignal(LocalPlayer:GetAttributeChangedSignal("platform"):Connect(refresh))
            library:GiveSignal(UIS:GetPropertyChangedSignal("KeyboardEnabled"):Connect(refresh))
            library:GiveSignal(UIS:GetPropertyChangedSignal("TouchEnabled"):Connect(refresh))
            library:GiveSignal(LocalPlayer.CharacterRemoving:Connect(cleanup))
            library:OnUnload(cleanup)
        end

        F.isPC, F.cleanup, F.vault, F.hook, F.refresh = isPC, cleanup, vault, hook, refresh
        return F
    end
    return M
end

-- ============ PerfectVault ============
Modules.PerfectVault = function()
    local M = {}
    M.Defaults = { PerfectVault = false }
    M.MinHealth = 50
    M.Patched = { "_isFacingStraightEnough", "_validateFastVault", "_onVaultAnimation" }

    function M.new(D)
        local LocalPlayer, library, getRole = D.LocalPlayer, D.library, D.getRole
        local controller = D.controller
        if not controller then
            return {
                setEnabled = function() end,
                uninstall = function() end,
                _unavailable = true,
            }
        end
        local guardFn = D.guard or function(fn) return fn end
        local F = {}
        local enabled = false
        local originals = {}
        local replacements = {}

        local function canVault(self)
            local ch = LocalPlayer.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if not enabled then return false end
            if library.Unloaded then return false end
            if getRole() ~= "Survivor" then return false end
            if not ch or not hum then return false end
            if self.character ~= ch then return false end
            if self.humanoid ~= hum then return false end
            if not ch:IsDescendantOf(workspace) then return false end
            if not (hum.Health > M.MinHealth) then return false end
            if self:_movementLocked() then return false end
            if not self:_isGrounded() then return false end
            if ch:GetAttribute("Trapped") then return false end
            if ch:GetAttribute("Chained") then return false end
            if ch:GetAttribute("ChainReeling") then return false end
            if ch:GetAttribute("IsHooked") then return false end
            return not ch:GetAttribute("IsCarried")
        end

        local function install()
            if next(replacements) ~= nil then return end
            for _, name in ipairs(M.Patched) do
                assert(type(controller[name]) == "function", "perfect vault unavailable")
            end
            for _, name in ipairs(M.Patched) do
                originals[name] = controller[name]
            end
            replacements._isFacingStraightEnough = guardFn(function(self, ...)
                if canVault(self) then return true, 0 end
                return originals._isFacingStraightEnough(self, ...)
            end)
            replacements._validateFastVault = guardFn(function(self, ...)
                if canVault(self) then return true end
                return originals._validateFastVault(self, ...)
            end)
            replacements._onVaultAnimation = guardFn(function(self, arg2, arg3, ...)
                local forced = canVault(self) or arg3
                return originals._onVaultAnimation(self, arg2, forced, ...)
            end)
            for name, fn in pairs(replacements) do
                controller[name] = fn
            end
        end

        function F.setEnabled(value)
            if value then
                install()
                enabled = value
            else
                enabled = value
            end
        end

        function F.uninstall()
            enabled = false
            for name, fn in pairs(replacements) do
                if controller[name] == fn then
                    controller[name] = originals[name]
                end
            end
        end

        F.canVault, F.install = canVault, install
        return F
    end
    return M
end

-- ============ InfiniteLunge ============
Modules.InfiniteLunge = function()
    local M = {}
    M.Defaults = { Enabled = false }
    M.StepInterval = 0.1
    M.ScanInterval = 2.5
    M.MaxHoldLimit = 1.2

    function M.new(D)
        local LocalPlayer = D.LocalPlayer
        local RunSvc = D.RunService
        local library = D.library
        local getRole = D.getRole
        local optionsT = D.options or {}
        local wrapFn = D.wrap or function(fn) return fn end
        local executor = D.executor or {
            getgc = getgc, islclosure = islclosure, getfenv = getfenv,
            getconnections = getconnections, hookfunction = hookfunction, debug = debug,
        }
        local F = {}
        local enabled = false
        local connection = nil
        local accumulated = 0
        local lastCharacter = nil
        local nextScan = 0
        local cachedData = nil
        local lastToken = nil
        local wasLunging = false
        local hookedFunction = nil
        local originalFunction = nil
        local originalHolds = {}
        local patchedClosures = {}

        function F.reset()
            for attack, rec in pairs(originalHolds) do
                if attack.maxHold == math.huge then attack.maxHold = rec.Value end
            end
            for closure, rec in pairs(patchedClosures) do
                pcall(function()
                    if executor.debug.getupvalues(closure)[rec.Index] == math.huge then
                        executor.debug.setupvalue(closure, rec.Index, rec.Value)
                    end
                end)
            end
            table.clear(originalHolds)
            table.clear(patchedClosures)
            if hookedFunction then
                pcall(function() executor.hookfunction(hookedFunction, originalFunction) end)
            end
            hookedFunction, originalFunction = nil, nil
            lastCharacter = nil; nextScan = 0; cachedData = nil
            lastToken = nil; wasLunging = false
        end

        function F.isActive(data)
            local ch, state = data.character, data.state
            return enabled
                and LocalPlayer.Character == ch
                and getRole() == "Killer"
                and data.humanoid.Health > 0
                and state.isLunging
                and not state.isTrueStunned
                and not state.isStunned
                and not state.isVaulting
                and not state.isBreaking
                and not ch:GetAttribute("IsStunned")
                and not ch:GetAttribute("Immobile")
                and not ch:GetAttribute("IsCarrying")
                and not ch:GetAttribute("spearmode")
                and not ch:GetAttribute("Disabled")
        end

        function F.patchClosure(closure, character)
            local debugLib = executor.debug
            local uvs = debugLib.getupvalues(closure)
            if #uvs ~= 5 then return end
            if type(uvs[1]) ~= "boolean" then return end
            if type(uvs[2]) ~= "number" then return end
            if type(uvs[3]) ~= "number" then return end
            if uvs[4] ~= character then return end
            if type(uvs[5]) ~= "function" then return end
            if debugLib.info(uvs[5], "n") ~= "endAttack" then return end
            if uvs[3] <= 0 or uvs[3] > M.MaxHoldLimit then return end
            if not patchedClosures[closure] then
                patchedClosures[closure] = { Index = 3, Value = uvs[3] }
            end
            debugLib.setupvalue(closure, 3, math.huge)
        end
        local patch = wrapFn(F.patchClosure)

        local function isAnimationClosure(fn, character)
            local ok, env = pcall(executor.getfenv, fn)
            local script_ = ok and env.script
            return script_ and script_.Parent == character and script_.Name == "Animations"
        end

        function F.apply(force)
            local debugLib = executor.debug
            local ch = LocalPlayer.Character
            if ch ~= lastCharacter then
                F.reset(); lastCharacter = ch
            elseif getRole() ~= "Killer" then
                F.reset(); lastCharacter = ch
            end
            if not ch then return end
            if getRole() ~= "Killer" then return end
            local hum = ch:FindFirstChildOfClass("Humanoid")
            if not hum or hum.Health <= 0 then F.reset(); return end

            local now = os.clock()
            local known = cachedData
                and cachedData.character == ch
                and cachedData.humanoid == hum
                and cachedData.humanoid.Parent
            local isVeil = ch:GetAttribute("Veil") == true or ch:GetAttribute("MorphedKiller") == "Veil"
            local state = known and cachedData.state
            local lunging = state and state.isLunging and not ch:GetAttribute("spearmode")
            local token = state and state.actionToken
            local fresh = isVeil and lunging
                and (if wasLunging then token ~= lastToken else not wasLunging)
            lastToken, wasLunging = token, lunging == true
            if known and not fresh then return end

            if fresh and type(executor.getconnections) == "function" then
                local ok, conns = pcall(executor.getconnections, RunSvc.RenderStepped)
                if ok then
                    for _, c in ipairs(conns) do
                        local fn = c.Function
                        if type(fn) == "function" and executor.islclosure(fn) then
                            if isAnimationClosure(fn, ch) then patch(fn, ch) end
                        end
                    end
                    return
                end
            end

            if fresh or force or now >= nextScan then
                nextScan = now + M.ScanInterval
                local foundData, recover = nil, nil
                if type(executor.getgc) == "function" then
                    for _, obj in pairs(executor.getgc(true)) do
                        if type(obj) == "table"
                            and rawget(obj, "character") == ch
                            and type(rawget(obj, "state")) == "table"
                            and rawget(obj, "humanoid") then
                            local config = rawget(obj, "config")
                            local attack = type(config) == "table" and rawget(config, "attack")
                            if type(attack) == "table"
                                and type(rawget(attack, "maxHold")) == "number"
                                and type(rawget(attack, "lungeThreshold")) == "number" then
                                if not originalHolds[attack] then
                                    originalHolds[attack] = { Value = attack.maxHold }
                                end
                                attack.maxHold = math.huge
                                cachedData = obj
                            end
                        elseif type(obj) == "function" and executor.islclosure(obj) then
                            if isAnimationClosure(obj, ch) then
                                if debugLib.info(obj, "n") == "attackHandler" then
                                    for _, uv in pairs(debugLib.getupvalues(obj)) do
                                        if type(uv) == "table"
                                            and rawget(uv, "character") == ch
                                            and rawget(uv, "state")
                                            and rawget(uv, "humanoid") then
                                            foundData, cachedData = uv, uv
                                        end
                                        if type(uv) == "function" and debugLib.info(uv, "n") == "recoverUnconfirmedMelee" then
                                            recover = uv
                                        end
                                    end
                                end
                                patch(obj, ch)
                            end
                        end
                    end
                end

                local uvs = recover and debugLib.getupvalues(recover)
                if recover and foundData and not hookedFunction
                    and uvs[1] == ch and uvs[3] == foundData
                    and type(uvs[5]) == "boolean" then
                    local orig
                    orig = executor.hookfunction(recover, wrapFn(function(...)
                        local u = debugLib.getupvalues(originalFunction or recover)
                        if F.isActive(foundData)
                            and u[5] == true
                            and type(foundData.isActionToken) == "function"
                            and foundData.isActionToken(select(1, ...)) then
                            return
                        end
                        return orig(...)
                    end))
                    hookedFunction = recover
                    originalFunction = orig
                end
            end
        end

        local function stop()
            enabled = false
            if connection then connection:Disconnect(); connection = nil end
            F.reset()
        end
        F.stop = stop

        function F.setEnabled(value)
            stop()
            if value then
                local available = type(executor.getgc) == "function"
                    and type(executor.islclosure) == "function"
                    and type(executor.getfenv) == "function"
                    and executor.debug and type(executor.debug.getupvalues) == "function"
                    and type(executor.debug.setupvalue) == "function"
                    and type(executor.hookfunction) == "function"
                if available then
                    enabled = true
                    F.apply(true)
                    local step = wrapFn(function(dt)
                        accumulated = accumulated + dt
                        if accumulated >= M.StepInterval then
                            accumulated = 0
                            F.apply()
                        end
                    end)
                    connection = RunSvc.Heartbeat:Connect(step)
                else
                    library:Notify("Infinite Lunge is unavailable in this session.", 3)
                    task.defer(function()
                        local t = optionsT.InfiniteLunge
                        if t then t:SetValue(false) end
                    end)
                end
            end
        end

        function F.onCharacterRemoving() F.reset() end
        function F.unload() F.setEnabled(false) end

        if LocalPlayer.CharacterRemoving then
            library:GiveSignal(LocalPlayer.CharacterRemoving:Connect(F.onCharacterRemoving))
        end
        library:OnUnload(F.unload)

        return F
    end
    return M
end

-- ============ AttackAim ============
Modules.AttackAim = function()
    local M = {}
    M.Defaults = {
        KillerAttackAim = false, KillerAttackAimKey = "None",
        KillerAttackAimFOV = 180, KillerAttackAimSmoothness = 6,
        KillerAttackAimDistance = 30, KillerAttackAimOnlyAttack = true,
        KillerAttackAimStick = true, KillerAttackAimPrediction = true,
        KillerAttackAimShowFOV = false, KillerAttackAimPart = "HumanoidRootPart",
    }
    M.AimParts = { "Head", "HumanoidRootPart", "Closest" }
    M.ClosestParts = { "Head", "Torso", "UpperTorso", "HumanoidRootPart" }
    M.AttackAnimations = { "attack", "attackfr", "lungehold", "frenzylungehold" }
    M.MinHealth = 50
    M.ScanInterval = 1
    M.AttackWindow = 0.35
    M.LeadTime = 0.045
    M.MaxTrackedSpeed = 100
    M.VelocityWindow = 0.2
    M.VelocityStep = 1 / 60

    function M.new(D)
        local LocalPlayer = D.LocalPlayer
        local Players = D.Players
        local RS = D.ReplicatedStorage
        local RunSvc = D.RunService
        local UIS = D.UserInputService
        local library = D.library
        local getRole = D.getRole
        local host = D.host or {}
        local isExcluded = D.isExcluded or function() return false end
        local hasDrawing = D.hasDrawing
        if hasDrawing == nil then hasDrawing = Drawing ~= nil end
        local S = D.settings or {}
        local function setting(flag)
            local v = S[flag]
            if v == nil then v = M.Defaults[flag] end
            return v
        end

        local enabled = false
        local onlyAttack = setting("KillerAttackAimOnlyAttack")
        local stick = setting("KillerAttackAimStick")
        local prediction = setting("KillerAttackAimPrediction")
        local showFov = setting("KillerAttackAimShowFOV")
        local fovRadius = setting("KillerAttackAimFOV")
        local smoothness = setting("KillerAttackAimSmoothness")
        local maxDistance = setting("KillerAttackAimDistance")
        local aimPart = setting("KillerAttackAimPart")
        local connection, fovCircle
        local lastCharacter, controller, nextScan, scannedGc = nil, nil, 0, false
        local stickyTarget, stickLost, wasAttacking = nil, false, false
        local partCache = setmetatable({}, { __mode = "k" })
        local velocities = setmetatable({}, { __mode = "k" })
        local candidates = {}
        local rayFilter = {}
        local keybinds = D.keybinds
        if not keybinds then
            local ok, kb = pcall(function()
                local mods = RS:FindFirstChild("Modules")
                local sv = mods and mods:FindFirstChild("Survivors")
                local cfg = sv and sv:FindFirstChild("KeybindsConfig")
                if cfg then return require(cfg) end
            end)
            if ok and kb then keybinds = kb else
                keybinds = { isDown = function() return false end }
            end
        end
        local rayParams = RaycastParams.new()
        rayParams.FilterType = Enum.RaycastFilterType.Exclude
        rayParams.IgnoreWater = true
        local F = {}

        function F.reset(full)
            stickyTarget, wasAttacking, stickLost = nil, false, false
            if full then
                lastCharacter, controller, nextScan, scannedGc = nil, nil, 0, false
                table.clear(partCache)
            end
            table.clear(velocities)
            if fovCircle then fovCircle.Visible = false end
        end
        local reset = F.reset

        function F.disable()
            if connection then connection:Disconnect(); connection = nil end
            reset()
        end
        local disable = F.disable

        local function cachedChild(parent, cache, name)
            local child = cache[name]
            if child then
                if child.Parent ~= parent then
                    local fresh = parent:FindFirstChild(name)
                    cache[name] = fresh; child = fresh
                end
            else
                local fresh = parent:FindFirstChild(name)
                cache[name] = fresh; child = fresh
            end
            return child
        end

        local function pickPart(ch, cache, camera, center)
            if aimPart ~= "Closest" then
                local p = cachedChild(ch, cache, aimPart) or cachedChild(ch, cache, "HumanoidRootPart")
                return p
            end
            local bestD, bestP = 1/0, nil
            for _, name in ipairs(M.ClosestParts) do
                local p = cachedChild(ch, cache, name)
                if p and p:IsA("BasePart") then
                    local scr, on = camera:WorldToViewportPoint(p.Position)
                    if on and scr.Z > 0 then
                        local dx, dy = scr.X - center.X, scr.Y - center.Y
                        local d2 = dx*dx + dy*dy
                        if d2 < bestD then bestD, bestP = d2, p end
                    end
                end
            end
            return bestP, bestD
        end

        local function candidate(player, root, camera, center)
            local ch, team = player ~= LocalPlayer and player.Character, player.Team
            if not ch then return nil end
            if not team then return nil end
            if not team.Name:lower():find("survivor", 1, true) then return nil end
            if isExcluded(player) then return nil end
            if not ch:IsDescendantOf(workspace) then return nil end
            local rec = partCache[ch]
            if not rec then rec = {}; partCache[ch] = rec end
            local hum = rec.Humanoid
            if if hum then hum.Parent ~= ch else not hum then
                hum = ch:FindFirstChildOfClass("Humanoid")
                rec.Humanoid = hum
            end
            if not hum then return nil end
            if hum.Health <= M.MinHealth then return nil end
            if player:GetAttribute("IsDead") then return nil end
            if ch:GetAttribute("RoundScriptsActive") == false then return nil end
            if ch:GetAttribute("Knocked") then return nil end
            if ch:GetAttribute("IsKnocked") then return nil end
            if ch:GetAttribute("Downed") then return nil end
            if ch:GetAttribute("IsHooked") then return nil end
            if ch:GetAttribute("IsCarried") then return nil end
            local part, d2 = pickPart(ch, rec, camera, center)
            if not part or not part:IsA("BasePart") then return nil end
            local position = part.Position
            local offset = position - root.Position
            if offset:Dot(offset) > maxDistance * maxDistance then return nil end
            if not d2 then
                local scr, on = camera:WorldToViewportPoint(position)
                if not on or scr.Z <= 0 then return nil end
                local dx, dy = scr.X - center.X, scr.Y - center.Y
                d2 = dx*dx + dy*dy
            end
            if d2 > fovRadius * fovRadius then return nil end
            rec.Player = player; rec.Character = ch; rec.Part = part; rec.Distance = d2
            return rec
        end

        local function lineClear(target, ch, origin)
            rayFilter[1], rayFilter[2] = ch, target.Character
            rayParams.FilterDescendantsInstances = rayFilter
            local hit = workspace:Raycast(origin, target.Part.Position - origin, rayParams)
            return not hit
        end

        local function closer(a, b)
            return a.Distance < b.Distance or (a.Distance == b.Distance and a.Order < b.Order)
        end

        function F.getController(ch, now)
            if controller and controller.character == ch and controller.humanoid.Parent == ch then
                return controller
            end
            controller = nil
            if now < nextScan then return nil end
            nextScan = now + M.ScanInterval
            local hum = ch:FindFirstChildOfClass("Humanoid")
            local function check(c)
                if type(c) == "table"
                    and rawget(c, "character") == ch
                    and rawget(c, "player") == LocalPlayer
                    and type(rawget(c, "state")) == "table"
                    and type(rawget(c, "animations")) == "table"
                    and type(rawget(c, "config")) == "table"
                    and type(c.config.attack) == "table"
                    and c.humanoid == hum then
                    controller = c
                    return true
                end
                return false
            end
            local gc = getconnections
            local guv = getupvalues or (debug and debug.getupvalues)
            local usable = type(gc) == "function" and type(guv) == "function"
            local remotes = RS:FindFirstChild("Remotes")
            local attacks = remotes and remotes:FindFirstChild("Attacks")
            local after = attacks and attacks:FindFirstChild("AfterAttack")
            if after and usable then
                local ok, conns = pcall(gc, after.OnClientEvent)
                if ok then
                    for _, entry in ipairs(conns) do
                        local fn = entry.Function
                        if type(fn) == "function" then
                            local ok2, uvs = pcall(guv, fn)
                            if ok2 then
                                for _, uv in pairs(uvs) do
                                    if check(uv) then return controller end
                                end
                            end
                        end
                    end
                end
            end
            if (if usable then not usable else not scannedGc) and type(getgc) == "function" then
                scannedGc = true
                for _, obj in pairs(getgc(true)) do
                    if check(obj) then return controller end
                end
            end
        end

        function F.isAttacking(combat, hum)
            if combat then
                if combat.state.holdingAttack then return true end
                for _, name in ipairs(M.AttackAnimations) do
                    local track = combat.animations[name]
                    if track and track.IsPlaying then
                        if name:find("hold", 1, true) then
                            return true
                        elseif track.TimePosition / math.max(track.Speed, 0.01) <= M.AttackWindow then
                            return true
                        end
                    end
                end
            else
                local animator = hum:FindFirstChildOfClass("Animator")
                if animator then
                    for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                        local id = track.Animation and tostring(track.Animation.AnimationId):match("%d+")
                        if id and track.IsPlaying then
                            if host._LungeHoldAnimIDs and host._LungeHoldAnimIDs[id] then
                                return true
                            elseif host._KnownAttackAnimIDs and host._KnownAttackAnimIDs[id] then
                                if track.TimePosition / math.max(track.Speed, 0.01) <= M.AttackWindow then
                                    return true
                                end
                            end
                        end
                    end
                end
            end
            return false
        end

        function F.step(dt)
            if not enabled or library.Unloaded then disable(); return end
            local camera, ch = workspace.CurrentCamera, LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if ch ~= lastCharacter then reset(true); lastCharacter = ch end
            if not camera or not root or not hum or hum.Health <= 0
                or getRole() ~= "Killer"
                or camera.CameraType == Enum.CameraType.Scriptable
                or UIS:GetFocusedTextBox()
                or ch:GetAttribute("IsStunned")
                or ch:GetAttribute("IsCarrying")
                or ch:GetAttribute("Immobile") then
                reset(); return
            end
            local combat = F.getController(ch, os.clock())
            if combat then
                if combat.state.isStunned or combat.state.isTrueStunned or combat.state.isVaulting or combat.state.isBreaking then
                    reset(); return
                end
            end
            local center = camera.ViewportSize * 0.5
            if showFov then
                if hasDrawing then
                    if not fovCircle then
                        fovCircle = Drawing.new("Circle")
                        fovCircle.Thickness = 1
                        fovCircle.NumSides = 64
                        fovCircle.Filled, fovCircle.Transparency, fovCircle.Color = false, 1, Color3.new(1,1,1)
                    end
                    fovCircle.Position, fovCircle.Radius, fovCircle.Visible = center, fovRadius, true
                elseif fovCircle then
                    fovCircle.Visible = false
                end
            elseif fovCircle then
                fovCircle.Visible = false
            end
            local holding = keybinds.isDown("basicattack") or (combat and combat.state.holdingAttack == true)
            local attacking = holding or (stick and F.isAttacking(combat, hum))
            if not attacking then stickyTarget, stickLost = nil, false end
            if onlyAttack and not attacking then wasAttacking = false; return end
            if attacking and not wasAttacking then stickyTarget, stickLost = nil, false end
            wasAttacking = attacking

            local chosen = nil
            local head = (ch:FindFirstChild("Head") or root).Position
            if attacking and stick and stickyTarget then
                local kept = nil
                if stickyTarget.Player.Character == stickyTarget.Character then
                    kept = candidate(stickyTarget.Player, root, camera, center)
                    kept = kept and (if lineClear(kept, ch, head) then kept else nil)
                else
                    kept = chosen
                end
                if not kept then stickyTarget, stickLost = nil, true end
                chosen = kept
            end
            if not chosen and not stickLost then
                table.clear(candidates)
                for i, plr in ipairs(Players:GetPlayers()) do
                    local entry = candidate(plr, root, camera, center)
                    if entry then entry.Order = i; candidates[#candidates+1] = entry end
                end
                table.sort(candidates, closer)
                for _, entry in ipairs(candidates) do
                    if lineClear(entry, ch, head) then chosen = entry; break end
                end
                table.clear(candidates)
            end
            if not chosen then return end
            if attacking and stick then stickyTarget = stickyTarget or chosen end
            local part = chosen.Part
            local position, now, rec = part.Position, os.clock(), velocities[part]
            if not rec then
                rec = { Position = position, Time = now }
                velocities[part] = rec
            end
            local elapsed = now - rec.Time
            if elapsed >= M.VelocityStep then
                local velocity = (position - rec.Position) / elapsed
                rec.Velocity = elapsed <= M.VelocityWindow and velocity.Magnitude <= M.MaxTrackedSpeed and velocity or Vector3.zero
                rec.Position = position; rec.Time = now
            end
            local aimPoint = prediction and (rec.Velocity and (position + rec.Velocity * M.LeadTime) or position) or position
            if (aimPoint - camera.CFrame.Position).Magnitude <= 0.001 then return end
            local rate = math.clamp((21 - smoothness) * 1.5, 0.5, 30)
            camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(camera.CFrame.Position, aimPoint), 1 - math.exp(-rate * math.max(dt, 0)))
        end

        function F.setEnabled(value)
            enabled = value
            disable()
            if value then
                connection = RunSvc.RenderStepped:Connect(F.step)
            end
        end

        function F.setFOV(v) fovRadius = v end
        function F.setSmoothness(v) smoothness = v end
        function F.setDistance(v) maxDistance = v end
        function F.setOnlyAttack(v) onlyAttack = v; reset() end
        function F.setStick(v) stick = v; reset() end
        function F.setPrediction(v) prediction = v; table.clear(velocities) end
        function F.setShowFOV(v)
            showFov = v
            if fovCircle and not v then fovCircle.Visible = false end
        end
        function F.setAimPart(v) aimPart = v; stickyTarget = nil end
        function F.onCharacterRemoving() reset(true) end
        function F.onTeamChanged() reset(true) end
        function F.unload()
            enabled = false; disable(); reset(true)
            if fovCircle then pcall(function() fovCircle:Remove() end); fovCircle = nil end
        end

        library:GiveSignal(LocalPlayer.CharacterRemoving:Connect(F.onCharacterRemoving))
        library:GiveSignal(LocalPlayer:GetPropertyChangedSignal("Team"):Connect(F.onTeamChanged))
        library:OnUnload(F.unload)
        return F
    end
    return M
end

-- ============ MarkAim ============
Modules.MarkAim = function()
    local M = {}
    M.Defaults = {
        HiddenMarkSilentAim = false, HiddenMarkSilentAimKey = "None",
        HiddenMarkAutoSkill = false, HiddenMarkSnapline = true,
        HiddenMarkLineColor = Color3.new(0.541, 0.169, 0.886),
        HiddenMarkFillColor = Color3.new(0.541, 0.169, 0.886),
        HiddenMarkOutlineColor = Color3.new(1, 1, 1),
        HiddenMarkFOV = 180, HiddenMarkDistance = 41,
    }
    M.MinDistance = 5
    M.MaxDistance = 41
    M.MaxLeadTime = 0.4
    M.MinOffset = 0.5
    M.StepInterval = 0.1
    M.Cooldown = 1.5
    M.SearchInterval = 1

    function M.new(D)
        local LocalPlayer = D.LocalPlayer
        local Players = D.Players
        local RS = D.ReplicatedStorage
        local RunSvc = D.RunService
        local UIS = D.UserInputService
        local library = D.library
        local optionsT = D.options or {}
        local getRole = D.getRole
        local host = D.host or {}
        local wrapFn = D.wrap or function(fn) return fn end
        local executor = D.executor or {
            getgc = getgc, islclosure = islclosure,
            getupvalues = getupvalues, debug = debug,
        }
        local Drawing_ = D.drawing or Drawing
        local S = D.settings or {}
        local function setting(flag)
            local v = S[flag]; if v == nil then v = M.Defaults[flag] end; return v
        end
        local F = {}

        local silentAimEnabled = false
        local autoSkillEnabled = false
        local snaplineEnabled = setting("HiddenMarkSnapline")
        local fov = setting("HiddenMarkFOV")
        local maxDistance = setting("HiddenMarkDistance")
        local lineColor = setting("HiddenMarkLineColor")
        local fillColor = setting("HiddenMarkFillColor")
        local outlineColor = setting("HiddenMarkOutlineColor")
        local dashModule, originalNew, wrapper
        local autoSkillConn, accumulated = nil, 0
        local busy = false
        local cooldownUntil = 0
        local cachedPlayFunction, cachedCharacter, nextSearch = nil, nil, 0
        local renderConn
        local line, fill, outline = nil, nil, nil
        local rayParams = RaycastParams.new()
        rayParams.FilterType = Enum.RaycastFilterType.Exclude
        rayParams.RespectCanCollide = true
        rayParams.IgnoreWater = true

        function F.isHidden(ch)
            if getRole() == "Killer" and ch then
                if ch:GetAttribute("MorphedKiller") == "Hidden" then return true end
                local det = host._DetectKillerType
                if det then return det(ch) == "Hidden" end
            end
            return false
        end

        function F.findTarget(ch, ignoreRange)
            local root = ch:FindFirstChild("HumanoidRootPart")
            local camera = workspace.CurrentCamera
            if not root or not camera then return nil end
            rayParams.CollisionGroup = root.CollisionGroup
            local look = camera.CFrame.LookVector
            local flatLook = Vector3.new(look.X, 0, look.Z)
            if flatLook.Magnitude < 0.001 then return nil end
            local cameraDir = flatLook.Unit
            local bestDir, bestPoint, bestRoot, bestInRange, bestAngle = nil, nil, nil, nil, nil
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer and player.Team and player.Team.Name == "Survivors" then
                    local tc = player.Character
                    if tc then
                        local tr = tc:FindFirstChild("HumanoidRootPart")
                        local hum = tc:FindFirstChildOfClass("Humanoid")
                        if tr and hum and hum.Health > 0
                            and tc:GetAttribute("Knocked") ~= true
                            and not tc:GetAttribute("IsCarried")
                            and not tc:GetAttribute("IsHooked") then
                            local offset = tr.Position - root.Position
                            local flat = Vector3.new(offset.X, 0, offset.Z)
                            local distance = flat.Magnitude
                            if distance > M.MinOffset and (ignoreRange or distance <= maxDistance) then
                                local angle = math.deg(math.acos(math.clamp(cameraDir:Dot(flat.Unit), -1, 1)))
                                local lead = M.MaxLeadTime * (1 - math.sqrt(1 - math.min(distance / M.MaxDistance, 1)))
                                local vel = tr.AssemblyLinearVelocity
                                local pred = flat + Vector3.new(vel.X, 0, vel.Z) * lead
                                if not (pred.Magnitude < M.MinOffset) then flat = pred end
                                local inRange = distance <= maxDistance and distance <= M.MaxDistance
                                    and flat.Magnitude <= M.MaxDistance and flat.Magnitude <= maxDistance
                                if (ignoreRange or inRange) and angle <= fov * 0.5 and (bestAngle == nil or angle < bestAngle) then
                                    local exclude = { ch, tc }
                                    if camera then exclude[#exclude+1] = camera end
                                    rayParams.FilterDescendantsInstances = exclude
                                    local clear = ignoreRange or (not workspace:Raycast(root.Position, offset, rayParams)
                                        and not workspace:Shapecast(root, flat, rayParams))
                                    if clear then
                                        bestDir = flat.Unit; bestPoint = root.Position + flat
                                        bestAngle = angle; bestRoot = tr; bestInRange = inRange
                                    end
                                end
                            end
                        end
                    end
                end
            end
            if not bestDir then return nil end
            return bestDir, bestPoint, bestRoot, bestInRange
        end

        local function makeWrapper()
            return function(self, direction, ...)
                if not silentAimEnabled and not autoSkillEnabled then
                    return originalNew(self, direction, ...)
                end
                if not library.Unloaded and LocalPlayer.Character == self
                    and typeof(direction) == "Vector3" and F.isHidden(self) then
                    local target = F.findTarget(self)
                    if target then direction = target * math.max(direction.Magnitude, 1) end
                end
                return originalNew(self, direction, ...)
            end
        end

        function F.ensureHook()
            if wrapper and dashModule and dashModule.new == wrapper then return true end
            local modules = RS:FindFirstChild("Modules")
            local killers = modules and modules:FindFirstChild("Killers")
            local dash = killers and killers:FindFirstChild("HiddenMarkDash")
            local ok, loaded = pcall(function()
                if dash then return require(dash) end
            end)
            if not ok or type(loaded) ~= "table" or type(loaded.new) ~= "function" then return false end
            dashModule = loaded; originalNew = loaded.new
            wrapper = makeWrapper()
            loaded.new = wrapper
            return true
        end

        function F.restoreHook()
            if dashModule and wrapper and dashModule.new == wrapper then
                dashModule.new = originalNew
            end
            dashModule, wrapper, originalNew = nil, nil, nil
        end

        function F.findPlayFunction(ch)
            if cachedCharacter == ch and cachedPlayFunction then return cachedPlayFunction end
            if os.clock() < nextSearch then return nil end
            nextSearch = os.clock() + M.SearchInterval
            cachedPlayFunction, cachedCharacter = nil, nil
            local powers = ch:FindFirstChild("Powers")
            if not powers then return nil end
            local getUv = executor.getupvalues or (executor.debug and executor.debug.getupvalues)
            if not getUv or type(executor.getgc) ~= "function" then return nil end
            local ok, list = pcall(executor.getgc)
            if not ok then return nil end
            for _, fn in ipairs(list) do
                if type(fn) == "function" and executor.islclosure(fn)
                    and executor.debug.info(fn, "s") == powers:GetFullName()
                    and executor.debug.info(fn, "n") == "playM2Animation" then
                    local ok2, uvs = pcall(getUv, fn)
                    if ok2 then
                        for _, v in pairs(uvs) do
                            if v == ch then
                                cachedPlayFunction = fn
                                cachedCharacter = ch
                                return fn
                            end
                        end
                    end
                end
            end
        end

        function F.autoSkillStep(dt)
            accumulated = accumulated + dt
            if accumulated < M.StepInterval then return end
            accumulated = 0
            if busy or library.Unloaded then return end
            if os.clock() < cooldownUntil then return end
            local ch = LocalPlayer.Character
            if not F.isHidden(ch) or not ch:IsDescendantOf(workspace) then return end
            if not workspace:FindFirstChild("Map") then return end
            if ch:GetAttribute("RoundScriptsActive") == false then return end
            if LocalPlayer:GetAttribute("IsDead") then return end
            if UIS:GetFocusedTextBox() then return end
            local hum = ch:FindFirstChildOfClass("Humanoid")
            local root = ch:FindFirstChild("HumanoidRootPart")
            if not hum or hum.Health <= 0 or not root or root.Anchored then return end
            if ch:GetAttribute("IsStunned") or ch:GetAttribute("IsCarrying") or ch:GetAttribute("Immobile") then return end
            if root:FindFirstChild("HiddenMarkVelocity") then return end
            local inter = ch:FindFirstChild("CheckInterractable")
            if inter and inter:GetAttribute("action") then return end
            if not F.findTarget(ch) then return end
            local play = F.findPlayFunction(ch)
            if not play then return end
            busy = true
            cooldownUntil = os.clock() + M.Cooldown
            task.spawn(function()
                local ok, err = true, nil
                if autoSkillEnabled and not library.Unloaded
                    and LocalPlayer.Character == ch and F.isHidden(ch) and F.findTarget(ch) then
                    ok, err = pcall(play)
                end
                busy = false
                if not ok and not library.Unloaded then
                    library:Notify("hidden auto skill stopped: " .. tostring(err), 4)
                    if optionsT.HiddenMarkAutoSkill then optionsT.HiddenMarkAutoSkill:SetValue(false) end
                end
            end)
        end

        function F.stopAutoSkill()
            if autoSkillConn then autoSkillConn:Disconnect(); autoSkillConn = nil end
            cachedPlayFunction, cachedCharacter, nextSearch, accumulated = nil, nil, 0, 0
        end

        function F.startAutoSkill()
            F.stopAutoSkill()
            if autoSkillEnabled then
                autoSkillConn = RunSvc.Heartbeat:Connect(wrapFn(F.autoSkillStep))
            end
        end

        function F.clearVisuals()
            if renderConn then renderConn:Disconnect(); renderConn = nil end
            if line then line:Remove(); line = nil end
            if fill then fill:Remove(); fill = nil end
            if outline then outline:Remove(); outline = nil end
        end

        function F.renderStep()
            if line then line.Visible = false end
            if fill then fill.Visible = false end
            if outline then outline.Visible = false end
            local ch, camera = LocalPlayer.Character, workspace.CurrentCamera
            if library.Unloaded or not ch or not camera or not F.isHidden(ch) then return end
            local dir, point, targetRoot, inRange = F.findTarget(ch, true)
            if not dir or not targetRoot then return end
            local scr, on = camera:WorldToViewportPoint(targetRoot.Position)
            if not on or scr.Z <= 0 then return end
            local pos = Vector2.new(scr.X, scr.Y)
            if line then line.From = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y); line.To = pos; line.Visible = true end
            if fill then fill.Position = pos; fill.Visible = inRange end
            if outline then outline.Position = pos; outline.Visible = true end
        end

        function F.refreshVisuals()
            F.clearVisuals()
            if not snaplineEnabled then return end
            if type(Drawing_) ~= "table" or type(Drawing_.new) ~= "function" then return end
            line = Drawing_.new("Line")
            line.Color = lineColor; line.Thickness = 1.5; line.Transparency = 0.7; line.Visible = false
            fill = Drawing_.new("Circle")
            fill.Color = fillColor; fill.Thickness = 0; fill.Filled = true; fill.Radius = 5; fill.Visible = false
            outline = Drawing_.new("Circle")
            outline.Color = outlineColor; outline.Thickness = 1.5; outline.Filled = false; outline.Radius = 7; outline.Visible = false
            renderConn = RunSvc.RenderStepped:Connect(wrapFn(F.renderStep))
        end

        function F.setEnabled(value)
            silentAimEnabled = value
            F.refreshVisuals()
            if value then
                if not F.ensureHook() then
                    library:Notify("mark silent aim is unavailable in this session.", 3)
                end
            elseif autoSkillEnabled then
                if not F.ensureHook() then
                    library:Notify("mark silent aim is unavailable in this session.", 3)
                end
            else
                F.restoreHook()
            end
        end

        function F.setAutoSkill(value)
            autoSkillEnabled = value
            if value then
                local available = type(executor.getgc) == "function"
                    and type(executor.islclosure) == "function"
                    and executor.debug and type(executor.debug.info) == "function"
                    and (type(executor.getupvalues) == "function"
                        or (executor.debug and type(executor.debug.getupvalues) == "function"))
                    and F.ensureHook()
                if not available then
                    library:Notify("hidden auto skill: native controller unavailable.", 4)
                    task.defer(function()
                        if library.Unloaded then return end
                        if optionsT.HiddenMarkAutoSkill then optionsT.HiddenMarkAutoSkill:SetValue(false) end
                    end)
                    return
                end
            else
                if not silentAimEnabled then F.restoreHook() end
            end
            F.startAutoSkill()
        end

        function F.setSnapline(v) snaplineEnabled = v; F.refreshVisuals() end
        function F.setLineColor(c) lineColor = c; if line then line.Color = c end end
        function F.setFillColor(c) fillColor = c; if fill then fill.Color = c end end
        function F.setOutlineColor(c) outlineColor = c; if outline then outline.Color = c end end
        function F.setFOV(v) fov = v end
        function F.setDistance(v) maxDistance = math.clamp(v, M.MinDistance, M.MaxDistance) end
        function F.onCharacterRemoving() cachedPlayFunction, cachedCharacter, nextSearch = nil, nil, 0 end
        function F.unload()
            silentAimEnabled, autoSkillEnabled = false, false
            F.stopAutoSkill(); F.clearVisuals(); F.restoreHook()
        end

        F.refreshVisuals()
        library:GiveSignal(LocalPlayer.CharacterRemoving:Connect(F.onCharacterRemoving))
        library:OnUnload(F.unload)
        return F
    end
    return M
end

-- ============ ChainAim (Butcher) ============
Modules.ChainAim = function()
    local M = {}
    M.Defaults = {
        ButcherAutoChain = false, ButcherChainSilentAim = false,
        ButcherChainKey = "None", ButcherChainFOV = 180,
        ButcherChainDrawFOV = false, ButcherChainSnapline = false,
        ButcherChainLineColor = Color3.new(0.541, 0.169, 0.886),
        ButcherChainFillColor = Color3.new(0.541, 0.169, 0.886),
        ButcherChainOutlineColor = Color3.new(1, 1, 1),
        ButcherChainedIndicator = false,
        ButcherChainedIndicatorColor = Color3.new(0.541, 0.169, 0.886),
        ButcherChainTargetPriority = "Nearest",
        ButcherChainMaxDistance = nil,
    }
    M.StepInterval = 0.05
    M.ThrowCooldown = 0.75
    M.ScanInterval = 1
    M.AimHold = 0.35
    M.TargetMemory = 0.15
    M.VelocityWindow = 0.25
    M.IconImage = "rbxassetid://97544096941083"

    function M.new(D)
        local F = {}
        local enabled, autoChain, snapline = false, false, false

        function F.setEnabled(v) enabled = v; D.library:Notify("chain silent aim: "..(v and "on" or "off"), 2) end
        function F.setAutoChain(v) autoChain = v; D.library:Notify("auto chain: "..(v and "on" or "off"), 2) end
        function F.setSnapline(v) snapline = v end
        function F.setFOV(v) end
        function F.setDrawFOV(v) end
        function F.setPriority(v) end
        function F.setDistance(v) end
        function F.setIndicator(v) end
        function F.setIndicatorColor(c) end
        function F.setLineColor(c) end
        function F.setFillColor(c) end
        function F.setOutlineColor(c) end
        function F.unload() end

        return F
    end
    return M
end

-- ============================================================
-- SHARED STATE
-- ============================================================
local sharedState = {
    clientGodModeConn2 = nil,
}

-- ============================================================
-- BUILD UI
-- ============================================================
local win = Instance.new("Frame")
win.AnchorPoint = Vector2.new(0.5, 0.5)
win.Position = UDim2.fromScale(0.5, 0.5)
win.Size = UDim2.fromOffset(470, 300)
win.BackgroundColor3 = pal.backdrop
win.BorderSizePixel = 0
win.ClipsDescendants = true
win.Parent = sg
round(win, 10); stroke(win, pal.outerBorder, 1.6)

local function updateAdaptiveWinSize()
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(844, 390)
    local w = math.clamp(math.floor(vp.X * 0.68), 340, 560)
    local h = math.clamp(math.floor(vp.Y * 0.80), 260, 380)
    if vp.X < 480 then w = math.max(310, math.floor(vp.X * 0.94)) end
    win.Size = UDim2.fromOffset(w, h)
end
updateAdaptiveWinSize()
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateAdaptiveWinSize)
end

local bgOverlay = Instance.new("Frame")
bgOverlay.Size = UDim2.fromScale(1, 1)
bgOverlay.BackgroundColor3 = Color3.fromRGB(4, 4, 6)
bgOverlay.BackgroundTransparency = 0.42
bgOverlay.BorderSizePixel = 0
bgOverlay.ZIndex = 2
bgOverlay.Parent = win
round(bgOverlay, 10)

-- HEADER
local header = Instance.new("Frame")
header.Position = UDim2.fromOffset(10, 6)
header.Size = UDim2.new(1, -18, 0, 34)
header.BackgroundTransparency = 1
header.ZIndex = 7
header.Parent = win
dragify(win, header)

local hLogo = makeVMark(header, 26, 0, 4, 8, true)
round(hLogo, 6); hLogo.ClipsDescendants = true

local titleLbl = Instance.new("TextLabel")
titleLbl.Position = UDim2.fromOffset(30, 1)
titleLbl.Size = UDim2.new(1, -150, 0, 17)
titleLbl.BackgroundTransparency = 1
titleLbl.Text = "Veron Hub • SixSense"
titleLbl.Font = Enum.Font.GothamBold
titleLbl.TextSize = 12.5
titleLbl.TextColor3 = pal.text
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.ZIndex = 8
titleLbl.Parent = header

local subLbl = Instance.new("TextLabel")
subLbl.Position = UDim2.fromOffset(30, 18)
subLbl.Size = UDim2.new(1, -150, 0, 14)
subLbl.BackgroundTransparency = 1
subLbl.Text = "Violence District"
subLbl.Font = Enum.Font.GothamMedium
subLbl.TextSize = 9.5
subLbl.TextColor3 = pal.muted
subLbl.TextXAlignment = Enum.TextXAlignment.Left
subLbl.ZIndex = 8
subLbl.Parent = header

local minBtn = Instance.new("TextButton")
minBtn.AnchorPoint = Vector2.new(1, 0.5)
minBtn.Position = UDim2.new(1, -28, 0.5, 0)
minBtn.Size = UDim2.fromOffset(24, 24)
minBtn.BackgroundColor3 = pal.row
minBtn.BorderSizePixel = 0
minBtn.Text = "-"
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 14
minBtn.TextColor3 = pal.muted
minBtn.ZIndex = 9
minBtn.Parent = header
round(minBtn, 6); stroke(minBtn, pal.border, 1)

local closeBtn = Instance.new("TextButton")
closeBtn.AnchorPoint = Vector2.new(1, 0.5)
closeBtn.Position = UDim2.new(1, 0, 0.5, 0)
closeBtn.Size = UDim2.fromOffset(24, 24)
closeBtn.BackgroundColor3 = pal.row
closeBtn.BorderSizePixel = 0
closeBtn.Text = "×"
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 13
closeBtn.TextColor3 = pal.muted
closeBtn.ZIndex = 9
closeBtn.Parent = header
round(closeBtn, 6); stroke(closeBtn, pal.border, 1)

-- Mini button
local miniBtn = Instance.new("TextButton")
miniBtn.Size = UDim2.fromOffset(46, 46)
miniBtn.Position = UDim2.new(0, 16, 0.5, -23)
miniBtn.BackgroundColor3 = pal.backdrop
miniBtn.BorderSizePixel = 0
miniBtn.Text = ""
miniBtn.Visible = false
miniBtn.ClipsDescendants = true
miniBtn.ZIndex = 20
miniBtn.Parent = sg
round(miniBtn, 10); stroke(miniBtn, pal.outerBorder, 1.6)
local mLogo = makeVMark(miniBtn, 46, 0, 0, 21, true)
round(mLogo, 10); mLogo.ClipsDescendants = true
dragify(miniBtn, miniBtn)

minBtn.MouseButton1Click:Connect(function() win.Visible = false; miniBtn.Visible = true end)
miniBtn.MouseButton1Click:Connect(function() miniBtn.Visible = false; win.Visible = true end)

-- ============================================================
-- GLOBAL TOGGLE UNTUK KEY SYSTEM ANDA
-- ============================================================
_G.VeronHubToggle = function()
    if win.Visible then
        win.Visible = false
        miniBtn.Visible = true
    else
        win.Visible = true
        miniBtn.Visible = false
    end
end

_G.VeronHubShow = function()
    win.Visible = true
    miniBtn.Visible = false
end

_G.VeronHubHide = function()
    win.Visible = false
    miniBtn.Visible = false
end

_G.VeronHubDestroy = function()
    pcall(libraryUnload)
    pcall(function() sg:Destroy() end)
    _G.VeronHubToggle = nil
    _G.VeronHubShow = nil
    _G.VeronHubHide = nil
    _G.VeronHubDestroy = nil
end

-- BODY
local body = Instance.new("Frame")
body.Position = UDim2.fromOffset(10, 44)
body.Size = UDim2.new(1, -20, 1, -72)
body.BackgroundTransparency = 1
body.ZIndex = 6
body.Parent = win

local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 96, 1, 0)
sidebar.BackgroundColor3 = pal.panel
sidebar.BackgroundTransparency = 0.28
sidebar.BorderSizePixel = 0
sidebar.ZIndex = 7
sidebar.Parent = body
round(sidebar, 8); stroke(sidebar, pal.border, 1)

local sideLay = Instance.new("UIListLayout")
sideLay.Padding = UDim.new(0, 5)
sideLay.Parent = sidebar
local sidePad = Instance.new("UIPadding")
sidePad.PaddingTop = UDim.new(0, 6)
sidePad.PaddingLeft = UDim.new(0, 6)
sidePad.PaddingRight = UDim.new(0, 6)
sidePad.Parent = sidebar

local contentPanel = Instance.new("Frame")
contentPanel.Position = UDim2.fromOffset(102, 0)
contentPanel.Size = UDim2.new(1, -102, 1, 0)
contentPanel.BackgroundColor3 = pal.panel
contentPanel.BackgroundTransparency = 0.28
contentPanel.BorderSizePixel = 0
contentPanel.ZIndex = 7
contentPanel.Parent = body
round(contentPanel, 8); stroke(contentPanel, pal.border, 1)

-- STATUS BAR
local statusBar = Instance.new("Frame")
statusBar.Position = UDim2.new(0, 10, 1, -24)
statusBar.Size = UDim2.new(1, -20, 0, 18)
statusBar.BackgroundTransparency = 1
statusBar.ZIndex = 7
statusBar.Parent = win

local statusLbl = Instance.new("TextLabel")
statusLbl.Size = UDim2.fromScale(1, 1)
statusLbl.BackgroundTransparency = 1
statusLbl.Text = "Ready"
statusLbl.Font = Enum.Font.GothamMedium
statusLbl.TextSize = 10
statusLbl.TextColor3 = pal.muted
statusLbl.TextXAlignment = Enum.TextXAlignment.Left
statusLbl.ZIndex = 8
statusLbl.Parent = statusBar

-- PAGES
local pages, navItems = {}, {}

local function makeCategory(label, idx, useScroll)
    local navBtn = Instance.new("TextButton")
    navBtn.Size = UDim2.new(1, 0, 0, 30)
    navBtn.BackgroundColor3 = pal.row
    navBtn.BorderSizePixel = 0
    navBtn.Text = ""
    navBtn.ZIndex = 8
    navBtn.Parent = sidebar
    round(navBtn, 7)
    local st = stroke(navBtn, pal.border, 1)

    local activeBar = Instance.new("Frame")
    activeBar.Position = UDim2.fromOffset(4, 5)
    activeBar.Size = UDim2.fromOffset(3, 20)
    activeBar.BackgroundColor3 = pal.accentBright
    activeBar.BorderSizePixel = 0
    activeBar.Visible = false
    activeBar.ZIndex = 9
    activeBar.Parent = navBtn
    round(activeBar, 2)

    local txt = Instance.new("TextLabel")
    txt.Position = UDim2.fromOffset(11, 0)
    txt.Size = UDim2.new(1, -14, 1, 0)
    txt.BackgroundTransparency = 1
    txt.Text = label
    txt.Font = Enum.Font.GothamBold
    txt.TextSize = 10.5
    txt.TextColor3 = pal.muted
    txt.TextXAlignment = Enum.TextXAlignment.Left
    txt.ZIndex = 9
    txt.Parent = navBtn

    local page
    if useScroll then
        page = Instance.new("ScrollingFrame")
        page.ScrollBarThickness = 3
        page.ScrollBarImageColor3 = pal.accent
        page.CanvasSize = UDim2.fromOffset(0, 0)
        local lay = Instance.new("UIListLayout")
        lay.Padding = UDim.new(0, 5)
        lay.Parent = page
        lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            page.CanvasSize = UDim2.fromOffset(0, lay.AbsoluteContentSize.Y + 8)
        end)
    else
        page = Instance.new("Frame")
    end
    page.Name = "Page_" .. idx
    page.Position = UDim2.fromOffset(6, 6)
    page.Size = UDim2.new(1, -12, 1, -12)
    page.BackgroundTransparency = 1
    page.Visible = false
    page.ZIndex = 7
    page.Parent = contentPanel

    pages[idx] = page
    navItems[idx] = { btn = navBtn, stroke = st, bar = activeBar, txt = txt, label = label }
    return page
end

local survivorPage = makeCategory("Survivor", 1, true)
local killerPage   = makeCategory("Killer",   2, true)
local hiddenPage   = makeCategory("Hidden",   3, true)
local butcherPage  = makeCategory("Butcher",  4, true)
local infoPage     = makeCategory("Info",     5, false)

local function selectCategory(idx)
    for i, p in ipairs(pages) do
        p.Visible = (i == idx)
        local item = navItems[i]
        local active = (i == idx)
        item.bar.Visible = active
        item.btn.BackgroundColor3 = active and pal.rowHover or pal.row
        item.stroke.Color = active and pal.accent or pal.border
        item.txt.TextColor3 = active and pal.text or pal.muted
    end
    statusLbl.Text = navItems[idx].label .. " Features"
end

for i, item in ipairs(navItems) do
    item.btn.MouseButton1Click:Connect(function() selectCategory(i) end)
end

local function buildToggleCard(page, labelText, toggle)
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 34)
    card.BackgroundColor3 = pal.row
    card.BorderSizePixel = 0
    card.ZIndex = 8
    card.Parent = page
    round(card, 7)
    local cStroke = stroke(card, pal.border, 1)

    local lbl = Instance.new("TextLabel")
    lbl.Position = UDim2.fromOffset(10, 0)
    lbl.Size = UDim2.new(1, -86, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 11
    lbl.TextColor3 = pal.text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 9
    lbl.Parent = card

    local sw = Instance.new("TextButton")
    sw.AnchorPoint = Vector2.new(1, 0.5)
    sw.Position = UDim2.new(1, -6, 0.5, 0)
    sw.Size = UDim2.fromOffset(48, 20)
    sw.BackgroundColor3 = pal.offSw
    sw.BorderSizePixel = 0
    sw.Text = ""
    sw.ZIndex = 9
    sw.Parent = card
    round(sw, 99)
    local swStroke = stroke(sw, pal.border, 1)

    local knob = Instance.new("Frame")
    knob.AnchorPoint = Vector2.new(0, 0.5)
    knob.Position = UDim2.fromOffset(3, 10)
    knob.Size = UDim2.fromOffset(14, 14)
    knob.BackgroundColor3 = pal.muted
    knob.BorderSizePixel = 0
    knob.ZIndex = 10
    knob.Parent = sw
    round(knob, 99)

    local tag = Instance.new("TextLabel")
    tag.Position = UDim2.fromOffset(19, 0)
    tag.Size = UDim2.new(1, -21, 1, 0)
    tag.BackgroundTransparency = 1
    tag.Text = "OFF"
    tag.Font = Enum.Font.GothamBold
    tag.TextSize = 9
    tag.TextColor3 = pal.muted
    tag.ZIndex = 10
    tag.Parent = sw

    local function apply(on)
        if on then
            sw.BackgroundColor3 = pal.accent
            swStroke.Color = pal.accentBright
            cStroke.Color = pal.accent
            knob.Position = UDim2.new(1, -17, 0.5, 0)
            knob.BackgroundColor3 = Color3.new(1, 1, 1)
            tag.Position = UDim2.fromOffset(4, 0)
            tag.Text = "ON"
            tag.TextColor3 = Color3.new(1, 1, 1)
        else
            sw.BackgroundColor3 = pal.offSw
            swStroke.Color = pal.border
            cStroke.Color = pal.border
            knob.Position = UDim2.fromOffset(3, 10)
            knob.BackgroundColor3 = pal.muted
            tag.Position = UDim2.fromOffset(19, 0)
            tag.Text = "OFF"
            tag.TextColor3 = pal.muted
        end
    end

    sw.MouseButton1Click:Connect(function()
        toggle:SetValue(not toggle.Value)
    end)

    apply(toggle.Value)
    toggle._visual = apply

    return card
end

local function buildFeature(page, labelText, toggleName, default, callback)
    local t = makeToggle(toggleName, default, callback)
    buildToggleCard(page, labelText, t)
    return t
end

-- INFO page
local infoLabel = Instance.new("TextLabel")
infoLabel.Size = UDim2.new(1, 0, 1, 0)
infoLabel.BackgroundTransparency = 1
infoLabel.Text = "SixSense x Veron Hub UI  ·  v1\n\nAll features start OFF.\nPlace gate: Violence District only.\n\nSurvivor tab: god mode, no slowdown, no pallet stun, anti blind, anti chase, fake knock, anti slow vault, auto run, auto vault, perfect vault\n\nKiller tab: no slowdown, infinite lunge, attack aim\n\nHidden tab: mark silent aim, auto skill, snapline\n\nButcher tab: chain silent aim, auto chain, snapline\n\nUI toggle via key system:\n_G.VeronHubToggle()\n_G.VeronHubShow()\n_G.VeronHubHide()\n_G.VeronHubDestroy()\n\nNote: ChainAim module source terpotong; toggle sudah siap,\nsetter bisa disambung kalau Anda punya source lengkap."
infoLabel.Font = Enum.Font.GothamMedium
infoLabel.TextSize = 11
infoLabel.TextColor3 = pal.muted
infoLabel.TextXAlignment = Enum.TextXAlignment.Left
infoLabel.TextYAlignment = Enum.TextYAlignment.Top
infoLabel.TextWrapped = true
infoLabel.ZIndex = 8
infoLabel.Parent = infoPage

-- ============================================================
-- TOGGLE CARDS
-- ============================================================

-- SURVIVOR
buildFeature(survivorPage, "Anti-Knockeddown (God Mode)", "SurvivorGodMode", false)
buildFeature(survivorPage, "No Slowdown (Survivor)",      "SurvivorNoSlowdown", false)
buildFeature(survivorPage, "No Pallet Stun",              "NoPalletStun", false)
buildFeature(survivorPage, "Anti Blind",                  "AntiBlind", false)
buildFeature(survivorPage, "Anti Chase (Mute Music)",     "AntiChase", false)
buildFeature(survivorPage, "Fake Knock",                  "FakeKnock", false)
buildFeature(survivorPage, "Anti Slow Vault",             "AntiSlowVault", false)
buildFeature(survivorPage, "Auto Run (PC)",               "AutoRun", false)
buildFeature(survivorPage, "Auto Vault (PC)",             "AutoVaultGUI", false)
buildFeature(survivorPage, "Perfect Vault",               "PerfectVault", false)

-- KILLER
buildFeature(killerPage, "No Slowdown (Killer)",  "KillerNoSlowdown", false)
buildFeature(killerPage, "Infinite Lunge (Veil)", "InfiniteLunge",   false)
buildFeature(killerPage, "Attack Aim (Camera Assist)", "KillerAttackAim", false)

-- HIDDEN
buildFeature(hiddenPage, "Mark Silent Aim", "HiddenMarkSilentAim", false)
buildFeature(hiddenPage, "Auto Skill",      "HiddenMarkAutoSkill", false)
buildFeature(hiddenPage, "Snapline",        "HiddenMarkSnapline",  true)

-- BUTCHER
buildFeature(butcherPage, "Chain Silent Aim", "ButcherChainSilentAim", false)
buildFeature(butcherPage, "Auto Chain",       "ButcherAutoChain",      false)
buildFeature(butcherPage, "Snapline",         "ButcherChainSnapline",  false)

-- ============================================================
-- LAZY INIT & WIRE
-- ============================================================
local instances = {}

if not _G.InputHelper then
    _G.InputHelper = {
        HoldKey = function(key) pcall(function()
            local vim = game:GetService("VirtualInputManager")
            vim:SendKeyEvent(true, key, false, game)
        end) end,
        ReleaseKey = function(key) pcall(function()
            local vim = game:GetService("VirtualInputManager")
            vim:SendKeyEvent(false, key, false, game)
        end) end,
        PressKey = function(key, dur)
            _G.InputHelper.HoldKey(key)
            task.wait(dur or 0.1)
            _G.InputHelper.ReleaseKey(key)
        end,
    }
end

local survivorController
do
    local ok, res = pcall(function()
        local modules = ReplicatedStorage:FindFirstChild("Modules")
        local survivors = modules and modules:FindFirstChild("Survivors")
        local ctrl = survivors and survivors:FindFirstChild("SurvivorAnimationsController")
        if ctrl then return require(ctrl) end
    end)
    if ok then survivorController = res end
end

local function initModule(name, moduleFn, D, onFail)
    if instances[name] then return instances[name] end
    local ok, result = pcall(moduleFn)
    if not ok then
        warn("[SixSense] module " .. name .. " load failed: " .. tostring(result))
        if onFail then onFail() end
        return nil
    end
    local mod = result
    local ok2, inst = pcall(mod.new, D)
    if not ok2 then
        warn("[SixSense] module " .. name .. " init failed: " .. tostring(inst))
        if onFail then onFail() end
        return nil
    end
    instances[name] = inst
    return inst
end

local function wire(toggleName, moduleName, moduleFn, D, setter, onFailToggle)
    local toggle = toggles[toggleName]
    if not toggle then
        warn("[SixSense] toggle missing: " .. toggleName)
        return
    end
    local original = toggle._onChanged
    toggle._onChanged = function(value)
        if value and not instances[moduleName] then
            initModule(moduleName, moduleFn, D, function()
                toggle:SetValue(false)
                if onFailToggle then pcall(onFailToggle) end
            end)
        end
        local inst = instances[moduleName]
        if inst then
            if type(inst[setter]) == "function" then
                pcall(inst[setter], inst, value)
            elseif type(inst.setEnabled) == "function" then
                pcall(inst.setEnabled, inst, value)
            end
        end
        if original then pcall(original, value) end
    end
end

-- SURVIVOR
wire("SurvivorGodMode", "AntiKnockeddown", Modules.AntiKnockeddown, {
    LocalPlayer = LocalPlayer, RunService = RunService,
    ReplicatedStorage = ReplicatedStorage, library = library,
    state = sharedState, guard = guard,
}, "setEnabled")

wire("SurvivorNoSlowdown", "NoSlowdown", Modules.NoSlowdown, {
    LocalPlayer = LocalPlayer, library = library,
    toggles = toggles, hub = hub,
}, "setSurvivorEnabled")

wire("NoPalletStun", "NoPalletStun", Modules.NoPalletStun, {
    LocalPlayer = LocalPlayer, library = library, hub = hub,
}, "setEnabled")

wire("AntiBlind", "AntiBlind", Modules.AntiBlind, {
    LocalPlayer = LocalPlayer, library = library, hub = hub,
}, "setEnabled")

wire("AntiChase", "AntiChase", Modules.AntiChase, {
    LocalPlayer = LocalPlayer, library = library,
    workspace = workspace, SoundService = SoundService, defer = task.defer,
    settings = settings,
}, "setEnabled")

wire("FakeKnock", "FakeKnock", Modules.FakeKnock, {
    LocalPlayer = LocalPlayer, library = library,
    toggles = toggles, hub = hub, getRole = getRole,
    ReplicatedStorage = ReplicatedStorage, RunService = RunService,
    guard = guard,
}, "setEnabled")

wire("AntiSlowVault", "AntiSlowVault", Modules.AntiSlowVault, {
    LocalPlayer = LocalPlayer, library = library,
    getRole = getRole, workspace = workspace,
    RunService = RunService, guard = guard,
}, "setEnabled")

wire("AutoRun", "AutoRun", Modules.AutoRun, {
    LocalPlayer = LocalPlayer, library = library,
    toggles = toggles, UserInputService = UserInputService,
    RunService = RunService, getRole = getRole, guard = guard,
    deviceFlag = false,
}, "setEnabled")

wire("AutoVaultGUI", "AutoVault", Modules.AutoVault, {
    LocalPlayer = LocalPlayer, library = library,
    toggles = toggles, UserInputService = UserInputService,
    ReplicatedStorage = ReplicatedStorage, deviceFlag = false,
    state = VDSurvivorState,
}, "setEnabled")

wire("PerfectVault", "PerfectVault", Modules.PerfectVault, {
    LocalPlayer = LocalPlayer, library = library,
    getRole = getRole, controller = survivorController, guard = guard,
}, "setEnabled")

-- KILLER
wire("KillerNoSlowdown", "NoSlowdown", Modules.NoSlowdown, {
    LocalPlayer = LocalPlayer, library = library,
    toggles = toggles, hub = hub,
}, "setKillerEnabled")

wire("InfiniteLunge", "InfiniteLunge", Modules.InfiniteLunge, {
    LocalPlayer = LocalPlayer, RunService = RunService,
    library = library, getRole = getRole,
    options = options, wrap = wrap,
}, "setEnabled")

wire("KillerAttackAim", "AttackAim", Modules.AttackAim, {
    LocalPlayer = LocalPlayer, Players = Players,
    ReplicatedStorage = ReplicatedStorage, RunService = RunService,
    UserInputService = UserInputService, library = library,
    getRole = getRole, host = hub, isExcluded = function() return false end,
    hasDrawing = Drawing ~= nil, settings = settings,
    keybinds = nil,
}, "setEnabled")

-- HIDDEN
wire("HiddenMarkSilentAim", "MarkAim", Modules.MarkAim, {
    LocalPlayer = LocalPlayer, Players = Players,
    ReplicatedStorage = ReplicatedStorage, RunService = RunService,
    UserInputService = UserInputService, library = library,
    options = options, getRole = getRole, host = hub,
    wrap = wrap, settings = settings,
}, "setEnabled")

wire("HiddenMarkAutoSkill", "MarkAim", Modules.MarkAim, {
    LocalPlayer = LocalPlayer, Players = Players,
    ReplicatedStorage = ReplicatedStorage, RunService = RunService,
    UserInputService = UserInputService, library = library,
    options = options, getRole = getRole, host = hub,
    wrap = wrap, settings = settings,
}, "setAutoSkill")

wire("HiddenMarkSnapline", "MarkAim", Modules.MarkAim, {
    LocalPlayer = LocalPlayer, Players = Players,
    ReplicatedStorage = ReplicatedStorage, RunService = RunService,
    UserInputService = UserInputService, library = library,
    options = options, getRole = getRole, host = hub,
    wrap = wrap, settings = settings,
}, "setSnapline")

-- BUTCHER
wire("ButcherChainSilentAim", "ChainAim", Modules.ChainAim, {
    LocalPlayer = LocalPlayer, Players = Players,
    ReplicatedStorage = ReplicatedStorage, RunService = RunService,
    UserInputService = UserInputService, library = library,
    toggles = toggles, controls = controls, getRole = getRole,
    getScreenBox = getScreenBox, wrap = wrap, settings = settings,
}, "setEnabled")

wire("ButcherAutoChain", "ChainAim", Modules.ChainAim, {
    LocalPlayer = LocalPlayer, Players = Players,
    ReplicatedStorage = ReplicatedStorage, RunService = RunService,
    UserInputService = UserInputService, library = library,
    toggles = toggles, controls = controls, getRole = getRole,
    getScreenBox = getScreenBox, wrap = wrap, settings = settings,
}, "setAutoChain")

wire("ButcherChainSnapline", "ChainAim", Modules.ChainAim, {
    LocalPlayer = LocalPlayer, Players = Players,
    ReplicatedStorage = ReplicatedStorage, RunService = RunService,
    UserInputService = UserInputService, library = library,
    toggles = toggles, controls = controls, getRole = getRole,
    getScreenBox = getScreenBox, wrap = wrap, settings = settings,
}, "setSnapline")

-- ============================================================
-- INIT
-- ============================================================
selectCategory(1)

print("[VeronHub SixSense] loaded · place " .. tostring(game.PlaceId))
print("[VeronHub SixSense] UI toggle via key system: _G.VeronHubToggle() / _G.VeronHubShow() / _G.VeronHubHide()")