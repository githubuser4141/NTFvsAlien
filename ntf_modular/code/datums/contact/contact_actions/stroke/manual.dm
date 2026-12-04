/datum/contact_action/manual
	name = "Manual contact"
	heal_contact = FALSE

/datum/contact_action/manual/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE

	return TRUE

/datum/contact_action/manual/can_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user != target)
		return FALSE

	return TRUE

/datum/contact_action/manual/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] starts stroking off..."))

/datum/contact_action/manual/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	var/chosen_verb = pick(list("strokes [user.p_their()] protrusion", "strokes [user.p_their()] protrusion", "strokes", "strokes off"))
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] [user.contact.get_generic_force_adjective()] [chosen_verb]..."))
	playsound(user, 'ntf_modular/sound/misc/mat/fingering.ogg', 30, TRUE, 5, ignore_walls = FALSE)

	user.contact.perform_contact_action(user, 2, 0, TRUE)

	user.contact.handle_passive_outflow(user)

/datum/contact_action/manual/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops stroking off."))

/datum/contact_action/manual/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.contact.finished_check())
		return TRUE
	return FALSE