/// Character creator modernization helpers.
/// These procs keep the newer cosmetic accessory controls in one place while the
/// older preference UI continues to host the rest of the character setup.

/proc/character_creator_hidden_tail_options()
	return list(
		"Wagging Smooth",
		"Wagging Short",
		"Wagging Spikes",
		"Wagging Dark Tiger",
		"Wagging Light Tiger",
	)

/proc/character_creator_tail_options()
	return GLOB.lizard_tails_list - character_creator_hidden_tail_options()

/proc/character_creator_accessory_list(accessory)
	switch(accessory)
		if("tail")
			return character_creator_tail_options()
		if("snout")
			return GLOB.snouts_list
		if("ears")
			return GLOB.ears_list
		if("horns")
			return GLOB.horns_list
		if("wings")
			return GLOB.wings_list
		if("synth_antenna")
			return GLOB.synth_antennas_list
		if("fluff")
			return GLOB.fluffs_list
		if("centaur_body")
			return GLOB.centaur_bodies_list
		if("xenodorsal")
			return GLOB.xenodorsals_list
		if("xenohead")
			return GLOB.xenoheads_list
	return list()

/datum/preferences/proc/character_creator_part_definition(id)
	switch(id)
		if("digitigrade_legs")
			return list("label" = "Legs", "group" = "body_frame", "pref" = "digitigrade_legs", "values" = character_creator_name_options(digitigrade_leg_options()), "fallback" = "Normal")
		if("moth_wings")
			return list("label" = "Moth wings", "group" = "back_tail", "pref" = "moth_wings", "values" = character_creator_name_options(GLOB.moth_wings_list), "fallback" = "Plain")
		if("tail")
			return list("label" = "Tail", "group" = "back_tail", "pref" = "tail", "values" = character_creator_name_options(character_creator_tail_options()), "fallback" = "None", "colors" = 3)
		if("snout")
			return list("label" = "Snout", "group" = "head_parts", "pref" = "snout", "values" = character_creator_name_options(GLOB.snouts_list), "fallback" = "None", "colors" = 3)
		if("ears")
			return list("label" = "Ears", "group" = "head_parts", "pref" = "ears", "values" = character_creator_name_options(GLOB.ears_list), "fallback" = "None", "colors" = 3)
		if("horns")
			return list("label" = "Horns", "group" = "head_parts", "pref" = "horns", "values" = character_creator_name_options(GLOB.horns_list), "fallback" = "None", "colors" = 3)
		if("wings")
			return list("label" = "Wings", "group" = "back_tail", "pref" = "wings", "values" = character_creator_name_options(GLOB.wings_list), "fallback" = "None", "colors" = 3)
		if("synth_antenna")
			return list("label" = "Synth antenna", "group" = "head_parts", "pref" = "synth_antenna", "values" = character_creator_name_options(GLOB.synth_antennas_list), "fallback" = "None", "colors" = 3)
		if("fluff")
			return list("label" = "Fluff", "group" = "head_parts", "pref" = "fluff", "values" = character_creator_name_options(GLOB.fluffs_list), "fallback" = "None", "colors" = 3)
		if("centaur_body")
			return list("label" = "Centaur body", "group" = "body_frame", "pref" = "centaur_body", "values" = character_creator_name_options(GLOB.centaur_bodies_list), "fallback" = "None", "colors" = 3)
		if("xenodorsal")
			return list("label" = "Xeno dorsal", "group" = "back_tail", "pref" = "xenodorsal", "values" = character_creator_name_options(GLOB.xenodorsals_list), "fallback" = "None", "colors" = 1)
		if("xenohead")
			return list("label" = "Xeno head", "group" = "head_parts", "pref" = "xenohead", "values" = character_creator_name_options(GLOB.xenoheads_list), "fallback" = "None", "colors" = 3)
	return null

/datum/preferences/proc/character_creator_part_ids()
	return list("digitigrade_legs", "moth_wings", "centaur_body", "xenodorsal", "xenohead", "tail", "snout", "ears", "horns", "synth_antenna", "wings", "fluff")

/datum/preferences/proc/normalize_character_creator_parts(changed_field)
	if(changed_field == "digitigrade_legs" && digitigrade_legs && digitigrade_legs != "Normal")
		centaur_body = initial(centaur_body)
	else if(changed_field == "centaur_body" && centaur_body && centaur_body != "None")
		tail = initial(tail)
		digitigrade_legs = initial(digitigrade_legs)
	else if(centaur_body && centaur_body != "None")
		tail = initial(tail)
		digitigrade_legs = initial(digitigrade_legs)

