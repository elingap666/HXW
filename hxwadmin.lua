local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local Players = game:GetService('Players')
local Workspace = game:GetService('Workspace')
local RunService = game:GetService('RunService')
local UserInputService = game:GetService('UserInputService')
local TeleportService = game:GetService('TeleportService')
local PathfindingService = game:GetService('PathfindingService')
local LocalPlayer = Players.LocalPlayer or Players.LocalPlayerAdded:Wait()
local Camera = Workspace.CurrentCamera

local state = {
    antiAFK = false,
    fly = false,
    noclip = false,
    freecam = false,
    infiniteJump = false,
    follow = false,
    view = false,
    stare = false,
    esp = false,
    chams = false,
    walking = false,
    nosit = false,
}

local saved = {
    waypoints = {},
    chams = {},
    bang = {},
    originalCameraMode = LocalPlayer.CameraMode,
    originalCameraType = Camera.CameraType,
    originalCameraSubject = Camera.CameraSubject,
    originalCameraCFrame = Camera.CFrame,
    freecamWalkSpeed = nil,
    freecamJumpPower = nil,
}

local current = {
    target = '',
    walkSpeed = '',
    jumpPower = '',
    flySpeed = '50',
    waypoint = '',
    viewTarget = '',
    actionTarget = '',
}

local connections = {
    noclip = nil,
    fly = nil,
    freecam = nil,
    follow = nil,
    infiniteJump = nil,
    view = nil,
    stare = nil,
    walk = nil,
    esp = nil,
    nosit = nil,
}

local highlightCache = {}

local function notify(text)
    Rayfield:Notify({
        Title = 'HXW Admin',
        Content = text,
        Duration = 4,
        Image = 4483362458,
    })
end

local function getPlayerByName(name)
    if not name or name == '' then
        return nil
    end
    local lowerName = name:lower()
    for _, player in ipairs(Players:GetPlayers()) do
        if player.Name:lower() == lowerName or player.DisplayName:lower() == lowerName then
            return player
        end
    end
    return nil
end

local function getCharacter(player)
    if not player then
        return nil
    end
    return player.Character
end

local function getHumanoid(character)
    if not character then
        return nil
    end
    return character:FindFirstChildOfClass('Humanoid')
end

local function getRoot(character)
    if not character then
        return nil
    end
    return character:FindFirstChild('HumanoidRootPart')
end

local function setAntiAFK(enabled)
    if enabled then
        if state.antiAFK then
            return
        end
        state.antiAFK = true
        connections.antiAFK = LocalPlayer.Idled:Connect(function()
            pcall(function()
                local vu = game:GetService('VirtualUser')
                vu:CaptureController()
                vu:ClickButton2(Vector2.new())
            end)
        end)
    else
        state.antiAFK = false
        if connections.antiAFK then
            connections.antiAFK:Disconnect()
            connections.antiAFK = nil
        end
    end
end

local function teleportToPlayer(name)
    local target = getPlayerByName(name)
    if not target then
        return false, 'Player "' .. tostring(name) .. '" was not found.'
    end
    local character = getCharacter(LocalPlayer)
    local targetChar = getCharacter(target)
    local root = getRoot(character)
    local targetRoot = getRoot(targetChar)
    if not root or not targetRoot then
        return false, 'Character or target not available.'
    end
    pcall(function()
        root.CFrame = targetRoot.CFrame
    end)
    return true, 'Successfully teleported to ' .. target.Name
end

local function setWalkSpeed(speed)
    if not speed or speed == '' then
        return false, 'Enter a walk speed value.'
    end
    local speedNum = tonumber(speed)
    if not speedNum then
        return false, 'Walk speed must be a number.'
    end
    local humanoid = getHumanoid(getCharacter(LocalPlayer))
    if not humanoid then
        return false, 'Character not available.'
    end
    pcall(function()
        humanoid.WalkSpeed = speedNum
    end)
    return true, 'Walk Speed changed to ' .. speedNum
end

