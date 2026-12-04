/datum/contact_action/contact_alt_foot_2
	name = "Foot contact"
	check_same_tile = FALSE
	require_grab = TRUE
	stamina_cost = 1.0

/datum/contact_action/contact_alt_foot_2/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!target.has_legs())
		return FALSE
	return TRUE

/datum/contact_action/contact_alt_foot_2/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!target.has_legs())
		return FALSE
	return TRUE


/datum/contact_action/contact_alt_foot_2/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/contact_alt_foot_2/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] [user.contact.get_generic_force_adjective()] uses [target] feet to stroke off."))
	playsound(user, 'ntf_modular/sound/misc/mat/fingering.ogg', 20, TRUE, 7, ignore_walls = FALSE)

	user.contact.perform_contact_action(user, 2, 4, TRUE)
	user.contact.handle_passive_outflow(target)

/datum/contact_action/contact_alt_foot_2/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] makes contact with [target]."))