--[[
	Auto Contract + FPS Boost - Airplane Simulator (Voo Ultra Lento)
]]
local vu = game:GetService("VirtualUser")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local player = Players.LocalPlayer

player.Idled:Connect(function()
    vu:Button2Down(Vector2.new(0,0), Workspace.CurrentCamera.CFrame)
    task.wait(1)
    vu:Button2Up(Vector2.new(0,0), Workspace.CurrentCamera.CFrame)
end)

if Workspace:FindFirstChild("justanormalpart") then
    Workspace.justanormalpart:Destroy()
end

-- Interface (Luna)
local Luna = loadstring(game:HttpGet("https://raw.githubusercontent.com/Nebula-Softworks/Luna-Interface-Suite/refs/heads/master/source.lua", true))()

local Window = Luna:CreateWindow({
    Name = "Airplane Simulator",
    Subtitle = "Auto Contract + FPS",
    LogoID = "82795327169782",
    LoadingEnabled = true,
    LoadingTitle = "Carregando",
    LoadingSubtitle = "Aguarde...",
    ConfigSettings = { ConfigFolder = "AirplaneHub" },
    KeySystem = false
})

local Tab = Window:CreateTab({
    Name = "Main",
    Icon = "home",
    ImageSource = "Material",
    ShowTitle = true
})

local func = nil
local buscaFunc = false

-- FPS BOOST
local function aplicarFPSBoost()
    pcall(function()
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 100000
        Lighting.Brightness = 2
        Lighting.EnvironmentDiffuseScale = 0
        Lighting.EnvironmentSpecularScale = 0
        for _, effect in ipairs(Lighting:GetChildren()) do
            if effect:IsA("PostEffect") or effect:IsA("Atmosphere") or effect:IsA("Sky") then
                effect:Destroy()
            end
        end
    end)
    
    Luna:Notification({ Title = "FPS Boost", Icon = "speed", ImageSource = "Material", Content = "Aplicado!" })
end

-- AUTO CONTRACT
local function findmark()
    for _, folderName in ipairs({"NpcSpawns", "Map", "Contracts", "NPC", "Markers"}) do
        local folder = Workspace:FindFirstChild(folderName)
        if folder then
            local marker = folder:FindFirstChild("LocationMarker", true)
            if marker then return marker end
        end
    end
    local startTime = tick()
    for i,v in pairs(Workspace:GetDescendants()) do
        if tick() - startTime > 2 then break end
        if v.Name == "LocationMarker" then return v end
    end
    return nil
end

local function hascontract()
    for i,v in pairs(player.Contracts:GetChildren()) do
        if v:FindFirstChild("IsSelected") and v:FindFirstChild("IsSelected").Value == true then
            return v
        end
    end
    return nil
end

Tab:CreateButton({
    Name = "FPS Boost",
    Description = nil,
    Callback = function()
        aplicarFPSBoost()
    end
})

Tab:CreateToggle({
    Name = "Auto Contract",
    Description = nil,
    CurrentValue = false,
    Callback = function(state)
        getfenv().contracts = state
        if not state then return end

        if not buscaFunc then
            buscaFunc = true
            for i,v in pairs(getgc(true)) do
                if type(v) == "function" and getfenv(v).script == player.PlayerGui.Main.OnClick.Contracts.Frame.ContractsUI then
                    if getinfo(v).name == "OnMark" then
                        func = v
                        break
                    end
                end
            end
        end

        local planeName = "Cessna Skyhawk"
        if player.Character and player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.SeatPart then
            planeName = player.Character.Humanoid.SeatPart.Parent.Parent.Name
        end

        -- LOOP DE PEGAR CONTRATO
        task.spawn(function()
            while getfenv().contracts do
                task.wait(1)
                pcall(function()
                    if not hascontract() then
                        local frameMain = player.PlayerGui.Main.OnClick.Contracts.Frame.Main
                        if frameMain and frameMain:FindFirstChildOfClass("Frame") then
                            firesignal(frameMain:FindFirstChildOfClass("Frame").Button.Activated)
                        end
                        task.wait(3)
                        if func and not hascontract() then
                            func()
                        end
                    end
                end)
            end
        end)

        -- LOOP DE VOO (LENTO)
        task.spawn(function()
            while getfenv().contracts do
                task.wait(1)
                local chr = player.Character
                
                if not chr or not chr:FindFirstChild("Humanoid") or not chr.Humanoid.SeatPart then
                    print("[Auto Contract] Sem avião. Spawnando...")
                    local args = { planeName, Workspace:WaitForChild("Spawners"), "Original", true }
                    pcall(function()
                        ReplicatedStorage:WaitForChild("SpawnVehicle"):FireServer(table.unpack(args))
                    end)
                    task.wait(5)
                else
                    local plane = chr.Humanoid.SeatPart.Parent.Parent
                    
                    if not plane or not plane.PrimaryPart then 
                        task.wait(2)
                    else
                        if hascontract() ~= nil then
                            local v = findmark()
                            if v and v.Parent and v.Parent:FindFirstChild("Highlight") then
                                
                                local destPos = v.Parent.Highlight.WorldPivot.Position
                                
                                if player:DistanceFromCharacter(destPos) > 70 then
                                    plane.PrimaryPart.Anchored = false
                                    
                                    local TweenService = game:GetService("TweenService")
                                    local TweenValue = Instance.new("CFrameValue")
                                    TweenValue.Value = plane.PrimaryPart.CFrame
                                    
                                    local conn = TweenValue.Changed:Connect(function() 
                                        if plane and plane.PrimaryPart then 
                                            plane:SetPrimaryPartCFrame(TweenValue.Value) 
                                        end
                                    end)
                                    
                                    -- Subir LENTO (8 segundos)
                                    local t1 = TweenService:Create(TweenValue, TweenInfo.new(8), {Value = plane.PrimaryPart.CFrame + Vector3.new(0, 100, 0)})
                                    t1:Play()
                                    t1.Completed:Wait()

                                    -- Ir para o destino MUITO LENTO (25 segundos)
                                    local t2 = TweenService:Create(TweenValue, TweenInfo.new(25), {Value = CFrame.new(destPos + Vector3.new(0, 100, 0))})
                                    t2:Play()
                                    t2.Completed:Wait()

                                    -- Descer LENTO (8 segundos)
                                    local t3 = TweenService:Create(TweenValue, TweenInfo.new(8), {Value = CFrame.new(destPos)})
                                    t3:Play()
                                    t3.Completed:Wait()

                                    conn:Disconnect()
                                    
                                    task.wait(3)
                                end
                            else
                                task.wait(2)
                            end
                        end
                    end
                end
            end
        end)
    end
})
