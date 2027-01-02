// Port of Rivermist's other/feather_tickling.dm, adapted to NTF's zones and
// item hands. The actor uses a held feather on the body zone they have
// targeted with their combat/zone selector.

/proc/nsfw_find_held_feather(mob/living/carbon/user)
	if(!user)
		return null
	var/obj/item/held = user.get_active_held_item()
	if(istype(held, /obj/item/feather))
		return held
	held = user.get_inactive_held_item()
	if(istype(held, /obj/item/feather))
		return held
	return null

/// NTF zones the feather can reach. Reference ears/neck/stomach are represented
/// by the nearest NTF zones (head and chest); eyes are not separately modelled.
/proc/nsfw_feather_zone_supported(zone)
	return zone in list(
		BODY_ZONE_HEAD,
		BODY_ZONE_PRECISE_MOUTH,
		BODY_ZONE_CHEST,
		BODY_ZONE_PRECISE_GROIN,
		BODY_ZONE_L_ARM,
		BODY_ZONE_R_ARM,
		BODY_ZONE_PRECISE_L_HAND,
		BODY_ZONE_PRECISE_R_HAND,
		BODY_ZONE_L_LEG,
		BODY_ZONE_R_LEG,
		BODY_ZONE_PRECISE_L_FOOT,
		BODY_ZONE_PRECISE_R_FOOT,
	)

/// Conservative limb/head clothing model for feather tickling. NTF clothing
/// does not expose general body-part coverage flags, so:
///   * visible/revealing under/suit pieces (CHEST|GROIN inventory flags, such as
///     the gear harness) do not cover arms/legs;
///   * ordinary uniforms/suits cover arms and legs;
///   * headgear covers the head, COVERMOUTH head/mask items cover mouth/head;
///   * gloves/shoes cover hands/feet.
/// This keeps clothing from being ignored on limbs/head without touching base
/// clothing or the existing genital/chest adapter exposure model.
/proc/nsfw_clothing_covers_limbs(obj/item/clothing/worn)
	if(!worn)
		return FALSE
	if(worn.inventory_flags & (CHEST|GROIN))
		return FALSE
	return TRUE

/proc/nsfw_zone_clothing_blocks(mob/living/carbon/user, mob/living/carbon/human/target, zone)
	if(!ishuman(target))
		return TRUE
	switch(zone)
		if(BODY_ZONE_HEAD)
			return !isnull(target.head) || (target.wear_mask && (target.wear_mask.inventory_flags & COVERMOUTH))
		if(BODY_ZONE_PRECISE_MOUTH)
			if(target.wear_mask && (target.wear_mask.inventory_flags & COVERMOUTH))
				return TRUE
			if(target.head && (target.head.inventory_flags & COVERMOUTH))
				return TRUE
			return FALSE
		if(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM)
			return nsfw_clothing_covers_limbs(target.w_uniform) || nsfw_clothing_covers_limbs(target.wear_suit)
		if(BODY_ZONE_PRECISE_L_HAND, BODY_ZONE_PRECISE_R_HAND)
			return !isnull(target.gloves)
		if(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)
			return nsfw_clothing_covers_limbs(target.w_uniform) || nsfw_clothing_covers_limbs(target.wear_suit)
		if(BODY_ZONE_PRECISE_L_FOOT, BODY_ZONE_PRECISE_R_FOOT)
			return !isnull(target.shoes)
	return FALSE

/datum/sex_action/feather_tickling/proc/zone_accessible(mob/living/carbon/user, mob/living/carbon/target, zone)
	if(!ishuman(target))
		return FALSE
	var/mob/living/carbon/human/human_target = target
	switch(zone)
		if(BODY_ZONE_CHEST)
			if(human_target.sexcon_has_breasts(TRUE))
				return TRUE
			// Flat/no-breast chests still work if no uniform or suit covers them.
			return !human_target.w_uniform && !human_target.wear_suit
		if(BODY_ZONE_PRECISE_GROIN)
			return nsfw_can_access_zone(user, human_target, NSFW_ZONE_GROIN)
	if(nsfw_zone_clothing_blocks(user, human_target, zone))
		return FALSE
	return TRUE

