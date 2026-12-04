/proc/contact_interaction_message(message, mob/living/user, mob/living/target)
	if(!message)
		return null
	. = replacetext(message, "%USER%", "[user]")
	. = replacetext(., "%TARGET%", "[target]")
	. = replacetext(., "%USER_THEIR%", "[user.p_their()]")
	. = replacetext(., "%TARGET_THEIR%", "[target.p_their()]")

/mob/living/proc/contact_has_locked_protrusion(require_exposed = FALSE)
	if(isxeno(src))
		return contact_has_protrusion(require_exposed)
	if(!ishuman(src))
		return FALSE
	var/mob/living/carbon/human/human = src
	return (human.protrusion in list("locked", "barbedlock", "hemilock")) && (!require_exposed || human.contact_part_exposed("protrusion"))

/mob/living/proc/contact_flared(require_exposed = FALSE)
	if(isxeno(src))
		return contact_has_protrusion(require_exposed)
	if(!ishuman(src))
		return FALSE
	var/mob/living/carbon/human/human = src
	return human.protrusion == "flared" && (!require_exposed || human.contact_part_exposed("protrusion"))

#define CONTACT_CUTE_INTERACTION_COLOR "blue"
#define CONTACT_CUTE_INTERACTION_PRIORITY 0
#define CONTACT_TOUCH_INTERACTION_SOUNDS list('sound/weapons/tap.ogg', 'sound/effects/rustle1.ogg', 'sound/effects/rustle2.ogg')
#define CONTACT_SLAP_INTERACTION_SOUNDS list('sound/weapons/banjoslap.ogg', 'sound/weapons/punchmiss.ogg')
#define CONTACT_WET_INTERACTION_SOUNDS list('ntf_modular/sound/misc/mat/fingering.ogg', 'ntf_modular/sound/misc/mat/segso.ogg')
#define CONTACT_HAND_INTERACTION_SOUNDS list('ntf_modular/sound/misc/mat/fingering.ogg')

/datum/contact_action/simple_interaction
	abstract_type = /datum/contact_action/simple_interaction
	continous = FALSE
	stamina_cost = 0.1
	check_incapacitated = FALSE
	heal_contact = TRUE
	var/start_message
	var/perform_message
	var/finish_message
	var/user_excitation = 0
	var/target_excitation = 0
	var/user_pain = 0
	var/target_pain = 0
	var/allow_self = FALSE
	var/self_only = FALSE
	var/require_user_lock = FALSE
	var/require_target_lock = FALSE
	var/require_user_flare = FALSE
	var/require_target_flare = FALSE
	var/require_user_lock_exposed = TRUE
	var/require_target_lock_exposed = TRUE
	var/require_user_flare_exposed = TRUE
	var/require_target_flare_exposed = TRUE
	var/perform_sound = TRUE
	var/perform_drawing_noise = FALSE
	var/message_signature_effects = TRUE
	var/list/perform_sounds
	var/perform_sound_volume = 20
	var/replaced_by_base_action = FALSE
	var/quick_heal_requires_target_pref = TRUE
	var/inoculative = FALSE
	var/user_inoculative = FALSE
	var/target_opening = null

/datum/contact_action/simple_interaction/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(replaced_by_base_action)
		return FALSE
	if(self_only)
		return user == target
	if(!allow_self && user == target)
		return FALSE
	return TRUE

/datum/contact_action/simple_interaction/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(self_only && user != target)
		return FALSE
	if(!allow_self && user == target)
		return FALSE
	if(require_user_lock && !user.contact_has_locked_protrusion(require_user_lock_exposed))
		return FALSE
	if(require_target_lock && !target.contact_has_locked_protrusion(require_target_lock_exposed))
		return FALSE
	if(require_user_flare && !user.contact_flared(require_user_flare_exposed))
		return FALSE
	if(require_target_flare && !target.contact_flared(require_target_flare_exposed))
		return FALSE
	return TRUE

