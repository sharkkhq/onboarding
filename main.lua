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
    "100% (1.0x)",
    "125% (1.25x)",
    "150% (1.5x)",
    "200% (2.0x)"
}
local scale_badges = { "1.0x", "1.25x", "1.5x", "2.0x" }

local function has_mod(mods, bit)
    if mods == nil then
        return false
    end
    return (math.floor(mods / bit) % 2) == 1
end

local function is_light_yellow()
    return current_theme == 0 and current_accent == 5
end

local function refresh_yellow_overrides()
    local ly = is_light_yellow()

    if ly then
        ui_add_class("card-light", "style-card-active-yellow")
    else
        ui_remove_class("card-light", "style-card-active-yellow")
    end
    ui_remove_class("card-dark", "style-card-active-yellow")

    for i = 0, 7 do
        local ring_id = "swatch-ring-" .. tostring(i)
        if ly and i == current_accent then
            ui_add_class(ring_id, "swatch-ring-active-yellow")
        else
            ui_remove_class(ring_id, "swatch-ring-active-yellow")
        end
    end

    for i = 1, TOTAL_PAGES do
        local dot_id = "dot-" .. tostring(i)
        if ly and i == current_page then
            ui_add_class(dot_id, "dot-active-yellow")
        else
            ui_remove_class(dot_id, "dot-active-yellow")
        end
    end
end

local function update_chrome()
    ui_set_active("wizard-stack", "page-" .. tostring(current_page))

    if current_page == 1 then
        ui_remove_class("btn-skip", "hidden")
        ui_add_class("btn-prev", "hidden")
    else
        ui_add_class("btn-skip", "hidden")
        ui_remove_class("btn-prev", "hidden")
    end

    if current_page == TOTAL_PAGES then
        ui_add_class("btn-next", "hidden")
        ui_remove_class("btn-finish", "hidden")
    else
        ui_remove_class("btn-next", "hidden")
        ui_add_class("btn-finish", "hidden")
    end

    for i = 1, TOTAL_PAGES do
        local dot_id = "dot-" .. tostring(i)
        if i == current_page then
            ui_add_class(dot_id, "dot-active")
        else
            ui_remove_class(dot_id, "dot-active")
        end
    end

    refresh_yellow_overrides()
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
    if t == 1 then
        ui_remove_class("card-light", "style-card-active")
        ui_add_class("card-dark", "style-card-active")
    else
        ui_remove_class("card-dark", "style-card-active")
        ui_add_class("card-light", "style-card-active")
    end
    refresh_yellow_overrides()
end

local function apply_accent_ui(idx)
    if idx == nil or idx < 0 or idx > 7 then
        idx = 0
    end
    for i = 0, 7 do
        local ring_id = "swatch-ring-" .. tostring(i)
        if i == idx then
            ui_add_class(ring_id, "swatch-ring-active")
            ui_remove_class("accent-dot-" .. tostring(i), "hidden")
        else
            ui_remove_class(ring_id, "swatch-ring-active")
            ui_add_class("accent-dot-" .. tostring(i), "hidden")
        end
    end
    current_accent = idx
    ui_set_text("accent-readout", "Accent Color: " .. (accent_names[idx + 1] or "Blue"))
    refresh_yellow_overrides()
end

local function apply_scale_ui(idx)
    if idx == nil or idx < 0 or idx > 3 then
        idx = 0
    end
    for i = 0, 3 do
        if i == idx then
            ui_add_class("scale-" .. tostring(i), "scale-active")
        else
            ui_remove_class("scale-" .. tostring(i), "scale-active")
        end
    end
    current_scale_idx = idx
    local lbl = scale_labels[idx + 1] or "100% (1.0x)"
    local bdg = scale_badges[idx + 1] or "1.0x"
    ui_set_text("scale-preview-lbl", "Active scale: " .. lbl .. " — Inter & VEX v1 vectors")
    ui_set_text("scale-badge", bdg)
end

local function apply_dock_ui(val)
    local enabled = (val ~= nil and val ~= 0)
    if enabled then
        dock_intellihide = 1
        ui_set_checked("sw-dock", true)
        ui_set_text("dock-pref-desc", "Pelipper glides out of the way when windows overlap it")
    else
        dock_intellihide = 0
        ui_set_checked("sw-dock", false)
        ui_set_text("dock-pref-desc", "Pelipper always stays visible along the bottom edge")
    end
end

local function apply_night_ui(val)
    local level = val or 0
    if level < 0 then level = 0 end
    if level > 100 then level = 100 end
    night_light = level
    if level > 0 then
        ui_set_checked("sw-night", true)
        ui_set_text("night-pref-desc", "Night Light active — warm color temperature applied")
    else
        ui_set_checked("sw-night", false)
        ui_set_text("night-pref-desc", "Subtle warm color balance for late-night comfort")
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
    ui_set_prefs(night_light, -1, dock_intellihide, 1, -1, -1)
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
    ui_set_prefs(night_light, -1, dock_intellihide, 1, -1, -1)
    ui_launch_app("/Applications/Settings.app")
    ui_close()
end

function on_open_showcase()
    ui_set_prefs(night_light, -1, dock_intellihide, 1, -1, -1)
    ui_launch_app("/Applications/Showcase.app")
    ui_close()
end

-- Keyboard arbitration (MOD_SHIFT=1, MOD_CTRL=4, MOD_ALT=8, MOD_SUPER=16)
function on_key(key, mods)
    local ctrl = has_mod(mods, 4)
    local alt = has_mod(mods, 8)
    local super = has_mod(mods, 16)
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
    if info.summary ~= nil then
        ui_set_text("sys-readout", tostring(info.summary))
    end
    if info.theme ~= nil then
        apply_theme_ui(info.theme)
    end
    if info.accent ~= nil then
        apply_accent_ui(info.accent)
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

-- Sync hardware summary and live desktop theme/accent/scale/prefs at startup
sync_appearance_from_desktop()
update_chrome()
