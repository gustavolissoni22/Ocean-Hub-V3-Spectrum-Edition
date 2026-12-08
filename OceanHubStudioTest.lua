assert(game:GetService("RunService"):IsStudio() and not game:GetService("RunService"):IsRunning(),
    "Execute na Command Bar do Roblox Studio antes de clicar em Play.")

local serverStorage = game:GetService("ServerStorage")
local serverScripts = game:GetService("ServerScriptService")
local playerScripts = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")

local components = {
    {
        name = "OceanHubStudioEnemyAI", class = "Script", parent = serverStorage, enabled = false,
        source = [==[
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local npc = script.Parent
local humanoid = npc:WaitForChild("Humanoid")
local root = npc:WaitForChild("HumanoidRootPart")

humanoid.MaxHealth = 50
humanoid.Health = 50
humanoid.WalkSpeed = 10
if root:CanSetNetworkOwnership() then root:SetNetworkOwner(nil) end
CollectionService:AddTag(npc, "OceanHubStudioEnemy")
humanoid.Died:Once(function()
    CollectionService:RemoveTag(npc, "OceanHubStudioEnemy")
end)

local nextAttack = 0
while npc:IsDescendantOf(workspace) and humanoid.Health > 0 do
    local nearest, distance = nil, 20
    for _, player in ipairs(Players:GetPlayers()) do
        local character = player.Character
        local target = character and character:FindFirstChildOfClass("Humanoid")
        local targetRoot = target and target.RootPart
        if targetRoot and target.Health > 0 then
            local gap = (root.Position - targetRoot.Position).Magnitude
            if gap < distance then nearest, distance = target, gap end
        end
    end
    if nearest and distance > 5 then
        humanoid:MoveTo(nearest.RootPart.Position)
    else
        humanoid:MoveTo(root.Position)
        if nearest and os.clock() >= nextAttack then
            nextAttack = os.clock() + 1.5
            nearest:TakeDamage(5)
        end
    end
    task.wait(0.15)
end
]==],
    },
    {
        name = "OceanHubStudioAutoFarmServer", class = "Script", parent = serverScripts, enabled = true,
        source = [==[
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local remote = Instance.new("RemoteEvent")
remote.Name = "OceanHubStudioAutoFarm"
remote.Parent = ReplicatedStorage

local tag = "OceanHubStudioEnemy"
local damageByCategory = { Fruta = 12, Espada = 15 }
local active = {}
local nextAttack = {}
local testTools = { Fruta = "Fruta de teste", Espada = "Espada de teste" }

local function giveTestTools(player)
    local backpack = player:WaitForChild("Backpack", 10)
    if not backpack then return end
    for category, name in pairs(testTools) do
        if not backpack:FindFirstChild(name)
            and not (player.Character and player.Character:FindFirstChild(name)) then
            local tool = Instance.new("Tool")
            tool.Name = name
            tool.RequiresHandle = false
            tool.CanBeDropped = false
            tool:SetAttribute("FarmWeaponType", category)
            tool.Parent = backpack
        end
    end
end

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
        task.defer(giveTestTools, player)
    end)
    if player.Character then task.defer(giveTestTools, player) end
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

local function makeTestNpc()
    local template = ServerStorage:FindFirstChild("OceanHubStudioEnemyAI")
    if not template then
        warn("[Ocean Hub] Script do NPC de teste ausente.")
        return
    end
    local description = Instance.new("HumanoidDescription")
    local ok, npc = pcall(function()
        return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R6)
    end)
    description:Destroy()
    if not ok then
        warn("[Ocean Hub] Falha ao criar o NPC de teste: " .. tostring(npc))
        return
    end

    local spawnPoint = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
    local position = spawnPoint and (spawnPoint.Position + Vector3.new(0, 4, -14)) or Vector3.new(0, 5, -14)
    npc.Name = "NPC Ocean Hub de teste"
    npc:PivotTo(CFrame.new(position))
    local ai = template:Clone()
    ai.Enabled = true
    ai.Parent = npc
    npc.Parent = workspace
    npc:FindFirstChildOfClass("Humanoid").Died:Once(function()
        task.delay(3, function()
            npc:Destroy()
            makeTestNpc()
        end)
    end)
end

task.spawn(makeTestNpc)
while true do
    for player, session in pairs(active) do update(player, session) end
    task.wait(0.2)
end
]==],
    },
    {
        name = "OceanHubStudioAutoFarmClient", class = "LocalScript", parent = playerScripts, enabled = true,
        source = [==[
-- Ocean Hub | Teste do Auto Farm no Roblox Studio
-- Supported test: LocalScript in StarterPlayerScripts in your own Roblox Studio experience.
if not game:GetService("RunService"):IsStudio() then
    return
end

local stage = "initialization"
local function mark(name)
    stage = name
    print("[Ocean Hub V3.1] " .. name)
end

local ok, err = pcall(function()
    mark("01 - Services")
    local players = game:GetService("Players")
    mark("02 - Local player")
    local player = players.LocalPlayer
    assert(player, "LocalPlayer unavailable; use a client LocalScript.")
    mark("03 - PlayerGui")
    local playerGui = player:WaitForChild("PlayerGui", 15)
    assert(playerGui, "PlayerGui unavailable after 15 seconds.")
    local remote = game:GetService("ReplicatedStorage"):WaitForChild("OceanHubStudioAutoFarm", 15)
    assert(remote, "Servidor do Auto Farm indisponível.")
    mark("04 - Interface")
    local old = playerGui:FindFirstChild("OceanHubStudioAutoFarmUi")
    if old then old:Destroy() end
    local gui = Instance.new("ScreenGui")
    gui.Name = "OceanHubStudioAutoFarmUi"
    gui.ResetOnSpawn = false
    local panel = Instance.new("Frame")
    panel.Size = UDim2.new(0.85, 0, 0, 180)
    panel.AnchorPoint = Vector2.new(0.5, 0.5)
    panel.Position = UDim2.fromScale(0.5, 0.5)
    panel.BackgroundColor3 = Color3.fromRGB(13, 23, 40)
    panel.BorderSizePixel = 0
    panel.Parent = gui
    local constraint = Instance.new("UISizeConstraint")
    constraint.MaxSize = Vector2.new(420, 180)
    constraint.Parent = panel
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = panel
    panel.Size = UDim2.new(0.85, 0, 0.8, 0)
    constraint.MaxSize = Vector2.new(420, 340)

    local function makeText(className, text, position, size, parent)
        local item = Instance.new(className)
        item.Position = position
        item.Size = size
        item.BackgroundColor3 = Color3.fromRGB(35, 55, 78)
        item.TextColor3 = Color3.fromRGB(240, 248, 255)
        item.Font = Enum.Font.Gotham
        item.TextSize = 14
        item.TextWrapped = true
        item.Text = text
        item.Parent = parent
        return item
    end

    local farmTab = makeText("TextButton", "Auto Farm",
        UDim2.fromOffset(12, 8), UDim2.new(0.5, -18, 0, 30), panel)
    local miscTab = makeText("TextButton", "Misc",
        UDim2.new(0.5, 6, 0, 8), UDim2.new(0.5, -18, 0, 30), panel)
    local toggle = makeText("TextButton", "Ativar Auto Farm",
        UDim2.fromOffset(12, 54), UDim2.new(1, -24, 0, 38), panel)
    local farmStatus = makeText("TextLabel", "",
        UDim2.fromOffset(12, 104), UDim2.new(1, -24, 0, 66), panel)
    farmStatus.BackgroundTransparency = 1

    local selection = makeText("TextLabel", "Arma para farm: nenhuma",
        UDim2.fromOffset(12, 42), UDim2.new(1, -24, 0, 38), panel)
    selection.BackgroundTransparency = 1

    local list = Instance.new("ScrollingFrame")
    list.Position = UDim2.fromOffset(12, 86)
    list.Size = UDim2.new(1, -24, 1, -140)
    list.CanvasSize = UDim2.fromOffset(0, 0)
    list.AutomaticCanvasSize = Enum.AutomaticSize.Y
    list.ScrollingDirection = Enum.ScrollingDirection.Y
    list.BackgroundTransparency = 1
    list.ScrollBarThickness = 6
    list.Parent = panel

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 4)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = list

    local selected
    local inventoryConnections = {}
    local playerConnections = {}
    local queued = false
    local closed = false
    local activeAttribute = "OceanHubFarmActive"
    local killsAttribute = "OceanHubFarmKills"

    local function isActive()
        return player:GetAttribute(activeAttribute) == true
    end

    local function updateStatus()
        toggle.Text = isActive() and "Desativar Auto Farm" or "Ativar Auto Farm"
        local weapon = selected and selected.Name or "Escolha uma arma na aba Misc."
        local kills = player:GetAttribute(killsAttribute) or 0
        farmStatus.Text = weapon .. "\nNPCs derrotados: " .. tostring(kills)
    end

    local function showMisc(visible)
        selection.Visible = visible
        list.Visible = visible
        toggle.Visible = not visible
        farmStatus.Visible = not visible
    end

    farmTab.Activated:Connect(function() showMisc(false) end)
    miscTab.Activated:Connect(function() showMisc(true) end)
    toggle.Activated:Connect(function()
        if isActive() then
            remote:FireServer(false)
        elseif selected then
            remote:FireServer(true, selected)
        else
            showMisc(true)
        end
    end)
    table.insert(playerConnections, player:GetAttributeChangedSignal(activeAttribute):Connect(updateStatus))
    table.insert(playerConnections, player:GetAttributeChangedSignal(killsAttribute):Connect(updateStatus))
    showMisc(false)
    updateStatus()

    local function render()
        for _, row in ipairs(list:GetChildren()) do
            if row:IsA("GuiObject") then row:Destroy() end
        end

        local tools = {}
        local categories = {}
        local function collect(container)
            if not container then return end
            for _, item in ipairs(container:GetChildren()) do
                local category = item:GetAttribute("FarmWeaponType")
                if item:IsA("Tool") and (category == "Fruta" or category == "Espada") then
                    categories[item] = category
                    table.insert(tools, item)
                end
            end
        end
        collect(player:FindFirstChildOfClass("Backpack"))
        collect(player.Character)
        table.sort(tools, function(a, b)
            if categories[a] == categories[b] then return a.Name < b.Name end
            return categories[a] < categories[b]
        end)

        if selected and not categories[selected] then selected = nil end
        selection.Text = selected and ("Arma para farm: " .. selected.Name)
            or "Arma para farm: nenhuma"
        updateStatus()

        if #tools == 0 then
            local empty = makeText("TextLabel", "Nenhuma fruta ou espada disponível.",
                UDim2.fromOffset(0, 0), UDim2.new(1, -10, 0, 36), list)
            empty.BackgroundTransparency = 1
        end

        for index, tool in ipairs(tools) do
            local caption = categories[tool] .. " · " .. tool.Name
            if selected == tool then caption = "✓ " .. caption end
            local row = makeText("TextButton", caption, UDim2.fromOffset(0, 0),
                UDim2.new(1, -10, 0, 34), list)
            row.LayoutOrder = index
            row.Activated:Connect(function()
                selected = tool
                if isActive() then remote:FireServer(true, tool) end
                render()
            end)
        end
    end

    local function refresh()
        if queued or closed then return end
        queued = true
        task.defer(function()
            queued = false
            if not closed then render() end
        end)
    end

    local function disconnect(connections)
        for _, connection in ipairs(connections) do connection:Disconnect() end
        table.clear(connections)
    end

    local function watchInventory()
        disconnect(inventoryConnections)
        local function watch(container)
            if not container then return end
            table.insert(inventoryConnections, container.ChildAdded:Connect(refresh))
            table.insert(inventoryConnections, container.ChildRemoved:Connect(refresh))
        end
        watch(player:FindFirstChildOfClass("Backpack"))
        watch(player.Character)
        refresh()
    end

    local function backpackChanged(child)
        if child:IsA("Backpack") then watchInventory() end
    end

    table.insert(playerConnections, player.ChildAdded:Connect(backpackChanged))
    table.insert(playerConnections, player.ChildRemoved:Connect(backpackChanged))
    table.insert(playerConnections,
        player:GetPropertyChangedSignal("Character"):Connect(watchInventory))
    gui.Destroying:Connect(function()
        closed = true
        disconnect(inventoryConnections)
        disconnect(playerConnections)
    end)
    watchInventory()
    local close = Instance.new("TextButton")
    close.Size = UDim2.new(1, -24, 0, 36)
    close.Position = UDim2.new(0, 12, 1, -44)
    close.Text = "FECHAR"
    close.BackgroundColor3 = Color3.fromRGB(35, 55, 78)
    close.TextColor3 = Color3.new(1, 1, 1)
    close.Parent = panel
    close.Activated:Connect(function()
        remote:FireServer(false)
        gui:Destroy()
    end)
    gui.Parent = playerGui
    mark("05 - Interface OK")
end)
if not ok then
    warn("[Ocean Hub V3.1] ERROR | " .. stage .. " | " .. tostring(err))
end
]==],
    },
}

for _, component in ipairs(components) do
    assert(not component.parent:FindFirstChild(component.name),
        "O teste já está instalado: " .. component.name)
end

local prepared = {}
local ok, problem = pcall(function()
    for index, component in ipairs(components) do
        local object = Instance.new(component.class)
        prepared[index] = object
        object.Name = component.name
        object.Source = component.source
        object.Enabled = component.enabled
    end
    for index, component in ipairs(components) do
        prepared[index].Parent = component.parent
    end
end)

if not ok then
    for _, object in ipairs(prepared) do object:Destroy() end
    error(problem)
end

print("[Ocean Hub] Teste instalado. Pressione F5 e escolha uma arma na aba Misc.")
