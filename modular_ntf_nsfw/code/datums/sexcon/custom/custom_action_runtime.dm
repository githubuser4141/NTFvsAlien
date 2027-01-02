// Runtime custom-action datum and controller resolver.
// Ported from Rivermist-Hollow-Vanderlin's /datum/sex_action/custom, adapted to
// NTF's old /datum/sex_action API and GLOB.sex_actions singleton model.
//
// Reference:
//   .rivermist-ref/code/datums/sex/custom_actions.dm
//   .rivermist-ref/code/datums/sex/sex_scene_controller_custom_actions.dm
//
// Runtime instances live only while a player is using them. The type itself is
// abstract, so build_sex_actions() (which skips abstract_type == type) never
// adds it to GLOB.sex_actions and it cannot collide with base/NTF action types.
// Controller custom refs use the form "custom:<id>"; /datum/sex_controller's
// resolve_action()/canonicalize_action_ref() resolve those against the acting
// user's saved actions, keeping GLOB.sex_actions untouched.

/datum/sex_action/nsfw_custom
	abstract_type = /datum/sex_action/nsfw_custom
	name = "Custom Action"
	menu_color = "purple"
	menu_priority = 70
	check_same_tile = FALSE
	check_proximity = TRUE
	require_grab = FALSE
	required_grab_state = GRAB_AGGRESSIVE
	heal_sex = TRUE
	continous = TRUE

	var/datum/nsfw_custom_action_data/custom_data = null
	var/custom_action_id = null
	var/template_id = null
	var/action_scope = NSFW_CUSTOM_SCOPE_PARTNER
	var/required_user_part = NSFW_CUSTOM_PART_NONE
	var/required_target_part = NSFW_CUSTOM_PART_NONE
	var/requires_free_hands = FALSE
	var/gags_user = FALSE
	var/gags_target = FALSE
	var/user_arousal = 0
	var/user_pain = 0
	var/user_orgasm = 0
	var/target_arousal = 0
	var/target_pain = 0
	var/target_orgasm = 0
	var/message_start = null
	var/message_tick = null
	var/message_finish = null
	var/message_climax_active = null
	var/message_climax_passive = null
	var/active_climax_location = null
	var/passive_climax_location = null
	var/sound_kind = "default"

/datum/sex_action/nsfw_custom/New(datum/nsfw_custom_action_data/source_data)
	. = ..()
	if(source_data)
		apply_custom_data(source_data)

/datum/sex_action/nsfw_custom/proc/apply_custom_data(datum/nsfw_custom_action_data/source_data)
	if(!source_data)
		return
	custom_data = source_data.copy()
	custom_data.normalize()
	custom_action_id = custom_data.id
	template_id = custom_data.template_id
	name = custom_data.name
	action_scope = custom_data.action_scope
	required_user_part = custom_data.required_user_part
	required_target_part = custom_data.required_target_part
	check_same_tile = custom_data.require_same_tile
	require_grab = custom_data.require_grab
	required_grab_state = GRAB_AGGRESSIVE
	requires_free_hands = custom_data.requires_free_hands
	gags_user = custom_data.gags_user
	gags_target = custom_data.gags_target
	do_time = max(1, round(custom_data.do_time_seconds * 10))
	stamina_cost = custom_data.stamina_cost
	user_arousal = custom_data.user_arousal
	user_pain = custom_data.user_pain
	user_orgasm = custom_data.user_orgasm
	target_arousal = custom_data.target_arousal
	target_pain = custom_data.target_pain
	target_orgasm = custom_data.target_orgasm
	message_start = custom_data.message_start
	message_tick = custom_data.message_tick
	message_finish = custom_data.message_finish
	message_climax_active = custom_data.message_climax_active
	message_climax_passive = custom_data.message_climax_passive
	active_climax_location = custom_data.active_climax_location
	passive_climax_location = custom_data.passive_climax_location
	sound_kind = custom_data.sound_kind
	heal_sex = (action_scope == NSFW_CUSTOM_SCOPE_PARTNER)
	// Also set the metadata var used by kink feedback's should-trigger check.
	scene_interaction = get_scene_interaction()

