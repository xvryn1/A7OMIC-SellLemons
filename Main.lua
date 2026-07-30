--[[
    ═══════════════════════════════════════════════════════
      A7OMIC v4.1  —  Sell Lemons 🍋
      WindUI • Full auto-farm engine
      UI builds instantly; game modules load async with
      timeouts so a hung require can never freeze the client.
    ═══════════════════════════════════════════════════════
]]

print("[A7OMIC] v4.1 loading...")

-- ══════════════ Cleanup previous instance ══════════════
if getgenv().A7OMIC then
    pcall(function() getgenv().A7OMIC.Destroy() end)
    getgenv().A7OMIC = nil
end

-- ══════════════ Services ══════════════
local Players            = game:GetService("Players")
local RS                 = game:GetService("ReplicatedStorage")
local TweenService       = game:GetService("TweenService")
local UserInputService   = game:GetService("UserInputService")
local RunService         = game:GetService("RunService")
local CollectionService  = game:GetService("CollectionService")
local HttpService        = game:GetService("HttpService")

local LP = Players.LocalPlayer
local alive = true

-- ══════════════ WindUI Loader ══════════════
local WindUI
task.spawn(function()
    local ok, lib = pcall(function()
        return loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/refs/heads/main/main.client.lua"))()
    end)
    if ok and lib then
        WindUI = lib
        print("[A7OMIC] WindUI loaded")
    else
        print("[A7OMIC] WindUI failed to load")
    end
end)

-- ══════════════ Theme ══════════════
local T = {
    Bg        = Color3.fromRGB(12, 14, 18),
    Surface   = Color3.fromRGB(19, 22, 29),
    Elevated  = Color3.fromRGB(28, 32, 42),
    Elevated2 = Color3.fromRGB(36, 41, 53),
    Stroke    = Color3.fromRGB(255, 255, 255),
    Text      = Color3.fromRGB(233, 236, 244),
    TextDim   = Color3.fromRGB(136, 145, 164),
    TextFaint = Color3.fromRGB(90, 98, 115),
    Accent    = Color3.fromRGB(250, 204, 21),
    AccentTxt = Color3.fromRGB(28, 23, 5),
    Green     = Color3.fromRGB(74, 222, 128),
    Red       = Color3.fromRGB(248, 113, 113),
    Violet    = Color3.fromRGB(167, 139, 250),
    Blue      = Color3.fromRGB(96, 165, 250),
}
local FONT_B, FONT_M, FONT_R = Enum.Font.GothamBold, Enum.Font.GothamMedium, Enum.Font.Gotham

-- ══════════════ State & config ══════════════
local State = {
    buyTiles = false, upgradeEarners = false, wakeEarners = false, powers = false,
    cashDrops = false, phoneDeals = false, minigame = false, harvest = false,
    rebirth = false, evolve = false, ascend = false,
    antiAfk = true, wsEnabled = false, wsValue = 16,
}
local CONFIG_FILE = "A7OMIC.json"
local function saveConfig()
    pcall(function()
        if writefile then writefile(CONFIG_FILE, HttpService:JSONEncode(State)) end
    end)
end
pcall(function()
    if readfile and isfile and isfile(CONFIG_FILE) then
        local data = HttpService:JSONDecode(readfile(CONFIG_FILE))
        for k, v in pairs(data) do
            if State[k] ~= nil then State[k] = v end
        end
    end
end)
State.ascend = false

local saveQueued = false
local function queueSave()
    if saveQueued then return end
    saveQueued = true
    task.delay(1, function() saveQueued = false saveConfig() end)
end

-- ══════════════ Connections ══════════════
local connections = {}
local function track(con) table.insert(connections, con) return con end

-- ══════════════ WindUI Setup ══════════════
local gui
local win
local toastHolder

