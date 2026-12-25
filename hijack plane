-- F Society — crates/LootProps -> loot -> parachute -> tp longe -> F
-- Executor: Synapse X / Delta / Krnl
-- Pastas: workspace.LootCrates | workspace.LootProps | workspace.Loot | workspace.ParachutePacks

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

local CratesFolder    = Workspace:FindFirstChild("LootCrates")
local PropsFolder     = Workspace:WaitForChild("LootProps")
local LootFolder      = Workspace:WaitForChild("Loot")
local ParachuteFolder = Workspace:WaitForChild("ParachutePacks")

local Config = {
    InteractDelay = 0.15,
    MoveDelay = 0.25,
    MaxDistance = 5000,
    RetryInteract = 2,
    CrateOffset = CFrame.new(0, 0, -3),
    PropOffset  = CFrame.new(0, 0, -3),
    LootOffset  = CFrame.new(0, 1, 0),
    LootWait    = 0.2,
    ParachuteOffset = CFrame.new(0, 1, 0),
    ParachuteWait   = 0.3,
    JumpAwayStuds   = 1500,
    JumpAwayHeight  = 50,
    FPressWait      = 1,
    TouchFallback   = true,
}

local visitedCrates = {}
local visitedProps  = {}
local visitedLoot   = {}
local running = true

-- ===== helpers =====
local function getRoot()
    local char = LocalPlayer.Character
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart")
end

local function getBase(obj)
    if obj:IsA("BasePart") then return obj end
    return obj:FindFirstChildWhichIsA("BasePart")
end

local function teleportPlayerTo(obj, offset)
    local root = getRoot()
    if not root then return false end
    local base = getBase(obj)
    if not base then return false end
    if (base.Position - root.Position).Magnitude > Config.MaxDistance then return false end
    root.CFrame = base.CFrame * offset
    return true
end

local function fireTouch(part, hum)
    if not Config.TouchFallback then return end
    if typeof(firetouchinterest) ~= "function" then return end
    pcall(firetouchinterest, part, hum, 0)
    pcall(firetouchinterest, part, hum, 1)
end

local function interactObj(obj)
    for _, d in ipairs(obj:GetDescendants()) do
        if d:IsA("ProximityPrompt") then fireproximityprompt(d); return "prompt" end
        if d:IsA("ClickDetector") then fireclickdetector(d); return "click" end
    end
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    local base = getBase(obj)
    if hum and base then fireTouch(base, hum); return "touch" end
    return nil
end

-- =====================================================
-- FASE 1 — CRATES (se existir)
-- =====================================================
local function openCrate(crate)
    if visitedCrates[crate] then return end
    visitedCrates[crate] = true
    if not crate.Parent then return end
    if not teleportPlayerTo(crate, Config.CrateOffset) then
        visitedCrates[crate] = nil
        return
    end
    task.wait(Config.InteractDelay)
    for _ = 1, Config.RetryInteract do
        if interactObj(crate) then break end
        task.wait(0.05)
    end
    task.wait(Config.MoveDelay)
end

-- =====================================================
-- FASE 1B — LOOTPROPS (fallback sem crate)
-- =====================================================
local function openProp(prop)
    if visitedProps[prop] then return end
    visitedProps[prop] = true
    if not prop.Parent then return end
    if not teleportPlayerTo(prop, Config.PropOffset) then
        visitedProps[prop] = nil
        return
    end
    task.wait(Config.InteractDelay)
    for _ = 1, Config.RetryInteract do
        if interactObj(prop) then break end
        task.wait(0.05)
    end
    task.wait(Config.MoveDelay)
end

-- =====================================================
-- FASE 2 — LOOT
-- =====================================================
local function collectLoot(item)
    if visitedLoot[item] then return end
    visitedLoot[item] = true
    if not item.Parent then return end
    if not teleportPlayerTo(item, Config.LootOffset) then
        visitedLoot[item] = nil
        return
    end
    task.wait(Config.LootWait)
    local how = interactObj(item)
    print("[FS] loot:", item:GetFullName(), "->", how or "sem-interacao")
