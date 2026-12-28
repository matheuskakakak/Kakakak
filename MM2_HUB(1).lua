-- MM2 HUB | Farm, Murderer, Sheriff e ESP para Murder Mystery 2
-- Visual inspirado no TinyHub (laranja + escuro)
-- Créditos: kikobots | Discord: https://discord.gg/hC9sUpvfB
-- Funciona como LocalScript ou via loadstring(game:HttpGet("LINK_RAW"))()

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")

local meuJogador = Players.LocalPlayer
local playerGui = meuJogador:WaitForChild("PlayerGui")

------------------------------------------------------------
-- CONFIG
------------------------------------------------------------
local NOME_HUB = "MM2 HUB"
local DEV = "kikobots"
local DISCORD = "https://discord.gg/hC9sUpvfB"
local LARG, ALT = 480, 300

local ACENTO = Color3.fromRGB(255, 140, 20)
local ACENTO_ESC = Color3.fromRGB(90, 46, 8)
local FUNDO = Color3.fromRGB(16, 18, 22)
local LINHA_BG = Color3.fromRGB(26, 29, 35)
local BORDA = Color3.fromRGB(52, 48, 42)
local TRILHO_OFF = Color3.fromRGB(44, 44, 48)
local TEXTO = Color3.fromRGB(240, 240, 242)
local MUTE = Color3.fromRGB(150, 150, 158)
local COR_MURDERER = Color3.fromRGB(230, 40, 50)
local COR_SHERIFF = Color3.fromRGB(60, 150, 255)

-- fecha a versão anterior se rodar duas vezes
local ambiente = (getgenv and getgenv()) or _G
if ambiente.MM2_HUB_UNLOAD then pcall(ambiente.MM2_HUB_UNLOAD) end

------------------------------------------------------------
-- BASE
------------------------------------------------------------
local ativo = true
local ligacoes, aoDescarregar = {}, {}
local function conectar(sinal, fn)
	local c = sinal:Connect(fn)
	table.insert(ligacoes, c)
	return c
end

local function arredondar(obj, raio)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, raio)
	c.Parent = obj
end
local function borda(obj, cor, transp, esp)
	local s = Instance.new("UIStroke")
	s.Color = cor
	s.Thickness = esp or 1
	s.Transparency = transp or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = obj
	return s
end
local function texto(pai, txt, tam, cor, bold, centro)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, 0, 1, 0)
	t.Text = txt
	t.TextSize = tam
	t.TextColor3 = cor
	t.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	t.TextXAlignment = centro and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
	t.Parent = pai
	return t
end

local bloqueioArrasto = false
local function arrastar(alca, alvo, aoTocar)
	alca.Active = true
	local arrastando, inicio, posInicial, moveu = false, nil, nil, false
	alca.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			arrastando, moveu = true, false
			inicio = input.Position
			posInicial = alvo.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					arrastando = false
					if not moveu and aoTocar then aoTocar() end
				end
			end)
		end
	end)
	conectar(UserInputService.InputChanged, function(input)
		if arrastando and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - inicio
			if d.Magnitude > 6 then moveu = true end
			if moveu and not bloqueioArrasto then
				alvo.Position = UDim2.new(
					posInicial.X.Scale, posInicial.X.Offset + d.X,
					posInicial.Y.Scale, posInicial.Y.Offset + d.Y
				)
			end
		end
	end)
end

local function copiarTexto(t)
	local c = setclipboard or toclipboard
	if c then pcall(c, t) return true end
	return false
end

local gui = Instance.new("ScreenGui")
gui.Name = "MM2_HUB"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = (gethui and gethui()) or playerGui

local overlay = Instance.new("ScreenGui")
overlay.Name = "MM2_HUB_OVERLAY"
overlay.ResetOnSpawn = false
overlay.IgnoreGuiInset = true
overlay.DisplayOrder = 0
overlay.Parent = (gethui and gethui()) or playerGui

local function descarregar()
	ativo = false
	for _, c in ipairs(ligacoes) do pcall(function() c:Disconnect() end) end
	pcall(function() RunService:UnbindFromRenderStep("MM2_HUB_LOOP") end)
	for _, f in ipairs(aoDescarregar) do pcall(f) end
	pcall(function() gui:Destroy() end)
	pcall(function() overlay:Destroy() end)
end
ambiente.MM2_HUB_UNLOAD = descarregar

------------------------------------------------------------
-- NOME DO JOGO (igual ao "TinyHub - [ícone] Nome do jogo")
------------------------------------------------------------
local nomeJogo = "Murder Mystery 2"
pcall(function()
	local info = MarketplaceService:GetProductInfo(game.PlaceId)
	if info and info.Name then nomeJogo = info.Name end
end)