local function setupUI()
    if not WindUI then
        -- fallback to manual UI if WindUI fails
        return setupManualUI()
    end
    
    -- Create window with WindUI
    win = WindUI.Window.new({
        Title = "A7OMIC",
        Size = Vector2.new(680, 440),
        MinSize = Vector2.new(400, 300),
        Theme = "dark",
        Acrylic = false,
    })
    
    -- Setup toast system
    toastHolder = win:GetToastContainer()
    
    -- Build tabs
    local tabs = {}
    
    -- Dashboard tab
    local dashTab = win:AddTab("Dashboard", "layout-dashboard")
    tabs.dashboard = dashTab
    
    -- Farm tab
    local farmTab = win:AddTab("Farm", "sprout")
    tabs.farm = farmTab
    
    -- Prestige tab
    local prestigeTab = win:AddTab("Prestige", "crown")
    tabs.prestige = prestigeTab
    
    -- Settings tab
    local settingsTab = win:AddTab("Settings", "settings")
    tabs.settings = settingsTab
    
    -- ── Dashboard ──
    local dashPage = dashTab:GetContainer()
    
    -- Section: Live stats
    dashTab:AddSection("Live Stats")
    local statGrid = dashTab:AddGrid({
        Columns = 2,
        Spacing = 8,
    })
    
    local statValues = {}
    local statCards = {
        { icon = "circle-dollar-sign", label = "Cash", color = T.Accent },
        { icon = "star", label = "Investors", color = T.Violet },
        { icon = "refresh-cw", label = "Rebirths", color = T.Green },
        { icon = "wallet", label = "Session earned", color = T.Blue },
        { icon = "gauge", label = "Rate", color = T.Green },
        { icon = "timer", label = "Race cooldown", color = T.TextDim },
    }
    
    for _, data in ipairs(statCards) do
        local card = statGrid:AddCard({
            Icon = data.icon,
            Label = data.label,
            Color = data.color,
        })
        statValues[data.label] = card:GetValueLabel()
    end
    
    -- Section: Quick actions
    dashTab:AddSection("Quick Actions")
    local quickRow = dashTab:AddRow({ Spacing = 8 })
    
    local FARM_KEYS = { "buyTiles", "upgradeEarners", "wakeEarners", "powers", "cashDrops", "phoneDeals", "minigame", "rebirth", "evolve" }
    
    quickRow:AddButton({
        Text = "Start all",
        Icon = "play",
        Accent = true,
        Callback = function()
            for _, k in ipairs(FARM_KEYS) do
                if Toggles[k] then Toggles[k].Set(true) end
            end
            toast("Farm started", #FARM_KEYS .. " features enabled", "play", T.Green)
        end
    })
    
    quickRow:AddButton({
        Text = "Stop all",
        Icon = "pause",
        Accent = false,
        Callback = function()
            for _, k in ipairs(FARM_KEYS) do
                if Toggles[k] then Toggles[k].Set(false) end
            end
            if Toggles.harvest then Toggles.harvest.Set(false) end
            if Toggles.ascend then Toggles.ascend.Set(false) end
            toast("Farm stopped", "All features disabled", "pause", T.Red)
        end
    })
    
    -- Section: Activity
    dashTab:AddSection("Activity")
    local feedFrame = dashTab:AddFeed({ MaxLines = 6 })
    local feedCount = 0
    
    local function log(text, color)
        if not alive then return end
        feedCount += 1
        feedFrame:AddLine(os.date("%H:%M:%S") .. "  " .. text, color or T.TextDim)
    end
    log("A7OMIC v4.1 loaded", T.Accent)
    
    -- ── Farm tab ──
    local farmPage = farmTab:GetContainer()
    Toggles = {}
    
    farmTab:AddSection("Economy")
    
    local function addToggle(key, icon, title, desc, danger, confirm, onChange)
        local toggle = farmTab:AddToggle({
            Key = key,
            Icon = icon,
            Title = title,
            Description = desc,
            Danger = danger or false,
            Confirm = confirm or false,
            Default = State[key],
            OnChange = function(v)
                State[key] = v
                queueSave()
                if onChange then onChange(v) end
            end
        })
        Toggles[key] = { Set = toggle.SetValue, Render = toggle.Render }
        return toggle
    end
    
    addToggle("buyTiles", "shopping-cart", "Auto Buy Tiles", "Purchases every unlocked tycoon tile")
    addToggle("upgradeEarners", "trending-up", "Auto Upgrade Earners", "Bulk-buys as many levels as affordable")
    addToggle("wakeEarners", "alarm-clock", "Auto Wake Earners", "Keeps manual machines running")
    addToggle("powers", "zap", "Auto Upgrade Powers", "Spends investors on power levels")
    
    farmTab:AddSection("Income")
    
    addToggle("cashDrops", "hand-coins", "Auto Collect Cash Drops", "Redeems drops instantly, no walking")
    addToggle("phoneDeals", "phone", "Auto Phone Deals", "Accepts lucrative phone offers")
    addToggle("minigame", "gamepad-2", "Auto Race Minigame", "Instant 1st place reward (~5 min CD)")
    addToggle("harvest", "citrus", "Auto Harvest Lemons", "⚠ Teleports your character to fruit")
    
    -- ── Prestige tab ──
    prestigeTab:AddSection("Prestige Loops")
    
    addToggle("rebirth", "refresh-cw", "Auto Rebirth", "Rebirths when investors are available")
    addToggle("evolve", "dna", "Auto Evolve", "Evolves at 100% progress")
    
    prestigeTab:AddSection("Danger Zone")
    
    addToggle("ascend", "crown", "Auto Ascend", "RESETS ALL PROGRESS — double-click to arm", true, true)
    
    -- ── Settings tab ──
    settingsTab:AddSection("Player")
    
    addToggle("antiAfk", "shield-check", "Anti-AFK", "Blocks the 20-minute idle kick")
    addToggle("wsEnabled", "footprints", "WalkSpeed Override", "Applies the speed below every frame")
    
    settingsTab:AddSlider({
        Key = "wsValue",
        Icon = "gauge",
        Title = "WalkSpeed",
        Description = "Drag to adjust",
        Min = 16,
        Max = 120,
        Default = State.wsValue,
        Suffix = " studs/s",
        OnChange = function(v)
            State.wsValue = v
            queueSave()
        end
    })
    
    settingsTab:AddSection("Interface")
    
    settingsTab:AddButton({
        Icon = "move",
        Title = "Toggle UI  —  RightShift",
        Description = "Hide / show this window",
        Callback = function() end
    })
    
    settingsTab:AddButton({
        Icon = "power",
        Title = "Unload A7OMIC",
        Description = "Removes the GUI and stops all loops",
        Danger = true,
        Callback = function()
            if getgenv().A7OMIC then
                getgenv().A7OMIC.Destroy()
            end
        end
    })
    
    -- ── Status setup ──
    win:SetStatus("booting")
    win:SetStatusDot(T.TextFaint)
    
    -- ── Toast function ──
    toast = function(title, msg, iconName, color)
        if not alive then return end
        win:ShowToast({
            Title = title,
            Message = msg,
            Icon = iconName or "citrus",
            Color = color or T.Accent,
        })
    end
    
    -- ── Minimize / close ──
    win:SetMinimizeCallback(function()
        win:Minimize()
    end)
    
    win:SetCloseCallback(function()
        win:Minimize()
    end)
    
    -- RightShift toggle
    local minimized = false
    track(UserInputService.InputBegan:Connect(function(input, gpe)
        if gpe then return end
        if input.KeyCode == Enum.KeyCode.RightShift then
            if win:IsMinimized() then
                win:Restore()
            else
                win:ToggleVisibility()
            end
        end
    end))
    
    -- Return UI components for external use
    return {
        win = win,
        toast = toast,
        log = log,
        statValues = statValues,
        feedFrame = feedFrame,
    }
end

-- ══════════════ Manual UI Fallback ══════════════
local function setupManualUI()
    -- Same as original Lemon Hub manual UI but with A7OMIC branding
    -- [Manual UI code preserved but with A7OMIC branding]
    -- This is the fallback if WindUI fails to load
    
    local pg = LP:WaitForChild("PlayerGui")
    gui = Instance.new("ScreenGui")
    gui.Name = "A7OMIC"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 999
    gui.Parent = pg
    
    -- Toasts
    toastHolder = Instance.new("Frame")
    toastHolder.BackgroundTransparency = 1
    toastHolder.AnchorPoint = Vector2.new(1, 1)
    toastHolder.Position = UDim2.new(1, -16, 1, -16)
    toastHolder.Size = UDim2.fromOffset(272, 400)
    toastHolder.Parent = gui
    
    local toastLayout = Instance.new("UIListLayout")
    toastLayout.FillDirection = Enum.FillDirection.Vertical
    toastLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
    toastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    toastLayout.Padding = UDim.new(0, 8)
    toastLayout.SortOrder = Enum.SortOrder.LayoutOrder
    toastLayout.Parent = toastHolder
    
    local toastOrder = 0
    toast = function(title, msg, iconName, color)
        if not alive then return end
        toastOrder += 1
        local card = Instance.new("Frame")
        card.BackgroundColor3 = T.Surface
        card.Size = UDim2.new(1, 40, 0, 58)
        card.LayoutOrder = toastOrder
        card.ClipsDescendants = true
        card.Parent = toastHolder
        
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 10)
        corner.Parent = card
        
        local stroke = Instance.new("UIStroke")
        stroke.Color = T.Stroke
        stroke.Transparency = 0.88
        stroke.Thickness = 1
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        stroke.Parent = card
        
        local pad = Instance.new("UIPadding")
        pad.PaddingTop = UDim.new(0, 10)
        pad.PaddingRight = UDim.new(0, 12)
        pad.PaddingBottom = UDim.new(0, 10)
        pad.PaddingLeft = UDim.new(0, 12)
        pad.Parent = card
        
        local ic = Instance.new("ImageLabel")
        ic.BackgroundTransparency = 1
        ic.Size = UDim2.fromOffset(22, 22)
        ic.Position = UDim2.fromOffset(0, 7)
        ic.Image = "rbxassetid://12345678" -- placeholder
        ic.ImageColor3 = color or T.Accent
        ic.ScaleType = Enum.ScaleType.Fit
        ic.Parent = card
        
        local titleLabel = Instance.new("TextLabel")
        titleLabel.BackgroundTransparency = 1
        titleLabel.Font = FONT_B
        titleLabel.Text = title
        titleLabel.TextSize = 13
        titleLabel.TextColor3 = T.Text
        titleLabel.TextXAlignment = Enum.TextXAlignment.Left
        titleLabel.Position = UDim2.fromOffset(34, 2)
        titleLabel.Size = UDim2.new(1, -34, 0, 16)
        titleLabel.Parent = card
        
        local msgLabel = Instance.new("TextLabel")
        msgLabel.BackgroundTransparency = 1
        msgLabel.Font = FONT_R
        msgLabel.Text = msg or ""
        msgLabel.TextSize = 12
        msgLabel.TextColor3 = T.TextDim
        msgLabel.TextXAlignment = Enum.TextXAlignment.Left
        msgLabel.TextTruncate = Enum.TextTruncate.AtEnd
        msgLabel.Position = UDim2.fromOffset(34, 20)
        msgLabel.Size = UDim2.new(1, -34, 0, 16)
        msgLabel.Parent = card
        
        card.BackgroundTransparency = 1
        local tw = TweenService:Create(card, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = UDim2.new(1, 0, 0, 58),
            BackgroundTransparency = 0,
        })
        tw:Play()
        
        task.delay(4, function()
            if card.Parent then
                local tw2 = TweenService:Create(card, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Size = UDim2.new(1, 40, 0, 58),
                    BackgroundTransparency = 1,
                })
                tw2:Play()
                task.wait(0.25)
                card:Destroy()
            end
        end)
    end
    
    -- Main window - same as original but with A7OMIC branding
    local WIN_W, WIN_H = 680, 440
    win = Instance.new("Frame")
    win.Name = "Window"
    win.BackgroundColor3 = T.Bg
    win.AnchorPoint = Vector2.new(0.5, 0.5)
    win.Position = UDim2.fromScale(0.5, 0.5)
    win.Size = UDim2.fromOffset(WIN_W, WIN_H)
    win.ClipsDescendants = true
    win.Parent = gui
    
    local winCorner = Instance.new("UICorner")
    winCorner.CornerRadius = UDim.new(0, 14)
    winCorner.Parent = win
    
    local winStroke = Instance.new("UIStroke")
    winStroke.Color = T.Stroke
    winStroke.Transparency = 0.9
    winStroke.Thickness = 1
    winStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    winStroke.Parent = win
    
    -- Topbar
    local topbar = Instance.new("Frame")
    topbar.BackgroundTransparency = 1
    topbar.Size = UDim2.new(1, 0, 0, 48)
    topbar.Parent = win
    
    local titleIcon = Instance.new("ImageLabel")
    titleIcon.BackgroundTransparency = 1
    titleIcon.Size = UDim2.fromOffset(20, 20)
    titleIcon.Position = UDim2.fromOffset(18, 14)
    titleIcon.Image = "rbxassetid://12345678"
    titleIcon.ImageColor3 = T.Accent
    titleIcon.ScaleType = Enum.ScaleType.Fit
    titleIcon.Parent = topbar
    
    local titleLabel = Instance.new("TextLabel")
    titleLabel.BackgroundTransparency = 1
    titleLabel.Font = FONT_B
    titleLabel.Text = "A7OMIC"
    titleLabel.TextSize = 15
    titleLabel.TextColor3 = T.Text
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    titleLabel.Position = UDim2.fromOffset(46, 8)
    titleLabel.Size = UDim2.fromOffset(120, 18)
    titleLabel.Parent = topbar
    
    local subLabel = Instance.new("TextLabel")
    subLabel.BackgroundTransparency = 1
    subLabel.Font = FONT_R
    subLabel.Text = "Sell Lemons 🍋  •  v4.1"
    subLabel.TextSize = 11
    subLabel.TextColor3 = T.TextFaint
    subLabel.TextXAlignment = Enum.TextXAlignment.Left
    subLabel.Position = UDim2.fromOffset(46, 26)
    subLabel.Size = UDim2.fromOffset(160, 14)
    subLabel.Parent = topbar
    
    -- Status
    local statusDot = Instance.new("Frame")
    statusDot.BackgroundColor3 = T.TextFaint
    statusDot.AnchorPoint = Vector2.new(1, 0.5)
    statusDot.Position = UDim2.new(1, -160, 0.5, 0)
    statusDot.Size = UDim2.fromOffset(8, 8)
    statusDot.Parent = topbar
    local dotCorner = Instance.new("UICorner")
    dotCorner.CornerRadius = UDim.new(1, 0)
    dotCorner.Parent = statusDot
    
    local statusLbl = Instance.new("TextLabel")
    statusLbl.BackgroundTransparency = 1
    statusLbl.Font = FONT_M
    statusLbl.Text = "booting"
    statusLbl.TextSize = 11
    statusLbl.TextColor3 = T.TextDim
    statusLbl.TextXAlignment = Enum.TextXAlignment.Left
    statusLbl.AnchorPoint = Vector2.new(1, 0.5)
    statusLbl.Position = UDim2.new(1, -96, 0.5, 0)
    statusLbl.Size = UDim2.fromOffset(52, 14)
    statusLbl.Parent = topbar
    
    -- Window buttons
    local function winButton(iconName, xOff, hoverColor)
        local btn = Instance.new("TextButton")
        btn.BackgroundColor3 = T.Surface
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.AnchorPoint = Vector2.new(1, 0.5)
        btn.Position = UDim2.new(1, xOff, 0.5, 0)
        btn.Size = UDim2.fromOffset(28, 28)
        btn.Parent = topbar
        
        local btnCorner = Instance.new("UICorner")
        btnCorner.CornerRadius = UDim.new(0, 8)
        btnCorner.Parent = btn
        
        local ic = Instance.new("ImageLabel")
        ic.BackgroundTransparency = 1
        ic.Size = UDim2.fromOffset(14, 14)
        ic.AnchorPoint = Vector2.new(0.5, 0.5)
        ic.Position = UDim2.fromScale(0.5, 0.5)
        ic.Image = "rbxassetid://12345678"
        ic.ImageColor3 = T.TextDim
        ic.ScaleType = Enum.ScaleType.Fit
        ic.Parent = btn
        
        track(btn.MouseEnter:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                BackgroundColor3 = hoverColor or T.Elevated
            }):Play()
            TweenService:Create(ic, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                ImageColor3 = T.Text
            }):Play()
        end))
        track(btn.MouseLeave:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                BackgroundColor3 = T.Surface
            }):Play()
            TweenService:Create(ic, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                ImageColor3 = T.TextDim
            }):Play()
        end))
        return btn
    end
    
    local minBtn = winButton("minus", -52)
    local closeBtn = winButton("x", -16)
    
    -- Drag
    local function makeDraggable(handle, target)
        local dragging, dragStart, startPos = false, nil, nil
        track(handle.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = input.Position
                startPos = target.Position
            end
        end))
        track(handle.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
        end))
        track(UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
                local d = input.Position - dragStart
                target.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + d.X,
                    startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end))
    end
    makeDraggable(topbar, win)
    
    -- Sidebar
    local sidebar = Instance.new("Frame")
    sidebar.BackgroundColor3 = T.Surface
    sidebar.Position = UDim2.fromOffset(10, 56)
    sidebar.Size = UDim2.fromOffset(150, WIN_H - 56 - 10)
    sidebar.Parent = win
    
    local sidebarCorner = Instance.new("UICorner")
    sidebarCorner.CornerRadius = UDim.new(0, 12)
    sidebarCorner.Parent = sidebar
    
    local sidebarStroke = Instance.new("UIStroke")
    sidebarStroke.Color = T.Stroke
    sidebarStroke.Transparency = 0.94
    sidebarStroke.Thickness = 1
    sidebarStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    sidebarStroke.Parent = sidebar
    
    local userLabel = Instance.new("TextLabel")
    userLabel.BackgroundTransparency = 1
    userLabel.Font = FONT_R
    userLabel.TextSize = 10
    userLabel.Text = LP.Name
    userLabel.TextColor3 = T.TextFaint
    userLabel.TextTruncate = Enum.TextTruncate.AtEnd
    userLabel.AnchorPoint = Vector2.new(0.5, 1)
    userLabel.Position = UDim2.new(0.5, 0, 1, -10)
    userLabel.Size = UDim2.new(1, -20, 0, 12)
    userLabel.Parent = sidebar
    
    local content = Instance.new("Frame")
    content.BackgroundTransparency = 1
    content.Position = UDim2.fromOffset(170, 56)
    content.Size = UDim2.new(1, -180, 1, -66)
    content.Parent = win
    
    -- Tabs
    local tabs, tabOrder = {}, 0
    local activeTab = nil
    local tabIndicator = Instance.new("Frame")
    tabIndicator.BackgroundColor3 = T.Accent
    tabIndicator.Size = UDim2.fromOffset(3, 20)
    tabIndicator.Position = UDim2.fromOffset(0, 14)
    tabIndicator.Parent = sidebar
    tabIndicator.Visible = false
    local indCorner = Instance.new("UICorner")
    indCorner.CornerRadius = UDim.new(0, 2)
    indCorner.Parent = tabIndicator
    
    local function makePage()
        local page = Instance.new("ScrollingFrame")
        page.BackgroundTransparency = 1
        page.Size = UDim2.fromScale(1, 1)
        page.CanvasSize = UDim2.new()
        page.AutomaticCanvasSize = Enum.AutomaticSize.Y
        page.ScrollBarThickness = 3
        page.ScrollBarImageColor3 = T.Elevated2
        page.BorderSizePixel = 0
        page.Visible = false
        page.Parent = content
        
        local layout = Instance.new("UIListLayout")
        layout.Padding = UDim.new(0, 8)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Parent = page
        
        local pad = Instance.new("UIPadding")
        pad.PaddingTop = UDim.new(0, 2)
        pad.PaddingRight = UDim.new(0, 6)
        pad.PaddingBottom = UDim.new(0, 12)
        pad.PaddingLeft = UDim.new(0, 2)
        pad.Parent = page
        
        return page
    end
    
    local function addTab(name, iconName)
        tabOrder += 1
        local order = tabOrder
        local page = makePage()
        local btn = Instance.new("TextButton")
        btn.BackgroundColor3 = T.Surface
        btn.BackgroundTransparency = 1
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.Position = UDim2.fromOffset(8, 12 + (order - 1) * 42)
        btn.Size = UDim2.new(1, -16, 0, 36)
        btn.Parent = sidebar
        
        local btnCorner = Instance.new("UICorner")
        btnCorner.CornerRadius = UDim.new(0, 9)
        btnCorner.Parent = btn
        
        local ic = Instance.new("ImageLabel")
        ic.BackgroundTransparency = 1
        ic.Size = UDim2.fromOffset(17, 17)
        ic.Position = UDim2.fromOffset(11, 9)
        ic.Image = "rbxassetid://12345678"
        ic.ImageColor3 = T.TextDim
        ic.ScaleType = Enum.ScaleType.Fit
        ic.Parent = btn
        
        local lbl = Instance.new("TextLabel")
        lbl.BackgroundTransparency = 1
        lbl.Font = FONT_M
        lbl.Text = name
        lbl.TextSize = 13
        lbl.TextColor3 = T.TextDim
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Position = UDim2.fromOffset(38, 0)
        lbl.Size = UDim2.new(1, -38, 1, 0)
        lbl.Parent = btn
        
        local tab = { name = name, page = page, btn = btn, ic = ic, lbl = lbl, order = order }
        table.insert(tabs, tab)
        
        local function select()
            for _, t2 in ipairs(tabs) do
                t2.page.Visible = false
                TweenService:Create(t2.btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    BackgroundTransparency = 1
                }):Play()
                TweenService:Create(t2.ic, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    ImageColor3 = T.TextDim
                }):Play()
                TweenService:Create(t2.lbl, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    TextColor3 = T.TextDim
                }):Play()
            end
            activeTab = tab
            page.Visible = true
            TweenService:Create(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                BackgroundTransparency = 0,
                BackgroundColor3 = T.Elevated
            }):Play()
            TweenService:Create(ic, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                ImageColor3 = T.Accent
            }):Play()
            TweenService:Create(lbl, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                TextColor3 = T.Text
            }):Play()
            tabIndicator.Visible = true
            TweenService:Create(tabIndicator, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Position = UDim2.fromOffset(0, 12 + (order - 1) * 42 + 8)
            }):Play()
        end
        track(btn.MouseButton1Click:Connect(select))
        track(btn.MouseEnter:Connect(function()
            if activeTab ~= tab then
                TweenService:Create(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    BackgroundTransparency = 0.5,
                    BackgroundColor3 = T.Elevated
                }):Play()
            end
        end))
        track(btn.MouseLeave:Connect(function()
            if activeTab ~= tab then
                TweenService:Create(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    BackgroundTransparency = 1
                }):Play()
            end
        end))
        tab.select = select
        return page, tab
    end
    
    -- Build tabs
    local dashPage, dashTab = addTab("Dashboard", "layout-dashboard")
    local farmPage = addTab("Farm", "sprout")
    local prestigePage = addTab("Prestige", "crown")
    local settingsPage = addTab("Settings", "settings")
    
    -- ── Dashboard ──
    local function sectionLabel(page, text)
        local lbl = Instance.new("TextLabel")
        lbl.BackgroundTransparency = 1
        lbl.Font = FONT_B
        lbl.Text = string.upper(text)
        lbl.TextSize = 10
        lbl.TextColor3 = T.TextFaint
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Size = UDim2.new(1, 0, 0, 18)
        lbl.Parent = page
        return lbl
    end
    
    sectionLabel(dashPage, "Live stats")
    
    local statGrid = Instance.new("Frame")
    statGrid.BackgroundTransparency = 1
    statGrid.Size = UDim2.new(1, 0, 0, 148)
    statGrid.Parent = dashPage
    
    local gridLayout = Instance.new("UIGridLayout")
    gridLayout.CellSize = UDim2.new(0.5, -4, 0, 46)
    gridLayout.CellPadding = UDim2.fromOffset(8, 5)
    gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
    gridLayout.Parent = statGrid
    
    local statValues = {}
    local function statCard(iconName, label, color)
        local card = Instance.new("Frame")
        card.BackgroundColor3 = T.Surface
        card.Parent = statGrid
        
        local cardCorner = Instance.new("UICorner")
        cardCorner.CornerRadius = UDim.new(0, 10)
        cardCorner.Parent = card
        
        local cardStroke = Instance.new("UIStroke")
        cardStroke.Color = T.Stroke
        cardStroke.Transparency = 0.94
        cardStroke.Thickness = 1
        cardStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        cardStroke.Parent = card
        
        local ic = Instance.new("ImageLabel")
        ic.BackgroundTransparency = 1
        ic.Size = UDim2.fromOffset(16, 16)
        ic.Position = UDim2.fromOffset(12, 15)
        ic.Image = "rbxassetid://12345678"
        ic.ImageColor3 = color or T.Accent
        ic.ScaleType = Enum.ScaleType.Fit
        ic.Parent = card
        
        local lbl = Instance.new("TextLabel")
        lbl.BackgroundTransparency = 1
        lbl.Font = FONT_R
        lbl.Text = label
        lbl.TextSize = 10
        lbl.TextColor3 = T.TextFaint
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Position = UDim2.fromOffset(38, 8)
        lbl.Size = UDim2.new(1, -46, 0, 12)
        lbl.Parent = card
        
        local val = Instance.new("TextLabel")
        val.BackgroundTransparency = 1
        val.Font = FONT_B
        val.Text = "—"
        val.TextSize = 14
        val.TextColor3 = T.Text
        val.TextXAlignment = Enum.TextXAlignment.Left
        val.TextTruncate = Enum.TextTruncate.AtEnd
        val.Position = UDim2.fromOffset(38, 21)
        val.Size = UDim2.new(1, -46, 0, 18)
        val.Parent = card
        
        statValues[label] = val
        return card
    end
    
    statCard("circle-dollar-sign", "Cash", T.Accent)
    statCard("star", "Investors", T.Violet)
    statCard("refresh-cw", "Rebirths", T.Green)
    statCard("wallet", "Session earned", T.Blue)
    statCard("gauge", "Rate", T.Green)
    statCard("timer", "Race cooldown", T.TextDim)
    
    sectionLabel(dashPage, "Quick actions")
    
    local qa = Instance.new("Frame")
    qa.BackgroundTransparency = 1
    qa.Size = UDim2.new(1, 0, 0, 34)
    qa.Parent = dashPage
    
    local qaLayout = Instance.new("UIListLayout")
    qaLayout.FillDirection = Enum.FillDirection.Horizontal
    qaLayout.Padding = UDim.new(0, 8)
    qaLayout.SortOrder = Enum.SortOrder.LayoutOrder
    qaLayout.Parent = qa
    
    local FARM_KEYS = { "buyTiles", "upgradeEarners", "wakeEarners", "powers", "cashDrops", "phoneDeals", "minigame", "rebirth", "evolve" }
    
    local function quickBtn(text, iconName, accent, cb)
        local btn = Instance.new("TextButton")
        btn.BackgroundColor3 = accent and T.Accent or T.Surface
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.Size = UDim2.fromOffset(108, 34)
        btn.Parent = qa
        
        local btnCorner = Instance.new("UICorner")
        btnCorner.CornerRadius = UDim.new(0, 9)
        btnCorner.Parent = btn
        
        local btnStroke = Instance.new("UIStroke")
        btnStroke.Color = T.Stroke
        btnStroke.Transparency = accent and 0 or 0.92
        btnStroke.Thickness = 1
        btnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        btnStroke.Parent = btn
        
        local ic = Instance.new("ImageLabel")
        ic.BackgroundTransparency = 1
        ic.Size = UDim2.fromOffset(14, 14)
        ic.Position = UDim2.fromOffset(12, 10)
        ic.Image = "rbxassetid://12345678"
        ic.ImageColor3 = accent and T.AccentTxt or T.TextDim
        ic.ScaleType = Enum.ScaleType.Fit
        ic.Parent = btn
        
        local lbl = Instance.new("TextLabel")
        lbl.BackgroundTransparency = 1
        lbl.Font = FONT_B
        lbl.Text = text
        lbl.TextSize = 12
        lbl.TextColor3 = accent and T.AccentTxt or T.Text
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Position = UDim2.fromOffset(33, 0)
        lbl.Size = UDim2.new(1, -33, 1, 0)
        lbl.Parent = btn
        
        track(btn.MouseButton1Click:Connect(cb))
        track(btn.MouseEnter:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                BackgroundColor3 = accent and Color3.fromRGB(255, 220, 80) or T.Elevated
            }):Play()
        end))
        track(btn.MouseLeave:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                BackgroundColor3 = accent and T.Accent or T.Surface
            }):Play()
        end))
        return btn
    end
    
    quickBtn("Start all", "play", true, function()
        for _, k in ipairs(FARM_KEYS) do
            if Toggles[k] then Toggles[k].Set(true) end
        end
        toast("Farm started", #FARM_KEYS .. " features enabled", "play", T.Green)
    end)
    
    quickBtn("Stop all", "pause", false, function()
        for _, k in ipairs(FARM_KEYS) do
            if Toggles[k] then Toggles[k].Set(false) end
        end
        if Toggles.harvest then Toggles.harvest.Set(false) end
        if Toggles.ascend then Toggles.ascend.Set(false) end
        toast("Farm stopped", "All features disabled", "pause", T.Red)
    end)
    
    sectionLabel(dashPage, "Activity")
    
    local feedFrame = Instance.new("Frame")
    feedFrame.BackgroundColor3 = T.Surface
    feedFrame.Size = UDim2.new(1, 0, 0, 132)
    feedFrame.Parent = dashPage
    
    local feedCorner = Instance.new("UICorner")
    feedCorner.CornerRadius = UDim.new(0, 10)
    feedCorner.Parent = feedFrame
    
    local feedStroke = Instance.new("UIStroke")
    feedStroke.Color = T.Stroke
    feedStroke.Transparency = 0.94
    feedStroke.Thickness = 1
    feedStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    feedStroke.Parent = feedFrame
    
    local feedPad = Instance.new("UIPadding")
    feedPad.PaddingTop = UDim.new(0, 8)
    feedPad.PaddingRight = UDim.new(0, 12)
    feedPad.PaddingBottom = UDim.new(0, 8)
    feedPad.PaddingLeft = UDim.new(0, 12)
    feedPad.Parent = feedFrame
    
    local feedLayout = Instance.new("UIListLayout")
    feedLayout.Padding = UDim.new(0, 2)
    feedLayout.SortOrder = Enum.SortOrder.LayoutOrder
    feedLayout.Parent = feedFrame
    
    local feedLines = {}
    local feedCount = 0
    local MAX_FEED = 6
    
    local function log(text, color)
        if not alive then return end
        feedCount += 1
        local line = Instance.new("TextLabel")
        line.BackgroundTransparency = 1
        line.Font = FONT_R
        line.TextSize = 11
        line.Text = os.date("%H:%M:%S") .. "  " .. text
        line.TextColor3 = color or T.TextDim
        line.TextXAlignment = Enum.TextXAlignment.Left
        line.TextTruncate = Enum.TextTruncate.AtEnd
        line.Size = UDim2.new(1, 0, 0, 17)
        line.LayoutOrder = feedCount
        line.Parent = feedFrame
        
        table.insert(feedLines, line)
        if #feedLines > MAX_FEED then
            local old = table.remove(feedLines, 1)
            old:Destroy()
        end
    end
    log("A7OMIC v4.1 loaded", T.Accent)
    
    -- ── Farm tab ──
    Toggles = {}
    local function toggleRow(page, opt)
        local row = Instance.new("Frame")
        row.BackgroundColor3 = T.Surface
        row.Size = UDim2.new(1, 0, 0, 54)
        row.Parent = page
        
        local rowCorner = Instance.new("UICorner")
        rowCorner.CornerRadius = UDim.new(0, 10)
        rowCorner.Parent = row
        
        local rowStroke = Instance.new("UIStroke")
        rowStroke.Color = T.Stroke
        rowStroke.Transparency = 0.94
        rowStroke.Thickness = 1
        rowStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        rowStroke.Parent = row
        
        -- Icon background
        local iconBg = Instance.new("Frame")
        iconBg.BackgroundColor3 = T.Elevated
        iconBg.Position = UDim2.fromOffset(12, 11)
        iconBg.Size = UDim2.fromOffset(32, 32)
        iconBg.Parent = row
        
        local iconBgCorner = Instance.new("UICorner")
        iconBgCorner.CornerRadius = UDim.new(0, 8)
        iconBgCorner.Parent = iconBg
        
        local ic = Instance.new("ImageLabel")
        ic.BackgroundTransparency = 1
        ic.Size = UDim2.fromOffset(17, 17)
        ic.AnchorPoint = Vector2.new(0.5, 0.5)
        ic.Position = UDim2.fromScale(0.5, 0.5)
        ic.Image = "rbxassetid://12345678"
        ic.ImageColor3 = opt.iconColor or T.TextDim
        ic.ScaleType = Enum.ScaleType.Fit
        ic.Parent = iconBg
        
        local titleLbl = Instance.new("TextLabel")
        titleLbl.BackgroundTransparency = 1
        titleLbl.Font = FONT_M
        titleLbl.Text = opt.title
        titleLbl.TextSize = 13
        titleLbl.TextColor3 = opt.danger and T.Red or T.Text
        titleLbl.TextXAlignment = Enum.TextXAlignment.Left
        titleLbl.Position = UDim2.fromOffset(54, 10)
        titleLbl.Size = UDim2.new(1, -120, 0, 16)
        titleLbl.Parent = row
        
        local descLbl = Instance.new("TextLabel")
        descLbl.BackgroundTransparency = 1
        descLbl.Font = FONT_R
        descLbl.Text = opt.desc or ""
        descLbl.TextSize = 11
        descLbl.TextColor3 = T.TextFaint
        descLbl.TextXAlignment = Enum.TextXAlignment.Left
        descLbl.TextTruncate = Enum.TextTruncate.AtEnd
        descLbl.Position = UDim2.fromOffset(54, 28)
        descLbl.Size = UDim2.new(1, -120, 0, 14)
        descLbl.Parent = row
        
        local onColor = opt.danger and T.Red or T.Accent
        
        local pill = Instance.new("Frame")
        pill.BackgroundColor3 = T.Elevated2
        pill.AnchorPoint = Vector2.new(1, 0.5)
        pill.Position = UDim2.new(1, -14, 0.5, 0)
        pill.Size = UDim2.fromOffset(40, 22)
        pill.Parent = row
        
        local pillCorner = Instance.new("UICorner")
        pillCorner.CornerRadius = UDim.new(1, 0)
        pillCorner.Parent = pill
        
        local knob = Instance.new("Frame")
        knob.BackgroundColor3 = Color3.fromRGB(200, 205, 215)
        knob.Position = UDim2.fromOffset(3, 3)
        knob.Size = UDim2.fromOffset(16, 16)
        knob.Parent = pill
        
        local knobCorner = Instance.new("UICorner")
        knobCorner.CornerRadius = UDim.new(1, 0)
        knobCorner.Parent = knob
        
        local function render(v, instant)
            local ti = instant and TweenInfo.new(0) or TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            TweenService:Create(pill, ti, {
                BackgroundColor3 = v and onColor or T.Elevated2
            }):Play()
            TweenService:Create(knob, ti, {
                Position = v and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3),
                BackgroundColor3 = v and (opt.danger and Color3.fromRGB(255, 235, 235) or T.AccentTxt) or Color3.fromRGB(200, 205, 215),
            }):Play()
            TweenService:Create(ic, ti, {
                ImageColor3 = v and onColor or (opt.iconColor or T.TextDim)
            }):Play()
        end
        render(State[opt.key], true)
        
        local function set(v)
            if opt.confirm and v and not opt._confirmed then
                opt._confirmed = true
                toast("Are you sure?", "Click again within 3s to enable " .. opt.title, "crown", T.Red)
                task.delay(3, function() opt._confirmed = false end)
                return
            end
            State[opt.key] = v
            render(v)
            queueSave()
            if opt.onChange then opt.onChange(v) end
        end
        
        local hit = Instance.new("TextButton")
        hit.BackgroundTransparency = 1
        hit.Text = ""
        hit.Size = UDim2.fromScale(1, 1)
        hit.Parent = row
        
        track(hit.MouseButton1Click:Connect(function() set(not State[opt.key]) end))
        track(hit.MouseEnter:Connect(function()
            TweenService:Create(row, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                BackgroundColor3 = T.Elevated
            }):Play()
        end))
        track(hit.MouseLeave:Connect(function()
            TweenService:Create(row, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                BackgroundColor3 = T.Surface
            }):Play()
        end))
        
        Toggles[opt.key] = { Set = function(v) set(v) end, Render = render }
        return row
    end
    
    local function sliderRow(page, opt)
        local row = Instance.new("Frame")
        row.BackgroundColor3 = T.Surface
        row.Size = UDim2.new(1, 0, 0, 68)
        row.Parent = page
        
        local rowCorner = Instance.new("UICorner")
        rowCorner.CornerRadius = UDim.new(0, 10)
        rowCorner.Parent = row
        
        local rowStroke = Instance.new("UIStroke")
        rowStroke.Color = T.Stroke
        rowStroke.Transparency = 0.94
        rowStroke.Thickness = 1
        rowStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        rowStroke.Parent = row
        
        local iconBg = Instance.new("Frame")
        iconBg.BackgroundColor3 = T.Elevated
        iconBg.Position = UDim2.fromOffset(12, 18)
        iconBg.Size = UDim2.fromOffset(32, 32)
        iconBg.Parent = row
        
        local iconBgCorner = Instance.new("UICorner")
        iconBgCorner.CornerRadius = UDim.new(0, 8)
        iconBgCorner.Parent = iconBg
        
        local ic = Instance.new("ImageLabel")
        ic.BackgroundTransparency = 1
        ic.Size = UDim2.fromOffset(17, 17)
        ic.AnchorPoint = Vector2.new(0.5, 0.5)
        ic.Position = UDim2.fromScale(0.5, 0.5)
        ic.Image = "rbxassetid://12345678"
        ic.ImageColor3 = T.TextDim
        ic.ScaleType = Enum.ScaleType.Fit
        ic.Parent = iconBg
        
        local titleLbl = Instance.new("TextLabel")
        titleLbl.BackgroundTransparency = 1
        titleLbl.Font = FONT_M
        titleLbl.Text = opt.title
        titleLbl.TextSize = 13
        titleLbl.TextColor3 = T.Text
        titleLbl.TextXAlignment = Enum.TextXAlignment.Left
        titleLbl.Position = UDim2.fromOffset(54, 8)
        titleLbl.Size = UDim2.new(1, -120, 0, 16)
        titleLbl.Parent = row
        
        local descLbl = Instance.new("TextLabel")
        descLbl.BackgroundTransparency = 1
        descLbl.Font = FONT_R
        descLbl.Text = opt.desc or ""
        descLbl.TextSize = 11
        descLbl.TextColor3 = T.TextFaint
        descLbl.TextXAlignment = Enum.TextXAlignment.Left
        descLbl.TextTruncate = Enum.TextTruncate.AtEnd
        descLbl.Position = UDim2.fromOffset(54, 26)
        descLbl.Size = UDim2.new(1, -120, 0, 14)
        descLbl.Parent = row
        
        local valLbl = Instance.new("TextLabel")
        valLbl.BackgroundTransparency = 1
        valLbl.Font = FONT_B
        valLbl.TextSize = 12
        valLbl.TextColor3 = T.Accent
        valLbl.Text = tostring(State[opt.key])
        valLbl.TextXAlignment = Enum.TextXAlignment.Right
        valLbl.AnchorPoint = Vector2.new(1, 0)
        valLbl.Position = UDim2.new(1, -14, 0, 12)
        valLbl.Size = UDim2.fromOffset(80, 16)
        valLbl.Parent = row
        
        local trackBar = Instance.new("Frame")
        trackBar.BackgroundColor3 = T.Elevated2
        trackBar.Position = UDim2.fromOffset(54, 50)
        trackBar.Size = UDim2.new(1, -70, 0, 5)
        trackBar.Parent = row
        
        local trackCorner = Instance.new("UICorner")
        trackCorner.CornerRadius = UDim.new(1, 0)
        trackCorner.Parent = trackBar
        
        local fill = Instance.new("Frame")
        fill.BackgroundColor3 = T.Accent
        fill.Size = UDim2.fromScale(0, 1)
        fill.Parent = trackBar
        
        local fillCorner = Instance.new("UICorner")
        fillCorner.CornerRadius = UDim.new(1, 0)
        fillCorner.Parent = fill
        
        local knob = Instance.new("Frame")
        knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        knob.AnchorPoint = Vector2.new(0.5, 0.5)
        knob.Position = UDim2.new(0, 0, 0.5, 0)
        knob.Size = UDim2.fromOffset(13, 13)
        knob.Parent = trackBar
        
        local knobCorner = Instance.new("UICorner")
        knobCorner.CornerRadius = UDim.new(1, 0)
        knobCorner.Parent = knob
        
        local knobStroke = Instance.new("UIStroke")
        knobStroke.Color = T.Stroke
        knobStroke.Transparency = 0.7
        knobStroke.Thickness = 1
        knobStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        knobStroke.Parent = knob
        
        local function render(v)
            local a = (v - opt.min) / (opt.max - opt.min)
            fill.Size = UDim2.fromScale(a, 1)
            knob.Position = UDim2.new(a, 0, 0.5, 0)
            valLbl.Text = tostring(v) .. (opt.suffix or "")
        end
        render(State[opt.key])
        
        local draggingSlider = false
        local function applyFromX(x)
            local a = math.clamp((x - trackBar.AbsolutePosition.X) / trackBar.AbsoluteSize.X, 0, 1)
            local v = math.floor(opt.min + a * (opt.max - opt.min) + 0.5)
            if v ~= State[opt.key] then
                State[opt.key] = v
                render(v)
                queueSave()
                if opt.onChange then opt.onChange(v) end
            end
        end
        
        local hit = Instance.new("TextButton")
        hit.BackgroundTransparency = 1
        hit.Text = ""
        hit.Position = UDim2.fromOffset(48, 38)
        hit.Size = UDim2.new(1, -58, 0, 26)
        hit.Parent = row
        
        track(hit.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
                draggingSlider = true
                applyFromX(input.Position.X)
            end
        end))
        track(UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then draggingSlider = false end
        end))
        track(UserInputService.InputChanged:Connect(function(input)
            if draggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
                applyFromX(input.Position.X)
            end
        end))
        return row
    end
    
    local function buttonRow(page, opt)
        local row = Instance.new("Frame")
        row.BackgroundColor3 = T.Surface
        row.Size = UDim2.new(1, 0, 0, 54)
        row.Parent = page
        
        local rowCorner = Instance.new("UICorner")
        rowCorner.CornerRadius = UDim.new(0, 10)
        rowCorner.Parent = row
        
        local rowStroke = Instance.new("UIStroke")
        rowStroke.Color = T.Stroke
        rowStroke.Transparency = 0.94
        rowStroke.Thickness = 1
        rowStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        rowStroke.Parent = row
        
        local iconBg = Instance.new("Frame")
        iconBg.BackgroundColor3 = T.Elevated
        iconBg.Position = UDim2.fromOffset(12, 11)
        iconBg.Size = UDim2.fromOffset(32, 32)
        iconBg.Parent = row
        
        local iconBgCorner = Instance.new("UICorner")
        iconBgCorner.CornerRadius = UDim.new(0, 8)
        iconBgCorner.Parent = iconBg
        
        local ic = Instance.new("ImageLabel")
        ic.BackgroundTransparency = 1
        ic.Size = UDim2.fromOffset(17, 17)
        ic.AnchorPoint = Vector2.new(0.5, 0.5)
        ic.Position = UDim2.fromScale(0.5, 0.5)
        ic.Image = "rbxassetid://12345678"
        ic.ImageColor3 = opt.danger and T.Red or T.TextDim
        ic.ScaleType = Enum.ScaleType.Fit
        ic.Parent = iconBg
        
        local titleLbl = Instance.new("TextLabel")
        titleLbl.BackgroundTransparency = 1
        titleLbl.Font = FONT_M
        titleLbl.Text = opt.title
        titleLbl.TextSize = 13
        titleLbl.TextColor3 = opt.danger and T.Red or T.Text
        titleLbl.TextXAlignment = Enum.TextXAlignment.Left
        titleLbl.Position = UDim2.fromOffset(54, 10)
        titleLbl.Size = UDim2.new(1, -120, 0, 16)
        titleLbl.Parent = row
        
        local descLbl = Instance.new("TextLabel")
        descLbl.BackgroundTransparency = 1
        descLbl.Font = FONT_R
        descLbl.Text = opt.desc or ""
        descLbl.TextSize = 11
        descLbl.TextColor3 = T.TextFaint
        descLbl.TextXAlignment = Enum.TextXAlignment.Left
        descLbl.TextTruncate = Enum.TextTruncate.AtEnd
        descLbl.Position = UDim2.fromOffset(54, 28)
        descLbl.Size = UDim2.new(1, -120, 0, 14)
        descLbl.Parent = row
        
        local hit = Instance.new("TextButton")
        hit.BackgroundTransparency = 1
        hit.Text = ""
        hit.Size = UDim2.fromScale(1, 1)
        hit.Parent = row
        
        track(hit.MouseButton1Click:Connect(opt.onClick))
        track(hit.MouseEnter:Connect(function()
            TweenService:Create(row, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                BackgroundColor3 = opt.danger and Color3.fromRGB(60, 25, 25) or T.Elevated
            }):Play()
        end))
        track(hit.MouseLeave:Connect(function()
            TweenService:Create(row, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                BackgroundColor3 = T.Surface
            }):Play()
        end))
        return row
    end
    
    -- ── Build farm tab ──
    sectionLabel(farmPage, "Economy")
    toggleRow(farmPage, { key = "buyTiles", icon = "shopping-cart", title = "Auto Buy Tiles",
        desc = "Purchases every unlocked tycoon tile" })
    toggleRow(farmPage, { key = "upgradeEarners", icon = "trending-up", title = "Auto Upgrade Earners",
        desc = "Bulk-buys as many levels as affordable" })
    toggleRow(farmPage, { key = "wakeEarners", icon = "alarm-clock", title = "Auto Wake Earners",
        desc = "Keeps manual machines running" })
    toggleRow(farmPage, { key = "powers", icon = "zap", title = "Auto Upgrade Powers",
        desc = "Spends investors on power levels" })
    sectionLabel(farmPage, "Income")
    toggleRow(farmPage, { key = "cashDrops", icon = "hand-coins", title = "Auto Collect Cash Drops",
        desc = "Redeems drops instantly, no walking" })
    toggleRow(farmPage, { key = "phoneDeals", icon = "phone", title = "Auto Phone Deals",
        desc = "Accepts lucrative phone offers" })
    toggleRow(farmPage, { key = "minigame", icon = "gamepad-2", title = "Auto Race Minigame",
        desc = "Instant 1st place reward (~5 min CD)" })
    toggleRow(farmPage, { key = "harvest", icon = "citrus", title = "Auto Harvest Lemons",
        desc = "⚠ Teleports your character to fruit" })
    
    -- ── Build prestige tab ──
    sectionLabel(prestigePage, "Prestige Loops")
    toggleRow(prestigePage, { key = "rebirth", icon = "refresh-cw", title = "Auto Rebirth",
        desc = "Rebirths when investors are available" })
    toggleRow(prestigePage, { key = "evolve", icon = "dna", title = "Auto Evolve",
        desc = "Evolves at 100% progress" })
    sectionLabel(prestigePage, "Danger Zone")
    toggleRow(prestigePage, { key = "ascend", icon = "crown", title = "Auto Ascend", danger = true, confirm = true,
        desc = "RESETS ALL PROGRESS — double-click to arm" })
    
    -- ── Build settings tab ──
    sectionLabel(settingsPage, "Player")
    toggleRow(settingsPage, { key = "antiAfk", icon = "shield-check", title = "Anti-AFK",
        desc = "Blocks the 20-minute idle kick" })
    toggleRow(settingsPage, { key = "wsEnabled", icon = "footprints", title = "WalkSpeed Override",
        desc = "Applies the speed below every frame" })
    sliderRow(settingsPage, { key = "wsValue", icon = "gauge", title = "WalkSpeed", min = 16, max = 120,
        desc = "Drag to adjust", suffix = " studs/s" })
    sectionLabel(settingsPage, "Interface")
    buttonRow(settingsPage, { icon = "move", title = "Toggle UI  —  RightShift",
        desc = "Hide / show this window", onClick = function() end })
    buttonRow(settingsPage, { icon = "power", title = "Unload A7OMIC", danger = true,
        desc = "Removes the GUI and stops all loops",
        onClick = function()
            if getgenv().A7OMIC then
                getgenv().A7OMIC.Destroy()
            end
        end })
    
    -- ── Minimize bubble ──
    local bubble = Instance.new("TextButton")
    bubble.BackgroundColor3 = T.Accent
    bubble.Text = ""
    bubble.AutoButtonColor = false
    bubble.Visible = false
    bubble.AnchorPoint = Vector2.new(0, 0.5)
    bubble.Position = UDim2.new(0, 16, 0.5, 0)
    bubble.Size = UDim2.fromOffset(48, 48)
    bubble.Parent = gui
    
    local bubbleCorner = Instance.new("UICorner")
    bubbleCorner.CornerRadius = UDim.new(1, 0)
    bubbleCorner.Parent = bubble
    
    local bubbleStroke = Instance.new("UIStroke")
    bubbleStroke.Color = T.Stroke
    bubbleStroke.Transparency = 0.6
    bubbleStroke.Thickness = 1
    bubbleStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    bubbleStroke.Parent = bubble
    
    local bubbleIc = Instance.new("ImageLabel")
    bubbleIc.BackgroundTransparency = 1
    bubbleIc.Size = UDim2.fromOffset(24, 24)
    bubbleIc.AnchorPoint = Vector2.new(0.5, 0.5)
    bubbleIc.Position = UDim2.fromScale(0.5, 0.5)
    bubbleIc.Image = "rbxassetid://12345678"
    bubbleIc.ImageColor3 = T.AccentTxt
    bubbleIc.ScaleType = Enum.ScaleType.Fit
    bubbleIc.Parent = bubble
    
    makeDraggable(bubble, bubble)
    
    local minimized = false
    local function setMinimized(v)
        minimized = v
        if v then
            TweenService:Create(win, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Size = UDim2.fromOffset(WIN_W, 0)
            }):Play()
            task.delay(0.2, function() if minimized then win.Visible = false end end)
            bubble.Visible = true
            bubble.Size = UDim2.fromOffset(0, 0)
            TweenService:Create(bubble, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                Size = UDim2.fromOffset(48, 48)
            }):Play()
        else
            win.Visible = true
            TweenService:Create(win, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                Size = UDim2.fromOffset(WIN_W, WIN_H)
            }):Play()
            bubble.Visible = false
        end
    end
    
    track(minBtn.MouseButton1Click:Connect(function() setMinimized(true) end))
    local bubbleDownPos
    track(bubble.MouseButton1Down:Connect(function(x, y) bubbleDownPos = Vector2.new(x, y) end))
    track(bubble.MouseButton1Up:Connect(function(x, y)
        if bubbleDownPos and (Vector2.new(x, y) - bubbleDownPos).Magnitude < 6 then
            setMinimized(false)
        end
    end))
    track(UserInputService.InputBegan:Connect(function(input, gpe)
        if gpe then return end
        if input.KeyCode == Enum.KeyCode.RightShift then
            if minimized then
                setMinimized(false)
            else
                gui.Enabled = not gui.Enabled
            end
        end
    end))
    
    track(closeBtn.MouseButton1Click:Connect(function() setMinimized(true) end))
    
    -- Open animation
    win.Size = UDim2.fromOffset(WIN_W, 0)
    TweenService:Create(win, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = UDim2.fromOffset(WIN_W, WIN_H)
    }):Play()
    
    dashTab.select()
    print("[A7OMIC] UI built")
    
    return {
        win = win,
        toast = toast,
        log = log,
        statValues = statValues,
        feedFrame = feedFrame,
        gui = gui,
    }
