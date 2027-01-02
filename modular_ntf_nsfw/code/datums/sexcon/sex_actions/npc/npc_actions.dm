// Old-style /datum/sex_action subtypes for horny AI animal actors.
//
// Adapted from sheetofseaweed/Rivermist-Hollow-Vanderlin:
//   .rivermist-ref/code/datums/sex/actions/npc/npc_body_rub.dm
//   .rivermist-ref/code/datums/sex/actions/npc/npc_vaginal_sex.dm
//   .rivermist-ref/code/datums/sex/actions/npc/npc_anal_sex.dm
//   .rivermist-ref/code/datums/sex/actions/npc/npc_vaginal_ride_sex.dm
//   .rivermist-ref/code/datums/sex/actions/npc/npc_throat_sex.dm
//   .rivermist-ref/code/datums/sex/actions/npc/npc_handjob.dm
//   .rivermist-ref/code/datums/sex/actions/npc/_npc_text.dm
//
// Ported to NTF's old sexcon API: perform_sex_action(), check_active_ejaculation(),
// cum_into(), handle_passive_ejaculation(), do_thrust_animate(), make_sucking_noise()
// and the module sounds already shipped under modular_ntf_nsfw/sound/misc/mat.
// NTF has no organ slots or grab/undress requirements, so every act here only
// asks for adjacent actors, matching anatomy via sexcon_has_* and fresh consent.
// All types are hidden from the player MobInteraction menu and are intended for
// the horny AI (or admin/test use via text2path).

/datum/sex_action/npc
	abstract_type = /datum/sex_action/npc
	// NPC-initiated acts do not require a grab or exposed clothing; the AI
	// starts them directly and only adjacency/consent are re-checked.
	check_same_tile = FALSE
	require_grab = FALSE
	check_proximity = TRUE
	check_incapacitated = TRUE
	require_user_penis_exposed = FALSE
	require_target_penis_exposed = FALSE
	require_user_vagina_exposed = FALSE
	require_target_vagina_exposed = FALSE
	require_user_breasts_exposed = FALSE
	require_target_breasts_exposed = FALSE
	require_user_testicles_exposed = FALSE
	require_target_testicles_exposed = FALSE
	require_target_ass_exposed = FALSE

/datum/sex_action/npc/shows_on_menu(mob/living/user, mob/living/target)
	return FALSE

// --- Shared helpers ------------------------------------------------------------------------------

/// TRUE when the actor may use this act on the target right now. For an NPC
/// animal actor this goes through the horny AI's live consent check; player
/// actors (tests/admins) only need a living human target.
/datum/sex_action/npc/proc/actor_consent_ok(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(user) || QDELETED(target))
		return FALSE
	if(user == target)
		return FALSE
	if(user.stat != CONSCIOUS || target.stat == DEAD)
		return FALSE
	if(!istype(target, /mob/living/carbon/human))
		return FALSE
	if(user.client)
		return TRUE
	var/mob/living/simple_animal/hostile/hunter = user
	if(!istype(hunter) || !hunter.horny_ai)
		return FALSE
	return hunter.horny_ai.target_still_consents(target)

/datum/sex_action/npc/can_perform(mob/living/user, mob/living/target)
	if(!actor_consent_ok(user, target))
		return FALSE
	if(!user.Adjacent(target))
		return FALSE
	return TRUE

/datum/sex_action/npc/is_finished(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(user) || QDELETED(target))
		return TRUE
	if(!user.sexcon)
		return TRUE
	return user.sexcon.finished_check()

/// Wording table for this actor (falls back to the generic profile).
/datum/sex_action/npc/proc/get_npc_words(mob/living/user, mob/living/target)
	var/datum/horny_family_profile/profile = get_horny_profile_for_hunter(user)
	if(!profile)
		profile = get_horny_family_profile(NONE)
	return profile.get_act_words(user, target)

/// The actor's genital word: the family's cock word when it has a penis, else
/// "pussy" for a vagina-bearing actor (e.g. the rider in npc_vaginal_ride_sex).
/datum/sex_action/npc/proc/get_npc_part(mob/living/user, list/words)
	if(user.sexcon_has_penis(FALSE))
		return words["part"] || "cock"
	if(user.sexcon_has_vagina(FALSE))
		return "pussy"
	return words["part"] || "cock"

