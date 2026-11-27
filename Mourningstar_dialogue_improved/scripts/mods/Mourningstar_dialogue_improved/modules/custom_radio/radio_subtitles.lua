local mod = get_mod("Mourningstar_dialogue_improved")
local helpers =
	mod:io_dofile("Mourningstar_dialogue_improved/scripts/mods/Mourningstar_dialogue_improved/utils/helpers")

local DialogueSpeakerVoiceSettings = require("scripts/settings/dialogue/dialogue_speaker_voice_settings")
local TextUtils = require("scripts/utilities/ui/text")

local settings = helpers.settings
local subtitle_format_context = {
	speaker = false,
	subtitle = false,
}
local measure_size = {
	2000,
	20,
}

local function subtitle_text_for(dialogue, instance, interface_settings)
	local localization_manager = Managers and Managers.localization

	if not localization_manager then
		return ""
	end

	local subtitle_key = dialogue.currently_playing_subtitle
	local speaker_name = dialogue.speaker_name
	local localized_subtitle

	if subtitle_key and subtitle_key ~= "" and localization_manager:exists(subtitle_key) then
		localized_subtitle = localization_manager:localize(subtitle_key, true)
	end

	if not localized_subtitle or localized_subtitle == "" then
		return ""
	end

	local speaker_display_name

	if speaker_name then
		local voice_settings = DialogueSpeakerVoiceSettings[speaker_name]
		local short_name = voice_settings and voice_settings.short_name

		if short_name then
			speaker_display_name = localization_manager:localize(short_name)
		end
	end

	local speaker_enabled = interface_settings and interface_settings.subtitle_speaker_enabled
	local format_key = "loc_subtitle_speaker_format"
	local context = subtitle_format_context

	if not speaker_enabled or not speaker_display_name then
		format_key = "loc_subtitle_speaker_format_speakerless"
		context.speaker = nil
	else
		context.speaker = speaker_display_name
	end

	context.subtitle = localized_subtitle

	local subtitle_text

	if localization_manager:exists(format_key) then
		subtitle_text = localization_manager:localize(format_key, true, context)
	elseif speaker_display_name then
		subtitle_text = speaker_display_name .. ": " .. localized_subtitle
	else
		subtitle_text = localized_subtitle
	end

	return subtitle_text or ""
end

local function apply_subtitle_style(widgets_by_name, interface_settings, ui_renderer, text)
	local subtitle_widget = widgets_by_name and widgets_by_name.custom_radio_subtitle

	if not subtitle_widget then
		return
	end

	local font_size = interface_settings and interface_settings.subtitle_font_size
	local text_opacity = interface_settings and interface_settings.subtitle_text_opacity
	local background_opacity = interface_settings and interface_settings.subtitle_background_opacity

	if
		subtitle_widget._mdi_font_size == font_size
		and subtitle_widget._mdi_text_opacity == text_opacity
		and subtitle_widget._mdi_background_opacity == background_opacity
		and subtitle_widget._mdi_text == text
	then
		return
	end

	local style = subtitle_widget.style and subtitle_widget.style.text

	if not style then
		return
	end

	if font_size then
		style.font_size = font_size
	end

	style.text_color[1] = math.floor(255 * ((text_opacity or 100) * 0.01))

	if ui_renderer and text and text ~= "" and style.size and style.size[1] then
		local rows = TextUtils.word_wrap(ui_renderer, text, style, style.size[1])
		local longest_width = 0

		for i = 1, #rows do
			local row_width = TextUtils.text_size(ui_renderer, rows[i], style, measure_size)

			if row_width > longest_width then
				longest_width = row_width
			end
		end

		local total_height = TextUtils.text_height(ui_renderer, text, style, style.size)
		local width_padding = style.font_size * 1.5
		local height_padding = style.font_size / 3

		style.size[2] = math.ceil(total_height)

		local background_widget = widgets_by_name.custom_radio_subtitle_background
		local rect = background_widget and background_widget.style and background_widget.style.rect

		if rect then
			rect.size[1] = math.ceil(longest_width + width_padding)
			rect.size[2] = math.ceil(total_height + height_padding)
			rect.color[1] = math.floor(255 * ((background_opacity or 100) * 0.01))
		end
	end

	subtitle_widget._mdi_font_size = font_size
	subtitle_widget._mdi_text_opacity = text_opacity
	subtitle_widget._mdi_background_opacity = background_opacity
	subtitle_widget._mdi_text = text
end

mod.get_game_subtitles_widget = function()
	local cached = mod.game_subtitles_widgets

	if cached and cached.subtitles and cached.subtitles.content then
		return cached
	end

	local ui_manager = Managers and Managers.ui
	local ui_constant_elements = ui_manager and ui_manager._ui_constant_elements
	local element = ui_constant_elements
		and ui_constant_elements._elements
		and ui_constant_elements._elements.ConstantElementSubtitles

	cached = element and element._widgets_by_name
	mod.game_subtitles_widgets = cached

	return cached
end

mod.updateCustomSubtitles = function(dt, instance, interface_settings, game_mode_name)
	if not instance then
		return
	end

	local widgets_by_name = instance._widgets_by_name
	local subtitle_widget = widgets_by_name and widgets_by_name.custom_radio_subtitle

	if not subtitle_widget then
		return
	end

	local subtitle_text = ""
	local subtitles_enabled = interface_settings and interface_settings.subtitle_enabled

	if
		game_mode_name == "hub"
		and mod.playing_dialogue
		and settings.show_custom_radio_subtitles
		and subtitles_enabled
	then
		subtitle_text = subtitle_text_for(mod.playing_dialogue, instance, interface_settings)
	end

	local game_subtitle_text = ""
	local game_subtitles_widgets = mod.get_game_subtitles_widget()

	if game_subtitles_widgets and game_subtitles_widgets.subtitles and game_subtitles_widgets.subtitles.content then
		game_subtitle_text = game_subtitles_widgets.subtitles.content.text or ""
	end

	local game_subtitles_on = #game_subtitle_text > 1
	local show_subtitle = subtitle_text ~= "" and not game_subtitles_on

	subtitle_widget.content.custom_radio_subtitle = show_subtitle and subtitle_text or ""
	mod.subtitle_active = show_subtitle

	apply_subtitle_style(widgets_by_name, interface_settings, instance._ui_renderer, subtitle_text)
end
