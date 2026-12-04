GLOBAL_LIST_EMPTY(human_bodyplan_cache)

#define BODYPLAN_REAR_NORTH_LAYER -(BODYPARTS_LAYER - 1.5)
#define BODYPLAN_LAYER_BIAS 1

#define BODYPLAN_POSITION_FRONT "front"
#define BODYPLAN_POSITION_REAR "rear"

#define BODYPLAN_VISIBILITY_TOP "top"
#define BODYPLAN_VISIBILITY_BOTTOM "bottom"
#define BODYPLAN_VISIBILITY_REAR "rear"

/datum/bodyplan_visual
	var/style_var
	var/size_var
	var/list/color_vars = list()
	var/emissive_var
	var/icon_file
	var/icon_prefix
	var/list/render_layers = list(BODY_OVERLAY_LAYER_FRONT)
	var/position = BODYPLAN_POSITION_FRONT
	var/visibility = BODYPLAN_VISIBILITY_BOTTOM
	var/layer_offset = 0
	var/min_size = 0
	var/max_size = 0
	var/default_size = 0
	var/needs_size = FALSE
	var/old_suffix = FALSE
	var/static_suffix
	var/secondary_color = null
	var/required_var
	var/storage_var
	var/state_var
	var/plain_sprite = FALSE
	var/hide_underwear = FALSE
	var/hide_bra = FALSE

/datum/bodyplan_visual/posterior
	style_var = "posterior"
	size_var = "posterior_size"
	color_vars = list("posterior_color")
	emissive_var = "posterior_emissive"
	icon_file = 'ntf_modular/icons/mob/human/bodyplan/posterior.dmi'
	icon_prefix = "m_posterior"
	render_layers = list(BODY_OVERLAY_LAYER_ADJ, BODY_OVERLAY_LAYER_FRONT)
	position = BODYPLAN_POSITION_REAR
	visibility = BODYPLAN_VISIBILITY_REAR
	layer_offset = 0.8
	min_size = 1
	max_size = 8
	default_size = 1
	old_suffix = TRUE
	hide_underwear = TRUE

/datum/bodyplan_visual/mammaries
	style_var = "mammaries"
	size_var = "mammaries_size"
	color_vars = list("mammaries_color", "mammaries_color_secondary")
	emissive_var = "mammaries_emissive"
	icon_file = 'ntf_modular/icons/mob/human/bodyplan/mammaries_onmob.dmi'
	icon_prefix = "m_mammaries"
	render_layers = list(BODY_OVERLAY_LAYER_BEHIND, BODY_OVERLAY_LAYER_FRONT)
	visibility = BODYPLAN_VISIBILITY_TOP
	layer_offset = 0.1
	max_size = 19
	default_size = 3
	old_suffix = TRUE
	plain_sprite = TRUE
	secondary_color = "#d98fa3"
	hide_bra = TRUE

/datum/bodyplan_visual/protrusion
	style_var = "protrusion"
	size_var = "protrusion_size"
	color_vars = list("protrusion_color", "protrusion_color_secondary")
	emissive_var = "protrusion_emissive"
	storage_var = "protrusion_storage"
	state_var = "protrusion_state"
	icon_file = 'ntf_modular/icons/mob/human/bodyplan/protrusion_onmob.dmi'
	icon_prefix = "m_protrusion"
	layer_offset = 0.3
	min_size = 1
	max_size = 7
	default_size = 1
	static_suffix = "0"
	plain_sprite = TRUE
	hide_underwear = TRUE

/datum/bodyplan_visual/gonads
	style_var = "gonads"
	size_var = "gonads_size"
	color_vars = list("gonads_color", "gonads_color_secondary")
	emissive_var = "gonads_emissive"
	icon_file = 'ntf_modular/icons/mob/human/bodyplan/gonads_onmob.dmi'
	icon_prefix = "m_gonads"
	render_layers = list(BODY_OVERLAY_LAYER_BEHIND, BODY_OVERLAY_LAYER_ADJ)
	layer_offset = 0.5
	max_size = 8
	default_size = 1
	old_suffix = TRUE
	plain_sprite = TRUE
	secondary_color = "#d98fa3"
	hide_underwear = TRUE