/datum/contact_action/simple_interaction/is_unavailable_due_to_parts(mob/living/carbon/user, mob/living/carbon/target)
	if(!meets_anatomy_requirements(user, target))
		return TRUE
	if(require_user_lock && !user.contact_has_locked_protrusion(require_user_lock_exposed))
		return TRUE
	if(require_target_lock && !target.contact_has_locked_protrusion(require_target_lock_exposed))
		return TRUE
	if(require_user_flare && !user.contact_flared(require_user_flare_exposed))
		return TRUE
	if(require_target_flare && !target.contact_flared(require_target_flare_exposed))
		return TRUE
	return FALSE

/datum/contact_action/simple_interaction/proc/get_perform_sounds()
	if(length(perform_sounds))
		return perform_sounds
	if(continous || user_excitation >= 4 || target_excitation >= 4)
		return CONTACT_WET_INTERACTION_SOUNDS
	return CONTACT_TOUCH_INTERACTION_SOUNDS

/datum/contact_action/simple_interaction/proc/play_perform_sound(mob/living/carbon/user)
	if(!perform_sound)
		return
	if(perform_drawing_noise)
		user.make_drawing_noise()
		return
	var/list/sounds = get_perform_sounds()
	if(!length(sounds))
		return
	playsound(user, pick(sounds), perform_sound_volume, TRUE, 5, ignore_walls = FALSE)

/datum/contact_action/simple_interaction/on_start(mob/living/carbon/user, mob/living/carbon/target)
	var/message = contact_interaction_message(start_message, user, target)
	if(message)
		user.visible_message(span_warning(message))

/datum/contact_action/simple_interaction/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	var/message = contact_interaction_message(perform_message, user, target)
	if(message && user.contact.do_message_signature("[type]", message_signature_effects))
		user.visible_message(user.contact.spanify_force(message))
	play_perform_sound(user)
	if(user_excitation || user_pain)
		user.contact.perform_contact_action(user, user_excitation, user_pain, TRUE)
		user.contact.handle_passive_outflow(user)
	if((target_excitation || target_pain) && target != user)
		user.contact.perform_contact_action(target, target_excitation, target_pain, FALSE)
		target.contact.handle_passive_outflow(user)

/datum/contact_action/simple_interaction/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	var/message = contact_interaction_message(finish_message, user, target)
	if(message)
		user.visible_message(span_warning(message))
	if(isxeno(user) && inoculative) //assumed male xeno -> human
		var/mob/living/carbon/xenomorph/X = user
		X.impregify(target, target_opening)
	if(isxeno(user) && user_inoculative) //rider xeno -> human
		var/mob/living/carbon/xenomorph/X = user
		X.xenoimpregify(target)
	if(isxeno(target) && inoculative) //human male -> xeno
		var/mob/living/carbon/xenomorph/X = target
		X.xenoimpregify(target)
	if(isxeno(target) && user_inoculative) //human female -> xeno
		var/mob/living/carbon/xenomorph/X = user
		X.impregify(user, target_opening)

/datum/contact_action/simple_interaction/can_heal(mob/living/carbon/user, mob/living/carbon/target, mob/living/action_target)
	if(quick_heal_requires_target_pref \
		&& user?.contact?.drain_style == CONTACT_DRAIN_STYLE_HEAL_TARGET \
		&& action_target?.mind \
		&& !(action_target.client?.prefs.contact_pref_flags & CONTACTPREF_QUICK_CONTACT_HEAL))
		return FALSE
	return ..()

/datum/contact_action/simple_interaction/cheer
	name = "Cheer"
	check_proximity = FALSE
	menu_color = CONTACT_CUTE_INTERACTION_COLOR
	menu_priority = CONTACT_CUTE_INTERACTION_PRIORITY
	perform_sound = FALSE
	perform_message = "%USER% cheers %TARGET% on."

/datum/contact_action/simple_interaction/beckon
	name = "Beckon"
	check_proximity = FALSE
	menu_color = CONTACT_CUTE_INTERACTION_COLOR
	menu_priority = CONTACT_CUTE_INTERACTION_PRIORITY
	perform_sound = FALSE
	perform_message = "%USER% beckons %TARGET% closer."

/datum/contact_action/simple_interaction/salute
	name = "Salute"
	check_proximity = FALSE
	menu_color = CONTACT_CUTE_INTERACTION_COLOR
	menu_priority = CONTACT_CUTE_INTERACTION_PRIORITY
	perform_sound = FALSE
	perform_message = "%USER% salutes %TARGET%."

