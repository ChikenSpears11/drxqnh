local function startupTraceback(err)
    local ok, trace = pcall(function() return debug.traceback(tostring(err), 2) end)
    return ok and trace or tostring(err)
end
local function startupStage(message)
    message = tostring(message)
    if string.find(message, " failed:", 1, true) then
        warn("[Vichop/startup] " .. message)
    end
end
local function startupProtected(name, callback)
    local ok, result = xpcall(callback, startupTraceback)
    if not ok then startupStage(name .. " failed: " .. tostring(result)) end
    return ok, result
end
local bootEnv = typeof(getgenv) == "function" and getgenv() or _G
if bootEnv.VichopBootJob == game.JobId and os.clock() - (bootEnv.VichopBootAt or 0) < 3 then
    startupStage("duplicate execution within 3 seconds; returning")
    return
end
bootEnv.VichopBootJob = game.JobId
bootEnv.VichopBootAt = os.clock()

if typeof(_G.ViciousCleanup) == "function" then
    startupProtected("previous script cleanup", _G.ViciousCleanup)
end
if typeof(bootEnv.VichopAfkCleanup) == "function" then
    startupProtected("previous anti-AFK cleanup", bootEnv.VichopAfkCleanup)
end

-- Start idle protection before any game-loading waits. Some servers replicate
-- required folders slowly, and a stalled startup must not leave the client idle.
local preloadPlayers = game:GetService("Players")
local preloadPlayer = preloadPlayers.LocalPlayer or preloadPlayers.PlayerAdded:Wait()
startupStage("player ready: " .. preloadPlayer.Name)
if string.lower(preloadPlayer.Name) ~= "illchay_chris" then
    pcall(function()
        game:GetService("RunService"):Set3dRenderingEnabled(false)
    end)
    pcall(function()
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    end)
end
local afkRunning = true
local afkConnection = nil
local lastAfkPulseAt = 0
local lastAfkWarningAt = -math.huge
local lastIdleElapsed = 0
local function antiAfkPulse(reason)
    if not afkRunning or os.clock() - lastAfkPulseAt < 15 then return end
    lastAfkPulseAt = os.clock()
    local succeeded = false
    local errors = {}
    local virtualOk, virtualErr = pcall(function()
        local virtualUser = game:GetService("VirtualUser")
        local camera = workspace.CurrentCamera
        local position = camera and camera.ViewportSize * 0.5 or Vector2.new(200, 200)
        local cameraFrame = camera and camera.CFrame or CFrame.new()
        virtualUser:CaptureController()
        virtualUser:Button2Down(position, cameraFrame)
        task.wait(0.1)
        virtualUser:Button2Up(position, cameraFrame)
    end)
    if virtualOk then
        succeeded = true
    else
        table.insert(errors, "VirtualUser: " .. tostring(virtualErr))
        local clickOk, clickErr = pcall(function()
            local virtualUser = game:GetService("VirtualUser")
            local camera = workspace.CurrentCamera
            local position = camera and camera.ViewportSize * 0.5 or Vector2.new(200, 200)
            virtualUser:CaptureController()
            virtualUser:ClickButton2(position)
        end)
        if clickOk then
            succeeded = true
        else
            table.insert(errors, "VirtualUser click: " .. tostring(clickErr))
        end
    end
    local inputOk, inputErr = pcall(function()
        local service = game:GetService("UserInputService")
        local input = service:CreateVirtualInput()
        if not input then error("CreateVirtualInput returned nil") end
        input:SendKey(true, Enum.KeyCode.RightShift, false)
        task.wait(0.05)
        input:SendKey(false, Enum.KeyCode.RightShift, false)
    end)
    if inputOk then
        succeeded = true
    else
        table.insert(errors, "VirtualInput: " .. tostring(inputErr))
    end
    local managerOk, managerErr = pcall(function()
        local manager = game:GetService("VirtualInputManager")
        local camera = workspace.CurrentCamera
        local position = camera and camera.ViewportSize * 0.5 or Vector2.new(200, 200)
        manager:SendMouseMoveEvent(position.X, position.Y, game)
        manager:SendKeyEvent(true, Enum.KeyCode.LeftShift, false, game)
        task.wait(0.05)
        manager:SendKeyEvent(false, Enum.KeyCode.LeftShift, false, game)
    end)
    if managerOk then
        succeeded = true
    else
        table.insert(errors, "VirtualInputManager: " .. tostring(managerErr))
    end
    if not succeeded and os.clock() - lastAfkWarningAt >= 60 then
        lastAfkWarningAt = os.clock()
        warn("[Vichop] Anti-AFK input failed (" .. reason .. "): " .. table.concat(errors, "; "))
    end
end
afkConnection = preloadPlayer.Idled:Connect(function(idleElapsed)
    if idleElapsed >= 600 and idleElapsed > lastIdleElapsed
        and os.clock() - lastAfkWarningAt >= 60 then
        lastAfkWarningAt = os.clock()
        warn("[Vichop] Roblox still reports " .. tostring(math.floor(idleElapsed))
            .. " seconds idle. The 20 minute idle kick is close.")
    end
    lastIdleElapsed = idleElapsed
    antiAfkPulse("Idled event")
end)
local afkTask = task.spawn(function()
    while afkRunning do
        task.wait(60)
        if afkRunning then antiAfkPulse("periodic") end
    end
end)
local function stopAntiAfk()
    afkRunning = false
    if afkConnection then afkConnection:Disconnect() end
    if afkTask then pcall(task.cancel, afkTask); afkTask = nil end
    if bootEnv.VichopAfkCleanup == stopAntiAfk then
        bootEnv.VichopAfkCleanup = nil
    end
end
bootEnv.VichopAfkCleanup = stopAntiAfk

local preloadIsSearcher = string.lower(preloadPlayer.Name) ~= "illchay_chris"
local searcherTargetReady = not preloadIsSearcher
local mainStartup = { gameReady = preloadIsSearcher, diskScanReady = preloadIsSearcher }
local function waitForGameChild(parent, name)
    local child = parent:FindFirstChild(name)
    while not child do
        child = parent:WaitForChild(name, 30)
        if not child then
            startupStage("required object failed: still waiting for " .. parent:GetFullName() .. "." .. name)
        end
    end
    return child
end
if not preloadIsSearcher then
    startupStage("main: game readiness watcher started")
    task.spawn(function()
        startupProtected("main game readiness watcher", function()
            local loadingWarnAt = os.clock()
            while not game:IsLoaded() do
                task.wait(0.1)
                if os.clock() - loadingWarnAt >= 30 then
                    loadingWarnAt = os.clock()
                    startupStage("game load failed: still waiting for game:IsLoaded()")
                end
            end
            waitForGameChild(preloadPlayer, "PlayerGui")
            waitForGameChild(workspace, "FlowerZones")
            waitForGameChild(workspace, "Particles")
            waitForGameChild(workspace, "Monsters")
            waitForGameChild(workspace, "Honeycombs")
            local characterWarnAt = os.clock()
            while true do
                local current = preloadPlayer.Character
                if current and current:FindFirstChildOfClass("Humanoid")
                    and current:FindFirstChild("HumanoidRootPart") then
                    break
                end
                task.wait(0.25)
                if os.clock() - characterWarnAt >= 30 then
                    characterWarnAt = os.clock()
                    startupStage("character load failed: waiting for Humanoid and HumanoidRootPart")
                end
            end
            -- Allow the new character and field children to finish replicating.
            task.wait(0.5)
            mainStartup.gameReady = true
            startupStage("main: game and character ready")
        end)
    end)
else
    pcall(function()
        game:GetService("RunService"):Set3dRenderingEnabled(false)
    end)
    pcall(function()
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    end)
    startupStage("searcher: target replication watcher started")
    task.spawn(function()
        startupProtected("target replication watcher", function()
            while not game:IsLoaded() do task.wait(0.1) end
            startupStage("searcher: game loaded; waiting for target folders")
            waitForGameChild(workspace, "Monsters")
            local particles = waitForGameChild(workspace, "Particles")
            if not particles:FindFirstChild("WTs") then
                particles:WaitForChild("WTs", 1.5)
            end
            -- The folder instances can precede their children on a new server.
            task.wait(0.5)
            searcherTargetReady = true
            startupStage("searcher: target folders ready; detection enabled")
        end)
    end)
end
local viciousStarted = os.clock()

