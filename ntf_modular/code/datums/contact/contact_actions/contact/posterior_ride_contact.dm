/datum/contact_action/posterior_ride_contact
	name = "Rear contact (ride)"
	stamina_cost = 1.0
	aggro_grab_instead_same_tile = FALSE
	check_incapacitated = FALSE

/datum/contact_action/posterior_ride_contact/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/posterior_ride_contact/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/posterior_ride_contact/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] makes contact with [target]."))
	playsound(target, pick(list('ntf_modular/sound/misc/mat/insert (1).ogg','ntf_modular/sound/misc/mat/insert (2).ogg')), 20, TRUE, 7, ignore_walls = FALSE)

/datum/contact_action/posterior_ride_contact/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] [user.contact.get_generic_force_adjective()] rides [target]."))
	playsound(target, 'ntf_modular/sound/misc/mat/segso.ogg', 50, TRUE, 5, ignore_walls = FALSE)
	do_push_animate(user, target)

	if(target.contact.considered_limp())
		user.contact.perform_contact_action(user, 1.2, 0, TRUE)
		user.contact.perform_contact_action(target, 1.2, 3, TRUE)
	else
		user.contact.perform_contact_action(user, 2.4, 0, TRUE)
		user.contact.perform_contact_action(target, 2.4, 7, TRUE)
	user.contact.handle_passive_outflow(target)

	if(target.contact.check_active_outflow())
		target.visible_message(span_lovebold("[user] makes contact with [target]."))
		target.contact.fluid_into(FALSE, user)
		if(isxeno(target))
			var/mob/living/carbon/xenomorph/X = target
			X.impregify(user, OPENING_POSTERIOR)

/datum/contact_action/posterior_ride_contact/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] gets off [target]."))

/datum/contact_action/posterior_ride_contact/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.finished_check())
		return TRUE
	return FALSE