/datum/bodyplan_visual/canal
	style_var = "canal"
	color_vars = list("canal_color")
	emissive_var = "canal_emissive"
	icon_file = 'ntf_modular/icons/mob/human/bodyplan/canal_onmob.dmi'
	icon_prefix = "m_canal"
	layer_offset = 0.6
	static_suffix = "0"
	hide_underwear = TRUE

/datum/bodyplan_visual/abdomen
	style_var = "abdomen"
	size_var = "abdomen_size"
	color_vars = list("abdomen_color")
	emissive_var = "abdomen_emissive"
	icon_file = 'ntf_modular/icons/mob/human/bodyplan/abdomen.dmi'
	icon_prefix = "m_abdomen"
	render_layers = list(BODY_OVERLAY_LAYER_BEHIND, BODY_OVERLAY_LAYER_FRONT)
	visibility = BODYPLAN_VISIBILITY_TOP
	layer_offset = 0.2
	max_size = 10
	needs_size = TRUE
	old_suffix = TRUE

/proc/bodyplan_visuals()
	var/static/list/defs
	if(!defs)
		defs = list(
			new /datum/bodyplan_visual/mammaries,
			new /datum/bodyplan_visual/abdomen,
			new /datum/bodyplan_visual/posterior,
			new /datum/bodyplan_visual/canal,
			new /datum/bodyplan_visual/gonads,
			new /datum/bodyplan_visual/protrusion
		)
	return defs

/proc/bodyplan_visual_by_style(style)
	for(var/datum/bodyplan_visual/def in bodyplan_visuals())
		if(def.style_var == style)
			return def
	return null

/proc/bodyplan_overlay(icon_file, icon_state, draw_color, draw_layer)
	var/mutable_appearance/overlay = mutable_appearance(icon_file, icon_state, draw_layer)
	overlay.color = draw_color ? sanitize_character_recolor(draw_color) : null
	return overlay

/proc/cached_bodyplan_overlay(icon_file, icon_state, draw_color, draw_layer)
	var/cache_key = "[icon_file]_[icon_state]_[draw_color]_[draw_layer]"
	if(!GLOB.human_bodyplan_cache[cache_key])
		GLOB.human_bodyplan_cache[cache_key] = bodyplan_overlay(icon_file, icon_state, draw_color, draw_layer)
	return GLOB.human_bodyplan_cache[cache_key]

/proc/bodyplan_state_style(style)
	if(!style)
		return null
	if(findtext(style, "_s") == length(style) - 1)
		return copytext(style, 1, length(style) - 1)
	return style

/proc/bodyplan_state_old_suffix(style)
	if(!style)
		return ""
	if(findtext(style, "_s") == length(style) - 1)
		return "_s"
	return ""

/proc/add_bodyplan_emissive_overlay(list/bodyplan_layers, mutable_appearance/overlay, mob/living/carbon/human/owner, list/emissive_list, color_index, emissive_visible = TRUE)
	if(!emissive_visible || !owner || !owner.ntf_should_render_emissives() || !islist(emissive_list) || !emissive_list[color_index])
		return
	var/mutable_appearance/emissive_overlay = ntf_emissive_appearance_copy(overlay, owner)
	if(emissive_overlay)
		bodyplan_layers += emissive_overlay

/proc/add_bodyplan_overlay_if_exists(list/bodyplan_layers, icon_file, icon_state, draw_color, draw_layer, mob/living/carbon/human/owner = null, list/emissive_list = null, color_index = 1, emissive_visible = TRUE)
	if(!icon_exists(icon_file, icon_state))
		return
	var/mutable_appearance/overlay = cached_bodyplan_overlay(icon_file, icon_state, draw_color, draw_layer)
	bodyplan_layers += overlay
	add_bodyplan_emissive_overlay(bodyplan_layers, overlay, owner, emissive_list, color_index, emissive_visible)

