-- Onboarding.app (Welcome) controller (Kahlua Lua 5.5)

local TOTAL_PAGES = 5
local current_page = 1
local current_theme = 0
local current_accent = 0
local current_scale_idx = 0
local dock_intellihide = 1
local night_light = 0
local skipped_from_p1 = false

local accent_names = {
    "Blue", "Purple", "Pink", "Red",
    "Orange", "Yellow", "Green", "Graphite"
}

local scale_q16_vals = { 65536, 81920, 98304, 131072 }
local scale_labels = {
    "100%",
    "125%",
    "150%",
    "200%"
}
local scale_badges = { "1.0x", "1.25x", "1.5x", "2.0x" }
local scale_classes = { "sc-100", "sc-125", "sc-150", "sc-200" }
local scale_demo_ids = {
    "scale-demo-win",
    "scale-demo-hdr",
    "scale-demo-title",
    "scale-demo-body",
    "scale-demo-btn"
}

local function update_chrome()
    ui_set_active("wizard-stack", "page-" .. tostring(current_page))

    local on_first = (current_page == 1)
    local on_last = (current_page == TOTAL_PAGES)
    ui_set_class("btn-skip", "hidden", not on_first)
    ui_set_class("btn-prev", "hidden", on_first)
    ui_set_class("btn-next", "hidden", on_last)
    ui_set_class("btn-finish", "hidden", not on_last)

    for i = 1, TOTAL_PAGES do
        ui_set_class("dot-" .. tostring(i), "dot-active", i == current_page)
    end
end

local function goto_page(p)
    if p < 1 then p = 1 end
    if p > TOTAL_PAGES then p = TOTAL_PAGES end
    if p ~= current_page then
        current_page = p
        update_chrome()
    end
end

local function scale_q16_to_idx(q16)
    if q16 == nil or q16 <= 0 then
        return 0
    end
    if q16 < 73728 then
        return 0
    elseif q16 < 90112 then
        return 1
    elseif q16 < 114688 then
        return 2
    end
    return 3
end

local function apply_theme_ui(t)
    if t ~= 1 then t = 0 end
    current_theme = t
    ui_set_class("card-light", "style-card-active", t == 0)
    ui_set_class("card-dark", "style-card-active", t == 1)
end

local function apply_accent_ui(idx, accent_name)
    if idx == nil or idx < 0 or idx > 7 then
        idx = 0
    end
    for i = 0, 7 do
        local active = (i == idx)
        ui_set_class("swatch-ring-" .. tostring(i), "swatch-ring-active", active)
        ui_set_class("accent-dot-" .. tostring(i), "hidden", not active)
    end
    current_accent = idx
    local name = (accent_name ~= nil and accent_name ~= "") and accent_name or (accent_names[idx + 1] or "Blue")
    ui_set_text("accent-readout", "Accent Color: " .. name)
end

local function apply_scale_ui(idx)
    if idx == nil or idx < 0 or idx > 3 then
        idx = 0
    end
    for i = 0, 3 do
        ui_set_class("scale-" .. tostring(i), "scale-active", i == idx)
    end
    current_scale_idx = idx
    local lbl = scale_labels[idx + 1] or "100%"
    local bdg = scale_badges[idx + 1] or "1.0x"
    local active_cls = scale_classes[idx + 1] or "sc-100"
    ui_set_text("scale-preview-lbl", lbl)
    ui_set_text("scale-badge", bdg)

    for j = 1, #scale_demo_ids do
        local node_id = scale_demo_ids[j]
        for k = 1, #scale_classes do
            ui_set_class(node_id, scale_classes[k], false)
        end
        ui_set_class(node_id, active_cls, true)
    end
end