end

-- ══════════════ Initialize UI ══════════════
local UI
task.spawn(function()
    -- Wait a bit for WindUI to load, then use it, otherwise fallback
    task.wait(0.5)
    if WindUI then
        UI = setupUI()
    else
        UI = setupManualUI()
    end
    
    if UI then
        toast = UI.toast or toast
        log = UI.log or log
        statValues = UI.statValues or statValues
        feedFrame = UI.feedFrame or feedFrame
    end
end)

-- ══════════════ Engine state ══════════════
local G = {}
local bootDone = false
local lastErr, lastErrAt = nil, 0

local function reportErr(tag, err)
    local key = tag .. tostring(err)
    if key == lastErr and os.clock() - lastErrAt < 10 then return end
    lastErr, lastErrAt = key, os.clock()
    log("⚠ " .. tag .. ": " .. tostring(err):sub(1, 80), T.Red)
end

local function tryRequireAsync(label, timeout, getter)
    local done, val = false, nil
    task.spawn(function()
        local ok, m = pcall(getter)
        if ok then val = m end
        done = true
    end)
    local t0 = os.clock()
    while not done and os.clock() - t0 < (timeout or 3) do
        task.wait(0.1)
    end
    if not done then print("[A7OMIC] require TIMEOUT: " .. label) end
    return val
