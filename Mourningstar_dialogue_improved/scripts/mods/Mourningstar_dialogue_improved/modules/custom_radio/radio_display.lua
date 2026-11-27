local mod = get_mod("Mourningstar_dialogue_improved")

local DialogueSpeakerVoiceSettings = require("scripts/settings/dialogue/dialogue_speaker_voice_settings")
local HudElementMissionSpeakerPopupSettings =
	require("scripts/ui/hud/elements/mission_speaker_popup/hud_element_mission_speaker_popup_settings")

local default_portrait = "content/ui/textures/icons/npc_portraits/mission_givers/default"
local redacted_name = "++REDACTED++"
local first_bar_name = "custom_radio_bar_1"

local function material_values_of(widget)
	local style = widget and widget.style
	local portrait = style and style.custom_radio_portrait
	return portrait and portrait.material_values
end

mod.update_bar_value = function(instance, t)
	local bar_widgets = instance and instance._mdi_bar_widgets

	if not bar_widgets then
		return
	end

	local num_bars = instance._mdi_num_bars or #bar_widgets
	local next_bar_index = math.index_wrapper((instance._previous_bar_index or 0) + 1, num_bars)
	local time = t or Application.time_since_launch()
	local anim_progress = math.min((1 + math.sin(time * 6) * 0.03) * math.random_range(0.3, 0.8), 1)
	local bar_height = HudElementMissionSpeakerPopupSettings.bar_size[2]

	for i = num_bars, 1, -1 do
		local widget = bar_widgets[i]
		local previous_widget = bar_widgets[i - 1]

		if widget and widget.style and widget.style.bar then
			if i > 1 and previous_widget and previous_widget.style and previous_widget.style.bar then
				widget.style.bar.size[2] = previous_widget.style.bar.size[2]
			else
				widget.style.bar.size[2] = bar_height * anim_progress
			end
		end
	end

	instance._previous_bar_index = next_bar_index
end

mod.customradio_update_widget = function(name_text, icon, instance, t)
	if not instance then
		return
	end

	local widgets_by_name = instance._widgets_by_name

	if not widgets_by_name then
		return
	end

	local name_widget = widgets_by_name.custom_radio_name_text
	local popup_widget = widgets_by_name.custom_radio_popup
	local material_values = material_values_of(popup_widget)

	if name_text then
		if name_widget then
			name_widget.content.custom_radio_name_text = name_text
		end

		if material_values then
			material_values.main_texture = icon or default_portrait
			material_values.distortion = 0.4
		end

		local bar_widgets = instance._mdi_bar_widgets

		if not bar_widgets or bar_widgets[1] ~= widgets_by_name[first_bar_name] then
			local num_bars = HudElementMissionSpeakerPopupSettings.bar_amount
			local bar_offset = HudElementMissionSpeakerPopupSettings.bar_offset
			local bar_size = HudElementMissionSpeakerPopupSettings.bar_size
			local bar_spacing = HudElementMissionSpeakerPopupSettings.bar_spacing
			bar_widgets = {}

			for i = 1, num_bars do
				local widget = widgets_by_name["custom_radio_bar_" .. i]

				if not widget then
					break
				end

				widget.offset = {
					bar_offset[1] - (bar_size[1] + bar_spacing) * (i - 1),
					bar_offset[2],
					bar_offset[3],
				}
				bar_widgets[i] = widget
			end

			instance._mdi_bar_widgets = bar_widgets
			instance._mdi_num_bars = #bar_widgets
		end

		if instance._mdi_num_bars > 0 then
			mod.update_bar_value(instance, t)
		end
	else
		if name_widget then
			name_widget.content.custom_radio_name_text = redacted_name
		end

		if material_values then
			material_values.main_texture = default_portrait
			material_values.distortion = 1
		end
	end
end

mod.updateCustomRadio = function(dialogue, instance, t)
	local speaker_name = dialogue and dialogue.speaker_name
	local voice_settings = speaker_name and DialogueSpeakerVoiceSettings[speaker_name]
	local icon = voice_settings and voice_settings.icon
	local full_name = (voice_settings and voice_settings.full_name) or redacted_name
	local localized_name = instance and instance._localize and instance:_localize(full_name)

	mod.customradio_update_widget(localized_name, icon, instance, t)
end
