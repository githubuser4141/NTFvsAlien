/datum/contact_action/force_chest_press_alt
	name = "Guided chest contact"
	require_grab = TRUE
	stamina_cost = 1.0

/datum/contact_action/force_chest_press_alt/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/force_chest_press_alt/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/force_chest_press_alt/on_start(mob/living/carbon/user, mob/living/carbon/target)
	target.visible_message(span_warning("[user] makes contact with [target]."))
	playsound(target, pick(list('ntf_modular/sound/misc/mat/insert (1).ogg','ntf_modular/sound/misc/mat/insert (2).ogg')), 20, TRUE, 7, ignore_walls = FALSE)

/datum/contact_action/force_chest_press_alt/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))
	target.make_drawing_noise()

	user.contact.perform_contact_action(user, 2, 4, TRUE)
	if(target.contact.check_active_outflow())
		user.visible_message(span_love("[user] makes contact with [target]."))
		target.contact.fluid_into(FALSE, user)
		if(isxeno(target))
			var/mob/living/carbon/xenomorph/X = target
			X.impregify(user, OPENING_CHESTNODE)

	if(user.contact.considered_limp())
		user.contact.perform_contact_action(target, 1.2, 3, FALSE)
	else
		user.contact.perform_contact_action(target, 2.4, 7, FALSE)
	user.contact.handle_passive_outflow(target)

/datum/contact_action/force_chest_press_alt/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/force_chest_press_alt/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.finished_check())
		return TRUE
	return FALSE