/datum/contact_action/simple_interaction/tail_hug
	name = "Tail Hug"
	require_user_tail = TRUE
	menu_color = CONTACT_CUTE_INTERACTION_COLOR
	menu_priority = CONTACT_CUTE_INTERACTION_PRIORITY
	perform_sound = FALSE
	perform_message = "%USER% continues the contact."

/datum/contact_action/simple_interaction/tail_pet
	name = "Tail Pet"
	require_user_tail = TRUE
	menu_color = CONTACT_CUTE_INTERACTION_COLOR
	menu_priority = CONTACT_CUTE_INTERACTION_PRIORITY
	perform_sound = FALSE
	perform_message = "%USER% continues the contact."

/datum/contact_action/simple_interaction/tail_intertwine
	name = "Tail Intertwine"
	require_user_tail = TRUE
	require_target_tail = TRUE
	menu_color = CONTACT_CUTE_INTERACTION_COLOR
	menu_priority = CONTACT_CUTE_INTERACTION_PRIORITY
	perform_sound = FALSE
	perform_message = "%USER% continues the contact."

/datum/contact_action/simple_interaction/self_tail_hug
	name = "Self-Tail Hug"
	require_user_tail = TRUE
	allow_self = TRUE
	self_only = TRUE
	menu_color = CONTACT_CUTE_INTERACTION_COLOR
	menu_priority = CONTACT_CUTE_INTERACTION_PRIORITY
	perform_sound = FALSE
	perform_message = "%USER% continues the contact."

/datum/contact_action/simple_interaction/kiss
	name = "Kiss"
	continous = TRUE
	perform_sound = FALSE
	heal_contact = FALSE

/datum/contact_action/simple_interaction/kiss/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] leans in close to [target]..."))

/datum/contact_action/simple_interaction/kiss/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] [user.contact.get_generic_force_adjective()] kisses [target]."))
	user.make_drawing_noise()

	user.contact.perform_contact_action(user, 0.5, 0, TRUE)
	user.contact.handle_passive_outflow(user)
	user.contact.perform_contact_action(target, 0.5, 0, TRUE)
	target.contact.handle_passive_outflow(user)

/datum/contact_action/simple_interaction/kiss/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops kissing [target]."))

/datum/contact_action/simple_interaction/kiss/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(target.contact.finished_check())
		return TRUE
	return FALSE

/datum/contact_action/simple_interaction/grope_posterior
	name = "Rear touch"
	perform_message = "%USER% continues the contact."
	user_excitation = 3
	target_excitation = 3
	heal_contact = FALSE

/datum/contact_action/simple_interaction/slap_posterior
	name = "Rear tap"
	perform_sound = FALSE
	perform_message = "%USER% continues the contact."
	user_excitation = 2
	target_pain = 10
	heal_contact = FALSE

/datum/contact_action/simple_interaction/manualcontact
	name = "Manual contact"
	require_target_protrusion = TRUE
	continous = TRUE
	replaced_by_base_action = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% stops stroking %TARGET%."
	user_excitation = 3
	target_excitation = 8

/datum/contact_action/simple_interaction/mount_canal
	name = "Position (front)"
	require_user_canal = TRUE
	require_target_protrusion = TRUE
	continous = TRUE
	replaced_by_base_action = TRUE
	start_message = "%USER% lowers %USER_THEIR% hips over %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% climbs off %TARGET%."
	user_excitation = 10
	target_excitation = 10
	user_inoculative = TRUE
	target_opening = OPENING_CANAL

/datum/contact_action/simple_interaction/mount_posterior
	name = "Position (rear)"
	require_target_protrusion = TRUE
	continous = TRUE
	replaced_by_base_action = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% climbs off %TARGET%."
	user_excitation = 8
	target_excitation = 10
	user_pain = 3
	user_inoculative = TRUE
	target_opening = OPENING_POSTERIOR

/datum/contact_action/simple_interaction/mount_face
	name = "Position (face)"
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% breaks contact."
	user_excitation = 5
	target_excitation = 3

/datum/contact_action/simple_interaction/armpit_contact
	name = "Armpit contact"
	require_user_protrusion = TRUE
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% breaks contact."
	user_excitation = 8
	target_excitation = 3