local function setJumpPower(power)
    if not power or power == '' then
        return false, 'Enter a jump power value.'
    end
    local powerNum = tonumber(power)
    if not powerNum then
        return false, 'Jump power must be a number.'
    end
    local humanoid = getHumanoid(getCharacter(LocalPlayer))
    if not humanoid then
        return false, 'Character not available.'
    end
    pcall(function()
        humanoid.JumpPower = powerNum
    end)
    return true, 'Jump Power changed to ' .. powerNum
end

local flyEnabled = false
local flyConnection = nil
local bodyVelocity = nil
local bodyGyro = nil

local function setFly(enabled, speed)
    if enabled then
        if flyEnabled then
            return false, 'Fly is already active.'
        end
        local character = getCharacter(LocalPlayer)
        local root = getRoot(character)
        if not root then
            return false, 'Character not available.'
        end
        flyEnabled = true
        flyConnection = RunService.RenderStepped:Connect(function()
            if not flyEnabled or not root.Parent then
                return
            end
            local cameraSpeed = tonumber(speed) or 50
            local moveDirection = Vector3.new(0, 0, 0)
            local camCFrame = Camera.CFrame
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then
                moveDirection = moveDirection + camCFrame.LookVector
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then
                moveDirection = moveDirection - camCFrame.LookVector
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then
                moveDirection = moveDirection - camCFrame.RightVector
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then
                moveDirection = moveDirection + camCFrame.RightVector
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
                moveDirection = moveDirection + Vector3.new(0, 1, 0)
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
                moveDirection = moveDirection - Vector3.new(0, 1, 0)
            end
            if moveDirection.Magnitude > 0 then
                moveDirection = moveDirection.Unit * cameraSpeed
            end
            if bodyVelocity then
                bodyVelocity.Velocity = moveDirection
            end
            if bodyGyro then
                bodyGyro.CFrame = camCFrame
            end
        end)
        bodyVelocity = Instance.new('BodyVelocity')
        bodyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        bodyVelocity.Velocity = Vector3.new(0, 0, 0)
        bodyVelocity.Parent = root
        bodyGyro = Instance.new('BodyGyro')
        bodyGyro.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
        bodyGyro.P = 10000
        bodyGyro.CFrame = root.CFrame
        bodyGyro.Parent = root
        return true, 'Fly active at speed ' .. tostring(speed) .. '. Use WASD + Space/Ctrl.'
    else
        if not flyEnabled then
            return false, 'Fly is not active.'
        end
        flyEnabled = false
        if flyConnection then
            flyConnection:Disconnect()
            flyConnection = nil
        end
        if bodyVelocity then
            bodyVelocity:Destroy()
            bodyVelocity = nil
        end
        if bodyGyro then
            bodyGyro:Destroy()
            bodyGyro = nil
        end
        return true, 'Fly disabled.'
    end
end

local function setNoclip(enabled)
    local character = getCharacter(LocalPlayer)
    if not character then
        return false, 'Character not available.'
    end
    if enabled then
        if state.noclip then
            return false, 'Noclip is already active.'
        end
        state.noclip = true
        connections.noclip = RunService.Stepped:Connect(function()
            for _, part in ipairs(character:GetDescendants()) do
                if part:IsA('BasePart') then
                    part.CanCollide = false
                end
            end
        end)
        return true, 'Noclip enabled.'
    else
        state.noclip = false
        if connections.noclip then
            connections.noclip:Disconnect()
            connections.noclip = nil
        end
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA('BasePart') then
                part.CanCollide = true
            end
        end
        return true, 'Noclip disabled.'
    end
end

local function setWaypoint(name)
    if not name or name == '' then
        return false, 'Enter a waypoint name.'
    end
    local root = getRoot(getCharacter(LocalPlayer))
    if not root then
        return false, 'Character is not available.'
    end
    saved.waypoints[name] = root.Position
    return true, 'Waypoint "' .. name .. '" saved.'
end

local function goToWaypoint(name)
    local position = saved.waypoints[name]
    if not position then
        return false, 'Waypoint not found.'
    end
    local root = getRoot(getCharacter(LocalPlayer))
    if not root then
        return false, 'Character is not available.'
    end
    pcall(function()
        root.CFrame = CFrame.new(position + Vector3.new(0, 5, 0))
    end)
    return true, 'Moving to waypoint "' .. name .. '".'
end