local function apply_dock_ui(val)
    local enabled = (val ~= nil and val ~= 0)
    if enabled then
        dock_intellihide = 1
        ui_set_checked("sw-dock", true)
        ui_set_text("dock-pref-desc", "Automatically hide the dock when a window overlaps it")
        ui_set_class("ergo-dock", "ergo-dock-hidden", true)
        ui_set_class("ergo-win", "ergo-win-expanded", true)
        ui_set_text("ergo-dock-state", "Auto-hides")
    else
        dock_intellihide = 0
        ui_set_checked("sw-dock", false)
        ui_set_text("dock-pref-desc", "Keep the dock visible along the bottom edge")
        ui_set_class("ergo-dock", "ergo-dock-hidden", false)
        ui_set_class("ergo-win", "ergo-win-expanded", false)
        ui_set_text("ergo-dock-state", "Always visible")
    end
end

local function apply_night_ui(val)
    local level = val or 0
    if level < 0 then level = 0 end
    if level > 100 then level = 100 end
    night_light = level
    local on = (level > 0)
    if on then
        ui_set_checked("sw-night", true)
        ui_set_text("night-pref-desc", "Warm screen tint is on")
        ui_set_class("ergo-stage", "ergo-day", false)
        ui_set_class("ergo-stage", "ergo-night", true)
        ui_set_class("ergo-win", "ergo-win-warm", true)
        ui_set_class("ergo-win-hdr", "ergo-win-hdr-warm", true)
        ui_set_class("ergo-temp-pill", "ergo-temp-pill-warm", true)
        ui_set_text("ergo-temp-pill", "Night Light · Warm")
    else
        ui_set_checked("sw-night", false)
        ui_set_text("night-pref-desc", "Use warmer colors in the evening")
        ui_set_class("ergo-stage", "ergo-night", false)
        ui_set_class("ergo-stage", "ergo-day", true)
        ui_set_class("ergo-win", "ergo-win-warm", false)
        ui_set_class("ergo-win-hdr", "ergo-win-hdr-warm", false)
        ui_set_class("ergo-temp-pill", "ergo-temp-pill-warm", false)
        ui_set_text("ergo-temp-pill", "Daylight")
    end
end

-- Radio / Toggle write guards prevent redundant IPC & external-sync feedback loops
local function select_theme(t)
    if t ~= 1 then t = 0 end
    if t == current_theme then
        return
    end
    apply_theme_ui(t)
    ui_set_appearance(current_theme, -1, 0)
end

local function select_accent(idx)
    if idx == nil or idx < 0 or idx > 7 then
        idx = 0
    end
    if idx == current_accent then
        return
    end
    apply_accent_ui(idx)
    ui_set_appearance(-1, current_accent, 0)
end

local function select_scale(idx)
    if idx == nil or idx < 0 or idx > 3 then
        idx = 0
    end
    if idx == current_scale_idx then
        return
    end
    apply_scale_ui(idx)
    local q16 = scale_q16_vals[current_scale_idx + 1] or 65536
    ui_set_appearance(-1, -1, q16)
end

local function finish_onboarding()
    ui_set_prefs(-1, -1, -1, 1, -1, -1)
    ui_close()
end

-- Navigation handlers
function on_next()
    skipped_from_p1 = false
    goto_page(current_page + 1)
end

function on_prev()
    if current_page == TOTAL_PAGES and skipped_from_p1 then
        skipped_from_p1 = false
        goto_page(1)
    else
        skipped_from_p1 = false
        goto_page(current_page - 1)
    end
end

function on_skip_all()
    ui_set_prefs(-1, -1, -1, 1, -1, -1)
    skipped_from_p1 = true
    goto_page(TOTAL_PAGES)
end

function on_get_started()
    finish_onboarding()
end

local function jump_to_dot(p)
    skipped_from_p1 = false
    goto_page(p)
end

function on_dot_1() jump_to_dot(1) end
function on_dot_2() jump_to_dot(2) end
function on_dot_3() jump_to_dot(3) end
function on_dot_4() jump_to_dot(4) end
function on_dot_5() jump_to_dot(5) end

-- Page 2: Choose Your Look handlers
function on_style_light() select_theme(0) end
function on_style_dark()  select_theme(1) end

