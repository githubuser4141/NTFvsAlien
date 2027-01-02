// Self-oral and head-guided oral actions adapted from Rivermist's
// oral/own_head.dm and oral/held_head.dm.
//
// Reference parity note: the reference versions require a severed dullahan
// head and bodypart/organ systems NTF does not have. For NTF:
//   * Self-* actions let a flexible character reach their own anatomy; no
//     severed head item is required.
//   * Head-* actions have the actor hold/guide their partner's head to the
//     actor's own genitals (the partner performs the oral act); no severed
//     head is required or created.
// These are normal, consensual-use actions and do not touch NTF anatomy.

// --- Self-oral -----------------------------------------------------------------------------------

/datum/sex_action/self_oral
	abstract_type = /datum/sex_action/self_oral
	heal_sex = FALSE
	check_same_tile = FALSE

/datum/sex_action/self_oral/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	return user == target

/datum/sex_action/self_oral/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target || !ishuman(user))
		return FALSE
	return TRUE

/datum/sex_action/self_oral/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.sexcon.finished_check())
		return TRUE
	return FALSE

/datum/sex_action/self_oral/blowjob
	name = "Self-blowjob"

/datum/sex_action/self_oral/blowjob/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(!..())
		return FALSE
	return user.sexcon_has_penis(TRUE)

