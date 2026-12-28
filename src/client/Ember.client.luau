-- Touch-first interface. Direct first-person input, with an aspect-aware spawn view.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local player = Players.LocalPlayer
local stats = game:GetService("Stats")
local elapsedLoad = os.clock()
local initialView = true
local readyAt, frames, window, fps = nil, 0, 0, 0
Run.RenderStepped:Connect(function(dt)
    frames += 1
    window += dt
    if window >= 1 then
        fps = math.floor(frames / window + 0.5)
        frames, window = 0, 0
    end
end)
local shared = RS:WaitForChild("Shared")
local C = require(shared:WaitForChild("Config"))
local T = require(shared:WaitForChild("Text"))
local H = require(shared:WaitForChild("Hud"))
local P = require(shared:WaitForChild("Placement"))
local Check = require(shared:WaitForChild("Footprint"))
local Animate = require(shared:WaitForChild("Animate"))
local Festival = require(shared:WaitForChild("Festival"))
local decor = nil
local request = RS:WaitForChild("CampRequest")
local update = RS:WaitForChild("CampUpdate")
local tent = RS:WaitForChild("Tent")
local RGB, UD, V = Color3.fromRGB, UDim2.fromOffset, Vector3.new
local ink, paper, muted, gold, berry, dark, plum, mint =
    RGB(31, 24, 41),
    RGB(255, 241, 216),
    RGB(208, 197, 222),
    RGB(252, 200, 122),
    RGB(154, 50, 86),
    RGB(49, 38, 63),
    RGB(83, 55, 84),
    RGB(156, 231, 201)
local function create(kind, parent, name, props)
    local o = Instance.new(kind)
    o.Name = name
    for k, v in props do
        o[k] = v
    end
    o.Parent = parent
    return o
end
local function round(o, r)
    create("UICorner", o, "Corners", { CornerRadius = UDim.new(0, r) })