local function bringPlayer(name)
    local target = getPlayerByName(name)
    if not target then
        return false, 'Player "' .. tostring(name) .. '" was not found.'
    end
    local targetRoot = getRoot(getCharacter(target))
    local myRoot = getRoot(getCharacter(LocalPlayer))
    if not targetRoot or not myRoot then
        return false, 'Character or target not available.'
    end
    pcall(function()
        targetRoot.CFrame = myRoot.CFrame * CFrame.new(3, 0, 0)
    end)
    return true, 'Bringing ' .. target.Name .. ' near you.'
end

local function resetCharacter()
    local success, err = pcall(function()
        LocalPlayer:LoadCharacter()
    end)
    if success then
        return true, 'Character reset.'
    end
    return false, 'Failed to reset character: ' .. tostring(err)
end

local spectateConnection = nil
local spectateTarget = nil

local function spectatePlayer(name)
    local player = getPlayerByName(name)
    if not player then
        return false, 'Player "' .. tostring(name) .. '" was not found.'
    end
    local targetRoot = getRoot(getCharacter(player))
    if not targetRoot then
        return false, 'Target does not have a character.'
    end
    if spectateConnection then
        spectateConnection:Disconnect()
        spectateConnection = nil
    end
    saved.originalCameraType = Camera.CameraType
    saved.originalCameraSubject = Camera.CameraSubject
    saved.originalCameraCFrame = Camera.CFrame
    Camera.CameraType = Enum.CameraType.Scriptable
    spectateTarget = player
    spectateConnection = RunService.RenderStepped:Connect(function()
        if not spectateTarget or not spectateTarget.Character or not getRoot(getCharacter(spectateTarget)) then
            return
        end
        local pos = getRoot(getCharacter(spectateTarget)).Position
        Camera.CFrame = CFrame.new(pos + Vector3.new(0, 5, 10), pos)
    end)
    return true, 'Spectate ' .. player.Name .. ' enabled.'
end

local function stopSpectate()
    if spectateConnection then
        spectateConnection:Disconnect()
        spectateConnection = nil
    end
    spectateTarget = nil
    Camera.CameraType = saved.originalCameraType or Enum.CameraType.Custom
    Camera.CameraSubject = saved.originalCameraSubject or getHumanoid(getCharacter(LocalPlayer))
    Camera.CFrame = saved.originalCameraCFrame or Camera.CFrame
    return true, 'Spectate disabled.'
end

local function enableESP(enabled)
    if enabled then
        if state.esp then
            return false, 'ESP already enabled.'
        end
        state.esp = true
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                local character = getCharacter(player)
                if character and not highlightCache[player] then
                    local highlight = Instance.new('Highlight')
                    highlight.Adornee = character
                    highlight.FillColor = Color3.fromRGB(0, 170, 255)
                    highlight.FillTransparency = 0.75
                    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
                    highlight.OutlineTransparency = 0.5
                    highlight.Parent = character
                    highlightCache[player] = highlight
                end
            end
        end
        connections.esp = Players.PlayerAdded:Connect(function(player)
            player.CharacterAdded:Connect(function(character)
                if state.esp and not highlightCache[player] then
                    local highlight = Instance.new('Highlight')
                    highlight.Adornee = character
                    highlight.FillColor = Color3.fromRGB(0, 170, 255)
                    highlight.FillTransparency = 0.75
                    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
                    highlight.OutlineTransparency = 0.5
                    highlight.Parent = character
                    highlightCache[player] = highlight
                end
            end)
        end)
        return true, 'ESP enabled.'
    else
        state.esp = false
        for player, highlight in pairs(highlightCache) do
            if highlight then
                highlight:Destroy()
            end
        end
        highlightCache = {}
        if connections.esp then
            connections.esp:Disconnect()
            connections.esp = nil
        end
        return true, 'ESP disabled.'
    end
end