-- Vicious bee caller.
-- Alts publish a found Vicious Bee or WaitingThorn; otherwise they hop and check again.
-- The main joins, claims a hive, then holds the closest clear position near the Vicious Bee.
-- Room code is the shared channel. Other people using this script only meet you if they type the same code.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local PathfindingService = game:GetService("PathfindingService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer

local alive = true
local connections = {}

local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(connections, connection)
    return connection
end

local UPSTASH_REST_URL = "https://grateful-boar-219745.upstash.io"
local UPSTASH_REST_TOKEN = "gQAAAAAAA1phAAIgcDE5NGNjM2ViNDM2MDY0Zjk4OGM2NzYxMDNhZjc4MjdmMA"

if UPSTASH_REST_TOKEN == "__UPSTASH_REST_TOKEN__" then
    warn("[Vichop] Upstash token is missing. Start this script through the local loader.")
    return
end

local settings = {
    mainUsername = "Illchay_Chris",
    roomCode = "drxqnh"
}

local function settingsPath()
    return "ViciousHive/settings.json"
end

local function readSaved()
    local exists, found = startupProtected("settings file check", function()
        return typeof(isfile) == "function" and isfile(settingsPath())
    end)
    if exists and found and typeof(readfile) == "function" then
        local ok, decoded = startupProtected("settings file read/decode", function()
            return HttpService:JSONDecode(readfile(settingsPath()))
        end)
        if ok and type(decoded) == "table" then
            settings.mainUsername = tostring(decoded.mainUsername or ""):match("^%s*(.-)%s*$")
            if settings.mainUsername == "" then settings.mainUsername = "Illchay_Chris" end
            settings.roomCode = tostring(decoded.roomCode or "")
        elseif ok then
            startupStage("settings file was not an object; using defaults")
        end
    end
end

local function writeSaved()
    if typeof(writefile) ~= "function" then
        return
    end
    if typeof(makefolder) == "function" then
        pcall(makefolder, "ViciousHive")
    end
    pcall(writefile, settingsPath(), HttpService:JSONEncode(settings))
end

readSaved()
settings.mainUsername = "Illchay_Chris"
startupStage("configuration loaded")

local startupState = {}
startupState.travelTween = nil
startupState.tweenRoot = nil
startupState.tweenDestination = nil
startupState.phase = "idle"
startupState.pepperRiseDone = false
startupState.pepperRiseGoal = nil
startupState.orbitAngle = 0
startupState.orbitTick = 0
startupState.encounterResolved = false
startupState.targetLostAt = 0
startupState.defeatAlertAt = nil
startupState.lastTraceAt = {}
startupState.thornGoal = nil
startupState.fieldName = nil
startupState.respawnReturnPending = false
startupState.approachWaypoints = nil
startupState.approachIndex = 1
startupState.approachGoal = nil
startupState.approachAt = -math.huge
startupState.approachBusy = false
startupState.approachGeneration = 0
startupState.approachBlocked = nil
startupState.combatConfirmed = false
startupState.combatHealthWas = nil
startupState.combatLastHealth = nil
startupState.combatPriorHealth = nil
startupState.lastCombatActivityAt = 0
startupState.completionStartedAt = 0
startupState.activationStartedAt = 0
startupState.approachAvoidTarget = nil
startupState.approachAvoidUntil = 0
startupState.activeCharacterRoot = nil
startupState.combatHumanoid = nil
startupState.combatOriginalSpeed = nil
local function restoreCombatSpeed()
    if startupState.combatHumanoid and startupState.combatHumanoid.Parent and startupState.combatOriginalSpeed then
        startupState.combatHumanoid.WalkSpeed = startupState.combatOriginalSpeed
    end
    startupState.combatHumanoid, startupState.combatOriginalSpeed = nil, nil
end
startupState.lastPublish = 0
startupState.lastPoll = 0
startupState.mainPollBusy = false
startupState.lastTeleport = 0
startupState.claimArrived = 0
startupState.claimSent = 0
startupState.statusText = "Starting"
startupState.updateUi = nil
startupState.hopStats = nil
startupState.sessionStats = {
    kills = {}, arrivals = {}, killsTotal = 0, arrivalsTotal = 0,
    stingersGained = 0,
    lastArrivalId = nil, activeArrivalId = nil, activeArrivalJob = nil,
    activeArrivalKey = nil
}
local oldKillsOk, oldKills = startupProtected("legacy session kill setting", function()
    return TeleportService:GetTeleportSetting("VichopSessionKills")
end)
local savedStatsOk, savedStats = startupProtected("session stats setting", function()
    return TeleportService:GetTeleportSetting("VichopSessionStats")
end)
if savedStatsOk and typeof(savedStats) == "string" then
    local decodedOk, decoded = startupProtected("session stats decode", function()
        return HttpService:JSONDecode(savedStats)
    end)
    if decodedOk and type(decoded) == "table" then
        for _, key in ipairs({ "kills", "arrivals", "killsTotal", "arrivalsTotal",
            "lastArrivalId",
            "activeArrivalId", "activeArrivalJob", "activeArrivalKey" }) do
            if decoded[key] ~= nil then startupState.sessionStats[key] = decoded[key] end
        end
    end
end
if type(startupState.sessionStats.kills) ~= "table" then startupState.sessionStats.kills = {} end
if type(startupState.sessionStats.arrivals) ~= "table" then startupState.sessionStats.arrivals = {} end
local uptimeOk, savedSessionStart = startupProtected("session uptime setting", function()
    return TeleportService:GetTeleportSetting("VichopSessionStartedAt")
end)
startupState.sessionStartedAt = uptimeOk and tonumber(savedSessionStart) or nil
if not startupState.sessionStartedAt or startupState.sessionStartedAt <= 0 or startupState.sessionStartedAt > os.time() then
    startupState.sessionStartedAt = os.time()
end
pcall(function() TeleportService:SetTeleportSetting("VichopSessionStartedAt", startupState.sessionStartedAt) end)
startupState.sessionStats.killsTotal = math.max(0, math.floor(tonumber(startupState.sessionStats.killsTotal) or 0))
startupState.sessionStats.arrivalsTotal = math.max(0, math.floor(tonumber(startupState.sessionStats.arrivalsTotal) or 0))
if startupState.sessionStats.killsTotal == 0 and oldKillsOk and tonumber(oldKills) then
    startupState.sessionStats.killsTotal = math.max(0, math.floor(tonumber(oldKills)))
    if startupState.sessionStats.killsTotal > 0 then startupState.sessionStats.kills.Unknown = startupState.sessionStats.killsTotal end
end
local function stingersForKill(key)
    if type(key) ~= "string" then return 0 end
    local level = tonumber(string.match(key, "Lv(%d+)"))
    if not level or level < 1 or level > 12 then return 0 end
    local gifted = string.sub(key, 1, 7) == "Gifted "
    local tier = math.floor((level - 1) / 3)
    return gifted and (6 + tier * 3) or (1 + tier)
end
local function recalculateStingers()
    local total = 0
    for key, count in pairs(startupState.sessionStats.kills) do
        total += stingersForKill(key) * math.max(0, math.floor(tonumber(count) or 0))
    end
    startupState.sessionStats.stingersGained = total
end
local function expectedArrivalStingers()
    local total = 0
    for key, count in pairs(startupState.sessionStats.arrivals) do
        total += stingersForKill(key) * math.max(0, math.floor(tonumber(count) or 0))
    end
    return total
end
local function stingersPerHour(stingers)
    local elapsedHours = math.max((os.time() - startupState.sessionStartedAt) / 3600, 1 / 3600)
    return math.floor((math.max(0, tonumber(stingers) or 0) / elapsedHours) * 10 + 0.5) / 10
end
recalculateStingers()
startupState.sessionKills = startupState.sessionStats.killsTotal
local function persistStats()
    local encodedOk, encoded = pcall(function() return HttpService:JSONEncode(startupState.sessionStats) end)
    if encodedOk then
        local saved, saveError = pcall(function()
            TeleportService:SetTeleportSetting("VichopSessionStats", encoded)
        end)
        if not saved then warn("[Vichop] Session stats could not be saved: " .. tostring(saveError)) end
    else
        warn("[Vichop] Session stats could not be encoded: " .. tostring(encoded))
    end
    pcall(function() TeleportService:SetTeleportSetting("VichopSessionKills", startupState.sessionKills) end)
    pcall(function() TeleportService:SetTeleportSetting("VichopSessionStartedAt", startupState.sessionStartedAt) end)
    startupState.dashboardStatsDirty = true
    if startupState.updateUi then pcall(startupState.updateUi) end
end
local function viciousKey(name)
    if type(name) ~= "string" then return "Unknown" end
    local lower = string.lower(name)
    if not string.find(lower, "vicious bee", 1, true) then return "Unknown" end
    local level = string.match(lower, "level[%s%.:]*([0-9]+)")
        or string.match(lower, "lvl[%s%.:]*([0-9]+)")
        or string.match(lower, "%(([0-9]+)%)")
        or string.match(lower, "([0-9]+)")
    local prefix = string.find(lower, "gifted", 1, true) and "Gifted " or "Normal "
    return prefix .. (level and ("Lv" .. tostring(tonumber(level))) or "level unknown")
end
startupState.lastBeeKey = "Unknown"
local function recordBeeIdentity(bee)
    if not bee then return end
    local key = viciousKey(bee.Name)
    startupState.lastBeeKey = key
    if startupState.sessionStats.activeArrivalId and startupState.sessionStats.activeArrivalJob == game.JobId
        and key ~= "Unknown" and startupState.sessionStats.activeArrivalKey ~= key then
        local old = startupState.sessionStats.activeArrivalKey or "Unknown"
        startupState.sessionStats.arrivals[old] = math.max(0, (tonumber(startupState.sessionStats.arrivals[old]) or 0) - 1)
        startupState.sessionStats.arrivals[key] = (tonumber(startupState.sessionStats.arrivals[key]) or 0) + 1
        startupState.sessionStats.activeArrivalKey = key
        persistStats()
    end
end
local pendingOk, pendingRaw = startupProtected("pending call setting", function()
    return TeleportService:GetTeleportSetting("VichopPendingCall")
end)
if string.lower(player.Name) == "illchay_chris" and pendingOk and typeof(pendingRaw) == "string" then
    local decodedOk, pending = pcall(function() return HttpService:JSONDecode(pendingRaw) end)
    if decodedOk and type(pending) == "table" and pending.job == game.JobId
        and type(pending.id) == "string" and pending.id ~= startupState.sessionStats.lastArrivalId
        and pending.test ~= true then
        local key = viciousKey(pending.beeName)
        startupState.sessionStats.arrivals[key] = (tonumber(startupState.sessionStats.arrivals[key]) or 0) + 1
        startupState.sessionStats.arrivalsTotal += 1
        startupState.sessionStats.lastArrivalId = pending.id
        startupState.sessionStats.activeArrivalId = pending.id
        startupState.sessionStats.activeArrivalJob = game.JobId
        startupState.sessionStats.activeArrivalKey = key
        persistStats()
    end
    pcall(function() TeleportService:SetTeleportSetting("VichopPendingCall", "") end)
end
startupState.huntSawBee = false
startupState.huntStartedAt = 0
startupState.leftEmptyServer = nil
startupState.lastBeeSeenAt = 0
startupState.warningOverride = false
startupState.joinedJob = nil
startupState.teleportStartedAt = nil
startupState.nextBeeCountAt = 0
startupState.lastBeeWaitStatusAt = 0
startupState.pendingHuntHop = false
startupState.pendingHuntHopAt = 0
startupState.serverHopInProgress = false
startupState.teleportPurpose = nil
startupState.presenceBusy = false
startupState.lastPresenceUpdate = 0
startupState.lastRosterRead = 0
startupState.cachedRoster = {}
startupState.lastPostHuntHopAttempt = 0
startupState.lastAltHopAttempt = 0
startupState.nextAltHopAllowedAt = 0
startupState.rejectedCalls = {}
startupState.activeCallKey = nil
startupState.lastVerifiedJob = nil
startupState.lastVerifiedWasTest = nil
startupState.hasPublishedCall = false
startupState.lastPublishedWasTest = false
startupState.lastCallPublishedAt = 0
startupState.testCallHoldUntil = 0
startupState.lastCallClearAttempt = 0
startupState.callClearBusy = false
startupState.SERVER_CAPACITY = 6
startupState.ALT_HOP_TARGET_MAX = 4
startupState.PRESENCE_TTL_SECONDS = 90
startupState.PRESENCE_INTERVAL = 60
startupState.CALL_TTL_SECONDS = 240
startupState.CALL_REFRESH_INTERVAL = 120
startupState.MAIN_POLL_INTERVAL = 15
startupState.CALL_FRESHNESS_SECONDS = 180
startupState.POST_HUNT_QUEUE_GRACE = 8
startupState.VICHOP_MODE = true
startupState.ALT_HOP_RETRY_INTERVAL = 2
startupState.ALT_MIN_STAY_SECONDS = 15
startupState.serverVersionReady = false
startupState.nextAltScanAt = 0

local function setStatus(text)
    if text == startupState.statusText then
        return
    end
    startupState.statusText = text
    if startupState.updateUi then pcall(startupState.updateUi) end
end

local function traceEvent(key, message, interval)
    local now = os.clock()
    if now - (startupState.lastTraceAt[key] or -math.huge) < (interval or 2) then
        return
    end
    startupState.lastTraceAt[key] = now
end

local function encounterActive()
    local phase = startupState.phase
    return phase == "claim" or phase == "field" or phase == "centerWait" or phase == "pepperRise"
        or phase == "thorn" or phase == "approach" or phase == "preHoverWait" or phase == "activate"
        or phase == "confirm" or phase == "circle" or phase == "completion"
end

local function flat(a, b)
    return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function fieldPart(zone)
    if not zone then
        return nil
    end
    if zone:IsA("BasePart") then
        return zone
    end
    local best, bestArea = nil, 0
    for _, descendant in ipairs(zone:GetDescendants()) do
        if descendant:IsA("BasePart") then
            local area = descendant.Size.X * descendant.Size.Z
            if area > bestArea then
                best = descendant
                bestArea = area
            end
        end
    end
    return best
end

local function insidePart(part, position)
    if not part or not position then
        return false
    end
    local localPos = part.CFrame:PointToObjectSpace(position)
    local half = part.Size * 0.5
    return math.abs(localPos.X) <= half.X and math.abs(localPos.Z) <= half.Z
end

local function fieldOf(position)
    local zones = workspace:FindFirstChild("FlowerZones")
    if not zones or not position then
        return nil
    end
    local nearest, nearestDist = nil, math.huge
    for _, zone in ipairs(zones:GetChildren()) do
        local part = fieldPart(zone)
        if part and insidePart(part, position) then
            return zone
        end
        if part then
            local dist = flat(part.Position, position)
            if dist < nearestDist then
                nearest = zone
                nearestDist = dist
            end
        end
    end
    return nearest
end

local function findThorn()
    local particles = workspace:FindFirstChild("Particles")
    local wts = particles and particles:FindFirstChild("WTs")
    local thorn = wts and wts:FindFirstChild("WaitingThorn")
    if not thorn then
        return nil
    end
    if thorn:IsA("BasePart") then
        return thorn.Position, thorn
    end
    local part = thorn:FindFirstChildWhichIsA("BasePart", true)
    if part then
        return part.Position, part
    end
    if thorn.GetPivot then
        return thorn:GetPivot().Position, thorn
    end
    return nil
end

local function findViciousBee()
    local monsters = workspace:FindFirstChild("Monsters")
    if not monsters then
        return nil
    end
    for _, child in ipairs(monsters:GetChildren()) do
        if string.find(string.lower(child.Name), "vicious bee", 1, true) then
            local root = child:FindFirstChild("HumanoidRootPart")
            if root and root:IsA("BasePart") then
                return root.Position, child
            end
            if child:IsA("Model") and child.PrimaryPart then
                return child.PrimaryPart.Position, child
            end
            if child.GetPivot then
                return child:GetPivot().Position, child
            end
        end
    end
    return nil
end

local function findTarget()
    local beePos, bee = findViciousBee()
    if beePos then
        return beePos, "bee", bee
    end
    local thornPos = findThorn()
    if thornPos then
        return thornPos, "thorn"
    end
    return nil
end

local function isMain()
    return string.lower(player.Name) == "illchay_chris"
end

local function noteServerAlert(...)
    for index = 1, select("#", ...) do
        local value = select(index, ...)
        if type(value) == "string" and string.find(value, "Server Version", 1, true) then
            startupState.serverVersionReady = true
            startupState.serverVersionAlertAt = startupState.serverVersionAlertAt or os.clock()
        end
        if isMain() and startupState.huntSawBee and type(value) == "string"
            and string.find(value, "Vicious Bee has been defeated!", 1, true) then
            if not startupState.defeatAlertAt then
                startupState.defeatAlertAt = os.clock()
                startupState.completionStartedAt = startupState.defeatAlertAt
                startupState.phase = "completion"
                startupState.encounterResolved = false
                startupStage("main: Vicious defeat alert received; waiting 1 second before resolving encounter")
                setStatus("Vicious defeat alert received. Waiting 1 second before leaving.")
            end
        end
    end
end

task.spawn(function()
        local events = game:GetService("ReplicatedStorage"):WaitForChild("Events", 60)
        local remote = events and events:WaitForChild("ReceiveAlert", 30)
        if not remote or not remote:IsA("RemoteEvent") then
            startupStage((isMain() and "main" or "alt") .. ": ReceiveAlert was not found")
            return
        end
        connect(remote.OnClientEvent, noteServerAlert)
        startupStage((isMain() and "main" or "alt") .. ": ReceiveAlert listener connected")
end)

local function waitUntilServerReady()
    local function settleBeforeHop()
        setStatus("Server Version alert received. Hopping in 0.5 seconds.")
        task.wait(0.5)
        return alive and not startupState.serverHopInProgress
    end
    if startupState.serverVersionReady then
        return settleBeforeHop()
    end
    setStatus("Alt hop queued. Waiting for the Server Version alert.")
    local lastNotice = os.clock()
    while alive and not startupState.serverHopInProgress do
        if startupState.serverVersionReady then
            return settleBeforeHop()
        end
        if os.clock() - lastNotice >= 30 then
            lastNotice = os.clock()
            setStatus("Still waiting for the Server Version alert; this hop cannot start yet.")
        end
        task.wait(0.2)
    end
    return false
end

local function roomKey()
    local code = string.gsub(settings.roomCode, "[^%w_%-]", "")
    if code == "" then
        return nil
    end
    return "vhive_" .. code
end

local function relayCallKey()
    local base = roomKey()
    return base and (base .. "_calls_v2") or nil
end

local function presenceKey()
    local base = roomKey()
    return base and (base .. "_presence_v2") or nil
end

local httpApi = type(http) == "table" and http or nil
local httpCall, redisUrl, urlEncode

local function executorRequest()
    if typeof(request) == "function" then return request end
    if typeof(http_request) == "function" then return http_request end
    if type(syn) == "table" and typeof(syn.request) == "function" then return syn.request end
    if httpApi and typeof(httpApi.request) == "function" then return httpApi.request end
    return nil
end

local function clearOwnCall()
    local key = relayCallKey()
    if not key then
        return false, "no room code"
    end
    local result = httpCall("GET", redisUrl("hdel", key) .. "/" .. urlEncode(string.lower(player.Name)))
    if not result.ok then
        return false, result.detail
    end
    local ok, envelope = pcall(function()
        return HttpService:JSONDecode(result.body)
    end)
    if not ok or type(envelope) ~= "table" or envelope.error or type(envelope.result) ~= "number" then
        return false, "malformed Upstash HDEL response"
    end
    startupState.hasPublishedCall = false
    startupState.lastPublishedWasTest = false
    startupState.lastCallPublishedAt = 0
    startupState.testCallHoldUntil = 0
    startupState.lastPublish = 0
    startupState.lastVerifiedJob = nil
    startupState.lastVerifiedWasTest = nil
    return true
end

local callsFromStored
local upstashRateLimitUntil, upstashRateFailures = 0, 0

httpCall = function(method, url, body)
    if os.clock() < upstashRateLimitUntil then
        return { ok = false, kind = "http", status = 429, body = "",
            detail = string.format("Upstash rate limit retry in %.1fs",
                upstashRateLimitUntil - os.clock()) }
    end
    local requester = executorRequest()
    if typeof(requester) ~= "function" then
        return { ok = false, kind = "request", detail = "request error: no HTTP request function" }
    end
    local requestData = {
        Url = url,
        Method = method,
        Headers = { ["Authorization"] = "Bearer " .. UPSTASH_REST_TOKEN }
    }
    if body ~= nil then
        requestData.Body = body
        requestData.Headers["Content-Type"] = "application/json"
    end
    if startupState.hopStats then startupState.hopStats.upstashRequests += 1 end
    local ok, result = pcall(requester, requestData)
    if not ok then
        return { ok = false, kind = "request", detail = "request error: " .. tostring(result) }
    end
    if type(result) ~= "table" then
        return { ok = false, kind = "request", detail = "request error: response was not a table" }
    end
    local code = tonumber(result.StatusCode or result.status_code or result.Status)
    local responseBody = result.Body or result.body or ""
    if code == 429 then
        upstashRateFailures += 1
        local headers = result.Headers or result.headers
        local retryAfter = type(headers) == "table"
            and tonumber(headers["Retry-After"] or headers["retry-after"])
        local delay = math.min(120, 2 ^ math.min(upstashRateFailures, 7))
        if retryAfter then delay = math.max(delay, math.min(300, retryAfter)) end
        upstashRateLimitUntil = os.clock() + delay
    elseif code and code >= 200 and code < 300 then
        upstashRateFailures = 0
    end
    if code == nil then
        return { ok = false, kind = "http", body = responseBody, detail = "HTTP status missing" }
    end
    if code < 200 or code >= 300 then
        return { ok = false, kind = "http", status = code, body = responseBody, detail = "HTTP " .. tostring(code) }
    end
    return { ok = true, kind = "ok", status = code, body = responseBody, detail = "HTTP " .. tostring(code) }
end
startupStage("HTTP request helper initialized")
task.spawn(function()
    startupProtected("Upstash startup PING", function()
        local response = httpCall("POST", UPSTASH_REST_URL,
            HttpService:JSONEncode({ "PING" }))
        if not response.ok then
            startupStage("Upstash PING failed: " .. tostring(response.detail))
            return
        end
        local ok, envelope = pcall(function() return HttpService:JSONDecode(response.body) end)
        if not ok or type(envelope) ~= "table" or envelope.result ~= "PONG" then
            startupStage("Upstash PING failed: malformed response")
            return
        end
        startupStage("Upstash PING passed")
    end)
end)
urlEncode = function(text)
    local encoded = string.gsub(text, "([^%w%-_%.~])", function(char)
        return string.format("%%%02X", string.byte(char))
    end)
    return encoded
end

local function urlDecode(text)
    text = string.gsub(text, "%+", " ")
    text = string.gsub(text, "%%(%x%x)", function(hex)
        return string.char(tonumber(hex, 16))
    end)
    return text
end

redisUrl = function(command, key)
    return UPSTASH_REST_URL .. "/" .. command .. "/" .. urlEncode(key)
end

-- Publish a compact, read-only dashboard snapshot from the main account.
-- The REST token stays in this local script and is never included in the payload.
if isMain() then
    task.spawn(function()
        local statsKey = "vhive_stats_main"
        local lastAttemptAt = os.clock() - 15

        local function makeLevelCounts(source)
            local result = { normal = {}, gifted = {} }
            for key, rawCount in pairs(source) do
                local level = tonumber(string.match(tostring(key), "Lv(%d+)"))
                local count = math.max(0, math.floor(tonumber(rawCount) or 0))
                if level and level >= 1 and level <= 12 and count > 0 then
                    local group = string.find(tostring(key), "Gifted", 1, true) and result.gifted or result.normal
                    group[tostring(level)] = count
                end
            end
            return result
        end

        local function publishSnapshot()
            local stats = startupState.sessionStats
            local payload = {
                schemaVersion = 1,
                account = player.Name,
                updatedAt = os.time(),
                uptimeSeconds = math.max(0, os.time() - startupState.sessionStartedAt),
                kills = makeLevelCounts(stats.kills),
                calls = makeLevelCounts(stats.arrivals)
            }
            local encoded = HttpService:JSONEncode(payload)
            local response = httpCall("POST", UPSTASH_REST_URL,
                HttpService:JSONEncode({ "SET", statsKey, encoded }))
            if not response.ok then
                return false, response.detail or "Upstash request failed"
            end
            local decodedOk, envelope = pcall(function()
                return HttpService:JSONDecode(response.body)
            end)
            if not decodedOk or type(envelope) ~= "table" or envelope.error
                or envelope.result ~= "OK" then
                return false, "Upstash SET response was empty, malformed, or did not confirm OK"
            end
            return true
        end

        startupState.dashboardStatsDirty = true
        while alive do
            if startupState.dashboardStatsDirty and os.clock() - lastAttemptAt >= 15 then
                lastAttemptAt = os.clock()
                local ok, sent, detail = pcall(publishSnapshot)
                if ok and sent then
                    startupState.dashboardStatsDirty = false
                    print("[Vichop] Dashboard stats updated.")
                else
                    warn("[Vichop] Dashboard stats update failed: " .. tostring(ok and detail or sent))
                end
            end
            task.wait(5)
        end
    end)
end
local function readCall(body)
    if typeof(body) ~= "string" then
        return nil, "malformed response"
    end
    body = string.gsub(body, "^%s+", "")
    body = string.gsub(body, "%s+$", "")
    for _ = 1, 4 do
        if body == "" or body == "null" then
            return { v = 1, calls = {} }
        end
        local ok, data = pcall(function()
            return HttpService:JSONDecode(body)
        end)
        if ok then
            if type(data) == "table" then
                return data
            elseif type(data) == "string" then
                body = string.gsub(data, "^%s+", "")
                body = string.gsub(body, "%s+$", "")
            elseif data == nil then
                return { v = 1, calls = {} }
            else
                return nil, "malformed response"
            end
        else
            local decoded = urlDecode(body)
            if decoded == body then
                return nil, "malformed response"
            end
            body = decoded
        end
    end
    return nil, "malformed response"
end

local function finiteNumber(value)
    local number = tonumber(value)
    if not number or number ~= number or number == math.huge or number == -math.huge then
        return nil
    end
    return number
end

local function validateCall(data)
    if type(data) ~= "table" then
        return nil, "malformed call"
    end
    if typeof(data.job) ~= "string" or data.job == "" then
        return nil, "invalid server id"
    end
    local place = tonumber(data.place)
    if not place or place <= 0 or place % 1 ~= 0 then
        return nil, "invalid place id"
    end
    if place ~= game.PlaceId then
        return nil, "call is for another place"
    end
    local at = tonumber(data.at)
    if not at then
        return nil, "invalid call time"
    end
    local age = os.time() - at
    if age < -2 then
        return nil, string.format("future call (%ds ahead)", math.floor(-age))
    end
    if age > startupState.CALL_FRESHNESS_SECONDS then
        return nil, string.format("stale call (%ds old)", math.floor(age))
    end
    local x = finiteNumber(data.x)
    local z = finiteNumber(data.z)
    if not x or not z then
        return nil, "invalid coordinates"
    end
    local y = nil
    if data.y ~= nil then
        y = finiteNumber(data.y)
        if not y then
            return nil, "invalid coordinates"
        end
    end
    data.place = place
    data.at = at
    data.x = x
    data.z = z
    data.y = y or 0
    data.beeName = type(data.beeName) == "string" and string.sub(data.beeName, 1, 100) or nil
    data.players = tonumber(data.players)
    if data.players and (data.players < 1 or data.players % 1 ~= 0) then return nil, "invalid player count" end
    return data
end

callsFromStored = function(data)
    if type(data) ~= "table" then
        return {}
    end
    if type(data.calls) == "table" then
        return data.calls
    end
    if data.job ~= nil then
        return { data }
    end
    return {}
end

local function redisHashEntries(command, key)
    if not key then return nil, "room code is empty" end
    local result = httpCall("GET", redisUrl(command, key))
    if not result.ok then
        return nil, result.detail .. (result.body ~= "" and ("; body: " .. string.sub(result.body, 1, 160)) or "; empty response")
    end
    local ok, envelope = pcall(function() return HttpService:JSONDecode(result.body) end)
    if not ok or type(envelope) ~= "table" then
        return nil, "empty or malformed Upstash " .. command .. " response"
    end
    if envelope.error then return nil, "Upstash " .. command .. " error: " .. tostring(envelope.error) end
    if type(envelope.result) ~= "table" then
        return nil, "malformed Upstash " .. command .. " value"
    end
    local values = envelope.result
    local entries = {}
    if #values > 0 then
        if #values % 2 ~= 0 then return nil, "malformed Upstash " .. command .. " field pairs" end
        for index = 1, #values, 2 do
            if type(values[index]) ~= "string" or type(values[index + 1]) ~= "string" then
                return nil, "malformed Upstash " .. command .. " field pair"
            end
            entries[string.lower(values[index])] = values[index + 1]
        end
    else
        for field, value in pairs(values) do
            if type(field) ~= "string" or type(value) ~= "string" then
                return nil, "malformed Upstash " .. command .. " field map"
            end
            entries[string.lower(field)] = value
        end
    end
    return entries
end

local function poll()
    local entries, err = redisHashEntries("hgetall", relayCallKey())
    if not entries then return nil, err end
    local calls = {}
    for name, value in pairs(entries) do
        local data, why = readCall(value)
        if not data then
            warn("[Vicious] Ignoring malformed call from " .. name .. ": " .. tostring(why))
        else
            for _, call in ipairs(callsFromStored(data)) do
                if type(call.who) == "string" and string.lower(call.who) == name then
                    table.insert(calls, call)
                else
                    warn("[Vicious] Ignoring call whose player name does not match " .. name)
                end
            end
        end
    end
    return { v = 2, calls = calls }
end
local function publish(payload)
    if isMain() then
        return false, "the main account cannot publish an alt call"
    end
    if #Players:GetPlayers() >= startupState.SERVER_CAPACITY then
        return false, "this server is full; no call was sent"
    end
    local key = relayCallKey()
    if not key then
        return false, "no room code"
    end
    local call, invalid = validateCall({
        who = payload.who,
        job = payload.job,
        place = payload.place,
        field = payload.field,
        x = payload.x,
        y = payload.y,
        z = payload.z,
        at = payload.at,
        beeName = payload.beeName,
        players = payload.players,
        test = payload.test == true
    })
    if not call then
        return false, invalid
    end
    if call.who ~= player.Name then
        return false, "call player name does not match this account"
    end
    local storedValue = HttpService:JSONEncode(call)
    if #storedValue > 900 then
        return false, "call payload exceeds safe relay value size"
    end
    local posted = httpCall("POST", UPSTASH_REST_URL, HttpService:JSONEncode({"HSET", key, string.lower(player.Name), storedValue}))
    if posted.kind == "request" then
        return false, posted.detail
    end
    if not posted.ok then
        local body = posted.body or ""
        if #body > 160 then body = string.sub(body, 1, 160) end
        if body == "" then return false, posted.detail .. "; empty response" end
        return false, posted.detail .. "; body: " .. body
    end
    local ackOk, acknowledgement = pcall(function()
        return HttpService:JSONDecode(posted.body)
    end)
    if not ackOk or type(acknowledgement) ~= "table"
        or (acknowledgement.result ~= 0 and acknowledgement.result ~= 1) then
        return false, "Upstash HSET did not confirm success"
    end
    -- The write may need clearing even if the separate read-back request fails.
    startupState.hasPublishedCall = true
    startupState.lastPublishedWasTest = call.test
    startupState.lastCallPublishedAt = os.clock()
    if call.test then startupState.testCallHoldUntil = startupState.lastCallPublishedAt + 30 end
    if #Players:GetPlayers() >= startupState.SERVER_CAPACITY then
        local cleared, clearError = clearOwnCall()
        return false, cleared and "this server filled while publishing; the call was withdrawn"
            or ("this server filled while publishing; call withdrawal failed: " .. tostring(clearError))
    end
    if startupState.lastVerifiedJob == call.job and startupState.lastVerifiedWasTest == call.test then
        return true, "Upstash confirmed this HSET refresh; read-back was already confirmed for this account/server call."
    end
    local readback = httpCall("GET", redisUrl("hget", key) .. "/" .. urlEncode(string.lower(player.Name)))
    if not readback.ok then
        return false, "Upstash read-back failed: " .. tostring(readback.detail)
    end
    local readOk, readEnvelope = pcall(function()
        return HttpService:JSONDecode(readback.body)
    end)
    if not readOk or type(readEnvelope) ~= "table" or readEnvelope.error or typeof(readEnvelope.result) ~= "string" then
        return false, "Upstash read-back was empty or malformed"
    end
    local storedCall, readWhy = readCall(readEnvelope.result)
    if not storedCall then
        return false, "Upstash read-back could not decode the call: " .. tostring(readWhy)
    end
    local found = false
    for _, item in ipairs(callsFromStored(storedCall)) do
        if item.job == call.job and tonumber(item.place) == call.place and tonumber(item.at) == call.at
            and tostring(item.who) == tostring(call.who) then
            found = true
            break
        end
    end
    if not found then
        return false, "Upstash read-back did not match this call"
    end
    startupState.lastVerifiedJob = call.job
    startupState.lastVerifiedWasTest = call.test
    return true, "Upstash accepted the write and read-back found this call. That does not confirm the main received it."
end
startupState.noclipActive = false
startupState.noclipConnection = nil
startupState.collideSaved = setmetatable({}, { __mode = "k" })
local function applyNoclip(character)
    if not character then return end
    if startupState.noclipBound ~= character then
        if startupState.noclipDescendant then
            startupState.noclipDescendant:Disconnect()
            startupState.noclipDescendant = nil
        end
        startupState.noclipBound = character
        local function hide(inst)
            if not inst:IsA("BasePart") then return end
            if startupState.collideSaved[inst] == nil then
                startupState.collideSaved[inst] = inst.CanCollide
            end
            inst.CanCollide = false
        end
        hide(character)
        for _, inst in ipairs(character:GetDescendants()) do hide(inst) end
        startupState.noclipDescendant = character.DescendantAdded:Connect(function(inst)
            if startupState.noclipActive then hide(inst) end
        end)
        return
    end
    for inst in pairs(startupState.collideSaved) do
        if typeof(inst) == "Instance" and inst:IsA("BasePart") and inst.Parent then
            inst.CanCollide = false
        end
    end
end

local function beginNoclip()
    startupState.noclipActive = true
    applyNoclip(player.Character)
    if startupState.noclipConnection then return end
    startupState.noclipConnection = connect(RunService.Stepped, function()
        if startupState.noclipActive then applyNoclip(player.Character) end
    end)
end

local function endNoclip()
    if not startupState.noclipActive and next(startupState.collideSaved) == nil then return end
    startupState.noclipActive = false
    startupState.noclipBound = nil
    if startupState.noclipDescendant then
        startupState.noclipDescendant:Disconnect()
        startupState.noclipDescendant = nil
    end
    for inst, value in pairs(startupState.collideSaved) do
        if typeof(inst) == "Instance" and inst.Parent then
            inst.CanCollide = value
        end
        startupState.collideSaved[inst] = nil
    end
end

local function releaseTravel(root)
    if startupState.travelTween then
        pcall(function()
            startupState.travelTween:Cancel()
        end)
        startupState.travelTween = nil
    end
    local anchoredRoot = startupState.tweenRoot or root
    startupState.tweenRoot = nil
    startupState.tweenDestination = nil
    startupState.moveTick = 0
    endNoclip()
    if startupState.platformHeld and startupState.platformHumanoid and startupState.platformHumanoid.Parent then
        startupState.platformHumanoid.PlatformStand = startupState.platformWas == true
    end
    startupState.platformHeld = false
    startupState.platformHumanoid = nil
    startupState.platformWas = nil
    if anchoredRoot and anchoredRoot.Parent then
        anchoredRoot.Anchored = false
        anchoredRoot.AssemblyLinearVelocity = Vector3.zero
        anchoredRoot.AssemblyAngularVelocity = Vector3.zero
    end
end

local function tweenTo(root, humanoid, pos)
    if not root or not pos then
        return
    end
    local now = os.clock()
    local previous = startupState.moveTick or 0
    startupState.moveTick = now
    local dt = previous > 0 and math.clamp(now - previous, 0, 0.1) or (1 / 60)
    local delta = pos - root.Position
    local maxStep = 80 * dt
    if delta.Magnitude > maxStep and maxStep > 0 then
        delta = delta.Unit * maxStep
    end
    beginNoclip()
    if humanoid and humanoid.Parent then
        if not startupState.platformHeld then
            startupState.platformWas = humanoid.PlatformStand
            startupState.platformHeld = true
            startupState.platformHumanoid = humanoid
        end
        humanoid.PlatformStand = true
    end
    if root.Anchored then root.Anchored = false end
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    startupState.tweenRoot = root
    startupState.tweenDestination = pos
    if delta.Magnitude < 0.05 then
        return
    end
    root.CFrame = CFrame.new(root.Position + delta)
end

startupState.hoverRoot = nil
startupState.hoverHolding = false
startupState.hoverSquareIndex = 1
startupState.hoverSquareAnchor = nil
local function releaseHover()
    endNoclip()
    if startupState.platformHeld and startupState.platformHumanoid and startupState.platformHumanoid.Parent then
        startupState.platformHumanoid.PlatformStand = startupState.platformWas == true
    end
    startupState.platformHeld = false
    startupState.platformHumanoid = nil
    startupState.platformWas = nil
    if startupState.hoverRoot and startupState.hoverRoot.Parent then
        startupState.hoverRoot.Anchored = false
        startupState.hoverRoot.AssemblyLinearVelocity = Vector3.zero
        startupState.hoverRoot.AssemblyAngularVelocity = Vector3.zero
    end
    startupState.hoverRoot = nil
    startupState.hoverHolding = false
    startupState.hoverSquareIndex = 1
    startupState.hoverSquareAnchor = nil
end
local function releaseApproach()
    startupState.approachGeneration += 1
    startupState.approachWaypoints = nil
    startupState.approachIndex = 1
    startupState.approachGoal = nil
    startupState.approachAt = -math.huge
    startupState.approachBusy = false
    if startupState.approachBlocked then startupState.approachBlocked:Disconnect(); startupState.approachBlocked = nil end
end
local function walkApproach(root, humanoid, target, stopDistance)
    if (root.Position - target).Magnitude <= stopDistance then
        humanoid:MoveTo(root.Position)
        releaseApproach()
        return true
    end
    if startupState.approachGoal and (startupState.approachGoal - target).Magnitude > 8 then
        releaseApproach()
    end
    if not startupState.approachBusy and os.clock() - startupState.approachAt > (startupState.approachWaypoints and 4 or 2) then
        releaseApproach()
        startupState.approachBusy = true
        startupState.approachGoal = target
        local generation = startupState.approachGeneration
        task.spawn(function()
            local path = nil
            local ok, err = pcall(function()
                path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5,
                    AgentCanJump = true, WaypointSpacing = 4 })
                path:ComputeAsync(root.Position, target)
            end)
            if not alive or generation ~= startupState.approachGeneration then return end
            startupState.approachBusy = false
            startupState.approachAt = os.clock()
            if ok and path.Status == Enum.PathStatus.Success then
                startupState.approachWaypoints = path:GetWaypoints()
                startupState.approachIndex = 1
                startupState.approachBlocked = path.Blocked:Connect(function()
                    if generation == startupState.approachGeneration then startupState.approachAt = 0 end
                end)
            else
                startupState.approachWaypoints = nil
                warn("[Vichop] Approach path unavailable: " .. tostring(err))
                humanoid:MoveTo(target)
            end
        end)
    end
    if startupState.approachWaypoints then
        while startupState.approachWaypoints[startupState.approachIndex]
            and (root.Position - startupState.approachWaypoints[startupState.approachIndex].Position).Magnitude <= 3 do
            startupState.approachIndex += 1
        end
        local waypoint = startupState.approachWaypoints[startupState.approachIndex]
        if waypoint then
            if waypoint.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
            humanoid:MoveTo(waypoint.Position)
        else
            humanoid:MoveTo(target)
        end
    elseif not startupState.approachBusy then
        humanoid:MoveTo(target)
    end
    return false
