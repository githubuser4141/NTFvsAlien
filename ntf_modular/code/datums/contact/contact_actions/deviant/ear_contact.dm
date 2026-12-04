/datum/contact_action/ear_contact
	name = "Ear contact"
	stamina_cost = 1.0
	menu_color = "red"

/datum/contact_action/ear_contact/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/ear_contact/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/ear_contact/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] makes contact with [target]."))
	playsound(target, pick(list('ntf_modular/sound/misc/mat/insert (1).ogg','ntf_modular/sound/misc/mat/insert (2).ogg')), 20, TRUE, 7, ignore_walls = FALSE)

/datum/contact_action/ear_contact/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] [user.contact.get_generic_force_adjective()] presses [target]'s ear."))
	playsound(target, 'ntf_modular/sound/misc/mat/segso.ogg', 50, TRUE, 5, ignore_walls = FALSE)

	user.contact.perform_contact_action(user, 2, 0, TRUE)
	if(user.contact.check_active_outflow())
		user.visible_message(span_love("[user] makes contact with [target]."))
		target.reagents.add_reagent(/datum/reagent/medicine/alkysine, 8, safety = TRUE) //guess fluid heals your ear and brain
		user.contact.fluid_into(FALSE, target)
		if(isxeno(user))
			var/mob/living/carbon/xenomorph/X = user
			X.impregify(target, OPENING_EAR)

	var/datum/contact_controller/sc = user.contact


	if(user.contact.considered_limp())
		user.contact.perform_contact_action(target, 1.2, 3, FALSE)
	else
		user.contact.perform_contact_action(target, 2.4, 7, FALSE)
	var/flags = target.client?.prefs.contact_pref_flags
	if(flags & CONTACTPREF_ROUGH_CONTACT)
		if(ishuman(target))
			if(flags & CONTACTPREF_ROUGH_CONTACT)
				if(sc.force > CONTACT_FORCE_HIGH)
					target.adjust_ear_damage(0.2)
				if(sc.force > CONTACT_FORCE_HIGH)
					if(prob(15))
						to_chat(user, span_warning("I feel something squish against my tip..."))
			target.adjustBrainLoss(0.2)
	target.contact.handle_passive_outflow(user)

/datum/contact_action/ear_contact/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/ear_contact/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.finished_check())
		return TRUE
	return FALSE