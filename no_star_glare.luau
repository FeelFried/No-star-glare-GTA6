--!nonstrict
-- No Star Glare | GTA VI 1.0.2.1 / VISE
-- Убирает звёзды и блики вокруг ярких ламп (эффект игры postfx_lens_flares).
-- Ctrl+L переключает режим прямо в игре, выбор запоминается.
-- Чтобы вернуть всё как было, удали этот файл.

local KEY = "L" -- нажимать вместе с Ctrl

-- 0 = эффект полностью выключен, 1 = обычная сила. Можно поставить, например, 0.3.
local MODES = {
    { id = "flares", label = "звёзды и блики выключены", vars = {
        postfx_lens_flares_intensity = 0,
    } },
    { id = "coronas", label = "выключены блики и ореолы ламп", vars = {
        postfx_lens_flares_intensity = 0,
        coronas_intensity_scale = 0,
    } },
    { id = "bloom", label = "выключены блики, ореолы и общее свечение (bloom)", vars = {
        postfx_lens_flares_intensity = 0,
        coronas_intensity_scale = 0,
        postfx_intensity_bloom = 0,
    } },
    { id = "game", label = "как в игре", vars = {} },
}

local held = {} -- имя параметра -> удерживаемое значение
local index = 1
local applied = false
local tries, wait_ticks = 0, 0

local ok, saved = pcall(vise.storage.get, "mode")
if ok then
    for i, mode in ipairs(MODES) do
        if mode.id == saved then index = i end
    end
end

local function native(name, types, ...)
    local good, result = pcall(vise.native.call, name, types, ...)
    if good then return result end
    return nil
end

local function release(name)
    native("VISE::_CLEAR_TIMECYCLE_VAR_OVERRIDE", "u32->b", vise.joaat(name))
    held[name] = nil
end

local function apply(mode)
    local all = true
    local drop = {}
    for name in pairs(held) do
        if mode.vars[name] == nil then table.insert(drop, name) end
    end
    for _, name in ipairs(drop) do release(name) end
    for name, value in pairs(mode.vars) do
        if held[name] ~= value then
            local before = native("VISE::_GET_TIMECYCLE_VAR", "u32->f32", vise.joaat(name))
            if native("VISE::_SET_TIMECYCLE_VAR_OVERRIDE", "u32,f32->b", vise.joaat(name), value) == true then
                held[name] = value
                vise.log(string.format("no_star_glare: %s %s -> %g", name, tostring(before), value))
            else
                all = false
            end
        end
    end
    return all
end

vise.on_tick(function()
    if not vise.native.available() then return end
    if vise.input.just_pressed(KEY) and vise.input.is_down("CTRL") then
        index = index % #MODES + 1
        applied, tries, wait_ticks = false, 0, 0
        pcall(vise.storage.set, "mode", MODES[index].id)
        if vise.subtitle then pcall(vise.subtitle.show, "Свечение: " .. MODES[index].label, 3000) end
    end
    if applied then return end
    if wait_ticks > 0 then
        wait_ticks -= 1
        return
    end
    applied = apply(MODES[index])
    if not applied then
        tries += 1
        wait_ticks = 60
        if tries >= 30 then
            applied = true
            vise.log("no_star_glare: some values are not available in this game or VISE version")
        end
    end
end)

vise.on_unload(function(reason)
    if reason == "shutdown" then return end
    local names = {}
    for name in pairs(held) do table.insert(names, name) end
    for _, name in ipairs(names) do release(name) end
end)

vise.log("no_star_glare: loaded, Ctrl+" .. KEY .. " switches the mode")