end

connect(player.CharacterAdded, function()
    if isMain() and (startupState.phase == "pepperRise" or startupState.phase == "thorn" or startupState.phase == "approach"
        or startupState.phase == "preHoverWait" or startupState.phase == "activate" or startupState.phase == "confirm"
        or startupState.phase == "circle") then
        releaseTravel(startupState.activeCharacterRoot)
        releaseHover()
        releaseApproach()
        startupState.combatConfirmed = false
        local resumePepper = not startupState.pepperRiseDone
            and string.lower(tostring(startupState.fieldName or "")) == "pepper patch"
            and startupState.pepperRiseGoal ~= nil
        startupState.phase = resumePepper and "pepperRise" or "approach"
        startupState.respawnReturnPending = true
        setStatus(resumePepper and "Respawned during the Pepper Patch climb. Finishing the vertical tween."
            or "Respawned during the hunt. Returning to the approach phase.")
    end
end)

local function ownsHive()
    local hives = workspace:FindFirstChild("Honeycombs")
    if not hives then
        return false
    end
    for _, child in ipairs(hives:GetChildren()) do
        local owner = child:FindFirstChild("Owner")
        local value = owner and owner.Value
        if value == player or tostring(value) == player.Name then
            return true
        end
    end
    return false
end

local function claimHive(humanoid, root)
    if ownsHive() then
        startupState.claimArrived = 0
        return true
    end
    local hives = workspace:FindFirstChild("Honeycombs")
    local deco = workspace:FindFirstChild("HiveDeco")
    local canvases = deco and deco:FindFirstChild("StickerCanvases")
    if not hives or not canvases then
        return false
    end
    local emptyNumber = nil
    local slots = {}
    for _, child in ipairs(hives:GetChildren()) do
        local number = tonumber(string.match(child.Name, "%d+"))
        if number then
            table.insert(slots, { number = number, owner = child:FindFirstChild("Owner") })
        end
    end
    table.sort(slots, function(a, b)
        return a.number < b.number
    end)
    for _, slot in ipairs(slots) do
        local value = slot.owner and slot.owner.Value
        if value == nil or value == false or value == "" then
            emptyNumber = slot.number
            break
        end
    end
    if not emptyNumber then
        return false
    end
    local canvas = canvases:FindFirstChild("StickerCanvas" .. tostring(emptyNumber))
    local surfaces = canvas and canvas:FindFirstChild("PlaceableSurfaces")
    local circle = surfaces and surfaces:FindFirstChild("NegateCircle")
    local pos = nil
    if circle and circle:IsA("BasePart") then
        pos = circle.Position + Vector3.new(0, 3, 0)
    elseif circle and circle.GetPivot then
        pos = circle:GetPivot().Position
    end
    if not pos then
        return false
    end
    tweenTo(root, humanoid, pos)
    if flat(root.Position, pos) <= 8 then
        if startupState.claimArrived == 0 then
            startupState.claimArrived = os.clock()
        end
        if os.clock() - startupState.claimArrived >= 0.25 and os.clock() - startupState.claimSent > 2 then
            local events = game:GetService("ReplicatedStorage"):FindFirstChild("Events")
            local claim = events and events:FindFirstChild("ClaimHive")
            if claim then
                claim:FireServer(emptyNumber)
                startupState.claimSent = os.clock()
                startupState.claimArrived = 0
            end
        end
    else
        startupState.claimArrived = 0
    end
    return false
end

local function nearbyBeeCount(root)
    local bees = workspace:FindFirstChild("Bees")
    if not bees then return 0 end
    local count = 0
    for _, bee in ipairs(bees:GetChildren()) do
        if bee:IsA("BasePart") and (bee.Position - root.Position).Magnitude <= 40 then
            count += 1
            if count >= 40 then return count end
        end
    end
    return count
end
local function beesNearPosition(position, radius)
    local bees = workspace:FindFirstChild("Bees")
    if not bees then return 0 end
    local count = 0
    for _, bee in ipairs(bees:GetChildren()) do
        if bee:IsA("BasePart") and (bee.Position - position).Magnitude <= radius then
            count += 1
        end
    end
    return count
end
local function groundApproachPosition(position, root)
    local exclusions = {}
    if player.Character then table.insert(exclusions, player.Character) end
    local monsters = workspace:FindFirstChild("Monsters")
    if monsters then table.insert(exclusions, monsters) end
    local bees = workspace:FindFirstChild("Bees")
    if bees then table.insert(exclusions, bees) end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = exclusions
    local cast = workspace:Raycast(position + Vector3.new(0, 15, 0),
        Vector3.new(0, -70, 0), params)
    return Vector3.new(position.X, cast and cast.Position.Y + 3 or root.Position.Y,
        position.Z)
end

startupState.liveWarningDisks = setmetatable({}, { __mode = "k" })
startupState.nilWarningDisks = {}
startupState.nilDiskSeen = setmetatable({}, { __mode = "k" })
startupState.lastNilDiskScanAt = 0
local function isWarningDisk(inst)
    return inst and inst.ClassName == "Part" and inst.Name == "WarningDisk"
end
if isMain() then
    connect(workspace.DescendantAdded, function(inst)
        if isWarningDisk(inst) then startupState.liveWarningDisks[inst] = true end
    end)
    connect(workspace.DescendantRemoving, function(inst)
        startupState.liveWarningDisks[inst] = nil
    end)
    -- Index existing disks after the panel is built, so a large workspace cannot
    -- hold the main's UI behind a synchronous descendant scan.
    task.spawn(function()
        while alive and not startupState.uiReady do task.wait(0.1) end
        if not alive then return end
        local ok, err = xpcall(function()
            for index, inst in ipairs(workspace:GetDescendants()) do
                if not alive then return end
                if isWarningDisk(inst) and inst.Parent then
                    startupState.liveWarningDisks[inst] = true
                end
                if index % 200 == 0 then task.wait() end
            end
        end, startupTraceback)
        mainStartup.diskScanReady = true
        if not ok then
            startupStage("main warning disk scan failed: " .. tostring(err))
            setStatus("Warning disk scan failed; new attacks will still be tracked.")
        end
    end)
end

local function warningDisksNear(beePosition)
    local result, seen = {}, {}
    local function add(inst)
        if seen[inst] or typeof(inst) ~= "Instance" or not inst.Parent then return end
        local ok, position = pcall(function() return inst.Position end)
        if ok and typeof(position) == "Vector3" and flat(position, beePosition) <= 70 then
            seen[inst] = true
            table.insert(result, inst)
        end
    end
    for inst in pairs(startupState.liveWarningDisks) do add(inst) end
    return result
end

local function web(method, url, headers, body)
    local requester = executorRequest()
    if typeof(requester) ~= "function" then
        return nil, "the executor cannot send web requests"
    end
    if startupState.hopStats then startupState.hopStats.robloxRequests += 1 end
    local ok, result = pcall(requester, {
        Url = url,
        Method = method,
        Headers = headers,
        Body = body
    })
    if not ok then
        return nil, "web request error: " .. tostring(result)
    end
    if type(result) ~= "table" then
        return nil, "web request returned a non-table response"
    end
    return result
end

local function writePresence(destinationJob)
    local key = presenceKey()
    if not key then return false, "room code is empty" end
    local payload = HttpService:JSONEncode({
        name = player.Name,
        job = destinationJob or game.JobId,
        origin = destinationJob and game.JobId or nil,
        place = game.PlaceId,
        players = #Players:GetPlayers(),
        main = isMain(),
        at = os.time()
    })
    local result = httpCall("POST", UPSTASH_REST_URL, HttpService:JSONEncode({"HSET", key, string.lower(player.Name), payload}))
    if not result.ok then
        return false, result.detail .. (result.body ~= "" and (": " .. string.sub(result.body, 1, 120)) or "; empty response")
    end
    local ok, envelope = pcall(function() return HttpService:JSONDecode(result.body) end)
    if not ok or type(envelope) ~= "table" or envelope.error
        or (envelope.result ~= 0 and envelope.result ~= 1) then
        return false, "Upstash did not confirm presence HSET"
    end
    return true
end

local rosterRefreshQueued = false
local function refreshPresenceAfterRosterChange()
    if isMain() or not alive or rosterRefreshQueued then return end
    rosterRefreshQueued = true
    task.spawn(function()
        task.wait(0.1)
        if not alive then rosterRefreshQueued = false; return end
        local ok, wrote, err = xpcall(writePresence, startupTraceback)
        rosterRefreshQueued = false
        if ok and wrote then
            startupState.lastPresenceUpdate = os.clock()
        else
            setStatus("Player count update failed: " .. tostring(ok and err or wrote))
        end
    end)
end
connect(Players.PlayerAdded, refreshPresenceAfterRosterChange)
connect(Players.PlayerRemoving, refreshPresenceAfterRosterChange)

local function readPresenceRoster()
    local entries, err = redisHashEntries("hgetall", presenceKey())
    if not entries then return nil, err end
    local roster = {}
    for name, raw in pairs(entries) do
        local ok, entry = pcall(function() return HttpService:JSONDecode(raw) end)
        if ok and type(entry) == "table" and type(entry.name) == "string"
            and string.lower(entry.name) == name and type(entry.job) == "string"
            and entry.job ~= "" and tonumber(entry.place) == game.PlaceId and tonumber(entry.at)
            and os.time() - tonumber(entry.at) >= -5
            and os.time() - tonumber(entry.at) <= startupState.PRESENCE_TTL_SECONDS then
            roster[name] = entry
        end
    end
    return roster