------------------------------------------------------------
-- JANELA
------------------------------------------------------------
local janela = Instance.new("Frame")
janela.AnchorPoint = Vector2.new(0.5, 0.5)
janela.Position = UDim2.fromScale(0.5, 0.5)
janela.Size = UDim2.fromOffset(LARG, ALT)
janela.BackgroundColor3 = FUNDO
janela.BackgroundTransparency = 0.05
janela.BorderSizePixel = 0
janela.Parent = gui
arredondar(janela, 12)
borda(janela, ACENTO, 0.35, 1.5)
arrastar(janela, janela)

local escalaUI = Instance.new("UIScale")
escalaUI.Parent = janela
local function ajustarEscala()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(800, 400)
	escalaUI.Scale = math.clamp(math.min((vp.X - 20) / LARG, (vp.Y - 20) / ALT), 0.45, 1)
end
ajustarEscala()
if workspace.CurrentCamera then
	conectar(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), ajustarEscala)
end

local barra = Instance.new("Frame")
barra.Size = UDim2.new(1, 0, 0, 40)
barra.BackgroundTransparency = 1
barra.Parent = janela
arrastar(barra, janela)

local logo = Instance.new("Frame")
logo.Size = UDim2.fromOffset(28, 28)
logo.Position = UDim2.fromOffset(8, 6)
logo.BackgroundColor3 = ACENTO
logo.BorderSizePixel = 0
logo.Parent = barra
arredondar(logo, 14)
texto(logo, "🔪", 15, Color3.new(1, 1, 1), true, true)

local tituloTxt = texto(barra, "<b><font color=\"rgb(255,140,20)\">" .. NOME_HUB .. "</font></b> - [" .. "🌲" .. "] " .. nomeJogo, 14, TEXTO, false)
tituloTxt.RichText = true
tituloTxt.Position = UDim2.fromOffset(44, 0)
tituloTxt.Size = UDim2.new(1, -100, 1, 0)
tituloTxt.TextTruncate = Enum.TextTruncate.AtEnd

local btnFechar = Instance.new("TextButton")
btnFechar.Size = UDim2.fromOffset(30, 30)
btnFechar.Position = UDim2.new(1, -38, 0, 5)
btnFechar.BackgroundColor3 = LINHA_BG
btnFechar.BorderSizePixel = 0
btnFechar.Text = "✕"
btnFechar.TextColor3 = TEXTO
btnFechar.TextSize = 14
btnFechar.Font = Enum.Font.GothamBold
btnFechar.Parent = barra
arredondar(btnFechar, 8)
btnFechar.MouseButton1Click:Connect(function() janela.Visible = false end)

local linhaTitulo = Instance.new("Frame")
linhaTitulo.Size = UDim2.new(1, 0, 0, 1)
linhaTitulo.Position = UDim2.fromOffset(0, 40)
linhaTitulo.BorderSizePixel = 0
linhaTitulo.BackgroundColor3 = BORDA
linhaTitulo.Parent = janela

local corpo = Instance.new("Frame")
corpo.Size = UDim2.new(1, 0, 1, -41)
corpo.Position = UDim2.fromOffset(0, 41)
corpo.BackgroundTransparency = 1
corpo.Parent = janela

conectar(UserInputService.InputBegan, function(input, processado)
	if not processado and input.KeyCode == Enum.KeyCode.RightShift then
		janela.Visible = not janela.Visible
	end
end)

-- lateral: busca + abas
local lateral = Instance.new("Frame")
lateral.Size = UDim2.new(0, 114, 1, -8)
lateral.Position = UDim2.fromOffset(8, 4)
lateral.BackgroundTransparency = 1
lateral.Parent = corpo

local busca = Instance.new("TextBox")
busca.Size = UDim2.new(1, 0, 0, 28)
busca.BackgroundColor3 = LINHA_BG
busca.BorderSizePixel = 0
busca.PlaceholderText = "Pesquisar..."
busca.PlaceholderColor3 = MUTE
busca.Text = ""
busca.TextColor3 = TEXTO
busca.TextSize = 11
busca.Font = Enum.Font.Gotham
busca.TextXAlignment = Enum.TextXAlignment.Left
busca.ClearTextOnFocus = false
busca.Parent = lateral
arredondar(busca, 8)
borda(busca, BORDA, 0.3)
do
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, 8)
	p.Parent = busca
end

local listaAbas = Instance.new("Frame")
listaAbas.Position = UDim2.fromOffset(0, 34)
listaAbas.Size = UDim2.new(1, 0, 1, -34)
listaAbas.BackgroundTransparency = 1
listaAbas.Parent = lateral
do
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 4)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = listaAbas
end

