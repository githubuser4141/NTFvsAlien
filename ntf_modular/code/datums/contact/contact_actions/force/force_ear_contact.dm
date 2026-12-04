/datum/contact_action/force_ear_contact
	name = "Guided ear contact"
	require_grab = TRUE
	stamina_cost = 1.0

/datum/contact_action/force_ear_contact/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/force_ear_contact/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/force_ear_contact/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] makes contact with [target]."))
	playsound(target, pick(list('ntf_modular/sound/misc/mat/insert (1).ogg','ntf_modular/sound/misc/mat/insert (2).ogg')), 20, TRUE, 7, ignore_walls = FALSE)

/datum/contact_action/force_ear_contact/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] [user.contact.get_generic_force_adjective()] forces [target] to press [user.p_their()] ear."))
	user.make_drawing_noise()
	user.contact.perform_contact_action(user, 2, 4, TRUE)
	user.contact.handle_passive_outflow(target)

	if(target.contact.considered_limp())
		target.contact.perform_contact_action(target, 1.2, 3, FALSE)
	else
		target.contact.perform_contact_action(target, 2.4, 7, FALSE)
		if(user.contact.force > CONTACT_FORCE_HIGH)
			user.adjust_ear_damage(0.2)
		if(user.contact.force > CONTACT_FORCE_HIGH)
			if(prob(15))
				to_chat(target, span_warning("I feel something squish against my tip..."))
			user.adjustBrainLoss(0.2)

	if(target.contact.check_active_outflow())
		target.visible_message(span_lovebold("[user] makes contact with [target]."))
		target.contact.fluid_into(FALSE, user)
		if(isxeno(target))
			var/mob/living/carbon/xenomorph/X = target
			X.impregify(user, OPENING_EAR)

/datum/contact_action/force_ear_contact/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/force_ear_contact/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.finished_check())
		return TRUE
	return FALSE