/datum/sex_action/npc/proc/get_npc_hole(list/words, kind)
	switch(kind)
		if("vagina")
			return words["hole_vagina"] || "cunt"
		if("anal")
			return words["hole_anal"] || "butt"
		if("mouth")
			return words["hole_mouth"] || "throat"
	return "body"

/// Shows [room_msg] to onlookers and [me_msg] to the human target. Using the
/// target as the visible_message source is how the old actions give the human
/// a first-person line while bystanders see the third-person one.
/datum/sex_action/npc/proc/show_npc_lines(mob/living/user, mob/living/target, room_msg, me_msg)
	if(!target || QDELETED(target))
		return
	target.visible_message(room_msg, me_msg)

/// Simple animal actors have no reagent holder, but after_ejaculation() reads
/// aphrotoxin from user.reagents. Ensure one exists before an actor climax.
/// Also forces the target's chosen drain style to HEAL_TARGET for the actor's
/// ejaculation: stamina drain calls updateStamina() on the actor, which reads
/// actor.skills, and simple animals do not have a skills datum.
/datum/sex_action/npc/proc/prepare_actor_climax(mob/living/user, mob/living/target)
	if(!istype(user, /mob/living/simple_animal))
		return null
	if(!user.reagents)
		user.reagents = new /datum/reagents(100)
	var/old_drain_style
	if(target?.sexcon && target.sexcon.drain_style != SEX_DRAIN_STYLE_HEAL_TARGET)
		old_drain_style = target.sexcon.drain_style
		target.sexcon.drain_style = SEX_DRAIN_STYLE_HEAL_TARGET
	return old_drain_style

/datum/sex_action/npc/proc/restore_actor_climax_style(mob/living/target, old_drain_style)
	if(!isnull(old_drain_style) && target?.sexcon)
		target.sexcon.drain_style = old_drain_style

/// Actor climax through the old cum_into() path (with a visible climax line).
/datum/sex_action/npc/proc/npc_actor_cum_into(mob/living/user, mob/living/target, oral = FALSE)
	if(!user || !target || !user.sexcon)
		return FALSE
	var/old_drain_style = prepare_actor_climax(user, target)
	user.sexcon.cum_into(oral, target)
	restore_actor_climax_style(target, old_drain_style)
	return TRUE

/// Actor climax through the old passive/ejaculate() path (no cum_into fill).
/datum/sex_action/npc/proc/npc_actor_passive_ejaculation(mob/living/user, mob/living/target)
	if(!user || !target || !user.sexcon)
		return FALSE
	var/old_drain_style = prepare_actor_climax(user, target)
	. = user.sexcon.handle_passive_ejaculation(target)
	restore_actor_climax_style(target, old_drain_style)

/// Shared actor-climax check: shows room/self lines and fires cum_into() when
/// the active ejaculation threshold/orgasm progress is reached, otherwise lets
/// the passive path catch anything the active check did not.
/datum/sex_action/npc/proc/npc_handle_actor_climax(mob/living/user, mob/living/target, room_msg, me_msg, oral = FALSE)
	if(!user || !target || !user.sexcon)
		return FALSE
	if(user.sexcon.check_active_ejaculation())
		show_npc_lines(user, target, span_lovebold(room_msg), span_lovebold(me_msg))
		npc_actor_cum_into(user, target, oral)
		return TRUE
	if(npc_actor_passive_ejaculation(user, target))
		return TRUE
	return FALSE

/// Actor climax for acts where the actor is the receiver (riding): uses the
/// passive/ejaculate path instead of adding cum reagent to the partner.
/datum/sex_action/npc/proc/npc_handle_actor_release(mob/living/user, mob/living/target, room_msg, me_msg)
	if(!user || !target || !user.sexcon)
		return FALSE
	if(!user.sexcon.check_active_ejaculation())
		return npc_actor_passive_ejaculation(user, target)
	show_npc_lines(user, target, span_lovebold(room_msg), span_lovebold(me_msg))
	return npc_actor_passive_ejaculation(user, target)

