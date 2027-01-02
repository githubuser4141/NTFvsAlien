// Bellyriding actions adapted from Rivermist's
// code/datums/sex/actions/bellyriding.dm.
//
// Reference:
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\bellyriding.dm
//
// NTF adaptations:
//   * The reference hides these from the menu because it has a dedicated
//     bellyriding tab; NTF has no such tab, so they are listed only while the
//     user is the harness wearer with [target] currently strapped in.
//   * Organs are NTF's sexcon_has_penis/vagina/ass helpers. Like the reference,
//     the hardness checks are presence-only (a harness wearer in an outer suit
//     still counts); the harness itself exposes the relevant anatomy.
//   * The reference's handle_climax_message() hook does not exist in NTF's old
//     action API. Climaxes are handled inline: penetration climaxes fill the
//     victim through cum_into(), while "onto" climaxes use a local helper that
//     keeps NTF's decal/stat/afterglow bookkeeping but uses the real turf.
//   * Auto ticks call on_perform() directly (see bellyriding_component.dm) and
//     work with no current_action; manual runs go through the normal
//     controller loop. Both paths use the same callbacks here.
//   * No taur, lower_passenger, organ slots, reference sounds or shield redirect.
//
// Scene metadata is set for the two penetration acts (anal/vaginal) so scene
// patterns can recognize them; grind/frot are left without a scene interaction.

/datum/sex_action/bellyriding
	abstract_type = /datum/sex_action/bellyriding
	name = "Bellyriding"
	check_same_tile = FALSE
	// The victim is buckled to the wearer and moves with them; the harness link
	// in can_perform() is the authoritative proximity check.
	check_proximity = FALSE
	check_incapacitated = FALSE
	stamina_cost = 0.3
	do_time = 3 SECONDS
	menu_priority = 45

	// Reference checks organ presence for both parties; NTF's harness exposes
	// the relevant parts, so only presence is required here.
	require_user_penis = TRUE
	require_user_penis_exposed = FALSE

	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_user_slot = SEX_SCENE_SLOT_PENIS
	scene_user_zone_mask = SEX_UI_ZONE_GENITALS
	scene_target_zone_mask = SEX_UI_ZONE_GENITALS

/// TRUE when [user] is the harness wearer and [target] is currently strapped to
/// them. The victim driving the wearer (reference allowed both directions) is
/// deliberately not supported: the harness wearer is always the actor.
/datum/sex_action/bellyriding/proc/has_harness_link(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(!ishuman(user) || !ishuman(target))
		return FALSE
	var/datum/component/bellyriding/comp = user.GetComponent(/datum/component/bellyriding)
	if(!comp || comp.current_victim != target)
		return FALSE
	return target.buckled == user

/datum/sex_action/bellyriding/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return has_harness_link(user, target)

/datum/sex_action/bellyriding/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!ishuman(user) || !ishuman(target))
		return FALSE
	if(user.stat != CONSCIOUS || target.stat == DEAD)
		return FALSE
	if(!has_harness_link(user, target))
		return FALSE
	if(!meets_anatomy_requirements(user, target))
		return FALSE
	return TRUE

/datum/sex_action/bellyriding/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user?.sexcon?.finished_check())
		return TRUE
	return FALSE

/// Resolves an "onto" climax that is not a penetration fill. Mirrors NTF's
/// ejaculate() bookkeeping without its generic line, placing the decal on the
/// real turf and running after_ejaculation() once.
/datum/sex_action/bellyriding/proc/do_onto_climax(mob/living/climaxer, mob/living/partner, message)
	if(!climaxer?.sexcon)
		return FALSE
	if(message)
		climaxer.visible_message(span_lovebold(message))
	climaxer.sexcon.handle_ejaculation_drain(partner)
	var/turf/climax_turf = get_turf(climaxer)
	if(climax_turf)
		playsound(climax_turf, 'modular_ntf_nsfw/sound/misc/mat/endout.ogg', 50, TRUE, 7, ignore_walls = FALSE)
		if(!isrobot(climaxer))
			if(climaxer.gender == MALE)
				new /obj/effect/decal/cleanable/blood/splatter/cum(climax_turf)
			else
				new /obj/effect/decal/cleanable/blood/splatter/girlcum(climax_turf)
		else
			new /obj/effect/decal/cleanable/blood/splatter/robotcum(climax_turf)
	climaxer.sexcon.after_ejaculation()
	return TRUE