local conteudo = Instance.new("Frame")
conteudo.Size = UDim2.new(1, -136, 1, -8)
conteudo.Position = UDim2.fromOffset(128, 4)
conteudo.BackgroundTransparency = 1
conteudo.Parent = corpo

------------------------------------------------------------
-- COMPONENTES
------------------------------------------------------------
local ordens = {}
local function proximo(pai)
	ordens[pai] = (ordens[pai] or 0) + 1
	return ordens[pai]
end

local function linha(pai, alt)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, -8, 0, alt or 36)
	f.BackgroundColor3 = LINHA_BG
	f.BorderSizePixel = 0
	f.LayoutOrder = proximo(pai)
	f.Parent = pai
	arredondar(f, 8)
	borda(f, BORDA, 0.3)
	return f
end

local function rotulo(f, txt, reservado)
	local l = texto(f, txt, 13, TEXTO, false)
	l.Position = UDim2.fromOffset(12, 0)
	l.Size = UDim2.new(1, -(reservado or 66), 1, 0)
	l.TextTruncate = Enum.TextTruncate.AtEnd
	return l
end

local function criarCabecalho(pai, txt)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, -8, 0, 18)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextSize = 10
	l.TextColor3 = ACENTO
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = txt
	l.LayoutOrder = proximo(pai)
	l.Parent = pai
	return l
end

local function criarInfo(pai, txt, alt)
	local f = linha(pai, alt or 36)
	local l = texto(f, txt, 11, MUTE, false)
	l.Position = UDim2.fromOffset(12, 0)
	l.Size = UDim2.new(1, -24, 1, 0)
	l.TextWrapped = true
	return function(t) l.Text = t end
end

local function criarToggle(pai, nome, aoMudar, inicial)
	local f = linha(pai, 36)
	rotulo(f, nome, 66)
	local trilho = Instance.new("Frame")
	trilho.Size = UDim2.fromOffset(38, 19)
	trilho.Position = UDim2.new(1, -48, 0.5, -9)
	trilho.BackgroundColor3 = TRILHO_OFF
	trilho.BorderSizePixel = 0
	trilho.Parent = f
	arredondar(trilho, 10)
	local bolinha = Instance.new("Frame")
	bolinha.Size = UDim2.fromOffset(13, 13)
	bolinha.Position = UDim2.new(0, 3, 0.5, -6)
	bolinha.BackgroundColor3 = Color3.new(1, 1, 1)
	bolinha.BorderSizePixel = 0
	bolinha.Parent = trilho
	arredondar(bolinha, 7)
	local clique = Instance.new("TextButton")
	clique.Size = UDim2.new(1, 0, 1, 0)
	clique.BackgroundTransparency = 1
	clique.Text = ""
	clique.Parent = f

	local ligado = inicial == true
	local function pintar(animar)
		local alvoT = { BackgroundColor3 = ligado and ACENTO or TRILHO_OFF }
		local alvoB = { Position = ligado and UDim2.new(0, 22, 0.5, -6) or UDim2.new(0, 3, 0.5, -6) }
		if animar then
			local info = TweenInfo.new(0.15)
			TweenService:Create(trilho, info, alvoT):Play()
			TweenService:Create(bolinha, info, alvoB):Play()
		else
			for k, v in pairs(alvoT) do trilho[k] = v end
			for k, v in pairs(alvoB) do bolinha[k] = v end
		end
	end
	pintar(false)
	clique.MouseButton1Click:Connect(function()
		ligado = not ligado
		pintar(true)
		if aoMudar then aoMudar(ligado) end
	end)
	return f
end