/datum/sex_action/self_oral/blowjob/on_start(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	user.visible_message(span_warning("[user] bends down and takes [user.p_their()] own cock into [user.p_their()] mouth..."))

/datum/sex_action/self_oral/blowjob/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	if(user.sexcon.do_message_signature("[type]"))
		user.visible_message(user.sexcon.spanify_force("[user] [user.sexcon.get_generic_force_adjective()] sucks [user.p_their()] own cock."))
	user.make_sucking_noise()
	user.sexcon.perform_sex_action(user, 2, 0, TRUE, 2)
	user.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/self_oral/blowjob/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	user.visible_message(span_warning("[user] lifts [user.p_their()] mouth off [user.p_their()] own cock."))

/datum/sex_action/self_oral/cunnilingus
	name = "Self-cunnilingus"

/datum/sex_action/self_oral/cunnilingus/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(!..())
		return FALSE
	return user.sexcon_has_vagina(TRUE)

/datum/sex_action/self_oral/cunnilingus/on_start(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	user.visible_message(span_warning("[user] bends down and presses [user.p_their()] mouth to [user.p_their()] own cunt..."))

/datum/sex_action/self_oral/cunnilingus/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	if(user.sexcon.do_message_signature("[type]"))
		user.visible_message(user.sexcon.spanify_force("[user] [user.sexcon.get_generic_force_adjective()] eats [user.p_their()] own cunt."))
	user.make_sucking_noise()
	user.sexcon.perform_sex_action(user, 2, 0, TRUE, 2)
	user.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/self_oral/cunnilingus/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	user.visible_message(span_warning("[user] lifts [user.p_their()] mouth away from [user.p_their()] own cunt."))

/datum/sex_action/self_oral/rimjob
	name = "Self-rimjob"

/datum/sex_action/self_oral/rimjob/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(!..())
		return FALSE
	return user.sexcon_has_ass(TRUE)

/datum/sex_action/self_oral/rimjob/on_start(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	user.visible_message(span_warning("[user] twists around and presses [user.p_their()] mouth to [user.p_their()] own ass..."))

/datum/sex_action/self_oral/rimjob/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	if(user.sexcon.do_message_signature("[type]"))
		user.visible_message(user.sexcon.spanify_force("[user] [user.sexcon.get_generic_force_adjective()] rims [user.p_their()] own ass."))
	user.make_sucking_noise()
	user.sexcon.perform_sex_action(user, 2, 2, TRUE, 2)
	user.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/self_oral/rimjob/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	user.visible_message(span_warning("[user] straightens up and away from [user.p_their()] own ass."))

/datum/sex_action/self_oral/suckle
	name = "Self-suckle"

/datum/sex_action/self_oral/suckle/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(!..())
		return FALSE
	return user.sexcon_has_breasts(TRUE)

/datum/sex_action/self_oral/suckle/on_start(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	user.visible_message(span_warning("[user] lifts [user.p_their()] chest and takes [user.p_their()] own nipple into [user.p_their()] mouth..."))

/datum/sex_action/self_oral/suckle/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	if(user.sexcon.do_message_signature("[type]"))
		user.visible_message(user.sexcon.spanify_force("[user] [user.sexcon.get_generic_force_adjective()] suckles [user.p_their()] own nipples."))
	user.make_sucking_noise()
	user.sexcon.perform_sex_action(user, 1.5, 0, TRUE, 1)
	user.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/self_oral/suckle/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	user.visible_message(span_warning("[user] lets [user.p_their()] nipple fall from [user.p_their()] mouth."))

// --- Head-guided oral (partner giver, actor receiver) --------------------------------------------

/datum/sex_action/head_oral
	abstract_type = /datum/sex_action/head_oral
	check_same_tile = FALSE
	heal_sex = FALSE
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_MOUTH
	/// Receiver organ needed by the actor.
	var/receiver_organ = null
	/// Wording for the actor's part.
	var/receiver_word = "crotch"

/datum/sex_action/head_oral/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target || !ishuman(user) || !ishuman(target))
		return FALSE
	if(!user.sexcon_has_penis(FALSE) && !user.sexcon_has_vagina(FALSE))
		return FALSE
	return TRUE

/datum/sex_action/head_oral/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(!..() || user == target || !ishuman(user) || !ishuman(target))
		return FALSE
	if(target.stat == DEAD)
		return FALSE
	if(receiver_organ == "penis")
		return user.sexcon_has_penis(TRUE)
	if(receiver_organ == "vagina")
		return user.sexcon_has_vagina(TRUE)
	return FALSE

/datum/sex_action/head_oral/on_start(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	user.visible_message(span_warning("[user] holds [target]'s head in place and presses [target.p_their()] mouth to [user.p_their()] [receiver_word]..."))

/datum/sex_action/head_oral/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	if(user.sexcon.do_message_signature("[type]"))
		user.visible_message(user.sexcon.spanify_force("[user] [user.sexcon.get_generic_force_adjective()] works [target]'s head over [user.p_their()] [receiver_word]."))
	user.make_sucking_noise()
	do_thrust_animate(user, target)
	user.sexcon.perform_sex_action(target, 1, 0, TRUE, 0.2)
	if(target.sexcon)
		target.sexcon.handle_passive_ejaculation(user)
	user.sexcon.perform_sex_action(user, 2, 0, TRUE, 2)
	user.sexcon.handle_passive_ejaculation(target)

/datum/sex_action/head_oral/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	user.visible_message(span_warning("[user] lets go of [target]'s head."))

/datum/sex_action/head_oral/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.sexcon.finished_check())
		return TRUE
	return FALSE

/datum/sex_action/head_oral/blowjob
	name = "Head blowjob"
	receiver_organ = "penis"
	receiver_word = "cock"
	require_user_penis = TRUE
	scene_user_slot = SEX_SCENE_SLOT_PENIS

/datum/sex_action/head_oral/blowjob/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target || !ishuman(user) || !ishuman(target))
		return FALSE
	return user.sexcon_has_penis(FALSE)

/datum/sex_action/head_oral/cunnilingus
	name = "Head cunnilingus"
	receiver_organ = "vagina"
	receiver_word = "cunt"
	require_user_vagina = TRUE
	scene_user_slot = SEX_SCENE_SLOT_VAGINA

/datum/sex_action/head_oral/cunnilingus/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target || !ishuman(user) || !ishuman(target))
		return FALSE
	return user.sexcon_has_vagina(FALSE)

/datum/sex_action/thigh_head
	name = "Thigh-tuck head"
	check_same_tile = FALSE
	heal_sex = FALSE
	check_proximity = TRUE

/datum/sex_action/thigh_head/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target || !ishuman(user) || !ishuman(target))
		return FALSE
	return TRUE

/datum/sex_action/thigh_head/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target || !ishuman(user) || !ishuman(target))
		return FALSE
	if(target.stat == DEAD)
		return FALSE
	if(!user.has_legs())
		return FALSE
	return TRUE

/datum/sex_action/thigh_head/on_start(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	user.visible_message(span_warning("[user] tucks [target]'s head snugly between [user.p_their()] thighs..."))

/datum/sex_action/thigh_head/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	if(user.sexcon.do_message_signature("[type]"))
		user.visible_message(user.sexcon.spanify_force("[user] [user.sexcon.get_generic_force_adjective()] squeezes [user.p_their()] thighs around [target]'s head."))
	user.sexcon.perform_sex_action(target, 0.5, 0, TRUE, 0.3)
	if(target.sexcon)
		target.sexcon.handle_passive_ejaculation(user)
	user.sexcon.perform_sex_action(user, 0.5, 0, TRUE, 0.3)
	user.sexcon.handle_passive_ejaculation(target)

/datum/sex_action/thigh_head/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	user.visible_message(span_warning("[user] lets [target]'s head slip from between [user.p_their()] thighs..."))

/datum/sex_action/thigh_head/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.sexcon.finished_check())
		return TRUE
	return FALSE