/// Lets the human target reach climax on their own controller.
/datum/sex_action/npc/proc/npc_target_passive_climax(mob/living/user, mob/living/target)
	if(!target || !target.sexcon)
		return FALSE
	return target.sexcon.handle_passive_ejaculation(user)

// --- Body rubbing (always-available fallback) ----------------------------------------------------

/datum/sex_action/npc/npc_body_rub
	name = "Humping"
	stamina_cost = 0

/datum/sex_action/npc/npc_body_rub/can_perform(mob/living/user, mob/living/target)
	if(!..())
		return FALSE
	if(!user.sexcon_has_penis(FALSE) && !user.sexcon_has_vagina(FALSE))
		return FALSE
	return TRUE

/datum/sex_action/npc/npc_body_rub/on_start(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	var/list/words = get_npc_words(user, target)
	var/part = get_npc_part(user, words)
	show_npc_lines(user, target,
		span_warning("[user] presses [words["their"]] [part] against [target]'s thigh."),
		span_warning("[user] presses [words["their"]] [part] against my thigh."))
	sexcon_play_sound(target, sexcon_get_rub_sound("skin"), 25)

/datum/sex_action/npc/npc_body_rub/on_perform(mob/living/user, mob/living/target)
	if(!user || !target || !user.sexcon || QDELETED(target))
		return
	var/list/words = get_npc_words(user, target)
	var/part = get_npc_part(user, words)
	var/body = words["body"]
	if(user.sexcon.do_message_signature("[type]"))
		var/adverb = user.sexcon.get_generic_force_adjective()
		show_npc_lines(user, target,
			span_warning("[user] [adverb] rubs [words["their"]] [part] against [target]'s thigh, [body] working."),
			span_warning("[user] [adverb] rubs [words["their"]] [part] against my thigh, [body] working against me."))
	do_thrust_animate(user, target)
	sexcon_play_sound(target, sexcon_get_rub_sound("skin"), 25)
	user.sexcon.perform_sex_action(user, 1.8, 0, TRUE, 3)
	user.sexcon.perform_sex_action(target, 0.5, 0, FALSE, 1)
	npc_handle_actor_climax(user, target,
		"[user] stiffens and spills over [target]'s thigh!",
		"[user] stiffens and spills over my thigh!",
		FALSE)
	npc_target_passive_climax(user, target)

/datum/sex_action/npc/npc_body_rub/on_finish(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	var/list/words = get_npc_words(user, target)
	show_npc_lines(user, target,
		span_warning("[user] pulls [words["their"]] [words["body"]] back from [target]."),
		span_warning("[user] pulls [words["their"]] [words["body"]] back from me."))

// --- Vaginal sex (actor penis, target vagina) -----------------------------------------------------

/datum/sex_action/npc/npc_vaginal_sex
	name = "Vaginal"
	stamina_cost = 0
	require_user_penis = TRUE
	require_target_vagina = TRUE

/datum/sex_action/npc/npc_vaginal_sex/can_perform(mob/living/user, mob/living/target)
	if(!..())
		return FALSE
	return user.sexcon_has_penis(FALSE) && target.sexcon_has_vagina(FALSE)

/datum/sex_action/npc/npc_vaginal_sex/on_start(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	var/list/words = get_npc_words(user, target)
	var/hole = get_npc_hole(words, "vagina")
	var/part = get_npc_part(user, words)
	show_npc_lines(user, target,
		span_warning("[user] mounts [target] and pushes [words["article"]] [part] into [target]'s [hole]!"),
		span_warning("[user] mounts me and pushes [words["article"]] [part] into my [hole]!"))
	playsound(target, pick(list('modular_ntf_nsfw/sound/misc/mat/insert (1).ogg','modular_ntf_nsfw/sound/misc/mat/insert (2).ogg')), 20, TRUE, 7, ignore_walls = FALSE)

/datum/sex_action/npc/npc_vaginal_sex/on_perform(mob/living/user, mob/living/target)
	if(!user || !target || !user.sexcon || QDELETED(target))
		return
	var/list/words = get_npc_words(user, target)
	var/hole = get_npc_hole(words, "vagina")
	var/body = words["body"]
	if(user.sexcon.do_message_signature("[type]"))
		var/adverb = user.sexcon.get_generic_force_adjective()
		var/thrust = pick(words["thrusts"])
		show_npc_lines(user, target,
			span_warning("[user] [adverb] [thrust] into [target]'s [hole], [body] slapping."),
			span_warning("[user] [adverb] [thrust] into my [hole], [body] slapping against me."))
	playsound(target, 'modular_ntf_nsfw/sound/misc/mat/segso.ogg', 50, TRUE, 5, ignore_walls = FALSE)
	do_thrust_animate(user, target)
	user.sexcon.perform_sex_action(user, 2, 0, TRUE, 4)
	npc_handle_actor_climax(user, target,
		"[user] buries itself deep and spills into [target]'s [hole]!",
		"[user] buries itself deep and spills into my [hole]!",
		FALSE)
	if(user.sexcon.considered_limp())
		user.sexcon.perform_sex_action(target, 1.2, 4, FALSE, 2)
	else
		user.sexcon.perform_sex_action(target, 2.4, 9, FALSE, 4)
	npc_target_passive_climax(user, target)

/datum/sex_action/npc/npc_vaginal_sex/on_finish(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	var/list/words = get_npc_words(user, target)
	var/hole = get_npc_hole(words, "vagina")
	show_npc_lines(user, target,
		span_warning("[user] pulls [words["their"]] [get_npc_part(user, words)] out of [target]'s [hole]."),
		span_warning("[user] pulls out of my [hole]."))
	playsound(target, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)

// --- Anal sex (actor penis) ----------------------------------------------------------------------

/datum/sex_action/npc/npc_anal_sex
	name = "Anal"
	stamina_cost = 0
	require_user_penis = TRUE

/datum/sex_action/npc/npc_anal_sex/can_perform(mob/living/user, mob/living/target)
	if(!..())
		return FALSE
	return user.sexcon_has_penis(FALSE)

/datum/sex_action/npc/npc_anal_sex/on_start(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	var/list/words = get_npc_words(user, target)
	var/hole = get_npc_hole(words, "anal")
	var/part = get_npc_part(user, words)
	show_npc_lines(user, target,
		span_warning("[user] mounts [target] from behind and pushes [words["article"]] [part] into [target]'s [hole]!"),
		span_warning("[user] mounts me from behind and pushes [words["article"]] [part] into my [hole]!"))
	playsound(target, pick(list('modular_ntf_nsfw/sound/misc/mat/insert (1).ogg','modular_ntf_nsfw/sound/misc/mat/insert (2).ogg')), 20, TRUE, 7, ignore_walls = FALSE)

/datum/sex_action/npc/npc_anal_sex/on_perform(mob/living/user, mob/living/target)
	if(!user || !target || !user.sexcon || QDELETED(target))
		return
	var/list/words = get_npc_words(user, target)
	var/hole = get_npc_hole(words, "anal")
	if(user.sexcon.do_message_signature("[type]"))
		var/adverb = user.sexcon.get_generic_force_adjective()
		var/thrust = pick(words["thrusts"])
		show_npc_lines(user, target,
			span_warning("[user] [adverb] [thrust] into [target]'s [hole]."),
			span_warning("[user] [adverb] [thrust] into my [hole]."))
	playsound(target, 'modular_ntf_nsfw/sound/misc/mat/segso.ogg', 50, TRUE, 5, ignore_walls = FALSE)
	do_thrust_animate(user, target)
	user.sexcon.perform_sex_action(user, 2, 0, TRUE, 4)
	npc_handle_actor_climax(user, target,
		"[user] buries itself deep and spills into [target]'s [hole]!",
		"[user] buries itself deep and spills into my [hole]!",
		FALSE)
	if(user.sexcon.considered_limp())
		user.sexcon.perform_sex_action(target, 1.2, 4, FALSE, 2)
	else
		user.sexcon.perform_sex_action(target, 2.4, 9, FALSE, 4)
	npc_target_passive_climax(user, target)

/datum/sex_action/npc/npc_anal_sex/on_finish(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	var/list/words = get_npc_words(user, target)
	var/hole = get_npc_hole(words, "anal")
	show_npc_lines(user, target,
		span_warning("[user] pulls [words["their"]] [get_npc_part(user, words)] out of [target]'s [hole]."),
		span_warning("[user] pulls out of my [hole]."))
	playsound(target, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)

// --- Vaginal ride sex (actor vagina, target penis) -----------------------------------------------

/datum/sex_action/npc/npc_vaginal_ride_sex
	name = "Riding"
	stamina_cost = 0
	require_user_vagina = TRUE
	require_target_penis = TRUE

/datum/sex_action/npc/npc_vaginal_ride_sex/can_perform(mob/living/user, mob/living/target)
	if(!..())
		return FALSE
	return user.sexcon_has_vagina(FALSE) && target.sexcon_has_penis(FALSE)

/datum/sex_action/npc/npc_vaginal_ride_sex/on_start(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	var/cock = "cock"
	show_npc_lines(user, target,
		span_warning("[user] straddles [target] and sinks down onto [target]'s [cock]!"),
		span_warning("[user] straddles me and sinks down onto my [cock]!"))
	playsound(target, pick(list('modular_ntf_nsfw/sound/misc/mat/insert (1).ogg','modular_ntf_nsfw/sound/misc/mat/insert (2).ogg')), 20, TRUE, 7, ignore_walls = FALSE)

/datum/sex_action/npc/npc_vaginal_ride_sex/on_perform(mob/living/user, mob/living/target)
	if(!user || !target || !user.sexcon || QDELETED(target))
		return
	var/list/words = get_npc_words(user, target)
	var/hole = get_npc_hole(words, "vagina")
	var/part = get_npc_part(user, words)
	var/cock = target.sexcon_has_penis(FALSE) ? "cock" : "cock"
	if(user.sexcon.do_message_signature("[type]"))
		var/adverb = user.sexcon.get_generic_force_adjective()
		show_npc_lines(user, target,
			span_warning("[user] [adverb] rides [target]'s [cock], grinding [part] down on it."),
			span_warning("[user] [adverb] rides my [cock], grinding [part] down on it."))
	playsound(target, 'modular_ntf_nsfw/sound/misc/mat/segso.ogg', 50, TRUE, 5, ignore_walls = FALSE)
	do_thrust_animate(user, target)
	// The rider's hole takes the strain; the cock under them feels no pain.
	user.sexcon.perform_sex_action(user, 2.4, 7, FALSE, 4)
	npc_handle_actor_release(user, target,
		"[user] grinds down hard and shudders around [target]'s [cock]!",
		"[user] grinds down hard and shudders around my [cock]!")
	user.sexcon.perform_sex_action(target, 2, 0, TRUE, 4)
	if(target.sexcon)
		if(target.sexcon.check_active_ejaculation())
			show_npc_lines(user, target,
				span_lovebold("[target] shudders and spills deep into [user]'s [hole]!"),
				span_lovebold("You shudder and spill deep into [user]'s [hole]!"))
			target.sexcon.cum_into(FALSE, user)
		else
			target.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/npc/npc_vaginal_ride_sex/on_finish(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	show_npc_lines(user, target,
		span_warning("[user] climbs off [target]."),
		span_warning("[user] climbs off me."))
	playsound(target, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)

// --- Throat sex (actor penis) --------------------------------------------------------------------

/datum/sex_action/npc/npc_throat_sex
	name = "Throat"
	stamina_cost = 0
	require_user_penis = TRUE

/datum/sex_action/npc/npc_throat_sex/can_perform(mob/living/user, mob/living/target)
	if(!..())
		return FALSE
	return user.sexcon_has_penis(FALSE)

/datum/sex_action/npc/npc_throat_sex/on_start(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	var/list/words = get_npc_words(user, target)
	var/part = get_npc_part(user, words)
	show_npc_lines(user, target,
		span_warning("[user] pins [target]'s head and pushes [words["article"]] [part] down [target.p_their()] throat!"),
		span_warning("[user] pins my head and pushes [words["article"]] [part] down my throat!"))
	playsound(target, pick(list('modular_ntf_nsfw/sound/misc/mat/insert (1).ogg','modular_ntf_nsfw/sound/misc/mat/insert (2).ogg')), 20, TRUE, 7, ignore_walls = FALSE)

/datum/sex_action/npc/npc_throat_sex/on_perform(mob/living/user, mob/living/target)
	if(!user || !target || !user.sexcon || QDELETED(target))
		return
	var/list/words = get_npc_words(user, target)
	if(user.sexcon.do_message_signature("[type]"))
		var/adverb = user.sexcon.get_generic_force_adjective()
		var/thrust = pick(words["thrusts"])
		show_npc_lines(user, target,
			span_warning("[user] [adverb] [thrust] down [target.p_their()] throat."),
			span_warning("[user] [adverb] [thrust] down my throat."))
	target.make_sucking_noise()
	do_thrust_animate(user, target)
	user.sexcon.perform_sex_action(user, 2, 0, TRUE, 4)
	npc_handle_actor_climax(user, target,
		"[user] shudders and spills down [target]'s throat!",
		"[user] shudders and spills down my throat!",
		TRUE)
	if(user.sexcon.considered_limp())
		user.sexcon.perform_sex_action(target, 0, 2, FALSE, 1)
	else
		var/oxyloss = 1.3
		user.sexcon.perform_sex_action(target, 0, 7, FALSE, 2)
		user.sexcon.perform_deepthroat_oxyloss(target, oxyloss)
	npc_target_passive_climax(user, target)

/datum/sex_action/npc/npc_throat_sex/on_finish(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	var/list/words = get_npc_words(user, target)
	show_npc_lines(user, target,
		span_warning("[user] pulls [words["their"]] [get_npc_part(user, words)] out of [target]'s throat, leaving [target.p_them()] gasping."),
		span_warning("[user] pulls out of my throat, leaving me gasping."))
	playsound(target, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)

// --- Handjob (actor penis, target's hand) --------------------------------------------------------

/datum/sex_action/npc/npc_handjob
	name = "Handjob"
	stamina_cost = 0
	require_user_penis = TRUE

/datum/sex_action/npc/npc_handjob/can_perform(mob/living/user, mob/living/target)
	if(!..())
		return FALSE
	return user.sexcon_has_penis(FALSE)

/datum/sex_action/npc/npc_handjob/on_start(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	var/list/words = get_npc_words(user, target)
	var/part = get_npc_part(user, words)
	show_npc_lines(user, target,
		span_warning("[user] takes [target]'s hand and wraps it around [words["their"]] [part]."),
		span_warning("[user] takes my hand and wraps it around [words["their"]] [part]."))
	sexcon_play_sound(target, sexcon_get_rub_sound("fap"), 30)

/datum/sex_action/npc/npc_handjob/on_perform(mob/living/user, mob/living/target)
	if(!user || !target || !user.sexcon || QDELETED(target))
		return
	var/list/words = get_npc_words(user, target)
	var/part = get_npc_part(user, words)
	if(user.sexcon.do_message_signature("[type]"))
		var/adverb = user.sexcon.get_generic_force_adjective()
		show_npc_lines(user, target,
			span_warning("[user] [adverb] works [target]'s hand along [words["their"]] [part]."),
			span_warning("[user] [adverb] works my hand along [words["their"]] [part]."))
	sexcon_play_sound(target, sexcon_get_rub_sound("fap"), 30)
	do_thrust_animate(user, target)
	user.sexcon.perform_sex_action(user, 2, 0, TRUE, 4)
	user.sexcon.perform_sex_action(target, 0.4, 0, FALSE, 0.2)
	npc_handle_actor_climax(user, target,
		"[user] grunts and spills over [target]'s hand!",
		"[user] grunts and spills over my hand!",
		FALSE)
	npc_target_passive_climax(user, target)

/datum/sex_action/npc/npc_handjob/on_finish(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(target))
		return
	show_npc_lines(user, target,
		span_warning("[user] lets go of [target]'s hand."),
		span_warning("[user] lets go of my hand."))
