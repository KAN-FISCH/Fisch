local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
_G.__ShieldAutoReelVersion = (_G.__ShieldAutoReelVersion or 0) + 1
local myAutoReelVersion = _G.__ShieldAutoReelVersion
local cachedFishLib = nil
local cachedMutLib = nil
local function getSnapFishLib()
    if cachedFishLib then return cachedFishLib end
    pcall(function()
        local shared = ReplicatedStorage:FindFirstChild("shared")
        local modules = shared and shared:FindFirstChild("modules")
        local library = modules and modules:FindFirstChild("library")
        if library and library:IsA("ModuleScript") then
            local okLib, lib = pcall(require, library)
            if okLib and type(lib) == "table" then
                cachedFishLib = lib.fish or lib.Fish or lib
            end
        end
        if not cachedFishLib and library then
            local fishMod = library:FindFirstChild("fish")
            if fishMod and fishMod:IsA("ModuleScript") then
                local okFish, fishTbl = pcall(require, fishMod)
                if okFish and type(fishTbl) == "table" then
                    cachedFishLib = fishTbl
                end
            end
        end
    end)
    return cachedFishLib
end
local function getSnapMutLib()
    if cachedMutLib then return cachedMutLib end
    pcall(function()
        local shared = ReplicatedStorage:FindFirstChild("shared")
        local modules = shared and shared:FindFirstChild("modules")
        local fishing = modules and modules:FindFirstChild("fishing")
        local mutMod = fishing and fishing:FindFirstChild("mutations")
        if mutMod and mutMod:IsA("ModuleScript") then
            local okMut, mutTbl = pcall(require, mutMod)
            if okMut and type(mutTbl) == "table" then
                cachedMutLib = mutTbl
            end
        end
        if not cachedMutLib then
            local library = modules and modules:FindFirstChild("library")
            if library and library:IsA("ModuleScript") then
                local okLib, lib = pcall(require, library)
                if okLib and type(lib) == "table" and type(lib.mutations) == "table" then
                    cachedMutLib = lib.mutations
                end
            end
        end
    end)
    return cachedMutLib
end
task.spawn(function()
    task.wait(1)
    getSnapFishLib()
    getSnapMutLib()
end)
local function isAutoSnapEnabled()
    local gVar = _G.__var
    local envVar = getgenv and getgenv().__var
    return (gVar and gVar.AutoSnapEnabled == true) or (envVar and envVar.AutoSnapEnabled == true) or false
end
local function getSnapField(fieldName)
    local gVar = _G.__var
    local envVar = getgenv and getgenv().__var
    local v1 = gVar and gVar[fieldName]
    local v2 = envVar and envVar[fieldName]
    if type(v1) == "table" and next(v1) ~= nil then return v1 end
    if type(v2) == "table" and next(v2) ~= nil then return v2 end
    if type(v1) == "string" and v1 ~= "" then return v1 end
    if type(v2) == "string" and v2 ~= "" then return v2 end
    return v1 ~= nil and v1 or v2