local function enableChams(enabled)
    if enabled then
        if state.chams then
            return false, 'Chams already enabled.'
        end
        state.chams = true
        saved.chams = {}
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                local character = getCharacter(player)
                if character then
                    for _, part in ipairs(character:GetDescendants()) do
                        if part:IsA('BasePart') then
                            saved.chams[part] = {Material = part.Material, Color = part.Color, Transparency = part.Transparency}
                            part.Material = Enum.Material.Neon
                            part.Color = Color3.fromRGB(255, 50, 50)
                            part.Transparency = 0.3
                        end
                    end
                end
            end
        end
        return true, 'Chams enabled.'
    else
        state.chams = false
        for part, props in pairs(saved.chams) do
            if part and part.Parent then
                part.Material = props.Material
                part.Color = props.Color
                part.Transparency = props.Transparency
            end
        end
        saved.chams = {}
        return true, 'Chams disabled.'
    end
end

local function locatePlayer(name)
    local player = getPlayerByName(name)
    if not player then
        return false, 'Player "' .. tostring(name) .. '" was not found.'
    end
    local root = getRoot(getCharacter(player))
    if not root then
        return false, 'Target does not have a character.'
    end
    return true, 'Location ' .. player.Name .. ': ' .. tostring(root.Position)
end

local function setFreecam(enabled)
    if enabled then
        if state.freecam then
            return false, 'Freecam already enabled.'
        end
        state.freecam = true
        local humanoid = getHumanoid(getCharacter(LocalPlayer))
        if humanoid then
            saved.freecamWalkSpeed = humanoid.WalkSpeed
            saved.freecamJumpPower = humanoid.JumpPower
            humanoid.PlatformStand = true
            humanoid.WalkSpeed = 0
            humanoid.JumpPower = 0
        end
        saved.originalCameraType = Camera.CameraType
        saved.originalCameraSubject = Camera.CameraSubject
        saved.originalCameraCFrame = Camera.CFrame
        Camera.CameraType = Enum.CameraType.Scriptable
        if connections.freecam then
            connections.freecam:Disconnect()
            connections.freecam = nil
        end
        connections.freecam = RunService.RenderStepped:Connect(function(delta)
            if not state.freecam then
                return
            end
            local cameraSpeed = tonumber(current.flySpeed) or 50
            local moveVector = Vector3.new(0, 0, 0)
            local currentCFrame = Camera.CFrame
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then
                moveVector = moveVector + currentCFrame.LookVector
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then
                moveVector = moveVector - currentCFrame.LookVector
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then
                moveVector = moveVector - currentCFrame.RightVector
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then
                moveVector = moveVector + currentCFrame.RightVector
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
                moveVector = moveVector + Vector3.new(0, 1, 0)
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
                moveVector = moveVector - Vector3.new(0, 1, 0)
            end
            if moveVector.Magnitude > 0 then
                moveVector = moveVector.Unit * cameraSpeed * delta
            end
            Camera.CFrame = Camera.CFrame + moveVector
        end)
        return true, 'Freecam enabled.'
    else
        if not state.freecam then
            return false, 'Freecam is not enabled.'
        end
        state.freecam = false
        if connections.freecam then
            connections.freecam:Disconnect()
            connections.freecam = nil
        end
        local humanoid = getHumanoid(getCharacter(LocalPlayer))
        if humanoid then
            humanoid.PlatformStand = false
            humanoid.WalkSpeed = saved.freecamWalkSpeed or 16
            humanoid.JumpPower = saved.freecamJumpPower or 50
        end
        Camera.CameraType = saved.originalCameraType or Enum.CameraType.Custom
        Camera.CameraSubject = saved.originalCameraSubject or (LocalPlayer.Character and getHumanoid(getCharacter(LocalPlayer)))
        Camera.CFrame = saved.originalCameraCFrame or Camera.CFrame
        saved.freecamWalkSpeed = nil
        saved.freecamJumpPower = nil
        return true, 'Freecam disabled.'
    end
end

local function restoreCamera()
    Camera.CameraType = Enum.CameraType.Custom
    Camera.CameraSubject = (LocalPlayer.Character and getHumanoid(getCharacter(LocalPlayer))) or Camera.CameraSubject
    LocalPlayer.CameraMode = Enum.CameraMode.Classic
    return true, 'Camera restored.'
end

local stareConnection
local staringTarget = nil

