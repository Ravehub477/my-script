repeat task.wait() until game:IsLoaded()
-- ============================================================
-- APEX HUB - GLASSMORPHISM EDITION (SAVE BUTTON FIXED)
-- Save button nasa BABA ng window - laging visible!
-- ============================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local LP = Players.LocalPlayer

-- ============================================================
-- SAVE SYSTEM
-- ============================================================
local function saveSettings()
    local settings = {
        NS = NS,
        CS = CS,
        LAGGER_SPEED = LAGGER_SPEED,
        speedMode = speedMode,
        laggerToggled = laggerToggled,
        antiRagdollEnabled = antiRagdollEnabled,
        infJumpEnabled = infJumpEnabled,
        aimbotEnabled = aimbotEnabled,
        autoLeftEnabled = autoLeftEnabled,
        autoRightEnabled = autoRightEnabled,
        medusaCounterEnabled = medusaCounterEnabled,
        unwalkEnabled = unwalkEnabled,
        fpsBoostEnabled = fpsBoostEnabled,
        antiLagEnabled = antiLagEnabled,
        removeAccessoriesEnabled = removeAccessoriesEnabled,
        Steal = {
            AutoStealEnabled = Steal.AutoStealEnabled,
            StealRadius = Steal.StealRadius,
            StealDuration = Steal.StealDuration,
        },
        Keybinds = {},
        lastPack = LP:GetAttribute("AnimPack_Last") or "",
    }
    
    for k, v in pairs(Keybinds) do
        settings.Keybinds[k] = v.key.Value
    end
    
    local http = game:GetService("HttpService")
    local encoded = http:JSONEncode(settings)
    LP:SetAttribute("ApexHub_Saved", encoded)
    _G.ApexHub_SavedSettings = encoded
    
    -- Show toast
    if showToast then showToast("✓ Settings saved! Will auto-load on rejoin.", false) end
    print("✅ Settings saved!")
end

local function loadSettings()
    local saved = LP:GetAttribute("ApexHub_Saved")
    if not saved or saved == "" then
        if _G.ApexHub_SavedSettings then saved = _G.ApexHub_SavedSettings end
    end
    if not saved or saved == "" then return false end
    
    local success, settings = pcall(function() return game:GetService("HttpService"):JSONDecode(saved) end)
    if not success or not settings then return false end
    
    NS = settings.NS or 60
    CS = settings.CS or 30
    LAGGER_SPEED = settings.LAGGER_SPEED or 15
    speedMode = settings.speedMode or false
    laggerToggled = settings.laggerToggled or false
    antiRagdollEnabled = settings.antiRagdollEnabled or false
    infJumpEnabled = settings.infJumpEnabled or false
    aimbotEnabled = settings.aimbotEnabled or false
    autoLeftEnabled = settings.autoLeftEnabled or false
    autoRightEnabled = settings.autoRightEnabled or false
    medusaCounterEnabled = settings.medusaCounterEnabled or false
    unwalkEnabled = settings.unwalkEnabled or false
    fpsBoostEnabled = settings.fpsBoostEnabled or false
    antiLagEnabled = settings.antiLagEnabled or false
    removeAccessoriesEnabled = settings.removeAccessoriesEnabled or false
    
    if settings.Steal then
        Steal.AutoStealEnabled = settings.Steal.AutoStealEnabled or false
        Steal.StealRadius = settings.Steal.StealRadius or 20
        Steal.StealDuration = settings.Steal.StealDuration or 0.25
    end
    
    if settings.Keybinds then
        for k, v in pairs(settings.Keybinds) do
            if Keybinds[k] and type(v) == "number" then
                for _, code in pairs(Enum.KeyCode:GetEnumItems()) do
                    if code.Value == v then
                        Keybinds[k].key = code
                        break
                    end
                end
            end
        end
    end
    
    if settings.lastPack and settings.lastPack ~= "" and PACKS[settings.lastPack] then
        task.spawn(function()
            task.wait(0.5)
            applyPack(settings.lastPack)
            if currentPackLabel then currentPackLabel.Text = "Current: " .. settings.lastPack end
        end)
    end
    
    return true
end

-- ============================================================
-- STATE VARIABLES
-- ============================================================
local NS = 60
local CS = 30
local LAGGER_SPEED = 15
local speedMode = false
local laggerToggled = false
local antiRagdollEnabled = false
local infJumpEnabled = false
local aimbotEnabled = false
local autoLeftEnabled = false
local autoRightEnabled = false
local medusaCounterEnabled = false
local unwalkEnabled = false
local fpsBoostEnabled = false
local antiLagEnabled = false
local removeAccessoriesEnabled = false
local dropBrainrotActive = false
local isStealing = false
local lastStealTick = 0
local stealStartTime = nil
local hittingCooldown = false
local lastMoveDir = Vector3.new(0,0,0)
local currentTab = "main"

-- ============================================================
-- KEYBINDS TABLE
-- ============================================================
local Keybinds = {
    CarryMode = {key = Enum.KeyCode.Q, name = "Carry Mode"},
    LaggerMode = {key = Enum.KeyCode.R, name = "Lagger Mode"},
    Aimbot = {key = Enum.KeyCode.E, name = "Bat Aimbot"},
    DropBrainrot = {key = Enum.KeyCode.X, name = "Drop Brainrot"},
    TPDown = {key = Enum.KeyCode.V, name = "TP Down"},
    AutoLeft = {key = Enum.KeyCode.Z, name = "Auto Left"},
    AutoRight = {key = Enum.KeyCode.C, name = "Auto Right"},
    HideUI = {key = Enum.KeyCode.LeftControl, name = "Hide UI"},
}

local MOVE_KEYS = {
    [Enum.KeyCode.W] = true, [Enum.KeyCode.A] = true,
    [Enum.KeyCode.S] = true, [Enum.KeyCode.D] = true,
    [Enum.KeyCode.Up] = true, [Enum.KeyCode.Left] = true,
    [Enum.KeyCode.Down] = true, [Enum.KeyCode.Right] = true
}

local SWING_COOLDOWN = 0.08
local VYSE_HIT_DIST = 5
local VYSE_AIMBOT_SPEED = 56.5
local DROP_AUTO_OFF_DELAY = 0.15

local Steal = {
    AutoStealEnabled = false,
    StealRadius = 20,
    StealDuration = 0.25,
    Data = {},
    plotCache = {},
    plotCacheTime = {},
    cachedPrompts = {},
    promptCacheTime = 0,
}

