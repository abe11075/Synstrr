
-- run as auto-execute right after a server hop, the game may not be loaded yet: wait for it, the local player and
-- the game's remotes first (LocalPlayer was still nil here: "attempt to index nil with 'CharacterAdded'")
if not game:IsLoaded() then game.Loaded:Wait() end
local ReplicatedStorage, RunService, Players =
    game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("Players")
while not Players.LocalPlayer do task.wait(0.1) end
local LocalPlayer = Players.LocalPlayer
do
    local t0 = os.clock()
    while os.clock() - t0 < 30 do
        local ok, net = pcall(function() return ReplicatedStorage.Packages._Index["sleitnick_net@0.2.0"].net end)
        if ok and net and #net:GetChildren() > 0 then break end
        task.wait(0.25)
    end
end
local UIS = game:GetService("UserInputService")
_G._treasureHuntBusy = false
local _moduleCache = {}
local function cachedRequire(moduleInstance)
    if not moduleInstance then return nil end
    if _moduleCache[moduleInstance] then return _moduleCache[moduleInstance] end
    local ok, result = pcall(function() return require(moduleInstance) end)
    if ok and result then _moduleCache[moduleInstance] = result end
    return ok and result or nil
end
local _cachedReplionData = nil
local function getCachedReplionData()
    if _cachedReplionData then return _cachedReplionData end
    local ok, data = pcall(function()
        local rep = cachedRequire(ReplicatedStorage:FindFirstChild("Packages")
            and ReplicatedStorage.Packages:FindFirstChild("Replion"))
        if rep then return rep.Client:GetReplion("Data") end
    end)
    if ok and data then _cachedReplionData = data end
    return _cachedReplionData
end
local _cachedReplionModule = nil
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/habibrodriguez7-art/MainLib/refs/heads/main/rewrite.lua"))()
_G.EventResolver = (function()
    local self = {
        _isInitialized = false,
        _remoteEvents   = {},
        _remoteFunctions = {},
        _netFolder      = nil,
    }
    local function isHashString(name)
        return #name >= 32 and name:match("^[0-9a-f]+$") ~= nil
    end
    local function stripPrefix(name)
        return name:match("^[A-Z]+/(.+)$") or name
    end
    local function findNetFolder()
        if self._netFolder and self._netFolder.Parent then
            return self._netFolder
        end
        local success, netFolder = pcall(function()
            return ReplicatedStorage.Packages._Index["sleitnick_net@0.2.0"].net
        end)
        if success and netFolder then
            self._netFolder = netFolder
            return netFolder
        end
        return nil
    end
    local function scanNetFolder(netFolder)
        local children = netFolder:GetChildren()
        local index = 1
        while index <= #children do
            local current = children[index]
            local next    = children[index + 1]
            local currentName = stripPrefix(current.Name)
            if next then
                local nextName = stripPrefix(next.Name)
                if current.ClassName == next.ClassName
                    and not isHashString(currentName)
                    and isHashString(nextName)
                then
                    if current:IsA("RemoteFunction") then
                        self._remoteFunctions[currentName] = next
                    elseif current:IsA("RemoteEvent") or current:IsA("UnreliableRemoteEvent") then
                        self._remoteEvents[currentName] = next
                    end
                    index += 2
                    continue
                end
            end
            if not isHashString(currentName) then
                if current:IsA("RemoteFunction") and not self._remoteFunctions[currentName] then
                    self._remoteFunctions[currentName] = current
                elseif (current:IsA("RemoteEvent") or current:IsA("UnreliableRemoteEvent"))
                    and not self._remoteEvents[currentName]
                then
                    self._remoteEvents[currentName] = current
                end
            end
            index += 1
        end
    end
    function self:Init()
        if self._isInitialized then return true end
        local netFolder = findNetFolder()
        if not netFolder then
            warn("[EventResolver] Folder Net tidak ditemukan!")
            return false
        end
        self._remoteEvents    = {}
        self._remoteFunctions = {}
        scanNetFolder(netFolder)
        self._isInitialized = true
        _G.ResolvedNetEvents = {
            RemoteEvents    = self._remoteEvents,
            RemoteFunctions = self._remoteFunctions,
        }
        return true
    end
    function self:GetRemoteFunction(name)
        if not self._isInitialized then self:Init() end
        if not self._remoteFunctions[name] then
            local netFolder = findNetFolder()
            if netFolder then scanNetFolder(netFolder) end
        end
        return self._remoteFunctions[name]
    end
    function self:GetRemoteEvent(name)
        if not self._isInitialized then self:Init() end
        if not self._remoteEvents[name] then
            local netFolder = findNetFolder()
            if netFolder then scanNetFolder(netFolder) end
        end
        return self._remoteEvents[name]
    end
    function self:Reset()
        self._isInitialized  = false
        self._netFolder       = nil
        self._remoteEvents    = {}
        self._remoteFunctions = {}
    end
    function self:IsReady()     return self._isInitialized end
    function self:GetNetFolder() return findNetFolder() end
    self:Init()
    return self
end)()
LocalPlayer.CharacterAdded:Connect(function()
    task.wait(3)
    _cachedReplionData = nil
    _cachedReplionModule = nil
    _G.EventResolver:Reset()
    task.spawn(function()
        _G.EventResolver:Init()
    end)
end)
local NetEvents = setmetatable({}, {
    __index = function(_, key)
        local map = {
            RF_EquipOxygenTank               = function() return _G.EventResolver:GetRemoteFunction("EquipOxygenTank") end,
            RF_UnequipOxygenTank             = function() return _G.EventResolver:GetRemoteFunction("UnequipOxygenTank") end,
            RE_TreasureChestClaimed          = function() return _G.EventResolver:GetRemoteEvent("TreasureChestClaimed") end,
            RE_ChangeSetting                 = function() return _G.EventResolver:GetRemoteEvent("ChangeSetting") end,
            RE_ServerHop                     = function() return _G.EventResolver:GetRemoteEvent("ServerHop") end,
            RE_TextNotification              = function() return _G.EventResolver:GetRemoteEvent("TextNotification") end,
            RF_PurchaseBlackMarketItem       = function() return _G.EventResolver:GetRemoteFunction("PurchaseBlackMarketItem") end,
            RF_CancelFishingInputs           = function() return _G.EventResolver:GetRemoteFunction("CancelFishingInputs") end,
        }
        local resolver = map[key]
        return resolver and resolver() or nil
    end,
    __newindex = function(t, k, v)
        rawset(t, k, v)
    end,
})
local SCRIPT_URL = "https://raw.githubusercontent.com/abe11075/testing/refs/heads/main/join.lua"
local _queueExecuted = false
local function getQueueFn()
    return (typeof(queue_on_teleport) == "function" and queue_on_teleport)
        or (syn and typeof(syn.queue_on_teleport) == "function" and syn.queue_on_teleport)
        or (fluxus and typeof(fluxus.queue_on_teleport) == "function" and fluxus.queue_on_teleport)
        or (solara and typeof(solara.queue_on_teleport) == "function" and solara.queue_on_teleport)
        or (Delta and typeof(Delta.queue_on_teleport) == "function" and Delta.queue_on_teleport)
        or (getgenv and typeof(getgenv().queue_on_teleport) == "function" and getgenv().queue_on_teleport)
end
local function clearAllQueue()
    local queueFn = getQueueFn()
    if type(queueFn) ~= "function" then return end
    for i = 1, 5 do
        pcall(function() queueFn("return") end)
    end
    task.wait(0.05)
end
local function sharedQueueAutoExecute(enableTreasureJoin)
    if _queueExecuted then return end
    _queueExecuted = true
    local queueFn = getQueueFn()
    if type(queueFn) ~= "function" then
        _queueExecuted = false
        return
    end
    clearAllQueue()
    task.wait(0.2)
    local flagLine = enableTreasureJoin
        and "getgenv().__autoTreasureJoin = true\n"
        or ""
    local bustUrl = SCRIPT_URL .. "?nocache=" .. tostring(os.time()) .. "&r=" .. tostring(math.random(1, 9999999))
    local success = pcall(function()
        local payload = string.format([[
        if not game:IsLoaded() then game.Loaded:Wait() end
        local ok, err = pcall(function()
            local Players = game:GetService("Players")
            local LocalPlayer = Players.LocalPlayer
            if not LocalPlayer.Character then
                LocalPlayer.CharacterAdded:Wait()
            end
            local char = LocalPlayer.Character
            char:WaitForChild("HumanoidRootPart", 10)
            local hum = char:WaitForChild("Humanoid", 10)
            if hum then
                repeat task.wait(0.5) until hum.Health > 0
            end
            task.wait(1.5)
            %s
            local src = game:HttpGet("%s", true)
            if src and #src > 10 then
                loadstring(src)()
            end
        end)
        if not ok then warn("[AutoExec] Error:", err) end
        ]], flagLine, bustUrl)
        queueFn(payload)
    end)
    if not success then
        _queueExecuted = false
    end
end
game:GetService("Players").LocalPlayer.CharacterAdded:Connect(function()
    _queueExecuted = false
    clearAllQueue()
end)
getgenv().sharedQueueAutoExecute = sharedQueueAutoExecute
local http = (rawget(_G, "http") or nil)
local MainWindow = Library:Window({
    Title         = "Lynx",
    Footer        = "Fish It - Black Market",
})
local MainTab = MainWindow:AddTab({ Name = "Main", Icon = "home" })
do
    do
        local _sup = {
            MonitorState = nil,
            DivingEnabled = false, DivingConn = nil, DivingThread = nil,
        }
        local SupportSection = MainTab:AddSection("Support Features")
        SupportSection:AddToggle({
            Title    = "Show Real Ping Panel",
            Default  = false,
            Callback = function(on)
                local _monitor = _sup.MonitorState
                if not _monitor then
                    _monitor = { enabled = false, conn = nil, inputConn = nil, charConn = nil, gui = nil }
                    _sup.MonitorState = _monitor
                end
                _monitor.enabled = on
                if _monitor.conn      then _monitor.conn:Disconnect();      _monitor.conn      = nil end
                if _monitor.inputConn then _monitor.inputConn:Disconnect(); _monitor.inputConn = nil end
                if _monitor.charConn  then _monitor.charConn:Disconnect();  _monitor.charConn  = nil end
                if _monitor.gui       then _monitor.gui:Destroy();          _monitor.gui       = nil end
                if not on then return end
                local _TweenService = game:GetService("TweenService")
                local Stats        = game:GetService("Stats")
                local PlayerGui    = LocalPlayer:WaitForChild("PlayerGui")
                local oldGui       = PlayerGui:FindFirstChild("LynxPanelMonitor")
                if oldGui then oldGui:Destroy() end
                local _theme = {
                    Good = Color3.fromRGB(80,  255, 140),
                    Warn = Color3.fromRGB(255, 220, 90),
                    Bad  = Color3.fromRGB(255, 90,  90),
                }
                local screenGui = Instance.new("ScreenGui")
                screenGui.Name           = "LynxPanelMonitor"
                screenGui.ResetOnSpawn   = false
                screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
                screenGui.DisplayOrder   = 999999
                screenGui.IgnoreGuiInset = true
                screenGui.Parent         = PlayerGui
                _monitor.gui             = screenGui
                local container = Instance.new("Frame")
                container.Size                   = UDim2.new(0, 0, 0, 30)
                container.Position               = UDim2.new(0.5, 0, 0, 14)
                container.AnchorPoint            = Vector2.new(0.5, 0)
                container.AutomaticSize          = Enum.AutomaticSize.X
                container.BackgroundColor3       = Color3.fromRGB(18, 8, 2)
                container.BackgroundTransparency = 0.45
                container.BorderSizePixel        = 0
                container.Parent                 = screenGui
                Instance.new("UICorner", container).CornerRadius = UDim.new(1, 0)
                local grad = Instance.new("UIGradient")
                grad.Color = ColorSequence.new{
                    ColorSequenceKeypoint.new(0,    Color3.fromRGB(8,  4,  1)),
                    ColorSequenceKeypoint.new(0.25, Color3.fromRGB(30, 12, 2)),
                    ColorSequenceKeypoint.new(0.5,  Color3.fromRGB(70, 28, 4)),
                    ColorSequenceKeypoint.new(0.75, Color3.fromRGB(30, 12, 2)),
                    ColorSequenceKeypoint.new(1,    Color3.fromRGB(8,  4,  1)),
                }
                grad.Rotation = 0
                grad.Parent   = container
                local padding = Instance.new("UIPadding")
                padding.PaddingLeft   = UDim.new(0, 14)
                padding.PaddingRight  = UDim.new(0, 14)
                padding.PaddingTop    = UDim.new(0, 0)
                padding.PaddingBottom = UDim.new(0, 0)
                padding.Parent        = container
                local shine = Instance.new("Frame")
                shine.Size                   = UDim2.new(0.7, 0, 0, 1)
                shine.Position               = UDim2.new(0.15, 0, 0, 1)
                shine.BackgroundColor3       = Color3.fromRGB(255, 160, 60)
                shine.BackgroundTransparency = 0.5
                shine.BorderSizePixel        = 0
                shine.Parent                 = container
                Instance.new("UICorner", shine).CornerRadius = UDim.new(1, 0)
                local shineGrad = Instance.new("UIGradient")
                shineGrad.Transparency = NumberSequence.new{
                    NumberSequenceKeypoint.new(0,   1),
                    NumberSequenceKeypoint.new(0.2, 0.3),
                    NumberSequenceKeypoint.new(0.5, 0.2),
                    NumberSequenceKeypoint.new(0.8, 0.3),
                    NumberSequenceKeypoint.new(1,   1),
                }
                shineGrad.Parent = shine
                local statsLabel = Instance.new("TextLabel")
                statsLabel.Size                   = UDim2.new(0, 0, 1, 0)
                statsLabel.AutomaticSize          = Enum.AutomaticSize.X
                statsLabel.BackgroundTransparency = 1
                statsLabel.Text                   = "-- ms  ·  CPU --  ·  -- fps"
                statsLabel.TextColor3             = Color3.fromRGB(210, 150, 80)
                statsLabel.TextSize               = 11
                statsLabel.Font                   = Enum.Font.GothamBold
                statsLabel.TextXAlignment         = Enum.TextXAlignment.Center
                statsLabel.RichText               = true
                statsLabel.Parent                 = container
                local _drag = { active = false, input = nil, startPos = nil, startCont = nil, changedConn = nil }
                container.InputBegan:Connect(function(input)
                    if input.UserInputType ~= Enum.UserInputType.MouseButton1
                    and input.UserInputType ~= Enum.UserInputType.Touch then return end
                    _drag.active    = true
                    _drag.startPos  = input.Position
                    _drag.startCont = container.Position
                    if _drag.changedConn then _drag.changedConn:Disconnect() end
                    _drag.changedConn = input.Changed:Connect(function()
                        if input.UserInputState == Enum.UserInputState.End then
                            _drag.active = false
                            if _drag.changedConn then _drag.changedConn:Disconnect(); _drag.changedConn = nil end
                        end
                    end)
                end)
                container.InputChanged:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseMovement
                    or input.UserInputType == Enum.UserInputType.Touch then
                        _drag.input = input
                    end
                end)
                _monitor.inputConn = UIS.InputChanged:Connect(function(input)
                    if input == _drag.input and _drag.active then
                        local delta = input.Position - _drag.startPos
                        container.Position = UDim2.new(
                            _drag.startCont.X.Scale, _drag.startCont.X.Offset + delta.X,
                            _drag.startCont.Y.Scale, _drag.startCont.Y.Offset + delta.Y
                        )
                    end
                end)
                local _acc = {
                    currentFPS   = 0,
                    ping         = 0,
                    UI_INTERVAL  = 1,
                    uiAccum      = 0,
                    frames       = 0,
                    fpsAccum     = 0,
                    currentCpuMs = 0,
                }
                local function colorTag(val, good, warn, rev)
                    local c = rev
                        and ((val >= good and _theme.Good) or (val >= warn and _theme.Warn) or _theme.Bad)
                        or  ((val <= good and _theme.Good) or (val <= warn and _theme.Warn) or _theme.Bad)
                    return string.format('<font color="rgb(%d,%d,%d)">', math.floor(c.R*255), math.floor(c.G*255), math.floor(c.B*255))
                end
                _monitor.conn = RunService.Heartbeat:Connect(function(dt)
                    _acc.uiAccum     += dt
                    _acc.frames      += 1
                    _acc.fpsAccum    += dt
                    _acc.currentCpuMs = _acc.currentCpuMs * 0.8 + (dt * 1000) * 0.2
                    if _acc.uiAccum < _acc.UI_INTERVAL then return end
                    _acc.uiAccum = 0
                    _acc.currentFPS = _acc.fpsAccum > 0 and math.floor(_acc.frames / _acc.fpsAccum) or 0
                    _acc.frames   = 0
                    _acc.fpsAccum = 0
                    local p = 0
                    pcall(function()
                        p = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
                    end)
                    if p <= 0 then
                        pcall(function() p = math.floor(LocalPlayer:GetNetworkPing() * 1000) end)
                    end
                    _acc.ping = math.max(p, 0)
                    local cpuDisplay = math.floor(math.clamp(_acc.currentCpuMs, 0, 999))
                    local sep = '<font color="rgb(90,40,10)"> · </font>'
                    statsLabel.Text = string.format(
                        "%s%d ms</font>%sCPU %s%d ms</font>%s%s%d fps</font>",
                        colorTag(_acc.ping, 50, 100, false), _acc.ping, sep,
                        colorTag(cpuDisplay, 33, 50, false), cpuDisplay, sep,
                        colorTag(_acc.currentFPS, 50, 30, true), _acc.currentFPS
                    )
                end)
            end,
        })
        _G._divingGearToggleRef = SupportSection:AddToggle({
            Title    = "Auto Equip Diving Gear",
            Default  = false,
            Callback = function(on)
                _G._divingGearEnabled = on
                _sup.DivingEnabled = on
                if _sup.DivingConn then
                    pcall(function() _sup.DivingConn:Disconnect() end)
                    _sup.DivingConn = nil
                end
                if _sup.DivingThread then
                    pcall(task.cancel, _sup.DivingThread)
                    _sup.DivingThread = nil
                end
                if not on then
                    pcall(function()
                        local Replion = require(game:GetService("ReplicatedStorage").Packages.Replion)
                        local data = Replion.Client:GetReplion("Data")
                        if data and data:Get("EquippedOxygenTankId") == 105 then
                            NetEvents.RF_UnequipOxygenTank:InvokeServer()
                        end
                    end)
                    return
                end
                local ReplicatedStorage = game:GetService("ReplicatedStorage")
                local Replion = require(ReplicatedStorage.Packages.Replion)
                local data = Replion.Client:WaitReplion("Data")
                if not data then return end
                local function tryEquip()
                    pcall(function()
                        if data:Get("EquippedOxygenTankId") ~= 105 then
                            local equipped = NetEvents.RF_EquipOxygenTank:InvokeServer(105)
                            if not equipped then
                                local rfPurchase = _G.EventResolver:GetRemoteFunction("PurchaseGear")
                                if rfPurchase then
                                    local bought = rfPurchase:InvokeServer(105)
                                    if bought then
                                        NetEvents.RF_EquipOxygenTank:InvokeServer(105)
                                    end
                                end
                            end
                        end
                    end)
                end
                tryEquip()
                _sup.DivingConn = data:OnChange("EquippedOxygenTankId", function(newVal)
                    if not _sup.DivingEnabled then return end
                    if newVal == 105 then return end
                    if _sup.DivingThread then
                        pcall(task.cancel, _sup.DivingThread)
                    end
                    _sup.DivingThread = task.spawn(function()
                        task.wait(0.5)
                        if not _sup.DivingEnabled then return end
                        tryEquip()
                    end)
                end)
            end,
        })
    end