// --- Bellyriding Grind (groin rub) --------------------------------------------------------------

/datum/sex_action/bellyriding/groin_rub
	name = "Bellyriding Grind"

/datum/sex_action/bellyriding/groin_rub/on_start(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	user.visible_message(span_warning("[user] presses [target] flush against [user.p_their()] belly..."), ignored_mob = target)
	to_chat(target, span_warning("[user] presses me flush against [user.p_their()] belly..."))

/datum/sex_action/bellyriding/groin_rub/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	if(user.sexcon.do_message_signature("[type]"))
		user.visible_message(
			user.sexcon.spanify_force("[user] grinds [user.p_their()] cock along [target]'s belly."),
			ignored_mob = target,
		)
		to_chat(target, user.sexcon.spanify_force("[user] grinds [user.p_their()] cock across my belly."))
	do_thrust_animate(user, target, 4, 2)

	user.sexcon.perform_sex_action(user, 1, 0, TRUE, 1)
	if(user.sexcon.check_active_ejaculation())
		do_onto_climax(user, target, "[user] cums across [target]'s body from the harness!")
	user.sexcon.perform_sex_action(target, 0.5, 0, FALSE, 0)
	if(target.sexcon.check_active_ejaculation())
		do_onto_climax(target, user, "[target] shudders and makes a mess against [user]'s belly!")

/datum/sex_action/bellyriding/groin_rub/on_finish(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	if(QDELETED(user) || QDELETED(target))
		return
	user.visible_message(span_warning("[user] eases [target] back off [user.p_their()] belly."), ignored_mob = target)
	to_chat(target, span_notice("[user] eases me back off [user.p_their()] belly."))

// --- Bellyriding Frot -----------------------------------------------------------------------------

/datum/sex_action/bellyriding/frot
	name = "Bellyriding Frot"
	require_target_penis = TRUE
	require_target_penis_exposed = FALSE

/datum/sex_action/bellyriding/frot/on_start(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	user.visible_message(span_warning("[user] grinds [user.p_their()] cock against [target]'s while the harness holds them close."), ignored_mob = target)
	to_chat(target, span_warning("[user]'s shaft grinds against mine while the harness holds me close."))

/datum/sex_action/bellyriding/frot/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	if(user.sexcon.do_message_signature("[type]"))
		user.visible_message(
			user.sexcon.spanify_force("[user] frots [user.p_their()] cock against [target]'s while they hang from the harness."),
			ignored_mob = target,
		)
		to_chat(target, user.sexcon.spanify_force("[user]'s shaft grinds against mine while I'm strapped in place."))
	do_thrust_animate(user, target, 4, 2)

	user.sexcon.perform_sex_action(user, 1, 0, TRUE, 1)
	if(user.sexcon.check_active_ejaculation())
		do_onto_climax(user, target, "[user] cums while grinding against [target] in the harness!")
	user.sexcon.perform_sex_action(target, 1, 0, FALSE, 1)
	if(target.sexcon.check_active_ejaculation())
		do_onto_climax(target, user, "[target] cums while grinding against [user] in the harness!")

/datum/sex_action/bellyriding/frot/on_finish(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	if(QDELETED(user) || QDELETED(target))
		return
	user.visible_message(span_warning("[user] lets [target]'s cock slip away from [user.p_their()] own."), ignored_mob = target)
	to_chat(target, span_notice("[user] lets my cock slip away from [user.p_their()] own."))

// --- Bellyriding Anal -----------------------------------------------------------------------------

/datum/sex_action/bellyriding/anal
	name = "Bellyriding Anal"
	require_target_ass = TRUE
	require_target_ass_exposed = FALSE
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_ANUS

/datum/sex_action/bellyriding/anal/on_start(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	user.visible_message(span_warning("[user] lines [user.p_their()] cock up with [target]'s ass while the harness holds them in place."), ignored_mob = target)
	to_chat(target, span_warning("[user] lines [user.p_their()] cock up with my ass while the harness holds me in place."))

/datum/sex_action/bellyriding/anal/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	if(user.sexcon.do_message_signature("[type]"))
		user.visible_message(
			user.sexcon.spanify_force("[user] [user.sexcon.get_generic_force_adjective()] thrusts into [target]'s ass while they dangle from the harness."),
			ignored_mob = target,
		)
		to_chat(target, user.sexcon.spanify_force("[user]'s cock drives into my ass while the harness holds me still!"))
	do_thrust_animate(user, target, 4, 2)

	user.sexcon.perform_sex_action(user, 2, 0, TRUE, 2)
	if(user.sexcon.check_active_ejaculation())
		user.visible_message(span_lovebold("[user] cums into [target]'s ass while the harness holds them still!"))
		user.sexcon.cum_into(FALSE, target)
	user.sexcon.perform_sex_action(target, 1.5, 5, FALSE, 1.5)
	if(target.sexcon.check_active_ejaculation())
		do_onto_climax(target, user, "[target] cums around [user]'s cock while hanging in the harness!")

/datum/sex_action/bellyriding/anal/on_finish(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	if(QDELETED(user) || QDELETED(target))
		return
	user.visible_message(span_warning("[user] pulls out of [target]'s ass while the harness holds them."), ignored_mob = target)
	to_chat(target, span_warning("[user] pulls out of my ass while the harness holds me."))

// --- Bellyriding Vaginal --------------------------------------------------------------------------

/datum/sex_action/bellyriding/vaginal
	name = "Bellyriding Vaginal"
	require_target_vagina = TRUE
	require_target_vagina_exposed = FALSE
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_VAGINA

/datum/sex_action/bellyriding/vaginal/on_start(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	user.visible_message(span_warning("[user] lines [user.p_their()] cock up with [target]'s pussy while the harness holds them tight."), ignored_mob = target)
	to_chat(target, span_warning("[user] lines [user.p_their()] cock up with my pussy while the harness holds me tight."))

/datum/sex_action/bellyriding/vaginal/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	if(user.sexcon.do_message_signature("[type]"))
		user.visible_message(
			user.sexcon.spanify_force("[user] [user.sexcon.get_generic_force_adjective()] pistons into [target]'s pussy, held tight by the harness."),
			ignored_mob = target,
		)
		to_chat(target, user.sexcon.spanify_force("[user]'s cock pounds into my pussy while the harness keeps me in place!"))
	do_thrust_animate(user, target, 4, 2)

	user.sexcon.perform_sex_action(user, 2, 0, TRUE, 2)
	if(user.sexcon.check_active_ejaculation())
		user.visible_message(span_lovebold("[user] cums into [target]'s pussy while the harness holds them tight!"))
		user.sexcon.cum_into(FALSE, target)
	user.sexcon.perform_sex_action(target, 1.5, 2, FALSE, 1.5)
	if(target.sexcon.check_active_ejaculation())
		do_onto_climax(target, user, "[target] cums around [user]'s cock while the harness holds them tight!")

/datum/sex_action/bellyriding/vaginal/on_finish(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	if(QDELETED(user) || QDELETED(target))
		return
	user.visible_message(span_warning("[user] pulls out of [target]'s pussy while the harness holds them tight."), ignored_mob = target)
	to_chat(target, span_warning("[user] pulls out of my pussy while the harness holds me tight."))
