local mod = get_mod("Mourningstar_dialogue_improved")

local hold_packages = mod:io_dofile("Mourningstar_dialogue_improved/scripts/mods/Mourningstar_dialogue_improved/utils/package_hold")
hold_packages()

mod.enabled = mod:is_enabled()
mod.showRadio = false
mod.playing_dialogue = nil
mod.subtitle_active = false

local base = "Mourningstar_dialogue_improved/scripts/mods/Mourningstar_dialogue_improved/"
local helpers = mod:io_dofile(base .. "utils/helpers")

mod:io_dofile(base .. "modules/dialogue/dialogue_overrides")
mod:io_dofile(base .. "modules/custom_radio/radio_definitions")
mod:io_dofile(base .. "modules/custom_radio/radio_display")
mod:io_dofile(base .. "modules/custom_radio/radio_subtitles")
mod:io_dofile(base .. "modules/custom_radio/radio_update")

function mod.on_disabled()
	mod.enabled = mod:is_enabled()
	mod.showRadio = false
	mod.subtitle_active = false
	helpers.refresh_settings()
end

function mod.on_enabled()
	mod.enabled = mod:is_enabled()
	mod.showRadio = false
	mod.subtitle_active = false
	helpers.refresh_settings()
end

mod.on_setting_changed = function()
	helpers.refresh_settings()
end

mod.on_settings_reset = function()
	helpers.refresh_settings()
end

dbg_mdi = mod