/datum/contact_action/simple_interaction/graze_armpit
	name = "Armpit graze"
	perform_drawing_noise = TRUE
	perform_message = "%USER% continues the contact."
	user_excitation = 2
	target_excitation = 3
	heal_contact = FALSE

/datum/contact_action/simple_interaction/abdomen_contact
	name = "Abdomen contact"
	require_user_protrusion = TRUE
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% breaks contact."
	user_excitation = 8
	target_excitation = 3
	inoculative = TRUE
	target_opening = OPENING_BELLY

/datum/contact_action/simple_interaction/nuzzle_abdomen
	name = "Abdomen nuzzle"
	perform_sound = FALSE
	message_signature_effects = FALSE
	perform_message = "%USER% continues the contact."
	user_excitation = 1
	target_excitation = 2
	heal_contact = FALSE

/datum/contact_action/simple_interaction/grope_mammaries
	name = "Chest touch"
	require_target_mammaries = TRUE
	replaced_by_base_action = TRUE
	perform_message = "%USER% continues the contact."
	user_excitation = 3
	target_excitation = 6

/datum/contact_action/simple_interaction/mammary_smother
	name = "Chest contact (smother)"
	require_user_mammaries = TRUE
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% breaks contact."
	user_excitation = 5
	target_excitation = 4

/datum/contact_action/simple_interaction/posterior_smother
	name = "Rear contact (smother)"
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% breaks contact."
	user_excitation = 4
	target_excitation = 3

/datum/contact_action/simple_interaction/stroke_ears
	name = "Ear touch"
	menu_color = CONTACT_CUTE_INTERACTION_COLOR
	menu_priority = CONTACT_CUTE_INTERACTION_PRIORITY
	perform_sound = FALSE
	perform_message = "%USER% strokes %TARGET%'s ears."
	target_excitation = 1

/datum/contact_action/simple_interaction/ear_graze
	name = "Ear graze"
	perform_drawing_noise = TRUE
	perform_message = "%USER% continues the contact."
	user_excitation = 2
	target_excitation = 3
	heal_contact = FALSE

/datum/contact_action/simple_interaction/facepress_canal
	name = "Face contact (front)"
	require_user_canal = TRUE
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% pulls away from %TARGET%'s mouth."
	user_excitation = 8
	target_excitation = 2

/datum/contact_action/simple_interaction/grind_face
	name = "Face contact (grind)"
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% pulls %USER_THEIR% foot back from %TARGET%."
	user_excitation = 2
	target_excitation = 3

/datum/contact_action/simple_interaction/double_footcontact
	name = "Foot contact (double)"
	require_target_protrusion = TRUE
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% pulls %USER_THEIR% feet away from %TARGET%."
	user_excitation = 4
	target_excitation = 8

/datum/contact_action/simple_interaction/finger_canal
	name = "Manual contact (front)"
	require_target_canal = TRUE
	continous = TRUE
	replaced_by_base_action = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% pulls %USER_THEIR% fingers away from %TARGET%."
	user_excitation = 3
	target_excitation = 7

/datum/contact_action/simple_interaction/finger_posterior
	name = "Manual contact (rear)"
	continous = TRUE
	replaced_by_base_action = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% pulls %USER_THEIR% fingers away from %TARGET%."
	user_excitation = 3
	target_excitation = 6
	target_pain = 1

/datum/contact_action/simple_interaction/gonads_to_face
	name = "Lower contact (face)"
	require_user_gonads = TRUE
	perform_message = "%USER% continues the contact."
	user_excitation = 4
	target_excitation = 2

/datum/contact_action/simple_interaction/gonad_smother
	name = "Lower contact (smother)"
	require_user_gonads = TRUE
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% breaks contact."
	user_excitation = 5
	target_excitation = 3

/datum/contact_action/simple_interaction/thigh_smother_protrusion
	name = "Leg contact (smother)"
	require_target_protrusion = TRUE
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% pulls %USER_THEIR% thighs away from %TARGET%."
	user_excitation = 4
	target_excitation = 8

/datum/contact_action/simple_interaction/tail_manualcontact
	name = "Tail contact (manual)"
	require_user_tail = TRUE
	require_target_protrusion = TRUE
	continous = TRUE
	perform_sounds = CONTACT_HAND_INTERACTION_SOUNDS
	perform_sound_volume = 30
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% breaks contact."
	target_excitation = 2