/// Builds a fresh runtime copy; mirrors the reference instance factory.
/datum/sex_action/nsfw_custom/proc/build_runtime_instance()
	if(custom_data)
		return new /datum/sex_action/nsfw_custom(custom_data)
	return new /datum/sex_action/nsfw_custom

/datum/sex_action/nsfw_custom/proc/get_menu_action_key()
	if(length(custom_action_id))
		return nsfw_custom_make_ref(custom_action_id)
	return null

// --- Scope and part checks -----------------------------------------------------------------------

/datum/sex_action/nsfw_custom/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(action_scope == NSFW_CUSTOM_SCOPE_SELF)
		return user == target
	return user != target

/datum/sex_action/nsfw_custom/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(!user || !target)
		return FALSE
	if(action_scope == NSFW_CUSTOM_SCOPE_SELF)
		if(user != target)
			return FALSE
	else if(user == target)
		return FALSE
	if(user.stat == DEAD || target.stat == DEAD)
		return FALSE
	return can_use_custom_parts(user, target)

/datum/sex_action/nsfw_custom/meets_anatomy_requirements(mob/living/carbon/user, mob/living/carbon/target)
	return can_use_custom_parts(user, target)

/datum/sex_action/nsfw_custom/is_unavailable_due_to_parts(mob/living/carbon/user, mob/living/carbon/target)
	return !can_use_custom_parts(user, target)

/datum/sex_action/nsfw_custom/proc/can_use_custom_parts(mob/living/carbon/user, mob/living/carbon/target)
	if(!user || !target)
		return FALSE
	var/datum/sex_controller/ignore_controller = user.sexcon
	if(!can_use_custom_part(user, target, required_user_part, TRUE, ignore_controller))
		return FALSE
	if(!can_use_custom_part(target, user, required_target_part, FALSE, ignore_controller))
		return FALSE
	if(requires_free_hands && !owner_has_free_hand(user))
		return FALSE
	return TRUE

/datum/sex_action/nsfw_custom/proc/can_use_custom_part(mob/living/owner, mob/living/counterpart, part, acting_side, datum/sex_controller/ignore_controller = null)
	if(!owner || owner.stat == DEAD)
		return FALSE
	part = nsfw_custom_sanitize_part(part)
	switch(part)
		if(NSFW_CUSTOM_PART_NONE)
			return TRUE
		if(NSFW_CUSTOM_PART_MOUTH)
			// The module mouth-lock layer occupies/gags mouths; ignore gags
			// raised by the action's own controller so its loop keeps running.
			return owner.nsfw_mouth_is_free(counterpart, FALSE, ignore_controller)
		if(NSFW_CUSTOM_PART_PENIS)
			return owner.sexcon_has_penis(TRUE)
		if(NSFW_CUSTOM_PART_VAGINA)
			return owner.sexcon_has_vagina(TRUE)
		if(NSFW_CUSTOM_PART_ANUS)
			// Module anus model: auto follows the butt, but the anus can be
			// exposed/hidden independently via the cycle verb.
			return owner.sexcon_has_anus(TRUE)
		if(NSFW_CUSTOM_PART_BREASTS)
			return owner.sexcon_has_breasts(TRUE)
		if(NSFW_CUSTOM_PART_TESTICLES)
			return owner.sexcon_has_testicles(TRUE)
		if(NSFW_CUSTOM_PART_HANDS)
			if(acting_side)
				return owner_has_free_hand(owner)
			return TRUE
		if(NSFW_CUSTOM_PART_FEET, NSFW_CUSTOM_PART_THIGHS, NSFW_CUSTOM_PART_BODY)
			return TRUE
		if(NSFW_CUSTOM_PART_ANY_GENITALS)
			if(can_use_custom_part(owner, counterpart, NSFW_CUSTOM_PART_PENIS, acting_side, ignore_controller))
				return TRUE
			if(can_use_custom_part(owner, counterpart, NSFW_CUSTOM_PART_VAGINA, acting_side, ignore_controller))
				return TRUE
			if(can_use_custom_part(owner, counterpart, NSFW_CUSTOM_PART_ANUS, acting_side, ignore_controller))
				return TRUE
			if(can_use_custom_part(owner, counterpart, NSFW_CUSTOM_PART_TESTICLES, acting_side, ignore_controller))
				return TRUE
			return FALSE
	return FALSE