/datum/preferences/proc/character_creator_name_options(options)
	var/list/named_options = list()
	if(!islist(options))
		return named_options
	for(var/entry in options)
		named_options["[entry]"] = "[entry]"
	return named_options

/datum/preferences/proc/character_creator_accessory_color_label(accessory, color_index)
	var/list/part_definition = character_creator_part_definition(accessory)
	var/accessory_name = part_definition?["label"] || accessory
	switch(color_index)
		if(1)
			return "[accessory_name] Color"
		if(2)
			return "[accessory_name] Color 2"
		if(3)
			return "[accessory_name] Color 3"
	return "[accessory_name] Color"

/datum/preferences/proc/character_creator_color_var(accessory, color_index)
	switch(color_index)
		if(1)
			return "[accessory]_color"
		if(2)
			return "[accessory]_color_secondary"
		if(3)
			return "[accessory]_color_tertiary"

/datum/preferences/proc/character_creator_emissive_var(accessory)
	return "[accessory]_emissive"

/datum/preferences/proc/sanitize_character_creator_emissive_list(list/emissive_list)
	var/list/sanitized = list(FALSE, FALSE, FALSE)
	if(!islist(emissive_list))
		return sanitized
	for(var/index in 1 to min(length(emissive_list), 3))
		sanitized[index] = !!emissive_list[index]
	return sanitized

/datum/preferences/proc/character_creator_bodyplan_color_count(id)
	switch(id)
		if("bodyplan_mammaries")
			return 2
		if("bodyplan_posterior")
			return 1
		if("bodyplan_protrusion")
			return 2
		if("bodyplan_canal")
			return 1
		if("bodyplan_abdomen")
			return 1
		if("bodyplan_gonads")
			return 2
	return 0

/datum/preferences/proc/character_creator_bodyplan_color_var(id, color_index)
	switch(id)
		if("bodyplan_mammaries")
			return color_index == 2 ? "bodyplan_mammaries_color_secondary" : "bodyplan_mammaries_color"
		if("bodyplan_posterior")
			return "bodyplan_posterior_color"
		if("bodyplan_protrusion")
			return color_index == 2 ? "bodyplan_protrusion_color_secondary" : "bodyplan_protrusion_color"
		if("bodyplan_canal")
			return "bodyplan_canal_color"
		if("bodyplan_abdomen")
			return "bodyplan_abdomen_color"
		if("bodyplan_gonads")
			return color_index == 2 ? "bodyplan_gonads_color_secondary" : "bodyplan_gonads_color"
	return null

/datum/preferences/proc/character_creator_bodyplan_emissive_var(id)
	return "[id]_emissive"

/datum/preferences/proc/character_creator_bodyplan_color_action(id, color_index)
	return character_creator_bodyplan_color_var(id, color_index)

/datum/preferences/proc/character_creator_bodyplan_color_label(id, color_index)
	var/list/bodyplan_names = list(
		"bodyplan_posterior" = "Posterior",
		"bodyplan_mammaries" = "Mammary",
		"bodyplan_protrusion" = "Protrusion",
		"bodyplan_canal" = "Canal",
		"bodyplan_abdomen" = "Abdomen",
		"bodyplan_gonads" = "Gonad",
	)
	var/bodyplan_name = bodyplan_names[id] || "Feature"
	return color_index == 2 ? "[bodyplan_name] Color 2" : "[bodyplan_name] Color"

