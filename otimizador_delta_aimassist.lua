-- Otimizador de FPS v12 (nao altera texturas, materiais nem decals)
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local jogador = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.PararOtimizador then pcall(env.PararOtimizador) end

-- ===== Otimizacao =====
local ligado, vivo = false, true
local versao = 0
local originais, conexoes = {}, {}
local capAntigo, tecnologiaAntiga, gramaAntiga, qualidadeAntiga
local graficoStatus = "ainda não aplicado"
local cravar, cap, amostras = true, nil, {}
local economia, descansando = false, false
local capBase = 60
pcall(function() capBase = getfpscap() end)

local function mudar(obj, prop, valor)
    pcall(function()
        originais[obj] = originais[obj] or {}
        if originais[obj][prop] == nil then originais[obj][prop] = obj[prop] end
        obj[prop] = valor
    end)
end

-- Trail e Beam ficam ligados: muitos jogos de tiro usam os dois na linha do tiro
local function otimizarObjeto(o)
    if o:IsA("ParticleEmitter") or o:IsA("Smoke") or o:IsA("Fire")
        or o:IsA("Sparkles") or o:IsA("Clouds") or o:IsA("PostEffect") then
        if not o:IsA("ColorCorrectionEffect") then mudar(o, "Enabled", false) end
    elseif o:IsA("PointLight") or o:IsA("SpotLight") or o:IsA("SurfaceLight") then
        mudar(o, "Shadows", false)
    elseif o:IsA("Explosion") then
        mudar(o, "Visible", false)
    elseif o:IsA("BasePart") then
        mudar(o, "CastShadow", false)
    end
end

local function otimizar()
    ligado = true
    versao = versao + 1
    local minha = versao

    -- grafico do Roblox no minimo (1)
    local okQ = pcall(function()
        qualidadeAntiga = settings().Rendering.QualityLevel
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        assert(settings().Rendering.QualityLevel == Enum.QualityLevel.Level01)
    end)
    graficoStatus = okQ and "nível 1 (mínimo)" or "coloque no mínimo pelo menu"

    mudar(Lighting, "GlobalShadows", false)
    local terreno = workspace:FindFirstChildOfClass("Terrain")
    if terreno then
        mudar(terreno, "WaterReflectance", 0)
        mudar(terreno, "WaterWaveSize", 0)
        mudar(terreno, "WaterWaveSpeed", 0)
        pcall(function()
            gramaAntiga = gethiddenproperty(terreno, "Decoration")
            sethiddenproperty(terreno, "Decoration", false)
        end)
    end
    pcall(function()
        tecnologiaAntiga = gethiddenproperty(Lighting, "Technology")
        sethiddenproperty(Lighting, "Technology", Enum.Technology.Compatibility)
    end)
    capAntigo = capBase
    cap, amostras = nil, {}
    if pcall(function() setfpscap(economia and 30 or 240) end) then cap = 240 end

    task.spawn(function()
        for _, raiz in ipairs({workspace, Lighting}) do
            local comeco = os.clock()
            for _, o in ipairs(raiz:GetDescendants()) do
                if versao ~= minha then return end
                otimizarObjeto(o)
                if os.clock() - comeco > 0.003 then
                    task.wait()
                    comeco = os.clock()
                end
            end
        end
    end)
end

local function normalizar()
    if not ligado then return end
    ligado = false
    versao = versao + 1
    for obj, props in pairs(originais) do
        for prop, valor in pairs(props) do
            pcall(function() obj[prop] = valor end)
        end
    end
    originais = {}
    local terreno = workspace:FindFirstChildOfClass("Terrain")
    if qualidadeAntiga then pcall(function() settings().Rendering.QualityLevel = qualidadeAntiga end) end
    if gramaAntiga ~= nil then pcall(sethiddenproperty, terreno, "Decoration", gramaAntiga) end
    if tecnologiaAntiga ~= nil then pcall(sethiddenproperty, Lighting, "Technology", tecnologiaAntiga) end
    if capAntigo then pcall(function() setfpscap(economia and 30 or capAntigo) end) end
    capAntigo, tecnologiaAntiga, gramaAntiga, qualidadeAntiga = nil, nil, nil, nil
    graficoStatus = "normal"
    cap, amostras = nil, {}
end

for _, raiz in ipairs({workspace, Lighting}) do
    table.insert(conexoes, raiz.DescendantAdded:Connect(function(o)
        if ligado then otimizarObjeto(o) end
    end))
end

-- ===== Linha branca do seu tiro (armas que sao Tool) =====
local linhaAtiva = true
local vistas = setmetatable({}, {__mode = "k"})