-- ============================================================
-- ANIMATION PACK DATA (shortened for space - same as before)
-- ============================================================
local PACKS = {
	["Adidas Sports"] = {WalkAnim = 18537392113, RunAnim = 18537384940, JumpAnim = 18537380791, FallAnim = 18537367238, SwimIdle = 18537387180, Swim = 18537389531, Animation1 = 18537376492, Animation2 = 18537371272, ClimbAnim = 18537363391},
	["Adidas Community"] = {WalkAnim = 122150855457006, RunAnim = 82598234841035, JumpAnim = 75290611992385, FallAnim = 98600215928904, SwimIdle = 109346520324160, Swim = 133308483266208, Animation1 = 122257458498464, Animation2 = 102357151005774, ClimbAnim = 88763136693023},
	["Adidas Aura"] = {WalkAnim = 83842218823011, RunAnim = 118320322718866, JumpAnim = 109996626521204, FallAnim = 95603166884636, SwimIdle = 94922130551805, Swim = 134530128383903, Animation1 = 110211186840347, Animation2 = 114191137265065, ClimbAnim = 97824616490448},
	["Wicked Popular"] = {WalkAnim = 92072849924640, RunAnim = 72301599441680, JumpAnim = 104325245285198, FallAnim = 121152442762481, Animation1 = 118832222982049, ClimbAnim = 131326830509784, SwimIdle = 113199415118199, Swim = 99384245425157, Animation2 = 76049494037641},
	Elder = {WalkAnim = 10921111375, RunAnim = 10921104374, JumpAnim = 10921107367, FallAnim = 10921105765, SwimIdle = 10921110146, Swim = 10921108971, ClimbAnim = 10921100400, Animation1 = 10921101664, Animation2 = 10921102574},
	Zombie = {WalkAnim = 10921355261, RunAnim = 616163682, JumpAnim = 10921351278, FallAnim = 10921350320, SwimIdle = 10921353442, Swim = 10921352344, Animation1 = 10921344533, Animation2 = 10921345304, ClimbAnim = 10921343576},
	Mage = {WalkAnim = 10921152678, RunAnim = 10921148209, JumpAnim = 10921149743, FallAnim = 10921148939, SwimIdle = 10921151661, Swim = 10921150788, ClimbAnim = 10921143404, Animation1 = 10921144709, Animation2 = 10921145797},
	["Catwalk Glam"] = {WalkAnim = 109168724482748, RunAnim = 81024476153754, JumpAnim = 116936326516985, FallAnim = 92294537340807, SwimIdle = 98854111361360, Swim = 134591743181628, ClimbAnim = 119377220967554, Animation1 = 133806214992291, Animation2 = 94970088341563},
	Astronaut = {WalkAnim = 10921046031, RunAnim = 10921039308, JumpAnim = 10921042494, FallAnim = 10921040576, SwimIdle = 10921045006, Swim = 10921044000, ClimbAnim = 10921032124, Animation1 = 10921034824, Animation2 = 10921036806},
	['Wicked "Dancing Through Life"'] = {WalkAnim = 73718308412641, RunAnim = 135515454877967, JumpAnim = 78508480717326, FallAnim = 78147885297412, SwimIdle = 129183123083281, Swim = 110657013921774, ClimbAnim = 129447497744818, Animation1 = 92849173543269, Animation2 = 132238900951109},
	Werewolf = {WalkAnim = 10921342074, RunAnim = 10921336997, FallAnim = 10921337907, SwimIdle = 10921341319, Swim = 10921340419, ClimbAnim = 10921329322, Animation1 = 10921330408, Animation2 = 10921333667},
	Superhero = {WalkAnim = 10921298616, RunAnim = 10921291831, JumpAnim = 10921294559, FallAnim = 10921293373, SwimIdle = 10921297391, Swim = 10921295495, ClimbAnim = 10921286911, Animation1 = 10921288909, Animation2 = 10921290167},
	Toy = {WalkAnim = 10921312010, RunAnim = 10921306285, JumpAnim = 10921308158, FallAnim = 10921307241, SwimIdle = 10921310341, Swim = 10921309319, ClimbAnim = 10921300839, Animation1 = 10921301576},
	["No Boundaries"] = {WalkAnim = 18747074203, RunAnim = 18747070484, JumpAnim = 18747069148, FallAnim = 18747062535, SwimIdle = 18747071682, Swim = 18747073181, ClimbAnim = 18747060903, Animation1 = 18747067405, Animation2 = 18747063918},
	NFL = {WalkAnim = 110358958299415, RunAnim = 117333533048078, JumpAnim = 119846112151352, FallAnim = 129773241321032, SwimIdle = 79090109939093, Swim = 132697394189921, ClimbAnim = 134630013742019, Animation1 = 92080889861410, Animation2 = 74451233229259},
	["Amazon Unboxed"] = {WalkAnim = 90478085024465, RunAnim = 134824450619865, JumpAnim = 121454505477205, FallAnim = 94788218468396, SwimIdle = 129126268464847, Swim = 105962919001086, ClimbAnim = 121145883950231, Animation1 = 98281136301627},
	Vampire = {WalkAnim = 10921326949, RunAnim = 10921320299, JumpAnim = 10921322186, FallAnim = 10921321317, SwimIdle = 10921325443, Swim = 10921324408, ClimbAnim = 10921314188, Animation1 = 10921315373},
	Ninja = {Run=656118852, Walk=656121766, Jump=656117878, Fall=656115606, Swim=656119721, SwimIdle=656121397, Climb=656114359, Idle={656117400,656118341,886742569}},
	Robot = {Run=616091570, Walk=616095330, Jump=616090535, Fall=616087089, Swim=616092998, SwimIdle=616094091, Climb=616086039, Idle={616088211,616089559,885531463}},
	Levitation = {Run=616010382, Walk=616013216, Jump=616008936, Fall=616005863, Swim=616011509, SwimIdle=616012453, Climb=616003713, Idle={616006778,616008087,886862142}},
	Stylish = {Run=616140816, Walk=616146177, Jump=616139451, Fall=616134815, Swim=616143378, SwimIdle=616144772, Climb=616133594, Idle={616136790,616138447,886888594}},
	Bubbly = {Run=910025107, Walk=910034870, Jump=910016857, Fall=910001910, Swim=910028158, SwimIdle=910030921, Climb=909997997, Idle={910004836,910009958,1018536639}},
	Cartoon = {Run=742638842, Walk=742640026, Jump=742637942, Fall=742637151, Swim=742639220, SwimIdle=742639812, Climb=742636889, Idle={742637544,742638445,885477856}},
}

-- ============================================================
-- COLORS
-- ============================================================
local PINK_MAIN = Color3.fromRGB(255, 79, 216)
local DARK_BG = Color3.fromRGB(13, 13, 13)

