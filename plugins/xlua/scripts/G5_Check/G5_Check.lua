--[[ XLua 2.0 ]]
-- G5_Check: read-only logger for fitting the G5 to the Airfoillabs C172 NG Analog.
-- It only reads values. It never writes a dataref or fires a command.
-- Once a second it adds a row to G5_Check_log.csv (next to this file) when a
-- switch, mode or course changed, and at least every 30 seconds.
-- When testing is finished, delete the G5_Check folder.
require("XPLMDataAccess")
require("XPLMUtilities")
require("XPLMPlanes")
require("XPLMProcessing")

-- column, dataref, array index (nil = not an array), step that counts as a change
local ITEMS = {
    { "bus0_v", "sim/cockpit2/electrical/bus_volts", 0, 1 },
    { "bus1_v", "sim/cockpit2/electrical/bus_volts", 1, 1 },
    { "bus2_v", "sim/cockpit2/electrical/bus_volts", 2, 1 },
    { "bus3_v", "sim/cockpit2/electrical/bus_volts", 3, 1 },
    { "bus4_v", "sim/cockpit2/electrical/bus_volts", 4, 1 },
    { "bus5_v", "sim/cockpit2/electrical/bus_volts", 5, 1 },
    { "sim_battery_on", "sim/cockpit2/electrical/battery_on", 0, 1 },
    { "sim_avionics_on", "sim/cockpit2/switches/avionics_power_on", nil, 1 },
    { "afl_battery", "C172/electric/battery/toggle", nil, 0.5 },
    { "afl_alternator", "C172/electric/alternator/toggle", nil, 0.5 },
    { "afl_nav_gps_switch", "C172/cockpit/navGpsSwitch", nil, 0.5 },
    { "hsi_source_0nav1_1nav2_2gps", "sim/cockpit2/radios/actuators/HSI_source_select_pilot", nil, 1 },
    { "g5_course", "sim/cockpit2/radios/actuators/hsi_obs_deg_mag_pilot", nil, 1 },
    { "vor1_course", "sim/cockpit2/radios/actuators/nav_obs_deg_mag_pilot", 0, 1 },
    { "g5_cdi_dots", "sim/cockpit2/radios/indicators/hsi_hdef_dots_pilot", nil, 0.25 },
    { "vor1_cdi_dots", "sim/cockpit2/radios/indicators/nav1_hdef_dots_pilot", nil, 0.25 },
    { "heading_bug", "sim/cockpit2/autopilot/heading_dial_deg_mag_pilot", nil, 1 },
    { "g5_heading", "sim/cockpit2/gauges/indicators/heading_AHARS_deg_mag_pilot", nil, 10 },
    { "gyro_heading", "sim/cockpit2/gauges/indicators/heading_vacuum_deg_mag_pilot", nil, 10 },
    { "track", "sim/cockpit2/gauges/indicators/ground_track_mag_pilot", nil, 1000 },
    { "gs_kt", "sim/cockpit2/gauges/indicators/ground_speed_kt", nil, 1000 },
    { "tas_kt", "sim/cockpit2/gauges/indicators/true_airspeed_kts_pilot", nil, 1000 },
    { "wind_from", "sim/cockpit2/gauges/indicators/wind_heading_deg_mag", nil, 1000 },
    { "wind_kt", "sim/cockpit2/gauges/indicators/wind_speed_kts", nil, 1000 },
    { "baro_inhg", "sim/cockpit2/gauges/actuators/barometer_setting_in_hg_pilot", nil, 0.01 },
    { "ap_servos", "sim/cockpit2/autopilot/servos_on", nil, 1 },
    { "ap_hdg", "sim/cockpit2/autopilot/heading_status", nil, 1 },
    { "ap_nav", "sim/cockpit2/autopilot/nav_status", nil, 1 },
    { "ap_apr", "sim/cockpit2/autopilot/approach_status", nil, 1 },
    { "ap_roll", "sim/cockpit2/autopilot/roll_status", nil, 1 },
    { "ap_vs", "sim/cockpit2/autopilot/vvi_status", nil, 1 },
    { "ap_alt", "sim/cockpit2/autopilot/altitude_hold_status", nil, 1 },
    { "ap_gs", "sim/cockpit2/autopilot/glideslope_status", nil, 1 },
    { "g5_mode", "laminar/g5/main_mode", nil, 1 },
    { "g5_2_mode", "laminar/g5_2/main_mode", nil, 1 },
}
local FULL_ROW_S = 30       -- a row at least this often
local MAX_ROWS = 5000       -- then it stops, so the file stays small

