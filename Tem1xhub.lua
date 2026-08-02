local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInput = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer
local Workspace = game:GetService("Workspace")

repeat wait() until LocalPlayer and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid")
wait(1)

local ESP_ENABLED = true
local AIM_ENABLED = true
local AIM_FOV = 120
local AIM_SMOOTH = 5
local AIM_PART = "Head"
local CurrentTarget = nil
local CurrentTab = "Home"
local GUIObjects = {}
local DrawingObjects = {}
local AntiFlingActive = true
local ChamsActive = true
local HubVisible = true

local Roles = {
    MURDER = "Murderer",
    INNOCENT = "Innocent",
    HERO = "Hero",
    SHERIFF = "Sheriff"
}

local function GetPlayerRole(plr)
    if not plr or not plr.Character then return nil end
    for _, child in ipairs(plr.Character:GetChildren()) do
        if child:IsA("StringValue") and child.Name == "Role" then
            return child.Value
        end
    end
    return nil
end

local function IsSheriffOrHero(plr)
    local role = GetPlayerRole(plr)
    return role == Roles.SHERIFF or role == Roles.HERO
end

local function GetRealPlayers()
    local list = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character and plr.Character:FindFirstChild("Humanoid") then
            local humanoid = plr.Character.Humanoid
            if humanoid.Health > 0 and humanoid:GetState() ~= Enum.HumanoidStateType.Dead then
                table.insert(list, plr)
            end
        end
    end
    return list
end

local function GetDroppedGuns()
    local guns = {}
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Tool") then
            local name = obj.Name:lower()
            if name:find("gun") or name:find("knife") or name:find("pistol") or name:find("blade") then
                if obj.Parent and not obj.Parent:IsA("Player") and obj.Parent ~= LocalPlayer.Character then
                    table.insert(guns, obj)
                end
            end
        end
    end
    return guns
end

local function ApplyChams(plr)
    if not plr or not plr.Character then return end
    local char = plr.Character
    local hl = char:FindFirstChild("ESP_Chams")
    if hl then hl:Destroy() end
    
    local newHl = Instance.new("Highlight")
    newHl.Name = "ESP_Chams"
    newHl.Adornee = char
    newHl.FillTransparency = 0.3
    newHl.OutlineTransparency = 0
    
    local role = GetPlayerRole(plr)
    if role == Roles.MURDER then
        newHl.FillColor = Color3.new(1, 0, 0)
        newHl.OutlineColor = Color3.new(1, 0, 0)
    elseif role == Roles.SHERIFF then
        newHl.FillColor = Color3.new(0, 0, 1)
        newHl.OutlineColor = Color3.new(0, 0, 1)
    elseif role == Roles.HERO then
        newHl.FillColor = Color3.new(1, 1, 0)
        newHl.OutlineColor = Color3.new(1, 1, 0)
    else
        newHl.FillColor = Color3.new(0, 1, 0)
        newHl.OutlineColor = Color3.new(0, 1, 0)
    end
    
    newHl.Enabled = ChamsActive
    newHl.Parent = char
end