local function stareAtPlayer(name)
    local player = getPlayerByName(name)
    if not player then
        return false, 'Player "' .. tostring(name) .. '" was not found.'
    end
    local targetRoot = getRoot(getCharacter(player))
    if not targetRoot then
        return false, 'Target does not have a character.'
    end
    staringTarget = player
    if stareConnection then
        stareConnection:Disconnect()
    end
    stareConnection = RunService.RenderStepped:Connect(function()
        if not staringTarget or not staringTarget.Character or not getRoot(getCharacter(staringTarget)) then
            if stareConnection then
                stareConnection:Disconnect()
                stareConnection = nil
            end
            return
        end
        local cameraPos = Camera.CFrame.Position
        local targetPos = getRoot(getCharacter(staringTarget)).Position
        Camera.CFrame = CFrame.new(cameraPos, targetPos)
    end)
    return true, 'Staring at ' .. player.Name .. '.'
end

local function unstare()
    if stareConnection then
        stareConnection:Disconnect()
        stareConnection = nil
    end
    staringTarget = nil
    return true, 'Stare stopped.'
end

local function inspectPlayer(name)
    local player = getPlayerByName(name)
    if not player then
        return false, 'Player "' .. tostring(name) .. '" was not found.'
    end
    local character = getCharacter(player)
    local humanoid = getHumanoid(character)
    local root = getRoot(character)
    if not humanoid or not root then
        return false, 'Target does not have a character.'
    end
    return true, 'Inspect ' .. player.Name .. ': Health=' .. humanoid.Health .. '/' .. humanoid.MaxHealth .. ', WalkSpeed=' .. humanoid.WalkSpeed .. ', JumpPower=' .. humanoid.JumpPower .. ', Pos=' .. tostring(root.Position)
end

local bangInstances = {}

local function bangPlayer(name)
    local player = getPlayerByName(name)
    if not player then
        return false, 'Player "' .. tostring(name) .. '" was not found.'
    end
    local character = getCharacter(player)
    local root = getRoot(character)
    if not root then
        return false, 'Target does not have a character.'
    end
    local bodyVelocity = Instance.new('BodyVelocity')
    bodyVelocity.MaxForce = Vector3.new(1e5, 1e5, 1e5)
    bodyVelocity.Velocity = Vector3.new(math.random(-100, 100), math.random(50, 150), math.random(-100, 100))
    bodyVelocity.P = 10000
    bodyVelocity.Parent = root
    bangInstances[player] = bodyVelocity
    return true, 'Bang on ' .. player.Name .. '.'
end

local function unbangPlayer(name)
    local player = getPlayerByName(name)
    if not player then
        return false, 'Player "' .. tostring(name) .. '" was not found.'
    end
    local velocity = bangInstances[player]
    if velocity and velocity.Parent then
        velocity:Destroy()
    end
    bangInstances[player] = nil
    return true, 'Unbang on ' .. player.Name .. '.'
end

local function scarePlayer(name)
    local player = getPlayerByName(name)
    if not player then
        return false, 'Player "' .. tostring(name) .. '" was not found.'
    end
    spawn(function()
        local originalCFrame = Camera.CFrame
        for i = 1, 8 do
            local randomAngle = CFrame.Angles(0, math.rad((i % 2 == 0 and 3 or -3)), 0)
            Camera.CFrame = originalCFrame * randomAngle
            wait(0.03)
        end
        Camera.CFrame = originalCFrame
    end)
    return true, 'Scare executed on ' .. player.Name .. '.'
end

local followTarget = nil

local function followPlayer(name)
    local player = getPlayerByName(name)
    if not player then
        return false, 'Player "' .. tostring(name) .. '" was not found.'
    end
    if state.follow then
        return false, 'Follow sudah aktif.'
    end
    followTarget = player
    state.follow = true
    connections.follow = RunService.Heartbeat:Connect(function()
        if not state.follow or not followTarget or not followTarget.Character then
            return
        end
        local targetRoot = getRoot(getCharacter(followTarget))
        local humanoid = getHumanoid(getCharacter(LocalPlayer))
        if targetRoot and humanoid and humanoid.RootPart then
            humanoid:MoveTo(targetRoot.Position)
        end
    end)
    return true, 'Follow ' .. player.Name .. ' activated.'
end