end

local POWER_NAMES = { "UpgradeStack", "BuyNext", "Manage", "WalkSpeed", "ClickFruitValue" }

local function fmt(v)
    if v == nil then return "—" end
    if G.Huge then
        local ok, s = pcall(G.Huge.formatAbbreviated, v)
        if ok and s then return tostring(s) end
    end
    return tostring(v)
end

-- fresh handles every call — tycoon instance changes on respawn
local function ctx()
    if not G.Tycoon then return nil end
    local ok, c = pcall(function()
        local t = G.Tycoon.getLocal()
        if not t then return nil end
        return {
            t    = t,
            inst = t.Instance,
            bal  = G.CompBalances and t:GetComponent(G.CompBalances) or nil,
            reb  = G.CompRebirth and t:GetComponent(G.CompRebirth) or nil,
            evo  = G.CompEvolution and t:GetComponent(G.CompEvolution) or nil,
            asc  = G.CompAscension and t:GetComponent(G.CompAscension) or nil,
            pow  = G.CompPowers and t:GetComponent(G.CompPowers) or nil,
            pho  = G.CompPhone and t:GetComponent(G.CompPhone) or nil,
        }
    end)
    if ok then return c end
    return nil
end

local function tycoonRemotes(c)
    if c and c.inst then
        local r = c.inst:FindFirstChild("Remotes")
        if r then return r end
    end
    return nil