function on_accent_0() select_accent(0) end
function on_accent_1() select_accent(1) end
function on_accent_2() select_accent(2) end
function on_accent_3() select_accent(3) end
function on_accent_4() select_accent(4) end
function on_accent_5() select_accent(5) end
function on_accent_6() select_accent(6) end
function on_accent_7() select_accent(7) end

-- Page 3: Display & Scale handlers
function on_scale_100() select_scale(0) end
function on_scale_125() select_scale(1) end
function on_scale_150() select_scale(2) end
function on_scale_200() select_scale(3) end

-- Page 4: Apps & Ergonomics handlers
function on_toggle_dock(checked)
    local next_val = checked and 1 or 0
    if next_val == dock_intellihide then
        return
    end
    apply_dock_ui(next_val)
    ui_set_prefs(-1, -1, dock_intellihide, -1, -1, -1)
end

function on_toggle_night(checked)
    local cur_on = (night_light > 0)
    if (checked and cur_on) or ((not checked) and (not cur_on)) then
        return
    end
    local next_val = checked and 50 or 0
    apply_night_ui(next_val)
    ui_set_prefs(night_light, -1, -1, -1, -1, -1)
end

-- Page 5: Quick launch handlers
function on_open_settings()
    ui_set_prefs(-1, -1, -1, 1, -1, -1)
    ui_launch_app("/Applications/Settings.app")
    ui_close()
end

function on_open_showcase()
    ui_set_prefs(-1, -1, -1, 1, -1, -1)
    ui_launch_app("/Applications/Showcase.app")
    ui_close()
end

-- Keyboard arbitration (MOD_SHIFT=1, MOD_CTRL=4, MOD_ALT=8, MOD_SUPER=16)
function on_key(key, mods)
    local m = mods or 0
    local ctrl = (m & MOD_CTRL) ~= 0
    local alt = (m & MOD_ALT) ~= 0
    local super = (m & MOD_SUPER) ~= 0
    local no_mods = (not ctrl) and (not alt) and (not super)

    if alt and key == "right" then
        if current_page < TOTAL_PAGES then
            on_next()
        end
    elseif alt and key == "left" then
        if current_page > 1 then
            on_prev()
        end
    elseif no_mods and key == "backspace" then
        if current_page > 1 then
            on_prev()
        end
    elseif no_mods and key == "right" then
        if current_page < TOTAL_PAGES then
            on_next()
        end
    elseif no_mods and key == "left" then
        if current_page > 1 then
            on_prev()
        end
    elseif no_mods and key == "enter" then
        if current_page < TOTAL_PAGES then
            on_next()
        else
            finish_onboarding()
        end
    elseif key == "escape" then
        if current_page == TOTAL_PAGES then
            finish_onboarding()
        else
            ui_close()
        end
    end
end

local function sync_appearance_from_desktop()
    local info = ui_sys_info()
    if info == nil then
        return
    end
    if info.theme ~= nil then
        apply_theme_ui(info.theme)
    end
    if info.accent ~= nil then
        apply_accent_ui(info.accent, info.accent_name)
    end
    if info.scale_q16 ~= nil and info.scale_q16 > 0 then
        apply_scale_ui(scale_q16_to_idx(info.scale_q16))
    end
    if info.dock_intellihide ~= nil then
        apply_dock_ui(info.dock_intellihide)
    end
    if info.night_light ~= nil then
        apply_night_ui(info.night_light)
    end
end

function on_appearance_changed(theme, accent, scale_q16)
    sync_appearance_from_desktop()
end

function on_prefs_changed()
    sync_appearance_from_desktop()
end

-- Initialize live preview defaults, then sync live desktop theme/accent/scale/prefs
apply_scale_ui(current_scale_idx)
apply_dock_ui(dock_intellihide)
apply_night_ui(night_light)
sync_appearance_from_desktop()
update_chrome()
