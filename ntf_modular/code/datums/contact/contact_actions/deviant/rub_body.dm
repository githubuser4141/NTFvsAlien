/datum/contact_action/rub_body
	name = "Body rub"
	check_same_tile = FALSE
	heal_contact = FALSE

/datum/contact_action/rub_body/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/rub_body/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/rub_body/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] places [user.p_their()] hands onto [target]..."))

/datum/contact_action/rub_body/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] [user.contact.get_generic_force_adjective()] rubs [target]'s body..."))
	user.make_drawing_noise()

	user.contact.perform_contact_action(target, 0.5, 0, TRUE)
	target.contact.handle_passive_outflow(user)

/datum/contact_action/rub_body/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops rubbing [target]'s body ..."))

/datum/contact_action/rub_body/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(target.contact.finished_check())
		return TRUE
	return FALSE