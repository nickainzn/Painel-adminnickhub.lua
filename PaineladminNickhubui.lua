--// NickHub - Painel FE completo (LocalScript -> StarterPlayerScripts)
--// Versão final: whitelist + FE + Jail funcional + feedback animado + UserID FE

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local Debris = game:GetService("Debris")

local LocalPlayer = Players.LocalPlayer
assert(LocalPlayer, "Este script deve rodar como LocalScript (StarterPlayerScripts).")

-- WHITELIST: ajuste aqui os nomes que devem poder carregar o painel
local Whitelist = {
    ["Foortataq"] = true,
    ["Victor2014de"] = true,
    ["Bakugo_Master4"] = true,
    ["Kiko_reizinho123"] = true,
    ["Artur547424"] = true,
    ["Coquetteadmintest"] = true,
    ["cantanguandi2"] = true,
    ["Gabrielqgjkdo"] = true,
}

-- Sistema de ID de usuários (1 = você, 2 = outros)
local UserID = {
    ["Foortataq"] = 1, -- você
    ["Victor2014de"] = 2,
    ["Bakugo_Master4"] = 2,
    ["Kiko_reizinho123"] = 2,
    ["Artur547424"] = 2,
    ["Coquetteadmintest"] = 2,
    ["cantanguandi2"] = 2,
    ["Gabrielqgjkdo"] = 2,
}

-- define ID do jogador local
local LocalID = UserID[LocalPlayer.Name] or 2
print("NickHub: "..LocalPlayer.Name.." tem ID = "..LocalID)

-- se não estiver na whitelist, não carrega nada
if not Whitelist[LocalPlayer.Name] then
    warn("NickHub: "..LocalPlayer.Name.." não está na whitelist. Painel não carregado.")
    return
end

-- cria/garante marca FE no PlayerGui
if not LocalPlayer:FindFirstChild("PlayerGui") then LocalPlayer:WaitForChild("PlayerGui") end
if not LocalPlayer.PlayerGui:FindFirstChild("NickHub") then
    local markerGui = Instance.new("ScreenGui")
    markerGui.Name = "NickHub"
    markerGui.ResetOnSpawn = false
    markerGui.Parent = LocalPlayer.PlayerGui
end

-- vars
local SelectedPlayer = nil
local playerNames = {}
local JailedPlayers = {} -- keyed by player -> Model

-- preenche lista inicial
for _, p in pairs(Players:GetPlayers()) do table.insert(playerNames, p.Name) end

-- Carrega WindUI
local ok, WindUI = pcall(function()
    return loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
end)
if not ok or not WindUI then
    warn("NickHub: Falha ao carregar WindUI. Cheque internet/HttpGet.")
    return
end

-- cria janela
local Window = WindUI:CreateWindow({
    Title = "Nick hub Painel",
    Icon = "shield-user",
    Author = "by Nick Hub",
    Folder = "NickHub",
    Size = UDim2.fromOffset(640, 520),
    Transparent = true,
    Theme = "Dark",
    Resizable = true,
    SideBarWidth = 210,
    BackgroundImageTransparency = 0.35,
    HideSearchBar = false,
    ScrollBarEnabled = true,
    Background = "rbxassetid://9142678957",
})

local Section1 = Window:Section({Title = "Painel administrador", Icon = "monitor", Opened = true})
local Tab1 = Section1:Tab({Title = "Funções", Icon = "hammer", Locked = false})
local Section2 = Tab1:Section({Title = "Comandos", Icon = "album", Opened = true})

-- Dropdown de jogadores
local PlayersDD = Section2:Dropdown({
    Title = "Jogadores",
    Values = playerNames,
    Value = playerNames[1],
    Callback = function(option) SelectedPlayer = Players:FindFirstChild(option) end
})

Players.PlayerAdded:Connect(function(p)
    table.insert(playerNames, p.Name)
    PlayersDD:Refresh(playerNames)
end)
Players.PlayerRemoving:Connect(function(p)
    for i,name in pairs(playerNames) do
        if name == p.Name then table.remove(playerNames, i); break end
    end
    PlayersDD:Refresh(playerNames)
    if JailedPlayers[p] then
        JailedPlayers[p]:Destroy()
        JailedPlayers[p] = nil
    end
end)