/// NTF-adapted hand check: at least one empty, non-abstract hand and no cuffs.
/datum/sex_action/nsfw_custom/proc/owner_has_free_hand(mob/living/owner)
	if(!owner || owner.stat == DEAD)
		return FALSE
	if(!iscarbon(owner))
		return FALSE
	var/mob/living/carbon/carbon_owner = owner
	if(carbon_owner.handcuffed)
		return FALSE
	if(!carbon_owner.l_hand || (carbon_owner.l_hand.item_flags & ITEM_ABSTRACT))
		return TRUE
	if(!carbon_owner.r_hand || (carbon_owner.r_hand.item_flags & ITEM_ABSTRACT))
		return TRUE
	return FALSE

// --- Messages and feedback -----------------------------------------------------------------------

/datum/sex_action/nsfw_custom/proc/get_custom_message(template, mob/living/user, mob/living/target, fallback)
	var/message = template
	if(isnull(message) || !length("[message]"))
		message = fallback
	if(isnull(message) || !length("[message]"))
		message = "{user} acts."
	var/mob/living/message_user = user || target
	var/mob/living/message_target = target || user
	if(!message_user)
		return "Someone acts."
	var/rendered = html_encode("[message]")
	rendered = replacetext(rendered, "{name}", html_encode(name))
	rendered = replacetext(rendered, "{user}", html_encode("[message_user]"))
	rendered = replacetext(rendered, "{target}", html_encode("[message_target]"))
	rendered = replacetext(rendered, "{user_name}", html_encode(message_user.name))
	rendered = replacetext(rendered, "{target_name}", html_encode(message_target.name))
	rendered = replacetext(rendered, "{user_their}", html_encode(message_user.p_their()))
	rendered = replacetext(rendered, "{target_their}", html_encode(message_target.p_their()))
	rendered = replacetext(rendered, "{user_them}", html_encode(message_user.p_them()))
	rendered = replacetext(rendered, "{target_them}", html_encode(message_target.p_them()))
	rendered = replacetext(rendered, "{user_theirs}", html_encode(message_user.p_their()))
	rendered = replacetext(rendered, "{target_theirs}", html_encode(message_target.p_their()))
	rendered = replacetext(rendered, "{user_part}", html_encode(lowertext(nsfw_custom_get_part_label(required_user_part))))
	rendered = replacetext(rendered, "{target_part}", html_encode(lowertext(nsfw_custom_get_part_label(required_target_part))))
	rendered = replacetext(rendered, "{force}", html_encode(get_custom_force_word(message_user)))
	rendered = replacetext(rendered, "{speed}", html_encode(get_custom_speed_word(message_user)))
	return rendered

/datum/sex_action/nsfw_custom/proc/get_custom_force_word(mob/living/owner)
	var/applied_force = owner?.sexcon?.force || SEX_FORCE_MID
	switch(applied_force)
		if(SEX_FORCE_LOW)
			return "gentle"
		if(SEX_FORCE_MID)
			return "firm"
		if(SEX_FORCE_HIGH)
			return "rough"
		if(SEX_FORCE_EXTREME)
			return "brutal"
	return "firm"

/datum/sex_action/nsfw_custom/proc/get_custom_speed_word(mob/living/owner)
	var/applied_speed = owner?.sexcon?.speed || SEX_SPEED_MID
	switch(applied_speed)
		if(SEX_SPEED_LOW)
			return "slow"
		if(SEX_SPEED_MID)
			return "steady"
		if(SEX_SPEED_HIGH)
			return "quick"
		if(SEX_SPEED_EXTREME)
			return "relentless"
	return "steady"

/datum/sex_action/nsfw_custom/proc/get_custom_mouth_owner(mob/living/user, mob/living/target)
	if(required_user_part != NSFW_CUSTOM_PART_MOUTH && required_target_part == NSFW_CUSTOM_PART_MOUTH)
		return target
	return user

