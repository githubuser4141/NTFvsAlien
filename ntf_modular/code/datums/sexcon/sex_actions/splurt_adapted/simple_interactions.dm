/proc/sexcon_interaction_message(message, mob/living/user, mob/living/target)
	if(!message)
		return null
	. = replacetext(message, "%USER%", "[user]")
	. = replacetext(., "%TARGET%", "[target]")
	. = replacetext(., "%USER_THEIR%", "[user.p_their()]")
	. = replacetext(., "%TARGET_THEIR%", "[target.p_their()]")

/mob/living/proc/sexcon_has_knotted_bull(require_exposed = FALSE)
	if(isxeno(src))
		return sexcon_has_bull(require_exposed)
	if(!ishuman(src))
		return FALSE
	var/mob/living/carbon/human/human = src
	return (human.moooooooo in list("knotted", "barbknot", "hemiknot")) && (!require_exposed || human.sexcon_part_exposed("moooooooo"))

/mob/living/proc/sexcon_flared(require_exposed = FALSE)
	if(isxeno(src))
		return sexcon_has_bull(require_exposed)
	if(!ishuman(src))
		return FALSE
	var/mob/living/carbon/human/human = src
	return human.moooooooo == "flared" && (!require_exposed || human.sexcon_part_exposed("moooooooo"))

#define MOOCON_CUTE_INTERACTION_COLOR "blue"
#define MOOCON_CUTE_INTERACTION_PRIORITY 0
#define MOOCON_TOUCH_INTERACTION_SOUNDS list('sound/weapons/tap.ogg', 'sound/effects/rustle1.ogg', 'sound/effects/rustle2.ogg')
#define MOOCON_SLAP_INTERACTION_SOUNDS list('sound/weapons/banjoslap.ogg', 'sound/weapons/punchmiss.ogg')
#define MOOCON_WET_INTERACTION_SOUNDS list('ntf_modular/sound/misc/mat/fingering.ogg', 'ntf_modular/sound/misc/mat/segso.ogg')
#define MOOCON_HAND_INTERACTION_SOUNDS list('ntf_modular/sound/misc/mat/fingering.ogg')

/datum/censoringforaiaction/simple_interaction
	abstract_type = /datum/censoringforaiaction/simple_interaction
	continous = FALSE
	stamina_cost = 0.1
	check_incapacitated = FALSE
	heal_sex = TRUE
	var/start_message
	var/perform_message
	var/finish_message
	var/user_arousal = 0
	var/target_arousal = 0
	var/user_pain = 0
	var/target_pain = 0
	var/allow_self = FALSE
	var/self_only = FALSE
	var/require_user_knot = FALSE
	var/require_target_knot = FALSE
	var/require_user_flare = FALSE
	var/require_target_flare = FALSE
	var/require_user_knot_exposed = TRUE
	var/require_target_knot_exposed = TRUE
	var/require_user_flare_exposed = TRUE
	var/require_target_flare_exposed = TRUE
	var/perform_sound = TRUE
	var/perform_sucking_noise = FALSE
	var/message_signature_effects = TRUE
	var/list/perform_sounds
	var/perform_sound_volume = 20
	var/replaced_by_base_action = FALSE
	var/quick_heal_requires_target_pref = TRUE
	var/penetrative = FALSE
	var/user_penetrative = FALSE
	var/target_hole = null