end

-- =====================================================
-- FASE 3 — PARACHUTE
-- =====================================================
local function grabParachute()
    if not ParachuteFolder then
        print("[FS] pasta de parachute nao encontrada — pulando fase 3")
        return false
    end
    local chute = nil
    for _, c in ipairs(ParachuteFolder:GetChildren()) do
        if getBase(c) then chute = c; break end
    end
    if not chute then
        print("[FS] nenhum parachute na pasta")
        return false
    end
    if not teleportPlayerTo(chute, Config.ParachuteOffset) then
        print("[FS] falha ao tp pro parachute:", chute:GetFullName())
        return false
    end
    task.wait(Config.ParachuteWait)
    local how = interactObj(chute)
    print("[FS] parachute:", chute:GetFullName(), "->", how or "sem-interacao")
    return true
end

-- =====================================================
-- FASE 4 — TP FINAL
-- =====================================================
local function teleportFarAway()
    local root = getRoot()
    if not root then return end
    local dir = Vector3.new(math.random(-1, 1), 0, math.random(-1, 1))
    if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end
    dir = dir.Unit
    local dest = root.Position + dir * Config.JumpAwayStuds + Vector3.new(0, Config.JumpAwayHeight, 0)
    root.CFrame = CFrame.new(dest)
    print("[FS] tp final:", tostring(dest))
end

-- =====================================================
-- FASE 5 — APERTA F
-- =====================================================
local function pressF()
    local VIM = game:GetService("VirtualInputManager")
    if VIM and VIM.SendKeyEvent then
        VIM:SendKeyEvent(true, "F", false, game)
        task.wait(0.05)
        VIM:SendKeyEvent(false, "F", false, game)
        print("[FS] F pressionado (VIM)")
        return
    end
    if typeof(keypress) == "function" then
        keypress(0x46)
        task.wait(0.05)
        keyrelease(0x46)
        print("[FS] F pressionado (keypress)")
        return
    end
    print("[FS] nenhum metodo de tecla disponivel no executor")
end

-- ===== sweep =====
local function sweep(folder, visited, handler)
    if not folder then return end
    while running do
        local list = {}
        for _, c in ipairs(folder:GetChildren()) do
            if not visited[c] then table.insert(list, c) end
        end
        if #list == 0 then break end
        for _, c in ipairs(list) do
            if not running then break end
            handler(c)
        end
        task.wait(0.1)
    end
end

-- ===== runner =====
local function run()
    -- FASE 1 / 1B
    if CratesFolder and #CratesFolder:GetChildren() > 0 then
        print("[FS] FASE 1 — crates ("..#CratesFolder:GetChildren().." itens)")
        sweep(CratesFolder, visitedCrates, openCrate)
    else
        print("[FS] sem LootCrates — FASE 1B — LootProps ("..#PropsFolder:GetChildren().." itens)")
        sweep(PropsFolder, visitedProps, openProp)
    end
    if not running then return end

    -- FASE 2
    print("[FS] FASE 2 — loot ("..#LootFolder:GetChildren().." itens)")
    task.wait(0.3)
    sweep(LootFolder, visitedLoot, collectLoot)
    if not running then return end

    -- FASE 3 + 4 + 5
    print("[FS] FASE 3 — parachute")
    task.wait(0.3)
    if grabParachute() then
        task.wait(0.3)
        print("[FS] FASE 4 — tp longe")
        teleportFarAway()
        task.wait(Config.FPressWait)
        print("[FS] FASE 5 — aperta F")
        pressF()
    end
    print("[FS] sequencia completa")
end

task.spawn(run)

task.spawn(function()
    while running do
        task.wait(0.5)
        if _G.FS_STOP then running = false end
    end
end)
print("[FS] farmer ativo (crates/LootProps -> loot -> parachute -> longe -> F). pra parar: _G.FS_STOP = true")
