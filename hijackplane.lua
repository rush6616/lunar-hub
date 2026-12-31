-- F Society — farmer + Robly Airflow UI + CrewPhantom Farm (Lobby/Game Switch)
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

-- ===== Services & State =====
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

local READY_DELAY = 15
local SEAT1_DELAY = 1
local CLICK_TIMEOUT = 5
local WAIT_TIMEOUT = 5
local LAUNCH_DELAY = 0.5
local LAUNCH_TIMEOUT = 5
local BETWEEN_CYCLES = 2
local MAX_ATTEMPTS = 5
local NO_SEAT_DELAY = 1.5
local OCCUPIED_RADIUS = 12
local GAME_LOAD_WAIT = 10
local GAME_PLAYER_THRESHOLD = 2

local Config = {
    InteractDelay = 0.15, MoveDelay = 0.25, MaxDistance = 5000, RetryInteract = 2,
    LootContainerOffset = CFrame.new(0, 0, -3), LootOffset = CFrame.new(0, 1, 0), LootWait = 0.2,
    ParachuteOffset = CFrame.new(0, 1, 0), ParachuteWait = 0.3,
    JumpAwayStuds = 1500, JumpAwayHeight = 50, FPressWait = 1, TouchFallback = true,
}

local Order = { Step1 = "Crates/Props", Step2 = "Loot", Step3 = "Parachute + TP + F" }
local StepsEnabled = false
local visitedContainers, visitedLoot = {}, {}
local running = false
local runnerTask = nil

local remoteFired = false
local hookInstalled = false

-- ===== Helpers =====
local function isInGame()
    if Workspace:FindFirstChild("Airfield") then
        return false
    end
    return Workspace:FindFirstChild("PlaneInterior") ~= nil
end

local function getPlayerCount()
    local n = 0
    for _ in ipairs(Players:GetPlayers()) do
        n = n + 1
    end
    return n
end

local function waitGameLoad()
    print("[SERVER] aguardando jogo carregar por completo ("..GAME_LOAD_WAIT.."s)...")
    task.wait(GAME_LOAD_WAIT)
    local t0 = tick()
    while tick() - t0 < 15 do
        local char = LocalPlayer.Character
        if char and char:FindFirstChild("HumanoidRootPart") then
            break
        end
        task.wait(0.5)
    end
    print("[SERVER] carregamento completo, checando players...")
end

local function getRoot(player)
    local p = player or LocalPlayer
    local char = p.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function getBase(obj)
    if obj:IsA("BasePart") then return obj end
    return obj:FindFirstChildWhichIsA("BasePart")
end

local function getFolder(name, timeout)
    local f = Workspace:FindFirstChild(name)
    if f then return f end
    if timeout and Workspace.WaitForChild then
        local ok, res = pcall(function() return Workspace:WaitForChild(name, timeout) end)
        if ok then return res end
    end
    return nil
end

local function getGuiCard()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return nil end
    local card = pg:FindFirstChild("CrewCard")
    if not card then return nil end
    local root = card:FindFirstChild("Root")
    if not root then return nil end
    return root:FindFirstChild("Boarding")
end

local function getCrewCountFromUI()
    local boarding = getGuiCard()
    if not boarding then return nil end
    for _, d in ipairs(boarding:GetChildren()) do
        if d:IsA("TextLabel") then
            local cur = d.Text:match("^(%d+)%s*/%s*%d+$")
            if cur then return tonumber(cur) end
        end
    end
    return nil
end

local function getUITitlePhantomNumber()
    local boarding = getGuiCard()
    if not boarding then return nil end
    for _, d in ipairs(boarding:GetChildren()) do
        if d:IsA("TextLabel") and d.Text:match("Phantom") then
            local n = d.Text:match("(%d+)")
            if n then return tonumber(n) end
        end
    end
    return nil
end

local function isLocalPlayerSeated()
    local boarding = getGuiCard()
    if not boarding then return false end
    local frame = boarding:FindFirstChild("Frame")
    if not frame then return false end
    for _, seat in ipairs(frame:GetChildren()) do
        if seat.Name:match("^Seat%d+$") then
            local lbl = seat:FindFirstChild("TextLabel")
            if lbl and lbl.Text == "You" then
                return true
            end
        end
    end
    return false
end

