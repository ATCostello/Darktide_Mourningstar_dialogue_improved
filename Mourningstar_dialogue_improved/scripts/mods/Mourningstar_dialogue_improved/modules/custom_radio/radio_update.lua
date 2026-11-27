local mod = get_mod("Mourningstar_dialogue_improved")
local helpers =
	mod:io_dofile("Mourningstar_dialogue_improved/scripts/mods/Mourningstar_dialogue_improved/utils/helpers")

local HudElementMissionSpeakerPopupSettings =
	require("scripts/ui/hud/elements/mission_speaker_popup/hud_element_mission_speaker_popup_settings")

local UPDATE_INTERVAL = 0.25
local radio_widget_names = {
	"custom_radio_popup",
	"custom_radio_name_text",
	"custom_radio_title_text",
	"custom_radio_radio",
	"custom_radio_subtitle",
	"custom_radio_subtitle_background",
}

local num_bars = HudElementMissionSpeakerPopupSettings.bar_amount or 0

for i = 1, num_bars do
	radio_widget_names[#radio_widget_names + 1] = "custom_radio_bar_" .. i
end

local function set_radio_visible(instance, visible)
	local widgets_by_name = instance and instance._widgets_by_name

	if not widgets_by_name then
		return
	end

	for i = 1, #radio_widget_names do
		local widget = widgets_by_name[radio_widget_names[i]]

		if widget and widget.content then
			if visible then
				widget.content.visible = nil
			else
				widget.content.visible = false
			end
		end
	end
end

local function clear_state()
	mod.playing_dialogue = nil
	mod.game_subtitles_widgets = nil
	mod.showRadio = false
	mod.subtitle_active = false
end

mod.updateCheck = function(self, dt, t)
	local game_mode_name = helpers.game_mode_name()

	if game_mode_name ~= "hub" then
		clear_state()
		mod.enabled = mod:is_enabled()
		return
	end

	if mod.playing_dialogue then
		local time_now = helpers.main_time()
		local start_time = mod.playing_dialogue.dialogue_start_time
		local duration = mod.playing_dialogue.dialogue_timer

		if time_now and start_time and duration and time_now > start_time + duration then
			if mod._mdi_play_menu_post_event then
				mod._mdi_play_menu_post_event(mod.playing_dialogue)
			end
			clear_state()
		end
	end

	if mod.playing_dialogue and not helpers.is_valid_speaker(mod.playing_dialogue.speaker_name) then
		clear_state()
		mod.enabled = mod:is_enabled()
		return
	end

	local instance = helpers.active_view()

	if instance ~= mod._mdi_active_instance then
		set_radio_visible(mod._mdi_active_instance, false)
		mod._mdi_active_instance = instance
		set_radio_visible(instance, true)
	end

	if mod.playing_dialogue then
		if instance then
			mod.showRadio = true
		end
		local interface_settings = helpers.interface_settings()
		mod.updateCustomRadio(mod.playing_dialogue, instance, t)
		mod.updateCustomSubtitles(dt, instance, interface_settings, game_mode_name)
	else
		mod.showRadio = false
		mod.subtitle_active = false
	end

	mod.enabled = mod:is_enabled()
end

mod:hook_safe(CLASS.DialogueSystem, "update", function(self, context, dt, t)
	local next_update = self._mdi_next_update or 0

	if t < next_update then
		return
	end

	self._mdi_next_update = t + UPDATE_INTERVAL
	helpers.refresh_settings()
	mod.updateCheck(self, dt, t)
end)