local C = {
    BG          = DARK_BG,
    BG2         = Color3.fromRGB(20, 20, 20),
    CARD        = Color3.fromRGB(25, 25, 25),
    HOV         = Color3.fromRGB(38, 38, 38),
    ACCENT      = PINK_MAIN,
    ACCENT_DIM  = Color3.fromRGB(200, 50, 170),
    STROKE      = Color3.fromRGB(80, 80, 80),
    TEXT        = Color3.fromRGB(245, 245, 245),
    TEXT_DIM    = Color3.fromRGB(150, 150, 150),
    INPUT_BG    = Color3.fromRGB(20, 20, 20),
    OFF         = Color3.fromRGB(35, 35, 35),
    SECT_COLOR  = PINK_MAIN,
    MB_C_OFF    = Color3.fromRGB(20, 20, 20),
    MB_C_ON     = PINK_MAIN,
    MB_BRD_OFF  = Color3.fromRGB(80, 80, 80),
    MB_BRD_ON   = PINK_MAIN,
    MB_TXT_OFF  = Color3.fromRGB(180, 180, 180),
    MB_TXT_ON   = Color3.fromRGB(255, 255, 255),
}

-- ============================================================
-- UTILITY FUNCTIONS
-- ============================================================
local function getKeyName(key)
    local name = key.Name
    if name == "LeftControl" then return "CTRL"
    elseif name == "RightControl" then return "RCTRL"
    elseif name == "LeftShift" then return "SHIFT"
    elseif name == "RightShift" then return "RSHIFT"
    elseif name == "LeftAlt" then return "ALT"
    elseif name == "Space" then return "SPC"
    elseif name == "Return" then return "ENT"
    elseif name == "Backspace" then return "BKSP"
    else return name end
end

local function getClosestPlayer()
    local char = LP.Character
    if not char then return nil, math.huge end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil, math.huge end
    local closest, dist = nil, math.huge
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LP and p.Character then
            local tr = p.Character:FindFirstChild("HumanoidRootPart")
            local ph = p.Character:FindFirstChildOfClass("Humanoid")
            if tr and ph and ph.Health > 0 then
                local d = (hrp.Position - tr.Position).Magnitude
                if d < dist then dist = d; closest = p end
            end
        end
    end
    return closest, dist
end

local function getBat()
    local char = LP.Character
    if not char then return nil end
    local tool = char:FindFirstChild("Bat")
    if tool and tool:IsA("Tool") then return tool end
    local backpack = LP:FindFirstChild("Backpack")
    if backpack then
        tool = backpack:FindFirstChild("Bat")
        if tool and tool:IsA("Tool") then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then pcall(function() hum:EquipTool(tool) end) end
            return tool
        end
    end
    return nil
end

local function tryHitBat()
    if hittingCooldown then return end
    hittingCooldown = true
    pcall(function()
        local bat = getBat()
        if bat then
            pcall(function() bat:Activate() end)
            local remote = bat:FindFirstChildWhichIsA("RemoteEvent")
            if remote then pcall(function() remote:FireServer() end) end
        end
    end)
    task.delay(SWING_COOLDOWN, function() hittingCooldown = false end)
end

-- ============================================================
-- CORE FUNCTIONS
-- ============================================================
local function runTPFloor()
    pcall(function()
        local char = LP.Character
        if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local rp = RaycastParams.new()
        rp.FilterDescendantsInstances = {char}
        rp.FilterType = Enum.RaycastFilterType.Exclude
        local res = workspace:Raycast(hrp.Position, Vector3.new(0, -1000, 0), rp)
        if res then
            hrp.CFrame = CFrame.new(res.Position + Vector3.new(0, hrp.Size.Y/2 + 0.5, 0))
            hrp.AssemblyLinearVelocity = Vector3.zero
        end
    end)
end

local function runDropBrainrot()
    if dropBrainrotActive then return end
    dropBrainrotActive = true
    task.spawn(function()
        local colConn = RunService.Stepped:Connect(function()
            if not dropBrainrotActive then return end
            for _, p in pairs(Players:GetPlayers()) do
                if p ~= LP and p.Character then
                    for _, part in ipairs(p.Character:GetChildren()) do
                        if part:IsA("BasePart") then part.CanCollide = false end
                    end
                end
            end
        end)
        task.spawn(function()
            while dropBrainrotActive do
                RunService.Heartbeat:Wait()
                local c = LP.Character
                local root = c and c:FindFirstChild("HumanoidRootPart")
                if not root then continue end
                local vel = root.Velocity
                root.Velocity = vel * 10000 + Vector3.new(0, 10000, 0)
                RunService.RenderStepped:Wait()
                if root and root.Parent then root.Velocity = vel end
                RunService.Stepped:Wait()
                if root and root.Parent then root.Velocity = vel + Vector3.new(0, 0.1, 0) end
            end
        end)
        task.wait(DROP_AUTO_OFF_DELAY)
        dropBrainrotActive = false
        colConn:Disconnect()
    end)
end

local Conns = {}
local function startBatAimbot()
    if Conns.aimbot then return end
    Conns.aimbot = RunService.Heartbeat:Connect(function()
        if not aimbotEnabled then return end
        local char = LP.Character
        if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local target, dist = getClosestPlayer()
        if target and target.Character then
            local tr = target.Character:FindFirstChild("HumanoidRootPart")
            if tr then
                local aimPoint = tr.Position + tr.CFrame.LookVector * 1.5
                local direction = (aimPoint - hrp.Position).Unit
                hrp.Velocity = direction * VYSE_AIMBOT_SPEED
                if dist <= VYSE_HIT_DIST then tryHitBat() end
            end
        else
            hrp.Velocity = Vector3.zero
        end
    end)
end

local function stopBatAimbot()
    if Conns.aimbot then Conns.aimbot:Disconnect(); Conns.aimbot = nil end
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then hrp.Velocity = Vector3.zero end
    hittingCooldown = false
end

local function enableAimbot()
    if autoLeftEnabled then
        autoLeftEnabled = false
        if autoLeftSetVisual then autoLeftSetVisual(false) end
        if autoLeftConn then autoLeftConn:Disconnect(); autoLeftConn = nil end
    end
    if autoRightEnabled then
        autoRightEnabled = false
        if autoRightSetVisual then autoRightSetVisual(false) end
        if autoRightConn then autoRightConn:Disconnect(); autoRightConn = nil end
    end
    aimbotEnabled = true
    startBatAimbot()
end

local function disableAimbot()
    aimbotEnabled = false
    stopBatAimbot()
end