/datum/sex_action/nsfw_custom/proc/get_default_sound_kind()
	switch(required_user_part)
		if(NSFW_CUSTOM_PART_MOUTH)
			return "suck"
		if(NSFW_CUSTOM_PART_HANDS)
			return "rub"
		if(NSFW_CUSTOM_PART_PENIS)
			return "clap"
		if(NSFW_CUSTOM_PART_BREASTS)
			return "breasts"
		if(NSFW_CUSTOM_PART_FEET, NSFW_CUSTOM_PART_THIGHS)
			return "rub"
		if(NSFW_CUSTOM_PART_VAGINA, NSFW_CUSTOM_PART_ANUS, NSFW_CUSTOM_PART_ANY_GENITALS)
			return "grind"
		if(NSFW_CUSTOM_PART_TESTICLES)
			return "grind"
		if(NSFW_CUSTOM_PART_BODY)
			return "rub"
	return "none"

/// Plays one existing module/base clip for this tick. Unknown kinds are resolved
/// to "default"/"none" by the sanitizer; no client-provided asset path is used.
/datum/sex_action/nsfw_custom/proc/play_custom_sound(mob/living/user, mob/living/target)
	if(!target)
		target = user
	if(!target)
		return
	var/kind = nsfw_custom_sanitize_sound_kind(sound_kind)
	if(kind == "default")
		kind = get_default_sound_kind()
	if(kind == "none")
		return
	var/mob/living/mouth_owner = get_custom_mouth_owner(user, target)
	switch(kind)
		if("suck", "slurp", "lick")
			mouth_owner?.make_sucking_noise()
		if("kiss")
			sexcon_play_sound(target, pick(list('sound/effects/rustle1.ogg', 'sound/effects/rustle2.ogg')), 25)
		if("gag")
			// Safe flavour only: a muffled mouth noise, no oxyloss or damage.
			mouth_owner?.make_sucking_noise()
		if("slap")
			sexcon_play_sound(target, sexcon_get_slap_sound("spank", user?.sexcon?.force || SEX_FORCE_MID), 50)
		if("clap")
			sexcon_play_sound(target, sexcon_get_slap_sound("clap", user?.sexcon?.force || SEX_FORCE_MID), 40)
		if("rub", "grind")
			sexcon_play_sound(target, sexcon_get_rub_sound("finger"), 30)
		if("breasts")
			var/mob/living/breast_owner = (required_user_part == NSFW_CUSTOM_PART_BREASTS && required_target_part != NSFW_CUSTOM_PART_BREASTS) ? user : target
			sexcon_play_sound(breast_owner || target, sexcon_get_rub_sound("skin"), 25)
		if("insert")
			sexcon_play_sound(target, pick(list('modular_ntf_nsfw/sound/misc/mat/insert (1).ogg', 'modular_ntf_nsfw/sound/misc/mat/insert (2).ogg')), 40)

/datum/sex_action/nsfw_custom/proc/play_custom_feedback(mob/living/user, mob/living/target)
	play_custom_sound(user, target)
	if(!target || user == target)
		return
	if((required_user_part in list(NSFW_CUSTOM_PART_PENIS, NSFW_CUSTOM_PART_THIGHS, NSFW_CUSTOM_PART_BODY)) || (required_target_part in list(NSFW_CUSTOM_PART_MOUTH, NSFW_CUSTOM_PART_VAGINA, NSFW_CUSTOM_PART_ANUS, NSFW_CUSTOM_PART_ANY_GENITALS)))
		do_thrust_animate(user, target)

// --- Climax presentation and fluid routing --------------------------------------------------------

/// Mirrors the reference custom action climax contract: a custom active/passive
/// message and one of SELF/ONTO/INTO/ORAL decide where the climax goes. NTF's
/// generic ejaculate() only knows "make a mess" / "cum into", so this wires the
/// custom message + location into the same drain/after_ejaculation bookkeeping.
/datum/sex_controller/proc/nsfw_would_passively_ejaculate()
	if(just_ejaculated())
		return FALSE
	if(arousal < PASSIVE_EJAC_THRESHOLD && !check_orgasm_climax())
		return FALSE
	return can_ejaculate()