/datum/contact_action/simple_interaction/tail_rub_canal
	name = "Tail contact (front)"
	require_user_tail = TRUE
	require_target_canal = TRUE
	continous = TRUE
	perform_sounds = CONTACT_HAND_INTERACTION_SOUNDS
	perform_sound_volume = 30
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% breaks contact."
	target_excitation = 2

/datum/contact_action/simple_interaction/self_grope_mammaries
	name = "Chest touch (self)"
	require_user_mammaries = TRUE
	allow_self = TRUE
	self_only = TRUE
	replaced_by_base_action = TRUE
	perform_message = "%USER% continues the contact."
	user_excitation = 5

/datum/contact_action/simple_interaction/self_self_contact
	name = "Self contact"
	require_user_protrusion = TRUE
	allow_self = TRUE
	self_only = TRUE
	continous = TRUE
	replaced_by_base_action = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% breaks contact."
	user_excitation = 8

/datum/contact_action/simple_interaction/self_finger_canal
	name = "Manual contact (self, front)"
	require_user_canal = TRUE
	allow_self = TRUE
	self_only = TRUE
	continous = TRUE
	replaced_by_base_action = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% pulls %USER_THEIR% fingers away."
	user_excitation = 8

/datum/contact_action/simple_interaction/self_tail_manualcontact
	name = "Tail contact (self, manual)"
	require_user_tail = TRUE
	require_user_protrusion = TRUE
	allow_self = TRUE
	self_only = TRUE
	continous = TRUE
	perform_sounds = CONTACT_HAND_INTERACTION_SOUNDS
	perform_sound_volume = 30
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% breaks contact."
	user_excitation = 2

/datum/contact_action/simple_interaction/self_tail_rub_canal
	name = "Tail contact (self, front)"
	require_user_tail = TRUE
	require_user_canal = TRUE
	allow_self = TRUE
	self_only = TRUE
	continous = TRUE
	perform_sounds = CONTACT_HAND_INTERACTION_SOUNDS
	perform_sound_volume = 30
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% breaks contact."
	user_excitation = 2

/datum/contact_action/simple_interaction/self_tail_enter_canal
	name = "Tail contact (self, front)"
	require_user_tail = TRUE
	require_user_canal = TRUE
	allow_self = TRUE
	self_only = TRUE
	continous = TRUE
	perform_sounds = CONTACT_HAND_INTERACTION_SOUNDS
	perform_sound_volume = 30
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% breaks contact."
	user_excitation = 9
	user_pain = 1

/datum/contact_action/simple_interaction/self_tail_enter_posterior
	name = "Tail contact (self, rear)"
	require_user_tail = TRUE
	allow_self = TRUE
	self_only = TRUE
	continous = TRUE
	perform_sounds = CONTACT_HAND_INTERACTION_SOUNDS
	perform_sound_volume = 30
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% breaks contact."
	user_excitation = 8
	user_pain = 3

/datum/contact_action/simple_interaction/self_tail_slide_posterior
	name = "Tail contact (self, rear)"
	require_user_tail = TRUE
	allow_self = TRUE
	self_only = TRUE
	continous = TRUE
	perform_sounds = CONTACT_HAND_INTERACTION_SOUNDS
	perform_sound_volume = 30
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% breaks contact."
	user_excitation = 6
	user_pain = 1

/datum/contact_action/simple_interaction/self_tail_urethra
	name = "Tail contact (self, internal)"
	require_user_tail = TRUE
	require_user_protrusion = TRUE
	allow_self = TRUE
	self_only = TRUE
	continous = TRUE
	perform_sounds = CONTACT_HAND_INTERACTION_SOUNDS
	perform_sound_volume = 30
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% breaks contact."
	user_excitation = 7
	user_pain = 5

/datum/contact_action/simple_interaction/self_tail_mammaries
	name = "Tail contact (self, chest)"
	require_user_tail = TRUE
	require_user_mammaries = TRUE
	allow_self = TRUE
	self_only = TRUE
	continous = TRUE
	perform_sounds = CONTACT_HAND_INTERACTION_SOUNDS
	perform_sound_volume = 30
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% breaks contact."
	user_excitation = 6