local function countSeatsOpen(phantom)
    local open, total = 0, 0
    for _, d in ipairs(phantom:GetDescendants()) do
        if d:IsA("Seat") or d:IsA("VehicleSeat") then
            total = total + 1
            if not d.Occupant then open = open + 1 end
        end
    end
    return open, total
end

local function isPhantomOccupiedByNearbyPlayer(phantom, radius)
    local ref = phantom:FindFirstChild("MC130X")
    if ref then
        local root = ref:FindFirstChild("ROOT_MC130X")
        if root then
            local hull = root:FindFirstChild("Fuselage_Hull")
            if hull then
                local cargo = hull:FindFirstChild("Interior_CargoBay")
                if cargo then ref = cargo end
            end
        end
    end
    if not ref then ref = phantom end

    local refPos
    if ref:IsA("BasePart") then
        refPos = ref.Position
    else
        local b = getBase(ref)
        if not b then return false end
        refPos = b.Position
    end

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - refPos).Magnitude <= radius then
                return true, p.Name
            end
        end
    end
    return false
end

local function fireSignal(btn)
    if not btn or not btn:IsA("GuiButton") then return 0 end
    local count = 0
    for _, sig in ipairs({"Activated", "MouseButton1Down", "MouseButton1Up", "MouseButton1Click"}) do
        local s = btn[sig]
        if s then
            local conns = getconnections and getconnections(s)
            if conns and #conns > 0 then
                for _, c in ipairs(conns) do
                    pcall(c.Fire, c)
                    count = count + 1
                end
            elseif firesignal then
                pcall(firesignal, s)
                count = count + 1
            end
        end
    end
    return count
end

local function findSeat1()
    local boarding = getGuiCard()
    if not boarding then return nil end
    local seat = boarding:FindFirstChild("Seat1", true)
    if seat and seat:IsA("GuiButton") then return seat end
    for _, d in ipairs(boarding:GetDescendants()) do
        if d.Name == "Seat1" and d:IsA("GuiButton") then return d end
    end
    return seat
end

local function findLaunch()
    local boarding = getGuiCard()
    if not boarding then return nil end
    return boarding:FindFirstChild("Launch", true)
end

local function waitForSeat1(timeout)
    local t0 = tick()
    while tick() - t0 < timeout do
        if isInGame() then return nil end
        local s = findSeat1()
        if s then return s end
        task.wait(0.1)
    end
    return nil
end

local function waitForLaunch(timeout)
    local t0 = tick()
    while tick() - t0 < timeout do
        if isInGame() then return nil end
        local l = findLaunch()
        if l then return l end
        task.wait(0.1)
    end
    return nil
end

local function installRemoteHook()
    if hookInstalled then return end
    hookInstalled = true

    if hookmetamethod then
        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
            local method = getnamecallmethod()
            if method == "FireServer" and typeof(self) == "Instance" and self.Name == "CrewAction" then
                local args = {...}
                if args[1] == "size" then
                    remoteFired = true
                    print("[REMOTE] CrewAction:FireServer('size', ...) detectado (name match)")
                end
            end
            return oldNamecall(self, ...)
        end)
        print("[REMOTE] hook __namecall instalado (name match)")
        return
    end

    print("[REMOTE] nenhum hook disponivel")
end

local function getCrewPhantoms()
    local airfield = Workspace:FindFirstChild("Airfield")
    if not airfield then return nil end
    local apron = airfield:FindFirstChild("Apron")
    if not apron then return nil end
    return apron:FindFirstChild("CrewPhantoms")
end