local function criarSlider(pai, nome, minimo, maximo, inicial, sufixo, aoMudar, passo)
	passo = passo or 1
	local f = linha(pai, 36)
	rotulo(f, nome, 200).Size = UDim2.fromOffset(104, 36)
	local valor = texto(f, "", 11, ACENTO, true)
	valor.Position = UDim2.new(1, -52, 0, 0)
	valor.Size = UDim2.fromOffset(42, 36)
	valor.TextXAlignment = Enum.TextXAlignment.Right

	local area = Instance.new("Frame")
	area.Position = UDim2.fromOffset(114, 0)
	area.Size = UDim2.new(1, -172, 1, 0)
	area.BackgroundTransparency = 1
	area.Active = true
	area.Parent = f

	local trilho = Instance.new("Frame")
	trilho.Size = UDim2.new(1, 0, 0, 6)
	trilho.Position = UDim2.new(0, 0, 0.5, -3)
	trilho.BackgroundColor3 = TRILHO_OFF
	trilho.BorderSizePixel = 0
	trilho.Parent = area
	arredondar(trilho, 3)
	local preench = Instance.new("Frame")
	preench.BackgroundColor3 = ACENTO
	preench.BorderSizePixel = 0
	preench.Parent = trilho
	arredondar(preench, 3)
	local bola = Instance.new("Frame")
	bola.Size = UDim2.fromOffset(12, 12)
	bola.AnchorPoint = Vector2.new(0.5, 0.5)
	bola.BackgroundColor3 = Color3.new(1, 1, 1)
	bola.BorderSizePixel = 0
	bola.Parent = trilho
	arredondar(bola, 6)

	local function definir(v)
		v = math.clamp(math.floor(v / passo + 0.5) * passo, minimo, maximo)
		local rel = (v - minimo) / (maximo - minimo)
		preench.Size = UDim2.new(rel, 0, 1, 0)
		bola.Position = UDim2.new(rel, 0, 0.5, 0)
		valor.Text = (passo < 1 and string.format("%.1f", v) or tostring(math.floor(v))) .. sufixo
		if aoMudar then aoMudar(v) end
	end
	definir(inicial)

	local usando = false
	local function pelaPosicao(x)
		local rel = math.clamp((x - trilho.AbsolutePosition.X) / math.max(trilho.AbsoluteSize.X, 1), 0, 1)
		definir(minimo + rel * (maximo - minimo))
	end
	area.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			usando = true
			bloqueioArrasto = true
			pelaPosicao(input.Position.X)
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					usando = false
					bloqueioArrasto = false
				end
			end)
		end
	end)
	conectar(UserInputService.InputChanged, function(input)
		if usando and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			pelaPosicao(input.Position.X)
		end
	end)
	return f
end

local function criarBotao(pai, nome, dica, aoClicar)
	local f = linha(pai, 36)
	rotulo(f, nome, 150)
	local d = texto(f, dica or "", 10, MUTE, false)
	d.Position = UDim2.new(1, -146, 0, 0)
	d.Size = UDim2.fromOffset(114, 36)
	d.TextXAlignment = Enum.TextXAlignment.Right
	d.TextTruncate = Enum.TextTruncate.AtEnd
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 1, 0)
	b.BackgroundTransparency = 1
	b.Text = ""
	b.Parent = f
	b.MouseButton1Click:Connect(function()
		if aoClicar then aoClicar() end
	end)
	return f, function(t) d.Text = t end
end

------------------------------------------------------------
-- ABAS
------------------------------------------------------------
local paginas, subs, abasInfo = {}, {}, {}
local function status(nome, msg)
	if subs[nome] then subs[nome].Text = msg end
end
local function mostrarAba(nome)
	for n, info in pairs(abasInfo) do
		local on = (n == nome)
		info.frame.BackgroundColor3 = on and ACENTO or LINHA_BG
		info.frame.BackgroundTransparency = on and 0.75 or 1
		info.barra.Visible = on
		info.label.TextColor3 = on and TEXTO or MUTE
		paginas[n].Visible = on
	end
end

local contaAbas = 0
local function novaPagina(nome, subTxt)
	contaAbas = contaAbas + 1
	local f = Instance.new("TextButton")
	f.Size = UDim2.new(1, 0, 0, 32)
	f.BackgroundColor3 = LINHA_BG
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.AutoButtonColor = false
	f.Text = ""
	f.LayoutOrder = contaAbas
	f.Parent = listaAbas
	arredondar(f, 7)
	local barraSel = Instance.new("Frame")
	barraSel.Size = UDim2.new(0, 3, 1, -12)
	barraSel.Position = UDim2.fromOffset(0, 6)
	barraSel.BorderSizePixel = 0
	barraSel.BackgroundColor3 = ACENTO
	barraSel.Visible = false
	barraSel.Parent = f
	arredondar(barraSel, 2)
	local lb = texto(f, nome, 13, MUTE, true)
	lb.Position = UDim2.fromOffset(12, 0)
	lb.Size = UDim2.new(1, -16, 1, 0)
	abasInfo[nome] = { frame = f, barra = barraSel, label = lb }
	f.MouseButton1Click:Connect(function() mostrarAba(nome) end)

	local raizPag = Instance.new("Frame")
	raizPag.Size = UDim2.new(1, 0, 1, 0)
	raizPag.BackgroundTransparency = 1
	raizPag.Visible = false
	raizPag.Parent = conteudo
	paginas[nome] = raizPag

	local sub = texto(raizPag, subTxt or "", 11, MUTE, false)
	sub.Position = UDim2.fromOffset(6, 0)
	sub.Size = UDim2.new(1, -8, 0, 16)
	sub.TextTruncate = Enum.TextTruncate.AtEnd
	subs[nome] = sub

	local lista = Instance.new("ScrollingFrame")
	lista.Position = UDim2.fromOffset(0, 20)
	lista.Size = UDim2.new(1, 0, 1, -20)
	lista.BackgroundTransparency = 1
	lista.BorderSizePixel = 0
	lista.ScrollBarThickness = 3
	lista.ScrollBarImageColor3 = ACENTO
	lista.CanvasSize = UDim2.new(0, 0, 0, 0)
	lista.AutomaticCanvasSize = Enum.AutomaticSize.Y
	lista.ScrollingDirection = Enum.ScrollingDirection.Y
	lista.Parent = raizPag
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 5)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = lista
	return lista