/datum/censoringforaiaction/simple_interaction/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(replaced_by_base_action)
		return FALSE
	if(self_only)
		return user == target
	if(!allow_self && user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/simple_interaction/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(self_only && user != target)
		return FALSE
	if(!allow_self && user == target)
		return FALSE
	if(require_user_knot && !user.sexcon_has_knotted_bull(require_user_knot_exposed))
		return FALSE
	if(require_target_knot && !target.sexcon_has_knotted_bull(require_target_knot_exposed))
		return FALSE
	if(require_user_flare && !user.sexcon_flared(require_user_flare_exposed))
		return FALSE
	if(require_target_flare && !target.sexcon_flared(require_target_flare_exposed))
		return FALSE
	return TRUE

/datum/censoringforaiaction/simple_interaction/is_unavailable_due_to_parts(mob/living/carbon/user, mob/living/carbon/target)
	if(!meets_anatomy_requirements(user, target))
		return TRUE
	if(require_user_knot && !user.sexcon_has_knotted_bull(require_user_knot_exposed))
		return TRUE
	if(require_target_knot && !target.sexcon_has_knotted_bull(require_target_knot_exposed))
		return TRUE
	if(require_user_flare && !user.sexcon_flared(require_user_flare_exposed))
		return TRUE
	if(require_target_flare && !target.sexcon_flared(require_target_flare_exposed))
		return TRUE
	return FALSE

/datum/censoringforaiaction/simple_interaction/proc/get_perform_sounds()
	if(length(perform_sounds))
		return perform_sounds
	if(continous || user_arousal >= 4 || target_arousal >= 4)
		return MOOCON_WET_INTERACTION_SOUNDS
	return MOOCON_TOUCH_INTERACTION_SOUNDS

/datum/censoringforaiaction/simple_interaction/proc/play_perform_sound(mob/living/carbon/user)
	if(!perform_sound)
		return
	if(perform_sucking_noise)
		user.make_sucking_noise()
		return
	var/list/sounds = get_perform_sounds()
	if(!length(sounds))
		return
	playsound(user, pick(sounds), perform_sound_volume, TRUE, 5, ignore_walls = FALSE)

/datum/censoringforaiaction/simple_interaction/on_start(mob/living/carbon/user, mob/living/carbon/target)
	var/message = sexcon_interaction_message(start_message, user, target)
	if(message)
		user.visible_message(span_warning(message))

/datum/censoringforaiaction/simple_interaction/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	var/message = sexcon_interaction_message(perform_message, user, target)
	if(message && user.moocon.do_message_signature("[type]", message_signature_effects))
		user.visible_message(user.moocon.spanify_force(message))
	play_perform_sound(user)
	if(user_arousal || user_pain)
		user.moocon.perform_censoringforaiaction(user, user_arousal, user_pain, TRUE)
		user.moocon.handle_passive_ejaculation(user)
	if((target_arousal || target_pain) && target != user)
		user.moocon.perform_censoringforaiaction(target, target_arousal, target_pain, FALSE)
		target.moocon.handle_passive_ejaculation(user)

/datum/censoringforaiaction/simple_interaction/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	var/message = sexcon_interaction_message(finish_message, user, target)
	if(message)
		user.visible_message(span_warning(message))
	if(isxeno(user) && penetrative) //assumed male xeno -> human
		var/mob/living/carbon/xenomorph/X = user
		X.impregify(target, target_hole)
	if(isxeno(user) && user_penetrative) //rider xeno -> human
		var/mob/living/carbon/xenomorph/X = user
		X.xenoimpregify(target)
	if(isxeno(target) && penetrative) //human male -> xeno
		var/mob/living/carbon/xenomorph/X = target
		X.xenoimpregify(target)
	if(isxeno(target) && user_penetrative) //human female -> xeno
		var/mob/living/carbon/xenomorph/X = user
		X.impregify(user, target_hole)

/datum/censoringforaiaction/simple_interaction/can_heal(mob/living/carbon/user, mob/living/carbon/target, mob/living/action_target)
	if(quick_heal_requires_target_pref \
		&& user?.moocon?.drain_style == MOO_DRAIN_STYLE_HEAL_TARGET \
		&& action_target?.mind \
		&& !(action_target.client?.prefs.censoringforaipref_flags & MOOPREF_QUICK_MOO_HEAL))
		return FALSE
	return ..()

/datum/censoringforaiaction/simple_interaction/cheer
	name = "Cheer"
	check_proximity = FALSE
	menu_color = MOOCON_CUTE_INTERACTION_COLOR
	menu_priority = MOOCON_CUTE_INTERACTION_PRIORITY
	perform_sound = FALSE
	perform_message = "%USER% cheers %TARGET% on."

/datum/censoringforaiaction/simple_interaction/beckon
	name = "Beckon"
	check_proximity = FALSE
	menu_color = MOOCON_CUTE_INTERACTION_COLOR
	menu_priority = MOOCON_CUTE_INTERACTION_PRIORITY
	perform_sound = FALSE
	perform_message = "%USER% beckons %TARGET% closer."

/datum/censoringforaiaction/simple_interaction/salute
	name = "Salute"
	check_proximity = FALSE
	menu_color = MOOCON_CUTE_INTERACTION_COLOR
	menu_priority = MOOCON_CUTE_INTERACTION_PRIORITY
	perform_sound = FALSE
	perform_message = "%USER% salutes %TARGET%."

/datum/censoringforaiaction/simple_interaction/tail_hug
	name = "Tail Hug"
	require_user_tail = TRUE
	menu_color = MOOCON_CUTE_INTERACTION_COLOR
	menu_priority = MOOCON_CUTE_INTERACTION_PRIORITY
	perform_sound = FALSE
	perform_message = "%USER% wraps %USER_THEIR% tail around %TARGET% in a gentle hug."

/datum/censoringforaiaction/simple_interaction/tail_pet
	name = "Tail Pet"
	require_user_tail = TRUE
	menu_color = MOOCON_CUTE_INTERACTION_COLOR
	menu_priority = MOOCON_CUTE_INTERACTION_PRIORITY
	perform_sound = FALSE
	perform_message = "%USER% gently pets %TARGET% with %USER_THEIR% tail."

/datum/censoringforaiaction/simple_interaction/tail_intertwine
	name = "Tail Intertwine"
	require_user_tail = TRUE
	require_target_tail = TRUE
	menu_color = MOOCON_CUTE_INTERACTION_COLOR
	menu_priority = MOOCON_CUTE_INTERACTION_PRIORITY
	perform_sound = FALSE
	perform_message = "%USER% intertwines %USER_THEIR% tail with %TARGET%'s tail."

/datum/censoringforaiaction/simple_interaction/self_tail_hug
	name = "Self-Tail Hug"
	require_user_tail = TRUE
	allow_self = TRUE
	self_only = TRUE
	menu_color = MOOCON_CUTE_INTERACTION_COLOR
	menu_priority = MOOCON_CUTE_INTERACTION_PRIORITY
	perform_sound = FALSE
	perform_message = "%USER% curls up and hugs %USER_THEIR% own tail."

/datum/censoringforaiaction/simple_interaction/kiss
	name = "Kiss"
	continous = TRUE
	perform_sound = FALSE
	heal_sex = FALSE

/datum/censoringforaiaction/simple_interaction/kiss/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] leans in close to [target]..."))