-- util: verifica se o player alvo tem o painel (FE)
local function IsPanelUser(player)
    if not player or not player.Parent then return false end
    if not player:FindFirstChild("PlayerGui") then return false end
    return player.PlayerGui:FindFirstChild("NickHub") ~= nil
end

-- envio de mensagem no chat
local function SendChatMessage(msg)
    if TextChatService and TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
        local channel = TextChatService.TextChannels:FindFirstChild("RBXGeneral") or TextChatService.TextChannels:FindFirstChild("All")
        if channel then
            pcall(function() channel:SendAsync(msg) end)
            return
        end
    end
    if ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents") then
        pcall(function() ReplicatedStorage.DefaultChatSystemChatEvents.SayMessageRequest:FireServer(msg, "All") end)
    end
end

-- Feedback full screen
local function ShowCommandFeedback(commandName, player)
    if not LocalPlayer:FindFirstChild("PlayerGui") then return end
    local gui = Instance.new("ScreenGui")
    gui.Name = "NickHubFeedback"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.Parent = LocalPlayer.PlayerGui

    local overlay = Instance.new("Frame")
    overlay.Size = UDim2.new(1,0,1,0)
    overlay.Position = UDim2.new(0,0,1,0)
    overlay.BackgroundColor3 = Color3.fromRGB(0,0,0)
    overlay.BackgroundTransparency = 0.6
    overlay.Parent = gui

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.7,0,0.18,0)
    label.Position = UDim2.new(0.15,0,0.41,0)
    label.BackgroundTransparency = 1
    label.TextScaled = true
    label.Font = Enum.Font.Arcade
    label.TextColor3 = Color3.new(1,1,1)
    label.TextStrokeTransparency = 0
    label.TextStrokeColor3 = Color3.fromRGB(0,170,255)
    label.Text = ";"..commandName.." foi injetado no "..(player and player.Name or "—")
    label.Parent = overlay

    -- container bolhas
    local bubbleContainer = Instance.new("Frame")
    bubbleContainer.Size = UDim2.new(1,0,1,0)
    bubbleContainer.BackgroundTransparency = 1
    bubbleContainer.Parent = overlay

    local bubbles = {}
    local bubbleCount = 18
    for i=1,bubbleCount do
        local b = Instance.new("Frame")
        b.Size = UDim2.new(0,12,0,12)
        local x = math.random()*0.9 + 0.05
        b.Position = UDim2.new(x,0, -0.05,0)
        b.AnchorPoint = Vector2.new(0.5,0.5)
        b.BackgroundColor3 = Color3.fromRGB(0,170,255)
        b.BorderSizePixel = 0
        b.BackgroundTransparency = 0.15
        b.Parent = bubbleContainer
        table.insert(bubbles, b)
    end

    -- anima entrada
    TweenService:Create(overlay, TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = UDim2.new(0,0,0,0)}):Play()
    local elapsed = 0
    local duration = 1.6
    local renderName = "NickHub:Bubbles"..tostring(math.random(1,99999))
    RunService:BindToRenderStep(renderName, Enum.RenderPriority.First.Value, function(dt)
        elapsed = elapsed + dt
        for _, b in ipairs(bubbles) do
            local nx = b.Position.X.Scale
            local ny = b.Position.Y.Scale + dt * (0.6 + math.random()*0.4)
            if ny > 1.15 then ny = -0.05; nx = math.random()*0.9 + 0.05 end
            b.Position = UDim2.new(nx,0,ny,0)
            b.BackgroundTransparency = 0.15 + 0.5*math.abs(math.sin(elapsed*2 + nx*10))
        end
        if elapsed >= duration then RunService:UnbindFromRenderStep(renderName) end
    end)
    wait(duration)
    TweenService:Create(overlay, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = UDim2.new(0,0,1,0)}):Play()
    wait(0.38)
    gui:Destroy()
end

-- helper para criar partes
local function makePart(props)
    local p = Instance.new("Part")
    for k,v in pairs(props) do p[k] = v end
    return p
end

