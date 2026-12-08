-- Ocean Hub V3 | Diagnostic build
-- Read-only diagnostic: no gameplay automation, remote calls or external libraries.
local Players = game:GetService("Players")
local player = Players.LocalPlayer
if not player then
    warn("[Ocean Hub] Run this on the client.")
    return
end
local playerGui = player:WaitForChild("PlayerGui", 10)
if not playerGui then
    warn("[Ocean Hub] PlayerGui unavailable.")
    return
end
local previous = playerGui:FindFirstChild("OceanHubDiagnostic")
if previous then previous:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "OceanHubDiagnostic"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Parent = playerGui
local panel = Instance.new("Frame")
panel.Size = UDim2.new(0.86, 0, 0, 230)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.BackgroundColor3 = Color3.fromRGB(13, 23, 40)
panel.BorderSizePixel = 0
panel.Parent = gui
local limit = Instance.new("UISizeConstraint", panel)
limit.MaxSize = Vector2.new(420, 230)
local corner = Instance.new("UICorner", panel)
corner.CornerRadius = UDim.new(0, 14)
local function label(text, y, height, size, color)
    local item = Instance.new("TextLabel")
    item.BackgroundTransparency = 1
    item.Position = UDim2.new(0, 16, 0, y)
    item.Size = UDim2.new(1, -32, 0, height)
    item.Font = Enum.Font.Gotham
    item.TextSize = size
    item.TextColor3 = color
    item.TextWrapped = true
    item.TextXAlignment = Enum.TextXAlignment.Left
    item.Text = text
    item.Parent = panel
end
label("OCEAN HUB V3", 14, 36, 24, Color3.fromRGB(56, 189, 248))
label("DIAGNOSTICO | Loader OK", 56, 30, 17, Color3.fromRGB(52, 211, 153))
label("Place ID: " .. tostring(game.PlaceId), 90, 30, 15, Color3.fromRGB(220, 230, 245))
label("Interface carregada. Farm, pesca e combate ainda nao implementados nesta versao.", 120, 54, 14, Color3.fromRGB(180, 195, 215))
local close = Instance.new("TextButton")
close.Size = UDim2.new(1, -32, 0, 34)
close.Position = UDim2.new(0, 16, 1, -46)
close.BackgroundColor3 = Color3.fromRGB(35, 55, 78)
close.TextColor3 = Color3.fromRGB(240, 248, 255)
close.Font = Enum.Font.GothamBold
close.TextSize = 14
close.Text = "FECHAR"
close.Parent = panel
Instance.new("UICorner", close)
close.Activated:Connect(function() gui:Destroy() end)
print("[Ocean Hub] Loader OK | PlaceId: " .. tostring(game.PlaceId))