/datum/sex_action/nsfw_custom/proc/build_default_custom_climax_message(mob/living/climaxer, mob/living/partner, location)
	var/mob/living/other = (partner && partner != climaxer) ? partner : null
	switch(location)
		if(NSFW_CUSTOM_CLIMAX_LOCATION_INTO)
			return other ? "[climaxer] empties inside [other]!" : "[climaxer] finishes!"
		if(NSFW_CUSTOM_CLIMAX_LOCATION_ORAL)
			return other ? "[climaxer] spills into [other]'s mouth!" : "[climaxer] finishes!"
		if(NSFW_CUSTOM_CLIMAX_LOCATION_ONTO)
			return other ? "[climaxer] spills all over [other]!" : "[climaxer] makes a mess!"
		if(NSFW_CUSTOM_CLIMAX_LOCATION_SELF)
			return "[climaxer] makes a mess!"
	return "[climaxer] climaxes!"

/// Shows the resolved custom climax message and routes fluids/drain/aftermath.
/datum/sex_action/nsfw_custom/proc/handle_custom_climax(mob/living/climaxer, mob/living/partner, must_flip, mob/living/actor, mob/living/recipient)
	if(!climaxer || !climaxer.sexcon)
		return FALSE
	var/location = must_flip ? passive_climax_location : active_climax_location
	var/message = must_flip ? message_climax_passive : message_climax_active
	location = nsfw_custom_sanitize_climax_location(location)
	if(!location)
		location = NSFW_CUSTOM_CLIMAX_LOCATION_ONTO
	var/rendered
	if(!isnull(message) && length("[message]"))
		rendered = get_custom_message(message, actor || climaxer, recipient || partner, null)
	if(!length(rendered) || rendered == "Someone acts.")
		rendered = build_default_custom_climax_message(climaxer, partner, location)
	climaxer.visible_message(span_lovebold(rendered))
	route_custom_climax(climaxer, partner, location)
	return TRUE

/datum/sex_action/nsfw_custom/proc/route_custom_climax(mob/living/climaxer, mob/living/partner, location)
	if(!climaxer || !climaxer.sexcon)
		return
	var/datum/sex_controller/climax_controller = climaxer.sexcon
	switch(location)
		if(NSFW_CUSTOM_CLIMAX_LOCATION_INTO)
			climax_controller.cum_into(FALSE, partner)
			return
		if(NSFW_CUSTOM_CLIMAX_LOCATION_ORAL)
			climax_controller.cum_into(TRUE, partner)
			return
	// ONTO and SELF have already shown the custom line, so mimic ejaculate()
	// without its generic "[user] makes a mess!" message.
	var/turf/drop_turf = get_turf(climaxer)
	if(location == NSFW_CUSTOM_CLIMAX_LOCATION_ONTO && partner)
		drop_turf = get_turf(partner) || drop_turf
		if(partner.reagents)
			if(climax_controller.can_use_testicles())
				partner.reagents.add_reagent(/datum/reagent/consumable/nutriment/cum, 10)
			else
				partner.reagents.add_reagent(/datum/reagent/consumable/nutriment/cum/girl, 10)
	climax_controller.handle_ejaculation_drain(partner)
	if(partner)
		SEND_SIGNAL(climaxer, COMSIG_CAME_INTO_BY, partner)
	if(drop_turf)
		playsound(drop_turf, 'modular_ntf_nsfw/sound/misc/mat/endout.ogg', 50, TRUE, 7, ignore_walls = FALSE)
		if(!isrobot(climaxer))
			if(climaxer.gender == MALE)
				new /obj/effect/decal/cleanable/blood/splatter/cum(drop_turf)
			else
				new /obj/effect/decal/cleanable/blood/splatter/girlcum(drop_turf)
		else
			new /obj/effect/decal/cleanable/blood/splatter/robotcum(drop_turf)
	climax_controller.after_ejaculation()

// --- Action callbacks ----------------------------------------------------------------------------

/datum/sex_action/nsfw_custom/on_start(mob/living/carbon/user, mob/living/carbon/target)
	if(!user)
		return FALSE
	user.visible_message(span_warning(get_custom_message(message_start, user, target, "{user} starts {name}.")))
	return TRUE