local POS = {
    L1 = Vector3.new(-476.48, -6.28, 92.73),
    L2 = Vector3.new(-483.12, -4.95, 94.80),
    R1 = Vector3.new(-476.16, -6.52, 25.62),
    R2 = Vector3.new(-483.04, -5.09, 23.14),
}
local AP_L_FACE = Vector3.new(-482.25, -4.96, 92.09)
local AP_R_FACE = Vector3.new(-482.06, -6.93, 35.47)

local autoLeftConn = nil
local autoRightConn = nil
local autoLeftPhase = 1
local autoRightPhase = 1

local function startAutoLeft()
    if autoLeftConn then autoLeftConn:Disconnect() end
    autoLeftPhase = 1
    autoLeftConn = RunService.Heartbeat:Connect(function()
        if not autoLeftEnabled then return end
        local char = LP.Character
        if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum then return end
        local spd = laggerToggled and LAGGER_SPEED or (speedMode and CS or NS)
        if autoLeftPhase == 1 then
            local tgt = Vector3.new(POS.L1.X, hrp.Position.Y, POS.L1.Z)
            if (tgt - hrp.Position).Magnitude < 1 then autoLeftPhase = 2; return end
            local d = POS.L1 - hrp.Position
            local mv = Vector3.new(d.X, 0, d.Z).Unit
            hum:Move(mv, false)
            hrp.Velocity = Vector3.new(mv.X * spd, hrp.Velocity.Y, mv.Z * spd)
        elseif autoLeftPhase == 2 then
            local tgt = Vector3.new(POS.L2.X, hrp.Position.Y, POS.L2.Z)
            if (tgt - hrp.Position).Magnitude < 1 then
                hum:Move(Vector3.zero, false)
                hrp.Velocity = Vector3.zero
                autoLeftEnabled = false
                if autoLeftConn then autoLeftConn:Disconnect(); autoLeftConn = nil end
                autoLeftPhase = 1
                if autoLeftSetVisual then autoLeftSetVisual(false) end
                local dir = Vector3.new(AP_L_FACE.X, hrp.Position.Y, AP_L_FACE.Z) - hrp.Position
                if dir.Magnitude > 0.01 then
                    hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + Vector3.new(dir.X, 0, dir.Z).Unit)
                end
                return
            end
            local d = POS.L2 - hrp.Position
            local mv = Vector3.new(d.X, 0, d.Z).Unit
            hum:Move(mv, false)
            hrp.Velocity = Vector3.new(mv.X * spd, hrp.Velocity.Y, mv.Z * spd)
        end
    end)
end

local function stopAutoLeft()
    if autoLeftConn then autoLeftConn:Disconnect(); autoLeftConn = nil end
    autoLeftPhase = 1
    local char = LP.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then hum:Move(Vector3.zero, false) end
    end
end

local function startAutoRight()
    if autoRightConn then autoRightConn:Disconnect() end
    autoRightPhase = 1
    autoRightConn = RunService.Heartbeat:Connect(function()
        if not autoRightEnabled then return end
        local char = LP.Character
        if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum then return end
        local spd = laggerToggled and LAGGER_SPEED or (speedMode and CS or NS)
        if autoRightPhase == 1 then
            local tgt = Vector3.new(POS.R1.X, hrp.Position.Y, POS.R1.Z)
            if (tgt - hrp.Position).Magnitude < 1 then autoRightPhase = 2; return end
            local d = POS.R1 - hrp.Position
            local mv = Vector3.new(d.X, 0, d.Z).Unit
            hum:Move(mv, false)
            hrp.Velocity = Vector3.new(mv.X * spd, hrp.Velocity.Y, mv.Z * spd)
        elseif autoRightPhase == 2 then
            local tgt = Vector3.new(POS.R2.X, hrp.Position.Y, POS.R2.Z)
            if (tgt - hrp.Position).Magnitude < 1 then
                hum:Move(Vector3.zero, false)
                hrp.Velocity = Vector3.zero
                autoRightEnabled = false
                if autoRightConn then autoRightConn:Disconnect(); autoRightConn = nil end
                autoRightPhase = 1
                if autoRightSetVisual then autoRightSetVisual(false) end
                local dir = Vector3.new(AP_R_FACE.X, hrp.Position.Y, AP_R_FACE.Z) - hrp.Position
                if dir.Magnitude > 0.01 then
                    hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + Vector3.new(dir.X, 0, dir.Z).Unit)
                end
                return
            end
            local d = POS.R2 - hrp.Position
            local mv = Vector3.new(d.X, 0, d.Z).Unit
            hum:Move(mv, false)
            hrp.Velocity = Vector3.new(mv.X * spd, hrp.Velocity.Y, mv.Z * spd)
        end
    end)
end

local function stopAutoRight()
    if autoRightConn then autoRightConn:Disconnect(); autoRightConn = nil end
    autoRightPhase = 1
    local char = LP.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then hum:Move(Vector3.zero, false) end
    end
end

local function startAntiRagdoll()
    if Conns.antiRag then return end
    Conns.antiRag = RunService.Heartbeat:Connect(function()
        if not antiRagdollEnabled then return end
        local char = LP.Character
        if not char then return end
        local hum = char:FindFirstChildOfClass("Humanoid")
        local root = char:FindFirstChild("HumanoidRootPart")
        if not hum or not root then return end
        local state = hum:GetState()
        if state == Enum.HumanoidStateType.Physics or 
           state == Enum.HumanoidStateType.Ragdoll or 
           state == Enum.HumanoidStateType.FallingDown then
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
            pcall(function() workspace.CurrentCamera.CameraSubject = hum end)
            if root then root.Velocity = Vector3.zero; root.RotVelocity = Vector3.zero end
        end
        for _, obj in ipairs(char:GetDescendants()) do
            if obj:IsA("Motor6D") and not obj.Enabled then obj.Enabled = true end
        end
    end)
end

local function stopAntiRagdoll()
    if Conns.antiRag then Conns.antiRag:Disconnect(); Conns.antiRag = nil end
end

local function startInfiniteJump()
    UIS.JumpRequest:Connect(function()
        if not infJumpEnabled then return end
        local char = LP.Character
        if not char then return end
        local root = char:FindFirstChild("HumanoidRootPart")
        if root then root.Velocity = Vector3.new(root.Velocity.X, 55, root.Velocity.Z) end
    end)
    RunService.Heartbeat:Connect(function()
        if not infJumpEnabled then return end
        local char = LP.Character
        if not char then return end
        local root = char:FindFirstChild("HumanoidRootPart")
        if root and root.Velocity.Y < -120 then root.Velocity = Vector3.new(root.Velocity.X, -120, root.Velocity.Z) end
    end)