local function linhaDoTiro(arma)
    if not (ligado and linhaAtiva) then return end
    local cabo = arma:FindFirstChild("Handle") or arma:FindFirstChildWhichIsA("BasePart", true)
    if not cabo then return end
    local camera = workspace.CurrentCamera
    local centro = camera.ViewportSize / 2
    local raio = camera:ViewportPointToRay(centro.X, centro.Y)
    local filtro = RaycastParams.new()
    filtro.FilterType = Enum.RaycastFilterType.Exclude
    filtro.FilterDescendantsInstances = {jogador.Character}
    local acerto = workspace:Raycast(raio.Origin, raio.Direction * 500, filtro)
    local fim = acerto and acerto.Position or (raio.Origin + raio.Direction * 500)
    local inicio = cabo.Position
    local distancia = (fim - inicio).Magnitude
    if distancia < 1 then return end

    local linha = Instance.new("Part")
    linha.Anchored, linha.CanCollide, linha.CanQuery, linha.CanTouch = true, false, false, false
    linha.CastShadow = false
    linha.Material = Enum.Material.Neon
    linha.Color = Color3.new(1, 1, 1)
    linha.Size = Vector3.new(0.08, 0.08, distancia)
    linha.CFrame = CFrame.lookAt((inicio + fim) / 2, fim)
    linha.Parent = camera
    Debris:AddItem(linha, 0.15)
end

local function vigiar(personagem)
    local function ver(o)
        if o:IsA("Tool") and not vistas[o] then
            vistas[o] = true
            table.insert(conexoes, o.Activated:Connect(function() linhaDoTiro(o) end))
        end
    end
    for _, o in ipairs(personagem:GetChildren()) do ver(o) end
    table.insert(conexoes, personagem.ChildAdded:Connect(ver))
end
if jogador.Character then vigiar(jogador.Character) end
table.insert(conexoes, jogador.CharacterAdded:Connect(vigiar))

-- ===== Visual =====
local AZUL = Color3.fromRGB(0, 120, 230)
local FUNDO = Color3.fromRGB(22, 23, 26)
local CINZA = Color3.fromRGB(44, 46, 51)
local BORDA = Color3.fromRGB(120, 125, 135)
local CLARO = Color3.fromRGB(240, 240, 240)

local function novo(classe, pai, props)
    local o = Instance.new(classe)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = pai
    return o
end

local function canto(o, r) novo("UICorner", o, {CornerRadius = UDim.new(0, r)}) end

local function texto(classe, pai, t, x, y, l, a, cor)
    local o = novo(classe, pai, {
        Text = t, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(l, a),
        BackgroundColor3 = cor or CINZA, BackgroundTransparency = 0.15,
        BorderSizePixel = 0, TextColor3 = CLARO, Font = Enum.Font.Merriweather,
        TextSize = 12, TextWrapped = true,
    })
    canto(o, 8)
    return o
end

local gui = novo("ScreenGui", nil, {Name = "Otimizador", ResetOnSpawn = false, DisplayOrder = 999})
local ok = pcall(function()
    gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
end)
if not ok or not gui.Parent then gui.Parent = jogador:WaitForChild("PlayerGui") end

local tela = workspace.CurrentCamera.ViewportSize
local janela = novo("Frame", gui, {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(452, 240), BackgroundColor3 = FUNDO,
    BackgroundTransparency = 0.2, Active = true,
})
canto(janela, 14)
novo("UIStroke", janela, {Color = BORDA, Thickness = 1.5})
novo("UIScale", janela, {Scale = math.min(1, tela.X / 480, tela.Y / 270)})

local barra = texto("TextLabel", janela, "  OTIMIZADOR", 8, 8, 408, 24)
barra.TextXAlignment = Enum.TextXAlignment.Left
local minimizar = texto("TextButton", janela, "–", 420, 8, 24, 24)

local quadrado = texto("TextButton", gui, "≡", 0, 0, 42, 42, FUNDO)
quadrado.Position = UDim2.new(0, 16, 0.45, 0)
quadrado.BackgroundTransparency = 0.45
quadrado.TextSize = 24
novo("UIStroke", quadrado, {Color = BORDA, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})

local function pagina()
    return novo("Frame", janela, {
        Position = UDim2.fromOffset(108, 42), Size = UDim2.fromOffset(336, 190),
        BackgroundTransparency = 1,
    })
end
local pOtimizar, pStatus = pagina(), pagina()
pStatus.Visible = false

local aba1 = texto("TextButton", janela, "Otimizar", 8, 42, 92, 24, AZUL)
local aba2 = texto("TextButton", janela, "Status", 8, 72, 92, 24)

local pExtras = pagina()
pExtras.Visible = false
local aba3 = texto("TextButton", janela, "Extras", 8, 102, 92, 24)

local abas = {{aba1, pOtimizar}, {aba2, pStatus}, {aba3, pExtras}}

