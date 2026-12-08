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
local ajustouChao = false
local criouBase = false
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

    local function otimizar(obj)
        pcall(function()
            if obj:IsA("Model") then
                local seat = obj:FindFirstChildOfClass("VehicleSeat")
                if seat and (not seat.Occupant or seat.Occupant.Parent ~= player.Character) then
                    for _, part in ipairs(obj:GetDescendants()) do
                        if part:IsA("BasePart") then
                            part.Transparency = 1
                            part.CanCollide = false
                            part.CanTouch = false
                            part.CanQuery = false
                        elseif part:IsA("ParticleEmitter") or part:IsA("Trail") then
                            part.Enabled = false
                        end
                    end
                end
            end
            if obj:IsA("ParticleEmitter") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") or obj:IsA("Trail") then
                obj.Enabled = false
                obj:Destroy()
            elseif obj:IsA("Decal") or obj:IsA("Texture") then
                obj.Transparency = 1
            end
        end)
    end

    for _, obj in ipairs(Workspace:GetDescendants()) do
        otimizar(obj)
    end
    Workspace.DescendantAdded:Connect(function(obj)
        task.wait(0.5)
        otimizar(obj)
    end)
    
    Luna:Notification({
        Title = "FPS Boost",
        Icon = "speed",
        ImageSource = "Material",
        Content = "Aviões de outros jogadores removidos!"
    })
end

-- AUTO CONTRACT
local function findmark()
    local npcSpawns = Workspace:FindFirstChild("NpcSpawns")
    if npcSpawns then
        local marker = npcSpawns:FindFirstChild("LocationMarker", true)
        if marker then return marker end
    end

    for _, folderName in ipairs({"Map", "Contracts", "NPC", "Markers"}) do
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