/datum/sex_action/nsfw_custom/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(!user || !target)
		return
	if(user.sexcon?.do_message_signature("[type]:[custom_action_id]"))
		user.visible_message(user.sexcon.spanify_force(get_custom_message(message_tick, user, target, "{user} keeps {name} going.")))
	play_custom_feedback(user, target)

	if(stamina_cost > 0 && user.stat != DEAD)
		// Unlike the legacy action singletons, custom actions expose a per-action
		// stamina cost; apply it once per cycle on the acting user.
		user.adjustStaminaLoss(stamina_cost)

	// Partner/solo effects mirror the reference: target-side values are applied
	// to the target (for solo actions that is the actor), user-side values to the
	// actor. A zero orgasm value explicitly suppresses orgasm progress for that
	// side, matching the reference custom-action contract.
	if((target_arousal || target_pain || target_orgasm) && target.sexcon)
		user.sexcon.perform_sex_action(target, target_arousal, target_pain, FALSE, target_orgasm)
		if(target != user)
			if(target.sexcon.nsfw_would_passively_ejaculate())
				handle_custom_climax(target, user, TRUE, user, target)
			else
				target.sexcon.handle_passive_ejaculation(user)
	if((user_arousal || user_pain || user_orgasm) && user.sexcon)
		user.sexcon.perform_sex_action(user, user_arousal, user_pain, TRUE, user_orgasm)
		if(user.sexcon.nsfw_would_passively_ejaculate())
			handle_custom_climax(user, target, FALSE, user, target)
		else
			user.sexcon.handle_passive_ejaculation(target)

/datum/sex_action/nsfw_custom/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	if(!user)
		return
	user.visible_message(span_warning(get_custom_message(message_finish, user, target, "{user} stops {name}.")))

/datum/sex_action/nsfw_custom/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user?.sexcon?.finished_check())
		return TRUE
	if(target && target != user && target.sexcon?.finished_check())
		return TRUE
	return FALSE

// --- Optional scene role metadata (trivial mapping; patterns still work) ------------------------

/datum/sex_action/nsfw_custom/proc/resolve_scene_slot(mob/living/owner, part)
	part = nsfw_custom_sanitize_part(part)
	switch(part)
		if(NSFW_CUSTOM_PART_MOUTH)
			return SEX_SCENE_SLOT_MOUTH
		if(NSFW_CUSTOM_PART_PENIS)
			return SEX_SCENE_SLOT_PENIS
		if(NSFW_CUSTOM_PART_VAGINA)
			return SEX_SCENE_SLOT_VAGINA
		if(NSFW_CUSTOM_PART_ANUS)
			return SEX_SCENE_SLOT_ANUS
		if(NSFW_CUSTOM_PART_BREASTS)
			return SEX_SCENE_SLOT_BREASTS
		if(NSFW_CUSTOM_PART_TESTICLES)
			return SEX_SCENE_SLOT_TESTICLES
		if(NSFW_CUSTOM_PART_ANY_GENITALS)
			if(!owner)
				return null
			if(owner.sexcon_has_vagina(FALSE))
				return SEX_SCENE_SLOT_VAGINA
			if(owner.sexcon_has_penis(FALSE))
				return SEX_SCENE_SLOT_PENIS
			if(owner.sexcon_has_testicles(FALSE))
				return SEX_SCENE_SLOT_TESTICLES
			if(owner.sexcon_has_ass(FALSE))
				return SEX_SCENE_SLOT_ANUS
	return null

/datum/sex_action/nsfw_custom/get_scene_interaction()
	var/user_part = required_user_part
	var/target_part = required_target_part
	var/list/genitals = list(NSFW_CUSTOM_PART_PENIS, NSFW_CUSTOM_PART_VAGINA, NSFW_CUSTOM_PART_ANUS, NSFW_CUSTOM_PART_TESTICLES, NSFW_CUSTOM_PART_ANY_GENITALS)
	var/list/holes = list(NSFW_CUSTOM_PART_VAGINA, NSFW_CUSTOM_PART_ANUS, NSFW_CUSTOM_PART_ANY_GENITALS)
	if((user_part == NSFW_CUSTOM_PART_MOUTH && target_part in genitals) || (target_part == NSFW_CUSTOM_PART_MOUTH && user_part in genitals))
		return SEX_SCENE_INTERACTION_ORAL
	if((user_part == NSFW_CUSTOM_PART_PENIS && target_part in holes) || (target_part == NSFW_CUSTOM_PART_PENIS && user_part in holes))
		return SEX_SCENE_INTERACTION_PENETRATION
	return null