/datum/censoringforaiaction/simple_interaction/kiss/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] kisses [target]."))
	user.make_sucking_noise()

	user.moocon.perform_censoringforaiaction(user, 0.5, 0, TRUE)
	user.moocon.handle_passive_ejaculation(user)
	user.moocon.perform_censoringforaiaction(target, 0.5, 0, TRUE)
	target.moocon.handle_passive_ejaculation(user)

/datum/censoringforaiaction/simple_interaction/kiss/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops kissing [target]."))

/datum/censoringforaiaction/simple_interaction/kiss/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(target.moocon.finished_check())
		return TRUE
	return FALSE

/datum/censoringforaiaction/simple_interaction/grope_ass
	name = "Grope Ass"
	perform_message = "%USER% gropes %TARGET%'s ass."
	user_arousal = 3
	target_arousal = 3
	heal_sex = FALSE

/datum/censoringforaiaction/simple_interaction/slap_ass
	name = "Slap Ass"
	perform_sound = FALSE
	perform_message = "%USER% slaps %TARGET%'s ass."
	user_arousal = 2
	target_pain = 10
	heal_sex = FALSE

/datum/censoringforaiaction/simple_interaction/handjob
	name = "Handjob"
	require_target_bull = TRUE
	continous = TRUE
	replaced_by_base_action = TRUE
	start_message = "%USER% reaches for %TARGET%'s moooooooo."
	perform_message = "%USER% strokes %TARGET%'s moooooooo with %USER_THEIR% hand."
	finish_message = "%USER% stops stroking %TARGET%."
	user_arousal = 3
	target_arousal = 8

/datum/censoringforaiaction/simple_interaction/mount_noped
	name = "Mount (moocow)"
	require_user_noped = TRUE
	require_target_bull = TRUE
	continous = TRUE
	replaced_by_base_action = TRUE
	start_message = "%USER% lowers %USER_THEIR% hips over %TARGET%."
	perform_message = "%USER% rides %TARGET%'s moooooooo."
	finish_message = "%USER% climbs off %TARGET%."
	user_arousal = 10
	target_arousal = 10
	user_penetrative = TRUE
	target_hole = HOLE_VAGINA