local function UpdateESP()
    for _, v in pairs(DrawingObjects) do
        pcall(function() v:Remove() end)
    end
    DrawingObjects = {}
    
    if not ESP_ENABLED then return end
    if not Camera then return end
    
    for _, plr in ipairs(GetRealPlayers()) do
        local char = plr.Character
        if not char then continue end
        local root = char:FindFirstChild("HumanoidRootPart")
        if not root then continue end
        
        local pos, onScreen = pcall(function() return Camera:WorldToViewportPoint(root.Position) end)
        if not onScreen or not pos then continue end
        
        local role = GetPlayerRole(plr)
        local roleColor = Color3.new(1, 1, 1)
        local roleName = "Unknown"
        
        if role == Roles.MURDER then
            roleColor = Color3.new(1, 0, 0)
            roleName = "Murderer"
        elseif role == Roles.SHERIFF then
            roleColor = Color3.new(0, 0, 1)
            roleName = "Sheriff"
        elseif role == Roles.HERO then
            roleColor = Color3.new(1, 1, 0)
            roleName = "Hero"
        else
            roleColor = Color3.new(0, 1, 0)
            roleName = "Innocent"
        end
        
        local size = 3
        local top = pos.Y - size * 2
        local bottom = pos.Y + size * 2
        local left = pos.X - size
        local right = pos.X + size
        
        local box = Drawing.new("Square")
        box.Position = Vector2.new(left, top)
        box.Size = Vector2.new(right - left, bottom - top)
        box.Thickness = 2
        box.Color = roleColor
        box.Filled = false
        box.Visible = true
        table.insert(DrawingObjects, box)
        
        local name = Drawing.new("Text")
        name.Text = plr.Name .. " [" .. roleName .. "]"
        name.Position = Vector2.new(pos.X - 30, top - 30)
        name.Size = 14
        name.Color = roleColor
        name.Center = true
        name.Visible = true
        table.insert(DrawingObjects, name)
        
        if not char:FindFirstChild("ESP_Chams") then
            ApplyChams(plr)
        end
    end
    
    for _, gun in ipairs(GetDroppedGuns()) do
        local pos, onScreen = pcall(function() return Camera:WorldToViewportPoint(gun.Position) end)
        if not onScreen or not pos then continue end
        
        local gunText = Drawing.new("Text")
        gunText.Text = "GUN"
        gunText.Position = Vector2.new(pos.X - 20, pos.Y - 20)
        gunText.Size = 16
        gunText.Color = Color3.new(1, 1, 0)
        gunText.Center = true
        gunText.Visible = true
        table.insert(DrawingObjects, gunText)
    end
end

local function GetTargetUnderCrosshair()
    local best, bestAngle = nil, AIM_FOV
    local origin = Camera.CFrame.Position
    local direction = Camera.CFrame.LookVector
    
    for _, plr in ipairs(GetRealPlayers()) do
        local char = plr.Character
        if not char then continue end
        local part = char:FindFirstChild(AIM_PART)
        if not part then part = char:FindFirstChild("HumanoidRootPart") end
        if not part then continue end
        
        local targetPos = part.Position
        local vectorToTarget = (targetPos - origin).Unit
        local angle = math.deg(math.acos(direction:Dot(vectorToTarget)))
        
        if angle < bestAngle then
            bestAngle = angle
            best = part
        end
    end
    return best
end

local function IsTargetValid(target)
    if not target then return false end
    local char = target.Parent
    if not char then return false end
    local humanoid = char:FindFirstChild("Humanoid")
    if not humanoid then return false end
    if humanoid.Health <= 0 then return false end
    if humanoid:GetState() == Enum.HumanoidStateType.Dead then return false end
    
    local origin = Camera.CFrame.Position
    local direction = Camera.CFrame.LookVector
    local targetPos = target.Position
    local vectorToTarget = (targetPos - origin).Unit
    local angle = math.deg(math.acos(direction:Dot(vectorToTarget)))
    if angle > AIM_FOV then return false end
    
    return true
end

local function AimAt(target)
    if not target then return end
    local targetPos = target.Position
    local camPos = Camera.CFrame.Position
    local lookAt = CFrame.new(camPos, targetPos)
    Camera.CFrame = Camera.CFrame:Lerp(lookAt, 1 / AIM_SMOOTH)
end

local function UpdateAimLock()
    if not CurrentTarget then return end
    if IsTargetValid(CurrentTarget) then
        AimAt(CurrentTarget)
    else
        CurrentTarget = nil
    end
end

local function FlingPlayer(target)
    if not target or not target.Parent then return end
    local root = target.Parent:FindFirstChild("HumanoidRootPart")
    if not root then return end
    
    local velocity = Vector3.new(
        math.random(-100, 100),
        math.random(50, 150),
        math.random(-100, 100)
    )
    root.Velocity = velocity
end

local function AntiFling()
    if not AntiFlingActive then return end
    local char = LocalPlayer.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    
    if root.Velocity.Magnitude > 50 then
        root.Velocity = root.Velocity * 0.9
    end
end