/proc/add_bodyplan_colored_overlay_if_exists(list/bodyplan_layers, icon_file, icon_state, draw_color, draw_layer, secondary_color = null, mob/living/carbon/human/owner = null, list/emissive_list = null, emissive_visible = TRUE)
	var/primary_state = "[icon_state]_primary"
	if(icon_exists(icon_file, primary_state))
		var/mutable_appearance/primary_overlay = cached_bodyplan_overlay(icon_file, primary_state, draw_color, draw_layer)
		bodyplan_layers += primary_overlay
		add_bodyplan_emissive_overlay(bodyplan_layers, primary_overlay, owner, emissive_list, 1, emissive_visible)
		var/secondary_state = "[icon_state]_secondary"
		if(secondary_color && icon_exists(icon_file, secondary_state))
			var/mutable_appearance/secondary_overlay = cached_bodyplan_overlay(icon_file, secondary_state, secondary_color, draw_layer)
			bodyplan_layers += secondary_overlay
			add_bodyplan_emissive_overlay(bodyplan_layers, secondary_overlay, owner, emissive_list, 2, emissive_visible)
		return

	add_bodyplan_overlay_if_exists(bodyplan_layers, icon_file, icon_state, draw_color, draw_layer, owner, emissive_list, 1, emissive_visible)

/proc/bodyplan_draw_layer(datum/bodyplan_visual/def, render_layer, direction)
	var/base_layer
	if(def.position == BODYPLAN_POSITION_REAR)
		if(direction == NORTH)
			base_layer = BODYPLAN_REAR_NORTH_LAYER
		else
			base_layer = visual_overlay_draw_layer(render_layer)
	else if(direction == NORTH)
		base_layer = visual_overlay_draw_layer(BODY_OVERLAY_LAYER_BEHIND)
	else
		base_layer = visual_overlay_draw_layer(render_layer)
	return base_layer + BODYPLAN_LAYER_BIAS - def.layer_offset

/proc/bodyplan_emissive_visible(position, direction)
	if(position == BODYPLAN_POSITION_FRONT && direction == NORTH)
		return FALSE
	if(position == BODYPLAN_POSITION_REAR && direction == SOUTH)
		return FALSE
	return TRUE

/proc/bodyplan_clothing_allows(datum/bodyplan_visual/def, obj/item/clothing/uniform, obj/item/clothing/suit)
	switch(def.visibility)
		if(BODYPLAN_VISIBILITY_TOP)
			return (!uniform || uniform.shows_top_bodyplan) && (!suit || suit.shows_top_bodyplan)
		if(BODYPLAN_VISIBILITY_REAR)
			return (!uniform || uniform.shows_posterior) && (!suit || suit.shows_posterior)
	return (!uniform || uniform.shows_bottom_bodyplan) && (!suit || suit.shows_bottom_bodyplan)

/proc/bodyplan_underwear_allows(datum/bodyplan_visual/def, mob/living/carbon/human/owner)
	if(def.hide_bra && owner.vars.Find("bra") && owner.vars["bra"])
		return FALSE
	if(def.hide_underwear && owner.vars.Find("w_underwear") && owner.vars["w_underwear"])
		return FALSE
	var/obj/item/clothing/undershirt = owner.w_undershirt
	if(undershirt)
		switch(def.visibility)
			if(BODYPLAN_VISIBILITY_TOP)
				if(undershirt.blocks_top_bodyplan)
					return FALSE
			if(BODYPLAN_VISIBILITY_REAR)
				if(undershirt.blocks_posterior)
					return FALSE
			else
				if(undershirt.blocks_bottom_bodyplan)
					return FALSE
	return TRUE

/mob/living/carbon/human/proc/contact_bodyplan_visibility_mode(style)
	if(!contact_bodyplan_visibility)
		return CONTACT_BODYPLAN_VISIBILITY_CLOTHED
	return contact_bodyplan_visibility[style] || CONTACT_BODYPLAN_VISIBILITY_CLOTHED