/datum/sex_action/feather_tickling/proc/area_name(mob/living/carbon/target, zone)
	switch(zone)
		if(BODY_ZONE_HEAD)
			return "jawline"
		if(BODY_ZONE_PRECISE_MOUTH)
			return "lips"
		if(BODY_ZONE_CHEST)
			if(ishuman(target))
				var/mob/living/carbon/human/human_target = target
				if(human_target.sexcon_has_breasts(FALSE))
					return "nipples on [target.p_their()] [sexcon_chest_description(target)]"
			return "chest"
		if(BODY_ZONE_PRECISE_GROIN)
			if(ishuman(target))
				var/mob/living/carbon/human/human_target = target
				if(human_target.testicles)
					return "balls and inner thighs"
				if(human_target.cock)
					return "cock and inner thighs"
				if(human_target.vagina)
					return "cunt and inner thighs"
			return "inner thighs"
		if(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM)
			return "armpit"
		if(BODY_ZONE_PRECISE_L_HAND, BODY_ZONE_PRECISE_R_HAND)
			return "palm"
		if(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)
			return "inner thigh"
		if(BODY_ZONE_PRECISE_L_FOOT, BODY_ZONE_PRECISE_R_FOOT)
			return "sole and toes"
	return "body"

/datum/sex_action/feather_tickling
	name = "Feather tickle"
	check_same_tile = FALSE
	do_time = 2.5 SECONDS
	stamina_cost = 0.2
	heal_sex = FALSE

/datum/sex_action/feather_tickling/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(!ishuman(user) || !ishuman(target))
		return FALSE
	if(!nsfw_find_held_feather(user))
		return FALSE
	var/zone = user.zone_selected
	if(!nsfw_feather_zone_supported(zone))
		return FALSE
	return zone_accessible(user, target, zone)

/datum/sex_action/feather_tickling/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(!ishuman(user) || !ishuman(target))
		return FALSE
	if(target.stat == DEAD)
		return FALSE
	if(!nsfw_find_held_feather(user))
		return FALSE
	var/zone = user.zone_selected
	if(!nsfw_feather_zone_supported(zone))
		return FALSE
	if(!zone_accessible(user, target, zone))
		return FALSE
	return ..()

/datum/sex_action/feather_tickling/on_start(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	var/obj/item/feather/feather = nsfw_find_held_feather(user)
	if(!feather)
		return
	var/zone = user.zone_selected
	user.visible_message(span_warning("[user] brings [feather] toward [target]'s [area_name(target, zone)]..."))

/datum/sex_action/feather_tickling/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	var/obj/item/feather/feather = nsfw_find_held_feather(user)
	if(!feather)
		if(user.sexcon)
			user.sexcon.try_stop_current_action()
		return
	var/zone = user.zone_selected
	if(!nsfw_feather_zone_supported(zone) || !zone_accessible(user, target, zone))
		if(user.sexcon)
			user.sexcon.try_stop_current_action()
		return

	var/action_text = "traces"
	var/arousal_amt = 0.5
	var/orgasm_amt = 0.1
	switch(zone)
		if(BODY_ZONE_PRECISE_GROIN)
			action_text = "teases"
			arousal_amt = 1.5
			orgasm_amt = 0.8
		if(BODY_ZONE_CHEST)
			action_text = "flutters across"
			arousal_amt = 1.1
			orgasm_amt = 0.5
		if(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_PRECISE_L_FOOT, BODY_ZONE_PRECISE_R_FOOT)
			action_text = "mercilessly tickles"
			arousal_amt = 0.8
			orgasm_amt = 0.2
		if(BODY_ZONE_HEAD, BODY_ZONE_PRECISE_MOUTH)
			action_text = "delicately brushes"
			arousal_amt = 0.7
			orgasm_amt = 0.2

	if(user.sexcon.do_message_signature("[type]"))
		user.visible_message(user.sexcon.spanify_force("[user] [action_text] [feather] over [target]'s [area_name(target, zone)]."))
	if(prob(35))
		target.adjust_jitter(5)
	user.sexcon.perform_sex_action(target, arousal_amt, 0, TRUE, orgasm_amt)
	target.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/feather_tickling/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	var/obj/item/feather/feather = nsfw_find_held_feather(user)
	user.visible_message(span_warning("[user] draws [feather || "the feather"] away from [target]."))

/datum/sex_action/feather_tickling/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(target.sexcon.finished_check())
		return TRUE
	return FALSE