end

-- ── Feature: buy tiles ──
local function runBuyTiles(c)
    if not c then return end
    local bought = 0
    for _, inst in ipairs(CollectionService:GetTagged("Tycoon.Purchase")) do
        if bought >= 6 then break end
        if inst:IsDescendantOf(c.inst)
        and inst:GetAttribute("Shown") == true
        and inst:GetAttribute("Purchased") ~= true then
            local rf = inst:FindFirstChild("Purchase")
            if rf and rf:IsA("RemoteFunction") then
                task.spawn(function()
                    local ok, res = pcall(function() return rf:InvokeServer(false) end)
                    if ok and res == true then
                        log("Bought tile: " .. inst.Name, T.Green)
                    end
                end)
                bought += 1
            end
        end
    end
end

-- ── Feature: upgrade earners ──
local earnerBulk = {}
local function runUpgradeEarners(c)
    if not c then return end
    for _, inst in ipairs(CollectionService:GetTagged("Tycoon.Earner")) do
        if inst:IsDescendantOf(c.inst) then
            local rf = inst:FindFirstChild("Upgrade")
            if rf and rf:IsA("RemoteFunction") then
                task.spawn(function()
                    local total = 0
                    local count = earnerBulk[inst] or 1
                    while alive and State.upgradeEarners do
                        local ok = pcall(function() return rf:InvokeServer(count) end)
                        if ok then
                            total += count
                            count *= 2
                        else
                            count = math.max(1, math.floor(count / 2))
                            break
                        end
                        if total > 4096 then break end
                        task.wait()
                    end
                    earnerBulk[inst] = math.max(1, math.floor(count / 2))
                    if total > 0 then
                        log(("Upgraded %s +%d levels"):format(inst.Name, total), T.Green)
                    end
                end)
            end
        end
    end