end

local function findMedusa()
    local char = LP.Character
    if not char then return nil end
    for _, t in ipairs(char:GetChildren()) do
        if t:IsA("Tool") and (t.Name:lower():find("medusa") or t.Name:lower():find("head")) then return t end
    end
    local bp = LP:FindFirstChild("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and (t.Name:lower():find("medusa") or t.Name:lower():find("head")) then return t end
        end
    end
    return nil
end

local medusaDebounce = false
local medusaLastUsed = 0
local MEDUSA_COOLDOWN = 25

local function useMedusa()
    if medusaDebounce then return end
    if tick() - medusaLastUsed < MEDUSA_COOLDOWN then return end
    local char = LP.Character
    if not char then return end
    medusaDebounce = true
    local med = findMedusa()
    if med then
        if med.Parent ~= char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then hum:EquipTool(med) end
        end
        pcall(function() med:Activate() end)
        medusaLastUsed = tick()
    end
    medusaDebounce = false
end

local medusaConns = {}

local function onAnchorChanged(part)
    return part:GetPropertyChangedSignal("Anchored"):Connect(function()
        if part.Anchored and part.Transparency == 1 and medusaCounterEnabled then useMedusa() end
    end)
end

local function setupMedusa(char)
    for _, c in pairs(medusaConns) do pcall(function() c:Disconnect() end) end
    medusaConns = {}
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then table.insert(medusaConns, onAnchorChanged(part)) end
    end
    table.insert(medusaConns, char.DescendantAdded:Connect(function(part)
        if part:IsA("BasePart") then table.insert(medusaConns, onAnchorChanged(part)) end
    end))
end

local unwalkSavedAnimate = nil

local function startUnwalk()
    local char = LP.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        for _, track in ipairs(hum:GetPlayingAnimationTracks()) do track:Stop() end
    end
    local anim = char:FindFirstChild("Animate")
    if anim then unwalkSavedAnimate = anim:Clone(); anim:Destroy() end
end

local function stopUnwalk()
    local char = LP.Character
    if char and unwalkSavedAnimate then unwalkSavedAnimate:Clone().Parent = char; unwalkSavedAnimate = nil end
end

local function applyFPSBoost()
    pcall(function() setfpscap(999999999) end)
    local function optimize(v)
        pcall(function()
            if v:IsA("Model") then
                v.LevelOfDetail = Enum.ModelLevelOfDetail.Disabled
                v.ModelStreamingMode = Enum.ModelStreamingMode.Nonatomic
            elseif v:IsA("MeshPart") then
                v.CastShadow = false; v.DoubleSided = false; v.RenderFidelity = Enum.RenderFidelity.Performance
            elseif v:IsA("BasePart") then
                v.CastShadow = false; v.Material = Enum.Material.Plastic; v.Reflectance = 0
            elseif v:IsA("Decal") or v:IsA("Texture") then
                v.Transparency = 1
            elseif v:IsA("SpecialMesh") then
                v.TextureId = ""
            elseif v:IsA("Fire") or v:IsA("SpotLight") or v:IsA("Smoke") or v:IsA("Sparkles") or v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") then
                v.Enabled = false
            elseif v:IsA("SurfaceAppearance") then
                v:Destroy()
            elseif v:IsA("Attachment") then
                v.Visible = false
            end
        end)
    end
    for _, v in pairs(workspace:GetDescendants()) do optimize(v) end
    pcall(function()
        for _, v in pairs(Lighting:GetDescendants()) do
            pcall(function()
                if v:IsA("Sky") or v:IsA("Atmosphere") or v:IsA("BloomEffect") or 
                   v:IsA("BlurEffect") or v:IsA("SunRaysEffect") or v:IsA("DepthOfFieldEffect") or 
                   v:IsA("Clouds") or v:IsA("PostEffect") or v:IsA("ColorCorrectionEffect") then
                    v:Destroy()
                end
            end)
        end
        pcall(function() sethiddenproperty(Lighting, "Technology", Enum.Technology.Legacy) end)
        Lighting.GlobalShadows = false; Lighting.FogEnd = 9e9; Lighting.Brightness = 0
        local ter = workspace:FindFirstChildOfClass("Terrain")
        if ter then
            pcall(function() sethiddenproperty(ter, "Decoration", false) end)
            ter.WaterReflectance = 0; ter.WaterTransparency = 0.7; ter.WaterWaveSize = 0; ter.WaterWaveSpeed = 0
        end
    end)
    workspace.DescendantAdded:Connect(function(v) if fpsBoostEnabled then task.spawn(optimize, v) end end)
end

local function enableAntiLag()
    pcall(function()
        for flag, val in pairs({
            ["DFIntTaskSchedulerTargetFps"] = 999,
            ["DFIntTaskSchedulerTargetFpsMax"] = 999,
            ["FFlagDebugGraphicsPreferVulkan"] = true,
            ["FFlagDisablePostFx"] = true,
            ["FIntRenderShadowIntensity"] = 0,
            ["DFIntParticleMaxCount"] = 0,
            ["DFIntGlobalPointLightMaxCount"] = 0,
        }) do if setfflag then setfflag(flag, tostring(val)) end end
    end)
    pcall(function()
        local r = settings().Rendering; r.QualityLevel = Enum.QualityLevel.Level01
    end)
    pcall(function()
        Lighting.GlobalShadows = false; Lighting.Brightness = 3; Lighting.FogEnd = 9e9
        for _, e in ipairs(Lighting:GetChildren()) do
            if e:IsA("PostEffect") or e:IsA("Atmosphere") then pcall(function() e:Destroy() end) end
        end
    end)
    pcall(function() setfpscap(999) end)
end

local PLOT_CACHE_DURATION = 2
local PROMPT_CACHE_REFRESH = 0.15
local STEAL_COOLDOWN = 0.1

local function isMyPlotByName(plotName)
    local ct = tick()
    if Steal.plotCache[plotName] and (ct - (Steal.plotCacheTime[plotName] or 0)) < PLOT_CACHE_DURATION then
        return Steal.plotCache[plotName]
    end
    local plots = workspace:FindFirstChild("Plots")
    if not plots then Steal.plotCache[plotName] = false; Steal.plotCacheTime[plotName] = ct; return false end
    local plot = plots:FindFirstChild(plotName)
    if not plot then Steal.plotCache[plotName] = false; Steal.plotCacheTime[plotName] = ct; return false end
    local sign = plot:FindFirstChild("PlotSign")
    if sign then
        local yb = sign:FindFirstChild("YourBase")
        if yb and yb:IsA("BillboardGui") then
            local r = yb.Enabled == true
            Steal.plotCache[plotName] = r; Steal.plotCacheTime[plotName] = ct
            return r
        end
    end
    Steal.plotCache[plotName] = false; Steal.plotCacheTime[plotName] = ct
    return false
end

local function findNearestPrompt()
    local char = LP.Character
    if not char then return nil end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return nil end
    local ct = tick()
    if ct - Steal.promptCacheTime < PROMPT_CACHE_REFRESH and #Steal.cachedPrompts > 0 then
        local np, nd = nil, math.huge
        for _, data in ipairs(Steal.cachedPrompts) do
            if data.spawn then
                local dist = (data.spawn.Position - root.Position).Magnitude
                if dist <= Steal.StealRadius and dist < nd then np = data.prompt; nd = dist end
            end
        end
        if np then return np end
    end
    Steal.cachedPrompts = {}
    Steal.promptCacheTime = ct
    local plots = workspace:FindFirstChild("Plots")
    if not plots then return nil end
    local np, nd = nil, math.huge
    for _, plot in ipairs(plots:GetChildren()) do
        if isMyPlotByName(plot.Name) then continue end
        local pods = plot:FindFirstChild("AnimalPodiums")
        if not pods then continue end
        for _, pod in ipairs(pods:GetChildren()) do
            pcall(function()
                local base = pod:FindFirstChild("Base")
                local sp = base and base:FindFirstChild("Spawn")
                if sp then
                    local att = sp:FindFirstChild("PromptAttachment")
                    if att then
                        for _, child in ipairs(att:GetChildren()) do
                            if child:IsA("ProximityPrompt") then
                                local dist = (sp.Position - root.Position).Magnitude
                                table.insert(Steal.cachedPrompts, {prompt = child, spawn = sp})
                                if dist <= Steal.StealRadius and dist < nd then np = child; nd = dist end
                                break
                            end
                        end
                    end
                end
            end)
        end
    end
    return np
end

local function executeSteal(prompt)
    local ct = tick()
    if ct - lastStealTick < STEAL_COOLDOWN then return end
    if isStealing then return end
    if not Steal.Data[prompt] then
        Steal.Data[prompt] = {hold = {}, trigger = {}, ready = true}
        pcall(function()
            if getconnections then
                for _, c in ipairs(getconnections(prompt.PromptButtonHoldBegan)) do
                    if c.Function then table.insert(Steal.Data[prompt].hold, c.Function) end
                end
                for _, c in ipairs(getconnections(prompt.Triggered)) do
                    if c.Function then table.insert(Steal.Data[prompt].trigger, c.Function) end
                end
            else
                Steal.Data[prompt].useFallback = true
            end
        end)
    end
    local data = Steal.Data[prompt]
    if not data.ready then return end
    data.ready = false
    isStealing = true
    stealStartTime = ct
    lastStealTick = ct
    task.spawn(function()
        local ok = false
        pcall(function()
            if not data.useFallback then
                for _, fn in ipairs(data.hold) do task.spawn(fn) end
                task.wait(Steal.StealDuration)
                for _, fn in ipairs(data.trigger) do task.spawn(fn) end
                ok = true
            end
        end)
        if not ok and fireproximityprompt then pcall(function() fireproximityprompt(prompt); ok = true end) end
        if not ok then pcall(function() prompt:InputHoldBegin(); task.wait(Steal.StealDuration); prompt:InputHoldEnd() end) end
        task.wait(Steal.StealDuration * 0.3)
        task.wait(0.05)
        data.ready = true
        isStealing = false
    end)
end

local autoStealConn = nil

local function startAutoSteal()
    if autoStealConn then return end
    autoStealConn = RunService.Heartbeat:Connect(function()
        if not Steal.AutoStealEnabled or isStealing then return end
        local p = findNearestPrompt()
        if p then executeSteal(p) end
    end)
end

local function stopAutoSteal()
    if autoStealConn then autoStealConn:Disconnect(); autoStealConn = nil end
    isStealing = false; lastStealTick = 0
    Steal.plotCache = {}; Steal.plotCacheTime = {}; Steal.cachedPrompts = {}
end

-- ============================================================
-- ANIMATION PACK FUNCTIONS
-- ============================================================
local ATTR_LAST = "AnimPack_Last"
local applying = false

local function waitForAnimate(char)
	for _ = 1, 40 do
		local a = char:FindFirstChild("Animate")
		if a and a:FindFirstChild("idle") and a:FindFirstChild("run") and a:FindFirstChild("walk") then
			return a
		end
		task.wait(0.1)
	end
	return nil
end

local function setAnim(animObj, id)
	if animObj and id then
		animObj.AnimationId = "rbxassetid://" .. tostring(id)
	end
end

local function stopAllTracks(hum)
	if not hum then return end
	for _, t in ipairs(hum:GetPlayingAnimationTracks()) do
		pcall(function() t:Stop(0) end)
	end
end

local function ensureAnim(folder, name)
	if not folder then return nil end
	local a = folder:FindFirstChild(name)
	if not a then
		a = Instance.new("Animation")
		a.Name = name
		a.Parent = folder
	end
	return a
end

local function ensureIdleSlots(idleFolder, n)
	if not idleFolder then return end
	n = n or 2
	for i=1,n do
		ensureAnim(idleFolder, "Animation" .. i)
	end
end

local function pick(pack, ...)
	for i = 1, select("#", ...) do
		local k = select(i, ...)
		local v = pack[k]
		if v ~= nil then return v end
	end
	return nil
end

local function applyPack(packName)
	if applying then return false end
	applying = true

	local pack = PACKS[packName]
	if not pack then
		warn("Unknown pack:", packName)
		applying = false
		return false
	end

	local char = LP.Character or LP.CharacterAdded:Wait()
	local animate = waitForAnimate(char)
	if not animate then
		warn("Animate not found")
		applying = false
		return false
	end

	local hum = char:FindFirstChildOfClass("Humanoid")
	stopAllTracks(hum)

	local runObj   = ensureAnim(animate:FindFirstChild("run"),   "RunAnim")
	local walkObj  = ensureAnim(animate:FindFirstChild("walk"),  "WalkAnim")
	local jumpObj  = ensureAnim(animate:FindFirstChild("jump"),  "JumpAnim")
	local fallObj  = ensureAnim(animate:FindFirstChild("fall"),  "FallAnim")
	local climbObj = ensureAnim(animate:FindFirstChild("climb"), "ClimbAnim")
	local swimObj  = ensureAnim(animate:FindFirstChild("swim"),     "Swim")
	local swimIdleObj = ensureAnim(animate:FindFirstChild("swimidle"), "SwimIdle")
	local idleFolder = animate:FindFirstChild("idle")

	setAnim(walkObj,  pick(pack, "WalkAnim", "Walk"))
	setAnim(runObj,   pick(pack, "RunAnim", "Run"))
	setAnim(jumpObj,  pick(pack, "JumpAnim", "Jump"))
	setAnim(fallObj,  pick(pack, "FallAnim", "Fall"))
	setAnim(climbObj, pick(pack, "ClimbAnim", "Climb"))
	setAnim(swimObj,      pick(pack, "Swim"))
	setAnim(swimIdleObj,  pick(pack, "SwimIdle") or pick(pack, "Swim"))

	if idleFolder then
		local a1 = pick(pack, "Animation1")
		local a2 = pick(pack, "Animation2")

		if a1 or a2 then
			ensureIdleSlots(idleFolder, 2)
			local id1 = a1 or a2
			local id2 = a2 or a1 or id1
			setAnim(idleFolder:FindFirstChild("Animation1"), id1)
			setAnim(idleFolder:FindFirstChild("Animation2"), id2)
		elseif pack.Idle and #pack.Idle > 0 then
			ensureIdleSlots(idleFolder, math.max(2, #pack.Idle))
			setAnim(idleFolder:FindFirstChild("Animation1"), pack.Idle[1])
			setAnim(idleFolder:FindFirstChild("Animation2"), pack.Idle[2] or pack.Idle[1])
			for i = 3, #pack.Idle do
				local a = idleFolder:FindFirstChild("Animation" .. i)
				if a then setAnim(a, pack.Idle[i]) end
			end
		end
	end

	animate.Disabled = true
	task.wait(0.06)
	animate.Disabled = false

	if hum then
		pcall(function()
			hum:ChangeState(Enum.HumanoidStateType.Landed)
			task.wait(0.03)
			hum:ChangeState(Enum.HumanoidStateType.Running)
		end)
	end

	pcall(function() LP:SetAttribute(ATTR_LAST, packName) end)
	applying = false
	saveSettings()
	return true
end

-- ============================================================
-- VISUAL REFERENCES
-- ============================================================
local autoLeftSetVisual = nil
local autoRightSetVisual = nil
local aimbotSetVisual = nil
local medusaSetVisual = nil
local antiRagSetVisual = nil
local infJumpSetVisual = nil
local unwalkSetVisual = nil
local fpsBoostSetVisual = nil
local antiLagSetVisual = nil
local removeAccSetVisual = nil
local autoStealSetVisual = nil
local carryModeSetVisual = nil
local laggerModeSetVisual = nil

-- ============================================================
-- SPEED LABEL
-- ============================================================
local speedLabel = nil

local function setupSpeedIndicator(char)
    local head = char:FindFirstChild("Head")
    if not head then return end
    local oldBB = head:FindFirstChild("ApexSpeedBB")
    if oldBB then oldBB:Destroy() end
    local bb = Instance.new("BillboardGui", head)
    bb.Name = "ApexSpeedBB"
    bb.Size = UDim2.new(0, 120, 0, 25)
    bb.StudsOffset = Vector3.new(0, 2.5, 0)
    bb.AlwaysOnTop = true
    speedLabel = Instance.new("TextLabel", bb)
    speedLabel.Size = UDim2.new(1, 0, 1, 0)
    speedLabel.BackgroundTransparency = 1
    speedLabel.Text = "0"
    speedLabel.TextColor3 = PINK_MAIN
    speedLabel.Font = Enum.Font.GothamBold
    speedLabel.TextScaled = true
end

LP.CharacterAdded:Connect(function(char)
    task.wait(0.5)
    setupSpeedIndicator(char)
    if medusaCounterEnabled then setupMedusa(char) end
    if unwalkEnabled then task.wait(0.3); startUnwalk() end
end)
if LP.Character then task.spawn(function() setupSpeedIndicator(LP.Character) end) end

-- ============================================================
-- RUNTIME SPEED HANDLER
-- ============================================================
RunService.RenderStepped:Connect(function()
    local char = LP.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hum or not hrp then return end
    
    if not aimbotEnabled and not autoLeftEnabled and not autoRightEnabled then
        local md = hum.MoveDirection
        local spd = laggerToggled and LAGGER_SPEED or (speedMode and CS or NS)
        if md.Magnitude > 0 then
            lastMoveDir = md
            hrp.Velocity = Vector3.new(md.X * spd, hrp.Velocity.Y, md.Z * spd)
        elseif antiRagdollEnabled and lastMoveDir.Magnitude > 0 then
            local anyHeld = false
            for key in pairs(MOVE_KEYS) do if UIS:IsKeyDown(key) then anyHeld = true; break end end
            if anyHeld then hrp.Velocity = Vector3.new(lastMoveDir.X * spd, hrp.Velocity.Y, lastMoveDir.Z * spd) end
        end
    end
    
    if speedLabel then
        speedLabel.Text = string.format("%.1f", Vector3.new(hrp.Velocity.X, 0, hrp.Velocity.Z).Magnitude)
    end
end)

-- ============================================================
-- CREATE MAIN GUI
-- ============================================================
local gui = Instance.new("ScreenGui")
gui.Name = "ApexHub"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.IgnoreGuiInset = true
pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
if not pcall(function() gui.Parent = game:GetService("CoreGui") end) then
    gui.Parent = LP:WaitForChild("PlayerGui")
end

-- ============================================================
-- MAIN WINDOW - TINATAASAN ng height para may space sa baba
-- ============================================================
local main = Instance.new("Frame", gui)
main.Size = UDim2.new(0, 350, 0, 560)  -- TINAASAN from 520 to 560
main.Position = UDim2.new(0, 20, 0, 20)
main.BackgroundColor3 = C.BG
main.BackgroundTransparency = 0.55
main.BorderSizePixel = 0
main.ClipsDescendants = true
local mainCorner = Instance.new("UICorner", main)
mainCorner.CornerRadius = UDim.new(0, 20)
local mainStroke = Instance.new("UIStroke", main)
mainStroke.Color = C.STROKE
mainStroke.Thickness = 1.2
mainStroke.Transparency = 0.5

-- ============================================================
-- HEADER
-- ============================================================
local header = Instance.new("Frame", main)
header.Size = UDim2.new(1, 0, 0, 56)
header.BackgroundColor3 = C.BG2
header.BackgroundTransparency = 0.65
header.BorderSizePixel = 0
local headerCorner = Instance.new("UICorner", header)
headerCorner.CornerRadius = UDim.new(0, 12)

local title = Instance.new("TextLabel", header)
title.Size = UDim2.new(1, -80, 0, 20)
title.Position = UDim2.new(0, 16, 0, 8)
title.BackgroundTransparency = 1
title.Text = "APEX HUB"
title.TextColor3 = C.TEXT
title.Font = Enum.Font.GothamBlack
title.TextSize = 18
title.TextXAlignment = Enum.TextXAlignment.Left

local subtitle = Instance.new("TextLabel", header)
subtitle.Size = UDim2.new(1, -80, 0, 12)
subtitle.Position = UDim2.new(0, 16, 0, 32)
subtitle.BackgroundTransparency = 1
subtitle.Text = "glassmorphism + save system"
subtitle.TextColor3 = C.ACCENT_DIM
subtitle.Font = Enum.Font.Gotham
subtitle.TextSize = 9
subtitle.TextXAlignment = Enum.TextXAlignment.Left

local minimizeBtn = Instance.new("TextButton", header)
minimizeBtn.Size = UDim2.new(0, 28, 0, 28)
minimizeBtn.Position = UDim2.new(1, -38, 0.5, -14)
minimizeBtn.BackgroundColor3 = C.BG2
minimizeBtn.BackgroundTransparency = 0.5
minimizeBtn.BorderSizePixel = 0
minimizeBtn.Text = "—"
minimizeBtn.TextColor3 = C.ACCENT_DIM
minimizeBtn.Font = Enum.Font.GothamBold
minimizeBtn.TextSize = 20
Instance.new("UICorner", minimizeBtn).CornerRadius = UDim.new(0, 6)

-- ============================================================
-- TAB BUTTONS
-- ============================================================
local tabBar = Instance.new("Frame", main)
tabBar.Size = UDim2.new(1, 0, 0, 36)
tabBar.Position = UDim2.new(0, 0, 0, 56)
tabBar.BackgroundColor3 = C.BG2
tabBar.BackgroundTransparency = 0.5
tabBar.BorderSizePixel = 0

local mainTabBtn = Instance.new("TextButton", tabBar)
mainTabBtn.Size = UDim2.new(0.34, -1, 1, -6)
mainTabBtn.Position = UDim2.new(0, 0, 0, 3)
mainTabBtn.BackgroundColor3 = C.ACCENT
mainTabBtn.BackgroundTransparency = 0.3
mainTabBtn.BorderSizePixel = 0
mainTabBtn.Text = "MAIN"
mainTabBtn.TextColor3 = C.TEXT
mainTabBtn.Font = Enum.Font.GothamBold
mainTabBtn.TextSize = 11
local mainTabCorner = Instance.new("UICorner", mainTabBtn)
mainTabCorner.CornerRadius = UDim.new(0, 6)

local animTabBtn = Instance.new("TextButton", tabBar)
animTabBtn.Size = UDim2.new(0.34, -1, 1, -6)
animTabBtn.Position = UDim2.new(0.33, 1, 0, 3)
animTabBtn.BackgroundColor3 = C.CARD
animTabBtn.BackgroundTransparency = 0.5
animTabBtn.BorderSizePixel = 0
animTabBtn.Text = "ANIMATION"
animTabBtn.TextColor3 = C.TEXT_DIM
animTabBtn.Font = Enum.Font.GothamBold
animTabBtn.TextSize = 11
local animTabCorner = Instance.new("UICorner", animTabBtn)
animTabCorner.CornerRadius = UDim.new(0, 6)

local keybindsTabBtn = Instance.new("TextButton", tabBar)
keybindsTabBtn.Size = UDim2.new(0.34, -1, 1, -6)
keybindsTabBtn.Position = UDim2.new(0.66, 2, 0, 3)
keybindsTabBtn.BackgroundColor3 = C.CARD
keybindsTabBtn.BackgroundTransparency = 0.5
keybindsTabBtn.BorderSizePixel = 0
keybindsTabBtn.Text = "KEYBINDS"
keybindsTabBtn.TextColor3 = C.TEXT_DIM
keybindsTabBtn.Font = Enum.Font.GothamBold
keybindsTabBtn.TextSize = 11
local keybindsTabCorner = Instance.new("UICorner", keybindsTabBtn)
keybindsTabCorner.CornerRadius = UDim.new(0, 6)

-- ============================================================
-- MAIN CONTENT FRAME (may padding sa baba para hindi tabingi)
-- ============================================================
local mainContent = Instance.new("ScrollingFrame", main)
mainContent.Size = UDim2.new(1, 0, 1, -132)  -- BINABAAN para may space sa save button
mainContent.Position = UDim2.new(0, 0, 0, 92)
mainContent.BackgroundTransparency = 1
mainContent.BorderSizePixel = 0
mainContent.ClipsDescendants = true
mainContent.ScrollBarThickness = 2
mainContent.ScrollBarImageColor3 = C.ACCENT
mainContent.CanvasSize = UDim2.new(0, 0, 0, 0)
mainContent.AutomaticCanvasSize = Enum.AutomaticSize.Y
mainContent.Visible = true

local mainLayout = Instance.new("UIListLayout", mainContent)
mainLayout.SortOrder = Enum.SortOrder.LayoutOrder
mainLayout.Padding = UDim.new(0, 2)

local mainPadding = Instance.new("UIPadding", mainContent)
mainPadding.PaddingLeft = UDim.new(0, 8)
mainPadding.PaddingRight = UDim.new(0, 8)
mainPadding.PaddingTop = UDim.new(0, 8)
mainPadding.PaddingBottom = UDim.new(0, 8)

-- ============================================================
-- ANIMATION CONTENT FRAME
-- ============================================================
local animationContent = Instance.new("ScrollingFrame", main)
animationContent.Size = UDim2.new(1, 0, 1, -132)
animationContent.Position = UDim2.new(0, 0, 0, 92)
animationContent.BackgroundTransparency = 1
animationContent.BorderSizePixel = 0
animationContent.ClipsDescendants = true
animationContent.ScrollBarThickness = 2
animationContent.ScrollBarImageColor3 = C.ACCENT
animationContent.CanvasSize = UDim2.new(0, 0, 0, 0)
animationContent.AutomaticCanvasSize = Enum.AutomaticSize.Y
animationContent.Visible = false

local animationLayout = Instance.new("UIListLayout", animationContent)
animationLayout.SortOrder = Enum.SortOrder.LayoutOrder
animationLayout.Padding = UDim.new(0, 2)

local animationPadding = Instance.new("UIPadding", animationContent)
animationPadding.PaddingLeft = UDim.new(0, 8)
animationPadding.PaddingRight = UDim.new(0, 8)
animationPadding.PaddingTop = UDim.new(0, 8)
animationPadding.PaddingBott... (46 KB left)