local function unfollowPlayer()
    state.follow = false
    followTarget = nil
    if connections.follow then
        connections.follow:Disconnect()
        connections.follow = nil
    end
    return true, 'Follow deactivated.'
end

local walkConnection

local function walkToPlayer(name)
    local player = getPlayerByName(name)
    if not player then
        return false, 'Player "' .. tostring(name) .. '" was not found.'
    end
    local humanoid = getHumanoid(getCharacter(LocalPlayer))
    local targetRoot = getRoot(getCharacter(player))
    if not humanoid or not targetRoot then
        return false, 'Character or target is not available.'
    end
    if walkConnection then
        walkConnection:Disconnect()
        walkConnection = nil
    end
    humanoid:MoveTo(targetRoot.Position)
    walkConnection = humanoid.MoveToFinished:Connect(function(reached)
        if reached then
            notify('Walk to ' .. player.Name .. ' completed.')
            walkConnection:Disconnect()
            walkConnection = nil
        end
    end)
    return true, 'Walking to ' .. player.Name .. '...'
end

local function unwalkPlayer()
    if walkConnection then
        walkConnection:Disconnect()
        walkConnection = nil
    end
    local humanoid = getHumanoid(getCharacter(LocalPlayer))
    if humanoid then
        humanoid:MoveTo(getRoot(getCharacter(LocalPlayer)).Position)
    end
    return true, 'Unwalk executed.'
end

local infiniteJumpConnection

local function setInfiniteJump(enabled)
    if enabled then
        if state.infiniteJump then
            return false, 'Infinite jump already enabled.'
        end
        state.infiniteJump = true
        infiniteJumpConnection = UserInputService.JumpRequest:Connect(function()
            local humanoid = getHumanoid(getCharacter(LocalPlayer))
            if humanoid and humanoid:GetState() ~= Enum.HumanoidStateType.Dead then
                humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
            end
        end)
        return true, 'Infinite jump enabled.'
    else
        state.infiniteJump = false
        if infiniteJumpConnection then
            infiniteJumpConnection:Disconnect()
            infiniteJumpConnection = nil
        end
        return true, 'Infinite jump disabled.'
    end
end

local function setNoSit(enabled)
    local humanoid = getHumanoid(getCharacter(LocalPlayer))
    if not humanoid then
        return false, 'Character is not available.'
    end
    if enabled then
        if state.nosit then
            return false, 'No sit already enabled.'
        end
        state.nosit = true
        humanoid.Sit = false
        if connections.nosit then
            connections.nosit:Disconnect()
            connections.nosit = nil
        end
        connections.nosit = RunService.Heartbeat:Connect(function()
            local currentHumanoid = getHumanoid(getCharacter(LocalPlayer))
            if currentHumanoid and currentHumanoid.Sit then
                currentHumanoid.Sit = false
            end
        end)
        return true, 'No sit enabled. Will not sit on chairs.'
    else
        state.nosit = false
        if connections.nosit then
            connections.nosit:Disconnect()
            connections.nosit = nil
        end
        return true, 'No sit disabled.'
    end
end

local function setFreecamToggle(enabled)
    return setFreecam(enabled)
end

local function restoreCameraFix()
    Camera.CameraType = Enum.CameraType.Custom
    Camera.CameraSubject = getHumanoid(getCharacter(LocalPlayer)) or Camera.CameraSubject
    LocalPlayer.CameraMode = Enum.CameraMode.Classic
    return true, 'Cam di-restore.'
end

local function bangPlayerAction(name)
    return bangPlayer(name)
end

local function unbangPlayerAction(name)
    return unbangPlayer(name)
end

local window = Rayfield:CreateWindow({
    Name = 'Become an Admin - Join our Discord for support and updates!',
    LoadingTitle = 'Admin GUI',
    LoadingSubtitle = 'by Hellxwrld',
    ConfigurationSaving = {
        Enabled = true,
        FolderName = nil,
        FileName = 'hxwadmin_config',
    },
    Discord = {
        Enabled = false,
    },
})

local movementTab = window:CreateTab('Movement', 4483362458)
local movementSection = movementTab:CreateSection('Movement & Teleport')