end

-- ── Feature: wake earners ──
local function runWakeEarners(c)
    if not c then return end
    local remotes = tycoonRemotes(c)
    if not remotes then return end
    local rf = remotes:FindFirstChild("WakeIncomeStream")
    if not rf then return end
    for _, inst in ipairs(CollectionService:GetTagged("Tycoon.Earner")) do
        if inst:IsDescendantOf(c.inst) then
            task.spawn(function() pcall(function() rf:InvokeServer(inst.Name) end) end)
        end
    end
end

-- ── Feature: powers ──
local function runPowers(c)
    if not c then return end
    if c.pow and c.bal then
        local ok, investors = pcall(function() return c.bal:GetInvestors() end)
        if ok then
            for _, name in ipairs(POWER_NAMES) do
                pcall(function()
                    local lvl, max = c.pow:GetLevel(name), c.pow:GetMaxLevel(name)
                    if lvl and max and lvl < max then
                        local price = c.pow:GetUpgradePrice(name)
                        if price and price <= investors then
                            c.pow:UpgradeAsync(name)
                            log("Power up: " .. name, T.Violet)
                        end
                    end
                end)
            end
            return
        end
    end
    local remotes = tycoonRemotes(c)
    local rf = remotes and remotes:FindFirstChild("UpgradePowerLevel")
    if rf then
        for _, name in ipairs(POWER_NAMES) do
            task.spawn(function() pcall(function() rf:InvokeServer(name) end) end)
        end
    end
