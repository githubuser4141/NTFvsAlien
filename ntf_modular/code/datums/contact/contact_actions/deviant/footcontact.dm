/datum/contact_action/footcontact
	name = "Foot contact"
	check_same_tile = FALSE
	check_incapacitated = FALSE

/datum/contact_action/footcontact/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!user.has_legs())
		return FALSE
	return TRUE

/datum/contact_action/footcontact/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!user.has_legs())
		return FALSE
	return TRUE

/datum/contact_action/footcontact/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/footcontact/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))
	playsound(user, 'ntf_modular/sound/misc/mat/fingering.ogg', 30, TRUE, 5, ignore_walls = FALSE)

	user.contact.perform_contact_action(target, 2, 4, TRUE)

	target.contact.handle_passive_outflow(user)

/datum/contact_action/footcontact/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops stroking [target] off with [user.p_their()] feet."))

/datum/contact_action/footcontact/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(target.contact.finished_check())
		return TRUE
	return FALSE