end

busca:GetPropertyChangedSignal("Text"):Connect(function()
	local q = busca.Text:lower()
	for nome, info in pairs(abasInfo) do
		info.frame.Visible = (q == "" or nome:lower():find(q, 1, true) ~= nil)
	end
end)

------------------------------------------------------------
-- AJUDANTES DO JOGO (papéis, personagem, ferramenta)
------------------------------------------------------------
local function meuRoot()
	local c = meuJogador.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

-- Em MM2 o papel de cada jogador normalmente aparece no Team (Murderer / Sheriff / Innocent)
local function papel(plr)
	local t = plr.Team
	if not t then return nil end
	local n = t.Name:lower()
	if n:find("murder") then return "murderer" end
	if n:find("sheriff") then return "sheriff" end
	if n:find("inno") then return "innocent" end
	return nil
end
local function meuPapel() return papel(meuJogador) end

local function vivo(plr)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then return char, hum end
	return nil
end

-- Pega a ferramenta equipada (faca/arma) ou tenta equipar a primeira da mochila
local function ferramenta(char)
	local eq = char:FindFirstChildOfClass("Tool")
	if eq then return eq end
	local mochila = meuJogador:FindFirstChildOfClass("Backpack")
	local t = mochila and mochila:FindFirstChildOfClass("Tool")
	if t then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			pcall(function() hum:EquipTool(t) end)
		end
		return char:FindFirstChildOfClass("Tool") or t
	end
	return nil
end

-- "Ataca": equipa a ferramenta, encara o alvo e aciona (Tool:Activate replica pro servidor igual um clique)
local function atacar(alvoPos)
	local char = meuJogador.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (char and root) then return false end
	local tool = ferramenta(char)
	root.CFrame = CFrame.new(root.Position, Vector3.new(alvoPos.X, root.Position.Y, alvoPos.Z))
	if tool then
		pcall(function() tool:Activate() end)
		return true
	end
	return false
end

local function listarFerramentas()
	local nomes = {}
	local char = meuJogador.Character
	if char then
		for _, t in ipairs(char:GetChildren()) do
			if t:IsA("Tool") then table.insert(nomes, "equipada: " .. t.Name) end
		end
	end
	local mochila = meuJogador:FindFirstChildOfClass("Backpack")
	if mochila then
		for _, t in ipairs(mochila:GetChildren()) do
			if t:IsA("Tool") then table.insert(nomes, "mochila: " .. t.Name) end
		end
	end
	return nomes
end

------------------------------------------------------------
-- FARM (moedas e eventos)
------------------------------------------------------------
local S = {
	farmMoeda = false, farmEvento = false, farmVel = 10,
	autoMatarSheriff = false, auraMurderer = false, auraRaio = 14, delayAtaque = 15,
	autoMatarMurderer = false, autoAtirarMurderer = false, delayTiro = 15,
	espCham = false, espNome = true, espDist = 600,
}
local trabalhando = {}

local function nomeTemPalavra(inst, pal)
	local atual = inst
	for _ = 1, 4 do
		if not atual then break end
		local n = atual.Name:lower()
		for _, palavra in ipairs(pal) do
			if n:find(palavra, 1, true) then return true end
		end
		if atual == workspace then break end
		atual = atual.Parent
	end
	return false
end