/datum/preferences/proc/character_creator_mammary_sizes()
	return list("Flat", "A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "R", "S", "T")

/datum/preferences/proc/character_creator_mammary_size_label(size_number)
	var/list/sizes = character_creator_mammary_sizes()
	var/size_index = sanitize_integer(size_number, 0, length(sizes) - 1, initial(bodyplan_mammaries_size)) + 1
	return sizes[size_index] || "C"

/datum/preferences/proc/character_creator_mammary_size_number(size_label)
	var/list/sizes = character_creator_mammary_sizes()
	var/size_index = sizes.Find(size_label)
	if(!size_index)
		return initial(bodyplan_mammaries_size)
	return size_index - 1

/datum/preferences/proc/character_creator_bodyplan_options(id)
	switch(id)
		if("bodyplan_mammaries")
			return list(
				"None" = null,
				"Pair" = "pair",
				"Quad" = "quad",
				"Sixfold" = "sixfold",
			)
		if("bodyplan_posterior")
			return list(
				"None" = null,
				"Pair" = "pair",
			)
		if("bodyplan_protrusion")
			return list(
				"Default" = null,
				"Human" = "human",
				"Ridged" = "locked",
				"Flared" = "flared",
				"Barbed Ridge" = "barbedlock",
				"Tapered" = "tapered",
				"Tendril" = "tendril",
				"Short Taper" = "hemi",
				"Ridged Taper" = "hemilock",
				"Plain" = "plain",
			)
		if("bodyplan_protrusion_storage")
			if(!protrusion_style_supports_storage(bodyplan_protrusion))
				return list()
			return GLOB.possible_protrusion_storage
		if("bodyplan_gonads")
			return list(
				"None" = null,
				"Pair" = "pair",
				"Internal" = "internal",
				"Covered Pair" = "sheath",
			)
		if("bodyplan_canal")
			return list(
				"Default" = null,
				"Human" = "human",
				"Open" = "open",
				"Tendril" = "tendril",
				"Toothed" = "toothed",
				"Hairy" = "hairy",
				"Extra Fluffy" = "extrafluffy",
				"Fluffy" = "fluffy",
				"Spade" = "spade",
				"Vent" = "cloacalvent",
				"Centaur" = "centaur",
			)
		if("bodyplan_abdomen")
			return list(
				"None" = null,
				"Abdomen" = "pair",
			)
	return list()

/// Adds one modernized character-creator row as flat top-level TGUI data.
///
/// BYOND serializes nested lists differently across older TGUI paths, so the
/// modern creator island intentionally avoids nested row objects for discovery.
/// `character_creator_bodyplan_row_ids` lists the row ids, and each row stores
/// its data under `character_creator_<id>_*`.
/datum/preferences/proc/add_character_creator_flat_row(list/data, list/row_ids, id, label, values, names, selected_value, fallback = "None", size_id = null, size_value = null, size_kind = null, size_min = null, size_max = null, group = null)
	if(!islist(values))
		return

	row_ids += list(id)

	var/list/option_labels = list()
	var/list/option_values = list()
	var/display_value = fallback
	for(var/entry in values)
		var/stored_value = values[entry]
		option_labels += list(entry)
		option_values += list(isnull(stored_value) ? "" : stored_value)
		if(stored_value == selected_value)
			display_value = entry

	data["character_creator_[id]_label"] = label
	data["character_creator_[id]_value"] = isnull(selected_value) ? "" : selected_value
	data["character_creator_[id]_display"] = display_value
	data["character_creator_[id]_group"] = group
	data["character_creator_[id]_option_labels"] = option_labels
	data["character_creator_[id]_option_values"] = option_values

	if(size_id)
		data["character_creator_[id]_size_id"] = size_id
		data["character_creator_[id]_size_value"] = size_value
		data["character_creator_[id]_size_kind"] = size_kind
		data["character_creator_[id]_size_min"] = size_min
		data["character_creator_[id]_size_max"] = size_max

/datum/preferences/proc/write_character_creator_bodyplan_data(list/data)
	var/list/row_ids = list()
	data["character_creator_bodyplan_row_ids"] = row_ids
	data["character_creator_bodyplan_row_count"] = 0

	add_character_creator_flat_row(data, row_ids, "bodyplan_mammaries", "Mammaries", character_creator_bodyplan_options("bodyplan_mammaries"), null, bodyplan_mammaries, "None", "bodyplan_mammaries_size", character_creator_mammary_size_label(bodyplan_mammaries_size), "mammary", null, null, "soft_anatomy")
	add_character_creator_flat_row(data, row_ids, "bodyplan_posterior", "Posterior", character_creator_bodyplan_options("bodyplan_posterior"), null, bodyplan_posterior, "None", "bodyplan_posterior_size", bodyplan_posterior_size || initial(bodyplan_posterior_size), "number", 1, 8, "soft_anatomy")
	add_character_creator_flat_row(data, row_ids, "bodyplan_protrusion", "Protrusion", character_creator_bodyplan_options("bodyplan_protrusion"), null, bodyplan_protrusion, "Default", "bodyplan_protrusion_size", bodyplan_protrusion_size || initial(bodyplan_protrusion_size), "protrusion_range", null, null, "soft_anatomy")
	if(protrusion_style_supports_storage(bodyplan_protrusion))
		add_character_creator_flat_row(data, row_ids, "bodyplan_protrusion_storage", "Protrusion Cover", character_creator_bodyplan_options("bodyplan_protrusion_storage"), null, bodyplan_protrusion_storage, "None", group = "soft_anatomy")
	add_character_creator_flat_row(data, row_ids, "bodyplan_gonads", "Gonads", character_creator_bodyplan_options("bodyplan_gonads"), null, bodyplan_gonads, "None", "bodyplan_gonads_size", bodyplan_gonads_size || initial(bodyplan_gonads_size), "number", 0, 8, "soft_anatomy")
	add_character_creator_flat_row(data, row_ids, "bodyplan_canal", "Canal", character_creator_bodyplan_options("bodyplan_canal"), null, bodyplan_canal, "Default", null, null, null, null, null, "soft_anatomy")
	add_character_creator_flat_row(data, row_ids, "bodyplan_abdomen", "Abdomen", character_creator_bodyplan_options("bodyplan_abdomen"), null, bodyplan_abdomen, "None", "bodyplan_abdomen_size", bodyplan_abdomen_size || initial(bodyplan_abdomen_size), "number", 0, 10, "soft_anatomy")
	for(var/id in row_ids)
		var/color_count = character_creator_bodyplan_color_count(id)
		data["character_creator_[id]_color_count"] = color_count
		for(var/color_index in 1 to color_count)
			var/color_var = character_creator_bodyplan_color_var(id, color_index)
			data["character_creator_[id]_color_[color_index]"] = vars[color_var]
			data["character_creator_[id]_color_action_[color_index]"] = character_creator_bodyplan_color_action(id, color_index)
			var/list/emissive_list = vars[character_creator_bodyplan_emissive_var(id)]
			data["character_creator_[id]_emissive_[color_index]"] = allow_emissives && islist(emissive_list) && emissive_list[color_index]
			data["character_creator_[id]_emissive_action_[color_index]"] = "toggle_character_creator_emissive"
	data["character_creator_bodyplan_row_ids"] = row_ids
	data["character_creator_bodyplan_row_count"] = length(row_ids)

/datum/preferences/proc/write_character_creator_part_data(list/data)
	var/list/row_ids = list()
	data["character_creator_part_row_ids"] = row_ids
	for(var/id in character_creator_part_ids())
		var/list/part_definition = character_creator_part_definition(id)
		if(!part_definition)
			continue
		var/pref = part_definition["pref"]
		var/fallback = part_definition["fallback"] || "None"
		add_character_creator_flat_row(data, row_ids, id, part_definition["label"], part_definition["values"], null, vars[pref], fallback, group = part_definition["group"])
		var/color_count = part_definition["colors"] || 0
		data["character_creator_[id]_color_count"] = color_count
		for(var/color_index in 1 to color_count)
			var/color_var = character_creator_color_var(id, color_index)
			data["character_creator_[id]_color_[color_index]"] = vars[color_var]
			data["character_creator_[id]_color_action_[color_index]"] = character_creator_color_action(id, color_index)
			var/list/emissive_list = vars[character_creator_emissive_var(id)]
			data["character_creator_[id]_emissive_[color_index]"] = allow_emissives && islist(emissive_list) && emissive_list[color_index]
			data["character_creator_[id]_emissive_action_[color_index]"] = "toggle_character_creator_emissive"
	data["character_creator_part_row_ids"] = row_ids
	data["character_creator_part_row_count"] = length(row_ids)
	data["quad_eyes"] = quad_eyes
	data["quad_eyes_offset"] = quad_eyes_offset
	data["quad_eyes_offset_width"] = quad_eyes_offset_width

/datum/preferences/proc/body_marking_row_id(zone, index)
	return "[zone]_[index]"

/datum/preferences/proc/sanitize_body_markings()
	ensure_body_marking_references()
	if(!islist(body_markings))
		body_markings = list()

	var/list/sanitized_markings = list()
	for(var/zone in GLOB.marking_zones)
		var/list/zone_markings = body_markings[zone]
		if(!islist(zone_markings))
			continue

		var/list/sanitized_zone = list()
		var/marking_count = 0
		for(var/marking_name in zone_markings)
			if(marking_count >= MAXIMUM_MARKINGS_PER_LIMB)
				break
			if(!(marking_name in GLOB.body_markings_per_limb[zone]))
				continue

			var/list/entry = zone_markings[marking_name]
			sanitized_zone[marking_name] = list(body_marking_entry_color(entry), body_marking_entry_emissive(entry))
			marking_count++

		if(length(sanitized_zone))
			sanitized_markings[zone] = sanitized_zone

	body_markings = sanitized_markings

/datum/preferences/proc/write_character_creator_marking_data(list/data)
	ensure_body_marking_references()
	sanitize_body_markings()

	var/list/zone_ids = list()
	for(var/zone in GLOB.marking_zones)
		zone_ids += zone
		data["character_creator_marking_[zone]_label"] = GLOB.marking_zone_labels[zone]
		data["character_creator_marking_[zone]_choices"] = GLOB.body_markings_per_limb[zone]

		var/list/row_ids = list()
		var/list/zone_markings = body_markings[zone]
		var/marking_index = 0
		if(length(zone_markings))
			for(var/marking_name in zone_markings)
				marking_index++
				var/row_id = body_marking_row_id(zone, marking_index)
				row_ids += row_id
				data["character_creator_marking_[row_id]_name"] = marking_name
				data["character_creator_marking_[row_id]_color"] = body_marking_entry_color(zone_markings[marking_name])
				data["character_creator_marking_[row_id]_emissive"] = allow_emissives && body_marking_entry_emissive(zone_markings[marking_name])

		data["character_creator_marking_[zone]_row_ids"] = row_ids

	data["character_creator_marking_zone_ids"] = zone_ids

/datum/preferences/proc/write_character_creator_accessory_data(list/data)
	write_character_creator_bodyplan_data(data)
	write_character_creator_part_data(data)
	write_character_creator_marking_data(data)

/datum/preferences/proc/character_creator_color_action(accessory, color_index)
	switch(color_index)
		if(1)
			return "[accessory]color"
		if(2)
			return "[accessory]color_secondary"
		if(3)
			return "[accessory]color_tertiary"

/datum/preferences/proc/rotate_character_creator_preview(clockwise = TRUE)
	preference_preview_dir = turn(preference_preview_dir, clockwise ? -90 : 90)
	screen_main?.update_direction()

/datum/preferences/proc/reset_character_creator_preview()
	preference_preview_dir = SOUTH
	screen_main?.update_direction()

/datum/preferences/proc/character_creator_preview_modes()
	return list(
		"Job" = "job",
		"Naked" = "naked",
		"Naked - Excited" = "naked_excited",
	)

/datum/preferences/proc/character_creator_preview_mode_label()
	var/list/modes = character_creator_preview_modes()
	for(var/mode_name in modes)
		if(modes[mode_name] == preference_preview_mode)
			return mode_name
	return "Job"

/datum/preferences/proc/set_character_creator_preview_mode(mode)
	var/list/modes = character_creator_preview_modes()
	var/mode_found = FALSE
	for(var/mode_name in modes)
		if(modes[mode_name] == mode)
			mode_found = TRUE
			break
	if(!mode_found)
		mode = "job"
	preference_preview_mode = mode
	queue_preview_icon_update()

/datum/preferences/proc/apply_character_creator_preview_mode(mob/living/carbon/human/dummy/mannequin)
	switch(preference_preview_mode)
		if("naked_excited")
			mannequin.protrusion_state = PROTRUSION_STATE_ERECT
		if("naked")
			mannequin.protrusion_state = mannequin.protrusion_storage ? PROTRUSION_STATE_STORED : PROTRUSION_STATE_FLACCID
		else
			mannequin.protrusion_state = mannequin.protrusion_storage ? PROTRUSION_STATE_STORED : PROTRUSION_STATE_FLACCID

/datum/preferences/proc/render_character_creator_preview_body(mob/living/carbon/human/dummy/mannequin)
	var/datum/job/previewJob
	var/highest_pref = JOBS_PRIORITY_NEVER
	if(preference_preview_mode == "job" && LAZYLEN(SSjob.occupations))
		for(var/job in job_preferences)
			if(job_preferences[job] > highest_pref)
				previewJob = SSjob.GetJob(job)
				highest_pref = job_preferences[job]

	copy_to(mannequin)
	mannequin.set_species(species)
	apply_character_creator_preview_mode(mannequin)

	if(previewJob)
		mannequin.job = previewJob
		previewJob.equip_dummy(mannequin, preference_source = parent)

	mannequin.update_bodyplan()
	return mannequin

/datum/preferences/proc/is_synthetic_species()
	return species == "Synthetic" || species == "Early Synthetic"

/datum/preferences/proc/is_combat_robot_species()
	return species == "Combat Robot"

/datum/preferences/proc/is_prototype_supersoldier_species()
	return species == "Prototype Supersoldier"

/datum/preferences/proc/sync_synthetic_type_to_species()
	if(species == "Early Synthetic")
		synthetic_type = "Early Synthetic"
	else if(species == "Synthetic")
		synthetic_type = "Synthetic"

/datum/preferences/proc/synthetic_digitigrade_leg_options()
	if(!is_synthetic_species())
		return list("Normal")
	if(synthetic_body_base == "Lizard" || synthetic_body_base == "Anthro")
		return DIGITIGRADE_LEG_TYPES
	return list("Normal")

/datum/preferences/proc/combat_robot_digitigrade_leg_options()
	if(!is_combat_robot_species())
		return list("Normal")
	if(!allow_mismatched_parts)
		return list("Normal")
	if(robot_body_base == "Lizard" || robot_body_base == "Anthro")
		return DIGITIGRADE_LEG_TYPES
	return list("Normal")

/datum/preferences/proc/supersoldier_digitigrade_leg_options()
	if(!is_prototype_supersoldier_species())
		return list("Normal")
	if(!custom_supersoldier_parts)
		return list("Normal")
	if(supersoldier_body_base in list("Lizard", "Anthro", "Akula", "Aquatic", "Resurgentis"))
		return DIGITIGRADE_LEG_TYPES
	return list("Normal")

/datum/preferences/proc/digitigrade_leg_options()
	if(is_synthetic_species())
		return synthetic_digitigrade_leg_options()
	if(is_combat_robot_species())
		return combat_robot_digitigrade_leg_options()
	if(is_prototype_supersoldier_species())
		return supersoldier_digitigrade_leg_options()
	var/datum/species/current_species = GLOB.all_species[species]
	return current_species?.digitigrade_leg_options || list("Normal")

/datum/preferences/proc/should_refresh_species_body_color(datum/species/old_species, datum/species/new_species)
	if(!new_species || new_species.name != "Moth")
		return FALSE
	if(!body_color || body_color == initial(body_color))
		return TRUE
	return old_species?.flesh_color && body_color == old_species.flesh_color

/datum/preferences/proc/handle_character_creator_accessory_action(action, mob/user, list/params = list())
	var/list/bodyplan_actions = list(
		"bodyplan_posterior" = list("label" = "Posterior", "pref" = "bodyplan_posterior"),
		"bodyplan_mammaries" = list("label" = "Mammaries", "pref" = "bodyplan_mammaries"),
		"bodyplan_protrusion" = list("label" = "Protrusion", "pref" = "bodyplan_protrusion"),
		"bodyplan_protrusion_storage" = list("label" = "Protrusion Cover", "pref" = "bodyplan_protrusion_storage"),
		"bodyplan_canal" = list("label" = "Canal", "pref" = "bodyplan_canal"),
		"bodyplan_abdomen" = list("label" = "Abdomen", "pref" = "bodyplan_abdomen"),
		"bodyplan_gonads" = list("label" = "Gonads", "pref" = "bodyplan_gonads"),
	)
	if(action == "set_character_creator_value")
		var/field = params["field"]
		var/chosen_value = params["value"]
		if(!(field in bodyplan_actions))
			return FALSE
		var/list/bodyplan_data = bodyplan_actions[field]
		var/list/values = character_creator_bodyplan_options(field)
		if(chosen_value == "")
			chosen_value = null
		var/found_value = FALSE
		for(var/entry in values)
			if(values[entry] == chosen_value)
				found_value = TRUE
				break
		if(!found_value)
			return TRUE
		vars[bodyplan_data["pref"]] = chosen_value
		if(field == "bodyplan_protrusion" && !protrusion_style_supports_storage(bodyplan_protrusion))
			bodyplan_protrusion_storage = initial(bodyplan_protrusion_storage)
		if(field in list("bodyplan_protrusion_storage", "bodyplan_canal"))
			normalize_protrusion_storage_state()
		queue_preview_icon_update()
		return TRUE

	if(action == "set_character_creator_part_value")
		var/field = params["field"]
		var/chosen_value = params["value"]
		var/list/part_definition = character_creator_part_definition(field)
		if(!part_definition)
			return FALSE
		var/list/values = part_definition["values"]
		var/found_value = FALSE
		for(var/entry in values)
			if(values[entry] == chosen_value)
				found_value = TRUE
				break
		if(!found_value)
			return TRUE
		vars[part_definition["pref"]] = chosen_value
		normalize_character_creator_parts(field)
		queue_preview_icon_update()
		return TRUE

	if(action == "toggle_character_creator_emissive")
		var/field = params["field"]
		var/color_index = sanitize_integer(params["color_index"], 1, 3, 1)
		var/emissive_var
		if(field in bodyplan_actions)
			emissive_var = character_creator_bodyplan_emissive_var(field)
		else if(character_creator_part_definition(field))
			emissive_var = character_creator_emissive_var(field)
		if(!emissive_var)
			return FALSE
		var/list/emissive_list = sanitize_character_creator_emissive_list(vars[emissive_var])
		emissive_list[color_index] = !emissive_list[color_index]
		vars[emissive_var] = emissive_list
		queue_preview_icon_update()
		return TRUE

	if(action == "toggle_quad_eyes")
		quad_eyes = !quad_eyes
		queue_preview_icon_update()
		return TRUE

	if(action == "quad_eyes_offset")
		quad_eyes_offset = sanitize_integer(params["newValue"], -2, 2, initial(quad_eyes_offset))
		queue_preview_icon_update()
		return TRUE

	if(action == "quad_eyes_offset_width")
		quad_eyes_offset_width = sanitize_integer(params["newValue"], -2, 2, initial(quad_eyes_offset_width))
		queue_preview_icon_update()
		return TRUE

	if(action == "add_character_creator_marking")
		ensure_body_marking_references()
		sanitize_body_markings()
		var/zone = params["zone"]
		if(!(zone in GLOB.marking_zones))
			return TRUE
		var/list/choices = GLOB.body_markings_per_limb[zone]
		if(!length(choices))
			return TRUE
		if(!body_markings[zone])
			body_markings[zone] = list()
		if(length(body_markings[zone]) >= MAXIMUM_MARKINGS_PER_LIMB)
			return TRUE
		var/marking_name = choices[1]
		var/datum/body_marking/marking = GLOB.body_markings[marking_name]
		body_markings[zone][marking_name] = list(marking.get_default_color(null), FALSE)
		queue_preview_icon_update()
		return TRUE

	if(action == "remove_character_creator_marking")
		sanitize_body_markings()
		var/zone = params["zone"]
		var/row_id = params["row_id"]
		if(!(zone in GLOB.marking_zones) || !islist(body_markings[zone]))
			return TRUE
		var/list/new_markings = list()
		var/marking_index = 0
		for(var/marking_name in body_markings[zone])
			marking_index++
			if(row_id == body_marking_row_id(zone, marking_index))
				continue
			new_markings[marking_name] = body_markings[zone][marking_name]
		if(length(new_markings))
			body_markings[zone] = new_markings
		else
			body_markings -= zone
		queue_preview_icon_update()
		return TRUE

	if(action == "set_character_creator_marking")
		ensure_body_marking_references()
		sanitize_body_markings()
		var/zone = params["zone"]
		var/row_id = params["row_id"]
		var/new_marking_name = params["marking_name"]
		if(!(zone in GLOB.marking_zones) || !(new_marking_name in GLOB.body_markings_per_limb[zone]) || !islist(body_markings[zone]))
			return TRUE
		var/list/new_markings = list()
		var/marking_index = 0
		for(var/marking_name in body_markings[zone])
			marking_index++
			if(row_id == body_marking_row_id(zone, marking_index))
				new_markings[new_marking_name] = body_markings[zone][marking_name]
				continue
			new_markings[marking_name] = body_markings[zone][marking_name]
		body_markings[zone] = new_markings
		queue_preview_icon_update()
		return TRUE

	if(action == "color_character_creator_marking")
		sanitize_body_markings()
		var/zone = params["zone"]
		var/row_id = params["row_id"]
		if(!(zone in GLOB.marking_zones) || !islist(body_markings[zone]))
			return TRUE
		var/marking_index = 0
		for(var/marking_name in body_markings[zone])
			marking_index++
			if(row_id != body_marking_row_id(zone, marking_index))
				continue
			var/new_color = input_preference_color(user, "Choose your marking color:", "Marking Color", body_marking_entry_color(body_markings[zone][marking_name]))
			if(new_color)
				body_markings[zone][marking_name][1] = new_color
				queue_preview_icon_update()
			return TRUE

	if(action == "toggle_character_creator_marking_emissive")
		sanitize_body_markings()
		var/zone = params["zone"]
		var/row_id = params["row_id"]
		if(!(zone in GLOB.marking_zones) || !islist(body_markings[zone]))
			return TRUE
		var/marking_index = 0
		for(var/marking_name in body_markings[zone])
			marking_index++
			if(row_id != body_marking_row_id(zone, marking_index))
				continue
			body_markings[zone][marking_name][2] = !body_marking_entry_emissive(body_markings[zone][marking_name])
			queue_preview_icon_update()
			return TRUE

	if(action in bodyplan_actions)
		var/list/bodyplan_data = bodyplan_actions[action]
		var/list/values = character_creator_bodyplan_options(action)
		var/choice = params["newValue"]
		if(choice && !(choice in values))
			return TRUE
		if(!choice)
			choice = tgui_input_list(user, "Choose your [lowertext(bodyplan_data["label"])].", bodyplan_data["label"], values)
		if(!choice)
			return TRUE
		vars[bodyplan_data["pref"]] = values[choice]
		if(action == "bodyplan_protrusion" && !protrusion_style_supports_storage(bodyplan_protrusion))
			bodyplan_protrusion_storage = initial(bodyplan_protrusion_storage)
		if(action in list("bodyplan_protrusion_storage", "bodyplan_canal"))
			normalize_protrusion_storage_state()
		queue_preview_icon_update()
		return TRUE

	switch(action)
		if("sync_character_creator_colors_to_body")
			var/field = params["field"]
			var/body_color_to_copy = sanitize_hexcolor(body_color, 6, TRUE, initial(body_color))
			if(field in bodyplan_actions)
				for(var/color_index in 1 to character_creator_bodyplan_color_count(field))
					var/color_var = character_creator_bodyplan_color_var(field, color_index)
					if(color_var)
						vars[color_var] = body_color_to_copy
				queue_preview_icon_update()
				return TRUE
			if(field in character_creator_part_ids())
				var/list/part_definition = character_creator_part_definition(field)
				var/color_count = part_definition?["colors"] || 0
				for(var/color_index in 1 to color_count)
					var/color_var = character_creator_color_var(field, color_index)
					if(color_var)
						vars[color_var] = body_color_to_copy
				queue_preview_icon_update()
				return TRUE
		if("bodyplan_posterior_size")
			bodyplan_posterior_size = sanitize_integer(params["newValue"], 1, 8, initial(bodyplan_posterior_size))
			queue_preview_icon_update()
			return TRUE
		if("bodyplan_mammaries_size")
			var/choice = params["newValue"]
			if(!choice)
				choice = tgui_input_list(user, "Choose your mammary size.", "Mammary Size", character_creator_mammary_sizes())
			if(!choice)
				return TRUE
			if(!(choice in character_creator_mammary_sizes()))
				return TRUE
			bodyplan_mammaries_size = character_creator_mammary_size_number(choice)
			queue_preview_icon_update()
			return TRUE
		if("bodyplan_protrusion_size")
			bodyplan_protrusion_size = sanitize_integer(params["newValue"], 1, 7, initial(bodyplan_protrusion_size))
			queue_preview_icon_update()
			return TRUE
		if("bodyplan_abdomen_size")
			bodyplan_abdomen_size = sanitize_integer(params["newValue"], 0, 10, initial(bodyplan_abdomen_size))
			queue_preview_icon_update()
			return TRUE
		if("bodyplan_gonads_size")
			bodyplan_gonads_size = sanitize_integer(params["newValue"], 0, 8, initial(bodyplan_gonads_size))
			queue_preview_icon_update()
			return TRUE

	for(var/bodyplan_id in bodyplan_actions)
		var/color_count = character_creator_bodyplan_color_count(bodyplan_id)
		for(var/color_index in 1 to color_count)
			var/color_action = character_creator_bodyplan_color_action(bodyplan_id, color_index)
			if(action != color_action)
				continue

			var/color_var = character_creator_bodyplan_color_var(bodyplan_id, color_index)
			var/new_color = input_preference_color(user, "Choose your [lowertext(character_creator_bodyplan_color_label(bodyplan_id, color_index))]:", character_creator_bodyplan_color_label(bodyplan_id, color_index), vars[color_var])
			if(!new_color)
				return TRUE
			vars[color_var] = new_color
			queue_preview_icon_update()
			return TRUE

	for(var/part_id in character_creator_part_ids())
		var/list/part_definition = character_creator_part_definition(part_id)
		if(action == part_id)
			var/part_name = part_definition["label"]
			var/choice = tgui_input_list(user, "Choose your [lowertext(part_name)].", part_name, part_definition["values"])
			if(!choice)
				return TRUE
			vars[part_definition["pref"]] = choice
			normalize_character_creator_parts()
			queue_preview_icon_update()
			return TRUE

		var/color_count = part_definition["colors"] || 0
		for(var/color_index in 1 to color_count)
			var/color_action = character_creator_color_action(part_id, color_index)
			if(action != color_action)
				continue

			var/color_var = character_creator_color_var(part_id, color_index)
			var/new_color = input_preference_color(user, "Choose your [lowertext(character_creator_accessory_color_label(part_id, color_index))]:", character_creator_accessory_color_label(part_id, color_index), vars[color_var])
			if(!new_color)
				return TRUE
			vars[color_var] = new_color
			queue_preview_icon_update()
			return TRUE

	return FALSE