/datum/contact_action/simple_interaction/self_tail_graze
	name = "Mouth contact (self, tail)"
	require_user_tail = TRUE
	allow_self = TRUE
	self_only = TRUE
	perform_drawing_noise = TRUE
	perform_message = "%USER% continues the contact."
	user_excitation = 2

/datum/contact_action/simple_interaction/lock_canal
	name = "Ridged contact"
	require_user_lock = TRUE
	require_target_canal = TRUE
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% pulls away from %TARGET%."
	user_excitation = 10
	target_excitation = 12
	target_pain = 2
	inoculative = TRUE
	target_opening = OPENING_CANAL

/datum/contact_action/simple_interaction/lock_posterior
	name = "Ridged contact (rear)"
	require_user_lock = TRUE
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% pulls away from %TARGET%."
	user_excitation = 10
	target_excitation = 10
	target_pain = 5
	inoculative = TRUE
	target_opening = OPENING_POSTERIOR

/datum/contact_action/simple_interaction/lock_oral
	name = "Ridged contact (mouth)"
	require_user_lock = TRUE
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% pulls away from %TARGET%'s mouth."
	user_excitation = 10
	target_excitation = 4
	target_pain = 3
	inoculative = TRUE
	target_opening = OPENING_MOUTH

/datum/contact_action/simple_interaction/lockride_canal
	name = "Ridged contact (front)"
	require_user_canal = TRUE
	require_target_lock = TRUE
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% climbs off %TARGET%."
	user_excitation = 12
	target_excitation = 10
	user_pain = 2
	user_inoculative = TRUE
	target_opening = OPENING_CANAL

/datum/contact_action/simple_interaction/lockride_posterior
	name = "Ridged contact (rear)"
	require_target_lock = TRUE
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% climbs off %TARGET%."
	user_excitation = 10
	target_excitation = 10
	user_pain = 5
	user_inoculative = TRUE
	target_opening = OPENING_POSTERIOR

/datum/contact_action/simple_interaction/flare_canal
	name = "Flared contact"
	require_user_flare = TRUE
	require_target_canal = TRUE
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% pulls away from %TARGET%."
	user_excitation = 9
	target_excitation = 10
	target_pain = 1
	inoculative = TRUE
	target_opening = OPENING_CANAL

/datum/contact_action/simple_interaction/flare_posterior
	name = "Flared contact (rear)"
	require_user_flare = TRUE
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% pulls away from %TARGET%."
	user_excitation = 9
	target_excitation = 9
	target_pain = 3
	inoculative = TRUE
	target_opening = OPENING_POSTERIOR

/datum/contact_action/simple_interaction/flare_oral
	name = "Flared contact (mouth)"
	require_user_flare = TRUE
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% pulls away from %TARGET%'s mouth."
	user_excitation = 9
	target_excitation = 4
	target_pain = 1
	inoculative = TRUE
	target_opening = OPENING_MOUTH

/datum/contact_action/simple_interaction/flarecontact_canal
	name = "Flared contact (front)"
	require_user_canal = TRUE
	require_target_flare = TRUE
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% climbs off %TARGET%."
	user_excitation = 10
	target_excitation = 9
	user_pain = 1
	user_inoculative = TRUE
	target_opening = OPENING_CANAL

/datum/contact_action/simple_interaction/flarecontact_posterior
	name = "Flared contact (rear)"
	require_target_flare = TRUE
	continous = TRUE
	start_message = "%USER% makes contact with %TARGET%."
	perform_message = "%USER% continues the contact."
	finish_message = "%USER% climbs off %TARGET%."
	user_excitation = 9
	target_excitation = 9
	user_pain = 3
	user_inoculative = TRUE
	target_opening = OPENING_POSTERIOR

#undef CONTACT_CUTE_INTERACTION_COLOR
#undef CONTACT_CUTE_INTERACTION_PRIORITY
#undef CONTACT_TOUCH_INTERACTION_SOUNDS
#undef CONTACT_SLAP_INTERACTION_SOUNDS
#undef CONTACT_WET_INTERACTION_SOUNDS
#undef CONTACT_HAND_INTERACTION_SOUNDS