/datum/sex_action/nsfw_custom/get_scene_user_role()
	var/interaction = get_scene_interaction()
	if(interaction == SEX_SCENE_INTERACTION_ORAL)
		return required_user_part == NSFW_CUSTOM_PART_MOUTH ? SEX_SCENE_ROLE_GIVER : SEX_SCENE_ROLE_RECEIVER
	if(interaction == SEX_SCENE_INTERACTION_PENETRATION)
		return required_user_part == NSFW_CUSTOM_PART_PENIS ? SEX_SCENE_ROLE_GIVER : SEX_SCENE_ROLE_RECEIVER
	return null

/datum/sex_action/nsfw_custom/get_scene_user_slot()
	return resolve_scene_slot(null, required_user_part)

/datum/sex_action/nsfw_custom/get_scene_target_role()
	var/interaction = get_scene_interaction()
	if(interaction == SEX_SCENE_INTERACTION_ORAL)
		return required_target_part == NSFW_CUSTOM_PART_MOUTH ? SEX_SCENE_ROLE_GIVER : SEX_SCENE_ROLE_RECEIVER
	if(interaction == SEX_SCENE_INTERACTION_PENETRATION)
		return required_target_part == NSFW_CUSTOM_PART_PENIS ? SEX_SCENE_ROLE_GIVER : SEX_SCENE_ROLE_RECEIVER
	return null

/datum/sex_action/nsfw_custom/get_scene_target_slot()
	return resolve_scene_slot(null, required_target_part)

/datum/sex_action/nsfw_custom/build_scene_roles_for(mob/living/user, mob/living/target, datum/sex_scene_action/runtime_action = null)
	var/list/roles = list()
	if(!user || !target || user == target)
		return roles
	var/interaction = get_scene_interaction()
	if(!interaction)
		return roles
	var/user_slot = resolve_scene_slot(user, required_user_part)
	var/target_slot = resolve_scene_slot(target, required_target_part)
	if(!user_slot || !target_slot)
		return roles
	var/user_role
	var/target_role
	if(interaction == SEX_SCENE_INTERACTION_ORAL)
		if(user_slot == SEX_SCENE_SLOT_MOUTH && target_slot != SEX_SCENE_SLOT_MOUTH)
			user_role = SEX_SCENE_ROLE_GIVER
			target_role = SEX_SCENE_ROLE_RECEIVER
		else if(target_slot == SEX_SCENE_SLOT_MOUTH && user_slot != SEX_SCENE_SLOT_MOUTH)
			user_role = SEX_SCENE_ROLE_RECEIVER
			target_role = SEX_SCENE_ROLE_GIVER
		else
			return roles
	else if(interaction == SEX_SCENE_INTERACTION_PENETRATION)
		if(user_slot == SEX_SCENE_SLOT_PENIS && target_slot != SEX_SCENE_SLOT_PENIS)
			user_role = SEX_SCENE_ROLE_GIVER
			target_role = SEX_SCENE_ROLE_RECEIVER
		else if(target_slot == SEX_SCENE_SLOT_PENIS && user_slot != SEX_SCENE_SLOT_PENIS)
			user_role = SEX_SCENE_ROLE_RECEIVER
			target_role = SEX_SCENE_ROLE_GIVER
		else
			return roles
	roles += new /datum/sex_scene_role(runtime_action, user, target, interaction, user_role, user_slot)
	roles += new /datum/sex_scene_role(runtime_action, target, user, interaction, target_role, target_slot)
	return roles

// --- Controller resolver and menu helpers --------------------------------------------------------

/datum/sex_controller
	/// Cached runtime custom action for the currently running "custom:<id>" ref.
	var/datum/sex_action/nsfw_custom/custom_runtime_action = null

/// Preferences datum that owns this actor's custom actions. Prefers the live
/// client, then the source prefs used by the ERP cache (SSD/mind/owner lookup).
/datum/sex_controller/proc/get_custom_action_source_prefs()
	if(user?.client?.prefs)
		return user.client.prefs
	if(istype(user, /mob/living))
		var/mob/living/living_user = user
		var/datum/preferences/prefs = living_user.get_erp_preference_source_prefs()
		if(prefs)
			return prefs
	return null