end

do
    do
        local ProtectionSection = MainTab:AddSection("Protection")
        local _stayActive       = { enabled = false, conns = {}, task = nil }
        local _antiStaff = { enabled = true, task = nil }
        local GROUP_ID = 35102746
        local STAFF_RANKS = {
            [2]=true,[3]=true,[4]=true,[30]=true,[35]=true,[55]=true,
            [75]=true,[76]=true,[79]=true,[100]=true,[145]=true,
            [250]=true,[252]=true,[254]=true,[255]=true,
        }
        local RANK_NAMES = {
            [2]   = "Trial Moderator",
            [3]   = "Moderator",
            [4]   = "Senior Moderator",
            [30]  = "Trial Administrator",
            [35]  = "Administrator",
            [55]  = "Senior Administrator",
            [75]  = "Trial Manager",
            [76]  = "Manager",
            [79]  = "Senior Manager",
            [100] = "Director",
            [145] = "Trial Developer",
            [250] = "Developer",
            [252] = "Senior Developer",
            [254] = "Co-Owner",
            [255] = "Owner",
        }
        local PRIORITY_NAMES = {
            [2] = "Junior Staff",
            [3] = "Staff",
            [4] = "Senior Staff",
            [5] = "Admin",
        }
        ProtectionSection:AddToggle({
            Title    = "Stay Active (Anti-AFK)",
            Default  = true,
            Callback = function(on)
                if on then
                    if _stayActive.enabled then return end
                    _stayActive.enabled = true
                    if type(getconnections) == "function" then
                        pcall(function()
                            for _, c in ipairs(getconnections(LocalPlayer.Idled)) do
                                if c and c.Disable then
                                    pcall(c.Disable, c)
                                    table.insert(_stayActive.conns, c)
                                end
                            end
                        end)
                    end
                else
                    _stayActive.enabled = false
                    pcall(function()
                        for _, c in ipairs(_stayActive.conns) do
                            if c and c.Enable then pcall(c.Enable, c) end
                        end
                        _stayActive.conns = {}
                    end)
                end
            end,
        }):SetValue(true)
        ProtectionSection:AddToggle({
            Title    = "Anti Staff (Auto Kick)",
            Default  = true,
            NoSave   = true,
            Callback = function(on)
                _antiStaff.enabled = on
                if on then
                    if _antiStaff.task then return end
                    _antiStaff.task = task.spawn(function()
                        local UserPriority = nil
                        pcall(function()
                            UserPriority = require(game:GetService("ReplicatedStorage").Shared.UserPriority)
                        end)
                        while _antiStaff.enabled do
                            for _, player in ipairs(Players:GetPlayers()) do
                                if player ~= LocalPlayer then
                                    local detected   = false
                                    local detectedBy = ""
                                    local roleName   = ""
                                    local rank = 0
                                    pcall(function() rank = player:GetRankInGroup(GROUP_ID) end)
                                    if STAFF_RANKS[rank] then
                                        detected   = true
                                        detectedBy = "Group Rank"
                                        roleName   = RANK_NAMES[rank] or ("Rank " .. rank)
                                    end
                                    if not detected and UserPriority then
                                        local priority = 0
                                        pcall(function()
                                            priority = UserPriority:GetPriorityLevel(player)
                                        end)
                                        if priority >= 2 then
                                            detected   = true
                                            detectedBy = "Priority Level"
                                            roleName   = PRIORITY_NAMES[priority] or ("Priority " .. priority)
                                        end
                                    end
                                    if detected then
                                        local kickMsg = string.format(
                                            "Staff Detected!\nNama: %s\nRole: %s\nDeteksi: %s\nAuto Kicked for Safety.",
                                            player.Name,
                                            roleName,
                                            detectedBy
                                        )
                                        LocalPlayer:Kick(kickMsg)
                                        return
                                    end
                                end
                            end
                            task.wait(1)
                        end
                    end)
                else
                    if _antiStaff.task then
                        task.cancel(_antiStaff.task)
                        _antiStaff.task = nil
                    end
                end
            end,
        })
    end
    do
        -- ref-counted CoreGui hiding, same as the premium build
        local _coreGuiHideRefs = {}
        local function _pushCoreGuiHide(guiType)
            local key = tostring(guiType)
            _coreGuiHideRefs[key] = (_coreGuiHideRefs[key] or 0) + 1
            if _coreGuiHideRefs[key] == 1 then
                pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(guiType, false) end)
            end
        end
        local function _popCoreGuiHide(guiType)
            local key = tostring(guiType)
            _coreGuiHideRefs[key] = math.max(0, (_coreGuiHideRefs[key] or 1) - 1)
            if _coreGuiHideRefs[key] == 0 then
                pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(guiType, true) end)
            end
        end
        local PerformanceSection = MainTab:AddSection("Performance")
        local Terrain      = workspace:FindFirstChildOfClass("Terrain")
        local Lighting     = game:GetService("Lighting")
        local SoundService = game:GetService("SoundService")
        local RS           = game:GetService("ReplicatedStorage")
        local CS           = game:GetService("CollectionService")
        local E_SMOOTH    = Enum.SurfaceType.SmoothNoOutlines
        local E_PLASTIC   = Enum.Material.SmoothPlastic
        local E_LEGACY    = Enum.Technology.Legacy
        local E_LVL1      = Enum.QualityLevel.Level01
        local E_MESH1     = Enum.MeshPartDetailLevel.Level01
        local E_SAVEDQ1   = Enum.SavedQualitySetting.QualityLevel1
        local E_NOREVRB   = Enum.ReverbType.NoReverb
        local E_LISTCAM   = Enum.ListenerType.Camera
        local WHITE       = Color3.new(1, 1, 1)
        local EMPTYTEX    = ""
        local ZERO_SIZE   = Vector3.zero
        local FLOOR_RAY   = Vector3.new(0, -60, 0)
        local SURFACES = {
            "TopSurface", "BottomSurface", "LeftSurface",
            "RightSurface", "FrontSurface", "BackSurface",
        }
        local _brightState = {
            enabled       = false,
            conns         = {},
            originalVals  = nil,
            originalAtmos = nil,
        }
        local C = {
            DESTROY_ALWAYS = {
                ParticleEmitter=true, Trail=true, Beam=true, Fire=true,
                Smoke=true, Sparkles=true, ForceField=true, Explosion=true,
                PointLight=true, SpotLight=true, SurfaceLight=true,
                BloomEffect=true, BlurEffect=true, ColorCorrectionEffect=true,
                SunRaysEffect=true, DepthOfFieldEffect=true, Atmosphere=true,
                SelectionBox=true, SelectionSphere=true,
                EqualizerSoundEffect=true, ReverbSoundEffect=true,
                ChorusSoundEffect=true, DistortionSoundEffect=true,
                CompressorSoundEffect=true, PitchShiftSoundEffect=true,
                FlangeSoundEffect=true, TremoloSoundEffect=true,
            },
            DESTROY_HEAVY = {
                Decal=true, Texture=true, SurfaceAppearance=true,
                Accessory=true, Hat=true, Shirt=true, Pants=true,
                ShirtGraphic=true, CharacterMesh=true, BodyColors=true,
                Clothing=true, HumanoidDescription=true,
                SpecialMesh=true, BlockMesh=true, CylinderMesh=true,
            },
            MESH_CLASSES = {
                MeshPart=true, UnionOperation=true,
                WedgePart=true, CornerWedgePart=true, TrussPart=true,
            },
            PART_CLASSES = {
                BasePart=true, MeshPart=true, UnionOperation=true,
                Part=true, WedgePart=true, CornerWedgePart=true,
                TrussPart=true, CylinderPart=true,
            },
            VFX_PART_PARENTS = {
                VFX=true, Effects=true, ForgeVFX=true, Packages=true,
            },
            KEEP_VISIBLE = {
                ProximityPrompt=true, ClickDetector=true,
                BillboardGui=true, SurfaceGui=true,
            },
            GROUND_FOOTPRINT      = 1200,
            GROUND_THICK_FOOTPRINT = 400,
            GROUND_THICKNESS       = 4,
            GROUND_HEIGHT      = 20,
            GROUND_TALL_FOOTPRINT = 150,
            GROUND_NAMES = {
                "rock", "stone", "boulder", "cliff", "mountain",
                "ground", "floor", "terrain", "island",
                "sand", "dirt", "grass", "path", "road",
            },
            WEATHER_NAMES = {
                Storm=true, Cloudy=true, Snow=true, Rain=true,
                Fog=true, Galaxy=true, Sandstorm=true, Blizzard=true,
            },
            TAG_NAMES_TO_KILL = {
                "Island Location Tag",
                "MoonTag",
            },
            POST_FX = {
                BloomEffect=true, BlurEffect=true, ColorCorrectionEffect=true,
                SunRaysEffect=true, DepthOfFieldEffect=true,
            },
            LOD_NEAR_SQ         = 60 * 60,
            LOD_FAR_SQ          = 120 * 120,
            LOD_INTERVAL        = 5,
            TICK_SECONDS        = 15,
            PURGE_EVERY_TICKS   = 8,
            REOPT_EVERY_TICKS   = 40,
            WALK_BUDGET         = 0.0008,
            DRAIN_BUDGET        = 0.0004,
            QUEUE_CAP           = 400,
            FLOOR_GUARD_INTERVAL = 0.4,
            FLOOR_SWEEP_RADIUS   = 60,
            FLOOR_SWEEP_MOVE     = 15,
            FLOOR_SWEEP_MAX_DROP = 5,
            FLOOR_SWEEP_MIN_AREA = 60,
        }
        local _potato = {
            playerCache       = {},
            enabled           = false,
            style             = "Balanced",
            gen               = 0,
            conns             = {},
            threads           = {},
            tagConns          = {},
            charConns         = {},
            soundConns        = {},
            processed         = setmetatable({}, { __mode = "k" }),
            hiddenParts       = setmetatable({}, { __mode = "k" }),
            floorKeep         = setmetatable({}, { __mode = "k" }),
            lastFloorPos      = nil,
            lodLevel          = setmetatable({}, { __mode = "k" }),
            queue             = table.create(C.QUEUE_CAP),
            qn                = 0,
            scanToken         = 0,
            drainConn         = nil,
            descendantConn    = nil,
            lodThread         = nil,
            schedThread       = nil,
            rescanWanted      = false,
            lastLocation      = nil,
            vfxFolder              = nil,
            cosmeticFolder         = nil,
            origUpdateLighting     = nil,
            origTweenTime          = nil,
            timeController         = nil,
            avatarController       = nil,
            origBuildRig           = nil,
            origAvatarRender       = nil,
            origHaloRender         = nil,
            haloController         = nil,
            gooey                  = nil,
            origGooeyEmit          = nil,
            origGooeyCreate        = nil,
            particleEmitterMod     = nil,
            origEmitParticles      = nil,
            origEmitParticlesAt    = nil,
            origEmitContainer      = nil,
            fireflyHooked          = false,
            origFireflyStart       = nil,
            fireflyMod             = nil,
        }
        local function _isExtreme()
            return _potato.style == "Extreme"
        end
        local function _tset(obj, prop, val)
            pcall(function() obj[prop] = val end)
        end
        local function _trackThread(th)
            local list = _potato.threads
            for i = #list, 1, -1 do
                local t = list[i]
                if not t or coroutine.status(t) == "dead" then table.remove(list, i) end
            end
            if th then list[#list + 1] = th end
            return th
        end
        local function _stopThreads()
            local list = _potato.threads
            for i = #list, 1, -1 do
                local th = list[i]
                list[i] = nil
                if th and coroutine.status(th) ~= "dead" then
                    pcall(task.cancel, th)
                end
            end
        end
        local function _budgetedEach(items, budget, fn)
            local t0 = os.clock()
            for _, item in ipairs(items) do
                if not _potato.enabled then return end
                pcall(fn, item)
                if (os.clock() - t0) >= budget then
                    RunService.Heartbeat:Wait()
                    if not _potato.enabled then return end
                    t0 = os.clock()
                end
            end
        end
        _potato.vfxFolder      = RS:FindFirstChild("VFX")
        _potato.cosmeticFolder = workspace:FindFirstChild("CosmeticFolder")
        local function hookTimeController()
            if _potato.timeController then return end
            local ok, tc = pcall(function()
                return cachedRequire(RS.Controllers.ClientTimeController)
            end)
            if not ok or not tc then return end
            _potato.timeController     = tc
            _potato.origUpdateLighting = rawget(tc, "_updateLighting")
            _potato.origTweenTime      = rawget(tc, "_tweenTime")
            pcall(function() _G._PotatoBlockUpdateLighting = true end)
            if _potato.origTweenTime then
                tc._tweenTime = function(self, p1)
                    if _potato.enabled then Lighting.ClockTime = 14; return end
                    return _potato.origTweenTime(self, p1)
                end
            end
            if tc.NightTimeChanged then
                pcall(function() tc.NightTimeChanged:DisconnectAll() end)
            end
        end
        local function unhookTimeController()
            if not _potato.timeController then return end
            pcall(function() _G._PotatoBlockUpdateLighting = nil end)
            if _potato.origTweenTime then
                _potato.timeController._tweenTime = _potato.origTweenTime
            end
            _potato.origUpdateLighting = nil
            _potato.origTweenTime      = nil
            _potato.timeController     = nil
        end
        local function hookAvatarController()
            if _potato.origBuildRig then return end
            local ok, ac = pcall(function()
                return cachedRequire(RS.Controllers.AvatarController)
            end)
            if not ok or not ac then return end
            _potato.avatarController = ac
            _potato.origBuildRig     = ac.BuildRig
            ac.BuildRig = function(self, p2, p3, p4)
                local cam  = Instance.new("Camera")
                cam.Parent = p3
                local stub      = Instance.new("Model")
                stub.Name       = "PotatoRigStub"
                stub.Parent     = p3
                return cam, stub
            end
            _potato.origAvatarRender = ac.Render
            ac.Render = function() return end
            pcall(function()
                local avatarGui = LocalPlayer.PlayerGui:FindFirstChild("Avatar")
                if not avatarGui then return end
                for _, vf in ipairs(avatarGui:GetDescendants()) do
                    if vf:IsA("ViewportFrame") then vf.Visible = false end
                end
            end)
        end
        local function unhookAvatarController()
            if not _potato.origBuildRig then return end
            if _potato.avatarController then
                if _potato.origBuildRig     then _potato.avatarController.BuildRig = _potato.origBuildRig     end
                if _potato.origAvatarRender then _potato.avatarController.Render   = _potato.origAvatarRender end
            end
            pcall(function()
                local avatarGui = LocalPlayer.PlayerGui:FindFirstChild("Avatar")
                if not avatarGui then return end
                for _, vf in ipairs(avatarGui:GetDescendants()) do
                    if vf:IsA("ViewportFrame") then vf.Visible = true end
                end
            end)
            _potato.avatarController = nil
            _potato.origBuildRig     = nil
            _potato.origAvatarRender = nil
        end
        local function hookHaloController()
            if _potato.origHaloRender then return end
            local ok, hc = pcall(function()
                return cachedRequire(RS.Controllers.HaloReplicationController)
            end)
            if not ok or not hc then return end
            _potato.haloController = hc
            _potato.origHaloRender = hc.Render
            hc.Render = function() return end
        end
        local function unhookHaloController()
            if not _potato.origHaloRender then return end
            if _potato.haloController then
                _potato.haloController.Render = _potato.origHaloRender
            end
            _potato.haloController = nil
            _potato.origHaloRender = nil
        end
        local function hookGooeyParticles()
            if _potato.origGooeyEmit then return end
            local RF = game:GetService("ReplicatedFirst")
            local ok, gp = pcall(function()
                return cachedRequire(RF.GAME.GooeyParticles)
            end)
            if not ok or not gp then return end
            _potato.gooey           = gp
            _potato.origGooeyEmit   = gp.Emit
            _potato.origGooeyCreate = gp.CreateEmitter
            gp.Emit = function() return end
            gp.CreateEmitter = function()
                local emitter = {
                    emitter = nil, container = Instance.new("Frame"), props = {},
                    SetEnabled = function() return end,
                }
                emitter.Destroy = function()
                    if emitter.container then
                        emitter.container:Destroy()
                        emitter.container = nil
                    end
                    table.clear(emitter.props)
                end
                return emitter
            end
        end
        local function unhookGooeyParticles()
            if not _potato.origGooeyEmit then return end
            if _potato.gooey then
                _potato.gooey.Emit          = _potato.origGooeyEmit
                _potato.gooey.CreateEmitter = _potato.origGooeyCreate
            end
            _potato.gooey = nil _potato.origGooeyEmit = nil _potato.origGooeyCreate = nil
        end
        local function hookParticleEmitter()
            if _potato.origEmitParticles then return end
            local ok, pm = pcall(function()
                return cachedRequire(RS.Modules.ParticleEmitter)
            end)
            if not ok or not pm then return end
            _potato.particleEmitterMod  = pm
            _potato.origEmitParticles   = pm.emitParticles
            _potato.origEmitParticlesAt = pm.emitParticlesAt
            _potato.origEmitContainer   = pm.emitContainer
            pm.emitParticles   = function() return nil end
            pm.emitParticlesAt = function() return nil end
            pm.emitContainer   = function() return 0 end
        end
        local function unhookParticleEmitter()
            if not _potato.origEmitParticles then return end
            if _potato.particleEmitterMod then
                _potato.particleEmitterMod.emitParticles   = _potato.origEmitParticles
                _potato.particleEmitterMod.emitParticlesAt = _potato.origEmitParticlesAt
                _potato.particleEmitterMod.emitContainer   = _potato.origEmitContainer
            end
            _potato.particleEmitterMod  = nil
            _potato.origEmitParticles   = nil
            _potato.origEmitParticlesAt = nil
            _potato.origEmitContainer   = nil
        end
        local function hookFireflyController()
            if _potato.fireflyHooked then return end
            local ok, fc = pcall(function()
                return cachedRequire(RS.Controllers.FireflyController)
            end)
            if not ok or not fc then return end
            _potato.fireflyMod       = fc
            _potato.origFireflyStart = fc.Start
            fc.Start = function() return end
            pcall(function() RunService:UnbindFromRenderStep("UpdateFireflies") end)
            _potato.fireflyHooked = true
        end
        local function unhookFireflyController()
            if not _potato.fireflyHooked then return end
            if _potato.fireflyMod and _potato.origFireflyStart then
                _potato.fireflyMod.Start = _potato.origFireflyStart
            end
            _potato.fireflyMod = nil _potato.origFireflyStart = nil _potato.fireflyHooked = false
        end
        local function _muteSound(obj)
            obj:Stop()
            obj.Volume             = 0
            obj.RollOffMaxDistance = 0
        end
        local function killSoundsInContainer(container)
            for _, obj in ipairs(container:GetDescendants()) do
                if obj:IsA("Sound") then pcall(_muteSound, obj) end
            end
        end
        local function startSoundKill()
            pcall(function() SoundService.AmbientReverb = E_NOREVRB end)
            pcall(function() SoundService.RespectFilteringEnabled = true end)
            pcall(killSoundsInContainer, SoundService)
            if LocalPlayer.Character then
                pcall(killSoundsInContainer, LocalPlayer.Character)
            end
        end
        local function stopSoundKill()
            for _, c in ipairs(_potato.soundConns) do
                pcall(function() c:Disconnect() end)
            end
            table.clear(_potato.soundConns)
        end
        local function getRoot(player)
            local char = player.Character
            if not char then return nil end
            return char:FindFirstChild("HumanoidRootPart")
        end
        local function getLocalRoot()
            local char = LocalPlayer.Character
            if not char then return nil end
            return char:FindFirstChild("HumanoidRootPart")
        end
        local function setDetail(player, level)
            if _potato.lodLevel[player] == level then return end
            local char = player.Character
            if not char then return end
            _potato.lodLevel[player] = level
            pcall(function()
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then
                    if level == "full" then
                        hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Subject
                        hum.HealthDisplayType   = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged
                    else
                        hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
                        hum.HealthDisplayType   = Enum.HumanoidHealthDisplayType.AlwaysHide
                    end
                end
                local t = level == "full" and 0 or level == "low" and 0.5 or 1
                for _, part in ipairs(char:GetChildren()) do
                    if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                        part.LocalTransparencyModifier = t
                    elseif part:IsA("Accessory") then
                        local handle = part:FindFirstChild("Handle")
                        if handle then handle.LocalTransparencyModifier = t end
                    end
                end
            end)
        end
        local function resetAllLOD()
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer then
                    _potato.lodLevel[p] = nil
                    pcall(setDetail, p, "full")
                end
            end
            table.clear(_potato.lodLevel)
        end
        local function runLOD()
            local localRoot = getLocalRoot()
            if not localRoot then return end
            local lp     = localRoot.Position
            local lx, lz = lp.X, lp.Z
            for i = #_potato.playerCache, 1, -1 do
                local player = _potato.playerCache[i]
                if not player or player.Parent == nil then
                    table.remove(_potato.playerCache, i)
                    continue
                end
                local root = getRoot(player)
                if not root then
                    setDetail(player, "hidden")
                else
                    local rp     = root.Position
                    local dx     = rp.X - lx
                    local dz     = rp.Z - lz
                    local distSq = dx * dx + dz * dz
                    if distSq <= C.LOD_NEAR_SQ then
                        setDetail(player, "full")
                    elseif distSq <= C.LOD_FAR_SQ then
                        setDetail(player, "low")
                    else
                        setDetail(player, "hidden")
                    end
                end
            end
        end
        local function startLOD()
            if _potato.lodThread then
                pcall(task.cancel, _potato.lodThread)
                _potato.lodThread = nil
            end
            table.clear(_potato.playerCache)
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer then table.insert(_potato.playerCache, p) end
            end
            local conns = _potato.conns
            conns[#conns + 1] = Players.PlayerAdded:Connect(function(player)
                if not _potato.enabled then return end
                table.insert(_potato.playerCache, player)
            end)
            conns[#conns + 1] = Players.PlayerRemoving:Connect(function(player)
                _potato.lodLevel[player] = nil
                for i, p in ipairs(_potato.playerCache) do
                    if p == player then table.remove(_potato.playerCache, i); break end
                end
            end)
            local myGen = _potato.gen
            _potato.lodThread = task.spawn(function()
                while _potato.enabled and _potato.gen == myGen do
                    task.wait(C.LOD_INTERVAL)
                    if not _potato.enabled or _potato.gen ~= myGen then break end
                    pcall(runLOD)
                end
            end)
        end
        local function stopLOD()
            if _potato.lodThread then
                pcall(task.cancel, _potato.lodThread)
                _potato.lodThread = nil
            end
            table.clear(_potato.playerCache)
            resetAllLOD()
        end
        local _destroyOne = function(inst) inst:Destroy() end
        local function purgeVFXFolder()
            if not _potato.vfxFolder then
                _potato.vfxFolder = RS:FindFirstChild("VFX")
                if not _potato.vfxFolder then return end
            end
            local folder = _potato.vfxFolder
            _trackThread(task.spawn(function()
                _budgetedEach(folder:GetChildren(), C.DRAIN_BUDGET, _destroyOne)
            end))
        end
        local function purgeWorkspaceVFX()
            local wVFX = workspace:FindFirstChild("VFX")
            if not wVFX then return end
            _trackThread(task.spawn(function()
                _budgetedEach(wVFX:GetChildren(), C.DRAIN_BUDGET, _destroyOne)
            end))
        end
        local function destroyWeather()
            for _, obj in ipairs(workspace:GetChildren()) do
                if C.WEATHER_NAMES[obj.Name] then pcall(function() obj:Destroy() end) end
            end
            local char = LocalPlayer.Character
            if char then
                for _, obj in ipairs(char:GetChildren()) do
                    if C.WEATHER_NAMES[obj.Name] then pcall(function() obj:Destroy() end) end
                end
            end
        end
        local function _hideTagged(obj)
            if not obj or not obj:IsDescendantOf(game) then return end
            pcall(function() obj:SetAttribute("ClientAnimationState", "Hide") end)
            if obj:IsA("BasePart") then
                pcall(function() obj.Transparency = 1 obj.CastShadow = false end)
                return
            end
            if obj:IsA("Model") then
                for _, d in ipairs(obj:GetDescendants()) do
                    if d:IsA("BasePart") then
                        pcall(function() d.Transparency = 1 d.CastShadow = false end)
                    end
                end
                return
            end
            if obj:IsA("GuiObject") then pcall(function() obj.Visible = false end) end
            for _, d in ipairs(obj:GetDescendants()) do
                if d:IsA("GuiObject") then pcall(function() d.Visible = false end) end
            end
        end
        local function refreshTagHiding()
            for _, tagName in ipairs(C.TAG_NAMES_TO_KILL) do
                local ok, tagged = pcall(function() return CS:GetTagged(tagName) end)
                if ok and tagged then
                    for _, obj in ipairs(tagged) do pcall(_hideTagged, obj) end
                end
            end
        end
        local function stopTagObservers()
            for _, c in ipairs(_potato.tagConns) do
                pcall(function() c:Disconnect() end)
            end
            table.clear(_potato.tagConns)
        end
        local function killTagObservers()
            stopTagObservers()
            refreshTagHiding()
            for _, tagName in ipairs(C.TAG_NAMES_TO_KILL) do
                local ok, sig = pcall(function() return CS:GetInstanceAddedSignal(tagName) end)
                if ok and sig then
                    _potato.tagConns[#_potato.tagConns + 1] = sig:Connect(function(obj)
                        if not _potato.enabled then return end
                        task.defer(function()
                            if _potato.enabled then pcall(_hideTagged, obj) end
                        end)
                    end)
                end
            end
        end
        local function _isVFXPart(obj)
            local p = obj.Parent
            if not p then return false end
            if C.VFX_PART_PARENTS[p.Name] then return true end
            local gp = p.Parent
            if gp and C.VFX_PART_PARENTS[gp.Name] then return true end
            return false
        end
        local function _hideMesh(obj)
            obj.Transparency              = 1
            obj.LocalTransparencyModifier = 1
            obj.CastShadow                = false
            obj.Reflectance               = 0
            if obj:IsA("MeshPart") then obj.TextureID = EMPTYTEX end
            pcall(function() obj.Size = ZERO_SIZE end)
            for _, child in ipairs(obj:GetChildren()) do
                local ccn = child.ClassName
                if ccn == "SpecialMesh" or ccn == "BlockMesh" or ccn == "CylinderMesh"
                    or ccn == "SurfaceAppearance" or ccn == "Decal" or ccn == "Texture" then
                    pcall(function() child:Destroy() end)
                end
            end
        end
        local function _flattenPart(obj)
            obj.Material    = E_PLASTIC
            obj.CastShadow  = false
            obj.Reflectance = 0
            for i = 1, 6 do obj[SURFACES[i]] = E_SMOOTH end
            if _isExtreme() then obj.Color = WHITE end
        end
        local function _isHeldCosmetic(obj, char)
            local node = obj
            while node and node ~= char do
                if node.Name:sub(1, 3) == "!!!" then return true end
                node = node.Parent
            end
            return false
        end
        local function _isFunctionalPart(obj)
            if obj:IsA("SpawnLocation") then return true end
            for _, ch in ipairs(obj:GetChildren()) do
                local ccn = ch.ClassName
                if C.KEEP_VISIBLE[ccn] then return true end
                if ccn == "Attachment" then
                    for _, sub in ipairs(ch:GetChildren()) do
                        if C.KEEP_VISIBLE[sub.ClassName] then return true end
                    end
                end
            end
            return false
        end
        local function _isLandscape(obj)
            local size = obj.Size
            local area = size.X * size.Z
            if area >= C.GROUND_FOOTPRINT then return true end
            if area >= C.GROUND_THICK_FOOTPRINT and size.Y >= C.GROUND_THICKNESS then return true end
            if size.Y >= C.GROUND_HEIGHT and area >= C.GROUND_TALL_FOOTPRINT then return true end
            local own = obj.Name:lower()
            for i = 1, #C.GROUND_NAMES do
                if own:find(C.GROUND_NAMES[i], 1, true) then return true end
            end
            return false
        end
        local function _hidePart(obj)
            _potato.hiddenParts[obj]      = obj.Transparency
            obj.Transparency              = 1
            obj.LocalTransparencyModifier = 1
            obj.CastShadow                = false
            obj.Reflectance               = 0
            obj.Material                  = E_PLASTIC
        end
        local function _optimizeObj(obj)
            if not obj or _potato.processed[obj] then return end
            local cn = obj.ClassName
            if C.DESTROY_ALWAYS[cn] then
                _potato.processed[obj] = true
                pcall(function() obj:Destroy() end)
                return
            end
            if C.DESTROY_HEAVY[cn] then
                _potato.processed[obj] = true
                pcall(function() obj:Destroy() end)
                return
            end
            if cn == "Sound" then
                _potato.processed[obj] = true
                pcall(_muteSound, obj)
                return
            end
            if not C.PART_CLASSES[cn] then return end
            local ownChar = LocalPlayer.Character
            if ownChar and obj:IsDescendantOf(ownChar)
                and not _isHeldCosmetic(obj, ownChar) then return end
            _potato.processed[obj] = true
            if _isVFXPart(obj) then
                pcall(function() obj:Destroy() end)
                return
            end
            if C.MESH_CLASSES[cn] then
                pcall(_hideMesh, obj)
                return
            end
            if not _potato.floorKeep[obj]
                and not _isFunctionalPart(obj) and not _isLandscape(obj) then
                pcall(_hidePart, obj)
                return
            end
            pcall(_flattenPart, obj)
        end
        local function _optimizeChar(char)
            if not char then return end
            local extreme = _isExtreme()
            pcall(function()
                for _, obj in ipairs(char:GetDescendants()) do
                    local cn = obj.ClassName
                    if C.DESTROY_ALWAYS[cn] or C.DESTROY_HEAVY[cn] then
                        pcall(function() obj:Destroy() end)
                    elseif cn == "Sound" then
                        pcall(_muteSound, obj)
                    elseif obj:IsA("BasePart") then
                        obj.CastShadow  = false
                        obj.Reflectance = 0
                        obj.Material    = E_PLASTIC
                        for s = 1, 6 do obj[SURFACES[s]] = E_SMOOTH end
                        if obj.Name == "Head" then obj.Transparency = 1 end
                        obj.CanCollide = (obj.Name == "HumanoidRootPart" or obj.Name == "Head")
                        if extreme then obj.Color = WHITE end
                    elseif obj:IsA("Humanoid") then
                        obj.HealthDisplayDistance = 0
                        obj.NameDisplayDistance   = 0
                        for _, t in ipairs(obj:GetPlayingAnimationTracks()) do t:Stop(0) end
                    end
                end
            end)
        end
        local function _drainQueue()
            local qn = _potato.qn
            if qn == 0 then return end
            local q  = _potato.queue
            local t0 = os.clock()
            local i  = 0
            while i < qn do
                i += 1
                local obj = q[i]
                q[i] = nil
                if obj then _optimizeObj(obj) end
                if (os.clock() - t0) >= C.DRAIN_BUDGET then break end
            end
            if i < qn then
                local w = 0
                for j = i + 1, qn do
                    w += 1
                    q[w] = q[j]
                    q[j] = nil
                end
                _potato.qn = w
            else
                _potato.qn = 0
            end
        end
        local INTERESTING_CLASS = { Sound = true }
        for cn in pairs(C.DESTROY_ALWAYS) do INTERESTING_CLASS[cn] = true end
        for cn in pairs(C.DESTROY_HEAVY)  do INTERESTING_CLASS[cn] = true end
        for cn in pairs(C.PART_CLASSES)   do INTERESTING_CLASS[cn] = true end
        local function _onDescendantAdded(obj)
            if not INTERESTING_CLASS[obj.ClassName] then return end
            if _potato.cosmeticFolder and obj:IsDescendantOf(_potato.cosmeticFolder) then
                return
            end
            local qn = _potato.qn
            if qn >= C.QUEUE_CAP then
                _potato.rescanWanted = true
                return
            end
            qn += 1
            _potato.qn        = qn
            _potato.queue[qn] = obj
        end
        local function _startDescendantWatcher()
            if _potato.descendantConn then return end
            _potato.qn = 0
            table.clear(_potato.queue)
            _potato.descendantConn = workspace.DescendantAdded:Connect(function(obj)
                if not _potato.enabled then return end
                pcall(_onDescendantAdded, obj)
            end)
            _potato.drainConn = RunService.Heartbeat:Connect(function()
                if not _potato.enabled then return end
                if _potato.qn == 0 then return end
                pcall(_drainQueue)
            end)
        end
        local function _stopDescendantWatcher()
            if _potato.descendantConn then
                _potato.descendantConn:Disconnect()
                _potato.descendantConn = nil
            end
            if _potato.drainConn then
                _potato.drainConn:Disconnect()
                _potato.drainConn = nil
            end
            _potato.qn = 0
            table.clear(_potato.queue)
        end
        local function _startScan(myGen, onDone)
            local myToken     = _potato.scanToken + 1
            _potato.scanToken = myToken
            _trackThread(task.spawn(function()
                local stack = { workspace }
                local sn    = 1
                while sn > 0 do
                    if not _potato.enabled or _potato.gen ~= myGen then break end
                    if _potato.scanToken ~= myToken then break end
                    local t0 = os.clock()
                    repeat
                        local node = stack[sn]
                        stack[sn] = nil
                        sn -= 1
                        if node then
                            local ok, kids = pcall(node.GetChildren, node)
                            if ok and kids then
                                for k = 1, #kids do
                                    sn += 1
                                    stack[sn] = kids[k]
                                end
                            end
                            _optimizeObj(node)
                        end
                    until sn == 0 or (os.clock() - t0) >= C.WALK_BUDGET
                    RunService.Heartbeat:Wait()
                end
                if onDone and _potato.enabled and _potato.gen == myGen
                    and _potato.scanToken == myToken then
                    pcall(onDone)
                end
            end))
        end
        local function _applyLighting()
            _tset(Lighting, "GlobalShadows", false)
            _tset(Lighting, "EnvironmentDiffuseScale", 0)
            _tset(Lighting, "EnvironmentSpecularScale", 0)
            _tset(Lighting, "ShadowSoftness", 0)
            _tset(Lighting, "Technology", E_LEGACY)
            _tset(Lighting, "FogEnd", 100000)
            _tset(Lighting, "FogStart", 0)
            _tset(Lighting, "ClockTime", 14)
            if _isExtreme() then
                _tset(Lighting, "Brightness", 2)
                _tset(Lighting, "OutdoorAmbient", WHITE)
                _tset(Lighting, "Ambient", WHITE)
                _tset(Lighting, "ExposureCompensation", 1)
            end
            for _, c in ipairs(Lighting:GetChildren()) do
                if C.POST_FX[c.ClassName] then
                    _tset(c, "Enabled", false)
                elseif c:IsA("Atmosphere") then
                    _tset(c, "Density", 0)
                    _tset(c, "Haze", 0)
                    _tset(c, "Glare", 0)
                elseif c:IsA("Sky") then
                    _tset(c, "StarCount", 0)
                    _tset(c, "SunAngularSize", 0)
                    _tset(c, "MoonAngularSize", 0)
                    _tset(c, "CelestialBodiesShown", false)
                end
            end
        end
        local function _applyWorldSettings()
            if Terrain then
                _tset(Terrain, "WaterWaveSize", 0)
                _tset(Terrain, "WaterWaveSpeed", 0)
                _tset(Terrain, "WaterReflectance", 0)
                _tset(Terrain, "WaterTransparency", 1)
                local clouds = Terrain:FindFirstChildOfClass("Clouds")
                if clouds then pcall(function() clouds:Destroy() end) end
            end
            _applyLighting()
            pcall(function()
                SoundService.AmbientReverb = E_NOREVRB
                SoundService:SetListener(E_LISTCAM)
            end)
            pcall(function()
                local rs = settings().Rendering
                rs.QualityLevel        = E_LVL1
                rs.MeshPartDetailLevel = E_MESH1
                rs.EditQualityLevel    = E_LVL1
            end)
            pcall(function()
                local ugs = UserSettings():GetService("UserGameSettings")
                ugs.SavedQualityLevel    = E_SAVEDQ1
                ugs.GraphicsQualityLevel = 1
            end)
            pcall(function()
                local cam = workspace.CurrentCamera
                if cam then cam.FieldOfView = 70 end
            end)
            _pushCoreGuiHide(Enum.CoreGuiType.PlayerList)
            _pushCoreGuiHide(Enum.CoreGuiType.EmotesMenu)
        end
        local function _disconnectCharConns()
            for _, c in ipairs(_potato.charConns) do
                pcall(function() c:Disconnect() end)
            end
            table.clear(_potato.charConns)
        end
        local function _attachCharConnections(char)
            _disconnectCharConns()
            table.insert(_potato.charConns, char.ChildAdded:Connect(function(child)
                if not _potato.enabled then return end
                if C.WEATHER_NAMES[child.Name] then
                    task.defer(function()
                        if child and child:IsDescendantOf(game) then
                            pcall(function() child:Destroy() end)
                        end
                    end)
                end
            end))
            task.delay(0.2, function()
                if not _potato.enabled then return end
                _optimizeChar(char)
                killTagObservers()
                destroyWeather()
                pcall(killSoundsInContainer, char)
            end)
        end
        local function _reoptimize(myGen)
            if not _potato.enabled or _potato.gen ~= myGen then return end
            pcall(_applyWorldSettings)
            pcall(destroyWeather)
            pcall(purgeVFXFolder)
            pcall(purgeWorkspaceVFX)
            pcall(refreshTagHiding)
            pcall(startSoundKill)
            if _potato.descendantConn == nil then _startDescendantWatcher() end
            _potato.processed = setmetatable({}, { __mode = "k" })
            _startScan(myGen, function()
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr.Character then task.defer(_optimizeChar, plr.Character) end
                end
            end)
        end
        local function _startScheduler()
            local myGen = _potato.gen
            _potato.schedThread = task.spawn(function()
                local tick = 0
                while _potato.enabled and _potato.gen == myGen do
                    task.wait(C.TICK_SECONDS)
                    if not _potato.enabled or _potato.gen ~= myGen then break end
                    tick += 1
                    if tick % C.REOPT_EVERY_TICKS == 0 then
                        _reoptimize(myGen)
                    elseif tick % C.PURGE_EVERY_TICKS == 0 then
                        pcall(purgeVFXFolder)
                        pcall(purgeWorkspaceVFX)
                        pcall(destroyWeather)
                    end
                end
                _potato.schedThread = nil
            end)
        end
        local function _potatoCleanup()
            for _, c in ipairs(_potato.conns) do pcall(function() c:Disconnect() end) end
            _potato.conns = {}
            _stopThreads()
            _disconnectCharConns()
            if _potato.schedThread then
                pcall(task.cancel, _potato.schedThread)
                _potato.schedThread = nil
            end
            _potato.processed   = setmetatable({}, { __mode = "k" })
            _potato.scanToken   = _potato.scanToken + 1
            _potato.qn          = 0
            table.clear(_potato.queue)
        end
        local function _setNativeLowPerformance(on)
            pcall(function()
                local data = getCachedReplionData()
                if data and data:Get({ "Settings", "Low Performance" }) == on then return end
                if not on and not _potato.nativeLowPerfByUs then return end
                local remote = NetEvents.RE_ChangeSetting
                if remote then
                    remote:FireServer("Low Performance", on)
                    _potato.nativeLowPerfByUs = on
                end
            end)
        end
        local function _potatoDisable()
            _setNativeLowPerformance(false)
            stopLOD()
            stopTagObservers()
            stopSoundKill()
            unhookTimeController()
            unhookAvatarController()
            unhookGooeyParticles()
            unhookParticleEmitter()
            unhookFireflyController()
            unhookHaloController()
            _stopDescendantWatcher()
            _popCoreGuiHide(Enum.CoreGuiType.PlayerList)
            _popCoreGuiHide(Enum.CoreGuiType.EmotesMenu)
        end
        local _floorRayParams = RaycastParams.new()
        _floorRayParams.FilterType  = Enum.RaycastFilterType.Exclude
        _floorRayParams.IgnoreWater = true
        local _floorBoundsParams = OverlapParams.new()
        _floorBoundsParams.FilterType = Enum.RaycastFilterType.Exclude
        _floorBoundsParams.MaxParts   = 4000
        local function _unhideFloor(part)
            if not part or _potato.floorKeep[part] then return end
            _potato.floorKeep[part] = true
            local orig = _potato.hiddenParts[part]
            if orig then
                _potato.hiddenParts[part] = nil
                pcall(function()
                    part.Transparency              = orig
                    part.LocalTransparencyModifier = 0
                end)
            end
        end
        local function _guardFloor()
            local char = LocalPlayer.Character
            local hrp  = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            local pos = hrp.Position
            _floorRayParams.FilterDescendantsInstances = { char }
            local hit = workspace:Raycast(pos, FLOOR_RAY, _floorRayParams)
            if hit then _unhideFloor(hit.Instance) end
            local last = _potato.lastFloorPos
            if last and (pos - last).Magnitude < C.FLOOR_SWEEP_MOVE then return end
            _potato.lastFloorPos = pos
            _floorBoundsParams.FilterDescendantsInstances = { char }
            local footY  = pos.Y - 3
            local nearby = workspace:GetPartBoundsInRadius(pos, C.FLOOR_SWEEP_RADIUS, _floorBoundsParams)
            for i = 1, #nearby do
                local part = nearby[i]
                local top  = part.Position.Y + part.Size.Y * 0.5
                if top <= footY and (footY - top) <= C.FLOOR_SWEEP_MAX_DROP
                    and (part.Size.X * part.Size.Z) >= C.FLOOR_SWEEP_MIN_AREA then
                    _unhideFloor(part)
                end
            end
        end
        local function _startFloorGuard(myGen)
            _trackThread(task.spawn(function()
                while _potato.enabled and _potato.gen == myGen do
                    pcall(_guardFloor)
                    task.wait(C.FLOOR_GUARD_INTERVAL)
                end
            end))
        end
        local function _potatoEnable()
            local myGen = _potato.gen
            _startFloorGuard(myGen)
            _setNativeLowPerformance(true)
            hookTimeController()
            hookAvatarController()
            hookGooeyParticles()
            hookParticleEmitter()
            hookFireflyController()
            hookHaloController()
            _applyWorldSettings()
            startLOD()
            startSoundKill()
            destroyWeather()
            killTagObservers()
            _startDescendantWatcher()
            _startScheduler()
            local conns = _potato.conns
            _potato.lastLocation = LocalPlayer:GetAttribute("LocationName")
            conns[#conns + 1] = LocalPlayer:GetAttributeChangedSignal("LocationName"):Connect(function()
                if not _potato.enabled or _potato.gen ~= myGen then return end
                local loc = LocalPlayer:GetAttribute("LocationName")
                if loc == _potato.lastLocation then return end
                _potato.lastLocation = loc
                _potato.rescanWanted = true
            end)
            _trackThread(task.spawn(function()
                while _potato.enabled and _potato.gen == myGen do
                    task.wait(3)
                    if not _potato.enabled or _potato.gen ~= myGen then break end
                    if _potato.rescanWanted then
                        _potato.rescanWanted = false
                        for _ = 1, 3 do
                            if not _potato.enabled or _potato.gen ~= myGen then break end
                            _potato.processed = setmetatable({}, { __mode = "k" })
                            _startScan(myGen)
                            task.wait(4)
                        end
                        pcall(destroyWeather)
                        pcall(refreshTagHiding)
                    end
                end
            end))
            conns[#conns + 1] = workspace.ChildAdded:Connect(function(child)
                if not _potato.enabled then return end
                if C.WEATHER_NAMES[child.Name] then
                    task.defer(function()
                        if child and child:IsDescendantOf(game) then
                            pcall(function() child:Destroy() end)
                        end
                    end)
                end
            end)
            conns[#conns + 1] = Players.PlayerAdded:Connect(function(plr)
                if not _potato.enabled then return end
                if plr.Character then task.defer(_optimizeChar, plr.Character) end
            end)
            conns[#conns + 1] = LocalPlayer.CharacterAdded:Connect(function(char)
                if not _potato.enabled then return end
                _attachCharConnections(char)
                if _potato.descendantConn == nil then _startDescendantWatcher() end
            end)
            if LocalPlayer.Character then
                _attachCharConnections(LocalPlayer.Character)
            end
            _trackThread(task.spawn(function()
                task.wait(1)
                if not _potato.enabled or _potato.gen ~= myGen then return end
                _startScan(myGen, function()
                    for _, plr in ipairs(Players:GetPlayers()) do
                        if plr.Character then task.defer(_optimizeChar, plr.Character) end
                    end
                end)
            end))
        end
        PerformanceSection:AddDropdown({
            Title    = "Potato Style",
            Options  = { "Balanced", "Extreme" },
            Default  = "Balanced",
            Callback = function(v)
                if v ~= "Balanced" and v ~= "Extreme" then return end
                if _potato.style == v then return end
                _potato.style = v
                if not _potato.enabled then return end
                _potato.gen = _potato.gen + 1
                local myGen = _potato.gen
                _potato.processed = setmetatable({}, { __mode = "k" })
                hookAvatarController()
                pcall(_applyWorldSettings)
                _startScan(myGen)
                Library:MakeNotify({
                    Title       = "FPS Booster",
                    Description = "Style: " .. v .. ". Turun dari Extreme butuh relog.",
                    Delay       = 3,
                })
            end,
        })
        PerformanceSection:AddToggle({
            Title    = "FPS Booster (Potato Mode)",
            Default  = false,
            Callback = function(on)
                _potato.enabled = on
                _potato.gen     = _potato.gen + 1
                _potatoCleanup()
                if not on then
                    _potatoDisable()
                    Library:MakeNotify({
                        Title       = "FPS Booster",
                        Description = "Dimatikan. Relog untuk kembalikan grafik.",
                        Delay       = 3,
                    })
                    return
                end
                _potatoEnable()
                Library:MakeNotify({
                    Title       = "FPS Booster",
                    Description = _potato.style == "Extreme"
                        and "Aktif (Extreme). Bangunan disembunyikan & sisanya diputihkan."
                        or  "Aktif (Balanced). Bangunan disembunyikan, warna dipertahankan.",
                    Delay       = 3,
                })
            end,
        })
        do
            local _potatoLite = {
                enabled     = false,
                gen         = 0,
                conns       = {},
                playerConns = {},
                processed   = setmetatable({}, { __mode = "k" }),
                queue       = table.create(C.QUEUE_CAP),
                qn          = 0,
                descConn    = nil,
                drainConn   = nil,
                scanToken   = 0,
                scanThread  = nil,
                loopThread  = nil,
            }
            local function _liteOptimizeObj(obj)
                if not obj then return end
                if _potato.processed[obj] then return end
                if _potatoLite.processed[obj] then return end
                local cn = obj.ClassName
                if C.DESTROY_ALWAYS[cn] then
                    _potatoLite.processed[obj] = true
                    pcall(function() obj:Destroy() end)
                    return
                end
                if not C.PART_CLASSES[cn] then return end
                _potatoLite.processed[obj] = true
                pcall(function()
                    obj.CastShadow  = false
                    obj.Reflectance = 0
                    if not C.MESH_CLASSES[cn] then
                        obj.Material = E_PLASTIC
                        for i = 1, 6 do obj[SURFACES[i]] = E_SMOOTH end
                    end
                end)
            end
            local function _liteOptimizeChar(char)
                if not char then return end
                pcall(function()
                    for _, obj in ipairs(char:GetDescendants()) do
                        if C.DESTROY_ALWAYS[obj.ClassName] then
                            pcall(function() obj:Destroy() end)
                        elseif obj:IsA("BasePart") then
                            obj.CastShadow  = false
                            obj.Reflectance = 0
                        elseif obj:IsA("Humanoid") then
                            obj.HealthDisplayDistance = 0
                            obj.NameDisplayDistance   = 0
                        end
                    end
                end)
            end
            local function _liteDrain()
                local qn = _potatoLite.qn
                if qn == 0 then return end
                local q  = _potatoLite.queue
                local t0 = os.clock()
                local i  = 0
                while i < qn do
                    i += 1
                    local obj = q[i]
                    q[i] = nil
                    if obj then _liteOptimizeObj(obj) end
                    if (os.clock() - t0) >= C.DRAIN_BUDGET then break end
                end
                if i < qn then
                    local w = 0
                    for j = i + 1, qn do
                        w += 1
                        q[w] = q[j]
                        q[j] = nil
                    end
                    _potatoLite.qn = w
                else
                    _potatoLite.qn = 0
                end
            end
            local function _liteCleanup()
                for _, c in ipairs(_potatoLite.conns) do
                    pcall(function() c:Disconnect() end)
                end
                _potatoLite.conns = {}
                for _, c in pairs(_potatoLite.playerConns) do
                    pcall(function() c:Disconnect() end)
                end
                _potatoLite.playerConns = {}
                if _potatoLite.descConn then
                    _potatoLite.descConn:Disconnect()
                    _potatoLite.descConn = nil
                end
                if _potatoLite.drainConn then
                    _potatoLite.drainConn:Disconnect()
                    _potatoLite.drainConn = nil
                end
                if _potatoLite.scanThread then
                    pcall(task.cancel, _potatoLite.scanThread)
                    _potatoLite.scanThread = nil
                end
                if _potatoLite.loopThread then
                    pcall(task.cancel, _potatoLite.loopThread)
                    _potatoLite.loopThread = nil
                end
                _potatoLite.processed   = setmetatable({}, { __mode = "k" })
                _potatoLite.scanToken   = _potatoLite.scanToken + 1
                _potatoLite.qn          = 0
                table.clear(_potatoLite.queue)
            end
            local function _liteApplyWorld()
                if _potato.enabled then return end
                if Terrain then
                    _tset(Terrain, "WaterWaveSize", 0)
                    _tset(Terrain, "WaterWaveSpeed", 0)
                    _tset(Terrain, "WaterReflectance", 0)
                    local clouds = Terrain:FindFirstChildOfClass("Clouds")
                    if clouds then pcall(function() clouds:Destroy() end) end
                end
                _tset(Lighting, "GlobalShadows", false)
                _tset(Lighting, "EnvironmentDiffuseScale", 0)
                _tset(Lighting, "EnvironmentSpecularScale", 0)
                _tset(Lighting, "ShadowSoftness", 0)
                _tset(Lighting, "Technology", E_LEGACY)
                _tset(Lighting, "FogEnd", 100000)
                for _, c in ipairs(Lighting:GetChildren()) do
                    if C.POST_FX[c.ClassName] then
                        _tset(c, "Enabled", false)
                    elseif c:IsA("Atmosphere") then
                        _tset(c, "Density", 0)
                        _tset(c, "Haze", 0)
                        _tset(c, "Glare", 0)
                    elseif c:IsA("Sky") then
                        _tset(c, "StarCount", 0)
                        _tset(c, "CelestialBodiesShown", false)
                    end
                end
                pcall(function()
                    SoundService.AmbientReverb = E_NOREVRB
                    SoundService:SetListener(E_LISTCAM)
                end)
                pcall(function()
                    local rs = settings().Rendering
                    rs.QualityLevel        = E_LVL1
                    rs.MeshPartDetailLevel = E_MESH1
                    rs.EditQualityLevel    = E_LVL1
                end)
                pcall(function()
                    local ugs = UserSettings():GetService("UserGameSettings")
                    ugs.SavedQualityLevel    = E_SAVEDQ1
                    ugs.GraphicsQualityLevel = 1
                end)
                pcall(function()
                    local cam = workspace.CurrentCamera
                    if cam then cam.FieldOfView = 70 end
                end)
                _pushCoreGuiHide(Enum.CoreGuiType.PlayerList)
                _pushCoreGuiHide(Enum.CoreGuiType.EmotesMenu)
            end
            local function _liteRunScan(myGen)
                local myToken         = _potatoLite.scanToken + 1
                _potatoLite.scanToken = myToken
                _potatoLite.processed = setmetatable({}, { __mode = "k" })
                _potatoLite.scanThread = task.spawn(function()
                    local stack = { workspace }
                    local sn    = 1
                    while sn > 0 do
                        if not _potatoLite.enabled or _potatoLite.gen ~= myGen then break end
                        if _potatoLite.scanToken ~= myToken then break end
                        local t0 = os.clock()
                        repeat
                            local node = stack[sn]
                            stack[sn] = nil
                            sn -= 1
                            if node then
                                local ok, kids = pcall(node.GetChildren, node)
                                if ok and kids then
                                    for k = 1, #kids do
                                        sn += 1
                                        stack[sn] = kids[k]
                                    end
                                end
                                _liteOptimizeObj(node)
                            end
                        until sn == 0 or (os.clock() - t0) >= C.WALK_BUDGET
                        RunService.Heartbeat:Wait()
                    end
                    _potatoLite.scanThread = nil
                    if not _potatoLite.enabled or _potatoLite.gen ~= myGen then return end
                    if _potatoLite.scanToken ~= myToken then return end
                    for _, plr in ipairs(Players:GetPlayers()) do
                        if plr.Character then task.defer(_liteOptimizeChar, plr.Character) end
                    end
                end)
            end
            PerformanceSection:AddToggle({
                Title    = "FPS Booster Lite (Scan Loop)",
                Default  = false,
                Callback = function(on)
                    _potatoLite.enabled = on
                    _potatoLite.gen     = _potatoLite.gen + 1
                    _liteCleanup()
                    if not on then
                        _popCoreGuiHide(Enum.CoreGuiType.PlayerList)
                        _popCoreGuiHide(Enum.CoreGuiType.EmotesMenu)
                        Library:MakeNotify({
                            Title       = "FPS Booster Lite",
                            Description = "Dimatikan. Relog untuk kembalikan grafik.",
                            Delay       = 3,
                        })
                        return
                    end
                    local myGen = _potatoLite.gen
                    _liteApplyWorld()
                    _potatoLite.descConn = workspace.DescendantAdded:Connect(function(obj)
                        if not _potatoLite.enabled or _potato.enabled then return end
                        local cn = obj.ClassName
                        if C.DESTROY_ALWAYS[cn] then
                            pcall(function() obj:Destroy() end)
                            return
                        end
                        if not C.PART_CLASSES[cn] then return end
                        local qn = _potatoLite.qn
                        if qn >= C.QUEUE_CAP then return end
                        qn += 1
                        _potatoLite.qn        = qn
                        _potatoLite.queue[qn] = obj
                    end)
                    _potatoLite.drainConn = RunService.Heartbeat:Connect(function()
                        if not _potatoLite.enabled or _potato.enabled then return end
                        if _potatoLite.qn == 0 then return end
                        pcall(_liteDrain)
                    end)
                    _potatoLite.loopThread = task.spawn(function()
                        task.wait(1)
                        while _potatoLite.enabled and _potatoLite.gen == myGen do
                            if not _potato.enabled then
                                pcall(_liteApplyWorld)
                                _liteRunScan(myGen)
                            end
                            task.wait(600)
                        end
                        _potatoLite.loopThread = nil
                    end)
                    local function watchPlayer(plr)
                        if _potatoLite.playerConns[plr] then return end
                        _potatoLite.playerConns[plr] = plr.CharacterAdded:Connect(function(char)
                            if not _potatoLite.enabled or _potato.enabled then return end
                            task.delay(0.2, function()
                                if _potatoLite.enabled and not _potato.enabled then
                                    _liteOptimizeChar(char)
                                end
                            end)
                        end)
                        if plr.Character and not _potato.enabled then
                            task.defer(_liteOptimizeChar, plr.Character)
                        end
                    end
                    for _, plr in ipairs(Players:GetPlayers()) do watchPlayer(plr) end
                    local conns = _potatoLite.conns
                    conns[#conns + 1] = Players.PlayerAdded:Connect(function(plr)
                        if not _potatoLite.enabled then return end
                        watchPlayer(plr)
                    end)
                    conns[#conns + 1] = Players.PlayerRemoving:Connect(function(plr)
                        local c = _potatoLite.playerConns[plr]
                        if c then
                            pcall(function() c:Disconnect() end)
                            _potatoLite.playerConns[plr] = nil
                        end
                    end)
                    local msg = _potato.enabled
                        and "Aktif! (Potato Mode aktif, scan tetap jalan.)"
                        or  "Aktif! Grafik diringankan."
                    Library:MakeNotify({ Title = "FPS Booster Lite", Description = msg, Delay = 3 })
                end,
            })
        end
        local BRIGHT_LIGHTING = {
            ClockTime               = 14,
            Brightness              = 2,
            GlobalShadows           = false,
            OutdoorAmbient          = Color3.new(1, 1, 1),
            Ambient                 = Color3.new(1, 1, 1),
            FogEnd                  = 9e9,
            ExposureCompensation    = 1,
            EnvironmentDiffuseScale = 1,
        }
        local BRIGHT_ATMOSPHERE = { Density = 0, Haze = 0, Glare = 0 }
        local function _brightWrite(obj, vals)
            if not obj or not vals then return end
            for k, v in pairs(vals) do pcall(function() obj[k] = v end) end
        end
        local function _brightRead(obj, vals)
            if not obj then return nil end
            local out = {}
            for k in pairs(vals) do pcall(function() out[k] = obj[k] end) end
            return out
        end
        PerformanceSection:AddToggle({
            Title    = "Always Bright",
            Default  = false,
            Callback = function(on)
                if _brightState.enabled == on then return end
                _brightState.enabled = on
                for _, c in ipairs(_brightState.conns) do pcall(function() c:Disconnect() end) end
                _brightState.conns = {}
                local L = game:GetService("Lighting")
                if not on then
                    _brightWrite(L, _brightState.originalVals)
                    _brightWrite(L:FindFirstChildOfClass("Atmosphere"), _brightState.originalAtmos)
                    _brightState.originalVals, _brightState.originalAtmos = nil, nil
                    Library:MakeNotify({ Title = "Always Bright", Description = "Dimatikan, lighting dikembalikan.", Delay = 2 })
                    return
                end
                _brightState.originalVals  = _brightRead(L, BRIGHT_LIGHTING)
                _brightState.originalAtmos = _brightRead(L:FindFirstChildOfClass("Atmosphere"), BRIGHT_ATMOSPHERE)
                local function applyBright()
                    _brightWrite(L, BRIGHT_LIGHTING)
                    _brightWrite(L:FindFirstChildOfClass("Atmosphere"), BRIGHT_ATMOSPHERE)
                end
                applyBright()
                for prop in pairs(BRIGHT_LIGHTING) do
                    table.insert(_brightState.conns, L:GetPropertyChangedSignal(prop):Connect(function()
                        if _brightState.enabled then applyBright() end
                    end))
                end
                Library:MakeNotify({ Title = "Always Bright", Description = "Aktif! Lighting selalu terang.", Delay = 2 })
            end,
        })
        local _disableRender = { enabled = false, charConn = nil, color = "Putih", gui = nil }
        local function _applyRenderBackdrop()
            if _disableRender.gui then
                pcall(function() _disableRender.gui:Destroy() end)
                _disableRender.gui = nil
            end
            if not _disableRender.enabled or _disableRender.color ~= "Hitam" then return end
            pcall(function()
                local gui = Instance.new("ScreenGui")
                gui.Name           = "LynxRenderBackdrop"
                gui.ResetOnSpawn   = false
                gui.IgnoreGuiInset = true
                gui.DisplayOrder   = -999999
                local frame = Instance.new("Frame")
                frame.Size             = UDim2.fromScale(1, 1)
                frame.BackgroundColor3 = Color3.new(0, 0, 0)
                frame.BorderSizePixel  = 0
                frame.Parent           = gui
                gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
                _disableRender.gui = gui
            end)
        end
        local function _set3dRendering(state)
            if pcall(function() RunService:Set3dRenderingEnabled(state) end) then return end
            pcall(function()
                local cam = workspace.CurrentCamera
                if cam then
                    cam.CameraType = state and Enum.CameraType.Custom or Enum.CameraType.Scriptable
                end
            end)
        end
        PerformanceSection:AddDropdown({
            Title    = "Warna Layar (Disable 3D)",
            Options  = { "Putih", "Hitam" },
            Default  = "Putih",
            Callback = function(v)
                _disableRender.color = v
                _applyRenderBackdrop()
            end,
        })
        PerformanceSection:AddToggle({
            Title    = "Disable 3D Rendering",
            Default  = false,
            Callback = function(on)
                _disableRender.enabled = on
                if _disableRender.charConn then
                    _disableRender.charConn:Disconnect()
                    _disableRender.charConn = nil
                end
                _applyRenderBackdrop()
                _set3dRendering(not on)
                if on then
                    _disableRender.charConn = LocalPlayer.CharacterAdded:Connect(function()
                        task.wait(0.3)
                        if _disableRender.enabled then _set3dRendering(false) end
                    end)
                end
                Library:MakeNotify({
                    Title       = "Disable Rendering",
                    Description = on and "3D Rendering dimatikan." or "3D Rendering dinyalakan kembali.",
                    Delay       = 3,
                })
            end,
        })
        PerformanceSection:AddToggle({
            Title    = "Disable Weather VFX",
            Default  = false,
            Callback = function(on)
                if not on then return end
                pcall(function()
                    local data = getCachedReplionData()
                    if data and data:Get({ "Settings", "Weather VFX" }) == false then return end
                    local remote = NetEvents.RE_ChangeSetting
                    if remote then remote:FireServer("Weather VFX", false) end
                end)
            end,
        })
        local _hideGui = {
            enabled    = false,
            savedState = setmetatable({}, { __mode = "k" }),
            conns      = {},
        }
        local KEEP_GUI = {
            ["LynxPanelMonitor"]  = true,
            ["Text Notifications"] = true,
            ["Small Notification"] = true,
        }
        local function _hideOneGui(gui)
            if KEEP_GUI[gui.Name] then return end
            if not (gui:IsA("ScreenGui") or gui:IsA("BillboardGui") or gui:IsA("SurfaceGui")) then return end
            if _hideGui.savedState[gui] == nil then _hideGui.savedState[gui] = gui.Enabled end
            gui.Enabled = false
            table.insert(_hideGui.conns, gui:GetPropertyChangedSignal("Enabled"):Connect(function()
                if _hideGui.enabled and gui.Enabled then pcall(function() gui.Enabled = false end) end
            end))
        end
        PerformanceSection:AddToggle({
            Title    = "Hide All GUI",
            Default  = false,
            Callback = function(on)
                if _hideGui.enabled == on then return end
                _hideGui.enabled = on
                for _, c in ipairs(_hideGui.conns) do pcall(function() c:Disconnect() end) end
                _hideGui.conns = {}
                if not on then
                    for gui, state in pairs(_hideGui.savedState) do
                        pcall(function() gui.Enabled = state end)
                    end
                    _hideGui.savedState = setmetatable({}, { __mode = "k" })
                    Library:MakeNotify({ Title = "Hide GUI", Description = "GUI dikembalikan.", Delay = 2 })
                    return
                end
                local pgui = LocalPlayer.PlayerGui
                for _, gui in ipairs(pgui:GetChildren()) do pcall(_hideOneGui, gui) end
                table.insert(_hideGui.conns, pgui.ChildAdded:Connect(function(gui)
                    task.wait(0.05)
                    if _hideGui.enabled then pcall(_hideOneGui, gui) end
                end))
                Library:MakeNotify({
                    Title       = "Hide GUI",
                    Description = "GUI disembunyikan. Notifikasi game tetap ditampilkan.",
                    Delay       = 2,
                })
            end,
        })
        local UNCAPPED = 9999
        local _unlockFPS = { enabled = false, cap = 240, origExec = nil, origEngine = nil }
        local function _capLabel()
            return _unlockFPS.cap == 0 and "Unlimited" or (_unlockFPS.cap .. " FPS")
        end
        local function _gameSettings()
            local ok, ugs = pcall(function() return UserSettings():GetService("UserGameSettings") end)
            if not ok or not ugs then return nil end
            if not pcall(function() return ugs.FramerateCap end) then return nil end
            return ugs
        end
        local function _setEngineCap(value)
            local ugs = _gameSettings()
            if not ugs then return false end
            return (pcall(function() ugs.FramerateCap = value end))
        end
        local function _applyFPSCap()
            if not _unlockFPS.enabled then return end
            local cap = _unlockFPS.cap
            if setfpscap then pcall(setfpscap, cap) end
            _setEngineCap(cap > 0 and cap or UNCAPPED)
        end
        PerformanceSection:AddToggle({
            Title    = "Unlock FPS",
            Default  = false,
            Callback = function(on)
                _unlockFPS.enabled = on
                local ugs = _gameSettings()
                if not setfpscap and not ugs then
                    if on then
                        Library:MakeNotify({ Title = "Unlock FPS", Description = "Executor kamu tidak punya setfpscap() dan FramerateCap juga tidak bisa diubah.", Delay = 4 })
                    end
                    return
                end
                if not on then
                    if setfpscap and _unlockFPS.origExec then pcall(setfpscap, _unlockFPS.origExec) end
                    if _unlockFPS.origEngine then _setEngineCap(_unlockFPS.origEngine) end
                    _unlockFPS.origExec, _unlockFPS.origEngine = nil, nil
                    return
                end
                _unlockFPS.origExec   = getfpscap and getfpscap() or nil
                _unlockFPS.origEngine = ugs and ugs.FramerateCap or nil
                _applyFPSCap()
                Library:MakeNotify({
                    Title       = "Unlock FPS",
                    Description = "FPS Cap diset ke " .. _capLabel()
                        .. (setfpscap and "" or "\nPakai FramerateCap bawaan game (mode HP)."),
                    Delay       = 3,
                })
            end,
        })
        PerformanceSection:AddDropdown({
            Title    = "FPS Cap",
            Options  = { "60", "75", "90", "120", "144", "165", "180", "200", "240", "300", "360", "480", "720", "1000", "Unlimited" },
            Default  = "240",
            Callback = function(selected)
                _unlockFPS.cap = tonumber(selected) or 0
                _applyFPSCap()
                if _unlockFPS.enabled then
                    Library:MakeNotify({ Title = "FPS Cap", Description = "FPS Cap diubah ke " .. _capLabel() .. ".", Delay = 2 })
                end
            end,
        })
        local _invLagFix = { enabled = false }
        local function setAbilityRefreshGate(shared, on)
            local gate = shared.ability
            if not on then
                if gate then
                    if gate.handler._fn == gate.wrapper then gate.handler._fn = gate.orig end
                    if gate.conn then pcall(function() gate.conn:Disconnect() end) end
                    shared.ability = nil
                end
                return true
            end
            if gate and gate.handler._fn == gate.wrapper then return true end
            local data = getCachedReplionData()
            local node = data and data._signals and data._signals._containers
            node = node and node.onChange and node.onChange.Inventory
            node = node and node.Items and node.Items.__signal
            local h = node and node._handlerListHead
            while h do
                local ok, src = pcall(debug.info, h._fn, "s")
                if ok and type(src) == "string" and src:find("AbilityUIController$") then break end
                h = h._next
            end
            if not h then return false end
            gate = { handler = h, orig = h._fn, dirty = false }
            gate.wrapper = function(...)
                local gui = LocalPlayer.PlayerGui:FindFirstChild("!!!! AbilityUI")
                if not gui or gui.Enabled then return gate.orig(...) end
                gate.dirty = true
                if gate.connGui ~= gui then
                    if gate.conn then pcall(function() gate.conn:Disconnect() end) end
                    gate.connGui = gui
                    gate.conn = gui:GetPropertyChangedSignal("Enabled"):Connect(function()
                        if gui.Enabled and gate.dirty then
                            gate.dirty = false
                            task.defer(gate.orig)
                        end
                    end)
                end
                return
            end
            h._fn = gate.wrapper
            shared.ability = gate
            return true
        end
        PerformanceSection:AddToggle({
            Title    = "Enhanced Lag Fix",
            Default  = false,
            Callback = function(on)
                if _invLagFix.enabled == on then return end
                local IU = nil
                pcall(function() IU = cachedRequire(ReplicatedStorage.Shared.ItemUtility) end)
                if type(IU) ~= "table" or type(IU.GetItemData) ~= "function" then
                    if on then
                        Library:MakeNotify({ Title = "Enhanced Lag Fix", Description = "ItemUtility tidak ditemukan.", Delay = 3 })
                    end
                    return
                end
                local shared = _G.__LynxInvLagFix
                if not shared then
                    local orig, cache = IU.GetItemData, {}
                    shared = { orig = orig }
                    shared.patched = function(self, id)
                        if type(id) == "number" then
                            local entry = cache[id]
                            if entry and entry.Data and entry.Data.Id == id then return entry end
                            entry = orig(self, id)
                            if entry then cache[id] = entry end
                            return entry
                        end
                        return orig(self, id)
                    end
                    _G.__LynxInvLagFix = shared
                end
                _invLagFix.enabled = on
                if on then
                    IU.GetItemData = shared.patched
                elseif IU.GetItemData == shared.patched then
                    IU.GetItemData = shared.orig
                end
                local abilityOk = false
                pcall(function() abilityOk = setAbilityRefreshGate(shared, on) end)
                local desc
                if not on then
                    desc = "Dimatikan, fungsi game dikembalikan."
                elseif abilityOk then
                    desc = "Aktif! Cache data item + refresh UI Ability dilewati saat tertutup."
                else
                    desc = "Aktif! Cache data item (hook UI Ability tidak ditemukan)."
                end
                Library:MakeNotify({ Title = "Enhanced Lag Fix", Description = desc, Delay = 2 })
            end,
        })
    end
    do
        local HideStatsSection = MainTab:AddSection("Hide Stats")
        local PREMIUM_CHAR = ""
        local VERIFY_CHAR  = ""
        local _hideStats = {
            enabled             = false,
            premiumLogo         = false,
            verifyLogo          = false,
            fakeName            = "LynX",
            fakeLevel           = "501",
            charConn            = nil,
            sysMsgHooked        = false,
            origSysMsg          = nil,
            otherFakeNames      = setmetatable({}, { __mode = "k" }),
            otherState          = setmetatable({}, { __mode = "k" }),
            playerAddedConn     = nil,
            playerRemovingConn  = nil,
        }
        local _localState = {
            origTexts = {},
            textConns = setmetatable({}, { __mode = "k" }),
            descConn  = nil,
        }
        local function _getBuiltName()
            local name = _hideStats.fakeName
            if _hideStats.premiumLogo then name = name .. PREMIUM_CHAR end
            if _hideStats.verifyLogo  then name = name .. VERIFY_CHAR  end
            return name
        end
        local function _escapePat(s)
            return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%1"))
        end
        local function _fakeNameForPlayer(player)
            if player == LocalPlayer then return _getBuiltName() end
            local cached = _hideStats.otherFakeNames[player]
            if cached then return cached end
            local fake = "Player" .. tostring(1000 + (player.UserId % 9000))
            _hideStats.otherFakeNames[player] = fake
            return fake
        end
        local function _hookSystemMessage()
            if _hideStats.sysMsgHooked then return end
            pcall(function()
                for _, obj in ipairs(game:GetService("ReplicatedStorage"):GetDescendants()) do
                    if obj:IsA("ModuleScript") and obj.Name == "SystemMessage" then
                        local sysMsg = require(obj)
                        if sysMsg and sysMsg._displaySystemMessage then
                            _hideStats.origSysMsg = sysMsg._displaySystemMessage
                            sysMsg._displaySystemMessage = function(self, message, ...)
                                if _hideStats.enabled and type(message) == "string" then
                                    for _, p in ipairs(Players:GetPlayers()) do
                                        local fake = _fakeNameForPlayer(p)
                                        for _, n in ipairs({ p.Name, p.DisplayName }) do
                                            if type(n) == "string" and #n > 2 then
                                                message = string.gsub(message, _escapePat(n), fake)
                                            end
                                        end
                                    end
                                end
                                return _hideStats.origSysMsg(self, message, ...)
                            end
                            _hideStats.sysMsgHooked = true
                        end
                        break
                    end
                end
            end)
        end
        local function _unhookSystemMessage()
            if not _hideStats.sysMsgHooked then return end
            pcall(function()
                for _, obj in ipairs(game:GetService("ReplicatedStorage"):GetDescendants()) do
                    if obj:IsA("ModuleScript") and obj.Name == "SystemMessage" then
                        local sysMsg = require(obj)
                        if sysMsg and _hideStats.origSysMsg then
                            sysMsg._displaySystemMessage = _hideStats.origSysMsg
                        end
                        break
                    end
                end
            end)
            _hideStats.sysMsgHooked = false
            _hideStats.origSysMsg = nil
        end
        local function _findOverhead(char)
            if not char then return nil end
            for _, partName in ipairs({ "Head", "HumanoidRootPart" }) do
                local part = char:FindFirstChild(partName)
                local overhead = part and part:FindFirstChild("Overhead")
                if overhead then return overhead end
            end
            return nil
        end
        local function _waitOverhead(char)
            local deadline = os.clock() + 10
            repeat
                local overhead = _findOverhead(char)
                if overhead then return overhead end
                task.wait(0.25)
            until os.clock() > deadline or not char.Parent
            return nil
        end
        local function _getOverheadFor(player)
            return _findOverhead(player.Character)
        end
        local function _applyLabelGeneric(obj, state, fakeNameFn, maskLevel)
            if not obj:IsA("TextLabel") then return end
            local path = obj:GetFullName()
            if not state.origTexts[path] then
                state.origTexts[path] = obj.Text
            end
            local orig = state.origTexts[path]
            if not orig or orig == "" then return end
            if obj.Name == "Header" then
                obj.Text = fakeNameFn()
            elseif maskLevel and string.find(string.lower(orig), "lvl") then
                obj.Text = string.gsub(orig, "[%d,]+", _hideStats.fakeLevel)
            end
        end
        local function _armLabelGeneric(obj, state, fakeNameFn, maskLevel)
            if not obj:IsA("TextLabel") then return end
            _applyLabelGeneric(obj, state, fakeNameFn, maskLevel)
            if state.textConns[obj] then return end
            state.textConns[obj] = obj:GetPropertyChangedSignal("Text"):Connect(function()
                if not _hideStats.enabled then return end
                local path    = obj:GetFullName()
                local current = obj.Text
                local fake    = fakeNameFn()
                if current ~= fake and not (maskLevel and string.find(current, _hideStats.fakeLevel)) then
                    state.origTexts[path] = current
                end
                _applyLabelGeneric(obj, state, fakeNameFn, maskLevel)
            end)
        end
        local function _watchOverheadGeneric(overhead, state, fakeNameFn, maskLevel)
            for _, conn in pairs(state.textConns) do pcall(function() conn:Disconnect() end) end
            state.textConns = setmetatable({}, { __mode = "k" })
            if state.descConn then
                pcall(function() state.descConn:Disconnect() end)
                state.descConn = nil
            end
            if not overhead then return end
            for _, obj in ipairs(overhead:GetDescendants()) do
                _armLabelGeneric(obj, state, fakeNameFn, maskLevel)
            end
            state.descConn = overhead.DescendantAdded:Connect(function(obj)
                task.defer(function()
                    if _hideStats.enabled and obj and obj.Parent then
                        _armLabelGeneric(obj, state, fakeNameFn, maskLevel)
                    end
                end)
            end)
        end
        local function _watchOverhead()
            if not _hideStats.enabled then return end
            _watchOverheadGeneric(_getOverheadFor(LocalPlayer), _localState, _getBuiltName, true)
        end
        local function _restoreOverhead()
            for path, origText in pairs(_localState.origTexts) do
                pcall(function()
                    local obj = game
                    for part in string.gmatch(path, "[^.]+") do
                        obj = obj and obj:FindFirstChild(part)
                    end
                    if obj and obj:IsA("TextLabel") then
                        obj.Text = origText
                    end
                end)
            end
            _localState.origTexts = {}
            for _, conn in pairs(_localState.textConns) do pcall(function() conn:Disconnect() end) end
            _localState.textConns = setmetatable({}, { __mode = "k" })
            if _localState.descConn then
                pcall(function() _localState.descConn:Disconnect() end)
                _localState.descConn = nil
            end
        end
        local function _stopWatchingPlayer(player)
            local state = _hideStats.otherState[player]
            if not state then return end
            for _, conn in pairs(state.textConns) do pcall(function() conn:Disconnect() end) end
            if state.descConn then pcall(function() state.descConn:Disconnect() end) end
            if state.charConn then pcall(function() state.charConn:Disconnect() end) end
            _hideStats.otherState[player] = nil
        end
        local function _watchOtherPlayer(player)
            if not _hideStats.enabled or player == LocalPlayer then return end
            local state = _hideStats.otherState[player]
            if not state then
                state = { origTexts = {}, textConns = setmetatable({}, { __mode = "k" }), descConn = nil, charConn = nil }
                _hideStats.otherState[player] = state
            end
            local fakeNameFn = function() return _fakeNameForPlayer(player) end
            if state.charConn then pcall(function() state.charConn:Disconnect() end) end
            state.charConn = player.CharacterAdded:Connect(function(char)
                if not _hideStats.enabled then return end
                state.origTexts = {}
                local overhead = _waitOverhead(char)
                if overhead and _hideStats.enabled then
                    _watchOverheadGeneric(overhead, state, fakeNameFn, false)
                end
            end)
            _watchOverheadGeneric(_getOverheadFor(player), state, fakeNameFn, false)
        end
        local function _watchAllOtherPlayers()
            for _, p in ipairs(Players:GetPlayers()) do
                _watchOtherPlayer(p)
            end
        end
        local function _stopWatchingAllOthers()
            for player in pairs(_hideStats.otherState) do
                _stopWatchingPlayer(player)
            end
        end
        local function _startPlayerTracking()
            _hideStats.playerAddedConn = Players.PlayerAdded:Connect(function(p)
                if _hideStats.enabled then _watchOtherPlayer(p) end
            end)
            _hideStats.playerRemovingConn = Players.PlayerRemoving:Connect(function(p)
                _stopWatchingPlayer(p)
                _hideStats.otherFakeNames[p] = nil
            end)
        end
        local function _stopPlayerTracking()
            if _hideStats.playerAddedConn then
                _hideStats.playerAddedConn:Disconnect()
                _hideStats.playerAddedConn = nil
            end
            if _hideStats.playerRemovingConn then
                _hideStats.playerRemovingConn:Disconnect()
                _hideStats.playerRemovingConn = nil
            end
        end
        local _chatHide = { conn = nil, playerConns = {}, nameMap = {}, sortedNames = {}, textConns = setmetatable({}, { __mode = "k" }) }
        local function _buildChatNames()
            local map, seen, list = {}, {}, {}
            for _, p in ipairs(Players:GetPlayers()) do
                local fake = _fakeNameForPlayer(p)
                for _, n in ipairs({ p.Name, p.DisplayName }) do
                    if type(n) == "string" and #n > 2 and not seen[n] then
                        seen[n] = true
                        map[n]  = fake
                        list[#list + 1] = n
                    end
                end
            end
            table.sort(list, function(a, b) return #a > #b end)
            _chatHide.nameMap     = map
            _chatHide.sortedNames = list
        end
        local _maskChatLabel
        _maskChatLabel = function(d)
            if not (d:IsA("TextLabel") or d:IsA("TextButton")) then return end
            local t = d.Text
            if type(t) ~= "string" or #t == 0 then return end
            local out = t
            for _, n in ipairs(_chatHide.sortedNames) do
                out = out:gsub(_escapePat(n), _chatHide.nameMap[n])
            end
            if out ~= t then d.Text = out end
            if not _chatHide.textConns[d] then
                _chatHide.textConns[d] = d:GetPropertyChangedSignal("Text"):Connect(function()
                    if not _hideStats.enabled then return end
                    _maskChatLabel(d)
                end)
            end
        end
        local function _stopChatMask()
            if _chatHide.conn then
                _chatHide.conn:Disconnect()
                _chatHide.conn = nil
            end
            for _, c in ipairs(_chatHide.playerConns) do
                pcall(function() c:Disconnect() end)
            end
            _chatHide.playerConns = {}
            for obj, c in pairs(_chatHide.textConns) do
                pcall(function() c:Disconnect() end)
                _chatHide.textConns[obj] = nil
            end
        end
        local function _startChatMask()
            if not _hideStats.enabled then return end
            _stopChatMask()
            _buildChatNames()
            local ec = game:GetService("CoreGui"):FindFirstChild("ExperienceChat")
            if not ec then return end
            for _, d in ipairs(ec:GetDescendants()) do pcall(_maskChatLabel, d) end
            _chatHide.conn = ec.DescendantAdded:Connect(function(d)
                if not _hideStats.enabled then return end
                if d:IsA("TextLabel") or d:IsA("TextButton") then
                    task.defer(function()
                        if _hideStats.enabled then pcall(_maskChatLabel, d) end
                    end)
                end
            end)
            local pa = Players.PlayerAdded:Connect(function() _buildChatNames() end)
            local pr = Players.PlayerRemoving:Connect(function() _buildChatNames() end)
            table.insert(_chatHide.playerConns, pa)
            table.insert(_chatHide.playerConns, pr)
        end
        local LEADERBOARD_GUI_NAMES = {
            RarestFish = true, MonthlyCaughtFish = true, GalaxyVariantsCaught = true,
        }
        local _lbHide = { conns = {}, guiWatchConn = nil }
        local function _isUsernameLabel(obj)
            if obj.Name == "DisplayName" or obj.Name == "Username" then return true end
            local t = obj.Text
            return type(t) == "string" and t:find("@[%w_]+") ~= nil
        end
        local function _maskLeaderboardLabel(obj)
            if not obj:IsA("TextLabel") then return end
            if not _isUsernameLabel(obj) then return end
            local t = obj.Text
            if type(t) ~= "string" or t == "" then return end
            local out = t
            out = out:gsub("%S+%s*%(@[%w_]+%)", "Hidden (@Hidden)")
            out = out:gsub("@[%w_]+", "@Hidden")
            if out == t and obj.Name == "DisplayName" then
                out = "Hidden"
            end
            if out ~= t then obj.Text = out end
        end
        local function _watchLeaderboardGui(gui)
            for _, d in ipairs(gui:GetDescendants()) do pcall(_maskLeaderboardLabel, d) end
            table.insert(_lbHide.conns, gui.DescendantAdded:Connect(function(d)
                if not _hideStats.enabled then return end
                task.defer(function()
                    if d and d.Parent then pcall(_maskLeaderboardLabel, d) end
                end)
            end))
        end
        local function _stopLeaderboardMask()
            for _, c in ipairs(_lbHide.conns) do pcall(function() c:Disconnect() end) end
            _lbHide.conns = {}
            if _lbHide.guiWatchConn then
                pcall(function() _lbHide.guiWatchConn:Disconnect() end)
                _lbHide.guiWatchConn = nil
            end
        end
        local function _startLeaderboardMask()
            if not _hideStats.enabled then return end
            _stopLeaderboardMask()
            local pgui = LocalPlayer:FindFirstChild("PlayerGui")
            if not pgui then return end
            for name in pairs(LEADERBOARD_GUI_NAMES) do
                local gui = pgui:FindFirstChild(name)
                if gui then _watchLeaderboardGui(gui) end
            end
            _lbHide.guiWatchConn = pgui.ChildAdded:Connect(function(child)
                if not _hideStats.enabled then return end
                if LEADERBOARD_GUI_NAMES[child.Name] then
                    task.defer(function()
                        if _hideStats.enabled then _watchLeaderboardGui(child) end
                    end)
                end
            end)
        end
        local _plList = { conns = setmetatable({}, { __mode = "k" }), panelConn = nil }
        local function _maskPlayerListLabel(obj)
            if not obj:IsA("TextLabel") then return end
            local nameFrame = obj:FindFirstAncestor("NameFrame")
            if not nameFrame then return end
            local userId, cur = nil, nameFrame.Parent
            while cur do
                local id = cur.Name:match("^PlayerEntry_(%d+)$")
                if id then userId = tonumber(id); break end
                cur = cur.Parent
            end
            if not userId then return end
            local function apply()
                local player = Players:GetPlayerByUserId(userId)
                local fake = player and _fakeNameForPlayer(player)
                    or ("Player" .. tostring(1000 + (userId % 9000)))
                if obj.Text ~= fake then obj.Text = fake end
            end
            apply()
            if not _plList.conns[obj] then
                _plList.conns[obj] = obj:GetPropertyChangedSignal("Text"):Connect(function()
                    if _hideStats.enabled then apply() end
                end)
            end
        end
        local function _stopPlayerListMask()
            for _, conn in pairs(_plList.conns) do pcall(function() conn:Disconnect() end) end
            _plList.conns = setmetatable({}, { __mode = "k" })
            if _plList.panelConn then
                pcall(function() _plList.panelConn:Disconnect() end)
                _plList.panelConn = nil
            end
        end
        local function _startPlayerListMask()
            if not _hideStats.enabled then return end
            _stopPlayerListMask()
            local pl = game:GetService("CoreGui"):FindFirstChild("PlayerList")
            if not pl then return end
            for _, d in ipairs(pl:GetDescendants()) do pcall(_maskPlayerListLabel, d) end
            _plList.panelConn = pl.DescendantAdded:Connect(function(d)
                if not _hideStats.enabled then return end
                task.defer(function()
                    if d and d.Parent then pcall(_maskPlayerListLabel, d) end
                end)
            end)
        end
        local function _cleanupAll()
            _stopChatMask()
            _stopLeaderboardMask()
            _stopPlayerListMask()
            _stopWatchingAllOthers()
            _stopPlayerTracking()
            if _hideStats.charConn then
                _hideStats.charConn:Disconnect()
                _hideStats.charConn = nil
            end
            _restoreOverhead()
            _unhookSystemMessage()
        end
        HideStatsSection:AddToggle({
            Title    = "Enable Hide Stats",
            Default  = false,
            Callback = function(on)
                _hideStats.enabled = on
                if not on then
                    _cleanupAll()
                    return
                end
                _watchOverhead()
                _hookSystemMessage()
                _startChatMask()
                _startLeaderboardMask()
                _startPlayerListMask()
                _watchAllOtherPlayers()
                _startPlayerTracking()
                if _hideStats.charConn then
                    _hideStats.charConn:Disconnect()
                    _hideStats.charConn = nil
                end
                _hideStats.charConn = LocalPlayer.CharacterAdded:Connect(function(char)
                    if not _hideStats.enabled then return end
                    _localState.origTexts = {}
                    local overhead = _waitOverhead(char)
                    if overhead and _hideStats.enabled then
                        _watchOverheadGeneric(overhead, _localState, _getBuiltName, true)
                    end
                end)
            end,
        })
        HideStatsSection:AddToggle({
            Title    = "Enable Premium Logo",
            Default  = false,
            Callback = function(on)
                _hideStats.premiumLogo = on
                if not _hideStats.enabled then return end
                _watchOverhead()
            end,
        })
        HideStatsSection:AddToggle({
            Title    = "Enable Verification Logo",
            Default  = false,
            Callback = function(on)
                _hideStats.verifyLogo = on
                if not _hideStats.enabled then return end
                _watchOverhead()
            end,
        })
        HideStatsSection:AddInput({
            Title    = "Fake Name",
            Default  = "LynX",
            Callback = function(value)
                _hideStats.fakeName = value or "LynX"
                if not _hideStats.enabled then return end
                _watchOverhead()
            end,
        })
        HideStatsSection:AddInput({
            Title    = "Fake Level",
            Default  = "501",
            Callback = function(value)
                _hideStats.fakeLevel = tostring(value or "501")
                if not _hideStats.enabled then return end
                _watchOverhead()
            end,
        })
    end
end
-- ---- Black Market: Auto Buy (same as fishit-Premium.lua) + Auto Server Hop -------------------------------------------
-- The stock is per server (other players buy from it too): once nothing chosen is left here, Auto Server Hop goes to
-- another public server. The chosen items and both toggles are kept in STATE_FILE, so the script queued for the new
-- server (HOP_SCRIPT_URL) picks them up and goes on by itself
local BlackMarketTab = MainWindow:AddTab({ Name = "Black Market", Icon = "cart" })
do
    local HttpService     = game:GetService("HttpService")
    local TeleportService = game:GetService("TeleportService")
    local HOP_SCRIPT_URL  = "https://raw.githubusercontent.com/abe11075/Synstrr/refs/heads/main/blackmarket.lua"
    local STATE_FILE      = "LynxGUI_Configs/bm_hop_state.json"
    local VISITED_FILE, VISITED_TTL = "LynxGUI_Configs/bm_hop_visited.json", 7200
    local BUY_DELAY, STUCK_LIMIT, IDLE_WAIT, RETURN_HOLD = 0.3, 8, 5, 0.5
    local function readJSON(path)
        local ok, t = pcall(function()
            if not (isfile and isfile(path)) then return nil end
            return HttpService:JSONDecode(readfile(path))
        end)
        return ok and type(t) == "table" and t or nil
    end
    local function writeJSON(path, t)
        pcall(function()
            if isfolder and makefolder and not isfolder("LynxGUI_Configs") then makefolder("LynxGUI_Configs") end
            writefile(path, HttpService:JSONEncode(t))
        end)
    end
    local saved = readJSON(STATE_FILE) or {}
    local _bm = {
        enabled = false, thread = nil, buying = false,
        snapConn = nil, frozen = nil, homeCF = nil,
        replion = nil, data = nil, coinPath = nil,
    }
    local _hop = { enabled = false, run = 0, failed = false }
    local itemNames, itemByName, selected = {}, {}, {}
    local dropdownRef, buyToggle, hopToggle
    local function saveState()
        writeJSON(STATE_FILE, { selected = selected, autoBuy = _bm.enabled, hop = _hop.enabled })
    end

    -- ---- Auto Buy -----------------------------------------------------------------------------------------------
    local BMSection = BlackMarketTab:AddSection("Auto Buy Black Market", false)
    local statusParagraph = BMSection:AddParagraph({ Title = "Status", Content = "Idle" })
    local function notify(desc, delay)
        Library:MakeNotify({ Title = "Auto Buy BM", Description = desc, Delay = delay or 2 })
    end
    local function setStatus(content)
        pcall(function() statusParagraph:SetContent(content) end)
    end
    local function config()
        return cachedRequire(ReplicatedStorage.Shared.BlackMarketConfig)
    end
    local function loadItems()
        table.clear(itemNames)
        table.clear(itemByName)
        pcall(function()
            for _, item in ipairs(config().GetItems()) do
                local name = item.DisplayName or item.Id
                if name and not itemByName[name] then
                    itemByName[name] = item
                    table.insert(itemNames, name)
                end
            end
        end)
        return #itemNames
    end
    loadItems()
    for _, name in ipairs(type(saved.selected) == "table" and saved.selected or {}) do
        if itemByName[name] then table.insert(selected, name) end
    end
    local function ensureReplion()
        if _bm.replion and _bm.data and _bm.coinPath then return true end
        pcall(function()
            local Replion  = cachedRequire(ReplicatedStorage.Packages.Replion)
            local Currency = cachedRequire(ReplicatedStorage.Modules.CurrencyUtility)
            _bm.replion  = Replion.Client:WaitReplion(config().ChannelName)
            _bm.data     = Replion.Client:WaitReplion("Data")
            _bm.coinPath = Currency:GetCurrency("Coins").Path
        end)
        return _bm.replion ~= nil and _bm.data ~= nil
    end
    local function getStock(itemId)
        if not _bm.replion then return 0 end
        local ok, items = pcall(function() return _bm.replion:Get("Items") end)
        if not ok or type(items) ~= "table" then return 0 end
        local entry = items[itemId]
        return (entry and entry.Stock) or 0
    end
    local function canAfford(item)
        if not item or not item.Price then return true end
        if not (_bm.data and _bm.coinPath) then return true end
        local ok, coins = pcall(function() return _bm.data:Get(_bm.coinPath) end)
        if not ok or type(coins) ~= "number" then return true end
        return coins >= item.Price
    end
    local function alreadyOwned(item)
        if not (item and item.SingleCopy and _bm.data) then return false end
        local reward = item.RewardInfo
        if not reward or reward.Type == "Currency" then return false end
        local ok, owned = pcall(function()
            local ItemUtility       = cachedRequire(ReplicatedStorage.Shared.ItemUtility)
            local InventoryMapping  = cachedRequire(ReplicatedStorage.Shared.InventoryMapping)
            local itemData = ItemUtility.GetItemDataFromItemType(reward.Type, reward.Identifier)
            if not itemData then return false end
            local inventory = _bm.data:Get("Inventory")
            local bucket = inventory and inventory[InventoryMapping[itemData.Data.Type] or "Items"]
            for _, entry in ipairs(bucket or {}) do
                if entry.Id == itemData.Data.Id then return true end
            end
            return false
        end)
        return ok and owned
    end
    local function findDealer()
        local cfg = config()
        local ok, container = pcall(function()
            return workspace[cfg.WorldSetupFolderName][cfg.MapsFolderName][cfg.DealerContainerName]
        end)
        if not ok or not container then return nil end
        local char = LocalPlayer.Character
        local hrp  = char and char:FindFirstChild("HumanoidRootPart")
        local best, bestDist
        for _, part in ipairs(container:GetChildren()) do
            if part:IsA("BasePart") and part.Name == cfg.DealerName then
                local dist = hrp and (part.Position - hrp.Position).Magnitude or 0
                if not best or dist < bestDist then best, bestDist = part, dist end
            end
        end
        return best
    end
    local function pinTo(hrp, cf)
        if not (hrp and hrp.Parent and cf) then return end
        hrp.CFrame                  = cf
        hrp.AssemblyLinearVelocity  = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end
    local function freezeChar(targetCF)
        if _bm.frozen then return end
        local char = LocalPlayer.Character
        local hum  = char and char:FindFirstChildOfClass("Humanoid")
        local hrp  = char and char:FindFirstChild("HumanoidRootPart")
        if hum then
            _bm.frozen = { hum = hum, walk = hum.WalkSpeed, jump = hum.JumpPower }
            pcall(function()
                hum.WalkSpeed, hum.JumpPower = 0, 0
                hum:ChangeState(Enum.HumanoidStateType.Physics)
            end)
        end
        pcall(pinTo, hrp, targetCF)
        if _bm.snapConn then pcall(function() _bm.snapConn:Disconnect() end) end
        _bm.snapConn = RunService.Heartbeat:Connect(function()
            pcall(pinTo, hrp, targetCF)
        end)
    end
    local function unfreezeChar(returnCF)
        if _bm.snapConn then
            pcall(function() _bm.snapConn:Disconnect() end)
            _bm.snapConn = nil
        end
        local frozen = _bm.frozen
        _bm.frozen = nil
        if frozen and frozen.hum and frozen.hum.Parent then
            pcall(function()
                frozen.hum.WalkSpeed = frozen.walk
                frozen.hum.JumpPower = frozen.jump
                frozen.hum:ChangeState(Enum.HumanoidStateType.GettingUp)
            end)
        end
        if not returnCF then return end
        local char = LocalPlayer.Character
        local hrp  = char and char:FindFirstChild("HumanoidRootPart")
        local deadline = os.clock() + RETURN_HOLD
        while hrp and os.clock() < deadline do
            pcall(pinTo, hrp, returnCF)
            RunService.Heartbeat:Wait()
        end
    end
    local function buyOne(name, item)
        local char   = LocalPlayer.Character
        local hrp    = char and char:FindFirstChild("HumanoidRootPart")
        local origCF = hrp and hrp.CFrame or nil
        local dealer = findDealer()
        _bm.buying = true
        _bm.homeCF = origCF
        freezeChar(dealer and (dealer.CFrame * CFrame.new(0, 0, -3)) or origCF)
        task.wait(0.3)
        local bought, stuck = 0, 0
        while _bm.enabled and getStock(item.Id) > 0 do
            if not canAfford(item) then
                stuck += 1
                setStatus(("Coin kurang — timeout %ds..."):format(STUCK_LIMIT - stuck))
                task.wait(1)
                if stuck >= STUCK_LIMIT then break end
                continue
            end
            local ok, result = pcall(function()
                return NetEvents.RF_PurchaseBlackMarketItem:InvokeServer(item.Id)
            end)
            if ok and result and result.Success then
                bought += 1
                stuck = 0
                setStatus(("Dibeli x%d %s — sisa: %d"):format(bought, name, getStock(item.Id)))
                if item.SingleCopy then break end
                task.wait(BUY_DELAY)
            else
                stuck += 1
                setStatus(("Server reject — retry... (%ds)"):format(STUCK_LIMIT - stuck))
                task.wait(1)
                if stuck >= STUCK_LIMIT then break end
            end
        end
        _bm.buying = false
        unfreezeChar(origCF)
        _bm.homeCF = nil
        if bought > 0 then notify(("Dibeli x%d %s!"):format(bought, name), 3) end
        return bought
    end
    local function isBuyable(item)
        return item and not alreadyOwned(item) and getStock(item.Id) > 0 and canAfford(item)
    end
    local function hasAnyBuyable()
        for _, name in ipairs(selected) do
            if isBuyable(itemByName[name]) then return true end
        end
        return false
    end
    local function waitForStock() -- polls instead of Replion OnChange (that needs the game's script context)
        while _bm.enabled and not hasAnyBuyable() do task.wait(2) end
    end
    dropdownRef = BMSection:AddDropdown({
        Title    = "Select Item",
        Multi    = true,
        Options  = itemNames,
        Default  = table.clone(selected),
        NoSave   = true,
        Callback = function(value)
            selected = type(value) == "table" and value or {}
            saveState()
        end,
    })
    BMSection:AddButton({
        Title    = "Refresh Item List",
        Callback = function()
            selected = {}
            saveState()
            local count = loadItems()
            pcall(function() dropdownRef:SetOptions(itemNames) end)
            notify(("List diperbarui: %d item."):format(count))
        end,
    })
    buyToggle = BMSection:AddToggle({
        Title    = "Auto Buy Black Market",
        Default  = false,
        NoSave   = true,
        Callback = function(on)
            _bm.enabled = on
            if _bm.thread then pcall(task.cancel, _bm.thread); _bm.thread = nil end
            if not on then
                _bm.buying = false
                local home = _bm.homeCF
                _bm.homeCF = nil
                task.spawn(function() unfreezeChar(home) end)
                setStatus("Idle")
                saveState()
                notify("Stopped.")
                return
            end
            if #selected == 0 then
                _bm.enabled = false
                setStatus("Pilih item dulu!")
                notify("Pilih item dulu!")
                task.defer(function() pcall(function() buyToggle:SetValue(false) end) end)
                return
            end
            if not ensureReplion() then
                _bm.enabled = false
                setStatus("Gagal konek Replion.")
                notify("Gagal konek Replion, coba lagi.", 3)
                task.defer(function() pcall(function() buyToggle:SetValue(false) end) end)
                return
            end
            saveState()
            notify("Active!")
            _bm.thread = task.spawn(function()
                while _bm.enabled do
                    local anyBuyable = false
                    for _, name in ipairs(selected) do
                        if not _bm.enabled then break end
                        local item = itemByName[name]
                        if item then
                            if alreadyOwned(item) then
                                setStatus(name .. " sudah dimiliki — skip.")
                            elseif getStock(item.Id) <= 0 then
                                setStatus(name .. " — out of stock, skip.")
                            elseif not canAfford(item) then
                                setStatus(name .. " — coin kurang, skip.")
                            else
                                anyBuyable = true
                                setStatus(("Stock: %d — Beli %s..."):format(getStock(item.Id), name))
                                buyOne(name, item)
                                task.wait(0.5)
                            end
                        end
                    end
                    if not _bm.enabled then break end
                    if not anyBuyable and not hasAnyBuyable() then
                        setStatus(_hop.enabled and "Item di server ini habis — Auto Server Hop cari server lain..."
                            or "Semua item out of stock — nunggu restock...")
                        waitForStock()
                    else
                        task.wait(IDLE_WAIT)
                    end
                end
            end)
        end,
    })

    -- ---- Auto Server Hop: nothing chosen left to buy here -> another public server --------------------------------
    local HopSection = BlackMarketTab:AddSection("Auto Server Hop (Black Market)", false)
    local hopStatusPara = HopSection:AddParagraph({ Title = "Status", Content = "Idle" })
    local function setHopStatus(text) pcall(function() hopStatusPara:SetContent(text) end) end
    local function lastRestock()
        local ok, t = pcall(function() return _bm.replion:Get("LastRestock") end)
        return ok and tonumber(t) or 0
    end
    -- a server seen since the last restock (every server restocks at the same time) is skipped
    local function loadVisited()
        local visited, now, since = {}, os.time(), lastRestock()
        for id, at in pairs(readJSON(VISITED_FILE) or {}) do
            if type(at) == "number" and now - at < VISITED_TTL and at >= since then visited[id] = at end
        end
        return visited
    end
    local function httpGet(url)
        local ok, body = pcall(function() return game:HttpGet(url) end)
        if ok and type(body) == "string" and #body > 0 then return body end
        local req = (syn and syn.request) or (http and http.request) or http_request or (fluxus and fluxus.request) or request
        if req then
            local okr, res = pcall(req, { Url = url, Method = "GET" })
            if okr and res and type(res.Body) == "string" then return res.Body end
        end
        return nil
    end
    local function publicServers()
        local servers, cursor = {}, nil
        for _ = 1, 3 do
            local body = httpGet(("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100%s")
                :format(game.PlaceId, cursor and ("&cursor=" .. cursor) or ""))
            local ok, page = pcall(HttpService.JSONDecode, HttpService, body or "")
            if not (ok and type(page) == "table") then break end
            for _, s in ipairs(page.data or {}) do servers[#servers + 1] = s end
            cursor = page.nextPageCursor
            if not cursor or #servers >= 300 then break end
        end
        return servers
    end
    local function queueScript() -- runs this script again on the new server, once the game and the character are in
        local q = (type(getQueueFn) == "function" and getQueueFn())
            or (syn and syn.queue_on_teleport) or queue_on_teleport or (fluxus and fluxus.queue_on_teleport)
        if type(q) ~= "function" then return false end
        -- runs very early on the new server: LocalPlayer can still be nil and HttpGet can fail once, so wait and
        -- retry instead of giving up. A teleport retried a few times may have queued this more than once: run once
        return pcall(q, ([[
local env = getgenv and getgenv() or _G
if env.__lynxBMHopRan then return end
env.__lynxBMHopRan = true
if not game:IsLoaded() then game.Loaded:Wait() end
local Players = game:GetService("Players")
while not Players.LocalPlayer do task.wait(0.1) end
local lp = Players.LocalPlayer
local char = lp.Character or lp.CharacterAdded:Wait()
char:WaitForChild("HumanoidRootPart", 30)
task.wait(2)
local req = (syn and syn.request) or (http and http.request) or http_request or (fluxus and fluxus.request) or request
for attempt = 1, 10 do
    local url = "%s?nocache=" .. tostring(os.time()) .. "&r=" .. tostring(math.random(1, 9999999))
    local ok, src = pcall(function() return game:HttpGet(url, true) end)
    if not (ok and type(src) == "string" and #src > 10) and req then
        local okr, res = pcall(req, { Url = url, Method = "GET" })
        src = okr and res and res.Body
        ok = type(src) == "string" and #src > 10
    end
    if ok and type(src) == "string" and #src > 10 then
        local fn, cerr = loadstring(src)
        if fn then
            local okr, rerr = pcall(fn)
            if not okr then warn("[BM Hop] script error: " .. tostring(rerr)) end
            return
        end
        warn("[BM Hop] compile failed (" .. attempt .. "): " .. tostring(cerr))
    else
        warn("[BM Hop] download failed (" .. attempt .. "), retrying...")
    end
    task.wait(math.min(2 * attempt, 10))
end
warn("[BM Hop] gave up loading the black market script")
]]):format(HOP_SCRIPT_URL))
    end
    local function hopOnce()
        local visited = loadVisited()
        visited[game.JobId] = os.time()
        local candidates = {}
        for _, s in ipairs(publicServers()) do
            if type(s) == "table" and s.id and s.id ~= game.JobId and not visited[s.id]
                and (tonumber(s.playing) or 0) < (tonumber(s.maxPlayers) or 0) - 1 then
                candidates[#candidates + 1] = s
            end
        end
        if #candidates == 0 then writeJSON(VISITED_FILE, visited); return false, "Tidak ada server lain yang masih ada slot" end
        local pick = candidates[math.random(1, #candidates)]
        visited[pick.id] = os.time()
        writeJSON(VISITED_FILE, visited)
        saveState()
        if not queueScript() then return false, "Executor tidak punya queue_on_teleport" end
        local ok, err = pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, pick.id, LocalPlayer) end)
        if not ok then return false, tostring(err) end
        return true, ("%d/%d players"):format(tonumber(pick.playing) or 0, tonumber(pick.maxPlayers) or 0)
    end
    -- "stay" (something can still be bought here / nothing to do) or "hop" (only out-of-stock items are left
    -- that we could pay for: another server may still have them)
    local function hopVerdict()
        if #selected == 0 then return "stay", "Pilih item dulu di Auto Buy Black Market." end
        local wanted, poor, empty = 0, {}, 0
        for _, name in ipairs(selected) do
            local item = itemByName[name]
            if item and not alreadyOwned(item) then
                wanted += 1
                local affordable = canAfford(item)
                if getStock(item.Id) > 0 then
                    if affordable then
                        return "stay", _bm.enabled and ("Masih ada stock " .. name .. " di server ini, Auto Buy sedang beli...")
                            or ("Masih ada stock " .. name .. ". Nyalakan Auto Buy Black Market.")
                    end
                    poor[#poor + 1] = name
                elseif affordable then
                    empty += 1
                else
                    poor[#poor + 1] = name
                end
            end
        end
        if wanted == 0 then return "stay", "Semua item yang dipilih sudah dimiliki." end
        if empty > 0 then return "hop" end
        return "stay", "Coin kurang untuk: " .. table.concat(poor, ", ") .. ". Tidak server hop."
    end
    local function hopLoop(run)
        local t0 = os.clock()
        while _hop.enabled and _hop.run == run do
            if not ensureReplion() then
                setHopStatus("Menunggu data Black Market...")
                task.wait(2)
            elseif _bm.buying then
                setHopStatus("Auto Buy sedang beli, menunggu...")
                task.wait(1)
            else
                local verdict, msg = hopVerdict()
                if verdict ~= "hop" then
                    setHopStatus(msg)
                    task.wait(3)
                elseif os.clock() - t0 < 5 then
                    task.wait(1) -- the server's stock just arrived: give it a moment before leaving
                else
                    setHopStatus("Item habis di server ini. Cari server lain...")
                    _hop.failed = false
                    local ok, info = hopOnce()
                    if ok then
                        setHopStatus("Teleport (" .. tostring(info) .. "), script jalan sendiri di server baru...")
                        -- a refused teleport (full server...) is reported right away: the next server is tried
                        -- then. Still here after 20 s without any report: another server is tried too
                        local t1 = os.clock()
                        repeat task.wait(0.25) until _hop.failed or not (_hop.enabled and _hop.run == run) or os.clock() - t1 > 20
                        if _hop.failed then task.wait(1) end
                    else
                        setHopStatus(tostring(info) .. ". Coba lagi 3 detik...")
                        task.wait(3)
                    end
                end
            end
        end
    end
    TeleportService.TeleportInitFailed:Connect(function(player, result, msg)
        if player == LocalPlayer and _hop.enabled then
            _hop.failed = true
            setHopStatus(("Teleport gagal (%s), coba server lain..."):format(tostring(msg or result)))
        end
    end)
    hopToggle = HopSection:AddToggle({
        Title = "Auto Server Hop (Black Market)", Default = false, NoSave = true,
        Callback = function(on)
            _hop.enabled = on
            _hop.run += 1
            saveState()
            if not on then setHopStatus("Idle"); return end
            if not _bm.enabled and #selected > 0 then
                pcall(function() buyToggle:SetValue(true) end) -- buys what this server has before hopping
            end
            setHopStatus("Cek stock di server ini...")
            task.spawn(hopLoop, _hop.run)
        end,
    })
    -- turned on before a hop: go on with the same items on this server
    task.defer(function()
        if #selected == 0 then return end
        if saved.autoBuy then pcall(function() buyToggle:SetValue(true) end) end
        task.wait(1)
        if saved.hop then pcall(function() hopToggle:SetValue(true) end) end
    end)
end
Library:Init()