end

local function callHasOpenSlot(call)
    if call.job == game.JobId then return true end
    local key = presenceKey()
    if not key then return false, "room code is empty" end
    local name = type(call.who) == "string" and string.lower(call.who) or ""
    if name == "" then return false, "call has no alt username" end
    local response = httpCall("GET", redisUrl("hget", key) .. "/" .. urlEncode(name))
    if not response.ok then return false, "alt player count request failed: " .. tostring(response.detail) end
    local ok, envelope = pcall(function() return HttpService:JSONDecode(response.body) end)
    if not ok or type(envelope) ~= "table" or envelope.error then
        return false, "alt player count response was malformed"
    end
    if type(envelope.result) ~= "string" then return false, "alt presence is unavailable" end
    local decoded, presence = pcall(function() return HttpService:JSONDecode(envelope.result) end)
    if not decoded or type(presence) ~= "table" or type(presence.name) ~= "string"
        or string.lower(presence.name) ~= name or presence.job ~= call.job
        or tonumber(presence.place) ~= call.place then
        return false, "alt presence does not match the call"
    end
    local age = tonumber(presence.at) and os.time() - tonumber(presence.at)
    if not age or age < -5 or age > 20 then return false, "alt player count is stale" end
    local count = tonumber(presence.players)
    if not count or count < 1 or count % 1 ~= 0 then return false, "alt player count is invalid" end
    if count >= startupState.SERVER_CAPACITY then return false, "alt server is full" end
    return true
end

local function bestJoinableCall(data, roster, excludeCurrent)
    local picked, invalid = nil, nil
    for _, item in ipairs(callsFromStored(data)) do
        local call, reason = validateCall(item)
        if not call then
            invalid = reason
            if type(item) == "table" and item.job and item.at then
                startupState.rejectedCalls[tostring(item.job) .. "|" .. tostring(item.at)] = reason
            end
        elseif call.job ~= startupState.leftEmptyServer
            and (not excludeCurrent or call.job ~= game.JobId)
            and not startupState.rejectedCalls[call.job .. "|" .. tostring(call.at)] then
            local presence = roster and type(call.who) == "string" and roster[string.lower(call.who)]
            local age = presence and tonumber(presence.at) and os.time() - tonumber(presence.at)
            local count = presence and tonumber(presence.players)
            local joinable = call.job == game.JobId or (presence and presence.job == call.job
                and age and age >= -5 and age <= 20 and count and count >= 1
                and count % 1 == 0 and count < startupState.SERVER_CAPACITY)
            if joinable then
                local reward = stingersForKill(viciousKey(call.beeName))
                local bestReward = picked and stingersForKill(viciousKey(picked.beeName)) or -1
                if not picked or reward > bestReward
                    or (reward == bestReward and (call.at > picked.at
                        or (call.at == picked.at and (call.job .. tostring(call.who))
                            < (picked.job .. tostring(picked.who))))) then
                    picked = call
                end
            end
        end
    end
    return picked, invalid
end
startupState.serverRng = Random.new(player.UserId + os.time())
startupState.serverCache = { ids = {}, details = {}, expires = 0, cursor = nil,
    exhausted = false, generation = nil }
local savedCacheOk, savedCache = startupProtected("server cache setting", function()
    return TeleportService:GetTeleportSetting("VichopServerCache")
end)
if savedCacheOk and type(savedCache) == "string" then
    local decodedOk, decodedCache = pcall(function() return HttpService:JSONDecode(savedCache) end)
    if decodedOk and type(decodedCache) == "table" and type(decodedCache.ids) == "table"
        and tonumber(decodedCache.expiresAt) and tonumber(decodedCache.expiresAt) > os.time() then
        startupState.serverCache.ids = decodedCache.ids
        startupState.serverCache.details = type(decodedCache.details) == "table" and decodedCache.details or {}
        startupState.serverCache.expires = os.clock() + math.min(45, tonumber(decodedCache.expiresAt) - os.time())
        startupState.serverCache.cursor = type(decodedCache.cursor) == "string" and decodedCache.cursor or nil
        startupState.serverCache.exhausted = decodedCache.exhausted == true
        startupState.serverCache.generation = decodedCache.generation
    end
end
local function saveServerCache()
    local remaining = math.max(0, math.floor(startupState.serverCache.expires - os.clock()))
    local ok, encoded = pcall(function()
        return HttpService:JSONEncode({ ids = startupState.serverCache.ids, details = startupState.serverCache.details,
            expiresAt = os.time() + remaining, cursor = startupState.serverCache.cursor,
            exhausted = startupState.serverCache.exhausted, generation = startupState.serverCache.generation })
    end)
    if ok then
        pcall(function() TeleportService:SetTeleportSetting("VichopServerCache", encoded) end)
    end
end
local serverListRetryAt, serverListFailures = 0, 0
startupState.failedHopJobs = {}
startupState.pendingHopReservation = nil
startupState.RESERVATION_TTL_SECONDS = 120
startupState.HOP_START_TIMEOUT_SECONDS = 35
startupState.OCCUPANCY_TTL_SECONDS = 90
startupState.SEARCHED_TTL_SECONDS = 600
local function hopNamespace()
    return "vichop:" .. tostring(settings.roomCode) .. ":" .. tostring(game.PlaceId) .. ":"
