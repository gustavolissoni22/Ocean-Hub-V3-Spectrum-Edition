-- Ocean Hub V3.1 | Read-only UI diagnostic
-- Supported test: LocalScript in StarterPlayerScripts in your own Roblox Studio experience.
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
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -24, 1, -56)
    label.Position = UDim2.fromOffset(12, 8)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.fromRGB(56, 189, 248)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 18
    label.TextWrapped = true
    label.Text = "OCEAN HUB V3.1\nInterface OK\nPlace ID: " .. tostring(game.PlaceId)
    label.Parent = panel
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