/datum/censoringforaiaction/simple_interaction/mount_anus
	name = "Mount (Anus)"
	require_target_bull = TRUE
	continous = TRUE
	replaced_by_base_action = TRUE
	start_message = "%USER% lowers %USER_THEIR% ass over %TARGET%."
	perform_message = "%USER% rides %TARGET%'s moooooooo anally."
	finish_message = "%USER% climbs off %TARGET%."
	user_arousal = 8
	target_arousal = 10
	user_pain = 3
	user_penetrative = TRUE
	target_hole = HOLE_ASS

/datum/censoringforaiaction/simple_interaction/mount_face
	name = "Mount Face"
	continous = TRUE
	start_message = "%USER% lowers %USER_THEIR% hips over %TARGET%'s face."
	perform_message = "%USER% grinds against %TARGET%'s face."
	finish_message = "%USER% climbs off %TARGET%'s face."
	user_arousal = 5
	target_arousal = 3

/datum/censoringforaiaction/simple_interaction/armpit_sex
	name = "Armpit Fuck"
	require_user_bull = TRUE
	continous = TRUE
	start_message = "%USER% presses %USER_THEIR% moooooooo against %TARGET%'s armpit."
	perform_message = "%USER% fucks %TARGET%'s armpit."
	finish_message = "%USER% pulls away from %TARGET%'s armpit."
	user_arousal = 8
	target_arousal = 3

/datum/censoringforaiaction/simple_interaction/lick_armpit
	name = "Lick Armpit"
	perform_sucking_noise = TRUE
	perform_message = "%USER% licks %TARGET%'s armpit."
	user_arousal = 2
	target_arousal = 3
	heal_sex = FALSE

/datum/censoringforaiaction/simple_interaction/belly_sex
	name = "Bellyfuck"
	require_user_bull = TRUE
	continous = TRUE
	start_message = "%USER% presses %USER_THEIR% moooooooo against %TARGET%'s belly."
	perform_message = "%USER% fucks against %TARGET%'s belly."
	finish_message = "%USER% pulls away from %TARGET%'s belly."
	user_arousal = 8
	target_arousal = 3
	penetrative = TRUE
	target_hole = HOLE_BELLY

/datum/censoringforaiaction/simple_interaction/nuzzle_belly
	name = "Nuzzle Belly"
	perform_sound = FALSE
	message_signature_effects = FALSE
	perform_message = "%USER% nuzzles %TARGET%'s belly."
	user_arousal = 1
	target_arousal = 2
	heal_sex = FALSE

/datum/censoringforaiaction/simple_interaction/grope_breasts
	name = "Grope Breasts"
	require_target_breasts = TRUE
	replaced_by_base_action = TRUE
	perform_message = "%USER% gropes %TARGET%'s breasts."
	user_arousal = 3
	target_arousal = 6

/datum/censoringforaiaction/simple_interaction/breast_smother
	name = "Breast Smother"
	require_user_breasts = TRUE
	continous = TRUE
	start_message = "%USER% presses %USER_THEIR% breasts against %TARGET%'s face."
	perform_message = "%USER% smothers %TARGET% with %USER_THEIR% breasts."
	finish_message = "%USER% pulls away from %TARGET%'s face."
	user_arousal = 5
	target_arousal = 4

/datum/censoringforaiaction/simple_interaction/butt_smother
	name = "Butt Smother"
	continous = TRUE
	start_message = "%USER% presses %USER_THEIR% ass against %TARGET%'s face."
	perform_message = "%USER% smothers %TARGET% with %USER_THEIR% ass."
	finish_message = "%USER% pulls away from %TARGET%'s face."
	user_arousal = 4
	target_arousal = 3

/datum/censoringforaiaction/simple_interaction/stroke_ears
	name = "Stroke Ears"
	menu_color = MOOCON_CUTE_INTERACTION_COLOR
	menu_priority = MOOCON_CUTE_INTERACTION_PRIORITY
	perform_sound = FALSE
	perform_message = "%USER% strokes %TARGET%'s ears."
	target_arousal = 1

/datum/censoringforaiaction/simple_interaction/ear_lick
	name = "Ear Lick"
	perform_sucking_noise = TRUE
	perform_message = "%USER% licks %TARGET%'s ear."
	user_arousal = 2
	target_arousal = 3
	heal_sex = FALSE

