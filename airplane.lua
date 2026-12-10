--[[
	Auto Contract + FPS Boost - Airplane Simulator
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
    LoadingTitle = "Loading",
    LoadingSubtitle = "Please wait...",
    ConfigSettings = { ConfigFolder = "AirplaneHub" },
    KeySystem = false
})

local TabMain = Window:CreateTab({ Name = "Main" })

local func = nil
local searchFunc = false

-- ==========================================
-- FPS BOOST
-- ==========================================
local function applyFPSBoost()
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
    Luna:Notification({ Title = "FPS Boost", Content = "Applied!" })
end

-- ==========================================
-- AUTO CONTRACT
-- ==========================================
local function findMark()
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

local function hasContract()
    for i,v in pairs(player.Contracts:GetChildren()) do
        if v:FindFirstChild("IsSelected") and v:FindFirstChild("IsSelected").Value == true then
            return v
        end
    end
    return nil
end

local function startAutoContract(travelTime)
    getfenv().contracts = true

    if not searchFunc then
        searchFunc = true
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

    task.spawn(function()
        while getfenv().contracts do
            task.wait(1)
            pcall(function()
                if not hasContract() then
                    local frameMain = player.PlayerGui.Main.OnClick.Contracts.Frame.Main
                    if frameMain and frameMain:FindFirstChildOfClass("Frame") then
                        firesignal(frameMain:FindFirstChildOfClass("Frame").Button.Activated)
                    end
                    task.wait(3)
                    if func and not hasContract() then func() end
                end
            end)
            
            local chr = player.Character
            if chr and chr:FindFirstChild("Humanoid") and chr.Humanoid.SeatPart then
                local plane = chr.Humanoid.SeatPart.Parent.Parent
                
                if plane and plane.PrimaryPart then
                    -- LÓGICA DE VOO
                    if hasContract() ~= nil then
                        local v = findMark()
                        if v and v.Parent and v.Parent:FindFirstChild("Highlight") then
                            local destPos = v.Parent.Highlight.WorldPivot.Position
                            if player:DistanceFromCharacter(destPos) > 70 then
                                plane.PrimaryPart.Anchored = false
                                local TweenService = game:GetService("TweenService")
                                local TweenValue = Instance.new("CFrameValue")
                                TweenValue.Value = plane.PrimaryPart.CFrame
                                
                                local conn = TweenValue.Changed:Connect(function() 
                                    if plane and plane.PrimaryPart then plane:SetPrimaryPartCFrame(TweenValue.Value) end
                                end)
                                
                                -- Subir (8 segundos)
                                local t1 = TweenService:Create(TweenValue, TweenInfo.new(8), {Value = plane.PrimaryPart.CFrame + Vector3.new(0, 100, 0)})
                                t1:Play() t1.Completed:Wait()

                                -- Ir para o destino (Usa a velocidade escolhida)
                                local t2 = TweenService:Create(TweenValue, TweenInfo.new(travelTime), {Value = CFrame.new(destPos + Vector3.new(0, 100, 0))})
                                t2:Play() t2.Completed:Wait()

                                -- Descer (8 segundos)
                                local t3 = TweenService:Create(TweenValue, TweenInfo.new(8), {Value = CFrame.new(destPos)})
                                t3:Play() t3.Completed:Wait()

                                conn:Disconnect()
                                task.wait(3)
                            end
                        end
                    end
                end
            else
                -- Se não estiver em um avião, spawna um novo
                print("[Auto Contract] Spawning new vehicle...")
                local args = { planeName, Workspace:WaitForChild("Spawners"), "Original", true }
                pcall(function() ReplicatedStorage:WaitForChild("SpawnVehicle"):FireServer(table.unpack(args)) end)
                task.wait(5)
            end
        end
    end)
end

-- ==========================================
-- INTERFACE
-- ==========================================
TabMain:CreateButton({
    Name = "FPS Boost",
    Description = nil,
    Callback = function() applyFPSBoost() end
})

TabMain:CreateToggle({
    Name = "Auto Contract (PC)",
    Description = nil,
    CurrentValue = false,
    Callback = function(state)
        if state then startAutoContract(25) else getfenv().contracts = false end
    end
})

TabMain:CreateToggle({
    Name = "Auto Contract (Mobile)",
    Description = nil,
    CurrentValue = false,
    Callback = function(state)
        if state then startAutoContract(45) else getfenv().contracts = false end
    end
})