-- Jail
local function JailPlayerInternal(player)
    if not player or not player.Character then return end
    local hrp = player.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    if JailedPlayers[player] then return end

    local size, height, wallT, edgeT = 7, 7, 0.5, 0.18
    local center = hrp.Position + Vector3.new(0,2,0)

    local model = Instance.new("Model")
    model.Name = "Jail_"..player.Name
    model.Parent = workspace

    local floor = makePart{Size=Vector3.new(size,wallT,size),Position=center+Vector3.new(0,-height/2+wallT/2,0),Anchored=true,CanCollide=true,Transparency=0.55,Material=Enum.Material.SmoothPlastic,BrickColor=BrickColor.new("Really black"),Parent=model}
    local ceiling = makePart{Size=Vector3.new(size,wallT,size),Position=center+Vector3.new(0,height/2-wallT/2,0),Anchored=true,CanCollide=true,Transparency=0.55,Material=Enum.Material.SmoothPlastic,BrickColor=BrickColor.new("Really black"),Parent=model}

    local front = makePart{Size=Vector3.new(size,height,wallT),Position=center+Vector3.new(0,0,size/2-wallT/2),Anchored=true,CanCollide=true,Transparency=0.55,Material=Enum.Material.SmoothPlastic,BrickColor=BrickColor.new("Really black"),Parent=model}
    local back = makePart{Size=Vector3.new(size,height,wallT),Position=center+Vector3.new(0,0,-size/2+wallT/2),Anchored=true,CanCollide=true,Transparency=0.55,Material=Enum.Material.SmoothPlastic,BrickColor=BrickColor.new("Really black"),Parent=model}
    local right = makePart{Size=Vector3.new(wallT,height,size),Position=center+Vector3.new(size/2-wallT/2,0,0),Anchored=true,CanCollide=true,Transparency=0.55,Material=Enum.Material.SmoothPlastic,BrickColor=BrickColor.new("Really black"),Parent=model}
    local left = makePart{Size=Vector3.new(wallT,height,size),Position=center+Vector3.new(-size/2+wallT/2,0,0),Anchored=true,CanCollide=true,Transparency=0.55,Material=Enum.Material.SmoothPlastic,BrickColor=BrickColor.new("Really black"),Parent=model}

    -- edges neon
    local edges = {}
    local cornerOffsets = {
        Vector3.new( size/2-edgeT/2,0, size/2-edgeT/2),
        Vector3.new(-size/2+edgeT/2,0, size/2-edgeT/2),
        Vector3.new( size/2-edgeT/2,0,-size/2+edgeT/2),
        Vector3.new(-size/2+edgeT/2,0,-size/2+edgeT/2),
    }
    local edgeSizes = {Vector3.new(size,edgeT,edgeT), Vector3.new(edgeT,height,edgeT)}
    for _, off in ipairs(cornerOffsets) do
        local p = makePart{Size=Vector3.new(edgeT,height,edgeT),Position=center+off,Anchored=true,CanCollide=true,Material=Enum.Material.Neon,BrickColor=BrickColor.new("Really black"),Parent=model}
        p.Transparency = 0
        local tween = TweenService:Create(p, TweenInfo.new(1.05, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Transparency = 0.3})
        tween:Play()
    end

    hrp.CFrame = CFrame.new(center.X, floor.Position.Y + wallT/2 + 2, center.Z)
    JailedPlayers[player] = model
end

local function UnjailPlayerInternal(player)
    if JailedPlayers[player] then
        JailedPlayers[player]:Destroy()
        JailedPlayers[player] = nil
    end
end

-- SafeDo
local function SafeDo(target, func)
    if not target then return end
    if not IsPanelUser(target) then
        WindUI:Notify({Title = "Erro", Content = target.Name.." não usa o painel!", Duration = 3})
        return
    end
    pcall(function() func(target) end)
end