local function pickFreePhantom()
    local crew = getCrewPhantoms()
    if not crew then return nil end

    local candidates = {}
    for _, c in ipairs(crew:GetChildren()) do
        if c.Name:match("^CrewPhantom%d+$") then table.insert(candidates, c) end
    end
    table.sort(candidates, function(a, b)
        return (tonumber(a.Name:match("%d+")) or 0) < (tonumber(b.Name:match("%d+")) or 0)
    end)

    local total, withGear = 0, 0
    for _, c in ipairs(candidates) do
        total = total + 1
        if c:FindFirstChild("Gear2") then withGear = withGear + 1 end
    end
    print(string.format("[SCAN] phantoms=%d | com Gear2=%d", total, withGear))

    local uiPhantomNum = getUITitlePhantomNumber()
    local uiCount = getCrewCountFromUI()

    for _, phantom in ipairs(candidates) do
        local gear2 = phantom:FindFirstChild("Gear2")
        if gear2 then
            local phantomNum = tonumber(phantom.Name:match("%d+")) or 0
            local open, seatTotal = countSeatsOpen(phantom)
            local free
            if seatTotal > 0 then
                free = (open == seatTotal)
            else
                if uiPhantomNum and uiPhantomNum == phantomNum and uiCount then
                    free = (uiCount <= 1)
                else
                    local occupied, who = isPhantomOccupiedByNearbyPlayer(phantom, OCCUPIED_RADIUS)
                    if occupied then
                        print("[SKIP]", phantom.Name, "jogador perto:", who)
                        free = false
                    else
                        free = true
                    end
                end
            end

            if free then
                local occupied, who = isPhantomOccupiedByNearbyPlayer(phantom, OCCUPIED_RADIUS)
                if occupied then
                    print("[SKIP]", phantom.Name, "jogador perto:", who)
                else
                    return phantom
                end
            else
                print("[SKIP]", phantom.Name, "cheio (open="..tostring(open).."/"..tostring(seatTotal)..", ui="..tostring(uiCount)..")")
            end
        end
    end
    return nil
end

local function switchToLowestServer()
    local placeId = game.PlaceId
    local url = string.format(
        "https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100",
        placeId
    )

    local ok, raw = pcall(function()
        return game:HttpGet(url)
    end)
    if not ok or type(raw) ~= "string" then
        print("[SERVER] HttpGet falhou:", tostring(raw))
        return false
    end

    local ok2, data = pcall(function()
        return HttpService:JSONDecode(raw)
    end)
    if not ok2 or type(data) ~= "table" or type(data.data) ~= "table" then
        print("[SERVER] JSON invalido")
        return false
    end

    local server
    for _, srv in ipairs(data.data) do
        if srv and srv.id and tostring(srv.id) ~= tostring(game.JobId) then
            server = srv
            break
        end
    end

    if not server then
        print("[SERVER] nenhum servidor valido")
        return false
    end

    print(string.format("[SERVER] teleport -> %s | playing=%d",
        tostring(server.id), server.playing or 0))

    local ok3, err = pcall(function()
        TeleportService:TeleportToPlaceInstance(placeId, tostring(server.id), LocalPlayer)
    end)
    if ok3 then
        print("[SERVER] teleporte iniciado")
        return true
    end
    print("[SERVER] TeleportToPlaceInstance falhou:", tostring(err))
    return false
end

-- ===== In-Game Farmer Functions =====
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
    local folder = getFolder("ParachutePacks", 5)
    if not folder then return false end
    local chute
    for _, c in ipairs(folder:GetChildren()) do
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

local function pressReadyButton(timeout)
    timeout = timeout or 10
    local t0 = tick()
    while tick() - t0 < timeout do
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        if pg then
            local hud = pg:FindFirstChild("PhantomBayHUD")
            if hud then
                local root = hud:FindFirstChild("Root")
                if root then
                    local ready = root:FindFirstChild("Ready")
                    if ready then
                        local btn = ready:FindFirstChild("ImageButton")
                        if btn and btn.Visible then
                            local n = fireSignal(btn)
                            print("[FS] Ready.ImageButton:", btn:GetFullName(),
                                "visivel="..tostring(btn.Visible),
                                "ativo="..tostring(btn.Active),
                                "sinais="..tostring(n))
                            return true
                        end
                    end
                end
            end
        end
        task.wait(0.2)
    end
    print("[FS] Ready.ImageButton nao apareceu em", timeout, "s")
    return false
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
    local crates = getFolder("LootCrates", 2)
    local props  = getFolder("LootProps", 2)
    if crates and #crates:GetChildren() > 0 then
        print("[FS] bloco: crates")
        sweep(crates, visitedContainers, openContainer)
    elseif props and #props:GetChildren() > 0 then
        print("[FS] bloco: LootProps")
        sweep(props, visitedContainers, openContainer)
    else
        print("[FS] bloco: crates/props vazio")
    end
end

local function doBlockLoot()
    local loot = getFolder("Loot", 2)
    if loot and #loot:GetChildren() > 0 then
        print("[FS] bloco: loot")
        sweep(loot, visitedLoot, collectLoot)
    else
        print("[FS] bloco: loot vazio")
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