/mob/living/carbon/human/proc/contact_set_bodyplan_visibility_mode(style, mode)
	if(!(mode in list(CONTACT_BODYPLAN_VISIBILITY_NEVER, CONTACT_BODYPLAN_VISIBILITY_CLOTHED, CONTACT_BODYPLAN_VISIBILITY_ALWAYS)))
		return FALSE
	if(!contact_bodyplan_visibility)
		contact_bodyplan_visibility = list()
	if(mode == CONTACT_BODYPLAN_VISIBILITY_CLOTHED)
		contact_bodyplan_visibility -= style
	else
		contact_bodyplan_visibility[style] = mode
	return TRUE

/mob/living/carbon/human/proc/contact_bodyplan_always_accessible(style)
	return !!contact_bodyplan_accessibility?[style]

/mob/living/carbon/human/proc/contact_toggle_bodyplan_accessibility(style)
	if(!contact_bodyplan_accessibility)
		contact_bodyplan_accessibility = list()
	if(contact_bodyplan_accessibility[style])
		contact_bodyplan_accessibility -= style
	else
		contact_bodyplan_accessibility[style] = TRUE
	return TRUE

/mob/living/proc/contact_part_exposed(style)
	return TRUE

/mob/living/carbon/human/contact_part_exposed(style)
	var/datum/bodyplan_visual/def = bodyplan_visual_by_style(style)
	if(!def)
		return TRUE
	if(def.style_var == "protrusion" && protrusion_storage && protrusion_state == PROTRUSION_STATE_STORED)
		return FALSE
	if(contact_bodyplan_always_accessible(style))
		return TRUE
	var/obj/item/clothing/worn_suit
	if(wear_suit && istype(wear_suit, /obj/item/clothing))
		worn_suit = wear_suit
	return bodyplan_clothing_allows(def, w_uniform, worn_suit) && bodyplan_underwear_allows(def, src)

/proc/bodyplan_static_suffix(datum/bodyplan_visual/def, mob/living/carbon/human/owner)
	if(def.state_var && owner?.vars[def.state_var] == PROTRUSION_STATE_ERECT)
		return "1"
	return def.static_suffix

/proc/bodyplan_storage_icon_state(datum/bodyplan_visual/def, mob/living/carbon/human/owner, render_layer)
	if(!def.storage_var || !def.state_var || !owner)
		return null
	var/storage = owner.vars[def.storage_var]
	if(!storage)
		return null
	var/storage_suffix
	switch(owner.vars[def.state_var])
		if(PROTRUSION_STATE_STORED)
			storage_suffix = 0
		if(PROTRUSION_STATE_PARTIAL)
			storage_suffix = 1
		else
			return null
	return list(def.icon_prefix, storage, "[storage_suffix]", render_layer).Join("_")

/proc/bodyplan_icon_state(datum/bodyplan_visual/def, style, size, render_layer, mob/living/carbon/human/owner)
	var/storage_state = bodyplan_storage_icon_state(def, owner, render_layer)
	if(storage_state)
		return storage_state
	var/render_style = (def.old_suffix || def.plain_sprite) ? bodyplan_state_style(style) : style
	var/style_suffix = (def.old_suffix && !def.plain_sprite) ? bodyplan_state_old_suffix(style) : ""
	var/list/parts = list(def.icon_prefix, render_style)
	if(def.size_var)
		parts += "[size][style_suffix]"
	if(def.static_suffix)
		parts += bodyplan_static_suffix(def, owner)
	parts += render_layer
	return parts.Join("_")

