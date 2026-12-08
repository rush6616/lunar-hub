--[[
	Auto Contract - Airplane Simulator (Voo Suave)
]]
local vu = game:GetService("VirtualUser")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer

-- Anti-AFK
player.Idled:Connect(function()
    vu:Button2Down(Vector2.new(0,0), Workspace.CurrentCamera.CFrame)
    task.wait(1)
    vu:Button2Up(Vector2.new(0,0), Workspace.CurrentCamera.CFrame)
end)

-- Interface (Fluent)
local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"))()
local Window = Fluent:CreateWindow({
    Title = "Airplane Simulator",
    SubTitle = "",
    TabWidth = 160,
    Size = UDim2.fromOffset(500, 300),
    Acrylic = true,
    Theme = "Dark",
    MinimizeKey = Enum.KeyCode.LeftControl
})

local Tabs = {
    Main = Window:AddTab({ Title = "Main", Icon = "" }),
}

local func = nil
local ajustouChao = false

local Toggle = Tabs.Main:AddToggle("MyToggle", {
    Title = "Auto Contract",
    Description = "",
    Default = false,
    Callback = function(state)
        getfenv().contracts = state
        ajustouChao = false
        if not state then return end

        local function hascontract()
            local contract = nil
            for i,v in pairs(player.Contracts:GetChildren()) do
                if v:FindFirstChild("IsSelected") and v:FindFirstChild("IsSelected").Value == true then
                    contract = v
                    task.wait()
                end
            end
            return contract
        end

        local function findmark()
            local check = nil
            for i,v in pairs(Workspace:GetDescendants()) do
                if v.Name == "LocationMarker" then
                    check = v
                    task.wait()
                end
            end
            return check
        end

        if player.Character and player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.SeatPart ~= nil then
            getfenv().plane = player.Character.Humanoid.SeatPart.Parent.Parent.Name
        else
            getfenv().plane = "Cessna Skyhawk"
        end

        -- Loop de pegar contrato
        spawn(function()
            while getfenv().contracts do
                task.wait(0.1)
                pcall(function()
                    if hascontract() == nil or findmark() == nil then
                        local frameMain = player.PlayerGui.Main.OnClick.Contracts.Frame.Main
                        if frameMain and frameMain:FindFirstChildOfClass("Frame") then
                            firesignal(frameMain:FindFirstChildOfClass("Frame").Button.Activated)
                        end
                        
                        task.wait(3)
                        if func == nil then
                            for i,v in pairs(getgc(true)) do
                                if type(v) == "function" and getfenv(v).script == player.PlayerGui.Main.OnClick.Contracts.Frame.ContractsUI then
                                    if getinfo(v).name == "OnMark" then
                                        warn(getinfo(v).name)
                                        func = v
                                        v()
                                        task.wait()
                                    end
                                end
                            end
                        elseif func ~= nil and findmark() == nil then
                            func()
                        end
                    end
                end)
            end
        end)

        -- Loop principal de voo e spawn
        while getfenv().contracts do
            task.wait(0.1)
            local p, call = pcall(function()
                local chr = player.Character
                
                -- 1. SE NÃO ESTIVER EM UM AVIÃO, DÁ SPAWN
                if not chr or not chr:FindFirstChild("Humanoid") or not chr.Humanoid.SeatPart then
                    print("[Auto Contract] Sem avião. Spawnando...")
                    ajustouChao = false
                    
                    local args = {
                        getfenv().plane,
                        Workspace:WaitForChild("Spawners"),
                        "Original",
                        true,
                    }
                    
                    local remote = ReplicatedStorage:WaitForChild("SpawnVehicle")
                    remote:FireServer(table.unpack(args))
                    
                    local tempoLimite = tick() + 5
                    while tick() < tempoLimite do
                        if player.Character and player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.SeatPart ~= nil then
                            break
                        end
                        task.wait(0.5)
                    end
                    return 
                end

                -- 2. SE ESTIVER NO AVIÃO
                local plane = chr.Humanoid.SeatPart.Parent.Parent
                
                -- Puxa o avião para o chão na primeira vez
                if not ajustouChao and plane.PrimaryPart then
                    local myPos = chr.HumanoidRootPart.Position
                    local targetPos = Vector3.new(plane.PrimaryPart.Position.X, myPos.Y + 3, plane.PrimaryPart.Position.Z)
                    plane:PivotTo(CFrame.new(targetPos) * plane:GetPivot().Rotation)
                    plane.PrimaryPart.Anchored = true 
                    ajustouChao = true 
                    task.wait(1)
                end

                if not Workspace:FindFirstChild("justanormalpart") then
                    local new = Instance.new("Part", Workspace)
                    new.Name = "justanormalpart"
                    new.Anchored = true
                    new.Size = Vector3.new(10000,10,10000)
                    new.Position = chr.HumanoidRootPart.Position + Vector3.new(0,5000,0)
                end

                if hascontract() ~= nil then
                    local v = findmark()
                    if v ~= nil and getfenv().contracts == true then
                        task.wait()
                        
                        -- Lógica de Voo (Part)
                        if v.ClassName == "Part" and player:DistanceFromCharacter(v.Parent.Highlight.WorldPivot.Position) > 70 then
                            local test = v.Parent
                            plane.PrimaryPart.Anchored = false
                            local TweenService = game:GetService("TweenService")
                            
                            -- SUBIR SUAVE (2 segundos)
                            local TweenInfoToUse = TweenInfo.new(2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, 0, false, 0)
                            local TweenValue = Instance.new("CFrameValue")
                            TweenValue.Value = plane:GetPrimaryPartCFrame()
                            TweenValue.Changed:Connect(function() plane:SetPrimaryPartCFrame(TweenValue.Value) end)
                            local OnTween = TweenService:Create(TweenValue, TweenInfoToUse, {Value= plane.PrimaryPart.CFrame+Vector3.new(0,100,0)})
                            OnTween:Play()
                            OnTween.Completed:Wait()

                            -- IR PARA FRENTE SUAVE (8 segundos)
                            local TweenInfoToUse = TweenInfo.new(8, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, 0, false, 0)
                            local TweenValue = Instance.new("CFrameValue")
                            TweenValue.Value = plane:GetPrimaryPartCFrame()
                            TweenValue.Changed:Connect(function() plane:SetPrimaryPartCFrame(TweenValue.Value) end)
                            local OnTween = TweenService:Create(TweenValue, TweenInfoToUse, {Value= v.Parent.Highlight.WorldPivot+Vector3.new(0,100,0)})
                            OnTween:Play()
                            OnTween.Completed:Wait()

                            -- DESCER SUAVE (2 segundos)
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
                            
                        -- Lógica de Voo (Model)
                        elseif v.ClassName ~= "Part" and player:DistanceFromCharacter(v.Position) > 70 then
                            local test = v.Parent
                            plane.PrimaryPart.Anchored = false
                            local TweenService = game:GetService("TweenService")
                            
                            -- SUBIR SUAVE (2 segundos)
                            local TweenInfoToUse = TweenInfo.new(2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, 0, false, 0)
                            local TweenValue = Instance.new("CFrameValue")
                            TweenValue.Value = plane:GetPrimaryPartCFrame()
                            TweenValue.Changed:Connect(function() plane:SetPrimaryPartCFrame(TweenValue.Value) end)
                            local OnTween = TweenService:Create(TweenValue, TweenInfoToUse, {Value= plane.PrimaryPart.CFrame+Vector3.new(0,100,0)})
                            OnTween:Play()
                            OnTween.Completed:Wait()

                            -- IR PARA FRENTE SUAVE (8 segundos)
                            local TweenInfoToUse = TweenInfo.new(8, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, 0, false, 0)
                            local TweenValue = Instance.new("CFrameValue")
                            TweenValue.Value = plane:GetPrimaryPartCFrame()
                            TweenValue.Changed:Connect(function() plane:SetPrimaryPartCFrame(TweenValue.Value) end)
                            local OnTween = TweenService:Create(TweenValue, TweenInfoToUse, {Value= v.Parent.Highlight.WorldPivot+Vector3.new(0,100,0)})
                            OnTween:Play()
                            OnTween.Completed:Wait()

                            -- DESCER SUAVE (2 segundos)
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
                    end
                end
            end)
            
            if p == false then
                warn(p, call)
            end
        end
    end
})
