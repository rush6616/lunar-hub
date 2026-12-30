-- F Society — farmer + Robly Airflow UI (sem Info)
-- Executor: Synapse X / Delta / Krnl

local Airflow = loadstring(game:HttpGet("https://raw.githubusercontent.com/bobloscript/Robly_Airflow/refs/heads/main/Source.luau"))()

local Window = Airflow:CreateWindow({
    Name = "LUNAR HUB",
    LoadingSubtitle = "v1.0",
    Icon = "moon",
    ToggleUIKeybind = "RightControl",
    ConfigurationSaving = { Enabled = true, FolderName = "TestHub" },
    Home = {
        Name = "Home",
        Title = "Home",
        Tier = "Free",
        Discord = "https://discord.gg/QN6Bc2WZMP",
        Stats = { "Players", "Session", "FPS", "Ping" },
    },
})

-- ===== Farmer =====
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

local CratesFolder    = Workspace:FindFirstChild("LootCrates")
local PropsFolder     = Workspace:WaitForChild("LootProps")
local LootFolder      = Workspace:WaitForChild("Loot")
local ParachuteFolder = Workspace:WaitForChild("ParachutePacks")

local Config = {
    InteractDelay = 0.15, MoveDelay = 0.25, MaxDistance = 5000, RetryInteract = 2,
    LootContainerOffset = CFrame.new(0, 0, -3), LootOffset = CFrame.new(0, 1, 0), LootWait = 0.2,
    ParachuteOffset = CFrame.new(0, 1, 0), ParachuteWait = 0.3,
    JumpAwayStuds = 1500, JumpAwayHeight = 50, FPressWait = 1, TouchFallback = true,
}

local Order = { Step1 = "Crates/Props", Step2 = "Loot", Step3 = "Parachute + TP + F" }
local StepsEnabled = true
local visitedContainers, visitedLoot = {}, {}
local running = false
local runnerTask = nil

local function getRoot()
    local char = LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart")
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
local function openContainer(obj)
    if visitedContainers[obj] then return end
    visitedContainers[obj] = true
    if not obj.Parent then return end
    if not teleportPlayerTo(obj, Config.LootContainerOffset) then visitedContainers[obj] = nil; return end
    task.wait(Config.InteractDelay)
    for _ = 1, Config.RetryInteract do
        if interactObj(obj) then break end
        task.wait(0.05)
    end
    task.wait(Config.MoveDelay)
end
local function collectLoot(item)
    if visitedLoot[item] then return end
    visitedLoot[item] = true
    if not item.Parent then return end
    if not teleportPlayerTo(item, Config.LootOffset) then visitedLoot[item] = nil; return end
    task.wait(Config.LootWait)
    local how = interactObj(item)
    print("[FS] loot:", item:GetFullName(), "->", how or "sem-interacao")
end
local function grabParachute()
    if not ParachuteFolder then return false end
    local chute
    for _, c in ipairs(ParachuteFolder:GetChildren()) do
        if getBase(c) then chute = c; break end
    end
    if not chute then return false end
    if not teleportPlayerTo(chute, Config.ParachuteOffset) then return false end
    task.wait(Config.ParachuteWait)
    local how = interactObj(chute)
    print("[FS] parachute:", chute:GetFullName(), "->", how or "sem-interacao")
    return true
end
local function teleportFarAway()
    local root = getRoot()
    if not root then return end
    local angle = math.random() * math.pi * 2
    local dir = Vector3.new(math.cos(angle), 1, math.sin(angle)).Unit
    local dest = root.Position + dir * Config.JumpAwayStuds + Vector3.new(0, Config.JumpAwayHeight, 0)
    root.CFrame = CFrame.new(dest)
    print("[FS] tp final:", tostring(dest))
end
local function pressF()
    local VIM = game:GetService("VirtualInputManager")
    if VIM and VIM.SendKeyEvent then
        VIM:SendKeyEvent(true, "F", false, game)
        task.wait(0.05)
        VIM:SendKeyEvent(false, "F", false, game)
        return
    end
    if typeof(keypress) == "function" then
        keypress(0x46)
        task.wait(0.05)
        keyrelease(0x46)
    end
