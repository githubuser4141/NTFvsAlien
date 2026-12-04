/datum/contact_action/force_eye_contact
	name = "Guided eye contact"
	stamina_cost = 2.0
	menu_color = "red"

/datum/contact_action/force_eye_contact/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/force_eye_contact/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/force_eye_contact/on_start(mob/living/carbon/user, mob/living/carbon/target)
	target.visible_message(span_warning("[user] makes contact with [target]."))
	var/flags = user.client?.prefs.contact_pref_flags
	if(ishuman(user))
		if(flags & CONTACTPREF_ROUGH_CONTACT)
			var/mob/living/carbon/human/H = user
			var/datum/internal_organ/eyes/E = H.get_organ_slot(ORGAN_SLOT_EYES)
			E.take_damage(rand(2, 4), TRUE)
			user.emote("scream")
			if(E.damage >= E.min_broken_damage)
				to_chat(H, span_danger("Your eye can't see anything!"))
				user.blur_eyes(1)
			else if (E.damage >= E.min_bruised_damage)
				to_chat(H, span_warning("Your eye is really starting to hurt. This can't be good for you!"))
				H.blur_eyes(5)
			else
				to_chat(H, span_warning("Your eye hurts!"))
	playsound(user, pick(list('ntf_modular/sound/misc/mat/insert (1).ogg','ntf_modular/sound/misc/mat/insert (2).ogg')), 20, TRUE, 7, ignore_walls = FALSE)

/datum/contact_action/force_eye_contact/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(target.contact.do_message_signature("[type]"))
		target.visible_message(target.contact.spanify_force("[target] [target.contact.get_generic_force_adjective()] presses [user]'s eye."))
	playsound(user, 'ntf_modular/sound/misc/mat/segso.ogg', 50, TRUE, 5, ignore_walls = FALSE)

	var/flags = user.client?.prefs.contact_pref_flags
	target.contact.perform_contact_action(target, 2, 0, TRUE)
	if(target.contact.check_active_outflow())
		target.visible_message(span_love("[user] makes contact with [target]."))
		if(ishuman(user))
			if(flags & CONTACTPREF_ROUGH_CONTACT)
				var/mob/living/carbon/human/H = user
				var/datum/internal_organ/eyes/E = H.get_organ_slot(ORGAN_SLOT_EYES)
				E.take_damage(rand(2, 4), TRUE)

				if(E.damage >= E.min_broken_damage)
					to_chat(H, span_danger("Your eye can't see anything!"))
					user.blur_eyes(1)
				else if (E.damage >= E.min_bruised_damage)
					to_chat(H, span_warning("Your eye is really starting to hurt. This can't be good for you!"))
					H.blur_eyes(5)
				else
					to_chat(H, span_warning("Your eye hurts!"))
		user.reagents.add_reagent(/datum/reagent/medicine/imidazoline, 8, safety = TRUE) //guess fluid heals your eye
		target.contact.fluid_into(FALSE, user)
		if(isxeno(target))
			var/mob/living/carbon/xenomorph/X = target
			X.impregify(user, OPENING_EYE)

	var/datum/contact_controller/sc = target.contact
	if(target.contact.considered_limp())
		target.contact.perform_contact_action(user, 1.2, 3, FALSE)
	else
		target.contact.perform_contact_action(user, 2.4, 7, FALSE)
	if(flags & CONTACTPREF_ROUGH_CONTACT)
		if(ishuman(user))
			if(flags & CONTACTPREF_ROUGH_CONTACT)
				if(sc.force > CONTACT_FORCE_HIGH)
					if(ishuman(user))
						if(flags & CONTACTPREF_ROUGH_CONTACT)
							var/mob/living/carbon/human/H = user
							var/datum/internal_organ/eyes/E = H.get_organ_slot(ORGAN_SLOT_EYES)
							E.take_damage(1, TRUE)
							if(prob(5))
								if(E.damage >= E.min_broken_damage)
									to_chat(H, span_danger("Your eye can't see anything!"))
									user.blur_eyes(1)
								else if (E.damage >= E.min_bruised_damage)
									to_chat(H, span_warning("Your eye is really starting to hurt. This can't be good for you!"))
									H.blur_eyes(5)
								else
									to_chat(H, span_warning("Your eye hurts!"))
				if(sc.force > CONTACT_FORCE_HIGH)
					if(prob(15))
						to_chat(target, span_warning("I feel something squish against my tip..."))
						user.adjustBrainLoss(0.2)
	user.contact.handle_passive_outflow(target)

/datum/contact_action/force_eye_contact/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	target.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/force_eye_contact/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(target.contact.finished_check())
		return TRUE
	return FALSE