local targetNameBox = movementTab:CreateInput({
    Name = 'Player Name',
    PlaceholderText = 'Enter player name',
    RemoveTextAfterFocusLost = false,
    Callback = function(value)
        current.target = value
    end,
})

movementTab:CreateButton({
    Name = 'Teleport to Player',
    Callback = function()
        local success, message = teleportToPlayer(current.target)
        notify(message)
    end,
})

movementTab:CreateButton({
    Name = 'Locate Player',
    Callback = function()
        local success, message = locatePlayer(current.target)
        notify(message)
    end,
})

movementTab:CreateInput({
    Name = 'Waypoint Name',
    PlaceholderText = 'Example: Base',
    RemoveTextAfterFocusLost = false,
    Callback = function(value)
        current.waypoint = value
    end,
})

movementTab:CreateButton({
    Name = 'Set Waypoint',
    Callback = function()
        local success, message = setWaypoint(current.waypoint)
        notify(message)
    end,
})

movementTab:CreateButton({
    Name = 'Go To Waypoint',
    Callback = function()
        local success, message = goToWaypoint(current.waypoint)
        notify(message)
    end,
})

movementTab:CreateInput({
    Name = 'Walk Speed',
    PlaceholderText = 'Example: 50',
    RemoveTextAfterFocusLost = false,
    Callback = function(value)
        current.walkSpeed = value
    end,
})

movementTab:CreateInput({
    Name = 'Jump Power',
    PlaceholderText = 'Example: 100',
    RemoveTextAfterFocusLost = false,
    Callback = function(value)
        current.jumpPower = value
    end,
})

movementTab:CreateButton({
    Name = 'Apply Walk/Jump',
    Callback = function()
        local speedResult, speedMsg = setWalkSpeed(current.walkSpeed)
        if current.walkSpeed and current.walkSpeed ~= '' then
            notify(speedMsg)
        end
        if current.jumpPower and current.jumpPower ~= '' then
            local jumpResult, jumpMsg = setJumpPower(current.jumpPower)
            notify(jumpMsg)
        end
    end,
})

movementTab:CreateButton({
    Name = 'Reset Walk/Jump',
    Callback = function()
        local success, message = resetSpeed()
        notify(message)
    end,
})

movementTab:CreateToggle({
    Name = 'Infinite Jump',
    CurrentValue = false,
    Flag = 'InfiniteJumpToggle',
    Callback = function(value)
        local success, message = setInfiniteJump(value)
        notify(message)
    end,
})

movementTab:CreateToggle({
    Name = 'No Sit',
    CurrentValue = false,
    Flag = 'NoSitToggle',
    Callback = function(value)
        local success, message = setNoSit(value)
        notify(message)
    end,
})

movementTab:CreateToggle({
    Name = 'Noclip',
    CurrentValue = false,
    Flag = 'NoclipToggle',
    Callback = function(value)
        local success, message = setNoclip(value)
        notify(message)
    end,
})

local cameraTab = window:CreateTab('Camera', 4483362458)
local cameraSection = cameraTab:CreateSection('Camera Control')

cameraTab:CreateInput({
    Name = 'Fly Speed',
    PlaceholderText = 'Example: 50',
    RemoveTextAfterFocusLost = false,
    Callback = function(value)
        current.flySpeed = value
    end,
})

cameraTab:CreateToggle({
    Name = 'Fly',
    CurrentValue = false,
    Flag = 'FlyToggle',
    Callback = function(value)
        local success, message = setFly(value, current.flySpeed)
        notify(message)
    end,
})

cameraTab:CreateToggle({
    Name = 'Freecam',
    CurrentValue = false,
    Flag = 'FreecamToggle',
    Callback = function(value)
        local success, message = setFreecamToggle(value)
        notify(message)
    end,
})

cameraTab:CreateButton({
    Name = 'Restore Camera',
    Callback = function()
        local success, message = restoreCameraFix()
        notify(message)
    end,
})

local playerTab = window:CreateTab('Player', 4483362458)
local playerSection = playerTab:CreateSection('Player Actions')

playerTab:CreateButton({
    Name = 'Locate Player',
    Callback = function()
        local success, message = locatePlayer(current.target)
        notify(message)
    end,
})