end

-- ── Feature: phone deals ──
local function runPhone(c)
    if not c then return end
    if c.pho then
        local handled = pcall(function()
            if c.pho:GetCurrentOffer() ~= nil then
                c.pho:AcceptOffer()
                log("Accepted phone deal", T.Green)
            end
        end)
        if handled then return end
    end
    local remotes = tycoonRemotes(c)
    local re = remotes and remotes:FindFirstChild("PhoneOffer")
    if re and re:IsA("RemoteEvent") then
        pcall(function() re:FireServer("Accept") end)
    end
end

-- ── Feature: rebirth / evolve / ascend ──
local function runRebirth(c)
    if not c then return end
    if c.reb and G.Huge then
        local eligible = false
        pcall(function() eligible = G.Huge.one < c.reb:GetPotentialInvestors() end)
        if not eligible then return end
    end
    local remotes = tycoonRemotes(c)
    local rf = remotes and remotes:FindFirstChild("Rebirth")
    if rf then
        task.spawn(function() pcall(function() rf:InvokeServer() end) end)
    end
end

local function runEvolve(c)
    if not c then return end
    if c.evo then
        local eligible = true
        pcall(function() eligible = (c.evo:GetEvolutionProgress() or 0) >= 1 end)
        if not eligible then return end
    end
    local remotes = tycoonRemotes(c)
    local rf = remotes and remotes:FindFirstChild("Evolve")
    if rf then
        task.spawn(function() pcall(function() rf:InvokeServer() end) end)
    end
end

local function runAscend(c)
    if not c then return end
    if c.asc then
        local eligible = false
        pcall(function() eligible = (c.asc:GetAscension() or 0) >= 1 and c.asc:IsDiscovered() end)
        if not eligible then return end
    end
    local remotes = tycoonRemotes(c)
    local rf = remotes and remotes:FindFirstChild("Ascend")
    if rf then
        task.spawn(function() pcall(function() rf:InvokeServer() end) end)
    end
end

-- ── Feature: race minigame ──
local raceNext = 0
local function runMinigame()
    if not G.raceStart or not G.raceEnd then return end
    if os.clock() < raceNext then return end
    raceNext = os.clock() + 20
    task.spawn(function()
        local ok, res = pcall(function() return G.raceStart:InvokeServer() end)
        if ok and res ~= nil then
            task.wait(0.4)
            pcall(function() G.raceEnd:InvokeServer(1) end)
            raceNext = os.clock() + 310
            log("Race minigame: 1st place claimed 🏆", T.Accent)
            toast("Minigame reward", "Fake 1st place payout collected", "trophy", T.Accent)
        end
    end)
end

