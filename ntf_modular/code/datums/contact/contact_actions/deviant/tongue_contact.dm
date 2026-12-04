/datum/contact_action/tongue_contact
	name = "Tongue contact"
	check_incapacitated = FALSE
	heal_contact = FALSE

/datum/contact_action/tongue_contact/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/tongue_contact/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/tongue_contact/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] sticks [user.p_their()] tongue out, getting close to [target]..."))

/datum/contact_action/tongue_contact/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] [user.contact.get_generic_force_adjective()] bathes [target]'s body with [user.p_their()] tongue..."))
	user.make_drawing_noise()

	user.contact.perform_contact_action(target, 0.5, 0, TRUE)
	target.contact.handle_passive_outflow(user)

/datum/contact_action/tongue_contact/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops bathing [target]'s body ..."))

/datum/contact_action/tongue_contact/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(target.contact.finished_check())
		return TRUE
	return FALSE