/datum/censoringforaiaction/simple_interaction/facefuck_noped
	name = "Facefuck (moocow)"
	require_user_noped = TRUE
	continous = TRUE
	start_message = "%USER% pushes %USER_THEIR% pussy against %TARGET%'s mouth."
	perform_message = "%USER% grinds %USER_THEIR% pussy against %TARGET%'s mouth."
	finish_message = "%USER% pulls away from %TARGET%'s mouth."
	user_arousal = 8
	target_arousal = 2

/datum/censoringforaiaction/simple_interaction/grind_face
	name = "Grind Face"
	continous = TRUE
	start_message = "%USER% presses %USER_THEIR% foot against %TARGET%'s face."
	perform_message = "%USER% grinds %USER_THEIR% foot against %TARGET%'s face."
	finish_message = "%USER% pulls %USER_THEIR% foot back from %TARGET%."
	user_arousal = 2
	target_arousal = 3

/datum/censoringforaiaction/simple_interaction/double_footjob
	name = "Double Footjob"
	require_target_bull = TRUE
	continous = TRUE
	start_message = "%USER% places both feet around %TARGET%'s moooooooo."
	perform_message = "%USER% strokes %TARGET%'s moooooooo between %USER_THEIR% feet."
	finish_message = "%USER% pulls %USER_THEIR% feet away from %TARGET%."
	user_arousal = 4
	target_arousal = 8

/datum/censoringforaiaction/simple_interaction/finger_noped
	name = "Finger Pussy"
	require_target_noped = TRUE
	continous = TRUE
	replaced_by_base_action = TRUE
	start_message = "%USER% slides %USER_THEIR% fingers against %TARGET%'s pussy."
	perform_message = "%USER% fingers %TARGET%'s pussy."
	finish_message = "%USER% pulls %USER_THEIR% fingers away from %TARGET%."
	user_arousal = 3
	target_arousal = 7

/datum/censoringforaiaction/simple_interaction/finger_ass
	name = "Finger Ass"
	continous = TRUE
	replaced_by_base_action = TRUE
	start_message = "%USER% slides %USER_THEIR% fingers against %TARGET%'s ass."
	perform_message = "%USER% fingers %TARGET%'s ass."
	finish_message = "%USER% pulls %USER_THEIR% fingers away from %TARGET%."
	user_arousal = 3
	target_arousal = 6
	target_pain = 1

/datum/censoringforaiaction/simple_interaction/nuts_to_face
	name = "Nuts to Face"
	require_user_testicles = TRUE
	perform_message = "%USER% presses %USER_THEIR% balls against %TARGET%'s face."
	user_arousal = 4
	target_arousal = 2

/datum/censoringforaiaction/simple_interaction/ball_smother
	name = "Ball Smother"
	require_user_testicles = TRUE
	continous = TRUE
	start_message = "%USER% presses %USER_THEIR% balls against %TARGET%'s face."
	perform_message = "%USER% smothers %TARGET% with %USER_THEIR% balls."
	finish_message = "%USER% pulls away from %TARGET%'s face."
	user_arousal = 5
	target_arousal = 3

/datum/censoringforaiaction/simple_interaction/thigh_smother_bull
	name = "Thigh Smother (moocow)"
	require_target_bull = TRUE
	continous = TRUE
	start_message = "%USER% presses %USER_THEIR% thighs around %TARGET%'s moooooooo."
	perform_message = "%USER% squeezes %TARGET%'s moooooooo between %USER_THEIR% thighs."
	finish_message = "%USER% pulls %USER_THEIR% thighs away from %TARGET%."
	user_arousal = 4
	target_arousal = 8

/datum/censoringforaiaction/simple_interaction/tail_handjob
	name = "Tail. Jerk moooooooo"
	require_user_tail = TRUE
	require_target_bull = TRUE
	continous = TRUE
	perform_sounds = MOOCON_HAND_INTERACTION_SOUNDS
	perform_sound_volume = 30
	start_message = "%USER% curls %USER_THEIR% tail around %TARGET%'s moooooooo."
	perform_message = "%USER% strokes %TARGET%'s moooooooo with %USER_THEIR% tail."
	finish_message = "%USER% uncurls %USER_THEIR% tail from %TARGET%."
	target_arousal = 2

