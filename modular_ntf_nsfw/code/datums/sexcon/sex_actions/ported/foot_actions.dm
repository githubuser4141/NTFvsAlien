// Foot-focused actions ported from Rivermist's other/foot_tail.dm.
// NTF already has penis footjob/riding actions ("Jerk them off with feet",
// "Use their feet to get off"); these cover the missing pussy variants and the
// shared foot-covering flavour.

/// Returns list("desc" = covering text, "mult" = arousal multiplier) for the
/// feet of [feet_owner]. Mirrors the reference's bare > stockings > shoes order.
/proc/sexcon_foot_covering_info(mob/living/feet_owner)
	if(!ishuman(feet_owner))
		return list("desc" = "bare", "mult" = 1)
	var/mob/living/carbon/human/human_owner = feet_owner
	if(human_owner.shoes)
		return list("desc" = "shod", "mult" = 0.5)
	if(human_owner.w_socks)
		return list("desc" = "stocking-clad", "mult" = 0.8)
	return list("desc" = "bare", "mult" = 1)

/datum/sex_action/footjob_vagina
	name = "Foot-rub pussy"
	check_same_tile = FALSE
	check_incapacitated = FALSE
	require_target_vagina = TRUE

/datum/sex_action/footjob_vagina/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!user.has_legs())
		return FALSE
	return TRUE

/datum/sex_action/footjob_vagina/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!user.has_legs())
		return FALSE
	return ..()

/datum/sex_action/footjob_vagina/on_start(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	var/list/covering = sexcon_foot_covering_info(user)
	user.visible_message(span_warning("[user] presses [user.p_their()] [covering["desc"]] feet against [target]'s pussy..."))

/datum/sex_action/footjob_vagina/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	var/list/covering = sexcon_foot_covering_info(user)
	var/mult = covering["mult"]
	if(user.sexcon.do_message_signature("[type]"))
		user.visible_message(user.sexcon.spanify_force("[user] [user.sexcon.get_generic_force_adjective()] rubs [target]'s pussy with [user.p_their()] [covering["desc"]] feet..."))
	playsound(user, 'modular_ntf_nsfw/sound/misc/mat/fingering.ogg', 30, TRUE, 5, ignore_walls = FALSE)

	user.sexcon.perform_sex_action(target, 2 * mult, 0, TRUE, 2 * mult)
	target.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/footjob_vagina/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	user.visible_message(span_warning("[user] takes [user.p_their()] feet off [target]'s pussy."))

/datum/sex_action/footjob_vagina/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(target.sexcon.finished_check())
		return TRUE
	return FALSE

/datum/sex_action/foot_grind_vagina
	name = "Foot-grind pussy"
	check_same_tile = FALSE
	check_incapacitated = FALSE
	require_target_vagina = TRUE

/datum/sex_action/foot_grind_vagina/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!user.has_legs())
		return FALSE
	return TRUE

/datum/sex_action/foot_grind_vagina/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!user.has_legs())
		return FALSE
	return ..()

/datum/sex_action/foot_grind_vagina/on_start(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	var/list/covering = sexcon_foot_covering_info(user)
	user.visible_message(span_warning("[user] settles [user.p_their()] [covering["desc"]] foot against [target]'s pussy..."))

/datum/sex_action/foot_grind_vagina/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	var/list/covering = sexcon_foot_covering_info(user)
	var/mult = covering["mult"]
	if(user.sexcon.do_message_signature("[type]"))
		user.visible_message(user.sexcon.spanify_force("[user] [user.sexcon.get_generic_force_adjective()] grinds [user.p_their()] [covering["desc"]] foot against [target]'s pussy..."))
	playsound(user, 'modular_ntf_nsfw/sound/misc/mat/fingering.ogg', 30, TRUE, 5, ignore_walls = FALSE)

	user.sexcon.perform_sex_action(target, 2.5 * mult, 1, TRUE, 2.5 * mult)
	target.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/foot_grind_vagina/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	user.visible_message(span_warning("[user] lifts [user.p_their()] foot away from [target]'s pussy."))

/datum/sex_action/foot_grind_vagina/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(target.sexcon.finished_check())
		return TRUE
	return FALSE

/datum/sex_action/use_their_feet_vagina
	name = "Ride feet"
	check_same_tile = FALSE
	check_incapacitated = FALSE
	require_user_vagina = TRUE

/datum/sex_action/use_their_feet_vagina/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!target.has_legs())
		return FALSE
	return TRUE

/datum/sex_action/use_their_feet_vagina/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!target.has_legs())
		return FALSE
	return ..()

/datum/sex_action/use_their_feet_vagina/on_start(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	var/list/covering = sexcon_foot_covering_info(target)
	user.visible_message(span_warning("[user] guides [target]'s [covering["desc"]] feet against [user.p_their()] pussy..."))

/datum/sex_action/use_their_feet_vagina/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	var/list/covering = sexcon_foot_covering_info(target)
	var/mult = covering["mult"]
	if(user.sexcon.do_message_signature("[type]"))
		user.visible_message(user.sexcon.spanify_force("[user] [user.sexcon.get_generic_force_adjective()] rubs [user.p_their()] pussy against [target]'s [covering["desc"]] feet..."))
	playsound(user, 'modular_ntf_nsfw/sound/misc/mat/fingering.ogg', 30, TRUE, 5, ignore_walls = FALSE)

	user.sexcon.perform_sex_action(user, 2 * mult, 0, TRUE, 2 * mult)
	user.sexcon.handle_passive_ejaculation(target)

/datum/sex_action/use_their_feet_vagina/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	user.visible_message(span_warning("[user] eases away from [target]'s feet."))

/datum/sex_action/use_their_feet_vagina/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.sexcon.finished_check())
		return TRUE
	return FALSE