local principal = texto("TextButton", pOtimizar, "OTIMIZAR", 0, 0, 336, 40, AZUL)
principal.TextSize = 16
local aviso = texto("TextLabel", pOtimizar, "Um toque ativa tudo", 0, 44, 336, 26)
local botaoLinha = texto("TextButton", pOtimizar, "Linha do tiro: ON", 0, 70, 165, 26, AZUL)
local botaoCravar = texto("TextButton", pOtimizar, "Travar FPS: ON", 171, 70, 165, 26, AZUL)
local botaoExtremo = texto("TextButton", pOtimizar, "Modo extremo: OFF", 0, 102, 165, 26)
local botaoBugs = texto("TextButton", pOtimizar, "Correção de bugs", 171, 102, 165, 26)
local botaoServidor = texto("TextButton", pOtimizar, "Trocar de servidor", 0, 134, 165, 26)
local fechar = texto("TextButton", pOtimizar, "Fechar script", 171, 134, 165, 26)

local function alternarLinha()
    linhaAtiva = not linhaAtiva
    botaoLinha.Text = "Linha do tiro: " .. (linhaAtiva and "ON" or "OFF")
    botaoLinha.BackgroundColor3 = linhaAtiva and AZUL or CINZA
end
botaoLinha.Activated:Connect(alternarLinha)

local function alternarCravar()
    cravar = not cravar
    botaoCravar.Text = "Travar FPS: " .. (cravar and "ON" or "OFF")
    botaoCravar.BackgroundColor3 = cravar and AZUL or CINZA
    amostras = {}
    if ligado and cap then
        cap = 240
        pcall(function() setfpscap(economia and 30 or cap) end)
    end
end
botaoCravar.Activated:Connect(alternarCravar)

-- esconde acessorios dos OUTROS jogadores (so na sua tela)
local extremo = false
local function acessorios(esconder)
    for _, outro in ipairs(Players:GetPlayers()) do
        if outro ~= jogador and outro.Character then
            for _, item in ipairs(outro.Character:GetChildren()) do
                if item:IsA("Accessory") then
                    for _, peca in ipairs(item:GetDescendants()) do
                        if peca:IsA("BasePart") then
                            peca.LocalTransparencyModifier = esconder and 1 or 0
                        end
                    end
                end
            end
        end
    end
end

local function alternarExtremo()
    extremo = not extremo
    botaoExtremo.Text = "Modo extremo: " .. (extremo and "ON" or "OFF")
    botaoExtremo.BackgroundColor3 = extremo and AZUL or CINZA
    aviso.Text = extremo and "Extremo esconde acessórios dos outros" or "Acessórios visíveis"
    acessorios(extremo and ligado)
end
botaoExtremo.Activated:Connect(alternarExtremo)

-- ===== Grafico de FPS =====
local L, A, PONTOS = 336, 66, 30
local grafico = novo("Frame", pStatus, {
    Size = UDim2.fromOffset(L, A), BackgroundColor3 = CINZA,
    BackgroundTransparency = 0.3, BorderSizePixel = 0, ClipsDescendants = true,
})
canto(grafico, 8)
local meta = novo("Frame", grafico, {
    Size = UDim2.fromOffset(L, 1), BackgroundColor3 = Color3.fromRGB(230, 180, 50),
    BorderSizePixel = 0,
})
local rotulo = texto("TextLabel", grafico, "", 4, 2, 150, 16)
rotulo.BackgroundTransparency = 1
rotulo.TextSize = 11
rotulo.TextXAlignment = Enum.TextXAlignment.Left

local segmentos = {}
for i = 1, PONTOS - 1 do
    segmentos[i] = novo("Frame", grafico, {
        AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, Visible = false,
    })
end

local curva = {}
local function desenhar()
    local teto = 60
    for _, p in ipairs(curva) do teto = math.max(teto, p.fps) end
    local function ponto(i)
        return Vector2.new((i - 1) * L / (PONTOS - 1), A - 4 - (curva[i].fps / teto) * (A - 20))
    end
    meta.Position = UDim2.fromOffset(0, A - 4 - (35 / teto) * (A - 20))
    rotulo.Text = "máx " .. teto .. "  |  linha amarela = 35"
    for i, s in ipairs(segmentos) do
        if curva[i + 1] then
            local a, b = ponto(i), ponto(i + 1)
            local d = b - a
            s.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
            s.Size = UDim2.fromOffset(d.Magnitude + 1, 2)
            s.Rotation = math.deg(math.atan2(d.Y, d.X))
            s.BackgroundColor3 = curva[i + 1].otimizado and AZUL or CLARO
            s.Visible = true
        else
            s.Visible = false
        end
    end
end

local painel = texto("TextLabel", pStatus, "Medindo...", 0, 70, 336, 120)
painel.TextSize = 11

-- ===== Medicao real =====
local normais, depois = {}, {}
local antes
local espera, medindo = 3, false
local recentes, melhor = {}, 0
local segundos = 0
local ultimoFps, ultimoPing
local desempenho = "medindo..."

local function guardar(lista, v, limite)
    table.insert(lista, v)
    if #lista > limite then table.remove(lista, 1) end
