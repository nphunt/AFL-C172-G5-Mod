-- g5_setup.lua: the G5 setup window, and dragging the G5s in the cockpit.
-- Added for the Airfoillabs C172 NG Analog; not part of the original G5.
require("XPLMDefs")
require("XPLMDisplay")
require("XPLMPanelGraphics")

local S = { selected = nil, together = false, drag_mode = false }
local U, Panel, units, Pick
local log = function() end

local win = nil                 -- the setup window
local frames = {}               -- place -> { win, place, shown }: drag frames over the G5s
local drag = nil                -- { place, z, x, y }: the point of the G5 that was grabbed
local draw_error = false
-- the bezel around its centre, and its front face (m)
local BL, BR, BB, BT, FRONT = -0.0435, 0.0435, -0.0435, 0.0481, 0.0078
local WHEEL_M = 0.001
local function box(p)       -- the breaker plate has its own size
    local b = p.box
    if b then return b[1], b[2], b[3], b[4], b[5] end
    return BL, BR, BB, BT, FRONT
end

function S.init(util, panel, unit_list)
    U, Panel, units = util, panel, unit_list
    log = U.log
    S.selected = panel.places[1]
end

function S.dragging() return drag ~= nil end

-- dragging in the cockpit ----------------------------------------------------
-- the mouse on the front plane of a G5, relative to its bezel centre
local function on_plane(x, y, p)
    local o, d = Pick.ray(x, y)
    if not o then return nil end
    local b = Panel.base(p)
    local _, _, _, _, front = box(p)
    local t = (b[3] + front - o[3]) / d[3]
    if not (t > 0) then return nil end
    return o[1] + t * d[1] - b[1], o[2] + t * d[2] - b[2]
end