playerTab:CreateButton({
    Name = 'Inspect Player',
    Callback = function()
        local success, message = inspectPlayer(current.target)
        notify(message)
    end,
})

playerTab:CreateButton({
    Name = 'Follow Player',
    Callback = function()
        local success, message = followPlayer(current.target)
        notify(message)
    end,
})

playerTab:CreateButton({
    Name = 'Unfollow Player',
    Callback = function()
        local success, message = unfollowPlayer()
        notify(message)
    end,
})

playerTab:CreateButton({
    Name = 'Walk To Player',
    Callback = function()
        local success, message = walkToPlayer(current.target)
        notify(message)
    end,
})

playerTab:CreateButton({
    Name = 'Stop Walking',
    Callback = function()
        local success, message = unwalkPlayer()
        notify(message)
    end,
})

playerTab:CreateButton({
    Name = 'Stare Player',
    Callback = function()
        local success, message = stareAtPlayer(current.target)
        notify(message)
    end,
})

playerTab:CreateButton({
    Name = 'Stop Stare',
    Callback = function()
        local success, message = unstare()
        notify(message)
    end,
})

playerTab:CreateButton({
    Name = 'Bang Player',
    Callback = function()
        local success, message = bangPlayerAction(current.target)
        notify(message)
    end,
})

playerTab:CreateButton({
    Name = 'Unbang Player',
    Callback = function()
        local success, message = unbangPlayerAction(current.target)
        notify(message)
    end,
})

playerTab:CreateButton({
    Name = 'Scare Player',
    Callback = function()
        local success, message = scarePlayer(current.target)
        notify(message)
    end,
})

playerTab:CreateButton({
    Name = 'Bring Player',
    Callback = function()
        local success, message = bringPlayer(current.target)
        notify(message)
    end,
})

playerTab:CreateButton({
    Name = 'Reset Character',
    Callback = function()
        local success, message = resetCharacter()
        notify(message)
    end,
})

playerTab:CreateButton({
    Name = 'Spectate Player',
    Callback = function()
        local success, message = spectatePlayer(current.target)
        notify(message)
    end,
})

playerTab:CreateButton({
    Name = 'Stop Spectate',
    Callback = function()
        local success, message = stopSpectate()
        notify(message)
    end,
})

local visualTab = window:CreateTab('Visual', 4483362458)
local visualSection = visualTab:CreateSection('Visual Enhancements')

visualTab:CreateToggle({
    Name = 'ESP',
    CurrentValue = false,
    Flag = 'ESPToggle',
    Callback = function(value)
        local success, message = enableESP(value)
        notify(message)
    end,
})

visualTab:CreateToggle({
    Name = 'Chams',
    CurrentValue = false,
    Flag = 'ChamsToggle',
    Callback = function(value)
        local success, message = enableChams(value)
        notify(message)
    end,
})

local utilityTab = window:CreateTab('Utility', 4483362458)
local utilitySection = utilityTab:CreateSection('Utility Tools')

utilityTab:CreateButton({
    Name = 'Copy Discord Link',
    Callback = function()
        local link = 'https://discord.gg/6WFWYnUdrp'
        if setclipboard then
            setclipboard(link)
            notify('Discord link copied to clipboard.')
        else
            notify('Clipboard is not supported in this executor.')
        end
    end,
})

utilityTab:CreateButton({
    Name = 'Server Hop',
    Callback = function()
        notify('Performing server hop...')
        pcall(function()
            TeleportService:Teleport(game.PlaceId, LocalPlayer)
        end)
    end,
})

utilityTab:CreateButton({
    Name = 'Rejoin Server',
    Callback = function()
        notify('Rejoining server...')
        pcall(function()
            TeleportService:Teleport(game.PlaceId, LocalPlayer)
        end)
    end,
})

utilityTab:CreateToggle({
    Name = 'Anti AFK',
    CurrentValue = false,
    Flag = 'AntiAFKToggle',
    Callback = function(value)
        setAntiAFK(value)
        notify(value and 'Anti AFK enabled.' or 'Anti AFK disabled.')
    end,
})

notify('HXW Admin GUI loaded successfully.')