/mob/living/carbon/human/proc/add_bodyplan_visual(list/bodyplan_layers, datum/bodyplan_visual/def, bodyplan_body_color, obj/item/clothing/uniform, obj/item/clothing/suit)
	if(!def)
		return
	var/visibility_mode = contact_bodyplan_visibility_mode(def.style_var)
	if(visibility_mode == CONTACT_BODYPLAN_VISIBILITY_NEVER)
		return
	if(visibility_mode != CONTACT_BODYPLAN_VISIBILITY_ALWAYS && (!bodyplan_clothing_allows(def, uniform, suit) || !bodyplan_underwear_allows(def, src)))
		return
	if(def.required_var && (!vars.Find(def.required_var) || !vars[def.required_var]))
		return
	if(!vars.Find(def.style_var))
		return
	var/style = vars[def.style_var]
	if(!style)
		return

	var/render_size = def.default_size
	if(def.size_var)
		if(!vars.Find(def.size_var))
			return
		var/raw_size = vars[def.size_var]
		if(def.needs_size && !raw_size)
			return
		render_size = clamp(raw_size || def.default_size, def.min_size, def.max_size)

	var/primary_color = bodyplan_body_color
	var/secondary_color = def.secondary_color
	if(length(def.color_vars))
		var/primary_var = def.color_vars[1]
		if(vars.Find(primary_var) && vars[primary_var])
			primary_color = vars[primary_var]
	if(length(def.color_vars) >= 2)
		var/secondary_var = def.color_vars[2]
		if(vars.Find(secondary_var) && vars[secondary_var])
			secondary_color = vars[secondary_var]

	var/list/emissive_list
	if(def.emissive_var && vars.Find(def.emissive_var))
		emissive_list = vars[def.emissive_var]

	var/emissive_visible = bodyplan_emissive_visible(def.position, dir)
	for(var/render_layer in def.render_layers)
		var/icon_state = bodyplan_icon_state(def, style, render_size, render_layer, src)
		var/draw_layer = bodyplan_draw_layer(def, render_layer, dir)
		add_bodyplan_colored_overlay_if_exists(bodyplan_layers, def.icon_file, icon_state, primary_color, draw_layer, secondary_color, src, emissive_list, emissive_visible)

/mob/living/carbon/human/proc/update_bodyplan(save_character = TRUE)
	remove_overlay(BODYPLAN_LAYER)
	if(!species?.has_bodyplan_selection)
		return
	var/list/genilist = list()
	var/bodyplan_body_color = body_color
	if(species?.name == "Moth" && (!body_color || body_color == "#FFFFFF"))
		bodyplan_body_color = species.flesh_color
	var/obj/item/clothing/worn_suit
	if(wear_suit && istype(wear_suit, /obj/item/clothing))
		worn_suit = wear_suit

	for(var/datum/bodyplan_visual/def in bodyplan_visuals())
		add_bodyplan_visual(genilist, def, bodyplan_body_color, w_uniform, worn_suit)

	overlays_standing[BODYPLAN_LAYER] = genilist
	apply_overlay(BODYPLAN_LAYER)
	if(save_character)
		client?.prefs.save_character()

/mob/living/carbon/human/update_inv_w_uniform(update_dependent_overlays = TRUE)
	. = ..()
	if(update_dependent_overlays)
		update_bodyplan()
		update_body_marking_emissives()

/mob/living/carbon/human/update_inv_wear_suit(update_dependent_overlays = TRUE)
	. = ..()
	if(update_dependent_overlays)
		update_bodyplan()
		update_body_marking_emissives()

/mob/living/carbon/human/update_inv_gloves(update_dependent_overlays = TRUE)
	. = ..()
	if(update_dependent_overlays)
		update_body_marking_emissives()

/mob/living/carbon/human/update_inv_shoes(update_dependent_overlays = TRUE)
	. = ..()
	if(update_dependent_overlays)
		update_body_marking_emissives()

/mob/living/carbon/human/update_inv_head()
	. = ..()
	update_body_marking_emissives()

/mob/living/carbon/human/update_inv_wear_mask()
	. = ..()
	update_body_marking_emissives()

/mob/living/carbon/human/update_body(update_icons, force_cache_update)
	. = ..()
	update_bodyplan()
	update_body_marking_emissives()

#undef BODYPLAN_REAR_NORTH_LAYER
#undef BODYPLAN_LAYER_BIAS

#undef BODYPLAN_POSITION_FRONT
#undef BODYPLAN_POSITION_REAR

#undef BODYPLAN_VISIBILITY_TOP
#undef BODYPLAN_VISIBILITY_BOTTOM
#undef BODYPLAN_VISIBILITY_REAR
