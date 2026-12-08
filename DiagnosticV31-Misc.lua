-- Ocean Hub V3.1 | Read-only UI diagnostic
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
    mark("04 - Interface")
    local old = playerGui:FindFirstChild("OceanHubDiagnosticV31")
    if old then old:Destroy() end
    local gui = Instance.new("ScreenGui")
    gui.Name = "OceanHubDiagnosticV31"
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

    local title = makeText("TextLabel", "OCEAN HUB V3.1 | MISC",
        UDim2.fromOffset(12, 8), UDim2.new(1, -24, 0, 30), panel)
    title.BackgroundTransparency = 1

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
    close.Activated:Connect(function() gui:Destroy() end)
    gui.Parent = playerGui
    mark("05 - Interface OK")
end)
if not ok then
    warn("[Ocean Hub V3.1] ERROR | " .. stage .. " | " .. tostring(err))
end