-- BOTÕES DA INTERFACE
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
        ajustouChao = false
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

        if player.Character and player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.SeatPart ~= nil then
            getfenv().plane = player.Character.Humanoid.SeatPart.Parent.Parent.Name
        else
            getfenv().plane = "Cessna Skyhawk"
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

        -- LOOP DE VOO
        task.spawn(function()
            while getfenv().contracts do
                task.wait(0.5)
                local p, call = pcall(function()
                    local chr = player.Character
                    
                    if not chr or not chr:FindFirstChild("Humanoid") or not chr.Humanoid.SeatPart then
                        ajustouChao = false
                        local args = { getfenv().plane, Workspace:WaitForChild("Spawners"), "Original", true }
                        ReplicatedStorage:WaitForChild("SpawnVehicle"):FireServer(table.unpack(args))
                        
                        local tempoLimite = tick() + 8
                        while tick() < tempoLimite do
                            if player.Character and player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.SeatPart ~= nil then
                                break
                            end
                            task.wait(1)
                        end
                        return 
                    end

                    local plane = chr.Humanoid.SeatPart.Parent.Parent
                    
                    if not plane or not plane.PrimaryPart then 
                        task.wait(1)
                        return 
                    end

                    if not ajustouChao then
                        local myPos = chr.HumanoidRootPart.Position
                        local targetPos = Vector3.new(plane.PrimaryPart.Position.X, myPos.Y + 3, plane.PrimaryPart.Position.Z)
                        plane:PivotTo(CFrame.new(targetPos) * plane:GetPivot().Rotation)
                        plane.PrimaryPart.Anchored = true 
                        ajustouChao = true 
                        task.wait(1)
                    end

                    if not criouBase then
                        if not Workspace:FindFirstChild("justanormalpart") then
                            local new = Instance.new("Part", Workspace)
                            new.Name = "justanormalpart"
                            new.Anchored = true
                            new.CanCollide = false
                            new.CanTouch = false
                            new.CanQuery = false
                            new.Transparency = 1
                            new.Size = Vector3.new(10000,10,10000)
                            new.Position = chr.HumanoidRootPart.Position + Vector3.new(0,5000,0)
                        end
                        criouBase = true
                    end

                    if hascontract() ~= nil then
                        local v = findmark()
                        if v and v.Parent and v.Parent:FindFirstChild("Highlight") then
                            task.wait()
                            if v.ClassName == "Part" and player:DistanceFromCharacter(v.Parent.Highlight.WorldPivot.Position) > 70 then
                                local test = v.Parent
                                plane.PrimaryPart.Anchored = false
                                local TweenService = game:GetService("TweenService")
                                
                                local TweenInfoToUse = TweenInfo.new(2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, 0, false, 0)
                                local TweenValue = Instance.new("CFrameValue")
                                TweenValue.Value = plane:GetPrimaryPartCFrame()
                                TweenValue.Changed:Connect(function() plane:SetPrimaryPartCFrame(TweenValue.Value) end)
                                local OnTween = TweenService:Create(TweenValue, TweenInfoToUse, {Value= plane.PrimaryPart.CFrame+Vector3.new(0,100,0)})
                                OnTween:Play()
                                OnTween.Completed:Wait()

                                local TweenInfoToUse = TweenInfo.new(8, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, 0, false, 0)
                                local TweenValue = Instance.new("CFrameValue")
                                TweenValue.Value = plane:GetPrimaryPartCFrame()
                                TweenValue.Changed:Connect(function() plane:SetPrimaryPartCFrame(TweenValue.Value) end)
                                local OnTween = TweenService:Create(TweenValue, TweenInfoToUse, {Value= v.Parent.Highlight.WorldPivot+Vector3.new(0,100,0)})
                                OnTween:Play()
                                OnTween.Completed:Wait()

                                local TweenInfoToUse = TweenInfo.new(2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, 0, false, 0)
                                local TweenValue = Instance.new("CFrameValue")
                                TweenValue.Value = plane:GetPrimaryPartCFrame()
                                TweenValue.Changed:Connect(function() plane:SetPrimaryPartCFrame(TweenValue.Value) end)
                                local OnTween = TweenService:Create(TweenValue, TweenInfoToUse, {Value= v.Parent.Highlight.WorldPivot})
                                OnTween:Play()
                                OnTween.Completed:Wait()

                                Workspace:FindFirstChild("justanormalpart").CFrame = CFrame.new(plane.PrimaryPart.CFrame.X,v.Parent.CFrame.Y-30,plane.PrimaryPart.CFrame.Z)
                                plane.PrimaryPart.Anchored = true
                                task.wait(2)
                                
                            elseif v.ClassName ~= "Part" and player:DistanceFromCharacter(v.Position) > 70 then
                                local test = v.Parent
                                plane.PrimaryPart.Anchored = false
                                local TweenService = game:GetService("TweenService")
                                
                                local TweenInfoToUse = TweenInfo.new(2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, 0, false, 0)
                                local TweenValue = Instance.new("CFrameValue")
                                TweenValue.Value = plane:GetPrimaryPartCFrame()
                                TweenValue.Changed:Connect(function() plane:SetPrimaryPartCFrame(TweenValue.Value) end)
                                local OnTween = TweenService:Create(TweenValue, TweenInfoToUse, {Value= plane.PrimaryPart.CFrame+Vector3.new(0,100,0)})
                                OnTween:Play()
                                OnTween.Completed:Wait()

                                local TweenInfoToUse = TweenInfo.new(8, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, 0, false, 0)
                                local TweenValue = Instance.new("CFrameValue")
                                TweenValue.Value = plane:GetPrimaryPartCFrame()
                                TweenValue.Changed:Connect(function() plane:SetPrimaryPartCFrame(TweenValue.Value) end)
                                local OnTween = TweenService:Create(TweenValue, TweenInfoToUse, {Value= v.Parent.Highlight.WorldPivot+Vector3.new(0,100,0)})
                                OnTween:Play()
                                OnTween.Completed:Wait()

                                local TweenInfoToUse = TweenInfo.new(2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, 0, false, 0)
                                local TweenValue = Instance.new("CFrameValue")
                                TweenValue.Value = plane:GetPrimaryPartCFrame()
                                TweenValue.Changed:Connect(function() plane:SetPrimaryPartCFrame(TweenValue.Value) end)
                                local OnTween = TweenService:Create(TweenValue, TweenInfoToUse, {Value= v.Parent.Highlight.WorldPivot})
                                OnTween:Play()
                                OnTween.Completed:Wait()

                                Workspace:FindFirstChild("justanormalpart").CFrame = CFrame.new(plane.PrimaryPart.CFrame.X,v.CFrame.Y-30,plane.PrimaryPart.CFrame.Z)
                                plane.PrimaryPart.Anchored = true
                                task.wait(2)
                            end
                        else
                            if plane.PrimaryPart then
                                plane.PrimaryPart.Anchored = true
                            end
                        end
                    end
                end)
                
                if p == false then
                    warn(p, call)
                end
            end
        end)
    end
})