end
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
local function doBlockContainer()
    if CratesFolder and #CratesFolder:GetChildren() > 0 then
        print("[FS] bloco: crates")
        sweep(CratesFolder, visitedContainers, openContainer)
    elseif PropsFolder and #PropsFolder:GetChildren() > 0 then
        print("[FS] bloco: LootProps")
        sweep(PropsFolder, visitedContainers, openContainer)
    end
end
local function doBlockLoot()
    if #LootFolder:GetChildren() > 0 then
        print("[FS] bloco: loot")
        sweep(LootFolder, visitedLoot, collectLoot)
    end
end
local function doBlockEscape()
    print("[FS] bloco: parachute -> tp -> F")
    if grabParachute() then
        task.wait(0.3)
        teleportFarAway()
        task.wait(Config.FPressWait)
        pressF()
    end
end
local function runSequence()
    if not StepsEnabled then return end
    visitedContainers, visitedLoot = {}, {}
    running = true
    local blocks = {
        ["Crates/Props"] = doBlockContainer,
        ["Loot"] = doBlockLoot,
        ["Parachute + TP + F"] = doBlockEscape,
    }
    local steps = {Order.Step1, Order.Step2, Order.Step3}
    for i, name in ipairs(steps) do
        if not running or not StepsEnabled then break end
        print("[FS] passo "..i.." — "..name)
        if blocks[name] then blocks[name]() end
        if i < #steps and running and StepsEnabled then task.wait(0.3) end
    end
    print("[FS] sequencia completa")
    running = false
end

-- ===== UI (Robly Airflow) =====
local Main = Window:CreateTab({ Name = "Main", Icon = "house" })
local Settings = Window:CreateTab({ Name = "Settings", Icon = "settings" })

local Farm = Main:CreateGroupbox({ Name = "Farming", Side = "Left" })
Farm:CreateDropdown({
    Name = "1st — First",
    Options = { "Crates/Props", "Loot", "Parachute + TP + F" },
    CurrentOption = Order.Step1,
    AllowNone = false,
    Flag = "OrderStep1",
    Callback = function(v)
        local choice = type(v) == "table" and v[1] or v
        Order.Step1 = choice
    end,
})
Farm:CreateDropdown({
    Name = "2nd — After First",
    Options = { "Crates/Props", "Loot", "Parachute + TP + F" },
    CurrentOption = Order.Step2,
    AllowNone = false,
    Flag = "OrderStep2",
    Callback = function(v)
        local choice = type(v) == "table" and v[1] or v
        Order.Step2 = choice
    end,
})
Farm:CreateDropdown({
    Name = "3rd — After Second",
    Options = { "Crates/Props", "Loot", "Parachute + TP + F" },
    CurrentOption = Order.Step3,
    AllowNone = false,
    Flag = "OrderStep3",
    Callback = function(v)
        local choice = type(v) == "table" and v[1] or v
        Order.Step3 = choice
    end,
})
Farm:CreateToggle({
    Name = "Enable & Start Farm",
    Flag = "FarmRunning",
    CurrentValue = false,
    Callback = function(v)
        StepsEnabled = v
        if v then
            local status = runnerTask and coroutine.status(runnerTask) or "dead"
            if status ~= "running" and status ~= "suspended" and status ~= "normal" then
                runnerTask = task.spawn(runSequence)
            end
        else
            running = false
        end
    end,
})
Farm:CreateButton({
    Name = "Reset Visited",
    Style = "Primary",
    Callback = function()
        visitedContainers, visitedLoot = {}, {}
        print("[FS] visited resetado")
    end,
})
Farm:CreateStatus({ Name = "State", Value = "<Success>Idle</Success>", Style = "Row", Pin = true })

Settings:CreateConfigManager({ Side = "Left" })
Settings:CreateThemeManager({ Side = "Right" })

Window:Notify({ Title = "LUNAR HUB", Content = "Carregado com sucesso.", Type = "Success", Duration = 3 })
