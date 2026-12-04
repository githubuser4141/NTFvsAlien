/datum/contact_action
	var/abstract_type = /datum/contact_action
	var/name = "Zodomize"
	/// Time to do the act, modified by up to 2.5x speed by the speed toggle
	var/do_time = 3.3 SECONDS
	/// Whether the act is continous and will be done on repeat
	var/continous = TRUE
	/// Stamina cost per action, modified by up to 2.5x cost by the force toggle
	var/stamina_cost = 0.5
	/// Whether the action requires both participants to be on the same tile
	var/check_same_tile = FALSE //changing this to false by request, just use it if it really needs to be in same tile -- vide
	/// Whether the action requires the user to be adjacent to their target.
	var/check_proximity = TRUE
	/// Whether the same tile check can be bypassed by an aggro grab on the person
	var/aggro_grab_instead_same_tile = TRUE
	/// Whether the action is forbidden from being done while incapacitated (stun, handcuffed)
	var/check_incapacitated = TRUE
	/// Whether the action requires an aggressive grab on the victim
	var/require_grab = FALSE
	/// If a grab is required, this is the required state of it
	var/required_grab_state = GRAB_AGGRESSIVE
	///determines if it's heal-contact, only partnered contact can heal, stroking wont work.
	var/heal_contact = TRUE
	/// TGUI button color used when this action is listed in the mob interaction panel.
	var/menu_color = "pink"
	/// Lower values appear earlier in the mob interaction panel.
	var/menu_priority = 50
	/// Anatomy requirements checked by the controller before an action can start.
	var/require_user_protrusion = FALSE
	var/require_target_protrusion = FALSE
	var/require_user_canal = FALSE
	var/require_target_canal = FALSE
	var/require_user_mammaries = FALSE
	var/require_target_mammaries = FALSE
	var/require_user_gonads = FALSE
	var/require_target_gonads = FALSE
	var/require_user_tail = FALSE
	var/require_target_tail = FALSE
	/// Whether the matching required anatomy must also be visible/usable through clothing.
	var/require_user_protrusion_exposed = TRUE
	var/require_target_protrusion_exposed = TRUE
	var/require_user_canal_exposed = TRUE
	var/require_target_canal_exposed = TRUE
	var/require_user_mammaries_exposed = TRUE
	var/require_target_mammaries_exposed = TRUE
	var/require_user_gonads_exposed = TRUE
	var/require_target_gonads_exposed = TRUE

/datum/contact_action/proc/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	return TRUE

/datum/contact_action/proc/meets_anatomy_requirements(mob/living/carbon/user, mob/living/carbon/target)
	if(require_user_protrusion && !user.contact_has_protrusion(require_user_protrusion_exposed))
		return FALSE
	if(require_target_protrusion && !target.contact_has_protrusion(require_target_protrusion_exposed))
		return FALSE
	if(require_user_canal && !user.contact_has_canal(require_user_canal_exposed))
		return FALSE
	if(require_target_canal && !target.contact_has_canal(require_target_canal_exposed))
		return FALSE
	if(require_user_mammaries && !user.contact_has_mammaries(require_user_mammaries_exposed))
		return FALSE
	if(require_target_mammaries && !target.contact_has_mammaries(require_target_mammaries_exposed))
		return FALSE
	if(require_user_gonads && !user.contact_has_gonads(require_user_gonads_exposed))
		return FALSE
	if(require_target_gonads && !target.contact_has_gonads(require_target_gonads_exposed))
		return FALSE
	if(require_user_tail && !user.contact_has_tail())
		return FALSE
	if(require_target_tail && !target.contact_has_tail())
		return FALSE
	return TRUE

/datum/contact_action/proc/is_unavailable_due_to_parts(mob/living/carbon/user, mob/living/carbon/target)
	return !meets_anatomy_requirements(user, target)

/datum/contact_action/proc/on_start(mob/living/carbon/user, mob/living/carbon/target)

/datum/contact_action/proc/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	return

/datum/contact_action/proc/on_finish(mob/living/carbon/user, mob/living/carbon/target)

/datum/contact_action/proc/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	return FALSE

/datum/contact_action/proc/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	return TRUE

/datum/contact_action/proc/can_heal(mob/living/carbon/user, mob/living/carbon/target, mob/living/action_target)
	return heal_contact

/mob/living/proc/contact_has_protrusion(require_exposed = FALSE)
	if(ishuman(src))
		var/mob/living/carbon/human/human = src
		if(!(human.gender == MALE || !!human.protrusion))
			return FALSE
		return !require_exposed || human.contact_part_exposed("protrusion")
	if(isxeno(src))
		var/mob/living/carbon/xenomorph/xeno = src
		return xeno.client?.prefs?.xenogender >= 3
	return gender == MALE

