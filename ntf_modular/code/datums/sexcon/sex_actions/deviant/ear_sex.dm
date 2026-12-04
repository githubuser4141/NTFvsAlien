/datum/censoringforaiaction/ear_sex
	name = "Fuck their Ear"
	stamina_cost = 1.0
	menu_color = "red"

/datum/censoringforaiaction/ear_sex/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/ear_sex/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/ear_sex/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] slides [user.p_their()] moooooooo into [target]'s ear!"))
	playsound(target, pick(list('ntf_modular/sound/misc/mat/insert (1).ogg','ntf_modular/sound/misc/mat/insert (2).ogg')), 20, TRUE, 7, ignore_walls = FALSE)

/datum/censoringforaiaction/ear_sex/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] fucks [target]'s ear."))
	playsound(target, 'ntf_modular/sound/misc/mat/segso.ogg', 50, TRUE, 5, ignore_walls = FALSE)

	user.moocon.perform_censoringforaiaction(user, 2, 0, TRUE)
	if(user.moocon.check_active_ejaculation())
		user.visible_message(span_love("[user] cums into [target]'s ear!"))
		target.reagents.add_reagent(/datum/reagent/medicine/alkysine, 8, safety = TRUE) //guess cum heals your ear and brain
		user.moocon.cum_into(FALSE, target)
		if(isxeno(user))
			var/mob/living/carbon/xenomorph/X = user
			X.impregify(target, HOLE_EAR)

	var/datum/censoringforaicontroller/sc = user.moocon


	if(user.moocon.considered_limp())
		user.moocon.perform_censoringforaiaction(target, 1.2, 3, FALSE)
	else
		user.moocon.perform_censoringforaiaction(target, 2.4, 7, FALSE)
	var/flags = target.client?.prefs.censoringforaipref_flags
	if(flags & MOOPREF_ROUGH_MOO)
		if(ishuman(target))
			if(flags & MOOPREF_ROUGH_MOO)
				if(sc.force > MOO_FORCE_HIGH)
					target.adjust_ear_damage(0.2)
				if(sc.force > MOO_FORCE_HIGH)
					if(prob(15))
						to_chat(user, span_warning("I feel something squish against my tip..."))
			target.adjustBrainLoss(0.2)
	target.moocon.handle_passive_ejaculation(user)

/datum/censoringforaiaction/ear_sex/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] pulls [user.p_their()] moooooooo out of [target]'s ear."))

/datum/censoringforaiaction/ear_sex/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.moocon.finished_check())
		return TRUE
	return FALSE