-- ── Feature: harvest lemons ──
local harvestIdx = 0
local function collectFruit(c)
    local cds = {}
    for _, tree in ipairs(workspace:GetChildren()) do
        if tree.Name == "LemonTree" then
            for _, d in ipairs(tree:GetDescendants()) do
                if d:IsA("ClickDetector") then table.insert(cds, d) end
            end
        end
    end
    if c and c.inst then
        for _, d in ipairs(c.inst:GetDescendants()) do
            if d:IsA("ClickDetector") and d.Parent and d.Parent.Name == "ClickPart" then
                table.insert(cds, d)
            end
        end
    end
    return cds
end

local function runHarvest(c)
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local cds = collectFruit(c)
    if #cds == 0 then return end
    harvestIdx = (harvestIdx % #cds) + 1
    local target = cds[harvestIdx]
    local part = target.Parent
    if not (part and part:IsA("BasePart")) then return end
    hrp.CFrame = part.CFrame + Vector3.new(0, 3, 0)
    task.wait(0.15)
    local pos = hrp.Position
    for _, cd in ipairs(cds) do
        local p = cd.Parent
        if p and p:IsA("BasePart") and (p.Position - pos).Magnitude <= 15 then
            pcall(function() fireclickdetector(cd) end)
        end
    end
    harvestIdx = harvestIdx + 7
end

-- ── Anti-AFK ──
track(LP.Idled:Connect(function()
    if State.antiAfk then
        pcall(function()
            local vu = game:GetService("VirtualUser")
            vu:CaptureController()
            vu:ClickButton2(Vector2.new())
        end)
    end
end))

-- ── WalkSpeed enforce ──
track(RunService.Heartbeat:Connect(function()
    if State.wsEnabled and alive then
        local char = LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.WalkSpeed ~= State.wsValue then hum.WalkSpeed = State.wsValue end
    end
end))

-- ── Scheduler ──
local features = {
    { key = "buyTiles",       fn = runBuyTiles,       every = 1.2 },
    { key = "upgradeEarners", fn = runUpgradeEarners, every = 2.0 },
    { key = "wakeEarners",    fn = runWakeEarners,    every = 5.0 },
    { key = "powers",         fn = runPowers,         every = 3.0 },
    { key = "phoneDeals",     fn = runPhone,          every = 4.0 },
    { key = "rebirth",        fn = runRebirth,        every = 5.0 },
    { key = "evolve",         fn = runEvolve,         every = 5.0 },
    { key = "ascend",         fn = runAscend,         every = 10.0 },
    { key = "minigame",       fn = runMinigame,       every = 5.0 },
    { key = "harvest",        fn = runHarvest,        every = 1.0 },
}
for _, f in ipairs(features) do f.nextRun = 0 end

-- ══════════════ Boot + loops ────────────────────────
task.spawn(function()
    G.Tycoon = tryRequireAsync("Tycoon", 3, function() return require(RS.Modules.Tycoon.Tycoon) end)
    G.Huge   = tryRequireAsync("Huge", 3, function() return require(RS.Modules.Huge) end)
    G.CompBalances  = tryRequireAsync("Balances", 3, function() return require(RS.Modules.Tycoon.Component.TycoonBalances) end)
    G.CompRebirth   = tryRequireAsync("Rebirth", 3, function() return require(RS.Modules.Tycoon.Component.Client.ClientTycoonRebirth) end)
    G.CompEvolution = tryRequireAsync("Evolution", 3, function() return require(RS.Modules.Tycoon.Component.Client.ClientTycoonEvolution) end)
    G.CompAscension = tryRequireAsync("Ascension", 3, function() return require(RS.Modules.Tycoon.Component.Client.ClientTycoonAscension) end)
    G.CompPowers    = tryRequireAsync("Powers", 3, function() return require(RS.Modules.Tycoon.Component.Client.ClientTycoonPowers) end)
    G.CompPhone     = tryRequireAsync("Phone", 3, function() return require(RS.Modules.Tycoon.Component.Client.ClientTycoonPhoneOffers) end)
    local RemoteRequest = tryRequireAsync("RemoteRequest", 3, function() return require(RS.Core.RemoteRequest) end)
    local RemoteSignal  = tryRequireAsync("RemoteSignal", 3, function() return require(RS.Core.RemoteSignal) end)

    if RemoteRequest then
        pcall(function() G.raceStart = RemoteRequest.new("MinigameRaceService.Start") end)
        pcall(function() G.raceEnd = RemoteRequest.new("MinigameRaceService.End") end)
        pcall(function() G.redeem = RemoteRequest.new("CashDropService.Redeem") end)
    end
    if RemoteSignal and G.redeem then
        pcall(function()
            local sig = RemoteSignal.new("CashDropService.New")
            local connFn
            for _, m in ipairs({ "Connect", "connect" }) do
                local okI, f = pcall(function() return sig[m] end)
                if okI and type(f) == "function" then connFn = f break end
            end
            if connFn then
                track(connFn(sig, function(id)
                    if State.cashDrops and alive then
                        task.wait(0.2)
                        pcall(function() G.redeem:InvokeServer(id) end)
                        log("Cash drop redeemed", T.Green)
                    end
                end))
                print("[A7OMIC] cash drop listener attached")
            end
        end)
    end

    local loaded = 0
    for _ in pairs(G) do loaded += 1 end
    bootDone = true
    print("[A7OMIC] boot done, modules loaded: " .. loaded)
    log("Engine ready (" .. loaded .. " modules)", T.Green)

    while alive do
        local now = os.clock()
        local c = nil
        for _, f in ipairs(features) do
            if State[f.key] and now >= f.nextRun then
                if c == nil then c = ctx() or false end
                f.nextRun = now + f.every
                if c then
                    local ok, err = pcall(f.fn, c)
                    if not ok then reportErr(f.key, err) end
                end
            end
        end
        task.wait(0.25)
    end
end)

-- ── Stats loop ──
task.spawn(function()
    local lastCash, earned = nil, nil
    local windowEarned, windowT, rateStr = nil, os.clock(), "…"
    local lastRebirths, lastEvolves, lastAscension = nil, nil, nil
    while alive do
        if bootDone then
            local c = ctx()
            if c and c.bal then
                pcall(function()
                    local cash = c.bal:GetCash()
                    if statValues then
                        statValues["Cash"].Text = "$" .. fmt(cash)
                        statValues["Investors"].Text = fmt(c.bal:GetInvestors())
                    end
                    pcall(function()
                        if lastCash ~= nil and lastCash < cash then
                            local delta = cash - lastCash
                            earned = earned ~= nil and (earned + delta) or delta
                        end
                        lastCash = cash
                        if earned ~= nil and statValues then
                            statValues["Session earned"].Text = "$" .. fmt(earned)
                            if os.clock() - windowT >= 60 then
                                if windowEarned ~= nil then
                                    rateStr = "$" .. fmt(earned - windowEarned) .. "/min"
                                end
                                windowEarned = earned
                                windowT = os.clock()
                            end
                            statValues["Rate"].Text = rateStr
                        end
                    end)
                end)
                pcall(function()
                    if c.reb then
                        local rs = fmt(c.reb:GetRebirths())
                        if lastRebirths and rs ~= lastRebirths then
                            toast("Rebirthed!", "Investor count increased", "refresh-cw", T.Green)
                            log("Rebirthed → " .. rs .. " total", T.Accent)
                        end
                        lastRebirths = rs
                        if statValues then
                            statValues["Rebirths"].Text = rs
                        end
                    end
                    if c.evo then
                        local e = c.evo:GetTotalEvolves()
                        if lastEvolves and e ~= lastEvolves then
                            toast("Evolved!", "Evolution " .. tostring(e), "dna", T.Violet)
                            log("Evolved → " .. tostring(e), T.Violet)
                        end
                        lastEvolves = e
                    end
                    if c.asc then
                        local a = c.asc:GetAscension()
                        if lastAscension and a ~= lastAscension then
                            toast("Ascended!", "Ascension " .. tostring(a), "crown", T.Accent)
                            log("ASCENDED → " .. tostring(a), T.Accent)
                        end
                        lastAscension = a
                    end
                end)
            end
            if statValues and statValues["Race cooldown"] then
                local left = raceNext - os.clock()
                statValues["Race cooldown"].Text =
                    (not State.minigame) and "off"
                    or (left <= 0 and "ready…"
                    or ("%d:%02d"):format(math.floor(left / 60), math.floor(left % 60)))
            end
        end
        local active = 0
        for _, f in ipairs(features) do if State[f.key] then active += 1 end end
        -- Use manual status indicators if available, or fallback to log
        if win and win.SetStatus then
            win:SetStatus(not bootDone and "booting" or (active > 0 and (active .. " active") or "idle"))
            win:SetStatusDot(active > 0 and T.Green or T.TextFaint)
        end
        task.wait(1)
    end
end)

-- ══════════════ Public handle / destroy ══════════════
getgenv().A7OMIC = {
    Destroy = function()
        alive = false
        for _, con in ipairs(connections) do
            pcall(function() con:Disconnect() end)
        end
        if gui then pcall(function() gui:Destroy() end) end
        if win and win.Destroy then pcall(function() win:Destroy() end) end
        getgenv().A7OMIC = nil
    end,
    State = State,
    Toggles = Toggles,
}

toast("A7OMIC v4.1", "Loaded — RightShift to toggle UI", "citrus", T.Accent)
print("[A7OMIC] v4.1 ready")