-- Commands table
local commands = {
    {Title="Verificar", Desc="Verifica pessoas com o painel (envia Nick_Hub🤣 se usar)", Global=true, Callback=function(target)
        if IsPanelUser(target) then
            SendChatMessage("Nick_Hub🤣")
            WindUI:Notify({Title="Verificar", Content=target.Name.." possui o painel.", Duration=3})
        else
            WindUI:Notify({Title="Verificar", Content=target.Name.." NÃO possui o painel.", Duration=3})
        end
    end},
    {Title="Bring", Desc="Teleporta o jogador até você", Callback=function(target)
        SafeDo(target,function(p)
            if p.Character and LocalPlayer.Character then
                local myHRP = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                local tHRP = p.Character:FindFirstChild("HumanoidRootPart")
                if myHRP and tHRP then tHRP.CFrame = myHRP.CFrame * CFrame.new(0,0,3) end
            end
        end)
    end},
    {Title="Freeze", Desc="Congela o jogador", Callback=function(target)
        SafeDo(target,function(p)
            if p.Character then
                for _,v in pairs(p.Character:GetDescendants()) do
                    if v:IsA("BasePart") then v.Anchored=true end
                end
            end
        end)
    end},
    {Title="Fling", Desc="Joga o jogador pra cima", Callback=function(target)
        SafeDo(target,function(p)
            local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if hrp then hrp.Velocity = Vector3.new(0,140,0) end
        end)
    end},
    {Title="Kick", Desc="Expulsa o jogador", Callback=function(target)
        SafeDo(target,function(p) p:Kick("Você foi expulso pelo Nick Hub!") end)
    end},
    {Title="Kill", Desc="Mata o jogador", Callback=function(target)
        SafeDo(target,function(p)
            if p.Character and p.Character:FindFirstChild("Humanoid") then p.Character.Humanoid.Health=0 end
        end)
    end},
    {Title="KillPlus",
    Desc="Mata com efeito foguete",
    Callback = function(target)
        SafeDo(target, function(p)
            if not p.Character then return end
            local hrp = p.Character:FindFirstChild("HumanoidRootPart")
            local humanoid = p.Character:FindFirstChild("Humanoid")
            if not hrp or not humanoid then return end

            -- impede colisão temporariamente
            for _, part in ipairs(p.Character:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.Anchored = false
                    part.CanCollide = false
                end
            end

            local steps = 50
            local stepHeight = 4
            local colors = {Color3.fromRGB(255,255,0), Color3.fromRGB(255,165,0), Color3.fromRGB(255,0,0)} -- amarelo-laranja-vermelho

            -- spawn de blocos enquanto sobe
            spawn(function()
                for i = 1, steps do
                    local block = Instance.new("Part")
                    block.Size = Vector3.new(2,2,2)
                    block.Anchored = true
                    block.CanCollide = false
                    block.Position = hrp.Position - Vector3.new(0, 2, 0)
                    block.BrickColor = BrickColor.new(colors[math.random(1,#colors)])
                    block.Material = Enum.Material.Neon
                    block.Parent = workspace

                    -- anima subir com o HRP
                    hrp.CFrame = hrp.CFrame + Vector3.new(0, stepHeight, 0)
                    wait(0.03)

                    -- destrói bloco depois de 3s
                    game:GetService("Debris"):AddItem(block, 3)
                end

                -- explode no topo
                local explosion = Instance.new("Explosion")
                explosion.Position = hrp.Position
                explosion.BlastRadius = 5
                explosion.BlastPressure = 500000
                explosion.Parent = workspace

                humanoid.Health = 0
            end)
        end)
    end},
    {Title="Jail", Desc="Prende o jogador no cubo", Callback=function(target)
        SafeDo(target,function(p) JailPlayerInternal(p) end)
    end},
    {Title="Unjail", Desc="Libera o jogador", Callback=function(target)
        SafeDo(target,function(p) UnjailPlayerInternal(p) end)
    end},
}

-- adiciona botões à UI
for _, cmd in ipairs(commands) do
    Section2:Button({
        Title = cmd.Title,
        Desc = cmd.Desc,
        Locked = false,
        Callback = function()
            if not SelectedPlayer and not cmd.Global then
                WindUI:Notify({Title="Erro", Content="Selecione um jogador primeiro!", Duration=3})
                return
            end
            -- executa comando
            cmd.Callback(SelectedPlayer)
            -- feedback full screen
            ShowCommandFeedback(cmd.Title, SelectedPlayer)
            -- nota no hub
            WindUI:Notify({Title="Comando", Content=("Você usou: %s%s"):format(cmd.Title, SelectedPlayer and (" em "..SelectedPlayer.Name) or ""), Duration=4})
        end
    })
end

-- Input de chat
local ChatMessage = ""
Section2:Input({
    Title = "Mensagem para enviar",
    Desc = "Digite a mensagem que deseja enviar (chat global)",
    Value = "",
    Placeholder = "Digite a mensagem...",
    InputIcon = "message-circle",
    Type = "Input",
    Callback = function(msg) ChatMessage = msg end
})
Section2:Button({
    Title = "Enviar Chat",
    Desc = "Envia a mensagem digitada no chat global",
    Locked = false,
    Callback = function()
        if not ChatMessage or ChatMessage == "" then
            WindUI:Notify({Title="Erro", Content="Digite uma mensagem primeiro!", Duration=3})
            return
        end
        SendChatMessage(ChatMessage)
        ShowCommandFeedback("Chat", LocalPlayer)
        WindUI:Notify({Title="Chat Enviado", Content="Mensagem enviada: "..ChatMessage, Duration=4})
    end
})

-- limpa jails ao sair
Players.PlayerRemoving:Connect(function(p)
    if JailedPlayers[p] then
        JailedPlayers[p]:Destroy()
        JailedPlayers[p] = nil
    end
end)
-- Aba Jumpscare
local TabJumpscare = Window:Section({
    Title = "Jumpscare",
    Icon = "eye",
    Opened = true
}):Tab({
    Title = "Funções",
    Icon = "hammer",
    Locked = false
}):Section({
    Title = "Comandos",
    Icon = "album",
    Opened = true
})

local SelectedPlayer = nil
local playerNames = {}
for _, p in pairs(Players:GetPlayers()) do table.insert(playerNames, p.Name) end

local PlayersDD = TabJumpscare:Dropdown({
    Title = "Jogadores",
    Values = playerNames,
    Value = playerNames[1],
    Callback = function(option) SelectedPlayer = Players:FindFirstChild(option) end
})

Players.PlayerAdded:Connect(function(p)
    table.insert(playerNames, p.Name)
    PlayersDD:Refresh(playerNames)
end)
Players.PlayerRemoving:Connect(function(p)
    for i,name in pairs(playerNames) do
        if name == p.Name then table.remove(playerNames, i); break end
    end
    PlayersDD:Refresh(playerNames)
end)

-- função helper de jumpscare
local function DoJumpscare(targetPlayer, imageId, soundId)
    if not targetPlayer or not targetPlayer.Character then return end
    local targetID = UserID[targetPlayer.Name] or 2
    if targetID ~= 1 then return end -- só pra você

    local playerGui = LocalPlayer:WaitForChild("PlayerGui")
    local gui = Instance.new("ScreenGui")
    gui.Name = "JumpscareGUI"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.Parent = playerGui

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1,0,1,0)
    frame.Position = UDim2.new(0,0,0,0)
    frame.BackgroundColor3 = Color3.new(0,0,0)
    frame.BackgroundTransparency = 0
    frame.Parent = gui

    local img = Instance.new("ImageLabel")
    img.Size = UDim2.new(1,0,1,0)
    img.Position = UDim2.new(0,0,0,0)
    img.BackgroundTransparency = 1
    img.Image = "rbxassetid://"..imageId
    img.ImageTransparency = 1
    img.Parent = frame

    -- Fade-in da imagem
    local tween = TweenService:Create(img, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {ImageTransparency=0})
    tween:Play()

    -- Cria o som no SoundService
    local sound = Instance.new("Sound")
    sound.SoundId = "rbxassetid://"..soundId
    sound.Volume = 1
    sound.Parent = game:GetService("SoundService")
    sound:Play()

    -- remove após 3 segundos
    delay(3, function()
        sound:Stop()
        gui:Destroy()
    end)
end

-- Comandos Jumpscare
local jumpscares = {
    {Title="Jumpscare Horror", Image=83151155749925},
    {Title="Jumpscare Tubers93", Image=101157503961844},
    {Title="Jumpscare Horror2", Image=94705048199812},
}

for _, js in ipairs(jumpscares) do
    TabJumpscare:Button({
        Title = js.Title,
        Desc = "Executa o jumpscare no player selecionado",
        Locked = false,
        Callback = function()
            if not SelectedPlayer then
                WindUI:Notify({Title="Erro", Content="Selecione um jogador primeiro!", Duration=3})
                return
            end
            DoJumpscare(SelectedPlayer, js.Image, 9118823107)
            WindUI:Notify({Title="Jumpscare", Content="Executado: "..js.Title.." em "..SelectedPlayer.Name, Duration=3})
        end
    })
end
-- pronto
WindUI:Notify({Title="NickHub", Content="Painel carregado (whitelist) — bem vindo, "..LocalPlayer.Name.."! | ID="..LocalID, Duration=4})