local function corners(p)
    local b, pts = Panel.base(p), {}
    local l, r, bt, tp, front = box(p)
    for _, c in ipairs({ { l, bt }, { r, bt }, { r, tp }, { l, tp } }) do
        local x, y = Pick.project({ b[1] + c[1], b[2] + c[2], b[3] + front })
        if not x then return nil end
        pts[#pts + 1] = { x = x, y = y }
    end
    return pts
end

local function guard(name, fn, fallback)
    return function(...)
        local ok, r = pcall(fn, ...)
        if ok then return r end
        log("setup: " .. name .. " error " .. tostring(r))
        drag = nil
        return fallback
    end
end

local on_draw = guard("frame", function(_, f)
    Pick.capture()
    local pts = corners(f.place)
    if not pts then return end
    local sel = f.place == S.selected or S.together
    local col = sel and XPLMMakeColor(0.1, 0.9, 1, 1) or XPLMMakeColor(1, 1, 1, 0.55)
    XPLMLineLoopWithWidth(col, sel and 3 or 2, pts, 4)
end)

local on_mouse = guard("drag", function(_, x, y, mouse, f)
    if mouse == XPLMMouseStatus.xplm_MouseDown then
        S.selected = f.place
        local px, py = on_plane(x, y, f.place)
        if px then drag = { place = f.place, x = px, y = py } end
    elseif drag and mouse == XPLMMouseStatus.xplm_MouseDrag then
        local px, py = on_plane(x, y, drag.place)
        if px then Panel.move(drag.place, { px - drag.x, py - drag.y, 0 }, S.together) end
    elseif mouse == XPLMMouseStatus.xplm_MouseUp then
        drag = nil
    end
    return 1
end, 1)

local on_wheel = guard("wheel", function(_, x, y, wheel, clicks, f)
    if wheel == 0 and clicks ~= 0 then
        S.selected = f.place
        Panel.move(f.place, { 0, 0, clicks * WHEEL_M }, S.together)
    end
    return true
end, true)

local on_cursor = guard("cursor", function() return XPLMCursorStatus.xplm_CursorFourArrows end, 0)

local function frame_for(p)
    local f = frames[p]
    if f then return f end
    f = { place = p, shown = false }
    f.win = XPLMCreateWindowEx({
        left = 0, top = 1, right = 1, bottom = 0, visible = false,
        drawWindowFunc = on_draw,
        handleMouseClickFunc = on_mouse,
        handleRightClickFunc = function() return 1 end,
        handleMouseWheelFunc = on_wheel,
        handleCursorFunc = on_cursor,
        refcon = f,
        decorateAsFloatingWindow = XPLMWindowDecoration.xplm_WindowDecorationNone,
        layer = XPLMWindowLayer.xplm_WindowLayerFlightOverlay,
        contentType = XPLMWindowContentType.xplm_WindowContentTypePanelGraphics,
    })
    frames[p] = f
    return f
end

local function hide_frame(f)
    if f.shown then XPLMSetWindowIsVisible(f.win, false) f.shown = false end
end

local function update_frames()
    for p, f in pairs(frames) do
        if not Panel.is_shown(p) then       -- hidden or removed
            if drag and drag.place == p then drag = nil end
            XPLMDestroyWindow(f.win)
            frames[p] = nil
        end
    end
    if not S.drag_mode then
        drag = nil
        for _, f in pairs(frames) do hide_frame(f) end
        return
    end
    Pick.update_camera()
    for _, p in ipairs(Panel.places) do
        if Panel.is_shown(p) then
            local f = frame_for(p)
            local pts = Pick.camera_ok() and corners(p) or nil
            if pts then
                local l, r, b, t = math.huge, -math.huge, math.huge, -math.huge
                for _, q in ipairs(pts) do
                    l, r, b, t = math.min(l, q.x), math.max(r, q.x), math.min(b, q.y), math.max(t, q.y)
                end
                XPLMSetWindowGeometry(f.win, math.floor(l) - 3, math.ceil(t) + 3, math.ceil(r) + 3, math.floor(b) - 3)
                if not f.shown then XPLMSetWindowIsVisible(f.win, true) f.shown = true end
            elseif not (drag and drag.place == p) then
                hide_frame(f)
            end
        end
    end
end

-- the window ------------------------------------------------------------------
local function push(place, x, y, z) Panel.request("move", place, { { x, y, z }, S.together }) end

local function steps(p, axis, minus, plus)
    local function b(label, mm)
        if imgui.Button(label .. "##" .. axis .. mm) then
            local d = { 0, 0, 0 }
            d[axis] = mm / 1000
            push(p, d[1], d[2], d[3])
        end
    end
    b(minus .. " 10", -10) imgui.SameLine() b(minus .. " 1", -1) imgui.SameLine()
    b(plus .. " 1", 1) imgui.SameLine() b(plus .. " 10", 10)
end

local function body()
    local _, v = imgui.Checkbox("Show G5s in the panel", Panel.on)
    if v ~= Panel.on then Panel.request("toggle") end
    _, S.drag_mode = imgui.Checkbox("Move with the mouse", S.drag_mode)
    _, S.together = imgui.Checkbox("Move all together", S.together)
    if S.drag_mode then
        imgui.TextWrapped("Drag a framed G5 in the cockpit. Mouse wheel over it: closer / further. "
            .. "Knobs and buttons work again when you untick this.")
    end
    imgui.Separator()
    for _, p in ipairs(Panel.places) do
        local _, on = imgui.Checkbox("##show" .. p.id, p.on)
        if on ~= p.on then Panel.request("show", p, on) end
        imgui.SameLine()
        if imgui.RadioButton(p.name .. "##sel" .. p.id, S.selected == p) then S.selected = p end
        if p.extra then
            imgui.SameLine(300)
            if imgui.SmallButton("Remove##" .. p.id) then Panel.request("remove", p) end
        end
    end
    if Panel.can_add() then
        if imgui.Button("Add PFD copy") then Panel.request("add", 1) end
        imgui.SameLine()
        if imgui.Button("Add HSI copy") then Panel.request("add", 2) end
    else
        imgui.TextUnformatted("4 copies is the most.")
    end
    imgui.Separator()
    local p = S.selected
    if p then
        imgui.TextUnformatted((S.together and "Move all" or ("Move " .. p.name)) .. " (mm)")
        steps(p, 1, "Left", "Right")
        steps(p, 2, "Down", "Up")
        steps(p, 3, "Into panel", "To me")
        imgui.TextUnformatted(string.format("%s: right %.0f, up %.0f, to me %.0f from its start", p.name,
            (p.pos[1] - p.home[1]) * 1000, (p.pos[2] - p.home[2]) * 1000, (p.pos[3] - p.home[3]) * 1000))
        if imgui.Button("Reset " .. p.name .. "##home") then Panel.request("home", p) end
        imgui.SameLine()
        if imgui.Button("Reset all positions") then Panel.request("home_all") end
    end
    imgui.Separator()
    imgui.TextUnformatted("Circuit breakers (ticked = in)")
    for n = 1, 2 do
        local is_in = not Panel.Breakers.out[n]
        local _, v2 = imgui.Checkbox(Panel.Breakers.NAME[n] .. "##cb", is_in)
        if v2 ~= is_in then Panel.request("breaker", n) end
        if n == 1 then imgui.SameLine() end
    end
    imgui.Separator()
    if imgui.Button("PFD pop-up") then Panel.request("popup1") end
    imgui.SameLine()
    if imgui.Button("HSI pop-up") then Panel.request("popup2") end
end

local function draw(_, w, h)
    imgui.SetNextWindowPos(0, 0)
    imgui.SetNextWindowSize(w, h)
    -- NoTitleBar 1, NoResize 2, NoMove 4, NoCollapse 32
    if imgui.Begin("g5_setup", true, 39) then
        local ok, err = pcall(body)
        if not ok and not draw_error then
            draw_error = true
            log("setup: window error " .. tostring(err))
        end
    end
    imgui.End()
end

function S.toggle()
    if win then
        local vis = not XPLMGetWindowIsVisible(win)
        XPLMSetWindowIsVisible(win, vis)
        if vis then XPLMBringWindowToFront(win) end
        return
    end
    if not (XLuaCreateImguiWindow and imgui) then
        log("setup: this xLua cannot open windows (2.0.0 or later is needed)")
        return
    end
    local l, t = Pick.screen_corner()
    win = XLuaCreateImguiWindow({ left = l + 40, top = t - 90, right = l + 460, bottom = t - 660, visible = true,
        drawWindowFunc = draw, decorateAsFloatingWindow = XPLMWindowDecoration.xplm_WindowDecorationRoundRectangle,
        layer = XPLMWindowLayer.xplm_WindowLayerFloatingWindows })
    if win then XPLMSetWindowTitle(win, "Garmin G5 setup") else log("setup: X-Plane did not open the window") end
end

-- once per frame, from g5_panel.lua
function S.update()
    -- closing the window ends mouse moving, so the knobs always come back
    if S.drag_mode and not (win and XPLMGetWindowIsVisible(win)) then S.drag_mode = false end
    local there = false
    for _, p in ipairs(Panel.places) do there = there or p == S.selected end
    if not there then S.selected = Panel.places[1] end
    for _, u in ipairs(units) do u.Pick.paused = S.drag_mode end
    local ok, err = pcall(update_frames)
    if not ok then
        log("setup: move error " .. tostring(err))
        S.drag_mode = false
    end
end

function S.set_pick(pick) Pick = pick end

function S.disable()
    drag, S.drag_mode = nil, false
    for p, f in pairs(frames) do pcall(XPLMDestroyWindow, f.win) frames[p] = nil end
    if win then pcall(XLuaDestroyImguiWindow, win) win = nil end
end

return S