local function runInGameSequence()
    if not StepsEnabled then return end
    visitedContainers, visitedLoot = {}, {}
    running = true

    getFolder("LootCrates", 2)
    getFolder("LootProps", 2)
    getFolder("Loot", 2)
    getFolder("ParachutePacks", 2)

    if not pressReadyButton(10) then
        print("[FS] aviso: Ready nao clicado, seguindo mesmo assim")
    end
    task.wait(READY_DELAY)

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

-- ===== Lobby CrewPhantom Farm Loop =====
local function runLobbyFarmLoop()
    installRemoteHook()

    if isInGame() then
        return
    end
    print("[OK] lobby detectado, iniciando script...")

    local failCount = 0
    local noPhantomCount = 0

    while StepsEnabled and not isInGame() do
        if not hookInstalled then
            installRemoteHook()
        end

        local root = getRoot()
        if not root then
            print("[WAIT] HumanoidRootPart ausente...")
            task.wait(1)
        else
            local chosen = pickFreePhantom()
            if not chosen then
                noPhantomCount = noPhantomCount + 1
                print("[WAIT] nenhum CrewPhantom livre, aguardando...", noPhantomCount)
                task.wait(BETWEEN_CYCLES)
            else
                noPhantomCount = 0
                print("[ATTEMPT CYCLE] phantom:", chosen.Name)

                local gear2 = chosen:FindFirstChild("Gear2")
                local base = gear2 and getBase(gear2)
                if not base then
                    print("[TP] Gear2 sem BasePart em", chosen.Name)
                    failCount = failCount + 1
                else
                    if isInGame() then
                        print("[PAUSE] PlaneInterior antes do TP, saindo do loop")
                        break
                    else
                        root.CFrame = base.CFrame
                        print("[TP] ok ->", base:GetFullName())
                        task.wait(SEAT1_DELAY)

                        if isInGame() then
                            print("[PAUSE] PlaneInterior apos TP, saindo do loop")
                            break
                        else
                            if isLocalPlayerSeated() then
                                print("[SKIP] ja sentado no Seat1 (You) - nao reclicando")
                                task.wait(LAUNCH_DELAY)
                                local launch = waitForLaunch(LAUNCH_TIMEOUT)
                                if launch then
                                    print("[CLICK] Launch:", launch:GetFullName(), "sinais:", fireSignal(launch))
                                else
                                    print("[CLICK] Launch nao encontrado")
                                end
                                failCount = 0
                            else
                                local seat = waitForSeat1(WAIT_TIMEOUT)
                                if not seat then
                                    print("[NO SEAT] Seat1 nao encontrado; aguardando", NO_SEAT_DELAY, "s")
                                    task.wait(NO_SEAT_DELAY)
                                    failCount = failCount + 1
                                else
                                    local n = fireSignal(seat)
                                    print("[CLICK] Seat1:", seat:GetFullName(), "sinais:", n)

                                    local t0 = tick()
                                    local seated = false
                                    while not remoteFired and not seated and tick() - t0 < CLICK_TIMEOUT do
                                        if isInGame() then break end
                                        seated = isLocalPlayerSeated()
                                        task.wait(0.1)
                                    end

                                    if remoteFired or seated then
                                        print("[DONE] sucesso detectado (remote="..tostring(remoteFired)..", seated="..tostring(seated)..")")
                                        task.wait(LAUNCH_DELAY)
                                        local launch = waitForLaunch(LAUNCH_TIMEOUT)
                                        if launch then
                                            print("[CLICK] Launch:", launch:GetFullName(), "sinais:", fireSignal(launch))
                                        else
                                            print("[CLICK] Launch nao encontrado")
                                        end
                                        remoteFired = false
                                        failCount = 0
                                    else
                                        print("[RETRY] remote nao detectado e nao sentou")
                                        failCount = failCount + 1
                                    end
                                end
                            end
                        end
                    end
                end

                print("[FAILCOUNT]", failCount, "/", MAX_ATTEMPTS)

                if failCount >= MAX_ATTEMPTS then
                    print("[SERVER] 5 falhas seguidas -> trocando para servidor com menos players")
                    if switchToLowestServer() then
                        task.wait(5)
                    end
                    failCount = 0
                end
            end
            task.wait(BETWEEN_CYCLES)
        end
    end

    print("[LOBBY] saindo do loop (isInGame="..tostring(isInGame())..")")
