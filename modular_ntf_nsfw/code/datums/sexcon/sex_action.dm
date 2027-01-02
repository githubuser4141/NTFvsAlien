/datum/sex_action
	var/abstract_type = /datum/sex_action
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
	///determines if it's heal-sex, only partnered sex can heal, masturbation wont work.
	var/heal_sex = TRUE
	/// TGUI button color used when this action is listed in the mob interaction panel.
	var/menu_color = "pink"
	/// Lower values appear earlier in the mob interaction panel.
	var/menu_priority = 50
	/// Anatomy requirements checked by the controller before an action can start.
	var/require_user_penis = FALSE
	var/require_target_penis = FALSE
	var/require_user_vagina = FALSE
	var/require_target_vagina = FALSE
	var/require_user_breasts = FALSE
	var/require_target_breasts = FALSE
	var/require_user_testicles = FALSE
	var/require_target_testicles = FALSE
	var/require_user_tail = FALSE
	var/require_target_tail = FALSE
	/// Butt requirement used by the ported spanking action (NTF humans have human.ass / human.ass_size).
	var/require_target_ass = FALSE
	var/require_target_ass_exposed = TRUE
	/// Whether the matching required anatomy must also be visible/usable through clothing.
	var/require_user_penis_exposed = TRUE
	var/require_target_penis_exposed = TRUE
	var/require_user_vagina_exposed = TRUE
	var/require_target_vagina_exposed = TRUE
	var/require_user_breasts_exposed = TRUE
	var/require_target_breasts_exposed = TRUE
	var/require_user_testicles_exposed = TRUE
	var/require_target_testicles_exposed = TRUE

/datum/sex_action/proc/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	return TRUE

/datum/sex_action/proc/meets_anatomy_requirements(mob/living/carbon/user, mob/living/carbon/target)
	if(require_user_penis && !user.sexcon_has_penis(require_user_penis_exposed))
		return FALSE
	if(require_target_penis && !target.sexcon_has_penis(require_target_penis_exposed))
		return FALSE
	if(require_user_vagina && !user.sexcon_has_vagina(require_user_vagina_exposed))
		return FALSE
	if(require_target_vagina && !target.sexcon_has_vagina(require_target_vagina_exposed))
		return FALSE
	if(require_user_breasts && !user.sexcon_has_breasts(require_user_breasts_exposed))
		return FALSE
	if(require_target_breasts && !target.sexcon_has_breasts(require_target_breasts_exposed))
		return FALSE
	if(require_user_testicles && !user.sexcon_has_testicles(require_user_testicles_exposed))
		return FALSE
	if(require_target_testicles && !target.sexcon_has_testicles(require_target_testicles_exposed))
		return FALSE
	if(require_user_tail && !user.sexcon_has_tail())
		return FALSE
	if(require_target_tail && !target.sexcon_has_tail())
		return FALSE
	if(require_target_ass && !target.sexcon_has_ass(require_target_ass_exposed))
		return FALSE
	return TRUE

/datum/sex_action/proc/is_unavailable_due_to_parts(mob/living/carbon/user, mob/living/carbon/target)
	return !meets_anatomy_requirements(user, target)

/datum/sex_action/proc/on_start(mob/living/carbon/user, mob/living/carbon/target)

/datum/sex_action/proc/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	return

/datum/sex_action/proc/on_finish(mob/living/carbon/user, mob/living/carbon/target)

/datum/sex_action/proc/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	return FALSE

/datum/sex_action/proc/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	return TRUE

/datum/sex_action/proc/can_heal(mob/living/carbon/user, mob/living/carbon/target, mob/living/action_target)
	return heal_sex

/mob/living/proc/sexcon_has_penis(require_exposed = FALSE)
	if(ishuman(src))
		var/mob/living/carbon/human/human = src
		if(!(human.gender == MALE || !!human.cock))
			return FALSE
		return !require_exposed || human.sexcon_part_exposed("cock")
	if(isxeno(src))
		var/mob/living/carbon/xenomorph/xeno = src
		return xeno.client?.prefs?.xenogender >= 3
	return gender == MALE

