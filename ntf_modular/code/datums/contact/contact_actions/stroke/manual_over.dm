/datum/contact_action/manual_over
	name = "Manual contact (over)"
	check_same_tile = FALSE
	heal_contact = FALSE

/datum/contact_action/manual_over/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE


/datum/contact_action/manual_over/can_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user == target)
		return FALSE
	return TRUE


/datum/contact_action/manual_over/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] starts stroking over [target]..."))

/datum/contact_action/manual_over/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	var/chosen_verb = pick(list("strokes [user.p_their()] protrusion", "strokes [user.p_their()] protrusion", "strokes", "strokes off"))
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] [user.contact.get_generic_force_adjective()] [chosen_verb] over [target]"))
	playsound(user, 'ntf_modular/sound/misc/mat/fingering.ogg', 30, TRUE, 5, ignore_walls = FALSE)

	user.contact.perform_contact_action(user, 2, 4, TRUE)

	if(user.contact.check_active_outflow())
		user.visible_message(span_lovebold("[user] makes contact with [target]."))
		user.contact.fluid_onto(target)
		if(isxeno(user))
			target.adjustFireLoss(5, TRUE)

/datum/contact_action/manual_over/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops stroking off."))

/datum/contact_action/manual_over/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.contact.finished_check())
		return TRUE
	return FALSE