end

-- ===== Unified Auto Farm Runner =====
local function autoFarmRunner()
    local wasInGame = false
    while StepsEnabled do
        if isInGame() then
            if not wasInGame then
                waitGameLoad()
                wasInGame = true
            end
            local count = getPlayerCount()
            if count >= GAME_PLAYER_THRESHOLD then
                print("[SERVER] No jogo com", count, "pessoas (>=2) -> trocando de servidor")
                if switchToLowestServer() then
                    task.wait(5)
                end
                task.wait(BETWEEN_CYCLES)
            else
                print("[AUTO] No jogo detectado, rodando farmer in-game...")
                runInGameSequence()
                while StepsEnabled and isInGame() do
                    if getPlayerCount() >= GAME_PLAYER_THRESHOLD then
                        print("[SERVER] Muitos players no jogo (", getPlayerCount(), ") -> trocando de servidor")
                        if switchToLowestServer() then
                            task.wait(5)
                        end
                        break
                    end
                    task.wait(1)
                end
                print("[AUTO] saiu do jogo, aguardando proximo ciclo")
            end
        else
            wasInGame = false
            print("[AUTO] No lobby detectado, rodando crew phantom farm...")
            runLobbyFarmLoop()
        end
        task.wait(1)
    end
end

-- ===== UI (Robly Airflow) =====
local Main = Window:CreateTab({ Name = "Main", Icon = "house" })
local Settings = Window:CreateTab({ Name = "Settings", Icon = "settings" })

local Farm = Main:CreateGroupbox({ Name = "Farming", Side = "Left" })

local FarmDropdown1 = Farm:CreateDropdown({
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

local FarmDropdown2 = Farm:CreateDropdown({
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

local FarmDropdown3 = Farm:CreateDropdown({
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

local FarmToggle = Farm:CreateToggle({
    Name = "Enable & Start Farm",
    Flag = "FarmRunning",
    CurrentValue = StepsEnabled,
    Callback = function(v)
        StepsEnabled = v
        if v then
            local status = runnerTask and coroutine.status(runnerTask) or "dead"
            if status ~= "running" and status ~= "suspended" and status ~= "normal" then
                runnerTask = task.spawn(autoFarmRunner)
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

-- ===== Auto Load sincronização =====
task.defer(function()
    task.wait(0.5)

    if not Window then
        print("[FS] Window nil no auto load")
        return
    end

    if Window.LoadAutoload then
        local ok, res = pcall(function() return Window:LoadAutoload() end)
        print("[FS] LoadAutoload:", ok, tostring(res))
    end

    local okList, configs = pcall(function() return Window:ListConfigs() end)
    if okList and type(configs) == "table" and configs[1] then
        local name = type(configs[1]) == "table" and (configs[1].Name or configs[1].name) or configs[1]
        if name and Window.LoadConfig then
            local okLoad, res = pcall(function() return Window:LoadConfig(name) end)
            print("[FS] LoadConfig("..tostring(name).."):", okLoad, tostring(res))
        end
    end

    local ok1, d1 = pcall(function() return FarmDropdown1:Get() end)
    local ok2, d2 = pcall(function() return FarmDropdown2:Get() end)
    local ok3, d3 = pcall(function() return FarmDropdown3:Get() end)
    if ok1 and d1 then Order.Step1 = type(d1) == "table" and d1[1] or d1 end
    if ok2 and d2 then Order.Step2 = type(d2) == "table" and d2[1] or d2 end
    if ok3 and d3 then Order.Step3 = type(d3) == "table" and d3[1] or d3 end

    local ok4, savedToggle = pcall(function() return FarmToggle:Get() end)
    if ok4 and savedToggle then
        StepsEnabled = true
        FarmToggle:Set(true, true)
        local status = runnerTask and coroutine.status(runnerTask) or "dead"
        if status ~= "running" and status ~= "suspended" and status ~= "normal" then
            runnerTask = task.spawn(autoFarmRunner)
        end
        print("[FS] Auto load: FarmRunning=true, runner iniciado")
    else
        print("[FS] Auto load: FarmRunning=false")
    end

    print("[FS] Auto load: Order=", Order.Step1, Order.Step2, Order.Step3,
        "FarmRunning=", tostring(StepsEnabled))
end)