end
local function checkSnapFilter(fishData)
    if not fishData then return true end
    local names, relics, rarities, mutations, traits = {}, {}, {}, {}, {}
    local targetManual = getSnapField("SnapTargetManual")
    if type(targetManual) == "string" and targetManual ~= "" then
        for t in string.gmatch(targetManual, "([^,]+)") do
            local trimmed = t:match("^%s*(.-)%s*$")
            if trimmed ~= "" then table.insert(names, trimmed:lower()) end
        end
    end
    local snapRelics = getSnapField("SnapRelics")
    if type(snapRelics) == "table" then
        for k, v in pairs(snapRelics) do
            if type(k) == "string" and v == true then table.insert(relics, k:lower())
            elseif type(v) == "string" and v ~= "" then table.insert(relics, v:lower()) end
        end
    end
    local snapRarity = getSnapField("SnapRarity")
    if type(snapRarity) == "table" then
        for k, v in pairs(snapRarity) do
            if type(k) == "string" and v == true then table.insert(rarities, k:lower())
            elseif type(v) == "string" and v ~= "" then table.insert(rarities, v:lower()) end
        end
    elseif type(snapRarity) == "string" and snapRarity ~= "" then
        table.insert(rarities, snapRarity:lower())
    end
    local snapMutations = getSnapField("SnapMutations")
    if type(snapMutations) == "table" then
        for k, v in pairs(snapMutations) do
            local val = (type(k) == "string" and v == true and k:lower()) or (type(v) == "string" and v ~= "" and v:lower())
            if val then
                if val == "shiny" or val == "sparkling" then table.insert(traits, val)
                else table.insert(mutations, val) end
            end
        end
    end
    local hasName = #names > 0
    local hasRelic = #relics > 0
    local hasRarity = #rarities > 0
    local hasMut = (#mutations > 0 or #traits > 0)
    if not hasName and not hasRelic and not hasRarity and not hasMut then return true end
    local fishName = tostring(fishData.Name or fishData.name or "Unknown")
    local fName = fishName:lower()
    local rarity = fishData.Rarity or fishData.rarity
    if not rarity then
        local fishTbl = getSnapFishLib()
        local info = fishTbl and (fishTbl[fishName] or (fishData.Id and fishTbl[fishData.Id]))
        if info then rarity = info.Rarity or info.rarity end
    end
    local fRarity = tostring(rarity or "Common"):lower()
    local nameMatch, relicMatch, rarityMatch, mutMatch = false, false, false, false
    for _, t in ipairs(names) do if fName:find(t, 1, true) then nameMatch = true break end end
    for _, t in ipairs(relics) do if fName:find(t, 1, true) then relicMatch = true break end end
    for _, t in ipairs(rarities) do if fRarity == t then rarityMatch = true break end end
    if hasMut then
        local traitOK = (#traits == 0)
        if not traitOK then
            for _, tr in ipairs(traits) do
                if (tr == "shiny" and fishData.Shiny) or (tr == "sparkling" and fishData.Sparkling) then traitOK = true break end
            end
        end
        local mutOK = (#mutations == 0)
        if not mutOK then
            local rawMut = fishData.Mutation
            local hasNoMut = (rawMut == nil or rawMut == "" or tostring(rawMut):lower() == "none")
            local mutLibData = getSnapMutLib()
            mutLibData = mutLibData and (mutLibData.Mutations or mutLibData)
            local mLower = hasNoMut and "" or tostring(rawMut):lower()
            local mDisplayLower = mLower
            if not hasNoMut and mutLibData and mutLibData[rawMut] and mutLibData[rawMut].Display then
                mDisplayLower = tostring(mutLibData[rawMut].Display):lower()
            end
            for _, t in ipairs(mutations) do
                if t == "none" then
                    if hasNoMut then mutOK = true break end
                elseif not hasNoMut and (mLower == t or mDisplayLower == t or mLower:find(t, 1, true) or mDisplayLower:find(t, 1, true)) then
                    mutOK = true
                    break
                end
            end
        end
        mutMatch = traitOK and mutOK
    end
    local targetFishOK = false
    if hasName and hasRarity then
        targetFishOK = (nameMatch or rarityMatch)
    elseif hasName then
        targetFishOK = nameMatch
    elseif hasRarity then
        targetFishOK = rarityMatch
    end
    local shouldKeep = false
    if (hasName or hasRarity) and hasMut then
        shouldKeep = targetFishOK and mutMatch
    elseif hasName or hasRarity then
        shouldKeep = targetFishOK
    elseif hasMut then
        shouldKeep = mutMatch
    end
    if hasRelic and relicMatch then
        shouldKeep = true
    end
    warn(string.format(
        "[AutoSnap] %s (%s) | Mut=%s Shiny=%s Spark=%s | Keep=%s -> %s",
        fishName, tostring(rarity or "Common"), tostring(fishData.Mutation or "None"),
        tostring(fishData.Shiny == true), tostring(fishData.Sparkling == true),
        tostring(shouldKeep), shouldKeep and "CATCH" or "CANCEL"
    ))
    return shouldKeep
end
_G.CheckSnapFilter = checkSnapFilter
task.spawn(function()
    local elapsed = 0
    while not ReplicatedStorage:FindFirstChild("client") and elapsed < 10 do
        task.wait(0.5)
        elapsed = elapsed + 0.5
    end
    if not ReplicatedStorage:FindFirstChild("client") then return end
    local ok, controller = pcall(require, ReplicatedStorage.client.legacyControllers.ReelController)
    if not ok or not controller then return end
    if not _G.__ShieldOriginalStartReel then
        _G.__ShieldOriginalStartReel = controller.StartReel
    end
    local shieldOriginalStartReel = _G.__ShieldOriginalStartReel
    if controller.Update then
        if not _G.__ShieldOriginalUpdate then
            _G.__ShieldOriginalUpdate = controller.Update
        end
        local oldUpdate = _G.__ShieldOriginalUpdate
        controller.Update = function(self, dt)
            local barMult = (_G.__var and _G.__var.barSize) or (_G.Config and _G.Config.barSize) or 1
            if barMult and barMult > 1 then
                if self.barScale then self.barScale = math.clamp(self.barScale * barMult, 0.05, 1) end
            end
            oldUpdate(self, dt)
            if not self.__shieldShouldSnap and _G.Config and _G.Config.AutoReel and _G.Config.ReelMode == "Legit" then
                self.fishPosition = self.barPosition
            end
        end
    end
    task.spawn(function()
        local playerGui = LocalPlayer:WaitForChild("PlayerGui")
        local function applyBarScale(gui)
            if not gui then return end
            local barMult = (_G.__var and _G.__var.barSize) or (_G.Config and _G.Config.barSize) or 1
            pcall(function()
                for _, obj in ipairs(gui:GetDescendants()) do
                    if obj:IsA("GuiObject") then
                        local n = obj.Name:lower()
                        if (n == "playerbar" or n == "player_bar" or n == "whitebar" or n == "catchbar") and not obj:FindFirstChild("fish") and not obj:FindFirstChild("Fish") then
                            local baseSize = obj:GetAttribute("BaseSizeXScale")
                            if not baseSize then
                                baseSize = obj.Size.X.Scale
                                if baseSize > 0 then
                                    obj:SetAttribute("BaseSizeXScale", baseSize)
                                end
                            end
                            if baseSize and baseSize > 0 then
                                if barMult and barMult > 1 then
                                    obj.Size = UDim2.new(math.clamp(baseSize * barMult, 0.02, 1), obj.Size.X.Offset, obj.Size.Y.Scale, obj.Size.Y.Offset)
                                else
                                    obj.Size = UDim2.new(baseSize, obj.Size.X.Offset, obj.Size.Y.Scale, obj.Size.Y.Offset)
                                end
                            end
                        end
                    end
                end
            end)
        end
        local function onReelGui(rGui)
            if not rGui then return end
            rGui:GetPropertyChangedSignal("Enabled"):Connect(function()
                if rGui.Enabled then applyBarScale(rGui) end
            end)
            if rGui.Enabled then applyBarScale(rGui) end
        end
        local rGui = playerGui:FindFirstChild("reel") or playerGui:FindFirstChild("Reel")
        if rGui then onReelGui(rGui) end
        playerGui.ChildAdded:Connect(function(child)
            if child.Name == "reel" or child.Name == "Reel" then
                onReelGui(child)
            end
        end)
    end)
    controller.StartReel = function(data)
        if not data or not _G.Config then
            return shieldOriginalStartReel(data)
        end
        local myReelTick = tick()
        _G.IsReeling = true
        _G.ReelStartTick = myReelTick
        if _G.ShowCatchNotification and data.fish then
            task.spawn(_G.ShowCatchNotification, data.fish)
        end
        if data.fish then
            local fish = data.fish
            local mutStr = tostring(fish.Mutation or ""):lower()
            local fishName = tostring(fish.Name or fish):lower()
            if mutStr:find("shady", 1, true) or mutStr:find("sludge", 1, true) or fishName:find("shady", 1, true) or fishName:find("sludge", 1, true) then
                _G.ShadyInInventory = true
                _G.LastShadyStartReelTime = tick()
            end
        end
        local ok, instance = pcall(shieldOriginalStartReel, data)
        if not ok or not instance then
            if _G.ReelStartTick == myReelTick then
                _G.IsReeling = false
            end
            return instance
        end
        local barMult = (_G.__var and _G.__var.barSize) or (_G.Config and _G.Config.barSize) or 1
        if barMult and barMult > 1 then
            pcall(function()
                if instance.barScale then instance.barScale = math.clamp(instance.barScale * barMult, 0.05, 1) end
            end)
        end
        _G.LastCatchTick = tick()
        local snapEnabledInit = isAutoSnapEnabled()
        if snapEnabledInit or (_G.Config and (_G.Config.InstantReel or _G.Config.AutoPerfectCatch)) then
            local perfectChance = 100
            if type(_G.Config.PerfectCatchChance) == "number" then
                perfectChance = _G.Config.PerfectCatchChance
            elseif type(_G.Config.perfectCatchEnabled) == "number" then
                perfectChance = _G.Config.perfectCatchEnabled
            end
            local isPerfect = (math.random(100) <= perfectChance)
            instance.perfect = isPerfect
            task.spawn(function()
                local char = LocalPlayer.Character
                if not char then return end
                if not char:GetAttribute("Reeling") then
                    local reelTimeout = 3
                    local t = 0
                    local reeling = false
                    local conn = char:GetAttributeChangedSignal("Reeling"):Connect(function()
                        reeling = char:GetAttribute("Reeling")
                    end)
                    while not reeling and not char:GetAttribute("Reeling") and t < reelTimeout do
                        task.wait(0.05)
                        t = t + 0.05
                    end
                    conn:Disconnect()
                end
                if not instance.ready then
                    local readyTimeout = 3
                    local t = 0
                    local isReady = false
                    if instance.OnReady then
                        local conn = instance.OnReady:Connect(function() isReady = true end)
                        while not isReady and not instance.ready and t < readyTimeout do
                            task.wait(0.05)
                            t = t + 0.05
                        end
                        conn:Disconnect()
                    else
                        while not instance.ready and t < readyTimeout do
                            task.wait(0.05)
                            t = t + 0.05
                        end
                    end
                end
                local shouldSnap = false
                if isAutoSnapEnabled() then
                    local fishObj = data.fish or (type(instance) == "table" and instance.fish)
                    local okSnap, shouldKeep = pcall(checkSnapFilter, fishObj)
                    if okSnap and shouldKeep == false then
                        shouldSnap = true
                    elseif not okSnap then
                        warn("[AutoSnap] Filter error: " .. tostring(shouldKeep))
                    end
                end
                if shouldSnap or (_G.Config and _G.Config.InstantReel) then
                    if type(instance) == "table" then
                        instance.__shieldShouldSnap = shouldSnap
                    end
                    task.wait(0.28)
                    instance.active = true
                    instance.ready = true
                    local isBreakStreak = false
                    if shouldSnap then
                        isBreakStreak = true
                        if _G.Config then
                            _G.Config.BreakStreakCurrent = 0
                        end
                    elseif _G.Config and _G.Config.BreakStreakEnabled then
                    if not shouldSnap and _G.Config and _G.Config.BreakStreakEnabled then
                        local gameStreak = 0
                        pcall(function()
                            local ps = workspace:FindFirstChild("PlayerStats")
                            local pf = ps and ps:FindFirstChild(LocalPlayer.Name)
                            local tf = pf and (pf:FindFirstChild("T") and pf.T:FindFirstChild(LocalPlayer.Name) or pf)
                            local stats = tf and (tf:FindFirstChild("Stats") or tf)
                            if stats then
                                local sVal = stats:FindFirstChild("tracker_streak") or stats:FindFirstChild("streak")
                                if sVal then gameStreak = sVal.Value end
                            end
                        end)
                        local currentStreak = (gameStreak > 0) and gameStreak or (_G.LocalCurrentStreak or _G.Config.BreakStreakCurrent or 0)
                        _G.Config.BreakStreakCurrent = currentStreak + 1
                        local targetStreak = _G.Config.BreakStreakCount or 10
                        if _G.Config.BreakStreakCurrent >= targetStreak then
                            isBreakStreak = true
                            _G.Config.BreakStreakCurrent = 0
                        end
                    end
                    pcall(function()
                        if isBreakStreak then
                        if shouldSnap then
                            _G.LocalReelsBroken = (_G.LocalReelsBroken or 0) + 1
                            _G.LocalCurrentStreak = 0
                            if _G.Config then
                                _G.Config.BreakStreakCurrent = 0
                            end
                            instance.perfect = false
                            instance.progress = 0
                            if typeof(instance.Finish) == "function" then
                                instance:Finish(false)
                            elseif typeof(instance.EndMinigame) == "function" then
                                instance:EndMinigame(false)
                            elseif instance.OnReelFinished then
                                instance.OnReelFinished:Fire(false)
                            end
                        elseif isBreakStreak then
                            _G.LocalReelsBroken = (_G.LocalReelsBroken or 0) + 1
                            _G.LocalCurrentStreak = 0
                            instance.perfect = false
                            instance.progress = 0
                            if typeof(instance.Finish) == "function" then
                                instance:Finish(false)
                            elseif typeof(instance.EndMinigame) == "function" then
                                instance:EndMinigame(false)
                            elseif instance.OnReelFinished then
                                instance.OnReelFinished:Fire(false)
                            end
                        else
                            _G.LocalFishCaught = (_G.LocalFishCaught or 0) + 1
                            _G.LocalCurrentStreak = (_G.LocalCurrentStreak or 0) + 1
                            if instance.perfect then
                                _G.LocalPerfectCatches = (_G.LocalPerfectCatches or 0) + 1
                            end

                            -- Auto Lullaby / Metronome Passive (Zenith Hub Style)
                            pcall(function()
                                local tool = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
                                local isLullaby = tool and tool.Name:lower():find("lullaby")
                                local isMetronome = (instance.reel and instance.reel:FindFirstChild("bar") 
                                    and instance.reel.bar:FindFirstChild("Details") 
                                    and instance.reel.bar.Details:FindFirstChild("Metronome")) or isLullaby

                                if _G.Config and (_G.Config.AutoMetronome or _G.Config.AutoLullaby) and isMetronome then
                                    local mode = _G.Config.LullabyMode or "Rage (100 Hits)"
                                    local hits = tonumber(_G.Config.LullabyHitCount) or 100
                                    local misses = tonumber(_G.Config.LullabyMissCount) or 0
                                    
                                    local net = ReplicatedStorage:FindFirstChild("packages") and ReplicatedStorage.packages:FindFirstChild("Net")
                                    local remote = net and net:FindFirstChild("RE/MetronomeBuff/Input")

                                    if mode == "Rage (100 Hits)" or mode == "Custom Hits" then
                                        if remote then
                                            task.spawn(function()
                                                for i = 1, hits do
                                                    remote:FireServer(true)
                                                    task.wait(0.01)
                                                end
                                            end)
                                        end
                                        if instance.BuildEndingData then
                                            local oldInvoke = instance.BuildEndingData.InvokeAsync
                                            instance.BuildEndingData.InvokeAsync = function(self)
                                                local data = oldInvoke(self)
                                                if typeof(data) == "table" then
                                                    data.Lullaby_HitCount = hits
                                                    data.Lullaby_MissCount = misses
                                                end
                                                return data
                                            end
                                        end
                                    elseif mode == "Legit" then
                                        if remote then
                                            remote:FireServer(true)
                                        end
                                        if instance.BuildEndingData then
                                            local oldInvoke = instance.BuildEndingData.InvokeAsync
                                            instance.BuildEndingData.InvokeAsync = function(self)
                                                local data = oldInvoke(self)
                                                if typeof(data) == "table" then
                                                    data.Lullaby_HitCount = math.max(1, hits)
                                                    data.Lullaby_MissCount = misses
                                                end
                                                return data
                                            end
                                        end
                                    end
                                end
                            end)

                            instance.progress = 100
                            if typeof(instance.Finish) == "function" then
                                instance:Finish(true)
                            elseif typeof(instance.EndMinigame) == "function" then
                                instance:EndMinigame(true)
                            elseif instance.OnReelFinished then
                                instance.OnReelFinished:Fire(true)
                            end
                        end
                    end)
                    task.wait(0.05)
                    if _G.ReelStartTick == myReelTick then
                        _G.IsReeling = false
                        _G.LastCatchTick = 0
                        if _G.ResetAutoCastState then pcall(_G.ResetAutoCastState, true) end
                    end
                    return
                end
                if _G.ReelStartTick == myReelTick then
                    _G.IsReeling = false
                end
            end)
            return instance
        end
        if _G.ReelStartTick == myReelTick then
            _G.IsReeling = false
        end
        return instance
    end
    task.spawn(function()
        while myAutoReelVersion == _G.__ShieldAutoReelVersion do
            task.wait(5)
            if myAutoReelVersion ~= _G.__ShieldAutoReelVersion then break end
            if _G.IsReeling and _G.ReelStartTick and (tick() - _G.ReelStartTick > 10) then
                _G.IsReeling = false
                _G.LastCatchTick = 0
                if _G.ResetAutoCastState then pcall(_G.ResetAutoCastState, true) end
            end
        end
    end)
end)
local function dropAndReel()
    task.wait(0.3)
    pcall(function()
        local events = ReplicatedStorage:FindFirstChild("events")
        if events then
            local dropRod = events:FindFirstChild("drop_bobber") or events:FindFirstChild("DropBobber")
            if dropRod then dropRod:FireServer() end
        end
    end)
end
LocalPlayer.CharacterAdded:Connect(function()
    task.wait(1)
    dropAndReel()
end)
if LocalPlayer.Character then
    task.spawn(dropAndReel)
end
local AutoReel = function(value)
    _G.Config.AutoReel = value
    if not value then
        _G.Config.InstantReel = false
    end
end
return AutoReel