local T_INT, T_FLOAT, T_DOUBLE, T_FARR, T_IARR = 1, 2, 4, 8, 16
local handles, last, file, loop = {}, {}, nil, nil
local since, rows = 1e9, 0

local function log(s) XPLMDebugString("[G5_Check] " .. s .. "\n") end
local function has(t, b) return math.floor((t or 0) / b) % 2 == 1 end

local function folder()
    -- where xLua loaded this file from; the aircraft path is only the fallback
    local info = debug and debug.getinfo and debug.getinfo(1, "S")
    local src = info and info.source or ""
    if src:sub(1, 1) == "@" then
        local d = src:sub(2):gsub("\\", "/"):match("^(.*)/[^/]*$")
        if d and d ~= "" then return d end
    end
    local m = XPLMGetNthAircraftModel(0)
    local acf = type(m) == "table" and (m.outPath or m[2]) or m
    if type(acf) == "table" then acf = acf[1] end      -- xLua wraps strings in a table
    acf = tostring(acf or "")
    return (acf:gsub("\\", "/"):match("^(.*)/[^/]*$") or ".") .. "/plugins/xlua/scripts/G5_Check"
end

local function read(i, it)
    local h = handles[i]
    if h == nil then                       -- the aircraft may create its datarefs late
        h = XPLMFindDataRef(it[2])
        if h == nil then return nil end
        handles[i] = h
    end
    local t = XPLMGetDataRefTypes(h)
    if has(t, T_FLOAT) then return XPLMGetDataf(h) end
    if has(t, T_INT) then return XPLMGetDatai(h) end
    if has(t, T_DOUBLE) then return XPLMGetDatad(h) end
    local out = {}
    if has(t, T_FARR) then XPLMGetDatavf(h, out, it[3] or 0, 1) return out[1] end
    if has(t, T_IARR) then XPLMGetDatavi(h, out, it[3] or 0, 1) return out[1] end
    return nil
end

local function sample()
    local vals, changed = {}, false
    for i, it in ipairs(ITEMS) do
        local v = read(i, it)
        vals[i] = v
        local o = last[i]
        if (v == nil) ~= (o == nil) or (v and o and math.abs(v - o) >= it[4] * 0.999) then changed = true end
    end
    if not changed and since < FULL_ROW_S then return end
    since, rows = 0, rows + 1
    local txt = { string.format("%.1f", XPLMGetElapsedTime()) }
    for i = 1, #ITEMS do
        last[i] = vals[i]
        txt[#txt + 1] = vals[i] and string.format("%.2f", vals[i]) or "missing"
    end
    file:write(table.concat(txt, ","), "\n")
    file:flush()
end

local function tick()
    if not file or rows >= MAX_ROWS then return 0 end
    since = since + 1
    local ok, err = pcall(sample)
    if not ok then log("stopped: " .. tostring(err)) return 0 end
    return 1
end

function XPluginEnable()
    handles, last, since, rows = {}, {}, 1e9, 0
    local path = folder() .. "/G5_Check_log.csv"
    local err
    file, err = io.open(path, "w")
    if not file then
        log("cannot write " .. path .. ": " .. tostring(err))
        return true
    end
    local head = { "seconds" }
    for _, it in ipairs(ITEMS) do head[#head + 1] = it[1] end
    file:write(table.concat(head, ","), "\n")
    file:flush()
    log("logging to " .. path)
    loop = XPLMCreateFlightLoop({
        phase = XPLMFlightLoopPhaseType.xplm_FlightLoop_Phase_AfterFlightModel,
        callbackFunc = tick })
    XPLMScheduleFlightLoop(loop, 1, true)
    return true
end

function XPluginDisable()
    if loop then XPLMDestroyFlightLoop(loop) loop = nil end
    if file then file:close() file = nil end
end