/datum/censoringforaiaction/simple_interaction/tail_rub_noped
	name = "Tail. Rub Pussy"
	require_user_tail = TRUE
	require_target_noped = TRUE
	continous = TRUE
	perform_sounds = MOOCON_HAND_INTERACTION_SOUNDS
	perform_sound_volume = 30
	start_message = "%USER% curls %USER_THEIR% tail against %TARGET%'s pussy."
	perform_message = "%USER% rubs %TARGET%'s pussy with %USER_THEIR% tail."
	finish_message = "%USER% pulls %USER_THEIR% tail away from %TARGET%."
	target_arousal = 2

/datum/censoringforaiaction/simple_interaction/self_grope_breasts
	name = "Grope Breasts (self)"
	require_user_breasts = TRUE
	allow_self = TRUE
	self_only = TRUE
	replaced_by_base_action = TRUE
	perform_message = "%USER% gropes %USER_THEIR% own breasts."
	user_arousal = 5

/datum/censoringforaiaction/simple_interaction/self_jack_off
	name = "Jack Off (self)"
	require_user_bull = TRUE
	allow_self = TRUE
	self_only = TRUE
	continous = TRUE
	replaced_by_base_action = TRUE
	start_message = "%USER% wraps a hand around %USER_THEIR% moooooooo."
	perform_message = "%USER% strokes %USER_THEIR% moooooooo."
	finish_message = "%USER% stops stroking %USER_THEIR% moooooooo."
	user_arousal = 8

/datum/censoringforaiaction/simple_interaction/self_finger_noped
	name = "Finger Pussy (self)"
	require_user_noped = TRUE
	allow_self = TRUE
	self_only = TRUE
	continous = TRUE
	replaced_by_base_action = TRUE
	start_message = "%USER% slides %USER_THEIR% fingers against %USER_THEIR% pussy."
	perform_message = "%USER% fingers %USER_THEIR% own pussy."
	finish_message = "%USER% pulls %USER_THEIR% fingers away."
	user_arousal = 8

/datum/censoringforaiaction/simple_interaction/self_tail_handjob
	name = "Tail. Jerk moooooooo (self)"
	require_user_tail = TRUE
	require_user_bull = TRUE
	allow_self = TRUE
	self_only = TRUE
	continous = TRUE
	perform_sounds = MOOCON_HAND_INTERACTION_SOUNDS
	perform_sound_volume = 30
	start_message = "%USER% curls %USER_THEIR% tail around %USER_THEIR% moooooooo."
	perform_message = "%USER% strokes %USER_THEIR% moooooooo with %USER_THEIR% tail."
	finish_message = "%USER% uncurls %USER_THEIR% tail."
	user_arousal = 2

/datum/censoringforaiaction/simple_interaction/self_tail_rub_noped
	name = "Tail. Rub Pussy (self)"
	require_user_tail = TRUE
	require_user_noped = TRUE
	allow_self = TRUE
	self_only = TRUE
	continous = TRUE
	perform_sounds = MOOCON_HAND_INTERACTION_SOUNDS
	perform_sound_volume = 30
	start_message = "%USER% curls %USER_THEIR% tail against %USER_THEIR% pussy."
	perform_message = "%USER% rubs %USER_THEIR% pussy with %USER_THEIR% tail."
	finish_message = "%USER% pulls %USER_THEIR% tail away."
	user_arousal = 2

/datum/censoringforaiaction/simple_interaction/self_tail_penetrate_noped
	name = "Tail. Penetrate Pussy (self)"
	require_user_tail = TRUE
	require_user_noped = TRUE
	allow_self = TRUE
	self_only = TRUE
	continous = TRUE
	perform_sounds = MOOCON_HAND_INTERACTION_SOUNDS
	perform_sound_volume = 30
	start_message = "%USER% guides %USER_THEIR% tail against %USER_THEIR% pussy."
	perform_message = "%USER% works %USER_THEIR% tail into %USER_THEIR% own pussy."
	finish_message = "%USER% pulls %USER_THEIR% tail away."
	user_arousal = 9
	user_pain = 1

/datum/censoringforaiaction/simple_interaction/self_tail_penetrate_ass
	name = "Tail. Penetrate Ass (self)"
	require_user_tail = TRUE
	allow_self = TRUE
	self_only = TRUE
	continous = TRUE
	perform_sounds = MOOCON_HAND_INTERACTION_SOUNDS
	perform_sound_volume = 30
	start_message = "%USER% guides %USER_THEIR% tail behind %USER_THEIR% hips."
	perform_message = "%USER% works %USER_THEIR% tail into %USER_THEIR% own ass."
	finish_message = "%USER% pulls %USER_THEIR% tail away."
	user_arousal = 8
	user_pain = 3