/mob/living/proc/sexcon_has_vagina(require_exposed = FALSE)
	if(ishuman(src))
		var/mob/living/carbon/human/human = src
		if(!(human.gender == FEMALE || !!human.vagina))
			return FALSE
		return !require_exposed || human.sexcon_part_exposed("vagina")
	if(isxeno(src))
		var/mob/living/carbon/xenomorph/xeno = src
		return xeno.client?.prefs?.xenogender == 2 || xeno.client?.prefs?.xenogender == 4
	return gender == FEMALE

/mob/living/proc/sexcon_has_breasts(require_exposed = FALSE)
	if(ishuman(src))
		var/mob/living/carbon/human/human = src
		if(!(!!human.boobs && human.boobs_size > 0))
			return FALSE
		return !require_exposed || human.sexcon_part_exposed("boobs")
	if(isxeno(src))
		var/mob/living/carbon/xenomorph/xeno = src
		return xeno.client?.prefs?.xenogender == 2 || xeno.client?.prefs?.xenogender == 4
	return gender == FEMALE

/mob/living/proc/sexcon_has_testicles(require_exposed = FALSE)
	if(ishuman(src))
		var/mob/living/carbon/human/human = src
		if(!(!!human.testicles && human.testicles_size > 0))
			return FALSE
		return !require_exposed || human.sexcon_part_exposed("testicles")
	if(isxeno(src))
		var/mob/living/carbon/xenomorph/xeno = src
		return xeno.client?.prefs?.xenogender >= 3
	return gender == MALE

/mob/living/proc/sexcon_has_tail()
	if(ishuman(src))
		var/mob/living/carbon/human/human = src
		return (human.tail && human.tail != "None") || human.has_taur_body()
	return isxeno(src)

/mob/living/proc/sexcon_has_ass(require_exposed = FALSE)
	if(ishuman(src))
		var/mob/living/carbon/human/human = src
		if(!(human.ass || human.ass_size > 0))
			return FALSE
		return !require_exposed || human.sexcon_part_exposed("ass")
	return TRUE

/// Visible non-human ears chosen in the character creator count as sensitive for the ported ear play.
/mob/living/proc/sexcon_has_sensitive_ears()
	if(ishuman(src))
		var/mob/living/carbon/human/human = src
		return human.ears && human.ears != "None"
	return FALSE

/datum/sex_action/vaginal_sex
	require_user_penis = TRUE
	require_target_vagina = TRUE

/datum/sex_action/vaginal_ride_sex
	require_user_vagina = TRUE
	require_target_penis = TRUE

/datum/sex_action/anal_sex
	require_user_penis = TRUE

/datum/sex_action/anal_ride_sex
	require_target_penis = TRUE

/datum/sex_action/throat_sex
	require_user_penis = TRUE

/datum/sex_action/ear_sex
	require_user_penis = TRUE

/datum/sex_action/force_ear_sex
	require_target_penis = TRUE

/datum/sex_action/nipple_sex
	require_user_penis = TRUE
	require_target_breasts = TRUE

/datum/sex_action/force_nipple_sex
	require_user_breasts = TRUE
	require_target_penis = TRUE

/datum/sex_action/blowjob
	require_target_penis = TRUE

/datum/sex_action/force_blowjob
	require_user_penis = TRUE

/datum/sex_action/suck_balls
	require_target_testicles = TRUE

/datum/sex_action/force_suck_balls
	require_user_testicles = TRUE

/datum/sex_action/suck_nipples
	require_target_breasts = TRUE

/datum/sex_action/force_suck_nipples
	require_user_breasts = TRUE

/datum/sex_action/cunnilingus
	require_target_vagina = TRUE

/datum/sex_action/force_cunnilingus
	require_user_vagina = TRUE

/datum/sex_action/crotch_nuzzle
	require_target_vagina = TRUE

/datum/sex_action/force_crotch_nuzzle
	require_user_vagina = TRUE

/datum/sex_action/facesitting
	require_user_vagina = TRUE

/datum/sex_action/facesittingtwo
	require_target_vagina = TRUE

