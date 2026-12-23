-- g5_breakers.lua: a circuit breaker for each G5, on a small plate in the panel.
-- Added for the Airfoillabs C172 NG Analog; not part of the original G5.
-- A pulled breaker takes the aircraft power from that G5 only: on the ground it
-- counts down and shuts off, in the air it goes to its battery. The HSI's breaker
-- also feeds the magnetometer, so pulling it takes magnetic heading from both.
require("XPLMDefs")
require("XPLMDataAccess")
require("XPLMDisplay")
require("XPLMUtilities")

local B = { out = { false, false } }
local U, Panel, Pick
local log = function() end
local wins, drs, cmds = {}, {}, {}
local pos = { 0, 0 }                -- 0 in .. 1 out, eased for the 3D model
local last_t = nil
-- button centres on the plate (3D/G5_breakers.obj), its front, click radius (m)
local BX, BY, FRONT, CLICK = { -0.0125, 0.0125 }, -0.0042, 0.0072, 0.0090
local PREFIX = { "laminar/g5/", "laminar/g5_2/" }
B.NAME = { "G5 PFD", "G5 HSI" }

function B.init(util, panel, pick)
    U, Panel, Pick = util, panel, pick
    log = U.log
end

function B.toggle(n)
    B.out[n] = not B.out[n]
    log("breaker " .. B.NAME[n] .. (B.out[n] and " pulled" or " pushed in"))
    Panel.touch()
end

function B.anim() return { pos[1], pos[2] } end

local function hit(n, x, y)
    local p = B.place
    if not p or not Panel.is_shown(p) then return false end
    local o, d = Pick.ray(x, y)
    if not o then return false end
    local b = Panel.base(p)
    local t = (b[3] + FRONT - o[3]) / d[3]
    if not (t > 0) then return false end
    local dx, dy = o[1] + t * d[1] - b[1] - BX[n], o[2] + t * d[2] - b[2] - BY
    return dx * dx + dy * dy <= CLICK * CLICK
end

function B.enable()
    for n = 1, 2 do
        drs[n] = U.reg_float(PREFIX[n] .. "breaker_out", function() return pos[n] end)
        local ref = XPLMCreateCommand(PREFIX[n] .. "breaker_toggle", B.NAME[n] .. " circuit breaker in / out")
        cmds[n] = { ref, U.reg_cmd(ref, function(_, phase) if phase == 0 then Panel.request("breaker", n) end end) }
        pos[n] = B.out[n] and 1 or 0
        wins[n] = { shown = false, win = XPLMCreateWindowEx({
            left = 0, top = 1, right = 1, bottom = 0, visible = false,
            drawWindowFunc = function() pcall(Pick.capture) end,
            handleMouseClickFunc = function(_, x, y, mouse)
                if mouse == XPLMMouseStatus.xplm_MouseDown then
                    local ok, h = pcall(hit, n, x, y)
                    if ok and h then Panel.request("breaker", n) end
                end
                return 1
            end,
            handleCursorFunc = function(_, x, y)
                local ok, h = pcall(hit, n, x, y)
                return ok and h and XPLMCursorStatus.xplm_CursorButton or XPLMCursorStatus.xplm_CursorDefault
            end,
            decorateAsFloatingWindow = XPLMWindowDecoration.xplm_WindowDecorationNone,
            layer = XPLMWindowLayer.xplm_WindowLayerFlightOverlay,
        }) }
    end
end

local function show(w, v)
    if w.win and w.shown ~= v then
        XPLMSetWindowIsVisible(w.win, v)
        w.shown = v
    end
end

-- once per frame, after the camera of g5_pick.lua is up to date
function B.update(moving)
    local t = XPLMGetElapsedTime()
    local step = last_t and math.max(0, math.min(0.1, t - last_t)) / 0.12 or 1
    last_t = t
    for n = 1, 2 do
        local want = B.out[n] and 1 or 0
        pos[n] = pos[n] < want and math.min(want, pos[n] + step) or math.max(want, pos[n] - step)
        local l, r, b, tp = math.huge, -math.huge, math.huge, -math.huge
        local ok = not moving and B.place and Panel.is_shown(B.place) and Pick.camera_ok()
        if ok then
            local c = Panel.base(B.place)
            for i = 0, 3 do
                local x, y = Pick.project({ c[1] + BX[n] + (i % 2 == 0 and -CLICK or CLICK),
                    c[2] + BY + (i < 2 and -CLICK or CLICK), c[3] + FRONT })
                if not x then ok = false break end
                l, r, b, tp = math.min(l, x), math.max(r, x), math.min(b, y), math.max(tp, y)
            end
        end
        if ok then
            XPLMSetWindowGeometry(wins[n].win, math.floor(l), math.ceil(tp), math.ceil(r), math.floor(b))
        end
        show(wins[n], ok and true or false)
    end
end

function B.disable()
    for n = 1, 2 do
        if wins[n] and wins[n].win then pcall(XPLMDestroyWindow, wins[n].win) end
        if drs[n] then pcall(U.unreg_dataref, drs[n]) end
        if cmds[n] then pcall(U.unreg_cmd, cmds[n][1], cmds[n][2]) end
    end
    wins, drs, cmds, last_t = {}, {}, {}, nil
end

return B
