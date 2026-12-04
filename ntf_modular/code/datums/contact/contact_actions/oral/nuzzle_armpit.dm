/datum/contact_action/armpit_nuzzle
	name = "Armpit contact (nuzzle)"
	check_incapacitated = FALSE
	heal_contact = FALSE

/datum/contact_action/armpit_nuzzle/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/armpit_nuzzle/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/armpit_nuzzle/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] makes contact with [target]."))


/datum/contact_action/armpit_nuzzle/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.contact.do_message_signature("[type]", FALSE))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))

/datum/contact_action/armpit_nuzzle/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] makes contact with [target]."))