local function TeleportToGun()
    local guns = GetDroppedGuns()
    if #guns == 0 then 
        return 
    end
    
    local nearest = nil
    local nearestDist = math.huge
    local char = LocalPlayer.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    
    for _, gun in ipairs(guns) do
        local dist = (root.Position - gun.Position).Magnitude
        if dist < nearestDist then
            nearestDist = dist
            nearest = gun
        end
    end
    
    if nearest then
        root.CFrame = CFrame.new(nearest.Position + Vector3.new(0, 3, 0))
    end
end

local function ClearGUI()
    for _, obj in pairs(GUIObjects) do
        pcall(function() obj:Destroy() end)
    end
    GUIObjects = {}
end

local function SetupUI()
    ClearGUI()
    
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "Tem1x_Hub"
    ScreenGui.Parent = LocalPlayer.PlayerGui
    table.insert(GUIObjects, ScreenGui)
    
    local mainFrame = Instance.new("Frame")
    mainFrame.Size = UDim2.new(0, 500, 0, 320)
    mainFrame.Position = UDim2.new(0.5, -250, 0.5, -160)
    mainFrame.BackgroundColor3 = Color3.fromRGB(20, 12, 35)
    mainFrame.BackgroundTransparency = 0.1
    mainFrame.BorderSizePixel = 2
    mainFrame.BorderColor3 = Color3.fromRGB(255, 80, 40)
    mainFrame.Parent = ScreenGui
    table.insert(GUIObjects, mainFrame)
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = mainFrame
    table.insert(GUIObjects, corner)
    
    local topBar = Instance.new("Frame")
    topBar.Size = UDim2.new(1, 0, 0, 50)
    topBar.Position = UDim2.new(0, 0, 0, 0)
    topBar.BackgroundColor3 = Color3.fromRGB(255, 60, 30)
    topBar.BackgroundTransparency = 0.3
    topBar.BorderSizePixel = 0
    topBar.Parent = mainFrame
    table.insert(GUIObjects, topBar)
    
    local topCorner = Instance.new("UICorner")
    topCorner.CornerRadius = UDim.new(0, 12)
    topCorner.Parent = topBar
    table.insert(GUIObjects, topCorner)
    
    local backBtn = Instance.new("TextButton")
    backBtn.Size = UDim2.new(0.12, 0, 1, 0)
    backBtn.Position = UDim2.new(0, 0, 0, 0)
    backBtn.Text = "←"
    backBtn.TextColor3 = Color3.new(1, 1, 1)
    backBtn.BackgroundColor3 = Color3.fromRGB(200, 40, 20)
    backBtn.BackgroundTransparency = 0.3
    backBtn.Font = Enum.Font.GothamBold
    backBtn.TextSize = 26
    backBtn.Parent = topBar
    backBtn.Visible = false
    table.insert(GUIObjects, backBtn)
    
    backBtn.MouseButton1Click:Connect(function()
        if CurrentTab ~= "Home" then
            CurrentTab = "Home"
            for _, b in pairs(tabButtons) do
                b.BackgroundColor3 = Color3.fromRGB(60, 30, 80)
                b.TextColor3 = Color3.new(1, 1, 1)
            end
            tabButtons["Home"].BackgroundColor3 = Color3.fromRGB(255, 80, 40)
            tabButtons["Home"].TextColor3 = Color3.new(1, 1, 1)
            UpdateTabContent(contentFrame)
            backBtn.Visible = false
        end
    end)
    
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(0.7, 0, 1, 0)
    title.Position = UDim2.new(0.12, 0, 0, 0)
    title.Text = "Tem1x Hub"
    title.TextColor3 = Color3.new(1, 1, 1)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 26
    title.TextScaled = true
    title.Parent = topBar
    table.insert(GUIObjects, title)
    
    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0.12, 0, 1, 0)
    closeBtn.Position = UDim2.new(0.88, 0, 0, 0)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = Color3.new(1, 1, 1)
    closeBtn.BackgroundColor3 = Color3.fromRGB(200, 20, 20)
    closeBtn.BackgroundTransparency = 0.3
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.TextSize = 20
    closeBtn.Parent = topBar
    table.insert(GUIObjects, closeBtn)
    
    closeBtn.MouseButton1Click:Connect(function()
        HubVisible = not HubVisible
        mainFrame.Visible = HubVisible
    end)
    
    local tabFrame = Instance.new("Frame")
    tabFrame.Size = UDim2.new(1, 0, 0, 40)
    tabFrame.Position = UDim2.new(0, 0, 0, 50)
    tabFrame.BackgroundTransparency = 1
    tabFrame.Parent = mainFrame
    table.insert(GUIObjects, tabFrame)
    
    local tabs = {"Home", "Combat", "Wallhack", "More"}
    local tabButtons = {}
    local tabColors = {
        Color3.fromRGB(255, 80, 40),
        Color3.fromRGB(255, 50, 150),
        Color3.fromRGB(50, 150, 255),
        Color3.fromRGB(255, 200, 50)
    }
    
    for i, tabName in ipairs(tabs) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0.25, 0, 1, 0)
        btn.Position = UDim2.new((i-1) * 0.25, 0, 0, 0)
        btn.Text = tabName
        btn.TextColor3 = Color3.new(1, 1, 1)
        btn.BackgroundColor3 = Color3.fromRGB(60, 30, 80)
        btn.BackgroundTransparency = 0.3
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 14
        btn.Parent = tabFrame
        table.insert(GUIObjects, btn)
        tabButtons[tabName] = btn
        
        btn.MouseButton1Click:Connect(function()
            CurrentTab = tabName
            for _, b in pairs(tabButtons) do
                b.BackgroundColor3 = Color3.fromRGB(60, 30, 80)
                b.TextColor3 = Color3.new(1, 1, 1)
            end
            btn.BackgroundColor3 = tabColors[i]
            btn.TextColor3 = Color3.new(1, 1, 1)
            UpdateTabContent(contentFrame)
            if CurrentTab == "Home" then
                backBtn.Visible = false
            else
                backBtn.Visible = true
            end
        end)
    end
    
    local contentFrame = Instance.new("Frame")
    contentFrame.Size = UDim2.new(1, -20, 1, -110)
    contentFrame.Position = UDim2.new(0, 10, 0, 100)
    contentFrame.BackgroundTransparency = 1
    contentFrame.Parent = mainFrame
    table.insert(GUIObjects, contentFrame)
    
    local function UpdateTabContent(parent)
        for _, obj in pairs(parent:GetChildren()) do
            obj:Destroy()
        end
        
        if CurrentTab == "Home" then
            local label = Instance.new("TextLabel")
            label.Size = UDim2.new(1, 0, 1, 0)
            label.Text = "Tem1x Hub"
            label.TextColor3 = Color3.fromRGB(255, 100, 50)
            label.BackgroundTransparency = 1
            label.Font = Enum.Font.GothamBold
            label.TextSize = 50
            label.TextScaled = true
            label.Parent = parent
            
            local subLabel = Instance.new("TextLabel")
            subLabel.Size = UDim2.new(1, 0, 0.3, 0)
            subLabel.Position = UDim2.new(0, 0, 0.7, 0)
            subLabel.Text = "MM2 Script"
            subLabel.TextColor3 = Color3.fromRGB(200, 150, 255)
            subLabel.BackgroundTransparency = 1
            subLabel.Font = Enum.Font.Gotham
            subLabel.TextSize = 18
            subLabel.TextScaled = true
            subLabel.Parent = parent
            
        elseif CurrentTab == "Combat" then
            local aimBtn = Instance.new("TextButton")
            aimBtn.Size = UDim2.new(0.8, 0, 0, 40)
            aimBtn.Position = UDim2.new(0.1, 0, 0.1, 0)
            aimBtn.Text = "Aimbot: ON"
            aimBtn.TextColor3 = Color3.new(1, 1, 1)
            aimBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
            aimBtn.BackgroundTransparency = 0.2
            aimBtn.Font = Enum.Font.GothamBold
            aimBtn.TextSize = 16
            aimBtn.Parent = parent
            
            local btnCorner = Instance.new("UICorner")
            btnCorner.CornerRadius = UDim.new(0, 8)
            btnCorner.Parent = aimBtn
            table.insert(GUIObjects, btnCorner)
            
            local aimActive = true
            aimBtn.MouseButton1Click:Connect(function()
                aimActive = not aimActive
                AIM_ENABLED = aimActive
                aimBtn.Text = aimActive and "Aimbot: ON" or "Aimbot: OFF"
                aimBtn.BackgroundColor3 = aimActive and Color3.fromRGB(0, 150, 0) or Color3.fromRGB(150, 0, 0)
            end)
            
        elseif CurrentTab == "Wallhack" then
            local espBtn = Instance.new("TextButton")
            espBtn.Size = UDim2.new(0.8, 0, 0, 40)
            espBtn.Position = UDim2.new(0.1, 0, 0.1, 0)
            espBtn.Text = "ESP: ON"
            espBtn.TextColor3 = Color3.new(1, 1, 1)
            espBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
            espBtn.BackgroundTransparency = 0.2
            espBtn.Font = Enum.Font.GothamBold
            espBtn.TextSize = 16
            espBtn.Parent = parent
            
            local btnCorner = Instance.new("UICorner")
            btnCorner.CornerRadius = UDim.new(0, 8)
            btnCorner.Parent = espBtn
            table.insert(GUIObjects, btnCorner)
            
            local espActive = true
            espBtn.MouseButton1Click:Connect(function()
                espActive = not espActive
                ESP_ENABLED = espActive
                espBtn.Text = espActive and "ESP: ON" or "ESP: OFF"
                espBtn.BackgroundColor3 = espActive and Color3.fromRGB(0, 150, 0) or Color3.fromRGB(150, 0, 0)
            end)
            
            local chamsBtn = Instance.new("TextButton")
            chamsBtn.Size = UDim2.new(0.8, 0, 0, 40)
            chamsBtn.Position = UDim2.new(0.1, 0, 0.4, 0)
            chamsBtn.Text = "Chams: ON"
            chamsBtn.TextColor3 = Color3.new(1, 1, 1)
            chamsBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
            chamsBtn.BackgroundTransparency = 0.2
            chamsBtn.Font = Enum.Font.GothamBold
            chamsBtn.TextSize = 16
            chamsBtn.Parent = parent
            
            local btnCorner2 = Instance.new("UICorner")
            btnCorner2.CornerRadius = UDim.new(0, 8)
            btnCorner2.Parent = chamsBtn
            table.insert(GUIObjects, btnCorner2)
            
            chamsBtn.MouseButton1Click:Connect(function()
                ChamsActive = not ChamsActive
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr.Character then
                        local hl = plr.Character:FindFirstChild("ESP_Chams")
                        if hl then hl.Enabled = ChamsActive end
                    end
                end
                chamsBtn.Text = ChamsActive and "Chams: ON" or "Chams: OFF"
                chamsBtn.BackgroundColor3 = ChamsActive and Color3.fromRGB(0, 150, 0) or Color3.fromRGB(150, 0, 0)
            end)
            
        elseif CurrentTab == "More" then
            local flingMurder = Instance.new("TextButton")
            flingMurder.Size = UDim2.new(0.38, 0, 0, 40)
            flingMurder.Position = UDim2.new(0.06, 0, 0.05, 0)
            flingMurder.Text = "Fling Murder"
            flingMurder.TextColor3 = Color3.new(1, 1, 1)
            flingMurder.BackgroundColor3 = Color3.fromRGB(200, 0, 0)
            flingMurder.BackgroundTransparency = 0.2
            flingMurder.Font = Enum.Font.GothamBold
            flingMurder.TextSize = 14
            flingMurder.Parent = parent
            
            local btnCorner = Instance.new("UICorner")
            btnCorner.CornerRadius = UDim.new(0, 8)
            btnCorner.Parent = flingMurder
            table.insert(GUIObjects, btnCorner)
            
            flingMurder.MouseButton1Click:Connect(function()
                for _, plr in ipairs(GetRealPlayers(