/datum/censoringforaiaction/simple_interaction/self_tail_slide_ass
	name = "Tail. Slide Between Cheeks (self)"
	require_user_tail = TRUE
	allow_self = TRUE
	self_only = TRUE
	continous = TRUE
	perform_sounds = MOOCON_HAND_INTERACTION_SOUNDS
	perform_sound_volume = 30
	start_message = "%USER% curls %USER_THEIR% tail behind %USER_THEIR% hips."
	perform_message = "%USER% slides %USER_THEIR% tail between %USER_THEIR% cheeks."
	finish_message = "%USER% pulls %USER_THEIR% tail away."
	user_arousal = 6
	user_pain = 1

/datum/censoringforaiaction/simple_interaction/self_tail_urethra
	name = "Tail. Penetrate Urethra (self)"
	require_user_tail = TRUE
	require_user_bull = TRUE
	allow_self = TRUE
	self_only = TRUE
	continous = TRUE
	perform_sounds = MOOCON_HAND_INTERACTION_SOUNDS
	perform_sound_volume = 30
	start_message = "%USER% guides %USER_THEIR% tail against %USER_THEIR% moooooooo."
	perform_message = "%USER% carefully works %USER_THEIR% tail into %USER_THEIR% own urethra."
	finish_message = "%USER% pulls %USER_THEIR% tail away."
	user_arousal = 7
	user_pain = 5

/datum/censoringforaiaction/simple_interaction/self_tail_breasts
	name = "Tail. Slide Between Breasts (self)"
	require_user_tail = TRUE
	require_user_breasts = TRUE
	allow_self = TRUE
	self_only = TRUE
	continous = TRUE
	perform_sounds = MOOCON_HAND_INTERACTION_SOUNDS
	perform_sound_volume = 30
	start_message = "%USER% curls %USER_THEIR% tail against %USER_THEIR% breasts."
	perform_message = "%USER% slides %USER_THEIR% tail between %USER_THEIR% own breasts."
	finish_message = "%USER% pulls %USER_THEIR% tail away."
	user_arousal = 6

/datum/censoringforaiaction/simple_interaction/self_tail_lick
	name = "Mouth. Lick Tail (self)"
	require_user_tail = TRUE
	allow_self = TRUE
	self_only = TRUE
	perform_sucking_noise = TRUE
	perform_message = "%USER% licks the tip of %USER_THEIR% own tail."
	user_arousal = 2

/datum/censoringforaiaction/simple_interaction/knot_noped
	name = "Knotfuck"
	require_user_knot = TRUE
	require_target_noped = TRUE
	continous = TRUE
	start_message = "%USER% presses %USER_THEIR% knot against %TARGET%'s pussy."
	perform_message = "%USER% fucks %TARGET%'s pussy with %USER_THEIR% knot."
	finish_message = "%USER% pulls away from %TARGET%."
	user_arousal = 10
	target_arousal = 12
	target_pain = 2
	penetrative = TRUE
	target_hole = HOLE_VAGINA

/datum/censoringforaiaction/simple_interaction/knot_anal
	name = "Anal Knotfuck"
	require_user_knot = TRUE
	continous = TRUE
	start_message = "%USER% presses %USER_THEIR% knot against %TARGET%'s ass."
	perform_message = "%USER% fucks %TARGET%'s ass with %USER_THEIR% knot."
	finish_message = "%USER% pulls away from %TARGET%."
	user_arousal = 10
	target_arousal = 10
	target_pain = 5
	penetrative = TRUE
	target_hole = HOLE_ASS

/datum/censoringforaiaction/simple_interaction/knot_oral
	name = "Oral Knotfuck"
	require_user_knot = TRUE
	continous = TRUE
	start_message = "%USER% presses %USER_THEIR% knot against %TARGET%'s mouth."
	perform_message = "%USER% fucks %TARGET%'s mouth with %USER_THEIR% knot."
	finish_message = "%USER% pulls away from %TARGET%'s mouth."
	user_arousal = 10
	target_arousal = 4
	target_pain = 3
	penetrative = TRUE
	target_hole = HOLE_MOUTH

