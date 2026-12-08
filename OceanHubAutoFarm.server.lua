if not game:GetService("RunService"):IsServer() then return end

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remote = Instance.new("RemoteEvent")
remote.Name = "OceanHubAutoFarm"

local tag = "AutoFarmEnemy"
local damageByCategory = { Fruta = 12, Espada = 15 }
local active = {}
local nextAttack = {}

local function resetMovement(session)
    local humanoid = session.moving
    local root = humanoid and humanoid.RootPart
    if root and humanoid.Health > 0 then humanoid:MoveTo(root.Position) end
    session.moving = nil
end

local function stop(player)
    local session = active[player]
    if session then resetMovement(session) end
    active[player] = nil
    player:SetAttribute("OceanHubFarmActive", false)
end

local function registerPlayer(player)
    player:SetAttribute("OceanHubFarmActive", false)
    player:SetAttribute("OceanHubFarmKills", 0)
    player.CharacterAdded:Connect(function()
        stop(player)
    end)
end

Players.PlayerAdded:Connect(registerPlayer)
Players.PlayerRemoving:Connect(function(player)
    active[player] = nil
    nextAttack[player] = nil
end)
for _, player in ipairs(Players:GetPlayers()) do registerPlayer(player) end

local function weaponDamage(player, tool)
    if typeof(tool) ~= "Instance" or not tool:IsA("Tool") then return end
    local parent = tool.Parent
    if not parent or (parent ~= player.Character and parent ~= player:FindFirstChildOfClass("Backpack")) then
        return
    end
    return damageByCategory[tool:GetAttribute("FarmWeaponType")]
end

remote.OnServerEvent:Connect(function(player, enabled, tool)
    if enabled == false then
        stop(player)
        return
    end
    if enabled ~= true or not weaponDamage(player, tool) then return end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return end

    local session = active[player]
    if session then resetMovement(session) end
    active[player] = { tool = tool, character = character }
    player:SetAttribute("OceanHubFarmActive", true)
end)

local function findEnemy(position)
    local nearest, distance = nil, 60
    for _, model in ipairs(CollectionService:GetTagged(tag)) do
        if model:IsA("Model") and model:IsDescendantOf(workspace) and not Players:GetPlayerFromCharacter(model) then
            local humanoid = model:FindFirstChildOfClass("Humanoid")
            local root = humanoid and humanoid.RootPart
            if root and humanoid.Health > 0 then
                local gap = (root.Position - position).Magnitude
                if gap < distance then nearest, distance = humanoid, gap end
            end
        end
    end
    return nearest, distance
end

local function update(player, session)
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = humanoid and humanoid.RootPart
    local damage = weaponDamage(player, session.tool)
    if character ~= session.character or not root or humanoid.Health <= 0 or not damage then
        stop(player)
        return
    end

    local enemy, distance = findEnemy(root.Position)
    if not enemy then
        resetMovement(session)
        return
    end

    if distance > 6 then
        humanoid:MoveTo(enemy.RootPart.Position)
        session.moving = humanoid
        return
    end
    resetMovement(session)

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { character }
    local hit = workspace:Raycast(root.Position, enemy.RootPart.Position - root.Position, params)
    if hit and not hit.Instance:IsDescendantOf(enemy.Parent) then return end

    local now = os.clock()
    if now < (nextAttack[player] or 0) then return end

    if session.tool.Parent ~= character then humanoid:EquipTool(session.tool) end
    if session.tool.Parent ~= character then return end
    nextAttack[player] = now + 0.9

    enemy:TakeDamage(damage)
    if enemy.Health <= 0 then
        player:SetAttribute("OceanHubFarmKills", (player:GetAttribute("OceanHubFarmKills") or 0) + 1)
    end
end

remote.Parent = ReplicatedStorage

while true do
    for player, session in pairs(active) do update(player, session) end
    task.wait(0.2)
end
