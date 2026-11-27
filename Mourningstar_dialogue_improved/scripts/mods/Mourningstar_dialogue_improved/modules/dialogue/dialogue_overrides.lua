local mod = get_mod("Mourningstar_dialogue_improved")
local helpers =
	mod:io_dofile("Mourningstar_dialogue_improved/scripts/mods/Mourningstar_dialogue_improved/utils/helpers")

local DialogueCategoryConfig = require("scripts/settings/dialogue/dialogue_category_config")
local DialogueSettings = require("scripts/settings/dialogue/dialogue_settings")
local DialogueSystem = require("scripts/extension_systems/dialogue/dialogue_system")
local NetworkLookup = require("scripts/network_lookup/network_lookup")

local settings = helpers.settings
local servitor_prefix = "mourningstar_servitor_"
local vocator_prefix = "vocator_"
local exchange_pattern = ".concourse_exchange."

local function is_mission_update(dialogue)
	local category = dialogue.category
	local speaker_name = dialogue.speaker_name

	if not category or category ~= "npc_prio_0" or not speaker_name then
		return false
	end

	return string.find(speaker_name, servitor_prefix, 1, true) ~= nil
end

local function is_vocator(dialogue)
	local category = dialogue.category
	local speaker_name = dialogue.speaker_name

	if not category or category == "npc_prio_0" or not speaker_name then
		return false
	end

	return string.find(speaker_name, vocator_prefix, 1, true) ~= nil
		or string.find(speaker_name, servitor_prefix, 1, true) ~= nil
end

local function is_general_chatter(dialogue)
	local category = dialogue.category
	local speaker_name = dialogue.speaker_name

	if category ~= "npc_prio_0" or not speaker_name then
		return false
	end

	return not string.find(speaker_name, servitor_prefix, 1, true)
end

local function play_on_menu_route(self, dialogue, sound_event)
	if not dialogue or dialogue.skipped or not sound_event or sound_event == "" then
		return
	end

	local custom_extension = helpers.dialogue_extension()

	if not custom_extension then
		return
	end

	local previous_fx_preset = custom_extension._voice_fx_preset

	custom_extension._voice_fx_preset = 0

	if dialogue._mdi_pre_event then
		custom_extension:play_event({
			type = "resource_event",
			sound_event = dialogue._mdi_pre_event,
		})
	end

	local wwise_routes = self and self._wwise_routes
	local wwise_route = wwise_routes and wwise_routes[3]
	local vo_event = {
		sound_event = sound_event,
		type = "vorbis_external",
		wwise_route = wwise_route,
	}

	dialogue.vo_event = vo_event
	dialogue.audible_in_menu = true

	custom_extension:play_event(vo_event)

	custom_extension._voice_fx_preset = previous_fx_preset
end

mod._mdi_play_menu_post_event = function(dialogue)
	if not dialogue or not dialogue.audible_in_menu then
		return
	end

	local post_event = dialogue._mdi_post_event

	if not post_event then
		return
	end

	local custom_extension = helpers.dialogue_extension()

	if not custom_extension then
		return
	end

	local previous_fx_preset = custom_extension._voice_fx_preset

	custom_extension._voice_fx_preset = 0
	custom_extension:play_event({
		type = "resource_event",
		sound_event = post_event,
	})
	custom_extension._voice_fx_preset = previous_fx_preset
end

local function play_selected_sound_event(self, extension, sound_event, dialogue)
	if not dialogue or dialogue.skipped then
		return
	end

	local ui_manager = Managers and Managers.ui

	if ui_manager and ui_manager.active_views then
		local active_views = ui_manager:active_views()

		for i = 1, #active_views do
			local view = active_views[i]

			if view == "cutscene_view" or view == "video_view" then
				return
			end
		end
	end

	play_on_menu_route(self, dialogue, sound_event)
end