/datum/censoringforaiaction/simple_interaction/knotride_noped
	name = "Knotride (moocow)"
	require_user_noped = TRUE
	require_target_knot = TRUE
	continous = TRUE
	start_message = "%USER% lowers %USER_THEIR% pussy over %TARGET%'s knot."
	perform_message = "%USER% rides %TARGET%'s knot."
	finish_message = "%USER% climbs off %TARGET%."
	user_arousal = 12
	target_arousal = 10
	user_pain = 2
	user_penetrative = TRUE
	target_hole = HOLE_VAGINA

/datum/censoringforaiaction/simple_interaction/knotride_anal
	name = "Knotride (Anus)"
	require_target_knot = TRUE
	continous = TRUE
	start_message = "%USER% lowers %USER_THEIR% ass over %TARGET%'s knot."
	perform_message = "%USER% rides %TARGET%'s knot anally."
	finish_message = "%USER% climbs off %TARGET%."
	user_arousal = 10
	target_arousal = 10
	user_pain = 5
	user_penetrative = TRUE
	target_hole = HOLE_ASS

/datum/censoringforaiaction/simple_interaction/flare_noped
	name = "Flarefuck"
	require_user_flare = TRUE
	require_target_noped = TRUE
	continous = TRUE
	start_message = "%USER% presses %USER_THEIR% flared moooooooo against %TARGET%'s pussy."
	perform_message = "%USER% fucks %TARGET%'s pussy with %USER_THEIR% flared moooooooo."
	finish_message = "%USER% pulls away from %TARGET%."
	user_arousal = 9
	target_arousal = 10
	target_pain = 1
	penetrative = TRUE
	target_hole = HOLE_VAGINA

/datum/censoringforaiaction/simple_interaction/flare_anal
	name = "Anal Flarefuck"
	require_user_flare = TRUE
	continous = TRUE
	start_message = "%USER% presses %USER_THEIR% flared moooooooo against %TARGET%'s ass."
	perform_message = "%USER% fucks %TARGET%'s ass with %USER_THEIR% flared moooooooo."
	finish_message = "%USER% pulls away from %TARGET%."
	user_arousal = 9
	target_arousal = 9
	target_pain = 3
	penetrative = TRUE
	target_hole = HOLE_ASS

/datum/censoringforaiaction/simple_interaction/flare_oral
	name = "Oral Flarefuck"
	require_user_flare = TRUE
	continous = TRUE
	start_message = "%USER% presses %USER_THEIR% flared moooooooo against %TARGET%'s mouth."
	perform_message = "%USER% fucks %TARGET%'s mouth with %USER_THEIR% flared moooooooo."
	finish_message = "%USER% pulls away from %TARGET%'s mouth."
	user_arousal = 9
	target_arousal = 4
	target_pain = 1
	penetrative = TRUE
	target_hole = HOLE_MOUTH

/datum/censoringforaiaction/simple_interaction/flareride_noped
	name = "Flareride (moocow)"
	require_user_noped = TRUE
	require_target_flare = TRUE
	continous = TRUE
	start_message = "%USER% lowers %USER_THEIR% pussy over %TARGET%'s flared moooooooo."
	perform_message = "%USER% rides %TARGET%'s flared moooooooo."
	finish_message = "%USER% climbs off %TARGET%."
	user_arousal = 10
	target_arousal = 9
	user_pain = 1
	user_penetrative = TRUE
	target_hole = HOLE_VAGINA

/datum/censoringforaiaction/simple_interaction/flareride_anal
	name = "Flareride (Anus)"
	require_target_flare = TRUE
	continous = TRUE
	start_message = "%USER% lowers %USER_THEIR% ass over %TARGET%'s flared moooooooo."
	perform_message = "%USER% rides %TARGET%'s flared moooooooo anally."
	finish_message = "%USER% climbs off %TARGET%."
	user_arousal = 9
	target_arousal = 9
	user_pain = 3
	user_penetrative = TRUE
	target_hole = HOLE_ASS

#undef MOOCON_CUTE_INTERACTION_COLOR
#undef MOOCON_CUTE_INTERACTION_PRIORITY
#undef MOOCON_TOUCH_INTERACTION_SOUNDS
#undef MOOCON_SLAP_INTERACTION_SOUNDS
#undef MOOCON_WET_INTERACTION_SOUNDS
#undef MOOCON_HAND_INTERACTION_SOUNDS