end

local function media(lista)
    if #lista == 0 then return nil end
    local soma = 0
    for _, v in ipairs(lista) do soma = soma + v end
    return math.floor(soma / #lista + 0.5)
end

local function ativar()
    medindo = false
    antes = media(normais)
    depois, espera = {}, 3
    recentes, melhor = {}, 0
    otimizar()
    if extremo then acessorios(true) end
    principal.Text = "DESATIVAR"
    principal.BackgroundColor3 = CINZA
    aviso.Text = "Otimizado! Compare na aba Status"
end

local function alternarPrincipal()
    if ligado then
        normalizar()
        acessorios(false)
        recentes, melhor = {}, 0
        antes, normais, depois, espera = nil, {}, {}, 3
        principal.Text = "OTIMIZAR"
        principal.BackgroundColor3 = AZUL
        aviso.Text = "Voltou ao normal"
    elseif economia then
        aviso.Text = "Desligue a economia de bateria para medir"
    elseif not medindo then
        if #normais >= 5 then
            ativar()
        else
            medindo = true
            principal.Text = "MEDINDO..."
            aviso.Text = "Medindo o FPS de antes, aguarde"
        end
    end
end
principal.Activated:Connect(alternarPrincipal)

local quadros, tempo = 0, 0
table.insert(conexoes, RunService.RenderStepped:Connect(function(dt)
    quadros = quadros + 1
    tempo = tempo + dt
    if tempo < 1 then return end
    local fps = math.floor(quadros / tempo + 0.5)
    quadros, tempo = 0, 0

    ultimoFps = fps
    guardar(curva, {fps = fps, otimizado = ligado}, PONTOS)
    if economia or descansando then
        espera = 3
    elseif espera > 0 then
        espera = espera - 1
    elseif ligado then
        guardar(depois, fps, 30)
    else
        guardar(normais, fps, 5)
    end
    if medindo and #normais >= 5 then ativar() end
    if pStatus.Visible and janela.Visible then desenhar() end

    -- a cada 10 s trava num FPS que o celular consegue manter
    if ligado and cravar and cap and espera == 0 and not economia then
        table.insert(amostras, fps)
        if #amostras >= 10 then
            local m = media(amostras)
            table.sort(amostras)
            if cap < 240 and m >= cap - 2 then
                cap = math.min(cap + 10, 240)
            else
                cap = math.max(amostras[8], antes or 30)
            end
            pcall(function() setfpscap(cap) end)
            amostras = {}
        end
    end

    if extremo and ligado and segundos % 3 == 0 then acessorios(true) end

    -- o Roblox nao informa a temperatura; isto so compara o FPS
    if economia or descansando then recentes = {} else guardar(recentes, fps, 15) end
    if #recentes == 15 then
        local atual = media(recentes)
        melhor = math.max(melhor, atual)
        if atual < melhor * 0.75 then
            desempenho = "caiu (calor ou mapa pesado)"
        else
            desempenho = "estável"
        end
    end

    -- libera memoria de objetos que o jogo ja apagou
    segundos = segundos + 1
    if segundos >= 30 then
        segundos = 0
        for obj in pairs(originais) do
            if obj ~= Lighting and obj.Parent == nil then originais[obj] = nil end
        end
    end

    local ping, memoria = "--", "--"
    pcall(function()
        ultimoPing = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
        ping = ultimoPing .. " ms"
    end)
    pcall(function() memoria = math.floor(Stats:GetTotalMemoryUsageMb()) .. " MB" end)

    local d = media(depois)
    local ganho = "--"
    if antes and d then
        local dif = d - antes
        if dif >= 4 then
            ganho = "+" .. dif .. " FPS"
        elseif dif > 0 then
            ganho = "+" .. dif .. " FPS (abaixo da meta de 4)"
        else
            ganho = "sem ganho neste jogo"
        end
    end
    local trava = "OFF"
    if economia then
        trava = "economia (30)"
    elseif ligado and cravar then
        trava = not cap and "não disponível" or (cap >= 240 and "medindo..." or (cap .. " FPS"))
    end
    barra.Text = "  OTIMIZADOR  |  FPS: " .. fps
    painel.Text = table.concat({
        "FPS agora: " .. fps,
        "Antes: " .. tostring(antes or media(normais) or "--") .. "   Depois: " .. tostring(d or "--"),
        "Diferença: " .. ganho,
        "Gráfico: " .. graficoStatus,
        "Trava: " .. trava,
        "Desempenho: " .. desempenho,
        "Ping: " .. ping .. "   Memória: " .. memoria,
    }, "\n")
end))

-- ===== Correcao de bugs (so o que um script consegue no seu celular) =====
botaoBugs.Activated:Connect(function()
    -- camera presa em algo que ja sumiu
    pcall(function()
        local camera = workspace.CurrentCamera
        local assunto = camera.CameraSubject
        local humano = jogador.Character and jogador.Character:FindFirstChildOfClass("Humanoid")
        if humano and (not assunto or not assunto.Parent) then camera.CameraSubject = humano end
    end)
    -- reaplica a otimizacao caso o jogo tenha desfeito algo
    if ligado then
        normalizar()
        otimizar()
        depois, espera, recentes, melhor = {}, 3, {}, 0
    end
    acessorios(extremo and ligado)
    janela.Position = UDim2.fromScale(0.5, 0.5)
    aviso.Text = "Correção feita: câmera, otimização e menu"
end)

local pedido = 0
botaoServidor.Activated:Connect(function()
    if os.clock() - pedido > 4 then
        pedido = os.clock()
        aviso.Text = "Toque de novo para sair deste servidor"
        return
    end
    aviso.Text = "Trocando de servidor..."
    local certo = pcall(function()
        game:GetService("TeleportService"):Teleport(game.PlaceId, jogador)
    end)
    if not certo then aviso.Text = "Não deu. Saia e entre no jogo" end
end)

-- ===== Extras =====
local botaoEconomia = texto("TextButton", pExtras, "Economia bateria: OFF", 0, 0, 165, 26)
local botaoDescanso = texto("TextButton", pExtras, "Modo descanso", 171, 0, 165, 26)
local botaoDiagnostico = texto("TextButton", pExtras, "Diagnóstico", 0, 32, 165, 26)
local botaoSalvar = texto("TextButton", pExtras, "Salvar preferências", 171, 32, 165, 26)
local relatorio = texto("TextLabel", pExtras, "Toque em Diagnóstico para ver dicas", 0, 66, 336, 122)

local function alternarEconomia()
    local novoValor = not economia
    local certo = pcall(function()
        setfpscap(novoValor and 30 or (ligado and 240 or capBase))
    end)
    if not certo then
        relatorio.Text = "Seu executor não permite limitar o FPS"
        return
    end
    economia, medindo, amostras = novoValor, false, {}
    if ligado and cap then cap = 240 end
    if not ligado then principal.Text = "OTIMIZAR" end
    botaoEconomia.Text = "Economia bateria: " .. (economia and "ON" or "OFF")
    botaoEconomia.BackgroundColor3 = economia and AZUL or CINZA
    relatorio.Text = economia and "FPS limitado a 30: gasta menos e esquenta menos" or "Limite de economia desligado"
end
botaoEconomia.Activated:Connect(alternarEconomia)

-- tela preta para deixar o jogo parado gastando menos
local descanso = texto("TextButton", gui, "Modo descanso\nToque para voltar", 0, 0, 0, 0, FUNDO)
descanso.Size = UDim2.new(1, 0, 1, 200)
descanso.Position = UDim2.fromOffset(0, -100)
descanso.BackgroundTransparency = 0
descanso.ZIndex = 50
descanso.Visible = false

local function descansar(ativo)
    local certo = pcall(function() RunService:Set3dRenderingEnabled(not ativo) end)
    if not certo then
        relatorio.Text = "Modo descanso não disponível aqui"
        return
    end
    descansando = ativo
    descanso.Visible = ativo
end
botaoDescanso.Activated:Connect(function() descansar(true) end)
descanso.Activated:Connect(function() descansar(false) end)

botaoDiagnostico.Activated:Connect(function()
    local linhas = {}
    if economia then
        table.insert(linhas, "• FPS limitado pela economia de bateria")
    elseif ultimoFps and ultimoFps < 30 then
        table.insert(linhas, "• FPS baixo: ative OTIMIZAR e Modo extremo")
    elseif ultimoFps then
        table.insert(linhas, "• FPS bom agora: " .. ultimoFps)
    end
    if ultimoPing and ultimoPing > 150 then
        table.insert(linhas, "• Ping alto: é a internet ou o servidor")
    elseif ultimoPing then
        table.insert(linhas, "• Ping normal: " .. ultimoPing .. " ms")
    end
    table.insert(linhas, "• Jogadores no servidor: " .. #Players:GetPlayers())
    if desempenho:find("caiu") then
        table.insert(linhas, "• FPS caiu: deixe o celular esfriar")
    end
    table.insert(linhas, "• Feche outros apps abertos")
    relatorio.Text = table.concat(linhas, "\n")
end)

local ARQUIVO = "otimizador_config.json"
local HttpService = game:GetService("HttpService")
botaoSalvar.Activated:Connect(function()
    local certo = pcall(function()
        writefile(ARQUIVO, HttpService:JSONEncode({
            linha = linhaAtiva, cravar = cravar, extremo = extremo, economia = economia,
        }))
    end)
    relatorio.Text = certo and "Preferências salvas" or "Seu executor não permite salvar"
end)

pcall(function()
    if not isfile(ARQUIVO) then return end
    local c = HttpService:JSONDecode(readfile(ARQUIVO))
    if c.linha == false then alternarLinha() end
    if c.cravar == false then alternarCravar() end
    if c.extremo == true then alternarExtremo() end
    if c.economia == true then alternarEconomia() end
end)

-- ===== Automatico: jogo, veiculos, enfeites e camera =====
local nivel, nivelAtual = 0, 0   -- nivel extra escolhido / em uso
local emergencia, baixos = false, 0
local temVeiculo, nomeJogo = false, "jogo atual"
local escondidas, vfxExtra = {}, {}
local passada = 0
local TAMANHO = {4, 8, 12}

task.spawn(function()
    pcall(function()
        nomeJogo = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name
    end)
end)

-- so enfeite: pequeno, parado, sem colisao e sem interacao. Nada e apagado
local function esconder(o)
    if nivelAtual == 0 then return end
    pcall(function()
        if nivelAtual >= 3 and (o:IsA("Trail") or o:IsA("Beam")) and o.Enabled then
            vfxExtra[o] = true
            o.Enabled = false
        elseif o:IsA("BasePart") and not o:IsA("Terrain") and o.Anchored and not o.CanCollide
            and o.Transparency < 1 then
            local t = o.Size
            if math.max(t.X, t.Y, t.Z) >= TAMANHO[nivelAtual] then return end
            if o:FindFirstChildOfClass("ClickDetector") or o:FindFirstChildOfClass("ProximityPrompt")
                or o:FindFirstChildOfClass("TouchTransmitter") then return end
            local modelo = o:FindFirstAncestorOfClass("Model")
            if modelo and modelo:FindFirstChildOfClass("Humanoid") then return end
            if o:FindFirstAncestorOfClass("Tool") then return end
            if escondidas[o] == nil then
                escondidas[o] = o.LocalTransparencyModifier
            end
            o.LocalTransparencyModifier = 1
        end
    end)
end

local function aplicarNivel(novoNivel)
    if novoNivel == nivelAtual then return end
    nivelAtual = novoNivel
    passada = passada + 1
    local minha = passada
    for o, valorOriginal in pairs(escondidas) do
        pcall(function() o.LocalTransparencyModifier = valorOriginal end)
    end
    for o in pairs(vfxExtra) do pcall(function() o.Enabled = true end) end
    escondidas, vfxExtra = {}, {}
    if not extremo then acessorios(false) end
    if novoNivel == 0 then return end
    task.spawn(function()
        local comeco = os.clock()
        for _, o in ipairs(workspace:GetDescendants()) do
            if passada ~= minha then return end
            esconder(o)
            if os.clock() - comeco > 0.003 then
                task.wait()
                comeco = os.clock()
            end
        end
    end)
end

table.insert(conexoes, workspace.DescendantAdded:Connect(esconder))

task.spawn(function()
    local procurar = 0
    while vivo do
        if procurar <= 0 then
            temVeiculo = workspace:FindFirstChildWhichIsA("VehicleSeat", true) ~= nil
            procurar = 15
        end
        procurar = procurar - 1

        local humano = jogador.Character and jogador.Character:FindFirstChildOfClass("Humanoid")
        local noCarro = humano and humano.SeatPart and humano.SeatPart:IsA("VehicleSeat")

        if ligado and not economia and not descansando and ultimoFps and ultimoFps < 18 then
            baixos = baixos + 1
        else
            baixos = 0
        end
        if baixos >= 4 then emergencia = true end
        if not ligado then emergencia = false end

        local alvoNivel = 0
        if ligado then
            alvoNivel = nivel
            if temVeiculo or noCarro then alvoNivel = math.max(alvoNivel, 1) end
            if emergencia then alvoNivel = math.max(alvoNivel, 2) end
        end
        aplicarNivel(alvoNivel)
        if nivelAtual >= 2 and procurar % 3 == 0 then acessorios(true) end
        task.wait(1)
    end
end)

-- tira o balanco de camera feito por CameraOffset
pcall(function()
    RunService:BindToRenderStep("OtimizadorCamera", Enum.RenderPriority.Camera.Value - 1, function()
        if not ligado then return end
        local humano = jogador.Character and jogador.Character:FindFirstChildOfClass("Humanoid")
        if humano and humano.CameraOffset ~= Vector3.zero then humano.CameraOffset = Vector3.zero end
    end)
end)

-- ===== Terminal =====
local pTerminal = pagina()
pTerminal.Visible = false
local aba4 = texto("TextButton", janela, "Terminal", 8, 132, 92, 24)
table.insert(abas, {aba4, pTerminal})
-- ===== Mira: FOV ajustavel, trava de alvo e disparo pela Tool equipada =====
local pDemo = pagina()
pDemo.Visible = false
local aba5 = texto("TextButton", janela, "Mira", 8, 162, 92, 24)
table.insert(abas, {aba5, pDemo})

texto("TextLabel", pDemo, "AIM ASSIST  |  trava dentro do FOV", 0, 0, 336, 26, FUNDO)

local miraAtiva, tiroAtivo, mostrarFov = false, false, true
local alvoAtual = nil
local proximoTiro = 0
local intervaloTiro = 0.12
local suavidade = 0.28
local raioFov = 80

local circulo = novo("Frame", gui, {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(raioFov * 2, raioFov * 2), BackgroundTransparency = 1,
    Visible = true, ZIndex = 20,
})
novo("UICorner", circulo, {CornerRadius = UDim.new(1, 0)})
novo("UIStroke", circulo, {Color = Color3.new(1, 1, 1), Thickness = 1.5})

local function botaoMira(nome, y, estado, callback)
    local b = texto("TextButton", pDemo, nome .. ": " .. (estado and "ON" or "OFF"), 0, y, 336, 24,
        estado and AZUL or CINZA)
    b.Activated:Connect(function()
        estado = not estado
        b.Text = nome .. ": " .. (estado and "ON" or "OFF")
        b.BackgroundColor3 = estado and AZUL or CINZA
        callback(estado)
    end)
    return b
end

botaoMira("Aimbot / trava", 32, false, function(v)
    miraAtiva = v
    if not v then alvoAtual = nil end
end)
botaoMira("Atirar ao travar", 62, false, function(v) tiroAtivo = v end)
botaoMira("Mostrar FOV", 92, true, function(v)
    mostrarFov = v
    circulo.Visible = v
end)

local menos = texto("TextButton", pDemo, "FOV −", 0, 122, 100, 24)
local valorFov = texto("TextLabel", pDemo, "FOV: " .. raioFov, 106, 122, 124, 24, FUNDO)
local mais = texto("TextButton", pDemo, "FOV +", 236, 122, 100, 24)
local function mudarFov(passo)
    raioFov = math.clamp(raioFov + passo, 30, 300)
    circulo.Size = UDim2.fromOffset(raioFov * 2, raioFov * 2)
    valorFov.Text = "FOV: " .. raioFov
end
menos.Activated:Connect(function() mudarFov(-10) end)
mais.Activated:Connect(function() mudarFov(10) end)

local function parteAlvo(plr)
    local char = plr and plr.Character
    if not char then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return nil end
    return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
end

local function aliado(plr)
    if plr == jogador then return true end
    if jogador.Team ~= nil and plr.Team ~= nil and jogador.Team == plr.Team then return true end
    return false
end

local function visivel(parte, char)
    local camera = workspace.CurrentCamera
    if not camera or not parte then return false end
    local origem = camera.CFrame.Position
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {jogador.Character, camera}
    local hit = workspace:Raycast(origem, parte.Position - origem, params)
    return hit == nil or hit.Instance:IsDescendantOf(char)
end

local function escolherAlvo()
    local camera = workspace.CurrentCamera
    if not camera then return nil end
    local centro = camera.ViewportSize / 2
    local melhor, menor = nil, raioFov
    -- Mantem o alvo atual enquanto ele continuar dentro de uma margem maior:
    -- isso evita ficar alternando entre jogadores muito proximos.
    if alvoAtual and not aliado(alvoAtual) then
        local p = parteAlvo(alvoAtual)
        if p then
            local v, dentro = camera:WorldToViewportPoint(p.Position)
            local d = (Vector2.new(v.X, v.Y) - centro).Magnitude
            if dentro and d <= raioFov * 1.25 and visivel(p, alvoAtual.Character) then
                return alvoAtual
            end
        end
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if not aliado(plr) then
            local p = parteAlvo(plr)
            if p then
                local v, dentro = camera:WorldToViewportPoint(p.Position)
                if dentro then
                    local d = (Vector2.new(v.X, v.Y) - centro).Magnitude
                    if d <= menor and visivel(p, plr.Character) then
                        melhor, menor = plr, d
                    end
                end
            end
        end
    end
    return melhor
end

local function ferramentaEquipada()
    local char = jogador.Character
    if not char then return nil end
    for _, item in ipairs(char:GetChildren()) do
        if item:IsA("Tool") then return item end
    end
    return nil
end

-- Executa depois da camera padrao do Roblox, para a trava nao ser sobrescrita no mesmo frame.
pcall(function()
    RunService:BindToRenderStep("OtimizadorAimAssist", Enum.RenderPriority.Camera.Value + 1, function(dt)
        local camera = workspace.CurrentCamera
        if not camera then return end
        local centro = camera.ViewportSize / 2
        circulo.Position = UDim2.fromOffset(centro.X, centro.Y)
        circulo.Visible = mostrarFov

        if not miraAtiva then
            alvoAtual = nil
            return
        end

        alvoAtual = escolherAlvo()
        local parte = parteAlvo(alvoAtual)
        if not parte then return end

        local destino = CFrame.lookAt(camera.CFrame.Position, parte.Position)
        local alpha = 1 - math.pow(1 - suavidade, math.clamp(dt * 60, 0.1, 3))
        camera.CFrame = camera.CFrame:Lerp(destino, alpha)

        if tiroAtivo and os.clock() >= proximoTiro then
            local arma = ferramentaEquipada()
            if arma then
                proximoTiro = os.clock() + intervaloTiro
                pcall(function() arma:Activate() end)
            end
        end
    end)
end)

for _, par in ipairs(abas) do
    par[1].Activated:Connect(function()
        for _, outro in ipairs(abas) do
            local atual = outro == par
            outro[2].Visible = atual
            outro[1].BackgroundColor3 = atual and AZUL or CINZA
        end
    end)
end

local saida = texto("TextLabel", pTerminal, "Digite /ajuda", 0, 0, 336, 154, FUNDO)
saida.Font = Enum.Font.Code
saida.TextXAlignment = Enum.TextXAlignment.Left
saida.TextYAlignment = Enum.TextYAlignment.Top
local entrada = texto("TextBox", pTerminal, "", 0, 160, 336, 28)
entrada.PlaceholderText = "/aplica"
entrada.ClearTextOnFocus = false
entrada.Font = Enum.Font.Code

local function comando(linha)
    local nome, valor = linha:lower():match("^%s*(/%a+)%s*(%d*)")
    if nome == "/aplica" then
        if economia then alternarEconomia() end
        if not cravar then alternarCravar() end
        if not ligado then ativar() end
        return "Aplicado: otimização e trava de FPS ligadas"
    elseif nome == "/configurar" then
        local n = tonumber(valor)
        if n and n <= 3 then nivel = n end
        local barrinha = string.rep("#", nivel) .. string.rep("-", 3 - nivel)
        return "Redução extra [" .. barrinha .. "] " .. nivel .. "/3\n"
            .. "Use /configurar 0, 1, 2 ou 3\n"
            .. "1: tira enfeites pequenos\n2: + acessórios dos outros\n3: + rastros e feixes"
            .. (ligado and "" or "\n(vale depois de OTIMIZAR)")
    elseif nome == "/normal" then
        nivel, emergencia = 0, false
        if ligado then alternarPrincipal() end
        return "Tudo voltou ao normal"
    elseif nome == "/jogo" then
        return nomeJogo .. "\nVeículos: " .. (temVeiculo and "sim" or "não")
            .. "\nRedução em uso: " .. nivelAtual .. "/3"
    end
    return "/aplica  /configurar  /jogo  /normal"
end

entrada.FocusLost:Connect(function(enter)
    if entrada.Text == "" then return end
    saida.Text = "> " .. entrada.Text .. "\n" .. comando(entrada.Text)
    entrada.Text = ""
end)

-- ===== Arrastar =====
local toque, alvo, inicio, posInicial
local moveu = false

local function arrastavel(alca, movido)
    table.insert(conexoes, alca.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
            toque, alvo, inicio, posInicial, moveu = i, movido, i.Position, movido.Position, false
        end
    end))
end
arrastavel(janela, janela)
arrastavel(barra, janela)
arrastavel(quadrado, quadrado)

table.insert(conexoes, UserInputService.InputChanged:Connect(function(i)
    if toque and (i == toque or i.UserInputType == Enum.UserInputType.MouseMovement) then
        local d = i.Position - inicio
        if d.Magnitude > 8 then moveu = true end
        alvo.Position = UDim2.new(posInicial.X.Scale, posInicial.X.Offset + d.X,
            posInicial.Y.Scale, posInicial.Y.Offset + d.Y)
    end
end))
table.insert(conexoes, UserInputService.InputEnded:Connect(function(i)
    if toque and (i == toque or i.UserInputType == Enum.UserInputType.MouseButton1) then
        toque = nil
        local meio = alvo.AbsolutePosition + alvo.AbsoluteSize / 2
        local limite = gui.AbsoluteSize
        if meio.X < 0 or meio.Y < 0 or meio.X > limite.X or meio.Y > limite.Y then
            alvo.Position = posInicial
        end
    end
end))

quadrado.Activated:Connect(function()
    if not moveu then janela.Visible = not janela.Visible end
    moveu = false
end)
minimizar.Activated:Connect(function() janela.Visible = false end)

env.PararOtimizador = function()
    if not vivo then return end
    vivo = false
    aplicarNivel(0)
    pcall(function() RunService:UnbindFromRenderStep("OtimizadorCamera") end)
    pcall(function() RunService:UnbindFromRenderStep("OtimizadorAimAssist") end)
    if descansando then descansar(false) end
    economia = false
    normalizar()
    pcall(function() setfpscap(capBase) end)
    pcall(acessorios, false)
    for _, c in ipairs(conexoes) do c:Disconnect() end
    gui:Destroy()
end
fechar.Activated:Connect(env.PararOtimizador)