/mob/living/proc/contact_has_canal(require_exposed = FALSE)
	if(ishuman(src))
		var/mob/living/carbon/human/human = src
		if(!(human.gender == FEMALE || !!human.canal))
			return FALSE
		return !require_exposed || human.contact_part_exposed("canal")
	if(isxeno(src))
		var/mob/living/carbon/xenomorph/xeno = src
		return xeno.client?.prefs?.xenogender == 2 || xeno.client?.prefs?.xenogender == 4
	return gender == FEMALE

/mob/living/proc/contact_has_mammaries(require_exposed = FALSE)
	if(ishuman(src))
		var/mob/living/carbon/human/human = src
		if(!(!!human.mammaries && human.mammaries_size > 0))
			return FALSE
		return !require_exposed || human.contact_part_exposed("mammaries")
	if(isxeno(src))
		var/mob/living/carbon/xenomorph/xeno = src
		return xeno.client?.prefs?.xenogender == 2 || xeno.client?.prefs?.xenogender == 4
	return gender == FEMALE

/mob/living/proc/contact_has_gonads(require_exposed = FALSE)
	if(ishuman(src))
		var/mob/living/carbon/human/human = src
		if(!(!!human.gonads && human.gonads_size > 0))
			return FALSE
		return !require_exposed || human.contact_part_exposed("gonads")
	if(isxeno(src))
		var/mob/living/carbon/xenomorph/xeno = src
		return xeno.client?.prefs?.xenogender >= 3
	return gender == MALE

/mob/living/proc/contact_has_tail()
	if(ishuman(src))
		var/mob/living/carbon/human/human = src
		return (human.tail && human.tail != "None") || human.has_centaur_body()
	return isxeno(src)

/datum/contact_action/front_contact
	require_user_protrusion = TRUE
	require_target_canal = TRUE

/datum/contact_action/front_ride_contact
	require_user_canal = TRUE
	require_target_protrusion = TRUE

/datum/contact_action/posterior_contact
	require_user_protrusion = TRUE

/datum/contact_action/posterior_ride_contact
	require_target_protrusion = TRUE

/datum/contact_action/throat_contact
	require_user_protrusion = TRUE

/datum/contact_action/ear_contact
	require_user_protrusion = TRUE

/datum/contact_action/contact_alt_ear
	require_target_protrusion = TRUE

/datum/contact_action/chest_press_alt
	require_user_protrusion = TRUE
	require_target_mammaries = TRUE

/datum/contact_action/contact_alt_chest_2
	require_user_mammaries = TRUE
	require_target_protrusion = TRUE

/datum/contact_action/mouthcontact
	require_target_protrusion = TRUE

/datum/contact_action/contact_alt_mouth
	require_user_protrusion = TRUE

/datum/contact_action/lower_contact
	require_target_gonads = TRUE

/datum/contact_action/contact_alt_lower
	require_user_gonads = TRUE

/datum/contact_action/chest_contact
	require_target_mammaries = TRUE

/datum/contact_action/contact_alt_chest
	require_user_mammaries = TRUE

/datum/contact_action/frontmouth
	require_target_canal = TRUE

/datum/contact_action/contact_alt_mouth_front
	require_user_canal = TRUE

/datum/contact_action/lower_nuzzle
	require_target_canal = TRUE

/datum/contact_action/contact_alt_lower_2
	require_user_canal = TRUE

/datum/contact_action/facecontact
	require_user_canal = TRUE

/datum/contact_action/face_contacttwo
	require_target_canal = TRUE

/datum/contact_action/legcross
	require_user_canal = TRUE
	require_target_canal = TRUE

/datum/contact_action/manual_front
	require_user_canal = TRUE

/datum/contact_action/manual_front_other
	require_target_canal = TRUE

/datum/contact_action/manual
	require_user_protrusion = TRUE

/datum/contact_action/manual_over
	require_user_protrusion = TRUE

/datum/contact_action/manual_other
	require_target_protrusion = TRUE

/datum/contact_action/manual_chest
	require_user_mammaries = TRUE

/datum/contact_action/manual_chest_other
	require_target_mammaries = TRUE

/datum/contact_action/chest_press
	require_user_protrusion = TRUE
	require_target_mammaries = TRUE

/datum/contact_action/legcontact
	require_user_protrusion = TRUE

/datum/contact_action/contact_alt_leg
	require_target_protrusion = TRUE

/datum/contact_action/footcontact
	require_target_protrusion = TRUE

/datum/contact_action/contact_alt_foot_2
	require_user_protrusion = TRUE

/datum/contact_action/bodypress
	require_user_protrusion = TRUE
	require_target_protrusion = TRUE

/datum/contact_action/tailcontact_posterior
	require_user_tail = TRUE

/datum/contact_action/tailcontact_front
	require_user_tail = TRUE
	require_target_canal = TRUE

/datum/contact_action/contact_alt_drain
	require_target_protrusion = TRUE

/datum/contact_action/contact_alt_drain_chest
	require_target_mammaries = TRUE

/datum/contact_action/eye_contact
	require_user_protrusion = TRUE

/datum/contact_action/contact_alt_eye
	require_target_protrusion = TRUE