/datum/sex_action/scissoring
	require_user_vagina = TRUE
	require_target_vagina = TRUE

/datum/sex_action/masturbate_vagina
	require_user_vagina = TRUE

/datum/sex_action/masturbate_other_vagina
	require_target_vagina = TRUE

/datum/sex_action/masturbate_penis
	require_user_penis = TRUE

/datum/sex_action/masturbate_penis_over
	require_user_penis = TRUE

/datum/sex_action/masturbate_penis_other
	require_target_penis = TRUE

/datum/sex_action/masturbate_breasts
	require_user_breasts = TRUE

/datum/sex_action/masturbate_other_breasts
	require_target_breasts = TRUE

/datum/sex_action/titjob
	require_user_penis = TRUE
	require_target_breasts = TRUE

/datum/sex_action/thighjob
	require_user_penis = TRUE

/datum/sex_action/force_thighjob
	require_target_penis = TRUE

/datum/sex_action/footjob
	require_target_penis = TRUE

/datum/sex_action/force_footjob
	require_user_penis = TRUE

/datum/sex_action/frotting
	require_user_penis = TRUE
	require_target_penis = TRUE

/datum/sex_action/tailpegging_anal
	require_user_tail = TRUE

/datum/sex_action/tailpegging_vaginal
	require_user_tail = TRUE
	require_target_vagina = TRUE

/datum/sex_action/force_milk_genitals
	require_target_penis = TRUE

/datum/sex_action/force_milk_tits
	require_target_breasts = TRUE

/datum/sex_action/eye_sex
	require_user_penis = TRUE

/datum/sex_action/force_eye_sex
	require_target_penis = TRUE

// ---- Helpers shared by the Rivermist-ported actions ------------------------
// Source: .rivermist-ref/modular_rmh/modular/sex_sounds/sex_sounds.dm.
// Reference clips are not shipped by NTF, so these reuse the module's existing
// sounds plus base-game sounds that are always available.

/// Slap/spank clip for the ported impact actions, chosen from the acting
/// controller's force setting. Callers should pass `user.sexcon.force`; the
/// mid default keeps no-argument calls working. Actions are singletons in
/// GLOB.sex_actions, so they deliberately hold no force state of their own.
/datum/sex_action/proc/sexcon_get_slap_sound(kind = "spank", applied_force = SEX_FORCE_MID)
	switch(kind)
		if("spank")
			if(applied_force >= SEX_FORCE_HIGH)
				return 'sound/weapons/banjoslap.ogg'
			return 'sound/misc/clap.ogg'
		if("clap")
			return 'sound/misc/clap.ogg'
		if("balls")
			if(applied_force >= SEX_FORCE_HIGH)
				return 'sound/weapons/banjoslap.ogg'
			return 'sound/weapons/tap.ogg'
	return 'sound/misc/clap.ogg'

/// Rubbing/fingering clip for the ported touch actions.
/datum/sex_action/proc/sexcon_get_rub_sound(kind = "finger")
	switch(kind)
		if("fap")
			return 'modular_ntf_nsfw/sound/misc/mat/fap.ogg'
		if("skin")
			return pick('sound/effects/rustle1.ogg', 'sound/effects/rustle2.ogg')
	return 'modular_ntf_nsfw/sound/misc/mat/fingering.ogg'

/// Plays one already-selected clip at the target atom.
/datum/sex_action/proc/sexcon_play_sound(mob/living/at, asset, vol = 30)
	if(!at || !asset)
		return
	playsound(at, asset, vol, TRUE, -2, ignore_walls = FALSE)

/// Plays a mouth/contact clip for the ported actions from assets NTF already ships.
/datum/sex_action/proc/sexcon_play_mouth_sound(mob/living/at, kind = "kiss", vol = 25)
	if(!at)
		return
	if(kind == "kiss")
		playsound(at, pick('sound/effects/rustle1.ogg', 'sound/effects/rustle2.ogg'), vol, TRUE, -2, ignore_walls = FALSE)
		return
	at.make_sucking_noise()