DialogueSystem._play_dialogue_event_implementation = function(
	self,
	go_id,
	is_level_unit,
	level_name_hash,
	dialogue_id,
	dialogue_index,
	dialogue_rule_index,
	optional_query
)
	local game_mode_name = helpers.game_mode_name()

	if settings.disable_all_chatter or (game_mode_name == "hub" and settings.disable_mourningstar_chatter) then
		return
	end

	local state = Managers and Managers.state
	local unit_spawner = state and state.unit_spawner

	if not unit_spawner then
		return
	end

	local dialogue_actor_unit = unit_spawner:unit(go_id, is_level_unit, level_name_hash)

	if not dialogue_actor_unit then
		return
	end

	local extension = self._unit_to_extension_map[dialogue_actor_unit]

	if not extension then
		return
	end

	local is_a_player = extension:is_a_player()

	if is_a_player and not HEALTH_ALIVE[dialogue_actor_unit] then
		return
	end

	local dialogue_name = NetworkLookup.dialogue_names[dialogue_id]
	local dialogue_templates = self._dialogue_templates
	local dialogue_template = dialogue_templates and dialogue_templates[dialogue_name]

	if not dialogue_template then
		return
	end

	local dialogue_category = dialogue_template.category

	if
		game_mode_name ~= "hub"
		and settings.disable_radio_chatter
		and (dialogue_category == "vox_prio_0" or dialogue_category == "vox_prio_1")
	then
		return
	end

	if not self:_is_playable_dialogue_category(dialogue_category) then
		return
	end

	if self:_prevent_on_demand_vo(dialogue_actor_unit, dialogue_category) then
		return
	end

	local tagquery_database = self._tagquery_database
	local rule = tagquery_database and tagquery_database:get_rule(dialogue_rule_index)

	if rule and self._heard_speak_disabled then
		local criterias = rule.criterias
		local concept = criterias and criterias[1] and criterias[1][4]

		if concept == "heard_speak" then
			if game_mode_name ~= "hub" then
				return
			end
		else
			self._heard_speak_disabled = false
		end
	end

	if extension:is_currently_playing_dialogue() then
		extension:stop_currently_playing_vo()
	end

	local sound_event, subtitles_event, sound_event_duration =
		extension:get_dialogue_event(dialogue_name, dialogue_index)

	if sound_event then
		extension:set_last_query_sound_event(sound_event)
	end

	local dialogue = extension:request_empty_dialogue_table()

	table.merge(dialogue, dialogue_template)

	dialogue._mdi_pre_event = rule and rule.pre_wwise_event
	dialogue._mdi_post_event = rule and rule.post_wwise_event

	local context = extension:get_context()
	local speaker_name = context and context.voice_template
	local class_name = context and context.class_name

	dialogue.speaker_name = speaker_name
	self._speaker_name = speaker_name

	local wwise_route_key = dialogue.wwise_route

	if wwise_route_key == 1 then
		self._mission_giver_dialogue_playing = true

		if class_name == "tech_priest" then
			wwise_route_key = 21
		end
	elseif is_a_player and class_name == "cryptic" and wwise_route_key == 0 then
		wwise_route_key = 59
	end

	local skip_menu_inclusion = false
	local is_sequence = false

	if not DEDICATED_SERVER then
		local wwise_routes = self._wwise_routes
		local wwise_route = self._wwise_route_default

		if wwise_route_key ~= nil and wwise_routes then
			wwise_route = wwise_routes[wwise_route_key]
		end

		if not sound_event then
			return
		end

		local instance = helpers.active_view()

		local distance_culled_wwise_routes = DialogueSettings.distance_culled_wwise_routes
		local subtitle_distance = distance_culled_wwise_routes and distance_culled_wwise_routes[wwise_route_key]

		if subtitle_distance then
			dialogue.subtitle_distance = subtitle_distance
			dialogue.is_audible = self:is_dialogue_audible(dialogue_actor_unit, dialogue)
		else
			dialogue.is_audible = true
		end

		if instance and not dialogue.is_audible then
			skip_menu_inclusion = true
			dialogue.skip_reason = "Inaudible"
		end

		if instance and not skip_menu_inclusion and string.find(sound_event, exchange_pattern, 1, true) then
			skip_menu_inclusion = true
			dialogue.skip_reason = "Skip vendor chatter"
		end

		if instance and not skip_menu_inclusion and is_general_chatter(dialogue) then
			skip_menu_inclusion = true
			dialogue.skip_reason = "Skip general chatter"
		end

		if
			instance
			and not skip_menu_inclusion
			and settings.disable_mission_update_chatter
			and is_mission_update(dialogue)
		then
			skip_menu_inclusion = true
			dialogue.skip_reason = "Disable mission updates setting"
		end

		if instance and not skip_menu_inclusion and settings.disable_vocator_updates and is_vocator(dialogue) then
			skip_menu_inclusion = true
			dialogue.skip_reason = "Disable Vocator setting"
		end

		dialogue.skipped = skip_menu_inclusion

		local use_menu_route = instance
			and game_mode_name == "hub"
			and not skip_menu_inclusion
			and not is_general_chatter(dialogue)
			and not (settings.disable_mission_update_chatter and is_mission_update(dialogue))
			and not (settings.disable_vocator_updates and is_vocator(dialogue))

		if use_menu_route then
			dialogue.currently_playing_event_id = play_selected_sound_event(self, extension, sound_event, dialogue)
		elseif rule and (rule.pre_wwise_event or rule.post_wwise_event) then
			dialogue.dialogue_sequence = self:_create_sequence_events_table(
				rule.pre_wwise_event,
				wwise_route,
				sound_event,
				rule.post_wwise_event
			)

			local sequence = dialogue.dialogue_sequence
			dialogue.currently_playing_event_id = sequence and sequence[1] and extension:play_event(sequence[1])

			is_sequence = true
		else
			local vo_event = {
				sound_event = sound_event,
				type = "vorbis_external",
				wwise_route = wwise_route,
			}

			dialogue.currently_playing_event_id = extension:play_event(vo_event)
		end

		if instance and not skip_menu_inclusion and not dialogue.audible_in_menu then
			skip_menu_inclusion = true
			dialogue.skip_reason = "Inaudible in menus"
		end

		local concurrent_wwise_event = rule and rule.concurrent_wwise_event

		if concurrent_wwise_event then
			dialogue.concurrent_wwise_event_id = self:play_wwise_event(extension, concurrent_wwise_event)
		end

		self:_trigger_face_animation_event(dialogue_actor_unit, "start_talking")
	end

	self._playing_units[dialogue_actor_unit] = extension
	dialogue.currently_playing_unit = dialogue_actor_unit
	dialogue.dialogue_timer = sound_event_duration or 3
	dialogue.currently_playing_subtitle = subtitles_event
	dialogue.used_query = optional_query

	extension:set_is_currently_playing_dialogue(true)

	local category_config = DialogueCategoryConfig[dialogue_category]

	self._playing_dialogues[dialogue] = category_config

	table.insert(self._playing_dialogues_array, 1, dialogue)

	dialogue.dialogue_start_time = helpers.main_time()

	if not skip_menu_inclusion and not dialogue.skipped then
		mod.playing_dialogue = dialogue
	end

	local sequence_table = dialogue.dialogue_sequence

	if sequence_table and sequence_table[1] and sequence_table[1].type == "vorbis_external" or not is_sequence then
		self._dialogue_system_subtitle:add_playing_localized_dialogue(speaker_name, dialogue)
	end
end

mod:hook_safe(CLASS.StateLoading, "on_enter", function()
	local dialogue_extension = helpers.dialogue_extension()

	if dialogue_extension and dialogue_extension:is_currently_playing_dialogue() then
		dialogue_extension:stop_currently_playing_vo()
	end
end)
