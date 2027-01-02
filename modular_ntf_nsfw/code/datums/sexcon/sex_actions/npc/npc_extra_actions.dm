// Additional hidden NPC actions ported from Rivermist's npc_facesitting.dm,
// npc_anal_ride_sex.dm and npc_breast_acts.dm. They reuse the NTF NPC action
// helpers in npc_actions.dm and are only selected by the horny AI.
//
// Adaptations for NTF:
//   * Reference lactation-organ checks become target breast anatomy plus the
//     existing Forced Lactation consent preference; NTF has no per-organ milk
//     reagent, so Suck/Squeeze are flavour + arousal (Milk-into-container is
//     omitted because simple-animal actors have no held container).
//   * Reference knot/orifice-warmup/sex-lock hooks do not exist in NTF's old
//     action API and are omitted.

// --- Facesitting (actor vagina on target face) ---------------------------------

/datum/sex_action/npc/npc_facesitting
	name = "Facesitting"
	stamina_cost = 0
	require_user_vagina = TRUE

/datum/sex_action/npc/npc_facesitting/can_perform(mob/living/user, mob/living/target)
	if(!..())
		return FALSE
	return user.sexcon_has_vagina(FALSE)

/datum/sex_action/npc/npc_facesitting/on_start(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	show_npc_lines(user, target,
		span_warning("[user] plants [user.p_their()] pussy over [target]'s mouth and sits!"),
		span_warning("[user] plants [user.p_their()] pussy over my mouth and sits!"))

/datum/sex_action/npc/npc_facesitting/on_perform(mob/living/user, mob/living/target)
	if(!user || !target || !user.sexcon || QDELETED(target))
		return
	if(user.sexcon.do_message_signature("[type]"))
		var/adverb = user.sexcon.get_generic_force_adjective()
		show_npc_lines(user, target,
			span_warning("[user] [adverb] grinds [user.p_their()] pussy over [target]'s face."),
			span_warning("[user] [adverb] grinds [user.p_their()] pussy over my face."))
	target.make_sucking_noise()
	do_thrust_animate(user, target)

	user.sexcon.perform_sex_action(user, 1, 3, TRUE, 2)
	user.sexcon.handle_passive_ejaculation(target)
	user.sexcon.perform_deepthroat_oxyloss(target, 1.3)
	user.sexcon.perform_sex_action(target, 0, 2, FALSE, 0)
	if(target.sexcon)
		target.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/npc/npc_facesitting/on_finish(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	show_npc_lines(user, target,
		span_warning("[user] gets off [target]'s face."),
		span_warning("[user] lifts off my face and I gulp air."))

// --- Anal riding (actor rides target's cock; reverse direction of npc_anal_sex)

/datum/sex_action/npc/npc_anal_ride_sex
	name = "Anal riding"
	stamina_cost = 0

/datum/sex_action/npc/npc_anal_ride_sex/can_perform(mob/living/user, mob/living/target)
	if(!..())
		return FALSE
	return user.sexcon_has_ass(FALSE) && target.sexcon_has_penis(FALSE)

/datum/sex_action/npc/npc_anal_ride_sex/on_start(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	var/list/words = get_npc_words(user, target)
	var/hole = get_npc_hole(words, "anal")
	show_npc_lines(user, target,
		span_warning("[user] straddles [target] and sinks [user.p_their()] [hole] down onto [target]'s cock!"),
		span_warning("[user] straddles me and sinks [user.p_their()] [hole] down onto my cock!"))
	playsound(target, pick(list('modular_ntf_nsfw/sound/misc/mat/insert (1).ogg','modular_ntf_nsfw/sound/misc/mat/insert (2).ogg')), 20, TRUE, 7, ignore_walls = FALSE)

/datum/sex_action/npc/npc_anal_ride_sex/on_perform(mob/living/user, mob/living/target)
	if(!user || !target || !user.sexcon || QDELETED(target))
		return
	var/list/words = get_npc_words(user, target)
	var/hole = get_npc_hole(words, "anal")
	if(user.sexcon.do_message_signature("[type]"))
		var/adverb = user.sexcon.get_generic_force_adjective()
		show_npc_lines(user, target,
			span_warning("[user] [adverb] rides [target]'s cock with [user.p_their()] [hole]."),
			span_warning("[user] [adverb] rides my cock with [user.p_their()] [hole]."))
	playsound(target, 'modular_ntf_nsfw/sound/misc/mat/segso.ogg', 50, TRUE, 5, ignore_walls = FALSE)
	do_thrust_animate(user, target)

	// The rider's hole takes the strain; the cock under them feels no pain.
	user.sexcon.perform_sex_action(user, 2.4, 9, FALSE, 4)
	npc_handle_actor_release(user, target,
		"[user] clenches around [target]'s cock and shudders!",
		"[user] clenches around my cock and shudders!")
	user.sexcon.perform_sex_action(target, 2, 0, TRUE, 4)
	if(target.sexcon)
		if(target.sexcon.check_active_ejaculation())
			show_npc_lines(user, target,
				span_lovebold("[target] shudders and spills deep into [user]'s [hole]!"),
				span_lovebold("You shudder and spill deep into [user]'s [hole]!"))
			target.sexcon.cum_into(FALSE, user)
		else
			target.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/npc/npc_anal_ride_sex/on_finish(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	show_npc_lines(user, target,
		span_warning("[user] climbs off [target]."),
		span_warning("[user] climbs off me."))
	playsound(target, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)

// --- Breast acts (actor mouth/hands on target breasts) --------------------------

/datum/sex_action/npc/npc_breast
	name = "Breast play"
	stamina_cost = 0
	require_target_breasts = TRUE

/datum/sex_action/npc/npc_breast/shows_on_menu(mob/living/user, mob/living/target)
	return FALSE

/datum/sex_action/npc/npc_breast/can_perform(mob/living/user, mob/living/target)
	if(!..())
		return FALSE
	if(!target.sexcon_has_breasts(FALSE))
		return FALSE
	// NTF humans have no lactation state; use the existing consent preference.
	return target.has_erp_pref(/datum/erp_preference/boolean/allow_forced_lactation)

/datum/sex_action/npc/npc_breast/proc/get_chest_word(mob/living/target)
	return sexcon_chest_description(target)

/datum/sex_action/npc/npc_breast/suck
	name = "Suck breasts"

/datum/sex_action/npc/npc_breast/suck/on_start(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	show_npc_lines(user, target,
		span_warning("[user] fastens [user.p_their()] mouth on [target]'s [get_chest_word(target)]."),
		span_warning("[user] fastens [user.p_their()] mouth on my [get_chest_word(target)]."))

/datum/sex_action/npc/npc_breast/suck/on_perform(mob/living/user, mob/living/target)
	if(!user || !target || !user.sexcon || QDELETED(target))
		return
	if(user.sexcon.do_message_signature("[type]"))
		show_npc_lines(user, target,
			span_warning("[user] [user.sexcon.get_generic_force_adjective()] sucks at [target]'s nipples."),
			span_warning("[user] [user.sexcon.get_generic_force_adjective()] sucks at my nipples."))
	user.make_sucking_noise()
	user.sexcon.perform_sex_action(target, 1, 0, TRUE, 0.3)
	user.sexcon.perform_sex_action(user, 0.8, 0, TRUE, 0.5)
	if(target.sexcon)
		target.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/npc/npc_breast/suck/on_finish(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	show_npc_lines(user, target,
		span_warning("[user] lifts [user.p_their()] mouth from [target]'s breasts."),
		span_warning("[user] lifts [user.p_their()] mouth from my breasts."))

/datum/sex_action/npc/npc_breast/squeeze
	name = "Squeeze breasts"

/datum/sex_action/npc/npc_breast/squeeze/on_start(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	show_npc_lines(user, target,
		span_warning("[user] closes [user.p_their()] hands around [target]'s [get_chest_word(target)]."),
		span_warning("[user] closes [user.p_their()] hands around my [get_chest_word(target)]."))

/datum/sex_action/npc/npc_breast/squeeze/on_perform(mob/living/user, mob/living/target)
	if(!user || !target || !user.sexcon || QDELETED(target))
		return
	var/pain = 0
	switch(user.sexcon.force)
		if(SEX_FORCE_HIGH)
			pain = 1
		if(SEX_FORCE_EXTREME)
			pain = 2.5
	if(user.sexcon.do_message_signature("[type]"))
		show_npc_lines(user, target,
			span_warning("[user] [user.sexcon.get_generic_force_adjective()] squeezes [target]'s breasts."),
			span_warning("[user] [user.sexcon.get_generic_force_adjective()] squeezes my breasts."))
	playsound(target, 'modular_ntf_nsfw/sound/misc/mat/fingering.ogg', 20, TRUE, 5, ignore_walls = FALSE)
	user.sexcon.perform_sex_action(target, 1.2, pain, TRUE, 0.1)
	user.sexcon.perform_sex_action(user, 0.5, 0, TRUE, 0.3)
	if(target.sexcon)
		target.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/npc/npc_breast/squeeze/on_finish(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	show_npc_lines(user, target,
		span_warning("[user] lets go of [target]'s breasts."),
		span_warning("[user] lets go of my breasts."))
