local mod = get_mod("Mourningstar_dialogue_improved")

if mod._mdi_helpers then
	return mod._mdi_helpers
end

local DialogueSpeakerVoiceSettings = require("scripts/settings/dialogue/dialogue_speaker_voice_settings")
local Managers = Managers
local Unit_alive = Unit.alive
local ScriptUnit_extension = ScriptUnit.extension
local ScriptUnit_has_extension = ScriptUnit.has_extension

local helpers = {}

local settings = {
	disable_all_chatter = false,
	disable_mourningstar_chatter = false,
	disable_mission_update_chatter = false,
	disable_vocator_updates = false,
	disable_radio_chatter = false,
	show_custom_radio_subtitles = true,
}

helpers.settings = settings

helpers.refresh_settings = function()
	settings.disable_all_chatter = mod:get("disable_all_chatter") == true
	settings.disable_mourningstar_chatter = mod:get("disable_mourningstar_chatter") == true
	settings.disable_mission_update_chatter = mod:get("disable_mission_update_chatter") == true
	settings.disable_vocator_updates = mod:get("disable_vocator_updates") == true
	settings.disable_radio_chatter = mod:get("disable_radio_chatter") == true
	settings.show_custom_radio_subtitles = mod:get("show_custom_radio_subtitles") ~= false
end

helpers.game_mode_name = function()
	local state = Managers and Managers.state
	local game_mode = state and state.game_mode
	return game_mode and game_mode:game_mode_name()
end

helpers.active_view = function()
	local ui_manager = Managers and Managers.ui
	if not ui_manager or not ui_manager.active_top_view then
		return
	end
	local view_name = ui_manager:active_top_view()
	if not view_name then
		return
	end
	return ui_manager:view_instance(view_name)
end

helpers.dialogue_extension = function()
	local player_manager = Managers and Managers.player
	if not player_manager then
		return
	end
	local player = player_manager:local_player(1)
	if not player then
		return
	end
	local unit = player.player_unit
	if not unit or not Unit_alive(unit) then
		return
	end
	if not ScriptUnit_has_extension(unit, "dialogue_system") then
		return
	end
	return ScriptUnit_extension(unit, "dialogue_system")
end

helpers.interface_settings = function()
	local save_manager = Managers and Managers.save
	if not save_manager then
		return
	end
	local save_data = save_manager:account_data()
	return save_data and save_data.interface_settings
end

helpers.main_time = function()
	local time_manager = Managers and Managers.time
	return time_manager and time_manager:time("main")
end

helpers.is_valid_speaker = function(speaker_name)
	if not speaker_name then
		return false
	end
	local voice_settings = DialogueSpeakerVoiceSettings[speaker_name]
	if not voice_settings or not voice_settings.full_name then
		return false
	end
	local localization_manager = Managers and Managers.localization
	return localization_manager and localization_manager:exists(voice_settings.full_name) == true or false
end

helpers.refresh_settings()

mod._mdi_helpers = helpers

return helpers