end
local function edge(o, c)
    return create(
        "UIStroke",
        o,
        "Edge",
        { Color = c, Thickness = 1.2, Transparency = 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
    )
end
local function panel(parent, n, c)
    return create("Frame", parent, n, { BackgroundColor3 = c, BorderSizePixel = 0 })
end
local function text(parent, n, caption, size, color)
    return create("TextLabel", parent, n, {
        Text = caption,
        TextColor3 = color,
        Font = Enum.Font.GothamMedium,
        TextSize = size,
        BorderSizePixel = 0,
        TextWrapped = true,
        BackgroundTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Left,
    })
end
local function button(parent, n, caption, bg, fg)
    local b = create("TextButton", parent, n, {
        Text = caption,
        TextColor3 = fg or paper,
        TextSize = 16,
        Font = Enum.Font.GothamBold,
        TextWrapped = true,
        AutoButtonColor = true,
        BackgroundColor3 = bg,
        BorderSizePixel = 0,
    })
    round(b, 12)
    return b
end
local function center(o, x, y)
    o.AnchorPoint = Vector2.new(0.5, 0)
    o.Position = UDim2.new(0.5, x, 0, y)
end
local function bottom(o, y)
    o.AnchorPoint = Vector2.new(0.5, 1)
    o.Position = UDim2.new(0.5, 0, 1, -y)
end
local gui = create("ScreenGui", player:WaitForChild("PlayerGui"), "GladeUI", {
    ResetOnSpawn = false,
    ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 3,
})
local root = panel(gui, "SafeArea", ink) :: Frame
root.Size = UDim2.fromScale(1, 1)
root.BackgroundTransparency = 1
local hud = panel(root, "Objective", ink)
round(hud, 15)
edge(hud, plum)
center(hud, 0, 5)
local title = text(hud, "Title", "Из пепла в город", 17, gold)
title.Position = UD(13, 3)
title.Size = UDim2.new(1, -113, 0, 23)
local taskText = text(hud, "Next", "Загрузка поляны…", 14, paper)
taskText.Position = UD(13, 24)
taskText.Size = UDim2.new(1, -110, 0, 39)
local stock = button(hud, "Roster", "Лагерь", dark, paper)
stock.Position = UDim2.new(1, -92, 0, 7)
stock.Size = UD(85, 52)
stock.TextSize = 14
local compass = button(hud, "Compass", "", dark, gold)
compass.Position = UD(6, 6)
compass.Size = UDim2.new(1, -105, 0, 53)
compass.TextSize = 14
compass.Visible = false
local destination = nil
local lightMode = false
local alert = text(root, "Toast", "", 15, paper)
alert.BackgroundColor3 = ink
alert.BackgroundTransparency = 0.06
alert.TextXAlignment = Enum.TextXAlignment.Center
alert.Visible = false
alert.ZIndex = 9
round(alert, 12)
local centerDot = panel(root, "Aim", paper)
centerDot.AnchorPoint = Vector2.new(0.5, 0.5)
centerDot.Position = UDim2.fromScale(0.5, 0.5)
centerDot.Size = UD(5, 5)
round(centerDot, 5)
edge(centerDot, ink)
local action = button(root, "Primary", "Загрузка…", berry)
edge(action, gold)
action.Visible = false
local tray = panel(root, "Toolbox", ink)
tray.BackgroundTransparency = 1
tray.Visible = false
local hints = text(tray, "Target", "", 15, paper)
hints.Size = UDim2.new(1, 0, 0, 40)
hints.BackgroundTransparency = 0.05
hints.BackgroundColor3 = ink
hints.TextXAlignment = Enum.TextXAlignment.Center
round(hints, 10)
local tools = {}
for i, label in { "Назад", "Место", "Повернуть", "Ставить" } do
    local b = button(tray, "Tool" .. i, label, i == 4 and gold or dark, i == 4 and ink or paper)
    b.TextSize = 14
    table.insert(tools, b)
end
local dim = button(root, "Dismiss", "", ink)
dim.BackgroundTransparency = 0.35
dim.Size = UDim2.fromScale(1, 1)
dim.Modal = true
dim.Visible = false
dim.AutoButtonColor = false
dim.ZIndex = 4
local sheet = panel(root, "Menu", ink)
round(sheet, 18)
edge(sheet, gold)
sheet.Visible = false
sheet.ZIndex = 5
sheet.Active = true
sheet.AnchorPoint = Vector2.new(0.5, 0.5)
sheet.Position = UDim2.fromScale(0.5, 0.5)
local sheetTitle = text(sheet, "Heading", "", 20, gold)
sheetTitle.Position = UD(16, 8)
sheetTitle.Size = UDim2.new(1, -82, 0, 36)
sheetTitle.Font = Enum.Font.GothamBold
local close = button(sheet, "Close", "×", dark)
close.Position = UDim2.new(1, -55, 0, 6)
close.Size = UD(48, 48)
close.TextSize = 25
local sheetDesc = text(sheet, "Meta", "", 14, muted)
sheetDesc.Position = UD(16, 47)
sheetDesc.Size = UDim2.new(1, -32, 0, 48)
local list = create("ScrollingFrame", sheet, "Choices", {
    Position = UD(12, 98),
    Size = UDim2.new(1, -24, 1, -106),
    BackgroundTransparency = 1,
    CanvasSize = UD(0, 0),
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    ScrollBarImageColor3 = gold,
    ScrollingDirection = Enum.ScrollingDirection.Y,
})
local mark = create("Highlight", workspace, "Focus", {
    FillTransparency = 0.83,
    OutlineColor = gold,
    FillColor = gold,
    DepthMode = Enum.HighlightDepthMode.Occluded,
    Enabled = false,
})
local d, mode, selected, camp, ghost = nil, "free", nil, nil, nil
local followAim, angle, tree, site, nRows = false, 0, nil, nil, 0
local pending, toast, reason = nil, 0, nil
local nextMode, nextId = "book", nil
local draw, open, submit, selectTree, choosePlot, rotate, readTarget
local function resize()
    local view = root.AbsoluteSize
    if view.X < 200 or view.Y < 160 then
        return
    end
    local l = H.layout(view.X, view.Y, nRows)
    hud.Size = UD(l.panelW, 65)
    alert.Size = UD(l.panelW, 45)
    center(alert, 0, l.noteY)
    sheet.Size = UD(l.sheetW, l.sheetH)
    list.CanvasSize = UD(0, nRows * 55)
    action.Size = UD(l.bottomW, 51)
    bottom(action, l.bottomY)
    tray.Size = UD(l.rowW, 97)
    bottom(tray, l.actionY)
    local count = if mode == "tree" then 3 else 4
    local w = math.floor((l.rowW - 6 * (count - 1)) / count)
    local index = 0
    for i, b in tools do
        b.Visible = i ~= 3 or mode ~= "tree"
        if b.Visible then
            b.Position = UD(index * (w + 6), 46)
            b.Size = UD(w, 51)
            index += 1
        end
    end
end
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
local function notice(msg)
    if not msg then
        return
    end
    toast += 1
    local token = toast
    alert.Text = msg
    alert.Visible = true
    task.delay(2.65, function()
        if toast == token then
            alert.Visible = false
        end
    end)
end
local function pos()
    local ch = player.Character
    local part = ch and ch:FindFirstChild("HumanoidRootPart")
    if not part or not d then
        return { 0, 14 }
    end
    local v = part.CFrame.Position - d.origin
    return { v.X, v.Z }
end
local function aimAt(x, z)
    local cam = workspace.CurrentCamera
    if not cam or not d then
        return
    end
    initialView = false
    local point = d.origin + V(x, 1.4, z)
    if (cam.CFrame.Position - point).Magnitude > 3 then
        cam.CFrame = CFrame.lookAt(cam.CFrame.Position, point)
    end
end
local function guide()
    local camera = workspace.CurrentCamera
    local active = destination and mode == "free" and camera and d and not d.paused
    if active then
        local v = camera.CFrame.LookVector
        local direction, distance, cross = H.bearing(C, pos(), v.X, v.Z, destination[2], destination[3])
        if distance == 0 then
            notice(destination[1] .. "  ·  Ты на месте")
            destination = nil
            active = false
        else
            compass.Text = destination[1]
                .. "  ·  "
                .. distance
                .. " ш."
                .. "\n"
                .. direction
                .. (if cross then " к мосту" else "")
                .. "  ×"
        end
    end
    compass.Visible = not not active
    title.Visible, taskText.Visible = not active, not active
end
compass.Activated:Connect(function()
    destination = nil
    guide()
end)
local function navigate(name, x, z)
    destination = { name, x, z }
    open("free")
    guide()
end
local menuRows, menuKey = nil, nil
local function showMenu(heading, desc, items)
    local key = mode .. "/" .. tostring(selected)
    local scroll = if sheet.Visible and menuKey == key then list.CanvasPosition else Vector2.zero
    menuKey, menuRows = key, items
    sheetTitle.Text = heading
    sheetDesc.Text = desc
    list:ClearAllChildren()
    nRows = #items
    resize()
    for i, item in items do
        local clickable = item[2] ~= nil
        local b = button(
            list,
            "Row" .. i,
            item[1],
            if not clickable then ink elseif item[3] then berry else dark,
            if not clickable then muted else paper
        )
        b.Size = UDim2.new(1, -5, 0, 49)
        b.Position = UD(0, (i - 1) * 55)
        b.TextSize = 15
        b.AutoButtonColor = clickable
        if clickable then
            b.Activated:Connect(function()
                local current = menuRows[i]
                if menuKey == key and current and current[2] then
                    current[2]()
                end
            end)
        end
    end
    list.CanvasPosition = scroll
    sheet.Visible = true
    dim.Visible = true
end

local function lookStatus(r)
    local folder = camp and camp:FindFirstChild("Residents")
    local model = folder and folder:FindFirstChild("Resident" .. r.index)
    local view = model and model:GetAttribute("View")
    return ({
        Tier1 = "полный комплект",
        Tier2 = "без части украшений",
        Marker = "метка вместо аватара",
    })[view] or "примерка…"
end
local function makeGhost()
    ghost = tent:Clone()
    ghost.Name = "LocalTentPreview"
    for _, o in ghost:GetDescendants() do
        if o:IsA("BasePart") then
            o.CanCollide = false
            o.CanTouch = false
            o.CanQuery = false
            o.CastShadow = false
            o.Transparency = 0.63
            o.Material = Enum.Material.SmoothPlastic
            o:SetAttribute("Rest", o.CFrame)
        elseif o:IsA("Light") then
            o.Enabled = false
        end
    end
    -- Arrow on the ground points to the front flap. It never participates in queries.
    for _, s in { -1, 1 } do
        local arrow = create("Part", ghost, "DoorArrow", {
            Size = V(0.148, 0.091, 1.48),
            Material = Enum.Material.Neon,
            Anchored = true,
            CanCollide = false,
            CanQuery = false,
            CanTouch = false,
            CastShadow = false,
        })
        arrow:SetAttribute("Rest", CFrame.new(0.437 * s, 0.224, 4.23) * CFrame.Angles(0, math.rad(-s * 41), 0))
    end
    ghost.Parent = workspace
end
local function showSite()
    if not ghost or not site or not d then
        return
    end
    local x, z = site[1], site[2]
    local cf = CFrame.new(d.origin + V(x, 0, z)) * CFrame.Angles(0, math.rad(90 * angle), 0)
    local current = P.site(C, d, x, z, angle, pos())
    if not current and camp then
        current = Check(workspace, camp, d.origin, C, P, x, z, angle)
    end
    if not camp then
        current = "Поляна загружается"
    end
    if #d.orders + #d.tents >= C.MaxTents then
        current = "Все палатки уже запланированы"
    end
    local key = x .. "/" .. z .. "/" .. angle .. "/" .. tostring(current) .. "/" .. tostring(followAim)
    if ghost:GetAttribute("Placement") == key then
        return
    end
    reason = current
    ghost:SetAttribute("Placement", key)
    local color = if reason then RGB(255, 112, 109) else mint
    for _, o in ghost:GetDescendants() do
        if o:IsA("BasePart") then
            o.Color = color
            o.CFrame = cf * o:GetAttribute("Rest")
        end
    end
    mark.Enabled = true
    mark.Adornee = ghost
    mark.OutlineColor = color
    mark.FillColor = color
    tools[2].Text = if followAim then "Закрепить" else "Прицел"
    hints.Text = reason
        or (if followAim
                then "Наведи точку на снег"
                else "Коснись снега, чтобы сдвинуть")
            .. "  ·  "
            .. (angle * 90)
            .. "°"
    tools[4].Text = if reason then "Занято" else "В план"
    tools[4].BackgroundColor3 = color
end
-- A continuous ground position. The optional centre cursor works with the
-- camera thumb; a single world tap always pins the spot under that finger.
local function cursor()
    local cam = workspace.CurrentCamera
    local here = pos()
    if not cam then
        return { here[1], here[2] - 14 }
    end
    local v = cam.CFrame.LookVector
    local x, z = H.cursor(here, v.X, v.Y, v.Z, cam.CFrame.Position.Y - d.origin.Y, C.BuildRange)
    return { x, z }
end
choosePlot = function(toggle)
    if toggle then
        followAim = not followAim
        if followAim then
            site = cursor()
        end
    else
        followAim = false
        site = cursor()
        -- Keep the first ghost in reach even when looking at the book or standing on a path.
        if P.site(C, d, site[1], site[2], angle, pos()) then
            local here = pos()
            local camera = workspace.CurrentCamera
            local v = if camera then camera.CFrame.LookVector else V(0, 0, -1)
            local yaw = math.atan2(v.X, -v.Z)
            for _, delta in { 0, 35, -35, 65, -65, 95, -95, 130, -130, 180 } do
                local a = yaw + math.rad(delta)
                local x, z = here[1] + 12.5 * math.sin(a), here[2] - 12.5 * math.cos(a)
                if not P.site(C, d, x, z, angle, here) then
                    site = { x, z }
                    break
                end
            end
        end
        aimAt(site[1], site[2])
    end
    showSite()
end
rotate = function()
    angle = (angle + 0.5) % 4
    showSite()
end
selectTree = function(requested)
    local choices = H.orderedTrees(C, P, d, pos())
    if #choices == 0 then
        open("free")
        notice("Свободных деревьев пока нет")
        return
    end
    local ix = requested and 0 or 1
    for i, q in choices do
        if requested and q.i == requested then
            ix = i
            break
        end
        if not requested and q.i == tree then
            ix = i % #choices + 1
        end
    end
    if ix == 0 then
        notice("Это дерево уже занято")
        return
    end
    tree = choices[ix].i
    local t = C.Trees[tree]
    local m = camp and camp:FindFirstChild("Grove")
    mark.Adornee = m and m:FindFirstChild("Tree" .. tree)
    mark.Enabled = true
    mark.FillColor = gold
    mark.OutlineColor = gold
    hints.Text = t[3] .. "  ·  №" .. tree .. "  ·  " .. math.ceil(choices[ix].dist) .. " шагов"
    aimAt(t[1], t[2])
end
-- Photo mode only hides the local HUD and nameplates. It never captures or sends a screenshot.
local hidden = {}
local function photo(on)
    if on and camp then
        open("free")
        mode = "photo"
        root.Visible = false
        mark.Enabled = false
        for _, o in camp:GetDescendants() do
            if o:IsA("BillboardGui") and o.Enabled then
                o.Enabled = false
                table.insert(hidden, o)
            end
        end
    else
        for _, o in hidden do
            if o.Parent then
                o.Enabled = true
            end
        end
        table.clear(hidden)
        root.Visible = true
        mode = "free"
        open("free")
    end
end
local function diagnostics()
    local lines = {}
    for _, r in d.residents do
        table.insert(lines, { r.name .. "  ·  " .. (r.outfit or r.look.dress) .. "  ·  " .. lookStatus(r) })
    end
    local memory = "—"
    local ok, amount = pcall(function()
        return stats:GetTotalMemoryUsageMb()
    end)
    if ok then
        memory = math.floor(amount + 0.5) .. " МБ"
    end
    local metrics = string.format("%d FPS  ·  %s  ·  данные %.1f с", fps, memory, readyAt or 0)
    table.insert(lines, 1, {
        "Скрыть интерфейс для фото",
        function()
            photo(true)
        end,
        true,
    })
    table.insert(lines, {
        "В лагерь",
        function()
            open("list")
        end,
    })
    table.insert(lines, 2, {
        if lightMode
            then "Включить снег и мерцание"
            else "Убрать снег и мерцание",
        function()
            lightMode = not lightMode
            open("qa")
        end,
    })
    showMenu(
        "Winter  ·  " .. C.Version .. "  ·  v" .. C.Schema,
        metrics .. "\nДля возврата коснись экрана.",
        lines
    )
end
local function orders()
    local rows = {}
    if #d.orders == 0 then
        table.insert(rows, { "Нет ожидающих планов" })
    end
    for i, q in d.orders do
        table.insert(rows, {
            "№"
                .. i
                .. "  ·  Показать место  ·  "
                .. math.ceil(P.dist(q.x, q.z, pos()))
                .. " шагов",
            function()
                navigate("План №" .. i, q.x, q.z)
            end,
            true,
        })
        if i > 1 then
            table.insert(rows, {
                "№" .. i .. "  ·  В начало очереди",
                function()
                    submit({ op = "first", order = q.id, id = d.residents[1].id })
                end,
            })
        end
        table.insert(rows, {
            "№" .. i .. "  ·  Убрать план",
            function()
                submit({ op = "drop", order = q.id, id = d.residents[1].id })
            end,
        })
    end
    table.insert(rows, {
        "В лагерь",
        function()
            open("list")
        end,
    })
    showMenu(
        "Планы  ·  " .. #d.orders,
        d.waiting
            or "В работе — в карточке жительницы. Смена приоритета действует на очередь.",
        rows
    )
end
local function routes()
    local rows = {}
    for _, pt in C.Landmarks do
        local name, x, z = pt[1], pt[2], pt[3]
        local distance = math.ceil(P.dist(x, z, pos()))
        table.insert(rows, {
            name .. "  ·  " .. distance .. " шагов",
            function()
                navigate(name, x, z)
            end,
        })
    end
    for _, t in d.tents do
        if t.stage == 3 then
            local name = "Палатка " .. t.id
            table.insert(rows, {
                name .. "  ·  " .. math.ceil(P.dist(t.x, t.z, pos())) .. " шагов",
                function()
                    navigate(name, t.x, t.z)
                end,
            })
        end
    end
    table.insert(rows, {
        "В лагерь",
        function()
            open("list")
        end,
    })
    showMenu(
        "Куда пойти?",
        "Метка подскажет направление и мост.\nКоснись её, чтобы убрать.",
        rows
    )
end
local function roster()
    local rows = {}
    if #d.orders > 0 then
        table.insert(rows, {
            "Очередь строительства  ·  " .. #d.orders,
            function()
                open("queue")
            end,
            true,
        })
    end
    for _, r in d.residents do
        table.insert(rows, {
            r.name .. "   ·   " .. T.task(r),
            function()
                open("card", r.id)
            end,
            true,
        })
    end
    table.insert(rows, {
        "Книга призывов",
        function()
            open("book")
        end,
    })
    table.insert(rows, {
        "Проверка и фото",
        function()
            open("qa")
        end,
    })
    table.insert(rows, {
        "Куда пойти  ·  Маршруты",
        function()
            open("routes")
        end,
    })
    local save = if d.mode == "local"
        then "Память этого сервера Studio"
        elseif d.paused then "Запись заблокирована"
        elseif d.saved == d.revision then "Сохранено"
        else "Сохранение…"
    showMenu(
        "Лагерь  ·  " .. #d.residents .. " из " .. C.MaxResidents,
        save
            .. "\nДерево "
            .. d.wood
            .. "   ·   Палатки "
            .. #d.tents
            .. "   ·   Планы "
            .. #d.orders,
        rows
    )
end
local function closet(r)
    local rows = {}
    if r.outfit then
        table.insert(rows, {
            "Вернуть первый наряд",
            function()
                submit({ op = "dress", id = r.id, outfit = "arrival" })
            end,
        })
    end
    for _, entry in T.wardrobe do
        local code, name, minAge = table.unpack(entry)
        if r.age >= minAge and code ~= (r.outfit or r.look.dress) then
            table.insert(rows, {
                name,
                function()
                    submit({ op = "dress", id = r.id, outfit = code })
                end,
            })
        end
    end
    showMenu(
        "Гардероб  ·  " .. r.name,
        "Сейчас · " .. T.dress(r) .. "\nПосле загрузки выбор сохранится.",
        rows
    )
end
local function card(r)
    local rows = {}
    local function role(id)
        return function()
            submit({ op = "role", id = r.id, role = id })
        end
    end
    if #d.tents + #d.orders < C.MaxTents then
        table.insert(rows, {
            "Палатка  ·  сама добудет дерево",
            function()
                open("place", r.id)
            end,
            true,
        })
    end
    if r.role ~= "wood" then
        table.insert(rows, { "Лес  ·  держать запас " .. C.StockTarget, role("wood") })
    end
    if r.role ~= "builder" then
        table.insert(rows, { "Стройка  ·  выполнять планы", role("builder") })
    end
    if r.role then
        table.insert(
            rows,
            { if r.job then "Отдых после дела" else "Снять с работы", role("rest") }
        )
    end
    if r.job then
        local token = r.job.token
        local target = if r.job.type == "build" then "стройку" else "рубку №" .. r.job.tree
        table.insert(rows, {
            "Прервать " .. target .. " и работу",
            function()
                submit({ op = "cancel", id = r.id, token = token })
            end,
        })
    else
        table.insert(rows, {
            "Разово  ·  выбрать дерево",
            function()
                open("tree", r.id)
            end,
        })
    end
    if #d.orders > 0 then
        table.insert(rows, {
            "Планы  ·  " .. #d.orders,
            function()
                open("queue")
            end,
        })
    end
    if not r.job and not r.role then
        table.insert(rows, {
            "Гардероб  ·  " .. T.dress(r),
            function()
                open("closet", r.id)
            end,
        })
    else
        table.insert(rows, { "Гардероб откроется после смены" })
    end
    table.insert(rows, {
        "Все жительницы",
        function()
            open("list")
        end,
    })
    showMenu(
        r.name .. "  ·  " .. T.species[r.kind],
        T.age(r.age) .. "  ·  " .. T.role(r) .. "  ·  " .. lookStatus(r) .. "\n" .. T.task(r),
        rows
    )
end
draw = function()
    if not d then
        return
    end
    title.Text, taskText.Text = T.goal(d, C)
    guide()
    stock.Text = "Лагерь " .. #d.residents .. "\nДерево " .. d.wood
    local r = H.find(d, selected)
    if mode == "book" then
        local dist = P.dist(C.Book[1], C.Book[2], pos())
        local ok = dist <= C.BookRange
        local rows = {}
        if #d.residents >= C.MaxResidents then
            table.insert(rows, { "Лагерь заполнен" })
        elseif ok then
            table.insert(rows, {
                "Призвать жительницу",
                function()
                    submit({ op = "summon" })
                end,
                true,
            })
        else
            table.insert(rows, {
                "Показать Книгу",
                function()
                    navigate("Книга", C.Book[1], C.Book[2])
                end,
                true,
            })
        end
        if #d.residents > 0 then
            table.insert(rows, {
                "В лагерь",
                function()
                    open("list")
                end,
            })
        end
        showMenu(
            "Книга призывов",
            if ok
                then "Кого позовёт огонь? Каждой жительнице Книга выберет облик."
                else "Подойди к подставке у костра. До неё " .. math.ceil(
                    dist
                ) .. " шагов.",
            rows
        )
    elseif mode == "list" then
        roster()
    elseif mode == "routes" then
        routes()
    elseif mode == "queue" then
        orders()
    elseif mode == "qa" then
        diagnostics()
    elseif mode == "closet" and r then
        closet(r)
    elseif mode == "card" and r then
        card(r)
    elseif mode == "place" then
        showSite()
    elseif mode == "free" then
        nextMode, action.Text, nextId = H.focus(C, P, d, pos())
    end
    action.Visible = mode == "free" and not d.paused
end
open = function(newMode, id)
    if not d then
        return
    end
    if (newMode == "tree" and not H.canWork(d, id)) or (newMode == "place" and not H.find(d, id)) then
        newMode = "list"
    end
    if newMode == "card" and not H.find(d, id) then
        newMode = "list"
    end
    if ghost then
        ghost:Destroy()
        ghost = nil
    end
    mark.Enabled = false
    mark.Adornee = nil
    mark.FillTransparency = 0.83
    mark.OutlineTransparency = 0
    mode, selected = newMode, id
    sheet.Visible = false
    dim.Visible = false
    tray.Visible = mode == "tree" or mode == "place"
    centerDot.Visible = mode == "free" or tray.Visible
    hud.Visible = mode == "free" or tray.Visible
    resize()
    if mode == "tree" then
        tree = nil
        tools[2].Text = "Другое"
        tools[4].Text = "Рубить"
        tools[4].BackgroundColor3 = gold
        selectTree()
    elseif mode == "place" then
        angle = 0
        tools[2].Text = "Прицел"
        tools[3].Text = "+45°"
        makeGhost()
        choosePlot(false)
    end
    draw()
end

submit = function(req)
    if not d or pending or d.paused then
        return
    end
    req.seq = d.seq + 1
    pending = req.seq
    request:FireServer(req)
    task.delay(2.1, function()
        if pending == req.seq then
            request:FireServer({ op = "sync" })
        end
    end)
    task.delay(if req.op == "dress" then 20 else 5, function()
        if pending == req.seq then
            pending = nil
            notice("Ответ задержался. Проверь состояние лагеря.")
        end
    end)
end
local function go()
    if not d or d.paused or pending then
        return
    end
    if mode == "tree" then
        submit({ op = "log", id = selected, tree = tree })
    elseif mode == "place" then
        if reason then
            notice(reason)
            return
        end
        followAim = false
        submit({ op = "plan", id = selected, x = site[1], z = site[2], turn = angle })
    elseif mode == "free" then
        open(nextMode, nextId)
    end
end
local function back()
    if mode == "photo" then
        photo(false)
        return
    end
    if mode == "tree" or mode == "place" then
        open("card", selected)
    else
        open("free")
    end
end
local function cycle()
    if mode == "tree" then
        selectTree()
    elseif mode == "place" then
        choosePlot(true)
    end
end
stock.Activated:Connect(function()
    open("list")
end)
action.Activated:Connect(go)
close.Activated:Connect(back)
dim.Activated:Connect(back)
tools[1].Activated:Connect(back)
tools[2].Activated:Connect(cycle)
tools[3].Activated:Connect(function()
    if mode == "place" then
        rotate()
    end
end)
tools[4].Activated:Connect(go)
readTarget = function(v)
    if mode == "photo" then
        photo(false)
        return true
    end
    if sheet.Visible or not d or not camp or pending then
        return false
    end
    local camera = workspace.CurrentCamera
    if not camera then
        return false
    end
    local ray = camera:ViewportPointToRay(v.X, v.Y)
    local opts = RaycastParams.new()
    opts.FilterType = Enum.RaycastFilterType.Include
    opts.FilterDescendantsInstances = if mode == "place" then { camp.Glade } else { camp }
    local hit = workspace:Raycast(ray.Origin, ray.Direction * 90, opts)
    if not hit then
        return false
    end
    if mode == "place" then
        local target = hit.Position - d.origin
        followAim = false
        site = { target.X, target.Z }
        showSite()
        return true
    end
    local node = hit.Instance
    while node and node ~= camp do
        local who = node:GetAttribute("ResidentId")
        local wood = node:GetAttribute("TreeId")
        if mode == "tree" and wood then
            selectTree(wood)
            return true
        end
        if mode == "free" and node == camp.Book then
            open("book")
            return true
        end
        if mode == "free" and who then
            open("card", who)
            return true
        end
        if mode == "free" and node == camp.Store then
            open("list")
            return true
        end
        node = node.Parent
    end
    return false
end
UIS.TouchTapInWorld:Connect(function(v, processed)
    if not processed then
        readTarget(v)
    end
end)
UIS.InputBegan:Connect(function(input, processed)
    if processed or not d then
        return
    end
    local key = input.KeyCode
    if mode == "photo" then
        if key == Enum.KeyCode.Q or input.UserInputType == Enum.UserInputType.MouseButton1 then
            photo(false)
        end
        return
    end
    if key == Enum.KeyCode.Q then
        back()
    elseif key == Enum.KeyCode.E then
        go()
    elseif key == Enum.KeyCode.F then
        open("list")
    elseif key == Enum.KeyCode.R and mode == "place" then
        rotate()
    elseif key == Enum.KeyCode.X then
        cycle()
    elseif input.UserInputType == Enum.UserInputType.MouseButton1 and not UIS.TouchEnabled then
        local camera = workspace.CurrentCamera
        if camera then
            readTarget(camera.ViewportSize * 0.5)
        end
    end
end)
local function getCamp()
    return workspace:FindFirstChild("Glade_" .. player.UserId)
end
update.OnClientEvent:Connect(function(packet)
    if d and packet.revision < d.revision then
        return
    end
    d = packet
    if not readyAt then
        readyAt = os.clock() - elapsedLoad
    end
    camp = getCamp()
    if pending and (packet.result ~= nil or d.seq >= pending) then
        pending = nil
    end
    if mode == "photo" and not packet.paused then
        return
    end
    if mode == "photo" then
        photo(false)
    end
    if packet.result then
        if packet.result.op == "first" or packet.result.op == "drop" then
            open(if #d.orders > 0 then "queue" else "list")
        elseif packet.result.op == "summon" then
            open("card", packet.result.id)
        else
            open("free")
        end
    elseif mode == "tree" and not H.canWork(d, selected) then
        open("free")
    else
        draw()
    end
    if d.paused then
        open("free")
        title.Text = "Сохранение приостановлено"
        taskText.Text = "Зайди снова через пару минут."
    end
    notice(packet.note)
end)
local function reset()
    initialView = true
    if mode == "photo" then
        photo(false)
    end
    player.CameraMode = Enum.CameraMode.LockFirstPerson
    open("free")
    request:FireServer({ op = "sync" })
end
player.CharacterAdded:Connect(reset)
reset()
local elapsed = 0
local cache = setmetatable({}, { __mode = "k" })
local view = nil
local priorCamera, priorScreen
local aimTime = 0
Run.PreSimulation:Connect(function(dt)
    elapsed += dt
    if not d then
        if elapsed >= 2 then
            request:FireServer({ op = "sync" })
            elapsed = 0
        end
        return
    end
    local camera = workspace.CurrentCamera
    if camera and player.Character then
        local size = camera.ViewportSize
        if not size or size.X < 16 or size.Y < 16 then
            size = root.AbsoluteSize
        end
        if
            size
            and size.X > 16
            and size.Y > 16
            and (initialView or priorCamera ~= camera or priorScreen ~= size)
        then
            local x, y, z, fov = H.entryView(size.X, size.Y)
            priorCamera, priorScreen = camera, size
            if camera.FieldOfView ~= fov then
                camera.FieldOfView = fov
            end
            local eye = camera.CFrame.Position
            if
                initialView
                and mode == "free"
                and (eye - d.origin - V(C.Spawn[1], 5.2, C.Spawn[2])).Magnitude < 5.4
            then
                camera.CFrame = CFrame.lookAt(eye, d.origin + V(x, y, z))
                initialView = false
            end
        end
    end
    if camp and camp.Parent then
        Animate.step(camp, cache, os.clock(), camera and camera.CFrame.Position)
        if not decor or decor.camp ~= camp then
            decor = Festival.attach(camp)
        end
        if decor and camera then
            Festival.step(decor, camera.CFrame.Position, os.clock(), lightMode, fps)
        end
    end
    if mode == "place" and followAim and not pending then
        aimTime += dt
        if aimTime >= 0.075 then
            aimTime = 0
            local nextSite = cursor()
            if not site or P.dist(nextSite[1], nextSite[2], site) > 0.035 then
                site = nextSite
                showSite()
            end
        end
    end
    if elapsed < 0.33 then
        return
    end
    elapsed = 0
    camp = getCamp()
    if not camp or d.paused then
        return
    end
    local festival = camp:FindFirstChild("Festival")
    local snow = festival and festival:FindFirstChild("LocalSnow")
    if snow and camera then
        local pos = camera.CFrame.Position
        local v = camera.CFrame.LookVector
        snow.CFrame = CFrame.new(pos.X + v.X * 10, d.origin.Y + 20, pos.Z + v.Z * 10)
        local flakes = snow:FindFirstChild("Flakes")
        if flakes then
            flakes.Enabled = not lightMode
            flakes.Rate = if fps > 0 and fps < 26 then 21 else 52
        end
    end
    if mode == "photo" then
        return
    end
    if mode == "card" then
        local r = H.find(d, selected)
        local now = r and lookStatus(r)
        if now ~= view then
            view = now
            draw()
        end
    elseif mode == "free" then
        nextMode, action.Text, nextId = H.focus(C, P, d, pos())
        guide()
        if #d.residents == 0 and camp:FindFirstChild("Book") then
            mark.Adornee = camp.Book
            mark.FillTransparency = 0.965
            mark.OutlineTransparency = 0.38
            mark.Enabled = true
            mark.FillColor = gold
            mark.OutlineColor = gold
        end
    elseif mode == "place" then
        showSite()
    end
end)
