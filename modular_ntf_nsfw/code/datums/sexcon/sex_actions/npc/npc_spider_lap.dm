// Port of Rivermist's spider lap (modular_rmh/.../spider_honey.dm).
// NTF has no spider family mobs, so this is an NPC-only act available to the
// existing horny AI when its target has lappable fluid/wetness. The honey-nest
// production rule is omitted because NTF has no nest production system.

/datum/sex_action/npc/npc_spider_lap
	name = "Lap"
	do_time = 6 SECONDS
	stamina_cost = 0
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_user_slot = SEX_SCENE_SLOT_MOUTH
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_VAGINA
	/// NTF body-adapter slot currently being lapped, or null.
	var/lap_slot

/datum/sex_action/npc/npc_spider_lap/shows_on_menu(mob/living/user, mob/living/target)
	return FALSE

/datum/sex_action/npc/npc_spider_lap/can_perform(mob/living/user, mob/living/target)
	if(!..())
		return FALSE
	if(user == target)
		return FALSE
	if(!ishuman(target))
		return FALSE
	if(!nsfw_can_access_zone(user, target, NSFW_ZONE_GROIN))
		return FALSE
	lap_slot = pick_lap_slot(target)
	return !!lap_slot

/datum/sex_action/npc/npc_spider_lap/on_start(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	var/part = get_lap_part(target)
	show_npc_lines(user, target,
		span_warning("[user] puts its mouth to [target]'s [part] and starts to lap."),
		span_warning("[user] puts its mouth to my [part] and starts to lap."))
	playsound(target, 'modular_ntf_nsfw/sound/misc/mat/fingering.ogg', 20, TRUE, 5, ignore_walls = FALSE)

/datum/sex_action/npc/npc_spider_lap/on_perform(mob/living/user, mob/living/target)
	if(!user || !target || !user.sexcon || QDELETED(target))
		return
	if(!lap_slot || !get_lap_volume(target, lap_slot))
		lap_slot = pick_lap_slot(target)
	if(!lap_slot)
		user.sexcon.try_stop_current_action()
		return
	if(user.sexcon.do_message_signature("[type]"))
		var/part = get_lap_part(target)
		show_npc_lines(user, target,
			span_warning("[user] [user.sexcon.get_generic_force_adjective()] laps the wetness from [target]'s [part]."),
			span_warning("[user] [user.sexcon.get_generic_force_adjective()] laps the wetness from my [part]."))
	user.make_sucking_noise()
	lap_fluid(user, target, lap_slot)
	user.sexcon.perform_sex_action(target, 1.5, 0, TRUE, 1)
	if(target.sexcon)
		target.sexcon.handle_passive_ejaculation(user)
	user.sexcon.perform_sex_action(user, 0.5, 0, TRUE, 0.5)
	user.sexcon.handle_passive_ejaculation(target)

/datum/sex_action/npc/npc_spider_lap/on_finish(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	var/part = get_lap_part(target)
	show_npc_lines(user, target,
		span_warning("[user] lifts its mouth from [target]'s [part]."),
		span_warning("[user] lifts its mouth from my [part]."))
	lap_slot = null

/datum/sex_action/npc/npc_spider_lap/proc/get_lap_volume(mob/living/target, slot)
	if(!ishuman(target) || !slot)
		return 0
	var/mob/living/carbon/human/human_target = target
	var/datum/nsfw_body/body = human_target.get_nsfw_body()
	return body ? body.get_nsfw_fluid(slot) : 0

/// The target's wettest lappable slot, or null. Supports the body-adapter's
/// vagina, testicles (cum behind a cock) and anus fluid stores.
/datum/sex_action/npc/npc_spider_lap/proc/pick_lap_slot(mob/living/target)
	if(!ishuman(target))
		return null
	var/mob/living/carbon/human/human_target = target
	var/datum/nsfw_body/body = human_target.get_nsfw_body()
	if(!body)
		return null
	var/best_volume = 0
	var/best_slot = null
	for(var/slot in list(NSFW_SLOT_VAGINA, NSFW_SLOT_TESTICLES, NSFW_SLOT_ANUS))
		if(!body.has_nsfw_slot(slot))
			continue
		var/volume = body.get_nsfw_fluid(slot)
		if(volume > best_volume)
			best_volume = volume
			best_slot = slot
	return best_slot

/datum/sex_action/npc/npc_spider_lap/proc/get_lap_part(mob/living/target)
	switch(lap_slot)
		if(NSFW_SLOT_TESTICLES)
			return "cock"
		if(NSFW_SLOT_ANUS)
			return "ass"
	return "pussy"

/// Takes up to 2 fluid units from the chosen slot. Returns the amount taken.
/datum/sex_action/npc/npc_spider_lap/proc/lap_fluid(mob/living/user, mob/living/target, slot)
	if(!ishuman(target) || !slot)
		return 0
	var/mob/living/carbon/human/human_target = target
	var/datum/nsfw_body/body = human_target.get_nsfw_body()
	if(!body)
		return 0
	var/remaining = 2
	var/taken_total = 0
	for(var/reagent_type in body.get_nsfw_fluid_types(slot))
		if(remaining <= 0)
			break
		var/taken = body.remove_nsfw_fluid(slot, reagent_type, remaining)
		if(taken > 0)
			remaining -= taken
			taken_total += taken
	return taken_total

/// TRUE when [target] has any fluid the lap act can take.
/proc/nsfw_has_lappable_fluid(mob/living/target)
	if(!ishuman(target))
		return FALSE
	var/mob/living/carbon/human/human_target = target
	var/datum/nsfw_body/body = human_target.get_nsfw_body()
	if(!body)
		return FALSE
	for(var/slot in list(NSFW_SLOT_VAGINA, NSFW_SLOT_TESTICLES, NSFW_SLOT_ANUS))
		if(body.has_nsfw_slot(slot) && body.get_nsfw_fluid(slot) > 0)
			return TRUE
	return FALSE