end
local function hopLeaseKey(id) return hopNamespace() .. "lease:" .. id end
local function hopSearchedKey(id) return hopNamespace() .. "searched:" .. id end
local function redisEval(scriptText, keys, args)
    local command = { "EVAL", scriptText, #keys }
    for _, key in ipairs(keys) do table.insert(command, key) end
    for _, value in ipairs(args) do table.insert(command, value) end
    local result = httpCall("POST", UPSTASH_REST_URL, HttpService:JSONEncode(command))
    if not result.ok then return nil, result.detail end
    local ok, envelope = pcall(function() return HttpService:JSONDecode(result.body) end)
    if not ok or type(envelope) ~= "table" then return nil, "malformed Upstash EVAL response" end
    if envelope.error then return nil, "Upstash EVAL error: " .. tostring(envelope.error) end
    return envelope.result
end
startupState.releaseLeaseScript = [[
if redis.call('GET', KEYS[1]) == ARGV[1] then
  return redis.call('DEL', KEYS[1])
end
return 0
]]
local function releasePendingReservation()
    local pending = startupState.pendingHopReservation
    startupState.pendingHopReservation = nil
    if not pending then return end
    local result, err = redisEval(startupState.releaseLeaseScript, { hopLeaseKey(pending.id) },
        { pending.owner .. "|RESERVED" })
    if result == nil then warn("[Vichop] Could not release unused reservation: " .. tostring(err)) end
end
startupState.recentHopJobs = {}
local recentOk, recentSaved = startupProtected("recent hop history setting", function()
    return TeleportService:GetTeleportSetting("VichopRecentHopJobs")
end)
if recentOk and type(recentSaved) == "table" then
    for id, at in pairs(recentSaved) do
        if type(id) == "string" and tonumber(at) and os.time() - tonumber(at) < 600 then
            startupState.recentHopJobs[id] = tonumber(at)
        end
    end
end
local function validPublicJob(id)
    return type(id) == "string" and #id == 36
        and string.sub(id, 9, 9) == "-" and string.sub(id, 14, 14) == "-"
        and string.sub(id, 19, 19) == "-" and string.sub(id, 24, 24) == "-"
        and #string.gsub(id, "-", "") == 32
        and string.match(string.gsub(id, "-", ""), "^[%da-fA-F]+$") ~= nil
end
local function availableHopJob(id)
    return validPublicJob(id) and id ~= game.JobId
        and (not startupState.recentHopJobs[id] or os.time() - startupState.recentHopJobs[id] >= 600)
        and (not startupState.failedHopJobs[id] or os.clock() >= startupState.failedHopJobs[id])
end
local function rememberHopJob(id)
    if not id then return end
    startupState.recentHopJobs[id] = os.time()
    for old, at in pairs(startupState.recentHopJobs) do
        if os.time() - at >= 600 then startupState.recentHopJobs[old] = nil end
    end
    local ok, err = pcall(function()
        TeleportService:SetTeleportSetting("VichopRecentHopJobs", startupState.recentHopJobs)
    end)
    if not ok then warn("[Vichop] Recent hop history could not be saved: " .. tostring(err)) end
end
local function rejectHopJob(id)
    if not id or id == "" then return end
    startupState.failedHopJobs[id] = os.clock() + 120
    if startupState.serverCache.details then startupState.serverCache.details[id] = nil end
    for index = #startupState.serverCache.ids, 1, -1 do
        if startupState.serverCache.ids[index] == id then table.remove(startupState.serverCache.ids, index) end
    end
end
local function pruneSessionMaps()
    local now = os.clock()
    local wallNow = os.time()
    for id, untilAt in pairs(startupState.failedHopJobs) do
        if type(untilAt) ~= "number" or now >= untilAt then
            startupState.failedHopJobs[id] = nil
        end
    end
    for id, at in pairs(startupState.recentHopJobs) do
        if type(at) ~= "number" or wallNow - at >= 600 then
            startupState.recentHopJobs[id] = nil
        end
    end
    for index = #startupState.leaseStats.searchTimes, 1, -1 do
        local at = tonumber(startupState.leaseStats.searchTimes[index])
        if not at or wallNow - at > 60 or at > wallNow + 5 then
            table.remove(startupState.leaseStats.searchTimes, index)
        end
    end
    local liveIds = {}
    for _, id in ipairs(startupState.serverCache.ids) do liveIds[id] = true end
    for id in pairs(startupState.serverCache.details) do
        if not liveIds[id] then startupState.serverCache.details[id] = nil end
    end
    local rejectCount = 0
    for _ in pairs(startupState.rejectedCalls) do rejectCount += 1 end
    if rejectCount > 200 then startupState.rejectedCalls = {} end
end
startupState.reservePoolScript = [[
local n = #KEYS / 2
local start = tonumber(ARGV[3])
for offset = 0, n - 1 do
  local index = ((start + offset - 1) % n) + 1
  if redis.call('EXISTS', KEYS[index * 2]) == 0 then
    local value = redis.call('SET', KEYS[index * 2 - 1], ARGV[1] .. '|RESERVED', 'NX', 'EX', ARGV[2])
    if value then return index end
  end
end
return 0
]]
local reservationRetryAt, reservationFailures = 0, 0
local function reserveHopPool(ids)
    if #ids == 0 then return nil, "no eligible candidates" end
    local owner = tostring(player.UserId) .. ":" .. HttpService:GenerateGUID(false)
    local keys = {}
    for _, id in ipairs(ids) do
        table.insert(keys, hopLeaseKey(id))
        table.insert(keys, hopSearchedKey(id))
    end
    local index, err = redisEval(startupState.reservePoolScript, keys,
        { owner, startupState.RESERVATION_TTL_SECONDS, startupState.serverRng:NextInteger(1, #ids) })
    if index == nil then
        reservationFailures += 1
        reservationRetryAt = os.clock() + math.min(30, 2 ^ math.min(reservationFailures, 5))
        return nil, err
    end
    reservationFailures = 0
    reservationRetryAt = 0
    index = tonumber(index)
    if not index then return nil, "invalid reservation index" end
    if index == 0 then
        if startupState.hopStats then startupState.hopStats.conflicts += 1 end
        return nil, "all candidates are reserved, occupied, or searched"
    end
    if index < 1 or index > #ids or index % 1 ~= 0 then
        return nil, "out-of-range reservation index"
    end
    local id = ids[index]
    startupState.pendingHopReservation = { id = id, owner = owner, at = os.time() }
    return id
end
local function redisResult(command)
    local result = httpCall("POST", UPSTASH_REST_URL, HttpService:JSONEncode(command))
    if not result.ok then return nil, result.detail end
    local ok, envelope = pcall(function() return HttpService:JSONDecode(result.body) end)
    if not ok or type(envelope) ~= "table" or envelope.error then
        return nil, "invalid Upstash response"
    end
    return envelope.result
end
local function loadSharedServerCache()
    local value, err = redisResult({ "GET", hopNamespace() .. "public-cache" })
    if value == nil then return nil, err or "shared candidate cache is empty" end
    if type(value) ~= "string" then return nil, "shared candidate cache was malformed" end
    local ok, data = pcall(function() return HttpService:JSONDecode(value) end)
    if not ok or type(data) ~= "table" or type(data.ids) ~= "table"
        or type(data.details) ~= "table"
        or type(data.generation) ~= "string" or not tonumber(data.expiresAt)
        or tonumber(data.expiresAt) <= os.time() then
        return nil, "shared candidate cache was stale or malformed"
    end
    return data
end
local function freshCandidate(id, details)
    local item = type(details) == "table" and details[id]
    local playing = item and tonumber(item.playing)
    local capacity = item and tonumber(item.maxPlayers)
    local observed = item and tonumber(item.observedAt)
    return availableHopJob(id) and playing and playing >= 0
        and playing <= startupState.ALT_HOP_TARGET_MAX and capacity and capacity > playing
        and observed and os.time() - observed >= -5 and os.time() - observed <= 45
end
local function publishSharedServerCache()
    startupState.serverCache.generation = HttpService:GenerateGUID(false)
    local payload = HttpService:JSONEncode({ ids = startupState.serverCache.ids, details = startupState.serverCache.details,
        cursor = startupState.serverCache.cursor, generation = startupState.serverCache.generation,
        expiresAt = os.time() + 40 })
    local result, err = redisResult({ "SETEX", hopNamespace() .. "public-cache", 40, payload })
    if result ~= "OK" then return false, err or "shared cache write was not confirmed" end
    saveServerCache()
    return true
end
local function acquireCacheRefreshLock()
    local owner = tostring(player.UserId) .. ":" .. HttpService:GenerateGUID(false)
    local result, err = redisResult({ "SET", hopNamespace() .. "cache-refresh", owner,
        "NX", "EX", 15 })
    if result == "OK" then return owner end
    if result == nil and err then return nil, err end
    return nil, "another searcher is refreshing the server list"
end
local function releaseCacheRefreshLock(owner)
    if owner then
        redisEval(startupState.releaseLeaseScript, { hopNamespace() .. "cache-refresh" }, { owner })
    end
end
local function findLowPopulationServer(roster, depth)
    depth = depth or 0
    if os.clock() < reservationRetryAt then
        return nil, string.format("reservation retry in %.1fs", reservationRetryAt - os.clock())
    end
    roster = roster or startupState.cachedRoster or {}
    local occupiedBySearcher = {}
    for name, entry in pairs(roster) do
        if name ~= string.lower(player.Name) and type(entry) == "table"
            and not entry.main and type(entry.job) == "string"
            and tonumber(entry.at) and os.time() - tonumber(entry.at) <= startupState.PRESENCE_TTL_SECONDS then
            occupiedBySearcher[entry.job] = true
        end
    end
    local now = os.clock()
    if now < serverListRetryAt and #startupState.serverCache.ids == 0 then
        return nil, string.format("server list retry in %.1fs", serverListRetryAt - now)
    end
    if now >= startupState.serverCache.expires and #startupState.serverCache.ids > 0 then
        startupState.serverCache.ids = {}
        startupState.serverCache.details = {}
        startupState.serverCache.cursor = nil
        startupState.serverCache.exhausted = false
        saveServerCache()
    end
    local cacheRefreshOwner = nil
    if #startupState.serverCache.ids == 0 and not startupState.serverCache.exhausted then
        local shared = loadSharedServerCache()
        if shared and shared.generation ~= startupState.serverCache.generation then
            startupState.serverCache.ids = shared.ids
            startupState.serverCache.details = type(shared.details) == "table" and shared.details or {}
            startupState.serverCache.cursor = type(shared.cursor) == "string" and shared.cursor or nil
            startupState.serverCache.exhausted = startupState.serverCache.cursor == nil
            startupState.serverCache.generation = shared.generation
            startupState.serverCache.expires = os.clock() + math.min(40, tonumber(shared.expiresAt) - os.time())
            saveServerCache()
        end
        if #startupState.serverCache.ids == 0 and not startupState.serverCache.exhausted then
            local lockOwner, lockError = acquireCacheRefreshLock()
            if not lockOwner then return nil, lockError end
            cacheRefreshOwner = lockOwner
        end
    end
    local scanned = 0
    while #startupState.serverCache.ids == 0 and not startupState.serverCache.exhausted and scanned < 5 do
        if os.clock() < serverListRetryAt then break end
        local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId)
            .. "/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100"
        if startupState.serverCache.cursor then url ..= "&cursor=" .. HttpService:UrlEncode(startupState.serverCache.cursor) end
        local response, requestError = web("GET", url, { ["Accept"] = "application/json" })
        local status = response and tonumber(response.StatusCode or response.status_code or response.Status)
        if not response or not status or status < 200 or status >= 300 then
            releaseCacheRefreshLock(cacheRefreshOwner)
            serverListFailures += 1
            local delay = math.min(30, 2 ^ math.min(serverListFailures, 5))
            if status ~= 429 then delay = math.min(delay, 5) end
            local headers = response and (response.Headers or response.headers)
            local retryAfter = type(headers) == "table"
                and tonumber(headers["Retry-After"] or headers["retry-after"])
            if status == 429 and retryAfter then delay = math.max(delay, math.min(120, retryAfter)) end
            serverListRetryAt = os.clock() + delay + startupState.serverRng:NextNumber(0, 0.5)
            return nil, status and ("server-list HTTP " .. tostring(status))
                or (requestError or "server-list response had no HTTP status")
        end
        local decoded, page = pcall(function()
            return HttpService:JSONDecode(response.Body or response.body or "")
        end)
        if not decoded or type(page) ~= "table" or type(page.data) ~= "table"
            or (#page.data == 0 and next(page.data) ~= nil)
            or (page.nextPageCursor ~= nil and type(page.nextPageCursor) ~= "string") then
            releaseCacheRefreshLock(cacheRefreshOwner)
            serverListFailures += 1
            serverListRetryAt = os.clock() + math.min(10, 2 ^ math.min(serverListFailures, 4))
            return nil, "empty or malformed public server list"
        end
        serverListFailures = 0
        serverListRetryAt = 0
        scanned += 1
        local seen = {}
        for _, server in ipairs(page.data) do
            if type(server) == "table" then
                local id, playing, capacity = server.id, tonumber(server.playing), tonumber(server.maxPlayers)
                if availableHopJob(id) and not occupiedBySearcher[id]
                    and playing and playing >= 0 and playing % 1 == 0
                    and playing <= startupState.ALT_HOP_TARGET_MAX and capacity and capacity > playing
                    and not seen[id] then
                    seen[id] = true
                    table.insert(startupState.serverCache.ids, id)
                    startupState.serverCache.details[id] = { playing = playing, maxPlayers = capacity,
                        observedAt = os.time() }
                end
            end
        end
        startupState.serverCache.expires = os.clock() + 45
        local cursor = page.nextPageCursor
        startupState.serverCache.cursor = type(cursor) == "string" and cursor ~= "" and cursor or nil
        startupState.serverCache.exhausted = startupState.serverCache.cursor == nil
        saveServerCache()
    end
    if cacheRefreshOwner then
        local published, publishError = publishSharedServerCache()
        releaseCacheRefreshLock(cacheRefreshOwner)
        if not published then return nil, "shared cache unavailable: " .. tostring(publishError) end
    end
    if #startupState.serverCache.ids > 0 then
        local pool = {}
        for _, id in ipairs(startupState.serverCache.ids) do
            if freshCandidate(id, startupState.serverCache.details) and not occupiedBySearcher[id] then
                table.insert(pool, id)
            end
        end
        if #pool > 0 then
            local id, reserveError = reserveHopPool(pool)
            if id then return id end
            if reserveError ~= "all candidates are reserved, occupied, or searched" then
                return nil, "reservation unavailable: " .. tostring(reserveError)
            end
        end
        startupState.serverCache.ids = {}
        startupState.serverCache.details = {}
        saveServerCache()
    end
    if startupState.serverCache.cursor and depth < 2 then
        return findLowPopulationServer(roster, depth + 1)
    end
    if startupState.serverCache.exhausted then
        startupState.serverCache.cursor = nil
        startupState.serverCache.exhausted = false
        startupState.serverCache.expires = os.clock() + 10
        serverListRetryAt = math.max(serverListRetryAt, os.clock() + 10)
        saveServerCache()
        return nil, "no eligible public server found; refreshing the list shortly"
    end
    serverListRetryAt = math.max(serverListRetryAt, os.clock() + 0.5)
    return nil, "no eligible server in this batch; continuing with the next cursor"
end

startupState.currentLeaseOwner = nil
startupState.currentLeaseReady = false
startupState.duplicateCurrentServer = false
startupState.searchedThisJob = false
startupState.currentLeaseScript = [[
if redis.call('GET', KEYS[1]) == ARGV[1] then
  redis.call('SET', KEYS[1], ARGV[2], 'EX', ARGV[3])
  return 1
end
return 0
]]
startupState.markSearchedScript = [[
if redis.call('SET', KEYS[1], ARGV[1], 'NX', 'EX', ARGV[2]) then
  return redis.call('INCR', KEYS[2])
end
return 0
]]
local incomingOk, incomingRaw = startupProtected("incoming reservation setting", function()
    return TeleportService:GetTeleportSetting("VichopIncomingReservation")
end)
startupState.incomingReservation = nil
if incomingOk and type(incomingRaw) == "string" then
    local decodedOk, decoded = pcall(function() return HttpService:JSONDecode(incomingRaw) end)
    if decodedOk and type(decoded) == "table" and decoded.id == game.JobId
        and type(decoded.owner) == "string" and tonumber(decoded.startedAt)
        and os.time() - tonumber(decoded.startedAt) <= startupState.RESERVATION_TTL_SECONDS then
        startupState.incomingReservation = decoded
    end
end
local savedCurrentOk, savedCurrentRaw = startupProtected("current occupancy setting", function()
    return TeleportService:GetTeleportSetting("VichopCurrentLease")
end)
startupState.savedCurrentLease = nil
if savedCurrentOk and type(savedCurrentRaw) == "string" then
    local decodedOk, decoded = pcall(function() return HttpService:JSONDecode(savedCurrentRaw) end)
    if decodedOk and type(decoded) == "table" and decoded.id == game.JobId
        and type(decoded.owner) == "string" then
        startupState.savedCurrentLease = decoded
    end
end
startupState.leaseStats = { checked = 0, conflicts = 0, duplicateArrivals = 0,
    teleportFailures = 0, robloxRequests = 0, upstashRequests = 0,
    teleportSeconds = 0, teleportCount = 0, arrivalToHopSeconds = 0, departures = 0,
    uniqueShared = 0, searchTimes = {} }
local statsOk, statsRaw = startupProtected("hop statistics setting", function()
    return TeleportService:GetTeleportSetting("VichopHopStats")
end)
if statsOk and type(statsRaw) == "string" then
    local decodedOk, decoded = pcall(function() return HttpService:JSONDecode(statsRaw) end)
    if decodedOk and type(decoded) == "table" then
        for key in pairs(startupState.leaseStats) do
            if decoded[key] ~= nil then startupState.leaseStats[key] = decoded[key] end
        end
    end
end
if type(startupState.leaseStats.searchTimes) ~= "table" then startupState.leaseStats.searchTimes = {} end
startupStage("shared-state settings loaded")
startupState.hopStats = startupState.leaseStats
startupState.arrivalClock = os.clock()
startupState.firstDepartureRecorded = false
local function saveHopStats()
    local ok, encoded = pcall(function() return HttpService:JSONEncode(startupState.leaseStats) end)
    if ok then pcall(function() TeleportService:SetTeleportSetting("VichopHopStats", encoded) end) end
end
local function establishCurrentLease()
    if isMain() or startupState.currentLeaseReady then return true end
    local key = hopLeaseKey(game.JobId)
    if startupState.savedCurrentLease and not startupState.incomingReservation then
        local renewed, err = redisEval(startupState.currentLeaseScript, { key },
            { startupState.savedCurrentLease.owner .. "|OCCUPIED",
                startupState.savedCurrentLease.owner .. "|OCCUPIED", startupState.OCCUPANCY_TTL_SECONDS })
        if renewed == nil then return false, err end
        if tonumber(renewed) == 1 then
            startupState.currentLeaseOwner = startupState.savedCurrentLease.owner
            startupState.currentLeaseReady = true
        end
        startupState.savedCurrentLease = nil
    end
    if startupState.incomingReservation then
        local owner = startupState.incomingReservation.owner
        local promoted, err = redisEval(startupState.currentLeaseScript, { key },
            { owner .. "|RESERVED", owner .. "|OCCUPIED", startupState.OCCUPANCY_TTL_SECONDS })
        if promoted == nil then return false, err end
        if tonumber(promoted) == 1 then
            startupState.currentLeaseOwner = owner
            startupState.currentLeaseReady = true
            startupState.leaseStats.teleportCount += 1
            startupState.leaseStats.teleportSeconds += math.max(0, os.time() - tonumber(startupState.incomingReservation.startedAt))
            saveHopStats()
        else
            local held = httpCall("POST", UPSTASH_REST_URL,
                HttpService:JSONEncode({ "GET", key }))
            if held.ok then
                local readOk, value = pcall(function() return HttpService:JSONDecode(held.body) end)
                if readOk and type(value) == "table" and type(value.result) == "string" then
                    startupState.leaseStats.duplicateArrivals += 1
                    saveHopStats()
                end
            end
            startupState.incomingReservation = nil
        end
    end
    if not startupState.currentLeaseReady then
        local owner = tostring(player.UserId) .. ":" .. HttpService:GenerateGUID(false)
        local result = httpCall("POST", UPSTASH_REST_URL, HttpService:JSONEncode({
            "SET", key, owner .. "|OCCUPIED", "NX", "EX", startupState.OCCUPANCY_TTL_SECONDS
        }))
        if not result.ok then return false, result.detail end
        local ok, envelope = pcall(function() return HttpService:JSONDecode(result.body) end)
        if not ok or type(envelope) ~= "table" or envelope.error then
            return false, "invalid occupancy response"
        end
        if envelope.result ~= "OK" then
            if not startupState.duplicateCurrentServer then
                startupState.duplicateCurrentServer = true
                startupState.leaseStats.duplicateArrivals += 1
                saveHopStats()
            end
            startupState.currentLeaseReady = true
            return true
        end
        startupState.currentLeaseOwner = owner
        startupState.currentLeaseReady = true
    end
    startupState.incomingReservation = nil
    if startupState.currentLeaseOwner then
        pcall(function()
            TeleportService:SetTeleportSetting("VichopCurrentLease",
                HttpService:JSONEncode({ id = game.JobId, owner = startupState.currentLeaseOwner }))
        end)
    end
    pcall(function() TeleportService:SetTeleportSetting("VichopIncomingReservation", "") end)
    return true
end
local function renewCurrentLease()
    if isMain() or not startupState.currentLeaseOwner then return end
    local renewed, err = redisEval(startupState.currentLeaseScript, { hopLeaseKey(game.JobId) },
        { startupState.currentLeaseOwner .. "|OCCUPIED", startupState.currentLeaseOwner .. "|OCCUPIED", startupState.OCCUPANCY_TTL_SECONDS })
    if renewed == nil then
        warn("[Vichop] Occupancy renewal failed: " .. tostring(err))
    elseif tonumber(renewed) ~= 1 then
        startupState.currentLeaseReady = false
        startupState.currentLeaseOwner = nil
        warn("[Vichop] Occupancy lease expired; reacquiring before any hop.")
    end
end
local function recordCurrentSearch()
    if isMain() or startupState.searchedThisJob then return true end
    if not startupState.currentLeaseReady then return false, "occupancy has not been confirmed" end
    if startupState.duplicateCurrentServer then
        startupState.searchedThisJob = true
        return true
    end
    local result, err = redisEval(startupState.markSearchedScript,
        { hopSearchedKey(game.JobId), hopNamespace() .. "unique-count" },
        { player.Name, startupState.SEARCHED_TTL_SECONDS })
    if result == nil then return false, err end
    if tonumber(result) and tonumber(result) > 0 then
        startupState.leaseStats.uniqueShared = tonumber(result)
        startupState.leaseStats.checked += 1
        table.insert(startupState.leaseStats.searchTimes, os.time())
        for index = #startupState.leaseStats.searchTimes, 1, -1 do
            if os.time() - tonumber(startupState.leaseStats.searchTimes[index]) > 60 then
                table.remove(startupState.leaseStats.searchTimes, index)
            end
        end
    end
    startupState.searchedThisJob = true
    rememberHopJob(game.JobId)
    saveHopStats()
    return true
end
task.spawn(function()
    while alive do
        pcall(pruneSessionMaps)
        if not isMain() and startupState.currentLeaseReady then
            renewCurrentLease()
            local count = redisResult({ "GET", hopNamespace() .. "unique-count" })
            if tonumber(count) then startupState.leaseStats.uniqueShared = tonumber(count) end
            if startupState.updateUi then pcall(startupState.updateUi) end
        end
        task.wait(30)
    end
end)

local function shouldAltHop(roster)
    roster = roster or {}
    if startupState.duplicateCurrentServer then
        return true, "another active alt is already in this server"
    end
    local mine = string.lower(player.Name)
    local mainName = string.lower(settings.mainUsername)
    for _, other in ipairs(Players:GetPlayers()) do
        local otherName = string.lower(other.Name)
        if otherName == mainName then
            return true, "the main joined this server"
        end
    end
    if #Players:GetPlayers() >= startupState.SERVER_CAPACITY then
        return true, "this server is full"
    end
    for _, other in ipairs(Players:GetPlayers()) do
        local otherName = string.lower(other.Name)
        if other ~= player and otherName < mine and roster[otherName]
            and roster[otherName].job == game.JobId then
            return true, "another active alt is already in this server"
        end
    end
    return false
end

local function startServerHop(serverId, reason)
    if encounterActive() then
        traceEvent("blocked-teleport", "blocked server hop during phase " .. startupState.phase, 2)
        return false
    end
    if startupState.serverHopInProgress or (startupState.phase == "joining" and startupState.teleportStartedAt
        and os.clock() - startupState.teleportStartedAt < 12) or not availableHopJob(serverId)
        or not startupState.pendingHopReservation or startupState.pendingHopReservation.id ~= serverId
        or os.time() - (startupState.pendingHopReservation.at or 0) >= startupState.RESERVATION_TTL_SECONDS - 10 then
        return false
    end
    local saved, saveError = pcall(function()
        TeleportService:SetTeleportSetting("VichopIncomingReservation",
            HttpService:JSONEncode({ id = serverId, owner = startupState.pendingHopReservation.owner,
                startedAt = os.time() }))
    end)
    if not saved then
        releasePendingReservation()
        setStatus("Cannot retain the destination reservation across teleport: " .. tostring(saveError))
        return false
    end
    local destination = serverId
    startupState.phase = "joining"
    startupState.serverHopInProgress = true
    startupState.teleportPurpose = "server-hop"
    startupState.joinedJob = destination
    startupState.teleportStartedAt = os.clock()
    startupState.lastTeleport = os.clock()
    task.spawn(function()
        if not alive or not startupState.serverHopInProgress or startupState.joinedJob ~= destination then
            return
        end
        if not isMain() and startupState.hasPublishedCall then
            local clearOk, cleared, clearError = xpcall(clearOwnCall, startupTraceback)
            if not clearOk or not cleared then
                setStatus("Could not withdraw the old alt call before hopping: "
                    .. tostring(clearOk and clearError or cleared))
            end
        end
        local ok, err = pcall(function()
            local claim = startupState.pendingHopReservation
            if not claim or claim.id ~= serverId then error("destination reservation was lost") end
            local renewed, renewalError = redisEval(startupState.currentLeaseScript,
                { hopLeaseKey(serverId) },
                { claim.owner .. "|RESERVED", claim.owner .. "|RESERVED",
                    startupState.RESERVATION_TTL_SECONDS })
            if tonumber(renewed) ~= 1 then
                error("destination reservation could not be verified: " .. tostring(renewalError or renewed))
            end
            if startupState.hopStats and not isMain() and not startupState.firstDepartureRecorded then
                startupState.firstDepartureRecorded = true
                startupState.hopStats.departures += 1
                startupState.hopStats.arrivalToHopSeconds += math.max(0, os.clock() - startupState.arrivalClock)
                saveHopStats()
            end
            TeleportService:TeleportToPlaceInstance(game.PlaceId, serverId, player)
        end)
        if not alive or startupState.joinedJob ~= destination then
            return
        end
        if ok then
            setStatus("Server hop initiated: " .. tostring(reason)
                .. ". Random destination had 4 or fewer players when listed."
                .. " Potassium autoexec will restart Vichop after arrival.")
        else
            if startupState.hopStats then startupState.hopStats.teleportFailures += 1; saveHopStats() end
            rejectHopJob(serverId)
            releasePendingReservation()
            pcall(function() TeleportService:SetTeleportSetting("VichopIncomingReservation", "") end)
            startupState.phase = "idle"
            startupState.serverHopInProgress = false
            startupState.teleportPurpose = nil
            startupState.teleportStartedAt = nil
            startupState.joinedJob = nil
            if not isMain() then startupState.nextAltHopAllowedAt = os.clock() + startupState.ALT_HOP_RETRY_INTERVAL end
            task.spawn(writePresence)
            if isMain() then
                startupState.pendingHuntHop = true
            end
            setStatus("Server-hop initiation failed: " .. tostring(err))
        end
    end)
    return true
end

startupState.postHuntHopSearching = false
local tryJoin
startupState.prefetchBusy = false
startupState.prefetchedJob = nil
if not isMain() then
    startupState.prefetchBusy = true
    startupStage("searcher: prefetching public server candidates")
    task.spawn(function()
        while alive and game.PlaceId <= 0 do task.wait(0.1) end
        if alive then
            local ok, selected = startupProtected("public server prefetch", findLowPopulationServer)
            if ok and selected and startupState.pendingHopReservation
                and startupState.pendingHopReservation.id == selected then
                if searcherTargetReady and findTarget() then
                    releasePendingReservation()
                else
                    startupState.prefetchedJob = selected
                end
                startupStage("searcher: prefetched candidate reserved")
            elseif ok then
                startupStage("searcher: no prefetched candidate; discovery will retry")
            end
        end
        startupState.prefetchBusy = false
    end)
end
local function startPostHuntHop()
    if startupState.postHuntHopSearching or startupState.serverHopInProgress or not startupState.pendingHuntHop
        or os.clock() - startupState.lastPostHuntHopAttempt < 2 then
        return
    end
    startupState.postHuntHopSearching = true
    startupState.lastPostHuntHopAttempt = os.clock()
    task.spawn(function()
        local ok, err = xpcall(function()
        local roster, rosterError = readPresenceRoster()
        if not roster then
            setStatus("Post-hunt hop waiting: roster read failed: " .. tostring(rosterError))
            startupState.postHuntHopSearching = false
            return
        end
        local serverId, hopError = findLowPopulationServer(roster)
        if not serverId then
            setStatus("Post-hunt hop waiting: " .. tostring(hopError))
            startupState.postHuntHopSearching = false
            return
        end
        local latest, pollError = poll()
        if not latest then
            releasePendingReservation()
            setStatus("Post-hunt hop postponed because the call queue could not be checked: " .. tostring(pollError))
            startupState.postHuntHopSearching = false
            return
        end
        if not startupState.pendingHuntHop or startupState.phase ~= "idle" or encounterActive() then
            if encounterActive() then
                traceEvent("blocked-teleport", "blocked post-hunt hop during " .. startupState.phase, 2)
            end
            releasePendingReservation()
            startupState.postHuntHopSearching = false
            return
        end
        local freshRoster = roster
        if #callsFromStored(latest) > 0 then
            local rosterError
            freshRoster, rosterError = readPresenceRoster()
            if not freshRoster then
                releasePendingReservation()
                setStatus("Post-hunt hop postponed: alt player counts could not be checked: " .. tostring(rosterError))
                startupState.postHuntHopSearching = false
                return
            end
        end
        local queued = bestJoinableCall(latest, freshRoster, true)
        if queued and tryJoin and startupState.pendingHuntHop and startupState.phase == "idle" then
            releasePendingReservation()
            setStatus("A fresh alt call arrived during server selection. Joining that server first.")
            tryJoin(queued)
            startupState.postHuntHopSearching = false
            return
        end
        startupState.pendingHuntHop = false
        if not startServerHop(serverId, "the vicious bee is gone") then
            releasePendingReservation()
            startupState.pendingHuntHop = true
        end
        startupState.postHuntHopSearching = false
        end, startupTraceback)
        if not ok then
            if not startupState.serverHopInProgress then releasePendingReservation() end
            setStatus("Post-hunt hop error: " .. tostring(err))
        end
        startupState.postHuntHopSearching = false
    end)
end

startupState.coordinationFailures = 0
startupState.nextCoordinationAttempt = 0
local function runPresenceCycle()
    if startupState.presenceBusy or not alive then
        return
    end
    if isMain() and not (mainStartup.gameReady and mainStartup.diskScanReady) then return end
    if not isMain() and not searcherTargetReady then return end
    if not isMain() and os.clock() < startupState.nextCoordinationAttempt then return end
    local checkedTarget = not isMain() and findTarget() or nil
    if not isMain() and not startupState.serverHopInProgress then
        if not startupState.currentLeaseReady then
            startupState.presenceBusy = true
            local established, leaseError = establishCurrentLease()
            startupState.presenceBusy = false
            if not established then
                startupState.coordinationFailures += 1
                startupState.nextCoordinationAttempt = os.clock() + math.min(30, 2 ^ math.min(startupState.coordinationFailures, 5))
                setStatus("Waiting for shared occupancy: " .. tostring(leaseError))
                return
            end
        end
        if not startupState.searchedThisJob then
            startupState.presenceBusy = true
            local recorded, recordError = recordCurrentSearch()
            startupState.presenceBusy = false
            if not recorded then
                startupState.coordinationFailures += 1
                startupState.nextCoordinationAttempt = os.clock() + math.min(30, 2 ^ math.min(startupState.coordinationFailures, 5))
                setStatus("Could not record this search: " .. tostring(recordError))
                return
            end
        end
        startupState.coordinationFailures = 0
        startupState.nextCoordinationAttempt = 0
    end
    if startupState.serverHopInProgress and startupState.teleportStartedAt
        and os.clock() - startupState.teleportStartedAt >= 30
        and os.clock() - startupState.teleportStartedAt < startupState.HOP_START_TIMEOUT_SECONDS then
        setStatus("Server hop has not completed. Waiting briefly for Roblox before retrying.")
        return
    end
    if startupState.serverHopInProgress and startupState.teleportStartedAt
        and os.clock() - startupState.teleportStartedAt >= startupState.HOP_START_TIMEOUT_SECONDS then
        if startupState.hopStats then startupState.hopStats.teleportFailures += 1; saveHopStats() end
        rejectHopJob(startupState.joinedJob)
        releasePendingReservation()
        pcall(function() TeleportService:SetTeleportSetting("VichopIncomingReservation", "") end)
        if isMain() then startupState.pendingHuntHop = true end
        startupState.serverHopInProgress = false
        startupState.teleportPurpose = nil
        startupState.teleportStartedAt = nil
        startupState.joinedJob = nil
        startupState.phase = "idle"
        task.spawn(writePresence)
        setStatus("Server hop did not leave before the reservation expired. Retrying.")
    end
    local localIsMain = isMain()
    local mainHere = not localIsMain and Players:FindFirstChild(settings.mainUsername) ~= nil
    if not localIsMain and (mainHere or not checkedTarget
        or #Players:GetPlayers() >= startupState.SERVER_CAPACITY) then
        if #Players:GetPlayers() >= startupState.SERVER_CAPACITY
            and (startupState.lastPresenceUpdate == 0
                or os.clock() - startupState.lastPresenceUpdate >= 10) then
            local wrote, writeError = writePresence()
            startupState.lastPresenceUpdate = wrote and os.clock() or (os.clock() - 5)
            if not wrote then setStatus("Full-server player count update failed: " .. tostring(writeError)) end
        end
        if #Players:GetPlayers() >= startupState.SERVER_CAPACITY and startupState.hasPublishedCall
            and not startupState.callClearBusy
            and os.clock() - startupState.lastCallClearAttempt >= 10 then
            startupState.callClearBusy = true
            startupState.lastCallClearAttempt = os.clock()
            task.spawn(function()
                local ok, cleared, clearError = xpcall(clearOwnCall, startupTraceback)
                startupState.callClearBusy = false
                if not ok or not cleared then
                    setStatus("Could not withdraw the full-server call: " .. tostring(ok and clearError or cleared))
                end
            end)
        end
        if startupState.prefetchBusy then return end
        if startupState.serverHopInProgress or (not mainHere
            and #Players:GetPlayers() < startupState.SERVER_CAPACITY
            and os.clock() < startupState.testCallHoldUntil)
            or os.clock() < startupState.nextAltHopAllowedAt
            or os.clock() - startupState.lastAltHopAttempt < startupState.ALT_HOP_RETRY_INTERVAL
            or (not mainHere and os.clock() - (startupState.arrivalClock or os.clock())
                < startupState.ALT_MIN_STAY_SECONDS + (player.UserId % 6) * 2) then
            return
        end
        startupState.presenceBusy = true
        startupState.lastAltHopAttempt = os.clock()
        setStatus(mainHere and "Main joined. Choosing another server for this alt."
            or "No vicious target. Choosing a random low-population server.")
        local serverId, hopError = startupState.prefetchedJob, nil
        startupState.prefetchedJob = nil
        if not serverId then serverId, hopError = findLowPopulationServer() end
        if not serverId then
            if not mainHere and #Players:GetPlayers() < startupState.SERVER_CAPACITY and findTarget() then
                setStatus("A vicious target appeared before the fallback hop. Staying to call the main.")
            else
                setStatus("No eligible server yet: " .. tostring(hopError) .. ". Retrying discovery.")
            end
        elseif not mainHere and #Players:GetPlayers() < startupState.SERVER_CAPACITY and findTarget() then
            releasePendingReservation()
            setStatus("A vicious target appeared before the hop. Staying to call the main.")
        else
            if not isMain() then
                if not waitUntilServerReady() then
                    startupState.presenceBusy = false
                    return
                end
                if not mainHere and #Players:GetPlayers() < startupState.SERVER_CAPACITY and findTarget() then
                    releasePendingReservation()
                    setStatus("A vicious target appeared during the hop delay. Staying to call the main.")
                    startupState.presenceBusy = false
                    return
                end
            end
            if not startServerHop(serverId, mainHere and "the main joined this server" or "no vicious bee in this server") then
                releasePendingReservation()
            end
        end
        startupState.presenceBusy = false
        return
    end
    startupState.presenceBusy = true
    local presenceInterval = checkedTarget and 10 or startupState.PRESENCE_INTERVAL
    if startupState.lastPresenceUpdate == 0 or os.clock() - startupState.lastPresenceUpdate >= presenceInterval then
        local destinationJob = startupState.serverHopInProgress and startupState.teleportPurpose == "server-hop"
            and startupState.joinedJob ~= "" and startupState.joinedJob or nil
        local wrote, writeError = writePresence(destinationJob)
        if wrote then
            startupState.lastPresenceUpdate = os.clock()
        else
            startupState.lastPresenceUpdate = os.clock() - presenceInterval + 5
            setStatus("Presence update failed: " .. tostring(writeError))
        end
    end
    if localIsMain then
        startupState.presenceBusy = false
        return
    end
    local roster = startupState.cachedRoster
    if startupState.lastRosterRead == 0 or os.clock() - startupState.lastRosterRead >= 30 then
        local fresh, rosterError = readPresenceRoster()
        if fresh then
            roster = fresh
            startupState.cachedRoster = fresh
            startupState.lastRosterRead = os.clock()
        else
            setStatus("Server roster unavailable: " .. tostring(rosterError))
        end
    end
    local targetHere = findTarget()
    if targetHere and startupState.prefetchedJob then
        startupState.prefetchedJob = nil
        releasePendingReservation()
    end
    local shouldHop, reason = shouldAltHop(roster)
    local mainHasJoined = reason == "the main joined this server"
    if targetHere and not mainHasJoined and reason ~= "this server is full"
        and reason ~= "another active alt is already in this server"
        and os.clock() >= startupState.testCallHoldUntil then
        -- Keep the call fresh while the main finishes another Vicious Bee.
        startupState.presenceBusy = false
        return
    end
    if not shouldHop and startupState.VICHOP_MODE and not targetHere then
        shouldHop, reason = true, "no vicious bee in this server"
    end
    local retryInterval = startupState.VICHOP_MODE and startupState.ALT_HOP_RETRY_INTERVAL or 30
    if not shouldHop or startupState.serverHopInProgress or os.clock() < startupState.nextAltHopAllowedAt
        or os.clock() - startupState.lastAltHopAttempt < retryInterval
        or (not mainHasJoined and os.clock() - (startupState.arrivalClock or os.clock())
            < startupState.ALT_MIN_STAY_SECONDS + (player.UserId % 6) * 2)
        or (startupState.phase == "joining" and startupState.teleportStartedAt and os.clock() - startupState.teleportStartedAt < 12) then
        startupState.presenceBusy = false
        return
    end
    if not mainHasJoined and #Players:GetPlayers() < startupState.SERVER_CAPACITY
        and os.clock() < startupState.testCallHoldUntil then
        startupState.presenceBusy = false
        return
    end
    if not mainHasJoined and not startupState.duplicateCurrentServer
        and reason ~= "this server is full" and reason ~= "no vicious bee in this server" and startupState.hasPublishedCall
        and os.clock() - startupState.lastCallPublishedAt < 25 then
        startupState.presenceBusy = false
        return
    end
    startupState.lastAltHopAttempt = os.clock()
    if os.clock() - startupState.lastRosterRead > 2 then
        local fresh, rosterError = readPresenceRoster()
        if fresh then
            roster = fresh
            startupState.cachedRoster = fresh
            startupState.lastRosterRead = os.clock()
        else
            warn("[Vicious] Server roster unavailable; trying to hop anyway: " .. tostring(rosterError))
        end
    end
    setStatus("Finding a low-population server because " .. tostring(reason) .. ".")
    local serverId, hopError = findLowPopulationServer()
    if not serverId then
        setStatus("No eligible server yet: " .. tostring(hopError) .. ". Retrying discovery.")
    end
    if reason ~= "the main joined this server" and #Players:GetPlayers() < startupState.SERVER_CAPACITY
        and os.clock() < startupState.testCallHoldUntil then
        startupState.presenceBusy = false
        return
    end
    if reason ~= "the main joined this server" and not startupState.duplicateCurrentServer
        and reason ~= "this server is full" and reason ~= "no vicious bee in this server"
        and startupState.hasPublishedCall and os.clock() - startupState.lastCallPublishedAt < 25 then
        startupState.presenceBusy = false
        return
    end
    if reason == "no vicious bee in this server" and findTarget() then
        releasePendingReservation()
        setStatus("A vicious target appeared before the hop. Staying to send the main a call.")
        startupState.presenceBusy = false
        return
    end
    if serverId and not isMain() then
        if not waitUntilServerReady() then
            startupState.presenceBusy = false
            return
        end
        if reason == "no vicious bee in this server" and findTarget() then
            releasePendingReservation()
            setStatus("A vicious target appeared during the hop delay. Staying to call the main.")
            startupState.presenceBusy = false
            return
        end
    end
    if serverId and not startServerHop(serverId, reason) then releasePendingReservation() end
    startupState.presenceBusy = false
end

task.spawn(function()
    while alive do
        local ok, err = xpcall(runPresenceCycle, startupTraceback)
        if not ok then
            startupState.presenceBusy = false
            setStatus("Alt hop loop error: " .. tostring(err) .. ". Retrying.")
        end
        task.wait(1)
    end
end)

local function beginHunt(data)
    releaseHover()
    releaseApproach()
    restoreCombatSpeed()
    startupState.combatConfirmed = false
    startupState.combatHealthWas = nil
    startupState.combatLastHealth = nil
    startupState.combatPriorHealth = nil
    startupState.lastCombatActivityAt = 0
    startupState.completionStartedAt = 0
    startupState.activationStartedAt = 0
    startupState.approachAvoidTarget = nil
    startupState.approachAvoidUntil = 0
    startupState.warningOverride = false
    if startupState.phase == "joining" and startupState.teleportPurpose == "server-hop" then
        startupState.serverHopInProgress = false
        startupState.teleportPurpose = nil
        startupState.teleportStartedAt = nil
        startupState.joinedJob = nil
    end
    startupState.pendingHuntHop = false
    startupState.pendingHuntHopAt = 0
    startupState.nextBeeCountAt = 0
    startupState.lastBeeWaitStatusAt = 0
    startupState.huntStartedAt = os.clock()
    startupState.pepperRiseDone = false
    startupState.pepperRiseGoal = nil
    startupState.orbitAngle = 0
    startupState.encounterResolved = false
    startupState.targetLostAt = 0
    startupState.defeatAlertAt = nil
    local initialBeePosition, initialBee = findViciousBee()
    startupState.huntSawBee = initialBeePosition ~= nil
    startupState.lastBeeKey = initialBee and viciousKey(initialBee.Name) or viciousKey(data.beeName)
    if initialBee then recordBeeIdentity(initialBee) end
    startupState.lastBeeSeenAt = startupState.huntSawBee and startupState.huntStartedAt or 0
    startupState.fieldName = data.field
    startupState.activeCallKey = nil
    if typeof(data.x) == "number" and typeof(data.z) == "number" then
        startupState.thornGoal = Vector3.new(data.x, typeof(data.y) == "number" and data.y or 0, data.z)
    end
    startupState.phase = "claim"
    setStatus("In the server. Claiming a hive.")
end

tryJoin = function(data)
    if startupState.serverHopInProgress then return end
    if encounterActive() then
        traceEvent("blocked-teleport", "blocked teleport during phase " .. startupState.phase, 2)
        return
    end
    local call, why = validateCall(data)
    if not call then
        startupState.phase = "idle"
        setStatus("Invalid call: " .. tostring(why))
        if type(data) == "table" and data.job and data.at then
            startupState.rejectedCalls[tostring(data.job) .. "|" .. tostring(data.at)] = why
        end
        return
    end
    if startupState.rejectedCalls[call.job .. "|" .. tostring(call.at)] then
        return
    end
    if call.job ~= game.JobId and (not call.players or call.players >= startupState.SERVER_CAPACITY) then
        setStatus("Skipping " .. tostring(call.who or "alt") .. ": server has no open slot confirmed.")
        return
    end
    if call.job == game.JobId then
        if call.test then
            startupState.phase = "idle"
            startupState.teleportStartedAt = nil
            startupState.joinedJob = nil
            setStatus("Connection test passed: main is already in the alt server.")
            return
        end
        if startupState.phase == "idle" or startupState.phase == "joining" then
            beginHunt(call)
        elseif startupState.thornGoal == nil then
            startupState.thornGoal = Vector3.new(call.x, call.y, call.z)
            startupState.fieldName = call.field or startupState.fieldName
        end
        return
    end
    if startupState.phase == "joining" and startupState.teleportStartedAt and os.clock() - startupState.teleportStartedAt < 12 then
        return
    end
    if os.clock() - startupState.lastTeleport < 8 then
        return
    end
    startupState.lastTeleport = os.clock()
    startupState.teleportStartedAt = os.clock()
    startupState.teleportPurpose = "call"
    startupState.activeCallKey = call.job .. "|" .. tostring(call.at)
    startupState.serverHopInProgress = false
    startupState.joinedJob = call.job
    startupState.phase = "joining"
    startupState.fieldName = call.field
    startupState.thornGoal = Vector3.new(call.x, call.y, call.z)
    if not call.test then
        local pendingRecord = HttpService:JSONEncode({
            id = call.job .. "|" .. tostring(call.at) .. "|" .. tostring(call.who or ""),
            job = call.job, beeName = call.beeName, test = false
        })
        local saved, saveError = pcall(function()
            TeleportService:SetTeleportSetting("VichopPendingCall", pendingRecord)
        end)
        if not saved then warn("[Vichop] Could not save arrival counter: " .. tostring(saveError)) end
    end
    setStatus("Call accepted from " .. tostring(call.who or "alt") .. " for " .. tostring(call.field or "a field") .. ". Server " .. call.job .. ".")
    task.spawn(function()
        if not alive or startupState.phase ~= "joining" or startupState.joinedJob ~= call.job then
            return
        end
        local slotOpen, slotError = callHasOpenSlot(call)
        if not alive or startupState.phase ~= "joining" or startupState.joinedJob ~= call.job then
            return
        end
        if not slotOpen then
            if slotError == "alt server is full" or slotError == "alt presence does not match the call" then
                startupState.rejectedCalls[startupState.activeCallKey] = slotError
            end
            startupState.phase = "idle"
            startupState.teleportStartedAt = nil
            startupState.joinedJob = nil
            startupState.teleportPurpose = nil
            startupState.activeCallKey = nil
            pcall(function() TeleportService:SetTeleportSetting("VichopPendingCall", "") end)
            setStatus("Skipping " .. tostring(call.who) .. ": " .. tostring(slotError) .. ". Checking other calls.")
            return
        end
        startupState.teleportStartedAt = os.clock()
        local ok, err = pcall(function()
            TeleportService:TeleportToPlaceInstance(call.place, call.job, player)
        end)
        if not alive or startupState.phase ~= "joining" or startupState.joinedJob ~= call.job then
            return
        end
        if not ok then
            startupState.rejectedCalls[startupState.activeCallKey] = tostring(err)
            startupState.phase = "idle"
            startupState.teleportStartedAt = nil
            startupState.joinedJob = nil
            startupState.teleportPurpose = nil
            startupState.activeCallKey = nil
            pcall(function() TeleportService:SetTeleportSetting("VichopPendingCall", "") end)
            setStatus("Teleport initiation failed: " .. tostring(err))
        else
            setStatus((call.test and "Test teleport initiated to the alt server." or ("Teleport initiated to " .. call.job .. "."))
                .. " Potassium autoexec will restart Vichop after arrival.")
        end
    end)
end

connect(TeleportService.TeleportInitFailed, function(failedPlayer, result, message, failedPlaceId, teleportOptions)
    if failedPlayer ~= player or not startupState.teleportPurpose or not startupState.teleportStartedAt then
        return
    end
    if tonumber(failedPlaceId) and tonumber(failedPlaceId) ~= game.PlaceId then return end
    if typeof(teleportOptions) == "Instance" and teleportOptions:IsA("TeleportOptions") then
        local optionOk, instanceId = pcall(function() return teleportOptions.ServerInstanceId end)
        if optionOk and type(instanceId) == "string" and instanceId ~= ""
            and instanceId ~= startupState.joinedJob then return end
    end
    local failedJob = startupState.joinedJob
    local failedPurpose = startupState.teleportPurpose
    setStatus("Teleport failed after it started: " .. tostring(result) .. " " .. tostring(message))
    if failedPurpose == "call" then
        if startupState.activeCallKey then
            startupState.rejectedCalls[startupState.activeCallKey] = tostring(result)
        end
        pcall(function() TeleportService:SetTeleportSetting("VichopPendingCall", "") end)
    end
    startupState.activeCallKey = nil
    startupState.phase = "idle"
    startupState.teleportStartedAt = nil
    startupState.joinedJob = nil
    if failedPurpose == "server-hop" then
        if startupState.hopStats then startupState.hopStats.teleportFailures += 1; saveHopStats() end
        rejectHopJob(failedJob)
        releasePendingReservation()
        pcall(function() TeleportService:SetTeleportSetting("VichopIncomingReservation", "") end)
        if isMain() then startupState.pendingHuntHop = true end
    end
    if failedPurpose == "server-hop" and isMain() and not startupState.VICHOP_MODE then
        startupState.pendingHuntHop = true
    end
    startupState.serverHopInProgress = false
    startupState.teleportPurpose = nil
    if not isMain() then startupState.nextAltHopAllowedAt = os.clock() + startupState.ALT_HOP_RETRY_INTERVAL end
    task.spawn(writePresence)
end)

startupStage("heartbeat search loop connecting")
connect(RunService.Heartbeat, function()
    local loopOk, loopError = xpcall(function()
    if not alive then
        return
    end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if root then startupState.activeCharacterRoot = root end
    if settings.mainUsername == "" or settings.roomCode == "" then
        setStatus("Set the main username and a room code.")
        return
    end
    if isMain() then
        if not (mainStartup.gameReady and mainStartup.diskScanReady) then
            setStatus("Loading the game and character. Main will start automatically.")
            return
        end
        if startupState.statusText == "Loading the game and character. Main will start automatically." then
            setStatus("Main ready. Waiting for a Vicious Bee or alt call.")
        end
        local localPos, localBee = findViciousBee()
        if localPos then
            startupState.huntSawBee = true
            startupState.lastBeeSeenAt = os.clock()
            recordBeeIdentity(localBee)
            local beeHumanoid = localBee and localBee:FindFirstChildOfClass("Humanoid")
            local beeHealthValue = localBee and localBee:FindFirstChild("Health", true)
            local observedHealth = beeHumanoid and beeHumanoid.Health
                or (beeHealthValue and (beeHealthValue:IsA("NumberValue")
                    or beeHealthValue:IsA("IntValue")) and beeHealthValue.Value)
            if type(observedHealth) == "number" then
                if startupState.combatHealthWas == nil then startupState.combatHealthWas = observedHealth end
                startupState.combatPriorHealth = startupState.combatLastHealth
                startupState.combatLastHealth = observedHealth
            end
            local zone = fieldOf(localPos)
            startupState.thornGoal = localPos
            startupState.fieldName = (zone and zone.Name) or startupState.fieldName
            if startupState.phase == "idle" or (startupState.phase == "joining" and startupState.teleportPurpose == "server-hop") then
                beginHunt({
                    field = startupState.fieldName,
                    x = localPos.X,
                    y = localPos.Y,
                    z = localPos.Z
                })
                setStatus("Vicious bee in this server, in " .. tostring(startupState.fieldName) .. ".")
            end
        end
        local trackingBee = startupState.phase == "pepperRise" or startupState.phase == "thorn"
            or startupState.phase == "approach" or startupState.phase == "preHoverWait"
            or startupState.phase == "activate" or startupState.phase == "confirm" or startupState.phase == "circle"
        local finishHunt, confirmedKill = false, false
        if trackingBee and localPos and startupState.combatLastHealth ~= nil and startupState.combatLastHealth <= 0
            and startupState.phase ~= "completion" then
            startupState.phase = "completion"
            startupState.completionStartedAt = os.clock()
            releaseHover()
            releaseApproach()
            releaseTravel(root)
            traceEvent("phase", "phase -> completion (health at zero while the bee is still visible)", 1)
            setStatus("Vicious Bee health reached zero. Confirming the defeat.")
        elseif trackingBee and startupState.huntSawBee and not localPos then
            if startupState.targetLostAt == 0 then
                startupState.targetLostAt = os.clock()
                traceEvent("target-loss", "target lost during " .. startupState.phase, 2)
            end
            if os.clock() - startupState.targetLostAt >= 3 and startupState.phase ~= "completion" then
                startupState.phase = "completion"
                startupState.completionStartedAt = os.clock()
                releaseHover()
                releaseApproach()
                releaseTravel(root)
                local healthGone = startupState.combatLastHealth ~= nil and startupState.combatLastHealth <= 0
                traceEvent("phase", "phase -> completion (" .. (healthGone and "health at zero" or "bee absent") .. ")", 1)
                setStatus(healthGone and "Vicious Bee health reached zero. Confirming the defeat."
                    or "Vicious Bee not visible. Confirming it is gone before leaving.")
                return
            end
        elseif trackingBee and localPos then
            startupState.targetLostAt = 0
        elseif (startupState.phase == "claim" or startupState.phase == "field" or startupState.phase == "centerWait"
            or startupState.phase == "pepperRise" or startupState.phase == "thorn" or startupState.phase == "approach"
            or startupState.phase == "preHoverWait" or startupState.phase == "activate" or startupState.phase == "confirm"
            or startupState.phase == "circle") and not startupState.huntSawBee
            and os.clock() - startupState.huntStartedAt >= 10 then
            startupState.leftEmptyServer = game.JobId
            finishHunt = true
        end
        if startupState.phase == "completion" then
            confirmedKill = startupState.defeatAlertAt ~= nil
            if localPos and not confirmedKill then
                startupState.targetLostAt = 0
                local resumePepper = not startupState.pepperRiseDone
                    and string.lower(tostring(startupState.fieldName or "")) == "pepper patch"
                    and startupState.pepperRiseGoal ~= nil
                startupState.phase = resumePepper and "pepperRise" or "approach"
                traceEvent("phase", "bee returned during completion -> " .. startupState.phase, 1)
                setStatus(resumePepper and "Vicious Bee returned. Finishing the Pepper Patch climb before approaching."
                    or "Vicious Bee returned. Approaching again.")
                return
            end
            if confirmedKill then
                if os.clock() - startupState.defeatAlertAt >= 1 then
                    finishHunt = true
                else
                    return
                end
            elseif os.clock() - startupState.completionStartedAt >= 10 then
                finishHunt = true
            else
                return
            end
        end
        if finishHunt and not startupState.encounterResolved then
            startupState.encounterResolved = true
            if confirmedKill then
                startupState.sessionKills += 1
                startupState.sessionStats.killsTotal = startupState.sessionKills
                startupState.sessionStats.kills[startupState.lastBeeKey] = (tonumber(startupState.sessionStats.kills[startupState.lastBeeKey]) or 0) + 1
                recalculateStingers()
                traceEvent("kill", "kill recorded once: " .. tostring(startupState.lastBeeKey)
                    .. " session " .. tostring(startupState.sessionKills), 1)
            else
                traceEvent("despawn", "encounter ended without a confirmed kill", 1)
            end
            startupState.sessionStats.activeArrivalId = nil
            startupState.sessionStats.activeArrivalJob = nil
            startupState.sessionStats.activeArrivalKey = nil
            persistStats()
            startupState.phase = "idle"
            startupState.thornGoal = nil
            startupState.pepperRiseGoal = nil
            startupState.respawnReturnPending = false
            startupState.warningOverride = false
            startupState.targetLostAt = 0
            releaseHover()
            releaseApproach()
            restoreCombatSpeed()
            startupState.nextBeeCountAt = 0
            startupState.pendingHuntHop = false
            startupState.pendingHuntHopAt = os.clock()
            startupState.lastPoll = 0
            releaseTravel(root)
            if root and humanoid then humanoid:MoveTo(root.Position) end
            setStatus(confirmedKill and ("Vicious Bee defeat confirmed. Session kills: " .. tostring(startupState.sessionKills)
                .. ". Checking queued alt calls.") or "Encounter ended without a confirmed defeat. Checking queued alt calls.")
            startupState.huntSawBee = false
            return
        end
        if not startupState.mainPollBusy and os.clock() - startupState.lastPoll >= startupState.MAIN_POLL_INTERVAL
            and not encounterActive() then
            startupState.mainPollBusy = true
            startupState.lastPoll = os.clock()
            local joinTimeout = startupState.teleportPurpose == "server-hop" and startupState.HOP_START_TIMEOUT_SECONDS or 12
            if startupState.phase == "joining" and startupState.teleportStartedAt
                and os.clock() - startupState.teleportStartedAt >= joinTimeout and game.JobId ~= startupState.joinedJob then
                if startupState.teleportPurpose == "call" then
                    if startupState.activeCallKey then
                        startupState.rejectedCalls[startupState.activeCallKey] = "teleport timed out"
                    end
                    startupState.activeCallKey = nil
                    pcall(function() TeleportService:SetTeleportSetting("VichopPendingCall", "") end)
                end
                if startupState.teleportPurpose == "server-hop" then
                    if startupState.hopStats then startupState.hopStats.teleportFailures += 1; saveHopStats() end
                    rejectHopJob(startupState.joinedJob)
                    releasePendingReservation()
                    pcall(function() TeleportService:SetTeleportSetting("VichopIncomingReservation", "") end)
                end
                if startupState.teleportPurpose == "server-hop" and isMain() then
                    startupState.pendingHuntHop = true
                end
                startupState.phase = "idle"
                startupState.teleportStartedAt = nil
                startupState.joinedJob = nil
                startupState.serverHopInProgress = false
                startupState.teleportPurpose = nil
                setStatus("Teleport was started but this server did not change. Retrying.")
            end
            local polled, data, why = pcall(poll)
            startupState.mainPollBusy = false
            if not polled then
                setStatus("Main poll error: " .. tostring(data) .. ". Retrying.")
                return
            end
            if not alive or encounterActive() then
                if encounterActive() then
                    traceEvent("blocked-teleport", "blocked queued call after poll during " .. startupState.phase, 2)
                end
                return
            end
            if not data then
                if startupState.phase == "idle" then
                    setStatus("Main. " .. tostring(why) .. " on room " .. settings.roomCode .. ".")
                end
            else
                local roster = {}
                if #callsFromStored(data) > 0 then
                    local rosterError
                    roster, rosterError = readPresenceRoster()
                    if not roster then
                        setStatus("Main cannot check alt player counts: " .. tostring(rosterError) .. ". Retrying.")
                        return
                    end
                end
                local picked, invalid = bestJoinableCall(data, roster, startupState.pendingHuntHop)
                if picked then
                    tryJoin(picked)
                elseif startupState.pendingHuntHop and startupState.phase == "idle" and not startupState.VICHOP_MODE then
                    if os.clock() - startupState.pendingHuntHopAt >= startupState.POST_HUNT_QUEUE_GRACE then
                        startPostHuntHop()
                    else
                        setStatus("Vicious bee is gone. Checking for queued alt calls before hopping.")
                    end
                elseif startupState.phase == "idle" then
                    if startupState.VICHOP_MODE and not invalid then
                        setStatus("Main waiting for a fresh alt call.")
                    else
                        setStatus("Invalid call: " .. tostring(invalid or "no call stored"))
                    end
                end
            end
        end
        if not root or not humanoid or humanoid.Health <= 0 then
            if humanoid and humanoid.Health <= 0 then
                releaseHover()
                releaseTravel(root)
                releaseApproach()
                if startupState.phase == "pepperRise" or startupState.phase == "preHoverWait"
                    or startupState.phase == "circle" or startupState.phase == "confirm" then
                    startupState.phase = (not startupState.pepperRiseDone
                        and string.lower(tostring(startupState.fieldName or "")) == "pepper patch"
                        and startupState.pepperRiseGoal ~= nil) and "pepperRise" or "approach"
                end
            end
            return
        end
        if startupState.phase == "claim" then
            if claimHive(humanoid, root) then
                releaseTravel(root)
                local zone = fieldOf(root.Position)
                if zone and zone.Name then startupState.fieldName = zone.Name end
                startupState.pepperRiseDone = true
                startupState.pepperRiseGoal = nil
                startupState.phase = "approach"
                traceEvent("phase", "phase claim -> approach", 1)
                setStatus("Hive claimed. Moving directly to the Vicious Bee.")
            end
            return
        end
        if startupState.phase == "field" then
            local zones = workspace:FindFirstChild("FlowerZones")
            local zone = startupState.fieldName and zones and zones:FindFirstChild(startupState.fieldName)
            local part = fieldPart(zone)
            if not part then
                setStatus("Field " .. tostring(startupState.fieldName) .. " is not in this server.")
                return
            end
            local center = part.Position + Vector3.new(0, 5, 0)
            if (root.Position - center).Magnitude <= 6 then
                releaseTravel(root)
                startupState.phase = "centerWait"
                startupState.nextBeeCountAt = 0
                startupState.lastBeeWaitStatusAt = 0
                setStatus("At the field center. Waiting for at least 40 bees within 40 studs.")
            else
                setStatus("Tweening to the center of " .. tostring(startupState.fieldName or "the field") .. ".")
                tweenTo(root, humanoid, center)
            end
            return
        end
        if startupState.phase == "centerWait" then
            local zones = workspace:FindFirstChild("FlowerZones")
            local zone = startupState.fieldName and zones and zones:FindFirstChild(startupState.fieldName)
            local part = fieldPart(zone)
            if part and (root.Position - (part.Position + Vector3.new(0, 5, 0))).Magnitude > 8 then
                startupState.phase = "field"
                setStatus("Returning to the field center before waiting for bees.")
                return
            end
            if os.clock() < startupState.nextBeeCountAt then return end
            startupState.nextBeeCountAt = os.clock() + 0.5
            if startupState.thornGoal and #warningDisksNear(startupState.thornGoal) > 0 then
                startupState.warningOverride = true
                startupState.phase = "approach"
                setStatus("Vicious attack warning appeared. Skipping the bee wait and approaching the encounter.")
                return
            end
            local count = nearbyBeeCount(root)
            if count >= 40 then
                startupState.phase = "approach"
                setStatus("40 bees are nearby. Walking to the Vicious Bee or Waiting Thorn.")
            elseif os.clock() - startupState.lastBeeWaitStatusAt >= 3 then
                startupState.lastBeeWaitStatusAt = os.clock()
                setStatus("Waiting for nearby bees: " .. tostring(count) .. "/40 within 40 studs.")
            end
            return
        end
        if startupState.phase == "approach" or startupState.phase == "thorn" then
            releaseHover()
            local target = localPos
            if not target then
                releaseTravel(root)
                setStatus(startupState.huntSawBee and "Vicious Bee not visible. Holding the encounter."
                    or "No Vicious Bee yet. Leaving this server after 10 seconds if it does not appear.")
                return
            end
            releaseApproach()
            if (root.Position - target).Magnitude <= 4 then
                startupState.phase = "preHoverWait"
                startupState.activationStartedAt = os.clock()
                traceEvent("phase", "approach arrived -> preHoverWait", 1)
                setStatus("Tween completed at the Vicious Bee. Waiting 0.5 seconds before hovering.")
            else
                setStatus("Tweening directly to the Vicious Bee.")
                tweenTo(root, humanoid, target)
            end
            return
        end
        if startupState.phase == "preHoverWait" then
            if not localPos then
                releaseTravel(root)
                setStatus("Vicious Bee not visible. Holding the pre-hover delay.")
                return
            end
            if os.clock() - startupState.activationStartedAt >= 0.5 then
                startupState.phase = "circle"
                startupState.orbitTick = 0
                startupState.lastCombatActivityAt = os.clock()
                traceEvent("phase", "preHoverWait -> circle", 1)
                setStatus("Wait complete. Orbiting 20 studs above the Vicious Bee.")
            end
            return
        end
        if startupState.phase == "activate" then
            if not localPos then
                if os.clock() - startupState.activationStartedAt >= 20 then
                    startupState.phase = "approach"
                    setStatus("Activation timed out. Recalculating the path to the thorn.")
                else
                    setStatus("Activating the Waiting Thorn; waiting for the Vicious Bee.")
                end
                return
            end
            if (root.Position - localPos).Magnitude > 14 then
                startupState.phase = "approach"
                setStatus("Vicious Bee moved away. Recalculating approach.")
                return
            end
            startupState.phase = "approach"
            setStatus("Vicious Bee spawned. Tweening directly to it.")
            return
        end
        if startupState.phase == "confirm" then
            if not localPos or (root.Position - localPos).Magnitude > 16 then
                startupState.phase = "approach"
                setStatus("Combat target moved or disappeared. Approaching again.")
                return
            end
            local beesEngaged = beesNearPosition(localPos, 20) >= 5
            local attackSeen = #warningDisksNear(localPos) > 0
            local healthFalling = startupState.combatHealthWas ~= nil and startupState.combatLastHealth ~= nil
                and startupState.combatLastHealth < startupState.combatHealthWas
            if beesEngaged and (attackSeen or healthFalling) then
                startupState.combatConfirmed = true
                startupState.lastCombatActivityAt = os.clock()
                releaseApproach()
                startupState.phase = "circle"
                setStatus("Combat confirmed. Tweening 10 studs above the Vicious Bee.")
            elseif os.clock() - startupState.activationStartedAt >= 15 then
                startupState.phase = "approach"
                setStatus("Combat was not confirmed. Reapproaching instead of hovering.")
            end
            return
        end
        if startupState.phase == "circle" then
            local beePos = localPos
            if not beePos then
                releaseTravel(root)
                setStatus("Vicious Bee not visible. Holding the orbit.")
                return
            end
            if #warningDisksNear(beePos) > 0
                or (startupState.combatPriorHealth and startupState.combatLastHealth
                    and startupState.combatLastHealth < startupState.combatPriorHealth) then
                startupState.lastCombatActivityAt = os.clock()
            end
            local desired = beePos + Vector3.new(0, 20, 0)
            startupState.hoverRoot = root
            startupState.hoverHolding = true
            if root.Anchored then root.Anchored = false end
            if (root.Position - desired).Magnitude <= 0.25 then
                -- Keep the root unanchored so client physics continues replicating to the server.
                setStatus("Holding 20 studs above the Vicious Bee.")
            else
                setStatus("Tweening to 20 studs above the Vicious Bee.")
                tweenTo(root, humanoid, desired)
            end
            return
        end
    else
        if startupState.serverHopInProgress then
            return
        end
        if os.clock() - (startupState.lastRenderOffAt or 0) >= 5 then
            startupState.lastRenderOffAt = os.clock()
            pcall(function() RunService:Set3dRenderingEnabled(false) end)
        end
        if not searcherTargetReady then return end
        if os.clock() < startupState.nextAltScanAt then return end
        startupState.nextAltScanAt = os.clock() + 0.2
        local pos, _, bee = findTarget()
        if not pos then
            if startupState.hasPublishedCall and not startupState.lastPublishedWasTest then
                startupState.phase = "idle"
                startupState.lastPublish = 0
                if not startupState.callClearBusy and os.clock() - startupState.lastCallClearAttempt >= 10 then
                    startupState.callClearBusy = true
                    startupState.lastCallClearAttempt = os.clock()
                    task.spawn(function()
                        local ok, cleared, clearError = xpcall(clearOwnCall, startupTraceback)
                        startupState.callClearBusy = false
                        if not ok or not cleared then
                            setStatus("Could not withdraw the expired target call: " .. tostring(ok and clearError or cleared))
                        end
                    end)
                end
                setStatus("The vicious target disappeared. Clearing its old call and waiting.")
            elseif startupState.lastPublishedWasTest then
                startupState.phase = "seen"
            else
                local wasSeen = startupState.phase == "seen"
                startupState.phase = "idle"
                if not wasSeen then
                    setStatus("No Vicious Bee here. Finding another server.")
                end
            end
            return
        end
        local zone = fieldOf(pos)
        startupState.fieldName = zone and zone.Name or "Unknown"
        startupState.phase = "seen"
        if #Players:GetPlayers() >= startupState.SERVER_CAPACITY then
            startupState.phase = "idle"
            if startupState.hasPublishedCall and not startupState.callClearBusy
                and os.clock() - startupState.lastCallClearAttempt >= 10 then
                startupState.callClearBusy = true
                startupState.lastCallClearAttempt = os.clock()
                task.spawn(function()
                    local ok, cleared, clearError = xpcall(clearOwnCall, startupTraceback)
                    startupState.callClearBusy = false
                    if ok and cleared then
                        startupState.hasPublishedCall = false
                        startupState.lastPublishedWasTest = false
                    else
                        setStatus("Could not withdraw the full-server call: " .. tostring(ok and clearError or cleared))
                    end
                end)
            end
            setStatus("Server full (6/6). Skipping the call and hopping.")
            return
        end
        if startupState.lastPublish == 0 or os.clock() - startupState.lastPublish >= startupState.CALL_REFRESH_INTERVAL then
            startupState.lastPublish = os.clock()
            local attempted, sent, detail = pcall(publish, {
                who = player.Name,
                job = game.JobId,
                place = game.PlaceId,
                field = startupState.fieldName,
                x = pos.X,
                y = pos.Y,
                z = pos.Z,
                at = os.time(),
                beeName = bee and bee.Name or nil,
                players = #Players:GetPlayers()
            })
            if attempted and sent then
                setStatus("Vicious Bee found in " .. startupState.fieldName .. ". Main has been notified.")
            else
                startupState.lastPublish = os.clock() - (startupState.CALL_REFRESH_INTERVAL - 10)
                setStatus("Call failed: " .. tostring(attempted and detail or sent)
                    .. ". Retrying in about 10 seconds.")
            end
        end
    end
    end, startupTraceback)
    if not loopOk and alive and os.clock() - (startupState.lastHeartbeatErrorAt or -math.huge) >= 5 then
        startupState.lastHeartbeatErrorAt = os.clock()
        setStatus("Search loop error: " .. tostring(loopError))
        warn("[Vichop] Search loop error: " .. tostring(loopError))
    end
end)

startupStage("search loop connected; creating UI")
local uiRoot = nil
_G.ViciousCleanup = function()
    alive = false
    stopAntiAfk()
    releaseHover()
    releaseApproach()
    if startupState.pendingHopReservation and not startupState.serverHopInProgress then
        task.spawn(releasePendingReservation)
    end
    restoreCombatSpeed()
    if bootEnv.VichopBootJob == game.JobId then bootEnv.VichopBootAt = 0 end
    for _, connection in ipairs(connections) do
        pcall(function()
            connection:Disconnect()
        end)
    end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    releaseTravel(root)
    if uiRoot then pcall(function() uiRoot:Destroy() end) end
end

local UserInputService = game:GetService("UserInputService")
local function make(className, properties, parent)
    local object = Instance.new(className)
    for name, value in pairs(properties) do object[name] = value end
    object.Parent = parent
    return object
end

local gui = make("ScreenGui", {
    Name = "VichopPanel", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 300, ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, nil)
local guiParent = nil
if typeof(gethui) == "function" then
    local ok, result = startupProtected("executor UI parent", gethui)
    if ok then guiParent = result end
end
guiParent = guiParent or game:GetService("CoreGui")
if not startupProtected("CoreGui parenting", function() gui.Parent = guiParent end) then
    startupStage("CoreGui unavailable; waiting for PlayerGui")
    gui.Parent = player:WaitForChild("PlayerGui")
end
uiRoot = gui

local uiTheme = {
    purple = Color3.fromRGB(56, 16, 120),
    window = Color3.fromRGB(25, 25, 25),
    section = Color3.fromRGB(34, 34, 34),
    input = Color3.fromRGB(41, 41, 41),
    text = Color3.fromRGB(255, 255, 255),
    body = Color3.fromRGB(255, 255, 255),
    muted = Color3.fromRGB(255, 255, 255),
    font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold),
    bold = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold),
    radius = UDim.new(0, 10),
    panelRadius = UDim.new(0, 14),
    gap = 8,
    headerHeight = 36,
    bodyTextSize = 15,
    secondaryTextSize = 15,
    sectionTextSize = 15,
    buttonTextSize = 15,
    sectionDuration = 0.38 / 1.5,
    sectionTween = TweenInfo.new(0.38 / 1.5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
    openTween = TweenInfo.new(0.38 / 1.5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
}
local panel = make("Frame", {
    Name = "Panel", Size = UDim2.fromOffset(700, 510),
    Position = UDim2.new(0.5, -350, 0.5, -255),
    BackgroundColor3 = uiTheme.window, BorderSizePixel = 0
}, gui)
make("UICorner", { CornerRadius = uiTheme.panelRadius }, panel)
local panelScale = make("UIScale", { Scale = 0.985 }, panel)
TweenService:Create(panelScale, uiTheme.openTween, { Scale = 1 }):Play()
startupState.uiTheme = { panel = panel }
local titleBar = make("Frame", {
    Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = uiTheme.purple,
    BorderSizePixel = 0
}, panel)
make("UICorner", { CornerRadius = uiTheme.radius }, titleBar)
local title = make("TextLabel", {
    Size = UDim2.new(1, -28, 1, 0), Position = UDim2.fromOffset(14, 0),
    BackgroundTransparency = 1, Text = "VICHOP / " .. (isMain() and "Main" or "Searcher"),
    FontFace = uiTheme.bold, TextSize = 20, TextColor3 = uiTheme.text,
    TextXAlignment = Enum.TextXAlignment.Left
}, titleBar)
title.Active = true
local dragging, dragStart, panelStart = false, nil, nil
connect(title.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        panelStart = panel.Position
    end
end)
connect(UserInputService.InputChanged, function(input)
    if dragging and dragStart and panelStart
        and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        panel.Position = UDim2.new(panelStart.X.Scale, panelStart.X.Offset + delta.X,
            panelStart.Y.Scale, panelStart.Y.Offset + delta.Y)
    end
end)
connect(UserInputService.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

local statsScroll = make("ScrollingFrame", {
    Name = "Content", Size = UDim2.new(1, -16, 1, -66),
    Position = UDim2.fromOffset(8, 58), BackgroundTransparency = 1,
    BorderSizePixel = 0, ScrollBarThickness = 4,
    ScrollBarImageColor3 = uiTheme.purple, CanvasSize = UDim2.fromOffset(0, 0)
}, panel)
local bodyLayout = make("UIListLayout", {
    Padding = UDim.new(0, uiTheme.gap), SortOrder = Enum.SortOrder.LayoutOrder
}, statsScroll)
connect(bodyLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
    statsScroll.CanvasSize = UDim2.fromOffset(0, bodyLayout.AbsoluteContentSize.Y + 8)
end)
local function section(name, order, contentHeight, expanded)
    local holder = make("Frame", {
        Name = name, LayoutOrder = order,
        Size = UDim2.new(1, -8, 0, uiTheme.headerHeight + (expanded and contentHeight + 4 or 0)),
        BackgroundTransparency = 1, BorderSizePixel = 0
    }, statsScroll)
    local heading = make("TextButton", {
        Name = "Header", Size = UDim2.new(1, 0, 0, uiTheme.headerHeight),
        BackgroundColor3 = uiTheme.purple, BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "  " .. name,
        FontFace = uiTheme.bold, TextSize = uiTheme.sectionTextSize, TextColor3 = uiTheme.text,
        TextXAlignment = Enum.TextXAlignment.Left
    }, holder)
    make("UICorner", { CornerRadius = uiTheme.radius }, heading)
    local arrow = make("Frame", {
        Name = "Arrow", Size = UDim2.fromOffset(18, 18),
        Position = UDim2.new(1, -28, 0.5, -9),
        BackgroundTransparency = 1, Rotation = expanded and 0 or -90
    }, heading)
    for _, stroke in ipairs({
        { position = UDim2.fromOffset(6, 9), rotation = 45 },
        { position = UDim2.fromOffset(12, 9), rotation = -45 }
    }) do
        local line = make("Frame", {
            Size = UDim2.fromOffset(10, 2), Position = stroke.position,
            AnchorPoint = Vector2.new(0.5, 0.5), Rotation = stroke.rotation,
            BackgroundColor3 = uiTheme.text, BorderSizePixel = 0
        }, arrow)
        make("UICorner", { CornerRadius = UDim.new(1, 0) }, line)
    end
    local content = make("Frame", {
        Name = "Content", Position = UDim2.fromOffset(0, uiTheme.headerHeight + 4),
        Size = UDim2.new(1, 0, 0, contentHeight),
        BackgroundColor3 = uiTheme.section, BorderSizePixel = 0,
        Visible = expanded
    }, holder)
    make("UICorner", { CornerRadius = uiTheme.radius }, content)
    content.ClipsDescendants = true
    if not expanded then content.Size = UDim2.new(1, 0, 0, 0) end
    local sizeTween, contentTween, arrowTween
    local function resize(height)
        contentHeight = height
        if not sizeTween then
            content.Size = UDim2.new(1, 0, 0, expanded and height or 0)
            holder.Size = UDim2.new(1, -8, 0, uiTheme.headerHeight + (expanded and height + 4 or 0))
        end
    end
    connect(heading.MouseButton1Click, function()
        expanded = not expanded
        if sizeTween then sizeTween:Cancel() end
        if contentTween then contentTween:Cancel() end
        if arrowTween then arrowTween:Cancel() end
        content.Visible = true
        arrowTween = TweenService:Create(arrow, uiTheme.sectionTween, {
            Rotation = expanded and 0 or -90
        })
        sizeTween = TweenService:Create(holder, uiTheme.sectionTween, {
            Size = UDim2.new(1, -8, 0, uiTheme.headerHeight + (expanded and contentHeight + 4 or 0))
        })
        contentTween = TweenService:Create(content, uiTheme.sectionTween, {
            Size = UDim2.new(1, 0, 0, expanded and contentHeight or 0)
        })
        local thisTween = sizeTween
        arrowTween:Play()
        sizeTween:Play()
        contentTween:Play()
        task.delay(uiTheme.sectionDuration + 0.02, function()
            if sizeTween == thisTween then
                sizeTween, contentTween, arrowTween = nil, nil, nil
                if alive and content.Parent then
                    resize(contentHeight)
                    if not expanded then content.Visible = false end
                end
            end
        end)
    end)
    return content, resize
end
local configContent = section("Configuration", 1, 96, true)
local subtitle = make("TextLabel", {
    Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, 5),
    BackgroundTransparency = 1, Text = player.Name,
    FontFace = uiTheme.font, TextSize = uiTheme.secondaryTextSize, TextColor3 = uiTheme.muted,
    TextXAlignment = Enum.TextXAlignment.Left
}, configContent)
make("TextLabel", {
    Size = UDim2.fromOffset(80, 28), Position = UDim2.fromOffset(8, 25),
    BackgroundTransparency = 1, Text = "Room code",
    FontFace = uiTheme.font, TextSize = uiTheme.bodyTextSize, TextColor3 = uiTheme.body,
    TextXAlignment = Enum.TextXAlignment.Left
}, configContent)
local roomBox = make("TextBox", {
    Size = UDim2.new(1, -100, 0, 30), Position = UDim2.fromOffset(92, 24),
    BackgroundColor3 = uiTheme.input, BorderSizePixel = 0,
    Text = settings.roomCode, PlaceholderText = "Shared room code",
    FontFace = uiTheme.font, TextSize = uiTheme.bodyTextSize, TextColor3 = uiTheme.body,
    PlaceholderColor3 = uiTheme.muted, ClearTextOnFocus = false
}, configContent)
make("UICorner", { CornerRadius = uiTheme.radius }, roomBox)
connect(roomBox.FocusLost, function()
    local code = roomBox.Text:match("^%s*(.-)%s*$")
    if code == "" then
        roomBox.Text = settings.roomCode
        setStatus("Room code cannot be empty.")
        return
    end
    settings.roomCode = code
    writeSaved()
    setStatus("Room code set to " .. code .. ". Use the same code on all accounts.")
end)

local testButton = make("TextButton", {
    Size = UDim2.new(1, -16, 0, 31), Position = UDim2.fromOffset(8, 59),
    BackgroundColor3 = uiTheme.purple, BorderSizePixel = 0,
    AutoButtonColor = false,
    Text = "Bring Main (Test)", FontFace = uiTheme.bold,
    TextSize = uiTheme.buttonTextSize, TextColor3 = uiTheme.text
}, configContent)
make("UICorner", { CornerRadius = uiTheme.radius }, testButton)
connect(testButton.MouseButton1Click, function()
    if isMain() then
        setStatus("Run the test from an alt.")
        return
    end
    if startupState.serverHopInProgress then
        setStatus("Test unavailable while server hopping.")
        return
    end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then
        setStatus("Test failed: character not loaded.")
        return
    end
    startupState.testCallHoldUntil = os.clock() + 45
    setStatus("Sending a test call to the main.")
    task.spawn(function()
        local zone = fieldOf(root.Position)
        local ok, sent, detail = pcall(publish, {
            who = player.Name, job = game.JobId, place = game.PlaceId,
            field = zone and zone.Name or "Connection Test",
            x = root.Position.X, y = root.Position.Y, z = root.Position.Z,
            at = os.time(), test = true, players = #Players:GetPlayers()
        })
        if not ok or not sent then
            startupState.testCallHoldUntil = 0
            setStatus("Test call failed: " .. tostring(ok and detail or sent))
        else
            startupState.lastPublish = os.clock()
            setStatus("Test call sent; waiting for the main. " .. tostring(detail))
        end
    end)
end)

local summary = make("Frame", {
    Name = "Statistics", LayoutOrder = 2, Size = UDim2.new(1, -8, 0, 142),
    BackgroundColor3 = uiTheme.section, BorderSizePixel = 0
}, statsScroll)
make("UICorner", { CornerRadius = uiTheme.radius }, summary)
make("TextLabel", {
    Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 6),
    BackgroundTransparency = 1, Text = "Statistics", FontFace = uiTheme.bold,
    TextSize = uiTheme.sectionTextSize, TextColor3 = uiTheme.text, TextXAlignment = Enum.TextXAlignment.Left
}, summary)
make("TextLabel", {
    Size = UDim2.new(0.5, -16, 0, 18), Position = UDim2.fromOffset(10, 32),
    BackgroundTransparency = 1, Text = "Kills", FontFace = uiTheme.font,
    TextSize = uiTheme.bodyTextSize, TextColor3 = uiTheme.body, TextXAlignment = Enum.TextXAlignment.Left
}, summary)
make("TextLabel", {
    Size = UDim2.new(0.5, -16, 0, 18), Position = UDim2.new(0.5, 2, 0, 32),
    BackgroundTransparency = 1, Text = "Stingers / Hour", FontFace = uiTheme.font,
    TextSize = uiTheme.bodyTextSize, TextColor3 = uiTheme.body, TextXAlignment = Enum.TextXAlignment.Left
}, summary)
local killsLabel = make("TextLabel", {
    Size = UDim2.new(0.5, -16, 0, 31), Position = UDim2.fromOffset(10, 50),
    BackgroundTransparency = 1, FontFace = uiTheme.bold,
    TextSize = 24, TextColor3 = uiTheme.text,
    TextXAlignment = Enum.TextXAlignment.Left
}, summary)
local stingerLabel = make("TextLabel", {
    Size = UDim2.new(0.5, -16, 0, 31), Position = UDim2.new(0.5, 2, 0, 50),
    BackgroundTransparency = 1, FontFace = uiTheme.bold,
    TextSize = 24, TextColor3 = uiTheme.text,
    TextXAlignment = Enum.TextXAlignment.Left
}, summary)
local statsDetailLabel = make("TextLabel", {
    Size = UDim2.new(1, -20, 0, 46), Position = UDim2.fromOffset(10, 88),
    BackgroundTransparency = 1, FontFace = uiTheme.font,
    TextSize = uiTheme.bodyTextSize, TextColor3 = uiTheme.body,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top
}, summary)
local searchContent = section("Search Summary", 3, 116, false)
local hopStatsLabel = make("TextLabel", {
    Size = UDim2.new(1, -20, 1, -12), Position = UDim2.fromOffset(10, 6),
    BackgroundTransparency = 1, FontFace = uiTheme.font,
    TextSize = uiTheme.bodyTextSize, TextColor3 = uiTheme.body, TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top
}, searchContent)
local killsContent, setKilledHeight = section("Killed by Level", 4, 50, false)
local killsStatsLabel = make("TextLabel", {
    Size = UDim2.new(1, -20, 0, 40), Position = UDim2.fromOffset(10, 6),
    BackgroundTransparency = 1, FontFace = uiTheme.font,
    TextSize = uiTheme.bodyTextSize, TextColor3 = uiTheme.body,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top
}, killsContent)
local arrivalsContent, setArrivalHeight = section("Called / Teleported by Level", 5, 50, false)
local arrivalsStatsLabel = make("TextLabel", {
    Size = UDim2.new(1, -20, 0, 40), Position = UDim2.fromOffset(10, 6),
    BackgroundTransparency = 1, FontFace = uiTheme.font,
    TextSize = uiTheme.bodyTextSize, TextColor3 = uiTheme.body,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top
}, arrivalsContent)
local debugContent = section("Debug Log", 6, 122, true)
local statusLabel = make("TextLabel", {
    Size = UDim2.new(1, -20, 1, -16), Position = UDim2.fromOffset(10, 8),
    BackgroundTransparency = 1, FontFace = uiTheme.font,
    TextColor3 = uiTheme.body, TextSize = uiTheme.bodyTextSize,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd
}, debugContent)
local function breakdown(map)
    local keys = {}
    for key, count in pairs(map) do
        if tonumber(count) and tonumber(count) > 0 then table.insert(keys, key) end
    end
    table.sort(keys, function(a, b)
        local aGifted, bGifted = string.find(a, "Gifted", 1, true) ~= nil,
            string.find(b, "Gifted", 1, true) ~= nil
        if aGifted ~= bGifted then return not aGifted end
        local aLevel, bLevel = tonumber(string.match(a, "Lv(%d+)")), tonumber(string.match(b, "Lv(%d+)"))
        if aLevel and bLevel and aLevel ~= bLevel then return aLevel < bLevel end
        return a < b
    end)
    local lines = {}
    for _, key in ipairs(keys) do
        table.insert(lines, "  " .. key .. ": " .. tostring(map[key]))
    end
    if #lines == 0 then table.insert(lines, "  None yet") end
    return lines
end
startupState.updateUi = function()
    if not alive or not gui.Parent then return end
    killsLabel.Text = isMain() and tostring(startupState.sessionKills) or "—"
    stingerLabel.Text = isMain()
        and tostring(stingersPerHour(startupState.sessionStats.stingersGained)) or "—"
    statsDetailLabel.Text = isMain()
        and ("Called to: " .. tostring(startupState.sessionStats.arrivalsTotal)
            .. "    Stingers gained: " .. tostring(startupState.sessionStats.stingersGained)
            .. "\nIf every call was killed: " .. tostring(stingersPerHour(expectedArrivalStingers())) .. "/hr")
        or "Searcher active"
    local killedLines = breakdown(startupState.sessionStats.kills)
    local arrivalLines = breakdown(startupState.sessionStats.arrivals)
    local now = os.time()
    local perMinute = 0
    for _, at in ipairs(startupState.leaseStats.searchTimes) do
        if now - tonumber(at) <= 60 then perMinute += 1 end
    end
    hopStatsLabel.Text = string.format(
        "Servers checked this minute: %d   Unique servers: %d\n"
        .. "Average hop: %.1fs   Time before hop: %.1fs\n"
        .. "Repeat joins: %d   Alt conflicts: %d\n"
        .. "Server checks: %d   Relay requests: %d   Failed hops: %d",
        perMinute, tonumber(startupState.leaseStats.uniqueShared) or 0,
        startupState.leaseStats.teleportCount > 0 and startupState.leaseStats.teleportSeconds / startupState.leaseStats.teleportCount or 0,
        startupState.leaseStats.departures > 0 and startupState.leaseStats.arrivalToHopSeconds / startupState.leaseStats.departures or 0,
        startupState.leaseStats.duplicateArrivals, startupState.leaseStats.conflicts, startupState.leaseStats.robloxRequests,
        startupState.leaseStats.upstashRequests, startupState.leaseStats.teleportFailures)
    killsStatsLabel.Text = table.concat(killedLines, "\n")
    arrivalsStatsLabel.Text = table.concat(arrivalLines, "\n")
    local killedHeight = 22 * #killedLines + 14
    local arrivalHeight = 22 * #arrivalLines + 14
    killsStatsLabel.Size = UDim2.new(1, -20, 0, killedHeight - 8)
    arrivalsStatsLabel.Size = UDim2.new(1, -20, 0, arrivalHeight - 8)
    setKilledHeight(killedHeight)
    setArrivalHeight(arrivalHeight)
    statsScroll.CanvasSize = UDim2.fromOffset(0, bodyLayout.AbsoluteContentSize.Y + 8)
    statusLabel.Text = startupState.statusText
end
startupState.updateUi()
startupState.uiReady = true
startupStage("UI ready; initialization complete")
connect(UserInputService.InputBegan, function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.J then
        panel.Visible = not panel.Visible
        if panel.Visible then
            panelScale.Scale = 0.985
            TweenService:Create(panelScale, uiTheme.openTween, { Scale = 1 }):Play()
        end
    end
end)
