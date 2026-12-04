/datum/censoringforaiaction/force_armpit_nuzzle
	name = "Force them against armpit"
	require_grab = TRUE
	stamina_cost = 1.0
	heal_sex = FALSE


/datum/censoringforaiaction/force_armpit_nuzzle/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/force_armpit_nuzzle/can_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/force_armpit_nuzzle/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] forces [target]'s head against [user.p_their()] armpit!"))

/datum/censoringforaiaction/force_armpit_nuzzle/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.moocon.do_message_signature("[type]", FALSE))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] forces [target] to nuzzle [user.p_their()]  armpit."))
	do_thrust_animate(target, user)

	user.moocon.perform_censoringforaiaction(user, 0.5, 0, TRUE)
	target.moocon.handle_passive_ejaculation(user)

/datum/censoringforaiaction/force_armpit_nuzzle/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] pulls [target]'s head away from [user.p_their()] armpit."))

/datum/censoringforaiaction/force_armpit_nuzzle/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.moocon.finished_check())
		return TRUE
	return FALSE