local function achaMoedas(pal)
	local achados, vistos = {}, {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") and d:IsDescendantOf(workspace) and not vistos[d] then
			if nomeTemPalavra(d, pal) then
				vistos[d] = true
				table.insert(achados, d)
			end
		end
	end
	return achados
end

-- Movimento suave em arco: não altera CFrame instantaneamente nem teleporta.
local tweenAtual
local function flutuarAte(parte, id, chave)
	local root = meuRoot()
	if not (root and parte and parte.Parent) then return false end
	local distancia = (parte.Position - root.Position).Magnitude
	local velocidade = math.max(S.farmVel, 1)
	local duracao = math.clamp(distancia / velocidade, 0.35, 8)
	local destino = parte.Position + Vector3.new(0, 2.5, 0)
	local direcao = (destino - root.Position)
	local orientacao = direcao.Magnitude > 0.01 and CFrame.lookAt(destino, destino + direcao.Unit) or root.CFrame
	if tweenAtual then pcall(function() tweenAtual:Cancel() end) end
	tweenAtual = TweenService:Create(root, TweenInfo.new(duracao, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {CFrame = orientacao})
	tweenAtual:Play()
	local terminou = false
	local conexao = tweenAtual.Completed:Connect(function() terminou = true end)
	local inicio = os.clock()
	while ativo and trabalhando[chave] == id and not terminou and os.clock() - inicio < duracao + 1 do
		if not parte.Parent or not root.Parent then break end
		task.wait(0.05)
	end
	pcall(function() conexao:Disconnect() end)
	return ativo and trabalhando[chave] == id and parte.Parent ~= nil
end

local function farmLoop(chave, pegarPalavras, nomeStatus)
	local id = (trabalhando[chave] or 0) + 1
	trabalhando[chave] = id
	task.spawn(function()
		while trabalhando[chave] == id and ativo do
			local root = meuRoot()
			if not root then task.wait(1) continue end
			local alvos = achaMoedas(pegarPalavras)
			table.sort(alvos, function(a, b)
				local r = meuRoot()
				if not r then return false end
				return (a.Position - r.Position).Magnitude < (b.Position - r.Position).Magnitude
			end)
			local coletou = false
			for _, parte in ipairs(alvos) do
				if trabalhando[chave] ~= id then break end
				if parte.Parent then
					status("Farm", nomeStatus .. ": flutuando ate o item...")
					if flutuarAte(parte, id, chave) then
						coletou = true
						task.wait(0.25)
					end
				end
			end
			if not coletou then
				status("Farm", nomeStatus .. ": nenhum item detectado")
				task.wait(1.5)
			end
		end
	end)
end

------------------------------------------------------------
-- COMBATE (murderer / sheriff)
------------------------------------------------------------
local function autoMatarPapel(chave, alvoPapel, delayRef, nomeAba)
	local id = (trabalhando[chave] or 0) + 1
	trabalhando[chave] = id
	task.spawn(function()
		while trabalhando[chave] == id and ativo do
			if meuPapel() ~= nil then
				local root = meuRoot()
				local melhor, dist = nil, math.huge
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr ~= meuJogador and papel(plr) == alvoPapel then
						local char = vivo(plr)
						if char and root then
							local r2 = char:FindFirstChild("HumanoidRootPart")
							if r2 then
								local d = (r2.Position - root.Position).Magnitude
								if d < dist then melhor, dist = r2, d end
							end
						end
					end
				end
				if melhor and root then
					root.CFrame = CFrame.new(melhor.Position - (melhor.Position - root.Position).Unit * 4)
					atacar(melhor.Position)
					status(nomeAba, "Perseguindo " .. alvoPapel .. " (" .. math.floor(dist) .. " studs)")
				else
					status(nomeAba, "Nenhum " .. alvoPapel .. " vivo encontrado")
				end
			else
				status(nomeAba, "Você não é " .. alvoPapel:gsub("eiro$", "") .. " agora")
			end
			task.wait(S[delayRef] / 1000)
		end
	end)
end

local function auraLoop()
	local id = (trabalhando.aura or 0) + 1
	trabalhando.aura = id
	task.spawn(function()
		while trabalhando.aura == id and ativo do
			local root = meuRoot()
			if root and meuPapel() == "murderer" then
				local algum = false
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr ~= meuJogador then
						local char = vivo(plr)
						local r2 = char and char:FindFirstChild("HumanoidRootPart")
						if r2 and (r2.Position - root.Position).Magnitude <= S.auraRaio then
							algum = true
							atacar(r2.Position)
							task.wait(S.delayAtaque / 1000)
						end
					end
				end
				status("Murderer", algum and "Aura: atacando quem está perto" or "Aura: ninguém no raio")
			elseif root then
				status("Murderer", "Aura só funciona quando você é Murderer")
			end
			task.wait(0.1)
		end
	end)
end

local function autoAtirarLoop()
	local id = (trabalhando.tiro or 0) + 1
	trabalhando.tiro = id
	task.spawn(function()
		while trabalhando.tiro == id and ativo do
			if meuPapel() == "sheriff" then
				local root = meuRoot()
				local melhor, dist = nil, math.huge
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr ~= meuJogador and papel(plr) == "murderer" then
						local char = vivo(plr)
						local r2 = char and char:FindFirstChild("HumanoidRootPart")
						if r2 and root then
							local d = (r2.Position - root.Position).Magnitude
							if d < dist then melhor, dist = r2, d end
						end
					end
				end
				if melhor and root then
					local cam = workspace.CurrentCamera
					if cam then cam.CFrame = CFrame.new(cam.CFrame.Position, melhor.Position) end
					atacar(melhor.Position)
					status("Sheriff", "Atirando no murderer (" .. math.floor(dist) .. " studs)")
				else
					status("Sheriff", "Nenhum murderer à vista")
				end
			else
				status("Sheriff", "Auto atirar só funciona quando você é Sheriff")
			end
			task.wait(S.delayTiro / 1000)
		end
	end)
end

------------------------------------------------------------
-- ESP CHAMS (vermelho = murderer, azul = sheriff)
------------------------------------------------------------
local objetosEsp = {}
local function criarEsp(plr)
	if plr == meuJogador or objetosEsp[plr] then return end
	local h = Instance.new("Highlight")
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.FillTransparency = 0.55
	h.OutlineColor = Color3.new(1, 1, 1)
	h.Enabled = false
	h.Parent = overlay
	local nomeTxt = Instance.new("BillboardGui")
	nomeTxt.Size = UDim2.fromOffset(160, 24)
	nomeTxt.StudsOffset = Vector3.new(0, 3, 0)
	nomeTxt.AlwaysOnTop = true
	nomeTxt.Enabled = false
	nomeTxt.Parent = overlay
	local lbl = texto(nomeTxt, "", 14, Color3.new(1, 1, 1), true, true)
	lbl.TextStrokeTransparency = 0.2
	objetosEsp[plr] = { h = h, bb = nomeTxt, lbl = lbl }
end
local function removerEsp(plr)
	local o = objetosEsp[plr]
	if o then
		o.h:Destroy()
		o.bb:Destroy()
		objetosEsp[plr] = nil
	end
end
for _, plr in ipairs(Players:GetPlayers()) do criarEsp(plr) end
conectar(Players.PlayerAdded, criarEsp)
conectar(Players.PlayerRemoving, removerEsp)
table.insert(aoDescarregar, function()
	for _, o in pairs(objetosEsp) do pcall(function() o.h:Destroy() o.bb:Destroy() end) end
end)

local function atualizarEsp()
	local root = meuRoot()
	for plr, o in pairs(objetosEsp) do
		local p = S.espCham and papel(plr)
		local char = (p == "murderer" or p == "sheriff") and vivo(plr)
		if S.espCham and char and root then
			local r2 = char:FindFirstChild("HumanoidRootPart")
			local dist = r2 and (r2.Position - root.Position).Magnitude or math.huge
			if dist <= S.espDist then
				o.h.Adornee = char
				o.h.FillColor = p == "murderer" and COR_MURDERER or COR_SHERIFF
				o.h.OutlineColor = o.h.FillColor
				o.h.Enabled = true
				if S.espNome and r2 then
					o.bb.Adornee = r2
					o.lbl.Text = (p == "murderer" and "MURDERER" or "SHERIFF") .. " [" .. math.floor(dist) .. "m]"
					o.lbl.TextColor3 = o.h.FillColor
					o.bb.Enabled = true
				else
					o.bb.Enabled = false
				end
			else
				o.h.Enabled = false
				o.bb.Enabled = false
			end
		else
			o.h.Enabled = false
			o.bb.Enabled = false
		end
	end
end
RunService:BindToRenderStep("MM2_HUB_LOOP", Enum.RenderPriority.Camera.Value + 1, function()
	atualizarEsp()
end)

------------------------------------------------------------
-- PÁGINAS
------------------------------------------------------------
local pFarm = novaPagina("Farm", "Colete moedas e itens de evento sozinho")
criarToggle(pFarm, "Farm Moeda", function(v)
	S.farmMoeda = v
	if v then
		farmLoop("moeda", { "coin", "moeda", "coinpickup", "currency" }, "Farm Moeda")
	else
		trabalhando.moeda = (trabalhando.moeda or 0) + 1
		status("Farm", "Farm Moeda: desligado")
	end
end)
criarToggle(pFarm, "Farm Evento", function(v)
	S.farmEvento = v
	if v then
		farmLoop("evento", { "event", "evento", "double", "dobro", "christmas", "xmas", "christmascoin", "candy", "candycane", "gingerbread", "present", "gift", "ornament", "snowflake", "snowtoken", "santa", "natal" }, "Farm Evento")
	else
		trabalhando.evento = (trabalhando.evento or 0) + 1
		status("Farm", "Farm Evento: desligado")
	end
end)
criarSlider(pFarm, "Velocidade do farm", 1, 30, S.farmVel, "/s", function(v) S.farmVel = v end)
criarInfo(pFarm, "Detecção por nomes de moedas e itens de Natal. O personagem se move suavemente até o item, sem teleporte. Os nomes dos objetos variam conforme a atualização do jogo.", 54)

local pMurd = novaPagina("Murderer", "Funções para quando você for o Murderer")
criarToggle(pMurd, "Auto Matar Sheriff", function(v)
	S.autoMatarSheriff = v
	if v then
		autoMatarPapel("matarSheriff", "sheriff", "delayAtaque", "Murderer")
	else
		trabalhando.matarSheriff = (trabalhando.matarSheriff or 0) + 1
		status("Murderer", "Auto Matar Sheriff: desligado")
	end
end)
criarToggle(pMurd, "Aura (matar todos por perto)", function(v)
	S.auraMurderer = v
	if v then
		auraLoop()
	else
		trabalhando.aura = (trabalhando.aura or 0) + 1
		status("Murderer", "Aura: desligada")
	end
end)
criarSlider(pMurd, "Raio da aura", 4, 40, S.auraRaio, " studs", function(v) S.auraRaio = v end)
criarSlider(pMurd, "Delay entre ataques", 5, 100, S.delayAtaque, "ms", function(v) S.delayAtaque = v end)
criarInfo(pMurd, "Só funciona enquanto seu Team estiver como Murderer na rodada.", 36)

local pSher = novaPagina("Sheriff", "Funções para quando você for o Sheriff")
criarToggle(pSher, "Auto Matar Murderer", function(v)
	S.autoMatarMurderer = v
	if v then
		autoMatarPapel("matarMurderer", "murderer", "delayAtaque", "Sheriff")
	else
		trabalhando.matarMurderer = (trabalhando.matarMurderer or 0) + 1
		status("Sheriff", "Auto Matar Murderer: desligado")
	end
end)
criarToggle(pSher, "Auto Atirar Murderer", function(v)
	S.autoAtirarMurderer = v
	if v then
		autoAtirarLoop()
	else
		trabalhando.tiro = (trabalhando.tiro or 0) + 1
		status("Sheriff", "Auto Atirar: desligado")
	end
end)
criarSlider(pSher, "Delay entre tiros", 5, 100, S.delayTiro, "ms", function(v) S.delayTiro = v end)
criarInfo(pSher, "Só funciona enquanto seu Team estiver como Sheriff na rodada.", 36)

local pEsp = novaPagina("ESP", "Veja quem é Murderer e quem é Sheriff")
criarToggle(pEsp, "ESP Chams", function(v) S.espCham = v end)
criarToggle(pEsp, "Mostrar nome e distância", function(v) S.espNome = v end, true)
criarSlider(pEsp, "Distância máxima", 50, 2000, S.espDist, "", function(v) S.espDist = v end)
criarInfo(pEsp, "Vermelho = Murderer | Azul = Sheriff. O ESP usa o Team do jogador: se o papel não aparecer, o jogo pode estar escondendo isso até a faca aparecer.", 54)

local pDebug = novaPagina("Ajuda", "Ferramentas de calibragem")
criarBotao(pDebug, "Listar minhas ferramentas", "copiar", function()
	local nomes = listarFerramentas()
	local txt = #nomes > 0 and table.concat(nomes, "\n") or "(nenhuma ferramenta agora)"
	status("Ajuda", copiarTexto(txt) and "Copiado! Cole no chat para eu ajustar" or txt)
end)
criarBotao(pDebug, "Ver meu Team atual", "copiar", function()
	local t = meuJogador.Team
	local txt = t and t.Name or "sem time"
	status("Ajuda", copiarTexto(txt) and ("Copiado: " .. txt) or txt)
end)
criarInfo(pDebug, "Criado por " .. DEV, 32)
criarBotao(pDebug, "Discord", "copiar link", function()
	status("Ajuda", copiarTexto(DISCORD) and "Link do Discord copiado!" or "discord.gg/hC9sUpvfB")
end)

mostrarAba("Farm")

------------------------------------------------------------
-- BOTÃO FLUTUANTE (abre/fecha, arrasta)
------------------------------------------------------------
local botao = Instance.new("Frame")
botao.Size = UDim2.fromOffset(52, 52)
botao.Position = UDim2.new(0, 40, 0.5, -26)
botao.BackgroundColor3 = ACENTO
botao.BorderSizePixel = 0
botao.Parent = gui
arredondar(botao, 26)
borda(botao, Color3.new(0, 0, 0), 0.3, 2)
texto(botao, "🔪", 24, Color3.new(1, 1, 1), true, true)
arrastar(botao, botao, function() janela.Visible = not janela.Visible end)