/// Saved custom actions visible to this actor. Falls back to the mob's cached
/// ERP preference list (the same copy used by get_erp_pref) so clientless test
/// humans and SSD bodies still resolve their own saved actions.
/datum/sex_controller/proc/get_saved_custom_action_data()
	var/datum/preferences/prefs = get_custom_action_source_prefs()
	if(prefs)
		return prefs.get_saved_custom_action_data()
	if(istype(user, /mob/living))
		var/mob/living/living_user = user
		living_user.refresh_erp_preference_cache()
		if(islist(living_user.cached_erp_preferences))
			return nsfw_custom_import_storage(living_user.cached_erp_preferences["custom_actions"])
	return list()

/// Canonicalizes an action ref for try_start_action()/current_action. Custom
/// refs become "custom:<id>"; base actions stay typepaths. Returns null for
/// unknown or abstract types.
/datum/sex_controller/proc/canonicalize_action_ref(action_ref)
	if(!action_ref)
		return null
	if(istype(action_ref, /datum/sex_action))
		var/datum/sex_action/action = action_ref
		if(istype(action, /datum/sex_action/nsfw_custom))
			var/datum/sex_action/nsfw_custom/custom_action = action
			if(length(custom_action.custom_action_id))
				return nsfw_custom_make_ref(custom_action.custom_action_id)
			return null
		if(action.type in GLOB.sex_actions)
			return action.type
		return null
	if(ispath(action_ref, /datum/sex_action))
		return GLOB.sex_actions[action_ref] ? action_ref : null
	if(!istext(action_ref))
		return null
	var/ref_text = trim(action_ref)
	if(!length(ref_text))
		return null
	if(nsfw_custom_is_action_ref(ref_text))
		var/custom_id = nsfw_custom_extract_id(ref_text)
		var/list/saved = get_saved_custom_action_data()
		var/resolved_id = nsfw_custom_resolve_id(custom_id, saved)
		return resolved_id ? nsfw_custom_make_ref(resolved_id) : null
	if(findtext(ref_text, "/datum/") == 1)
		var/action_path = text2path(ref_text)
		if(ispath(action_path, /datum/sex_action) && GLOB.sex_actions[action_path])
			return action_path
		return null
	// Convenience: accept a bare saved custom action id.
	var/list/saved_raw = get_saved_custom_action_data()
	var/resolved_raw_id = nsfw_custom_resolve_id(ref_text, saved_raw)
	if(resolved_raw_id)
		return nsfw_custom_make_ref(resolved_raw_id)
	return null

/// Resolves any action ref (typepath, typepath string, runtime datum, raw saved
/// id, or "custom:<id>") to the action datum to use. For the currently running
/// custom action this returns the cached runtime instance, so on_finish() and
/// the action loop keep working even if the player edits/deletes it mid-action.
/datum/sex_controller/proc/resolve_action(action_ref)
	if(!action_ref)
		return null
	if(istype(action_ref, /datum/sex_action))
		return action_ref
	if(ispath(action_ref, /datum/sex_action))
		return GLOB.sex_actions[action_ref]
	if(!istext(action_ref))
		return null
	var/ref_text = trim(action_ref)
	if(!length(ref_text))
		return null
	if(nsfw_custom_is_action_ref(ref_text))
		var/custom_id = nsfw_custom_extract_id(ref_text)
		if(custom_runtime_action && custom_runtime_action.custom_action_id == custom_id)
			return custom_runtime_action
		var/list/saved = get_saved_custom_action_data()
		var/resolved_id = nsfw_custom_resolve_id(custom_id, saved)
		var/datum/nsfw_custom_action_data/action_data = saved[resolved_id]
		if(!action_data)
			return null
		return new /datum/sex_action/nsfw_custom(action_data)
	if(findtext(ref_text, "/datum/") == 1)
		var/action_path = text2path(ref_text)
		if(ispath(action_path, /datum/sex_action))
			return GLOB.sex_actions[action_path]
		return null
	// Convenience: accept a bare saved custom action id.
	var/list/saved_raw = get_saved_custom_action_data()
	var/resolved_raw_id = nsfw_custom_resolve_id(ref_text, saved_raw)
	if(resolved_raw_id)
		if(custom_runtime_action && custom_runtime_action.custom_action_id == resolved_raw_id)
			return custom_runtime_action
		return new /datum/sex_action/nsfw_custom(saved_raw[resolved_raw_id])
	return null
