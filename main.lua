-- Viozxykaitun : AA Infinite v6.1
if not game:IsLoaded() then game.Loaded:Wait() end
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Http = game:GetService("HttpService")
local TP = game:GetService("TeleportService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local VirtualUser = game:GetService("VirtualUser")
local LP = Players.LocalPlayer
if getgenv().VIOZXY_MAIN then return end
getgenv().VIOZXY_MAIN = true

local DIFF, LOBBY_ID, BRAND = "Hard", 8304191830, "Viozxykaitun"
local PATH_PERCENT, FARM_PERCENT, FPS = 0.15, 0.5, 30
local STUCK_AFTER = 300 -- ค้างกี่วินาทีให้กลับล็อบบี้
local IMG = "https://raw.githubusercontent.com/Viozxy/Test1/main/"

-- ด่านอินฟินิตี้ {รหัสด่าน, ชื่อบนปุ่ม} แก้/เพิ่มได้
local STAGES = {
    { "namek_infinite", "Namek" }, { "aot_infinite", "Titan" },
    { "demonslayer_infinite", "Demon Slayer" }, { "naruto_infinite", "Naruto" },
    { "marineford_infinite", "Marineford" }, { "tokyoghoul_infinite", "Tokyo Ghoul" },
    { "hueco_infinite", "Hueco" }, { "hxhant_infinite", "HxH Ant" },
    { "magnolia_infinite", "Magnolia" }, { "jjk_infinite", "JJK" },
    { "clover_infinite", "Clover" }, { "jojo_infinite", "JoJo" },
}

task.spawn(function()
    while setfpscap do setfpscap(FPS); task.wait(5) end
end)

---------------- ตั้งค่า ----------------
local CFG_FILE = "viozxy_cfg_" .. LP.UserId .. ".json"
local SES_FILE = "viozxy_session_" .. LP.UserId .. ".json"
local RUN_FILE = "viozxy_run_" .. LP.UserId .. ".json"

local function readJson(path)
    local ok, data = pcall(function() return Http:JSONDecode(readfile(path)) end)
    return ok and type(data) == "table" and data or {}
end
local function writeJson(path, data)
    pcall(function() writefile(path, Http:JSONEncode(data)) end)
end

local cfg = { join = true, start = true, skip = true, place = true, upgrade = true,
    dark = true, antiafk = true, boost = false, farm = {}, max = {}, webhook = "",
    stage = "namek_infinite", leaveWave = 15, after = "leave" }
for k, v in pairs(readJson(CFG_FILE)) do cfg[k] = v end
local function saveCfg() writeJson(CFG_FILE, cfg) end
local function maxFor(slot) return cfg.max[tostring(slot)] or 3 end

local session = readJson(SES_FILE)
if not session.since or os.time() - (session.last or 0) > 900 then
    session = { since = os.time(), rounds = 0 }
end
local status = "กำลังเริ่ม..."
local slotUnits, slotKills = {}, {}
---------------- เครื่องมือ ----------------
local function call(name, ...)
    local e = RS:FindFirstChild("endpoints")
    local f = e and e:FindFirstChild("client_to_server")
    local r = f and f:FindFirstChild(name)
    if not r then warn("[Viozxy] ไม่พบ remote " .. name); return end
    local args = table.pack(...)
    local ok, err = pcall(function()
        if r:IsA("RemoteFunction") then
            return r:InvokeServer(table.unpack(args, 1, args.n))
        end
        r:FireServer(table.unpack(args, 1, args.n))
    end)
    if not ok then warn("[Viozxy] " .. name .. ": " .. tostring(err)) end
end

local function inLobby()
    local m = workspace:FindFirstChild("_MAP_CONFIG")
    local v = m and m:FindFirstChild("IsLobby")
    if v then return v.Value end
    return game.PlaceId == LOBBY_ID
end
local function wave()
    local w = workspace:FindFirstChild("_wave_num")
    return w and w.Value or 0
end
local function finished()
    local d = workspace:FindFirstChild("_DATA")
    local v = d and d:FindFirstChild("GameFinished")
    return v ~= nil and v.Value == true
end
local function gems()
    local s = LP:FindFirstChild("_stats")
    local g = s and s:FindFirstChild("gem_amount")
    return g and g.Value
end
local remnantShown = false
local function remnants()
    local s = LP:FindFirstChild("_stats")
    if not s then return end
    for _, v in ipairs(s:GetDescendants()) do
        if v:IsA("ValueBase") and v.Name:lower():find("remnant") then return v.Value end
    end
    if not remnantShown then
        remnantShown = true
        local names = {}
        for _, v in ipairs(s:GetChildren()) do table.insert(names, v.Name) end
        warn("[Viozxy] ไม่พบ Star Remnants ค่าที่มี: " .. table.concat(names, ", "))
    end
end
local function comma(n)
    if type(n) ~= "number" then return "?" end
    local s = tostring(math.floor(n))
    return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^(-?),", "%1"))
end

local function units(mine)
    local out = {}
    local folder = workspace:FindFirstChild("_UNITS")
    for _, u in ipairs(folder and folder:GetChildren() or {}) do
        local s = u:FindFirstChild("_stats")
        local p = s and s:FindFirstChild("player")
        if p and ((mine and p.Value == LP) or (not mine and p.Value == nil)) then
            table.insert(out, u)
        end
    end
    return out
end
local function statValue(model, name)
    local s = model:FindFirstChild("_stats")
    local v = s and s:FindFirstChild(name)
    return v and v.Value
end
local function killsOf(model)
    return tonumber(statValue(model, "kill_count") or statValue(model, "kills")
        or statValue(model, "total_kills"))
end

local function equipped()
    local out, seen = {}, {}
    if not getgc then warn("[Viozxy] ตัวรันไม่มี getgc"); return out end
    for _, v in ipairs(getgc(true)) do
        if type(v) == "table" then
            local id, slot = rawget(v, "uuid"), rawget(v, "equipped_slot")
            if id and slot and rawget(v, "xp") and not seen[id] then
                seen[id] = true
                table.insert(out, { id = id, slot = tonumber(slot) })
            end
        end
    end
    table.sort(out, function(a, b) return (a.slot or 99) < (b.slot or 99) end)
    for i, u in ipairs(out) do u.slot = u.slot or i end
    return out
end

---------------- Webhook + บันทึกยอดฆ่า ----------------
local function hookUrl()
    if cfg.webhook ~= "" then return cfg.webhook end
    local u = getgenv().WEBHOOK
    if u and u ~= "" then return u end
end
local function post(payload)
    local url, req = hookUrl(), request or http_request
    if not url or not req then return false end
    local ok, res = pcall(req, { Url = url, Method = "POST",
        Headers = { ["Content-Type"] = "application/json" },
        Body = Http:JSONEncode(payload) })
    local code = ok and res and res.StatusCode
    return code ~= nil and code >= 200 and code < 300
end

local run, killLog = {}, {}
local function newRun()
    run = { start = os.time(), gems = gems(), wave = 0, stage = cfg.stage }
    killLog = {}
    table.clear(slotKills)
end

local function collect()
    if not run.start then return end
    for _, m in ipairs(units(true)) do
        local old = killLog[m]
        killLog[m] = { name = tostring(statValue(m, "id") or m.Name),
            kills = math.max(killsOf(m) or 0, old and old.kills or 0),
            known = killsOf(m) ~= nil, slot = slotUnits[m] }
    end
    local byName, bySlot, known = {}, {}, false
    for _, k in pairs(killLog) do
        byName[k.name] = (byName[k.name] or 0) + k.kills
        if k.slot then bySlot[k.slot] = (bySlot[k.slot] or 0) + k.kills end
        known = known or k.known
    end
    table.clear(slotKills)
    for slot, n in pairs(bySlot) do slotKills[slot] = n end
    run.kills = known and byName or nil
    run.wave = math.max(run.wave, wave())
    run.finish = os.time()
    writeJson(RUN_FILE, run)
end

local function report(data)
    if not data.start then return end
    if hookUrl() then
        local list = {}
        for name, n in pairs(data.kills or {}) do table.insert(list, { name, n }) end
        table.sort(list, function(a, b) return a[2] > b[2] end)
        local lines = {}
        for _, k in ipairs(list) do
            table.insert(lines, "⚔️ **" .. k[1] .. "** ฆ่า " .. comma(k[2]) .. " ตัว")
        end
        local now = gems()
        local gain = now and data.gems and now - data.gems
        local sec = (data.finish or os.time()) - data.start
        local function field(name, value, inline)
            return { name = name, value = value, inline = inline ~= false }
        end
        local payload = { username = BRAND, embeds = { {
            title = "🏁 " .. BRAND .. " | จบเกมแล้ว",
            description = "👤 ||" .. LP.Name .. "||  •  🗺️ " .. tostring(data.stage),
            color = 11106559,
            fields = {
                field("💎 เพชรรอบนี้", comma(gain)),
                field("🏦 เพชรทั้งหมด", comma(now)),
                field("✨ Star Remnants", comma(remnants())),
                field("🌊 เวฟ", tostring(data.wave)),
                field("⏱️ เวลา", string.format("%d:%02d", sec // 60, sec % 60)),
                field("ยอดฆ่าของยูนิต", #lines > 0
                    and table.concat(lines, "\n"):sub(1, 1000)
                    or "อ่านยอดฆ่าไม่ได้", false),
            },
            thumbnail = { url = IMG .. "logo.png" },
            timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
        } } }
        local sent = false
        for _ = 1, 3 do
            if post(payload) then sent = true; break end
            task.wait(4)
        end
        if not sent then return end
    end
    writeJson(RUN_FILE, {})
end
---------------- เพิ่ม FPS ----------------
local function strip(o)
    local units_ = workspace:FindFirstChild("_UNITS")
    if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Smoke")
        or o:IsA("Fire") or o:IsA("Sparkles") or o:IsA("PostEffect") then
        o.Enabled = false
    elseif units_ and o:IsDescendantOf(units_) then
        return
    elseif o:IsA("Decal") then
        o.Transparency = 1
    elseif o:IsA("BasePart") then
        o.Material = Enum.Material.SmoothPlastic
        o.CastShadow = false
    end
end

task.spawn(function()
    while not cfg.boost do task.wait(2) end
    Lighting.GlobalShadows = false
    workspace.DescendantAdded:Connect(function(o)
        if cfg.boost then task.defer(pcall, strip, o) end
    end)
    for _, root in ipairs({ workspace, Lighting }) do
        for i, o in ipairs(root:GetDescendants()) do
            pcall(strip, o)
            if i % 500 == 0 then task.wait() end
        end
    end
    -- ซ่อนบ้าน/สิ่งก่อสร้างทรงสูง (ซ่อนอย่างเดียว ไม่ลบ พื้นยังวางตัวได้)
    local map = workspace:FindFirstChild("_map")
    if map then
        for _, p in ipairs(map:GetDescendants()) do
            if p:IsA("BasePart") and p.Size.Y > 6
                and p.Size.Y > math.min(p.Size.X, p.Size.Z) then
                p.Transparency = 1
            end
        end
    else
        warn("[Viozxy] ไม่พบโฟลเดอร์ _map จึงไม่ได้ซ่อนบ้าน")
    end
    -- มอนเหลือแค่หัว
    local done = setmetatable({}, { __mode = "k" })
    while true do
        for _, m in ipairs(units(false)) do
            if not done[m] and m:FindFirstChild("Head") then
                done[m] = true
                for _, d in ipairs(m:GetDescendants()) do
                    if (d:IsA("BasePart") or d:IsA("Decal"))
                        and d.Name ~= "Head" and d.Parent.Name ~= "Head" then
                        d.Transparency = 1
                    end
                end
            end
        end
        task.wait(1)
    end
end)

---------------- UI ----------------
task.spawn(function()
    local rgb = Color3.fromRGB
    local white, gray = Color3.new(1, 1, 1), rgb(140, 145, 175)
    local purple, cyan, gold = rgb(165, 115, 255), rgb(70, 215, 255), rgb(255, 200, 80)
    local green, pink = rgb(100, 235, 160), rgb(255, 115, 185)
    local cardColor, offColor, onColor = rgb(24, 22, 42), rgb(42, 40, 62), rgb(105, 70, 210)
    local dark = rgb(13, 12, 24)

    local function make(class, parent, props)
        local o = Instance.new(class)
        for k, v in pairs(props) do o[k] = v end
        o.Parent = parent
        return o
    end
    local function round(o, px)
        make("UICorner", o, { CornerRadius = UDim.new(0, px or 10) })
        return o
    end
    local function outline(o, color, alpha)
        return make("UIStroke", o, { Color = color, Transparency = alpha or 0.65,
            Thickness = 1.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
    end
    local function frame(parent, x, y, w, h, color, px)
        return round(make("Frame", parent, { Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(w, h), BackgroundColor3 = color,
            BorderSizePixel = 0 }), px)
    end
    local function text(parent, x, y, w, h, size, color, value)
        return make("TextLabel", parent, { Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold, TextSize = size, TextColor3 = color,
            TextTruncate = Enum.TextTruncate.AtEnd, Text = value })
    end
    local function button(parent, x, y, w, h, caption)
        return round(make("TextButton", parent, { Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(w, h), Font = Enum.Font.GothamBold, TextSize = 12,
            TextColor3 = white, BorderSizePixel = 0, Text = caption,
            BackgroundColor3 = offColor }), 9)
    end
    local function input(parent, x, y, w, h, hint)
        return round(make("TextBox", parent, { Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(w, h), BackgroundColor3 = cardColor,
            BorderSizePixel = 0, Font = Enum.Font.Gotham, TextSize = 12,
            TextColor3 = white, ClearTextOnFocus = false, ClipsDescendants = true,
            PlaceholderText = hint, Text = "" }), 9)
    end

    local gui = make("ScreenGui", (gethui and gethui()) or game:GetService("CoreGui"), {
        ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling })

    local logo
    pcall(function()
        local file = "viozxy_logo.png"
        if not (isfile and isfile(file)) then
            writefile(file, game:HttpGet(IMG .. "logo.png"))
        end
        logo = getcustomasset(file)
    end)
    local function logoOn(parent)
        if logo then
            round(make("ImageLabel", parent, { Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1, Image = logo }), 12)
        else
            make("TextLabel", parent, { Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1, Font = Enum.Font.GothamBlack,
                TextScaled = true, TextColor3 = white, Text = "V" })
        end
    end

    do -- หน้าโหลด
        local splash = make("Frame", gui, { Size = UDim2.fromScale(1, 1), ZIndex = 10,
            BackgroundColor3 = rgb(10, 8, 20), BorderSizePixel = 0 })
        local box = make("Frame", splash, { AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(280, 120),
            BackgroundTransparency = 1 })
        text(box, 0, 0, 280, 36, 30, purple, BRAND)
        local track = frame(box, 10, 90, 260, 8, offColor, 4)
        local fill = frame(track, 0, 0, 0, 8, cyan, 4)
        local ball = frame(box, 0, 50, 32, 32, purple, 16)
        frame(ball, 14, 3, 4, 26, white, 2)
        local info = TweenInfo.new(2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
        TweenService:Create(ball, info,
            { Position = UDim2.fromOffset(248, 50), Rotation = 900 }):Play()
        TweenService:Create(fill, info, { Size = UDim2.fromOffset(260, 8) }):Play()
        task.wait(2.3)
        splash:Destroy()
    end

    local bg = make("Frame", gui, { Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = rgb(7, 6, 14), BorderSizePixel = 0 })
    local window = round(make("Frame", gui, { AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(660, 420),
        BackgroundColor3 = dark, BorderSizePixel = 0 }), 18)
    local scale = make("UIScale", window, {})
    local stroke = outline(window, white, 0)
    stroke.Thickness = 2.5
    local grad = make("UIGradient", stroke, { Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, purple), ColorSequenceKeypoint.new(0.35, cyan),
        ColorSequenceKeypoint.new(0.7, pink), ColorSequenceKeypoint.new(1, purple) }) })
    TweenService:Create(grad, TweenInfo.new(4, Enum.EasingStyle.Linear,
        Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()

    -- แถบซ้าย
    local side = frame(window, 8, 8, 104, 404, rgb(20, 18, 36), 14)
    logoOn(frame(side, 24, 12, 56, 56, onColor, 14))
    text(side, 0, 72, 104, 18, 12, white, BRAND)
    text(window, 122, 8, 400, 22, 18, white, "Dashboard").TextXAlignment =
        Enum.TextXAlignment.Left
    local state = text(window, 122, 28, 460, 14, 11, cyan, status)
    state.TextXAlignment = Enum.TextXAlignment.Left

    -- มาสคอตลอยและกะพริบตา
    local pet = make("Frame", window, { Position = UDim2.fromOffset(600, 8),
        Size = UDim2.fromOffset(40, 36), BackgroundTransparency = 1 })
    frame(pet, 2, 2, 36, 32, purple, 14)
    local eyes = { frame(pet, 11, 11, 5, 9, dark, 3), frame(pet, 24, 11, 5, 9, dark, 3) }
    TweenService:Create(pet, TweenInfo.new(1.2, Enum.EasingStyle.Sine,
        Enum.EasingDirection.InOut, -1, true),
        { Position = UDim2.fromOffset(600, 3) }):Play()
    task.spawn(function()
        while gui.Parent do
            task.wait(math.random(2, 4))
            for _, eye in ipairs(eyes) do
                eye.Size = UDim2.fromOffset(5, 2)
                eye.Position = UDim2.fromOffset(eye.Position.X.Offset, 15)
            end
            task.wait(0.15)
            for _, eye in ipairs(eyes) do
                eye.Size = UDim2.fromOffset(5, 9)
                eye.Position = UDim2.fromOffset(eye.Position.X.Offset, 11)
            end
        end
    end)

    local pages, tabs = {}, {}
    local function show(i)
        for n, p in ipairs(pages) do
            p.Visible = n == i
            tabs[n].BackgroundColor3 = n == i and onColor or offColor
        end
    end
    for i, name in ipairs({ "หน้าหลัก", "เลือกด่าน", "ตั้งค่า", "Webhook" }) do
        pages[i] = make("Frame", window, { Position = UDim2.fromOffset(122, 44),
            Size = UDim2.fromOffset(530, 370), BackgroundTransparency = 1 })
        tabs[i] = button(side, 8, 100 + (i - 1) * 44, 88, 36, name)
        tabs[i].MouseButton1Click:Connect(function() show(i) end)
    end
    local home, stagePage, settings, hookPage = table.unpack(pages)
    show(1)

    -- หน้าหลัก: สถิติ
    local stats = {}
    for i, s in ipairs({ { "เพชรทั้งหมด", cyan }, { "เพชรที่ได้เพิ่ม", green },
        { "Star Remnants", gold }, { "เวฟ", pink }, { "รอบ", purple },
        { "เวลาฟาร์ม", white } }) do
        local c = frame(home, ((i - 1) % 3) * 178, ((i - 1) // 3) * 50, 172, 46, cardColor)
        outline(c, s[2])
        frame(c, 0, 10, 3, 26, s[2], 2)
        text(c, 6, 4, 160, 14, 10, gray, s[1])
        stats[i] = text(c, 6, 19, 160, 22, 18, s[2], "...")
    end

    -- หน้าหลัก: ยูนิต 6 ช่อง
    local slots = {}
    for i = 1, 6 do
        local key = tostring(i)
        local c = frame(home, (i - 1) * 89, 102, 84, 262, cardColor, 12)
        local edge = outline(c, purple)
        text(c, 0, 3, 84, 16, 11, purple, "ช่อง " .. i)
        local view = round(make("ViewportFrame", c, { Position = UDim2.fromOffset(4, 20),
            Size = UDim2.fromOffset(76, 90), BackgroundColor3 = rgb(15, 13, 30),
            BorderSizePixel = 0, Ambient = rgb(200, 200, 200) }))
        local s = { view = view }
        s.name = text(c, 3, 113, 78, 15, 10, white, "ยังไม่วาง")
        s.level = text(c, 3, 129, 78, 15, 11, cyan, "-")
        s.kills = text(c, 3, 145, 78, 15, 11, pink, "-")
        s.placed = text(c, 3, 161, 78, 15, 10, gray, "")
        local farm = button(c, 5, 180, 74, 26, "ตัวเงิน")
        local function drawFarm()
            farm.BackgroundColor3 = cfg.farm[key] and rgb(200, 145, 30) or offColor
            edge.Color = cfg.farm[key] and gold or purple
        end
        farm.MouseButton1Click:Connect(function()
            cfg.farm[key] = not cfg.farm[key]
            saveCfg()
            drawFarm()
        end)
        drawFarm()
        local minus = button(c, 5, 212, 22, 24, "-")
        local count = text(c, 27, 212, 30, 24, 15, white, tostring(maxFor(i)))
        local plus = button(c, 57, 212, 22, 24, "+")
        local function change(step)
            cfg.max[key] = math.clamp(maxFor(i) + step, 0, 10)
            count.Text = tostring(cfg.max[key])
            saveCfg()
        end
        minus.MouseButton1Click:Connect(function() change(-1) end)
        plus.MouseButton1Click:Connect(function() change(1) end)
        text(c, 0, 240, 84, 14, 10, gray, "จำนวนวาง")
        slots[i] = s
        end
        -- เล่นท่าขยับเดียวกับยูนิตในเกม
    local function playAnim(model, copy)
        local root = copy:FindFirstChild("HumanoidRootPart")
        for _, p in ipairs(copy:GetDescendants()) do
            if p:IsA("BasePart") then p.Anchored = (p == root) end
        end
        local source = model:FindFirstChildWhichIsA("Animator", true)
        local host = copy:FindFirstChildWhichIsA("Humanoid", true)
            or copy:FindFirstChildWhichIsA("AnimationController", true)
        if not source or not host then return end
        for _, playing in ipairs(source:GetPlayingAnimationTracks()) do
            if playing.Looped and playing.Animation then
                local animator = host:FindFirstChildOfClass("Animator")
                    or make("Animator", host, {})
                local track = animator:LoadAnimation(playing.Animation)
                track.Looped = true
                track:Play()
                return
            end
        end
    end

    local function setPicture(s, model)
        s.view:ClearAllChildren()
        round(s.view)
        s.model = model
        if not model then return end
        local ok, err = pcall(function()
            local old = model.Archivable
            model.Archivable = true
            local copy = model:Clone()
            model.Archivable = old
            for _, d in ipairs(copy:GetDescendants()) do
                if d:IsA("LuaSourceContainer") then d:Destroy() end
            end
            copy.Parent = make("WorldModel", s.view, {})
            local cf, size = copy:GetBoundingBox()
            local root = copy:FindFirstChild("HumanoidRootPart")
            local front = root and root.CFrame.LookVector or cf.LookVector
            local camera = make("Camera", s.view, { FieldOfView = 35 })
            local dist = math.max(size.X, size.Y, size.Z) * 1.8
            local center = cf.Position
            camera.CFrame = CFrame.lookAt(center + front * dist, center)
            s.view.CurrentCamera = camera
            pcall(playAnim, model, copy)
            task.spawn(function()
                while s.model == model and camera.Parent do
                    if window.Visible and home.Visible then
                        local t = os.clock()
                        local turn = CFrame.Angles(0, math.sin(t * 1.2) * 0.45, 0)
                        local bob = Vector3.new(0, math.sin(t * 2.4) * size.Y * 0.025, 0)
                        local eye = center + turn:VectorToWorldSpace(front) * dist
                        camera.CFrame = CFrame.lookAt(eye + bob, center + bob)
                    end
                    task.wait(1 / 15)
                end
            end)
        end)
        if not ok then warn("[Viozxy] สร้างรูปยูนิตไม่ได้: " .. tostring(err)) end
    end

    local function refreshSlots()
        local first, count, level = {}, {}, {}
        for _, m in ipairs(units(true)) do
            local i = slotUnits[m]
            if i then
                first[i] = first[i] or m
                count[i] = (count[i] or 0) + 1
                level[i] = math.max(level[i] or 0, tonumber(statValue(m, "upgrade")) or 0)
            end
        end
        for i, s in ipairs(slots) do
            local m = first[i]
            if s.model ~= m then setPicture(s, m) end
            s.name.Text = m and tostring(statValue(m, "id") or m.Name) or "ยังไม่วาง"
            s.level.Text = m and ("อัป " .. level[i] .. " ขั้น") or "-"
            s.kills.Text = slotKills[i] and ("ฆ่า " .. comma(slotKills[i])) or "-"
            s.placed.Text = "วาง " .. (count[i] or 0) .. "/" .. maxFor(i)
        end
    end

    -- หน้าเลือกด่าน
    text(stagePage, 0, 0, 300, 18, 13, purple, "เลือกด่าน Infinite")
        .TextXAlignment = Enum.TextXAlignment.Left
    local stageButtons = {}
    local custom = input(stagePage, 0, 178, 530, 32, "หรือพิมพ์รหัสด่านเอง")
    local chosen = text(stagePage, 0, 214, 530, 16, 11, gray, "")
    local function drawStage()
        for id, b in pairs(stageButtons) do
            b.BackgroundColor3 = cfg.stage == id and onColor or offColor
        end
        chosen.Text = "ด่านที่เลือก: " .. cfg.stage
    end
    for i, s in ipairs(STAGES) do
        local b = button(stagePage, ((i - 1) % 3) * 178, 22 + ((i - 1) // 3) * 38,
            172, 32, s[2])
        stageButtons[s[1]] = b
        b.MouseButton1Click:Connect(function()
            cfg.stage = s[1]
            saveCfg()
            drawStage()
        end)
    end
    custom.FocusLost:Connect(function()
        local v = custom.Text:gsub("%s", "")
        if v ~= "" then cfg.stage = v; saveCfg(); drawStage() end
        custom.Text = ""
    end)
    drawStage()

    text(stagePage, 0, 238, 300, 18, 13, purple, "ออกที่เวฟ (0 = ไม่ออก)")
        .TextXAlignment = Enum.TextXAlignment.Left
    local minus = button(stagePage, 0, 260, 48, 32, "-1")
    local waveBox = input(stagePage, 54, 260, 90, 32, "เวฟ")
    local plus = button(stagePage, 150, 260, 48, 32, "+1")
    local function setWave(n)
        cfg.leaveWave = math.clamp(math.floor(n), 0, 999)
        waveBox.Text = tostring(cfg.leaveWave)
        saveCfg()
    end
    minus.MouseButton1Click:Connect(function() setWave(cfg.leaveWave - 1) end)
    plus.MouseButton1Click:Connect(function() setWave(cfg.leaveWave + 1) end)
    waveBox.FocusLost:Connect(function() setWave(tonumber(waveBox.Text) or cfg.leaveWave) end)
    setWave(cfg.leaveWave)

    text(stagePage, 0, 302, 300, 18, 13, purple, "เมื่อจบเกม")
        .TextXAlignment = Enum.TextXAlignment.Left
    local afterButtons = {}
    for i, a in ipairs({ { "leave", "ออกล็อบบี้" }, { "replay", "เล่นอีกรอบ" },
        { "next", "ด่านต่อไป" } }) do
        local b = button(stagePage, (i - 1) * 178, 324, 172, 34, a[2])
        afterButtons[a[1]] = b
        b.MouseButton1Click:Connect(function()
            cfg.after = a[1]
            saveCfg()
            for key, other in pairs(afterButtons) do
                other.BackgroundColor3 = cfg.after == key and onColor or offColor
            end
        end)
        b.BackgroundColor3 = cfg.after == a[1] and onColor or offColor
    end

    -- หน้าตั้งค่า
    local apply
    for i, t in ipairs({ { "join", "เข้าด่าน" }, { "start", "Auto Start" },
        { "skip", "ข้ามเวฟ" }, { "place", "วางตัว" }, { "upgrade", "อัปเกรด" },
        { "dark", "จอมืด" }, { "antiafk", "Anti-AFK" }, { "boost", "เพิ่ม FPS" } }) do
        local b = button(settings, ((i - 1) % 2) * 268, ((i - 1) // 2) * 48, 262, 40, "")
        local function draw()
            b.Text = t[2] .. ": " .. (cfg[t[1]] and "เปิด" or "ปิด")
            b.BackgroundColor3 = cfg[t[1]] and onColor or offColor
        end
        b.MouseButton1Click:Connect(function()
            cfg[t[1]] = not cfg[t[1]]
            saveCfg()
            draw()
            apply()
        end)
        draw()
    end
    text(settings, 0, 200, 530, 18, 11, gray, "ปิด \"เพิ่ม FPS\" แล้วต้องเข้าเกมใหม่ ภาพจึงจะกลับมา")

    -- หน้า Webhook
    local hook = input(hookPage, 0, 20, 530, 36, "")
    local test = button(hookPage, 0, 64, 262, 36, "ทดสอบ")
    local remove = button(hookPage, 268, 64, 262, 36, "ลบลิงก์")
    local note = text(hookPage, 0, 108, 530, 18, 12, gray, "")
    local function drawHook()
        hook.PlaceholderText = hookUrl() and "ตั้งค่าแล้ว (วางลิงก์ใหม่เพื่อเปลี่ยน)"
            or "วางลิงก์ webhook ที่นี่"
    end
    hook.FocusLost:Connect(function()
        local v = hook.Text:gsub("%s", "")
        if v == "" then return end
        if v:sub(1, 8) == "https://" and v:find("/api/webhooks/", 1, true) then
            cfg.webhook = v
            saveCfg()
            note.Text = "บันทึกแล้ว"
        else
            note.Text = "ลิงก์ไม่ถูกต้อง"
        end
        hook.Text = ""
        drawHook()
    end)
    test.MouseButton1Click:Connect(function()
        note.Text = post({ content = "✅ " .. BRAND .. " เชื่อมต่อสำเร็จ" })
            and "ส่งสำเร็จ" or "ส่งไม่สำเร็จ"
    end)
    remove.MouseButton1Click:Connect(function()
        cfg.webhook = ""
        saveCfg()
        note.Text = "ลบแล้ว"
        drawHook()
    end)
    drawHook()

    local toggle = round(make("TextButton", gui, { Position = UDim2.fromOffset(8, 8),
        Size = UDim2.fromOffset(48, 48), BackgroundColor3 = onColor,
        BorderSizePixel = 0, Text = "", Active = true, Draggable = true }), 14)
    logoOn(toggle)
    apply = function()
        bg.Visible = window.Visible and cfg.dark
        pcall(function() RunService:Set3dRenderingEnabled(not bg.Visible) end)
    end
    toggle.MouseButton1Click:Connect(function()
        window.Visible = not window.Visible
        apply()
    end)
    apply()

    local tick = 0
    local function update()
        local view = workspace.CurrentCamera.ViewportSize
        scale.Scale = math.min(view.X / 680, view.Y / 460, 1.4)
        tick += 1
        local g = gems()
        if g then
            session.startGems = session.startGems or g
            local sec = math.max(os.time() - session.since, 1)
            stats[1].Text = comma(g)
            stats[2].Text = comma(g - session.startGems)
            stats[6].Text = string.format("%d:%02d:%02d",
                sec // 3600, (sec // 60) % 60, sec % 60)
            session.last = os.time()
            if tick % 10 == 1 then writeJson(SES_FILE, session) end
        end
        stats[3].Text = comma(remnants())
        stats[4].Text = inLobby() and "ล็อบบี้" or tostring(wave())
        stats[5].Text = tostring(session.rounds)
        state.Text = status
        if window.Visible and home.Visible then refreshSlots() end
    end
    while gui.Parent do
        local ok, err = pcall(update)
        if not ok then warn("[Viozxy] UI: " .. tostring(err)) end
        task.wait(1)
    end
end)
---------------- ตำแหน่งวางตัว ----------------
local function getLanes()
    local out = {}
    local bases = workspace:FindFirstChild("_BASES")
    local pve = bases and bases:FindFirstChild("pve")
    local root = pve and pve:FindFirstChild("LANES")
    if not root then return out end
    local function order(p)
        local n = p.Name:lower()
        if n == "spawn" then return 0 end
        if n == "final" then return math.huge end
        return tonumber(n) or 1e6
    end
    local groups = root:GetChildren()
    table.insert(groups, root)
    for _, g in ipairs(groups) do
        local parts = {}
        for _, p in ipairs(g:GetChildren()) do
            if p:IsA("BasePart") then table.insert(parts, p) end
        end
        if #parts >= 2 then
            table.sort(parts, function(a, b) return order(a) < order(b) end)
            local pts = {}
            for _, p in ipairs(parts) do table.insert(pts, p.Position) end
            table.insert(out, pts)
        end
    end
    return out
end

local function pointAt(pts, frac)
    local total = 0
    for i = 2, #pts do total += (pts[i] - pts[i - 1]).Magnitude end
    local left = total * frac
    for i = 2, #pts do
        local seg = pts[i] - pts[i - 1]
        if seg.Magnitude > 0 then
            if left <= seg.Magnitude then
                return pts[i - 1] + seg.Unit * left, seg.Unit
            end
            left -= seg.Magnitude
        end
    end
end

local function sideSpots(lanes, base)
    local out = {}
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local ignore = {}
    for _, x in ipairs({ LP.Character, workspace:FindFirstChild("_UNITS"),
        workspace:FindFirstChild("_BASES") }) do
        table.insert(ignore, x)
    end
    params.FilterDescendantsInstances = ignore
    for _, d in ipairs({ 0, 0.03, -0.03, 0.06, -0.06, 0.1, -0.1 }) do
        for _, side in ipairs({ 4, -4, 7, -7, 10, -10 }) do
            for _, pts in ipairs(lanes) do
                local pos, dir = pointAt(pts, math.clamp(base + d, 0.01, 0.99))
                local right = dir and dir:Cross(Vector3.yAxis)
                if right and right.Magnitude > 0 then
                    local from = pos + right.Unit * side + Vector3.new(0, 10, 0)
                    local hit = workspace:Raycast(from, Vector3.new(0, -60, 0), params)
                    if hit then table.insert(out, hit.Position) end
                end
            end
        end
    end
    return out
end

---------------- ฟาร์ม ----------------
local function leave()
    status = "กำลังกลับล็อบบี้"
    call("teleport_back_to_lobby"); task.wait(10)
    pcall(function() TP:Teleport(LOBBY_ID, LP) end); task.wait(15)
end

local function nextStage()
    local index = 0
    for i, s in ipairs(STAGES) do
        if s[1] == cfg.stage then index = i end
    end
    cfg.stage = STAGES[index % #STAGES + 1][1]
    saveCfg()
end

local function lobby()
    local old = readJson(RUN_FILE)
    if old.start then task.spawn(report, old) end
    local i, began, warned = 0, os.clock(), false
    while inLobby() do
        if cfg.join then
            status = "กำลังเข้าด่าน " .. cfg.stage
            i = i % 4 + 1
            local room = "_lobbytemplategreen" .. i
            call("request_join_lobby", room); task.wait(2)
            call("request_lock_level", room, cfg.stage, true, DIFF); task.wait(2)
            call("request_start_game", room); task.wait(22)
            if not warned and os.clock() - began > 150 then
                warned = true
                post({ content = "⚠️ ค้างในล็อบบี้ เข้ามาเช็กหน่อย" })
            end
        else
            status = "ปิดเข้าด่านอยู่"
            task.wait(2)
        end
    end
end

local function stage()
    local team, lanes, spots, farmSpots = {}, {}, {}, {}
    local placed, fails, farmUnits, waitUntil = {}, {}, {}, {}
    local oriented, turn, reported, finishedAt = false, 0, false, nil
    local lastWave, lastChange, lastScan, lastSkip = -1, os.clock(), -30, 0
    local lastPlaced = os.clock()

    local function reset()
        for _, t in ipairs({ placed, fails, farmUnits, waitUntil, slotUnits }) do
            table.clear(t)
        end
        turn, reported, finishedAt, lastPlaced = 0, false, nil, os.clock()
        lastWave, lastChange = -1, os.clock()
        session.rounds += 1
        newRun()
    end
    reset()

    local function nextUnit()
        local best, bestScore
        for _, u in ipairs(team) do
            local n = placed[u.slot] or 0
            if n < maxFor(u.slot) then
                local score = n * 100 + (cfg.farm[tostring(u.slot)] and 0 or 10)
                    + (fails[u.slot] or 0)
                if not bestScore or score < bestScore then best, bestScore = u, score end
            end
        end
        return best
    end

    local function tryPlace(u)
        local isFarm = cfg.farm[tostring(u.slot)]
        local before, taken = {}, {}
        for _, m in ipairs(units(true)) do
            before[m] = true
            local root = m:FindFirstChild("HumanoidRootPart")
            if root then table.insert(taken, root.Position) end
        end
        local free = {}
        for _, pos in ipairs(isFarm and farmSpots or spots) do
            local ok = true
            for _, other in ipairs(taken) do
                local d = other - pos
                if Vector3.new(d.X, 0, d.Z).Magnitude < 2.5 then ok = false; break end
            end
            if ok then table.insert(free, pos) end
            if #free >= 24 then break end
        end
        if #free == 0 then return end
        turn += 1
        local n = isFarm and (fails[u.slot] or 0) or turn
        call("spawn_unit", u.id, CFrame.new(free[(n // 2) % #free + 1]))
        task.wait(0.6)
        for _, m in ipairs(units(true)) do
            if not before[m] then
                placed[u.slot] = (placed[u.slot] or 0) + 1
                slotUnits[m] = u.slot
                fails[u.slot] = 0
                lastPlaced = os.clock()
                if isFarm then farmUnits[m] = true end
                return
            end
        end
        fails[u.slot] = (fails[u.slot] or 0) + 1
    end

    local function upgradeOne()
        local now, pick = os.clock(), nil
        for _, m in ipairs(units(true)) do
            local at = waitUntil[m] or 0
            if at <= now and (not pick or (farmUnits[m] and not farmUnits[pick])
                or (farmUnits[m] == farmUnits[pick] and at < (waitUntil[pick] or 0))) then
                pick = m
            end
        end
        if not pick then return end
        local before = statValue(pick, "upgrade")
        call("upgrade_unit_ingame", pick)
        task.wait(0.35)
        local failed = before ~= nil and statValue(pick, "upgrade") == before
        waitUntil[pick] = os.clock() + (failed and 4 or 0)
    end

    while not inLobby() do
        local w, done = wave(), finished()
        if (w < lastWave) or (reported and not done) then reset() end
        if w ~= lastWave then lastWave, lastChange = w, os.clock() end
        if not done then collect() end

        if done then
            finishedAt = finishedAt or os.clock()
            if not reported then
                reported = true
                status = "จบเกม กำลังส่งรายงาน"
                task.wait(4)
                collect()
                report(run)
                run = {}
                if cfg.after == "next" then nextStage(); leave()
                elseif cfg.after == "leave" then leave() end
            elseif cfg.after == "replay" then
                status = "โหวตเล่นอีกรอบ"
                call("set_game_finished_vote", "replay")
                task.wait(8)
                if os.clock() - finishedAt > STUCK_AFTER then leave() end
            else
                leave()
            end
        elseif cfg.leaveWave > 0 and w >= cfg.leaveWave then
            collect()
            leave()
        elseif os.clock() - lastChange > STUCK_AFTER then
            collect()
            leave()
        elseif w == 0 then
            status = "รอเริ่มด่าน"
            if cfg.start then call("vote_start") end
            lastPlaced = os.clock()
        else
            if cfg.skip and os.clock() - lastSkip > 5 then
                lastSkip = os.clock()
                call("vote_wave_skip")
            end
            if #lanes == 0 then lanes = getLanes() end
            if not oriented and #lanes > 0 then
                local enemy = units(false)[1]
                local root = enemy and enemy:FindFirstChild("HumanoidRootPart")
                if root then
                    for _, pts in ipairs(lanes) do
                        if w == 1 and (pts[#pts] - root.Position).Magnitude
                            < (pts[1] - root.Position).Magnitude then
                            for i = 1, #pts // 2 do
                                pts[i], pts[#pts - i + 1] = pts[#pts - i + 1], pts[i]
                            end
                        end
                    end
                    oriented = true
                elseif w >= 2 then
                    oriented = true
                end
                if oriented then
                    spots = sideSpots(lanes, PATH_PERCENT)
                    farmSpots = sideSpots(lanes, 1 - FARM_PERCENT)
                end
            end
            if oriented and #team == 0 and os.clock() - lastScan > 20 then
                team, lastScan = equipped(), os.clock()
            end

            local pending = oriented and nextUnit()
            if cfg.place and pending then
                status = "กำลังวางช่อง " .. pending.slot
                tryPlace(pending)
            end
            local stalled = os.clock() - lastPlaced
            if cfg.upgrade and (not cfg.place or (#team > 0 and not pending)
                or stalled > 60) then
                status = "กำลังอัปเกรด"
                upgradeOne()
            end
        end
        task.wait(0.5)
    end
end

LP.Idled:Connect(function()
    if cfg.antiafk then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end)

task.spawn(function()
    task.wait(8)
    if inLobby() then lobby() else stage() end
end)
