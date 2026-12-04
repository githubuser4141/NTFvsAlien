/datum/contact_controller
	/// The user and the owner of the controller
	var/mob/living/user
	/// Target of our actions, can be ourself
	var/mob/living/target
	/// Whether the user desires to stop his current action
	var/desire_stop = FALSE
	/// What is the current performed action
	var/current_action = null
	/// Enum of desired speed
	var/speed = CONTACT_SPEED_MID
	/// Enum of desired force
	var/force = CONTACT_FORCE_MID
	/// Enum drain style
	var/drain_style = CONTACT_DRAIN_STYLE_HEAL_TARGET
	/// Enum of manual excitation state
	var/manual_excitation = CONTACT_MANUAL_EXCITATION_DEFAULT
	/// Our excitation
	var/excitation = 0
	/// Whether we want to screw until finished, or non stop
	var/do_until_finished = TRUE
	/// Whether actions blocked by missing anatomy should be shown as disabled in the TGUI list.
	var/show_unavailable_part_actions = FALSE
	/// Last proximity state sent to open Mob Interaction UIs.
	var/last_ui_target_adjacent
	var/last_excitation_increase_time = 0
	var/last_outflow_time = 0
	var/last_moan = 0
	var/last_pain = 0
	var/msg_signature = ""
	var/last_msg_signature = 0

/datum/contact_controller/New(mob/living/owner)
	user = owner

/datum/contact_controller/Destroy()
	user = null
	set_target(null)
	. = ..()

/datum/contact_controller/proc/on_target_destroy()
	target = null


/proc/do_push_animate(atom/movable/user, atom/movable/target, pixels = 4, time = 2.7)
	var/oldx = user.pixel_x
	var/oldy = user.pixel_y
	var/target_x = oldx
	var/target_y = oldy
	var/dir = get_dir(user, target)
	if(user.loc == target.loc)
		dir = user.dir
	switch(dir)
		if(NORTH)
			target_y += pixels
		if(SOUTH)
			target_y -= pixels
		if(WEST)
			target_x -= pixels
		if(EAST)
			target_x += pixels

	animate(user, pixel_x = target_x, pixel_y = target_y, time = time)
	animate(pixel_x = oldx, pixel_y = oldy, time = time)

/datum/contact_controller/proc/do_message_signature(sigkey, show_balloon = TRUE)
	var/properkey = "[speed][force][sigkey]"
	if(show_balloon && prob(10))
		user.balloon_alert_to_viewers(pick("*plap*","*plop*","*slap*","*pap*","*gloss*",))
	if(properkey == msg_signature && last_msg_signature + 20 SECONDS >= world.time)
		return FALSE
	msg_signature = properkey
	last_msg_signature = world.time
	return TRUE

/datum/contact_controller/proc/finished_check()
	if(excitation > 100 && !iscarbon(user))
		return TRUE
	if(!do_until_finished)
		return FALSE
	if(!just_outflowed())
		return FALSE
	return TRUE

/datum/contact_controller/proc/adjust_speed(amt)
	speed = clamp(speed + amt, CONTACT_SPEED_MIN, CONTACT_SPEED_MAX)

/datum/contact_controller/proc/adjust_force(amt)
	force = clamp(force + amt, CONTACT_FORCE_MIN, CONTACT_FORCE_MAX)

/datum/contact_controller/proc/adjust_drain_style(amt)
	drain_style = clamp(drain_style + amt, CONTACT_DRAIN_MIN, CONTACT_DRAIN_MAX)

/datum/contact_controller/proc/adjust_excitation_manual(amt)
	manual_excitation = clamp(manual_excitation + amt, CONTACT_MANUAL_EXCITATION_MIN, CONTACT_MANUAL_EXCITATION_MAX)
	update_excitation_appearance()

/atom/movable/screen/fullscreen/love
	icon = 'ntf_modular/icons/mob/screen_full.dmi'
	icon_state = "lovehud"

/atom/movable/screen/fullscreen/love/New(client/C)
	. = ..()
	animate(src, alpha = 255, time = 30)

/datum/contact_controller/proc/update_pink_screen()
	//doesnt work for some reason
	var/severity = 0
	switch(excitation)
		if(0)
			severity = 0
		if(1 to MAX_EXCITATION*0.1)
			severity = 1
		if(MAX_EXCITATION*0.1 to MAX_EXCITATION*0.2)
			severity = 2
		if(MAX_EXCITATION*0.2 to MAX_EXCITATION*0.3)
			severity = 3
		if(MAX_EXCITATION*0.3 to MAX_EXCITATION*0.4)
			severity = 4
		if(MAX_EXCITATION*0.4 to MAX_EXCITATION*0.5)
			severity = 5
		if(MAX_EXCITATION*0.5 to MAX_EXCITATION*0.6)
			severity = 6
		if(MAX_EXCITATION*0.6 to MAX_EXCITATION*0.7)
			severity = 7
		if(MAX_EXCITATION*0.7 to MAX_EXCITATION*0.8)
			severity = 8
		if(MAX_EXCITATION*0.8 to MAX_EXCITATION*0.9)
			severity = 9
		if(MAX_EXCITATION*0.9 to MAX_EXCITATION)
			severity = 10
	if(severity > 0)
		user.overlay_fullscreen("excited", /atom/movable/screen/fullscreen/love, severity)
	else
		user.clear_fullscreen("excited")

/datum/contact_controller/proc/start(mob/living/new_target)
	set_target(new_target)
	show_ui()

/datum/contact_controller/proc/fluid_onto(mob/living/blame_mob)
	if(istype(blame_mob))
		log_combat(blame_mob, user, "caused an outflow from")
		SEND_SIGNAL(user, COMSIG_CAME_ONTO, blame_mob)
	else
		log_combat(user, target, "was made to outflow by")
		SEND_SIGNAL(user, COMSIG_CAME_ONTO_BY, target)
	playsound(target, 'ntf_modular/sound/misc/mat/endout.ogg', 50, TRUE, 7, ignore_walls = FALSE)
	if(!isrobot(usr))
		if(usr.gender == MALE)
			new /obj/effect/decal/cleanable/blood/splatter/fluid(usr.loc)
		else
			new /obj/effect/decal/cleanable/blood/splatter/bodyfluid(usr.loc)
	else
		new /obj/effect/decal/cleanable/blood/splatter/robotfluid(usr.loc)
	handle_outflow_drain(blame_mob)
	after_outflow()

/datum/contact_controller/proc/handle_outflow_drain(mob/living/blame_mob)
	if(istype(blame_mob) && blame_mob.contact && blame_mob != user)
		var/blame_mob_contactskill = 0
		if(blame_mob.skills)
			blame_mob_contactskill = blame_mob.skills.contact
		switch(blame_mob.contact.drain_style)
			if(CONTACT_DRAIN_STYLE_HEAL_TARGET)
				if(ishuman(user))
					user.heal_overall_damage(rand(5, 10)+(10*blame_mob_contactskill), rand(5, 10)+(10*blame_mob_contactskill), TRUE, TRUE)
				else if(isxeno(user))
					var/mob/living/carbon/xenomorph/xeno_user = user
					var/heal_amount = rand(10, 20) + (10*blame_mob_contactskill) + (xeno_user.recovery_aura * xeno_user.maxHealth * 0.01)
					HEAL_XENO_DAMAGE(xeno_user, heal_amount, FALSE)
				if(!isxeno(blame_mob) || SSticker.mode.round_type_flags2 & MODE_2_CHILL_RULES)
					user.adjustCloneLoss(-(rand(5,10)+(5*blame_mob_contactskill)))
			if(CONTACT_DRAIN_STYLE_DRAIN_STAMINA)
				if((!(user.mind)) || (user.client?.prefs.contact_pref_flags & CONTACTPREF_STAMINA_DRAIN))
					to_chat(user, span_warning("You feel weak as [blame_mob] exhausts you through your surge."))
					log_combat(blame_mob, user, "drained stamina from", "an surge")
					blame_mob.heal_overall_damage(rand(10, 20)+ (10*blame_mob_contactskill), rand(10, 20)+(10*blame_mob_contactskill), TRUE, TRUE)
					to_chat(blame_mob, span_infoplain("You feel healthier as you drain [user]'s stamina through [user.p_their()] surge."))
					if(isxeno(user))
						var/mob/living/carbon/xenomorph/xeno_user = user
						xeno_user.use_stun_health(rand(80,160)+(100*blame_mob_contactskill))
					else
						user.adjustStaminaLoss(rand(40,80)+(60*blame_mob_contactskill))
			if(CONTACT_DRAIN_STYLE_DRAIN_BLOOD_FAST)
				if((!(user.mind)) || (user.client?.prefs.contact_pref_flags & CONTACTPREF_BLOOD_DRAIN))
					to_chat(user, span_userdanger("You feel weak and dizzy as [blame_mob] drains your life force through your surge!"))
					log_combat(blame_mob, user, "drained life from", "an surge")
					blame_mob.heal_overall_damage(rand(20, 40)+(20*blame_mob_contactskill), rand(20, 40)+(20*blame_mob_contactskill), TRUE, TRUE)
					blame_mob.adjustStaminaLoss(-rand(10,40))
					to_chat(blame_mob, span_infoplain("You feel healthier as you drain [user]'s life force through [user.p_their()] surge."))
					if(isxeno(user))
						user.adjustBruteLoss(115+(15*blame_mob_contactskill))
					else
						user.adjust_blood_volume(-(115+(15*blame_mob_contactskill)))
					blame_mob.adjust_blood_volume(20+blame_mob_contactskill)
			if(CONTACT_DRAIN_STYLE_DRAIN_BLOOD_SLOW)
				if((!(user.mind)) || (user.client?.prefs.contact_pref_flags & CONTACTPREF_BLOOD_DRAIN))
					to_chat(user, span_userdanger("You feel weak and dizzy as [blame_mob] drains your life force through your surge!"))
					log_combat(blame_mob, user, "drained life from", "an surge")
					blame_mob.heal_overall_damage(rand(20, 40)+(20*blame_mob_contactskill), rand(20, 40)+(20*blame_mob_contactskill), TRUE, TRUE)
					blame_mob.adjustStaminaLoss(-rand(10,40))
					to_chat(blame_mob, span_infoplain("You feel healthier as you drain [user]'s life force through [user.p_their()] surge."))
					if(isxeno(user))
						user.adjustBruteLoss(100-(30*blame_mob_contactskill))
					else
						user.adjust_blood_volume(-(100-(30*blame_mob_contactskill)))
					blame_mob.adjust_blood_volume(20)

/datum/contact_controller/proc/fluid_into(oral = FALSE, mob/filled)
	if(istype(filled))
		log_combat(filled, user, "caused an outflow from")
		SEND_SIGNAL(user, COMSIG_CAME_INTO, filled)
	else
		log_combat(user, target, "was made to outflow by")
		SEND_SIGNAL(user, COMSIG_CAME_INTO_BY, target)
	if(!filled)
		filled = target
	if(oral)
		playsound(target, pick(list('ntf_modular/sound/misc/mat/mouthend (1).ogg','ntf_modular/sound/misc/mat/mouthend (2).ogg')), 100, FALSE, 7, ignore_walls = FALSE)
	else
		playsound(target, 'ntf_modular/sound/misc/mat/endin.ogg', 50, TRUE, 7, ignore_walls = FALSE)
	if(user.contact.can_use_gonads())
		filled?.reagents?.add_reagent(/datum/reagent/consumable/nutriment/fluid, 10)
	else
		filled?.reagents?.add_reagent(/datum/reagent/consumable/nutriment/fluid/girl, 10)
	handle_outflow_drain(filled)
	if(!oral)
		after_intimate_climax()
	after_outflow()

/datum/contact_controller/proc/outflow(mob/blame_mob)
	if(istype(blame_mob))
		log_combat(blame_mob, user, "caused an outflow from")
	else
		log_combat(user, blame_mob, "was made to outflow by")
	user.visible_message(span_lovebold("[user] makes a mess!"))
	handle_outflow_drain(blame_mob)
	playsound(user, 'ntf_modular/sound/misc/mat/endout.ogg', 50, TRUE, 7, ignore_walls = FALSE)
	if(!isrobot(user))
		if(user.gender == MALE)
			new /obj/effect/decal/cleanable/blood/splatter/fluid(user.loc)
		else
			new /obj/effect/decal/cleanable/blood/splatter/bodyfluid(user.loc)
	else
		new /obj/effect/decal/cleanable/blood/splatter/robotfluid(user.loc)
	after_outflow()

/datum/contact_controller/proc/outflow_container(obj/item/reagent_containers/C, mob/blame_mob)
	if(!istype(C, /obj/item/reagent_containers/glass) && !istype(C, /obj/item/reagent_containers/cup))
		return
	if(istype(blame_mob))
		log_combat(blame_mob, user, "caused an outflow into a container ([logdetails(C)]) from")
	else
		log_combat(user, blame_mob, "was made to outflow into a container ([logdetails(C)]) by")
	user.visible_message(span_lovebold("[user] spills into [C]!"))
	if(ishuman(user))
		C.reagents.add_reagent(/datum/reagent/consumable/nutriment/fluid, reagent_amount(blame_mob))
	else if(isxeno(user))
		C.reagents.add_reagent(/datum/reagent/consumable/nutriment/fluid/xeno/strong, reagent_amount(blame_mob))
	handle_outflow_drain(blame_mob)
	playsound(user, 'ntf_modular/sound/misc/mat/endout.ogg', 50, TRUE, 7, ignore_walls = FALSE)
	after_outflow()

/datum/contact_controller/proc/milk_container(obj/item/reagent_containers/C, mob/blame_mob)
	if(!istype(C, /obj/item/reagent_containers/glass) && !istype(C, /obj/item/reagent_containers/cup))
		return
	if(istype(blame_mob))
		log_combat(blame_mob, user, "milked into a container ([logdetails(C)])")
	else
		log_combat(user, blame_mob, "was milked into a container ([logdetails(C)]) by")
	user.visible_message(span_lovebold("[user] lactates into [C]!"))
	if(ishuman(user))
		C.reagents.add_reagent(/datum/reagent/consumable/milk/human, reagent_amount(blame_mob))
	else if(isxeno(user))
		C.reagents.add_reagent(/datum/reagent/consumable/milk/xeno, reagent_amount(blame_mob))
	handle_outflow_drain(blame_mob)
	playsound(user, 'ntf_modular/sound/misc/mat/endout.ogg', 50, TRUE, 7, ignore_walls = FALSE)
	after_outflow()

/datum/contact_controller/proc/reagent_amount(mob/blame_mob)
	var/skill_bonus = 0
	var/production_bonus = 0
	if(ishuman(user))
		production_bonus = user.skills?.contact * 5
	else if(isxeno(user))
		var/mob/living/carbon/xenomorph/xeno_user = user
		production_bonus = xeno_user.get_tier_bonus() * 10
	if(ishuman(blame_mob))
		skill_bonus = blame_mob.skills?.contact * 5
	else if(isxeno(blame_mob))
		var/mob/living/carbon/xenomorph/xeno_blame = blame_mob
		skill_bonus = xeno_blame.get_tier_bonus() * 5
	return (rand(5, 10) + skill_bonus + production_bonus)

/datum/contact_controller/proc/after_outflow()
	set_excitation(40)
	var/aphrotoxin_amount =  user.reagents.get_reagent_amount(/datum/reagent/toxin/xeno_aphrotoxin)
	if(aphrotoxin_amount)
		user.reagents.remove_reagent(/datum/reagent/toxin/xeno_aphrotoxin, (aphrotoxin_amount * 0.4) + 10)
	user.emote("voicehvy")
	playsound(user, 'ntf_modular/sound/misc/mat/end.ogg', 100, FALSE, 7, ignore_walls = FALSE)
	last_outflow_time = world.time
	if(isxeno(user))
		GLOB.round_statistics.xeno_surges++
	if(ishuman(user))
		if(ismonkey(user))
			GLOB.round_statistics.monkey_surges++
		else
			GLOB.round_statistics.human_surges++

/datum/contact_controller/proc/after_intimate_climax()
	if(user == target)
		return

/datum/contact_controller/proc/just_outflowed()
	return (last_outflow_time + 2 SECONDS >= world.time)


/datum/contact_controller/proc/set_excitation(amount)
	if(amount > excitation)
		last_excitation_increase_time = world.time
	excitation = clamp(amount, 0, MAX_EXCITATION)
	update_pink_screen()
	update_excitation_appearance()


/datum/contact_controller/proc/adjust_excitation(amount)
	set_excitation(excitation + amount)

/datum/contact_controller/proc/get_excitation_protrusion_state(has_storage = FALSE)
	switch(manual_excitation)
		if(CONTACT_MANUAL_EXCITATION_UNAROUSED)
			return has_storage ? PROTRUSION_STATE_STORED : PROTRUSION_STATE_FLACCID
		if(CONTACT_MANUAL_EXCITATION_PARTIAL)
			return PROTRUSION_STATE_FLACCID
		if(CONTACT_MANUAL_EXCITATION_FULL)
			return PROTRUSION_STATE_ERECT
	if(excitation >= 151)
		return PROTRUSION_STATE_ERECT
	if(has_storage && excitation >= 51)
		return PROTRUSION_STATE_FLACCID
	return has_storage ? PROTRUSION_STATE_STORED : PROTRUSION_STATE_FLACCID

/datum/contact_controller/proc/update_excitation_appearance()
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/human = user
	if(!human.contact_has_protrusion())
		return
	var/new_protrusion_state = get_excitation_protrusion_state(!!human.protrusion_storage)
	if((new_protrusion_state in list(PROTRUSION_STATE_STORED, PROTRUSION_STATE_PARTIAL)) && !human.protrusion_storage)
		new_protrusion_state = PROTRUSION_STATE_FLACCID
	if(human.protrusion_state == new_protrusion_state)
		return
	human.protrusion_state = new_protrusion_state
	human.update_bodyplan(FALSE)

/datum/contact_controller/proc/perform_deepthroat_oxyloss(mob/living/action_target, oxyloss_amt)
	if(action_target.mind && !(action_target.client?.prefs.contact_pref_flags & CONTACTPREF_CHOKING))
		return FALSE
	var/oxyloss_multiplier = 0
	switch(force)
		if(CONTACT_FORCE_LOW)
			oxyloss_multiplier = 0
		if(CONTACT_FORCE_MID)
			oxyloss_multiplier = 0
		if(CONTACT_FORCE_HIGH)
			oxyloss_multiplier = 1.0
		if(CONTACT_FORCE_EXTREME)
			oxyloss_multiplier = 2.0
	oxyloss_amt *= oxyloss_multiplier
	if(oxyloss_amt <= 0)
		return FALSE
	if(isxeno(action_target))
		var/mob/living/carbon/xenomorph/xeno_target = action_target
		if(xeno_target.stun_health_damage == xeno_target.health)
			xeno_target.adjustBruteLoss(oxyloss_amt*2)
		else
			xeno_target.use_stun_health(oxyloss_amt*2)
		if(xeno_target.stun_health_damage > xeno_target.health * 0.66)
			action_target.emote(pick(list("gag", "choke", "choke")))
	else
		action_target.adjustOxyLoss(oxyloss_amt)
		// Indicate someone is choking through contact
		if(action_target.getOxyLoss() >= 50 && prob(33))
			action_target.emote(pick(list("gag", "choke", "choke")))
	//To show that they are choking
	var/choke_message = pick("gasps for air!", "chokes!")
	if(prob(33) && oxyloss_amt >= 1)
		action_target.visible_message(span_warning("[action_target] [choke_message]"))
		action_target.emote("gasp")
	return TRUE

/datum/contact_controller/proc/perform_contact_action(mob/living/action_target, excitation_amt, pain_amt, giving)
	var/datum/contact_action/action = CONTACT_ACTION(current_action)
	var/healing_amount = (action?.can_heal(user, target, action_target)) ? rand(1, 3) : 0
	action_target.contact.receive_contact_action(excitation_amt, pain_amt, giving, force, speed, healing_amount, user)

/datum/contact_controller/proc/receive_contact_action(excitation_amt, pain_amt, giving, applied_force, applied_speed, healing_amount, mob/living/blame_mob)
	excitation_amt *= get_force_pleasure_multiplier(applied_force, giving)
	pain_amt *= get_force_pain_multiplier(applied_force)
	pain_amt *= get_speed_pain_multiplier(applied_speed)

	var/blame_mob_contactskill = 0
	if(blame_mob.skills)
		blame_mob_contactskill = blame_mob.skills.contact

	SEND_SIGNAL(user, COMSIG_RECEIVED_CONTACT, blame_mob)
	if(healing_amount)
		//go go gadget contact healing.. magic?
		if(blame_mob != user && istype(blame_mob) && blame_mob.contact)
			switch(blame_mob.contact.drain_style)
				if(CONTACT_DRAIN_STYLE_HEAL_TARGET)
					if(user.buckled || user.lying_angle) //gooder resting
						healing_amount *= 2
					if(ishuman(user))
						user.heal_overall_damage(healing_amount*(1+blame_mob_contactskill), healing_amount*(1+blame_mob_contactskill), TRUE, TRUE)
					if(isxeno(user))
						var/mob/living/carbon/xenomorph/xeno_user = user
						xeno_user.gain_stun_health(5*(1+blame_mob_contactskill), TRUE)
						var/heal_amount = (healing_amount*2)*(1+blame_mob_contactskill) + (xeno_user.recovery_aura * xeno_user.maxHealth * 0.01)
						HEAL_XENO_DAMAGE(xeno_user, heal_amount, FALSE)
				if(CONTACT_DRAIN_STYLE_DRAIN_STAMINA)
					if((!(user.mind)) || (user.client?.prefs.contact_pref_flags & CONTACTPREF_STAMINA_DRAIN))
						blame_mob.heal_overall_damage((healing_amount*0.5)+(3*blame_mob_contactskill), (healing_amount*0.3)+(3*blame_mob_contactskill), TRUE, TRUE)
						if(isxeno(user))
							var/mob/living/carbon/xenomorph/xeno_user = user
							xeno_user.use_stun_health(healing_amount*(2+blame_mob_contactskill))
						else
							user.adjustStaminaLoss(healing_amount*(1+blame_mob_contactskill))
				if(CONTACT_DRAIN_STYLE_DRAIN_BLOOD_FAST)
					if((!(user.mind)) || (user.client?.prefs.contact_pref_flags & CONTACTPREF_BLOOD_DRAIN))
						blame_mob.heal_overall_damage(healing_amount*(1+blame_mob_contactskill), healing_amount*(1+blame_mob_contactskill), TRUE, TRUE)
						if(isxeno(user))
							user.adjustBruteLoss(healing_amount/2)
						else
							user.adjust_blood_volume(-healing_amount/2)
				if(CONTACT_DRAIN_STYLE_DRAIN_BLOOD_SLOW)
					if((!(user.mind)) || (user.client?.prefs.contact_pref_flags & CONTACTPREF_BLOOD_DRAIN))
						blame_mob.heal_overall_damage(healing_amount*(1+blame_mob_contactskill), healing_amount*(1+blame_mob_contactskill), TRUE, TRUE)
						if(isxeno(user))
							user.adjustBruteLoss(healing_amount/2)
						else
							user.adjust_blood_volume(-healing_amount/2)

	adjust_excitation(excitation_amt+blame_mob_contactskill)
	if((!(user.mind)) || (user.client?.prefs.contact_pref_flags & CONTACTPREF_ROUGH_CONTACT))
		damage_from_pain(pain_amt)
	try_do_moan(excitation_amt, pain_amt, applied_force, giving)
	if((!(user.mind)) || (user.client?.prefs.contact_pref_flags & CONTACTPREF_ROUGH_CONTACT))
		try_do_pain_effect(pain_amt, giving)

/datum/contact_controller/proc/damage_from_pain(pain_amt)
	if(pain_amt < PAIN_MINIMUM_FOR_DAMAGE)
		return
	var/damage = (pain_amt / PAIN_DAMAGE_DIVISOR)
	user.adjustBruteLoss(damage, TRUE)

/datum/contact_controller/proc/try_do_moan(excitation_amt, pain_amt, applied_force, giving)
	if(excitation_amt < 1.5)
		return
	if(user.stat != CONSCIOUS)
		return
	if(last_moan + MOAN_COOLDOWN >= world.time)
		return
	if(prob(50))
		return
	var/chosen_emote
	switch(excitation_amt)
		if(0 to 5)
			chosen_emote = "voicelight"
		if(5 to INFINITY)
			chosen_emote = "voicehvy"

	if(pain_amt >= PAIN_MILD_EFFECT)
		if(giving)
			if(prob(30))
				chosen_emote = "sigh"
		else
			if(prob(40))
				chosen_emote = "pain"
	if(pain_amt >= PAIN_MED_EFFECT)
		if(giving)
			if(prob(50))
				chosen_emote = "sigh"
		else
			if(prob(60))
				// Because males have atrocious whimper noise
				if(user.gender == FEMALE && prob(50))
					chosen_emote = "whimper"
				else
					chosen_emote = "cry"

	last_moan = world.time
	user.emote(chosen_emote)

/datum/contact_controller/proc/try_do_pain_effect(pain_amt, giving)
	if(pain_amt < PAIN_MILD_EFFECT)
		return
	if(last_pain + PAIN_COOLDOWN >= world.time)
		return
	if(prob(50))
		return
	last_pain = world.time
	if(pain_amt >= PAIN_HIGH_EFFECT)
		var/pain_msg = pick(list("IT HURTS!!!", "IT NEEDS TO STOP!!!", "I CAN'T TAKE IT ANYMORE!!!"))
		to_chat(user, span_boldwarning(pain_msg))
		user.flash_pain()
		if(prob(70) && user.stat == CONSCIOUS)
			user.visible_message(span_warning("[user] shudders in pain!"))
	else if(pain_amt >= PAIN_MED_EFFECT)
		var/pain_msg = pick(list("It hurts!", "It pains me!"))
		to_chat(user, span_boldwarning(pain_msg))
		user.flash_pain()
		if(prob(40) && user.stat == CONSCIOUS)
			user.visible_message(span_warning("[user] shudders in pain!"))
	else
		var/pain_msg = pick(list("It hurts a little...", "It stings...", "I'm aching..."))
		to_chat(user, span_warning(pain_msg))

/datum/contact_controller/proc/check_active_outflow()
	if(excitation < ACTIVE_OUTFLOW_THRESHOLD)
		return FALSE
	if(!can_outflow())
		return FALSE
	return TRUE

/datum/contact_controller/proc/can_outflow()
	return TRUE

/datum/contact_controller/proc/handle_passive_outflow(mob/blame_mob)
	if(excitation < PASSIVE_OUTFLOW_THRESHOLD)
		return
	if(!can_outflow())
		return FALSE
	outflow(blame_mob)

/datum/contact_controller/proc/handle_container_outflow(mob/blame_mob)
	if(excitation < PASSIVE_OUTFLOW_THRESHOLD)
		return
	if(!can_outflow())
		return FALSE
	outflow_container(user.get_active_held_item(), blame_mob)

/datum/contact_controller/proc/handle_container_milk(mob/blame_mob)
	if(excitation < PASSIVE_OUTFLOW_THRESHOLD)
		return
	milk_container(user.get_active_held_item(), blame_mob)

/datum/contact_controller/proc/handle_protrusion_milking(mob/living/carbon/human/milker)
	if(excitation < ACTIVE_OUTFLOW_THRESHOLD)
		return
	if(!can_outflow())
		return FALSE
	outflow_container(milker.get_active_held_item(), milker)

/datum/contact_controller/proc/handle_mammary_milking(mob/living/carbon/human/milker)
	if(excitation < ACTIVE_OUTFLOW_THRESHOLD)
		return
	milk_container(milker.get_active_held_item(), milker)

/datum/contact_controller/proc/can_use_protrusion()
	if(!user.client)
		return TRUE //return true for clientless shit anyway
	if(isxeno(user))
		var/mob/living/carbon/xenomorph/userxeno = user
		if(userxeno.client?.prefs?.xenogender >= 3)
			return TRUE
	if(ishuman(user))
		if(user.client?.prefs?.bodyplan_protrusion)
			return TRUE
	return FALSE

/datum/contact_controller/proc/can_use_gonads()
	if(!user.client)
		return TRUE //return true for clientless shit anyway
	if(isxeno(user))
		var/mob/living/carbon/xenomorph/userxeno = user
		if(userxeno.client?.prefs?.xenogender >= 3)
			return TRUE
	if(ishuman(user))
		if(user.client?.prefs?.bodyplan_gonads)
			return TRUE
	return FALSE

/datum/contact_controller/proc/can_use_canal()
	if(!user.client)
		return TRUE //return true for clientless shit anyway
	if(ishuman(user))
		if(user.client?.prefs?.bodyplan_canal)
			return TRUE
	return FALSE

/datum/contact_controller/proc/can_use_tail()
	if(!user.client)
		return TRUE //return true for clientless shit anyway
	if(isxeno(user))
		return TRUE
	if(user.client?.prefs?.tail)
		return TRUE
	return FALSE

/datum/contact_controller/proc/can_use_mammaries()
	if(!user.client)
		return TRUE //return true for clientless shit anyway
	if(isxeno(target))
		var/mob/living/carbon/xenomorph/userxeno = user
		if(userxeno.client?.prefs?.xenogender == 2 || userxeno.client?.prefs?.xenogender == 4)
			return TRUE
	if(ishuman(user))
		if(user.client?.prefs?.bodyplan_mammaries)
			return TRUE
	return FALSE

/datum/contact_controller/proc/considered_limp()
	if(excitation >= EXCITATION_HARD_ON_THRESHOLD)
		return FALSE
	return TRUE

/datum/contact_controller/proc/process_contact(dt)
	handle_excitation_unhorny(dt)
	handle_passive_outflow(user)
	update_proximity_ui()

/datum/contact_controller/proc/update_proximity_ui()
	if(!target)
		return
	var/target_adjacent = user.Adjacent(target)
	if(last_ui_target_adjacent == target_adjacent)
		return
	last_ui_target_adjacent = target_adjacent
	SStgui.update_uis(src)

/datum/contact_controller/proc/handle_excitation_unhorny(dt)
	if(!can_outflow())
		adjust_excitation(-dt * IMPOTENT_EXCITATION_LOSS_RATE)
	if(last_excitation_increase_time + EXCITATION_TIME_TO_UNHORNY >= world.time)
		return
	var/rate
	switch(excitation)
		if(-INFINITY to 25)
			rate = EXCITATION_LOW_UNHORNY_RATE
		if(25 to 40)
			rate = EXCITATION_MID_UNHORNY_RATE
		if(40 to INFINITY)
			rate = EXCITATION_HIGH_UNHORNY_RATE
	adjust_excitation(-dt * rate)

/datum/contact_controller/proc/show_ui()
	ui_interact(user)

/datum/contact_controller/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "MobInteraction")
		ui.open()

/datum/contact_controller/ui_state(mob/user)
	return GLOB.always_state

/datum/contact_controller/ui_data(mob/ui_user)
	var/current_action_name
	if(current_action)
		var/datum/contact_action/action = CONTACT_ACTION(current_action)
		current_action_name = action?.name
	var/list/data = list(
		"targetName" = target ? target.name : "No target",
		"isTargetSelf" = target == user,
		"excitation" = excitation,
		"targetExcitation" = target?.contact?.excitation || 0,
		"maxExcitation" = MAX_EXCITATION,
		"speed" = get_speed_plaintext(),
		"force" = get_force_plaintext(),
		"drainStyle" = get_drain_style_plaintext(),
		"manualExcitation" = get_manual_excitation_plaintext(),
		"doUntilFinished" = do_until_finished,
		"showUnavailableParts" = show_unavailable_part_actions,
		"isTargetAdjacent" = !target || user.Adjacent(target),
		"currentAction" = current_action_name,
		"canUseManualExcitation" = user.contact_has_protrusion(),
		"actions" = list(),
		"bodyplan" = get_bodyplan_panel_data(),
		"bodyplanControls" = get_bodyplan_control_data(),
		"protrusionStorageVisible" = contact_protrusion_storage_visible(),
	)
	for(var/action_type in GLOB.contact_actions)
		var/datum/contact_action/action = CONTACT_ACTION(action_type)
		if(!action.shows_on_menu(user, target))
			continue
		var/action_enabled = can_perform_action(action_type)
		var/action_available_if_near = action_enabled || can_perform_action(action_type, FALSE)
		if(!action_enabled && current_action != action_type)
			if(!action_available_if_near && (!show_unavailable_part_actions || !action.is_unavailable_due_to_parts(user, target)))
				continue
		data["actions"] += list(list(
			"name" = action.name,
			"ref" = "[action_type]",
			"enabled" = action_enabled,
			"active" = current_action == action_type,
			"color" = action.menu_color,
			"disabledReason" = action_available_if_near ? "Move closer" : null,
			"sortOrder" = action.menu_priority,
		))
	return data

/datum/contact_controller/ui_act(action, list/params)
	. = ..()
	if(.)
		return
	if(!user || usr != user)
		return

	switch(action)
		if("action")
			var/action_path = text2path(params["action_type"])
			var/datum/contact_action/contact_action = CONTACT_ACTION(action_path)
			if(!contact_action)
				return TRUE
			try_start_action(action_path)
			return TRUE
		if("stop")
			try_stop_current_action()
			return TRUE
		if("speed_up")
			adjust_speed(1)
			return TRUE
		if("speed_down")
			adjust_speed(-1)
			return TRUE
		if("force_up")
			adjust_force(1)
			return TRUE
		if("force_down")
			adjust_force(-1)
			return TRUE
		if("drain_style_up")
			adjust_drain_style(1)
			return TRUE
		if("drain_style_down")
			adjust_drain_style(-1)
			return TRUE
		if("manual_excitation_up")
			adjust_excitation_manual(1)
			return TRUE
		if("manual_excitation_down")
			adjust_excitation_manual(-1)
			return TRUE
		if("toggle_finished")
			do_until_finished = !do_until_finished
			return TRUE
		if("toggle_unavailable_parts")
			show_unavailable_part_actions = !show_unavailable_part_actions
			return TRUE
		if("toggle_bodyplan_accessibility")
			toggle_bodyplan_accessibility(params["bodyplan"])
			return TRUE
		if("toggle_bodyplan_visibility")
			set_bodyplan_visibility(params["bodyplan"], params["visibility"])
			return TRUE
		if("toggle_bodyplan_excitation")
			set_bodyplan_excitation(params["bodyplan"], params["excitation"])
			return TRUE
		if("bodyplan_dropdown")
			handle_bodyplan_dropdown(params["field"], params["value"])
			return TRUE
		if("bodyplan_size")
			handle_bodyplan_size(params["field"], params["value"])
			return TRUE
		if("bodyplan_reset")
			reset_bodyplan_panel_data()
			return TRUE

/datum/contact_controller/proc/contact_protrusion_storage_visible()
	if(!ishuman(user))
		return FALSE
	var/mob/living/carbon/human/human = user
	return protrusion_style_supports_storage(human.protrusion)

/datum/contact_controller/proc/get_bodyplan_option_keys(list/options)
	. = list()
	for(var/entry in options)
		. += entry

/datum/contact_controller/proc/get_bodyplan_control_data()
	. = list()
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/human = user
	var/list/rows = list(
		list("style" = "protrusion", "label" = "Protrusion", "active" = !!human.protrusion, "can_arouse" = TRUE),
		list("style" = "gonads", "label" = "Gonads", "active" = !!human.gonads && human.gonads_size > 0),
		list("style" = "canal", "label" = "Canal", "active" = !!human.canal),
		list("style" = "mammaries", "label" = "Mammaries", "active" = !!human.mammaries && human.mammaries_size > 0),
		list("style" = "posterior", "label" = "Posterior", "active" = !!human.posterior && human.posterior_size > 0),
		list("style" = "abdomen", "label" = "Abdomen", "active" = !!human.abdomen && human.abdomen_size > 0),
	)
	for(var/list/row in rows)
		var/style = row["style"]
		. += list(list(
			"slot" = style,
			"name" = row["label"],
			"active" = row["active"],
			"visibility" = human.contact_bodyplan_visibility_mode(style),
			"alwaysAccessible" = human.contact_bodyplan_always_accessible(style),
			"canArouse" = row["can_arouse"] || FALSE,
			"excited" = get_bodyplan_excitation_state(style),
		))

/datum/contact_controller/proc/get_bodyplan_excitation_state(style)
	if(style != "protrusion")
		return CONTACT_MANUAL_EXCITATION_UNAROUSED
	switch(manual_excitation)
		if(CONTACT_MANUAL_EXCITATION_UNAROUSED)
			return CONTACT_MANUAL_EXCITATION_UNAROUSED
		if(CONTACT_MANUAL_EXCITATION_PARTIAL)
			return CONTACT_MANUAL_EXCITATION_PARTIAL
		if(CONTACT_MANUAL_EXCITATION_FULL)
			return CONTACT_MANUAL_EXCITATION_FULL
	if(excitation >= 151)
		return CONTACT_MANUAL_EXCITATION_FULL
	if(excitation >= 51)
		return CONTACT_MANUAL_EXCITATION_PARTIAL
	return CONTACT_MANUAL_EXCITATION_UNAROUSED

/datum/contact_controller/proc/toggle_bodyplan_accessibility(style)
	if(!ishuman(user) || !bodyplan_visual_by_style(style))
		return
	var/mob/living/carbon/human/human = user
	human.contact_toggle_bodyplan_accessibility(style)

/datum/contact_controller/proc/set_bodyplan_visibility(style, mode)
	if(!ishuman(user) || !bodyplan_visual_by_style(style))
		return
	var/mob/living/carbon/human/human = user
	if(human.contact_set_bodyplan_visibility_mode(style, mode))
		human.update_bodyplan(FALSE)

/datum/contact_controller/proc/set_bodyplan_excitation(style, state)
	if(style != "protrusion" || !user.contact_has_protrusion())
		return
	switch(state)
		if(CONTACT_MANUAL_EXCITATION_UNAROUSED, CONTACT_MANUAL_EXCITATION_PARTIAL, CONTACT_MANUAL_EXCITATION_FULL)
			manual_excitation = state
		else
			return
	update_excitation_appearance()

/datum/contact_controller/proc/get_bodyplan_panel_data()
	. = list()
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/human = user
	. += list(list(
		"id" = "protrusion",
		"label" = "Bodyplan",
		"value" = GLOB.possible_protrusion_sprite_names[human.protrusion] || "Default",
		"options" = get_bodyplan_option_keys(GLOB.possible_protrusion_sprites),
	))
	. += list(list(
		"id" = "protrusionStorage",
		"label" = "Protrusion Cover",
		"value" = GLOB.possible_protrusion_storage_names[human.protrusion_storage] || "None",
		"options" = get_bodyplan_option_keys(GLOB.possible_protrusion_storage),
	))
	. += list(list(
		"id" = "protrusionDisplay",
		"label" = "Protrusion Display",
		"value" = GLOB.possible_protrusion_state_names[human.protrusion_state == PROTRUSION_STATE_PARTIAL ? PROTRUSION_STATE_FLACCID : human.protrusion_state] || "Relaxed",
		"options" = get_bodyplan_option_keys(GLOB.possible_protrusion_states),
	))
	. += list(list(
		"id" = "posterior",
		"label" = "Posterior",
		"value" = GLOB.possible_posterior_sprite_names[human.posterior] || "None",
		"options" = get_bodyplan_option_keys(GLOB.possible_posterior_sprites),
	))
	. += list(list(
		"id" = "posteriorSize",
		"label" = "Posterior Size",
		"size" = human.posterior_size,
		"min" = 1,
		"max" = 8,
	))
	. += list(list(
		"id" = "mammaries",
		"label" = "Mammaries",
		"value" = GLOB.possible_mammary_sprite_names[human.mammaries] || "None",
		"options" = get_bodyplan_option_keys(GLOB.possible_mammary_sprites),
	))
	. += list(list(
		"id" = "mammariesSize",
		"label" = "Mammary Size",
		"value" = GLOB.mammary_number_to_size["[human.mammaries_size]"] || "C",
		"sizeOptions" = get_bodyplan_option_keys(GLOB.mammary_size_to_number),
	))
	. += list(list(
		"id" = "canal",
		"label" = "Canal",
		"value" = GLOB.possible_canal_sprite_names[human.canal] || "Default",
		"options" = get_bodyplan_option_keys(GLOB.possible_canal_sprites),
	))
	. += list(list(
		"id" = "gonads",
		"label" = "Gonads",
		"value" = GLOB.possible_gonad_sprite_names[human.gonads] || "None",
		"options" = get_bodyplan_option_keys(GLOB.possible_gonad_sprites),
	))
	. += list(list(
		"id" = "gonadsSize",
		"label" = "Gonad Size",
		"size" = human.gonads_size,
		"min" = 0,
		"max" = 8,
	))
	. += list(list(
		"id" = "abdomen",
		"label" = "Abdomen",
		"value" = GLOB.possible_abdomen_sprite_names[human.abdomen] || "None",
		"options" = get_bodyplan_option_keys(GLOB.possible_abdomen_sprites),
	))
	. += list(list(
		"id" = "abdomenSize",
		"label" = "Abdomen Size",
		"size" = human.abdomen_size,
		"min" = 0,
		"max" = 10,
	))
	. += list(list(
		"id" = "protrusionSize",
		"label" = "Protrusion Size",
		"size" = human.protrusion_size,
		"min" = 1,
		"max" = 7,
	))

/datum/contact_controller/proc/handle_bodyplan_dropdown(field, value)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/human = user
	switch(field)
		if("protrusion")
			if(!(value in GLOB.possible_protrusion_sprites))
				return
			human.protrusion = GLOB.possible_protrusion_sprites[value]
			if(!protrusion_style_supports_storage(human.protrusion))
				human.protrusion_storage = null
				if(human.protrusion_state in list(PROTRUSION_STATE_STORED, PROTRUSION_STATE_PARTIAL))
					human.protrusion_state = PROTRUSION_STATE_FLACCID
			human.client?.prefs?.bodyplan_protrusion = human.protrusion
			human.client?.prefs?.bodyplan_protrusion_storage = human.protrusion_storage
		if("protrusionStorage")
			if(!protrusion_style_supports_storage(human.protrusion) || !(value in GLOB.possible_protrusion_storage))
				return
			human.protrusion_storage = GLOB.possible_protrusion_storage[value]
			if(!human.protrusion_storage && (human.protrusion_state in list(PROTRUSION_STATE_STORED, PROTRUSION_STATE_PARTIAL)))
				human.protrusion_state = PROTRUSION_STATE_FLACCID
			human.client?.prefs?.bodyplan_protrusion_storage = human.protrusion_storage
		if("protrusionDisplay")
			if(!(value in GLOB.possible_protrusion_states))
				return
			human.protrusion_state = GLOB.possible_protrusion_states[value]
			if((human.protrusion_state in list(PROTRUSION_STATE_STORED, PROTRUSION_STATE_PARTIAL)) && !human.protrusion_storage)
				human.protrusion_state = PROTRUSION_STATE_FLACCID
			switch(human.protrusion_state)
				if(PROTRUSION_STATE_STORED)
					manual_excitation = CONTACT_MANUAL_EXCITATION_UNAROUSED
				if(PROTRUSION_STATE_FLACCID, PROTRUSION_STATE_PARTIAL)
					manual_excitation = CONTACT_MANUAL_EXCITATION_PARTIAL
				if(PROTRUSION_STATE_ERECT)
					manual_excitation = CONTACT_MANUAL_EXCITATION_FULL
		if("posterior")
			if(!(value in GLOB.possible_posterior_sprites))
				return
			human.posterior = GLOB.possible_posterior_sprites[value]
			human.client?.prefs?.bodyplan_posterior = human.posterior
		if("mammaries")
			if(!(value in GLOB.possible_mammary_sprites))
				return
			human.mammaries = GLOB.possible_mammary_sprites[value]
			human.client?.prefs?.bodyplan_mammaries = human.mammaries
		if("canal")
			if(!(value in GLOB.possible_canal_sprites))
				return
			human.canal = GLOB.possible_canal_sprites[value]
			human.client?.prefs?.bodyplan_canal = human.canal
		if("gonads")
			if(!(value in GLOB.possible_gonad_sprites))
				return
			human.gonads = GLOB.possible_gonad_sprites[value]
			human.client?.prefs?.bodyplan_gonads = human.gonads
		if("abdomen")
			if(!(value in GLOB.possible_abdomen_sprites))
				return
			human.abdomen = GLOB.possible_abdomen_sprites[value]
			human.client?.prefs?.bodyplan_abdomen = human.abdomen
		else
			return
	if(field in list("protrusion", "protrusionStorage"))
		update_excitation_appearance()
	human.update_bodyplan()

/datum/contact_controller/proc/handle_bodyplan_size(field, value)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/human = user
	switch(field)
		if("posteriorSize")
			human.posterior_size = sanitize_integer(value, 1, 8, initial(human.posterior_size))
			human.client?.prefs?.bodyplan_posterior_size = human.posterior_size
		if("mammariesSize")
			if(!(value in GLOB.mammary_size_to_number))
				return
			human.mammaries_size = GLOB.mammary_size_to_number[value]
			human.client?.prefs?.bodyplan_mammaries_size = human.mammaries_size
		if("protrusionSize")
			human.protrusion_size = sanitize_integer(value, 1, 7, initial(human.protrusion_size))
			human.client?.prefs?.bodyplan_protrusion_size = human.protrusion_size
		if("abdomenSize")
			human.abdomen_size = sanitize_integer(value, 0, 10, initial(human.abdomen_size))
			human.client?.prefs?.bodyplan_abdomen_size = human.abdomen_size
		if("gonadsSize")
			human.gonads_size = sanitize_integer(value, 0, 8, initial(human.gonads_size))
			human.client?.prefs?.bodyplan_gonads_size = human.gonads_size
		else
			return
	human.update_bodyplan()

/datum/contact_controller/proc/reset_bodyplan_panel_data()
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/human = user
	human.mammaries = null
	human.posterior = null
	human.protrusion = null
	human.protrusion_storage = null
	human.protrusion_state = initial(human.protrusion_state)
	human.canal = null
	human.abdomen = null
	human.gonads = null
	human.mammaries_size = initial(human.mammaries_size)
	human.posterior_size = initial(human.posterior_size)
	human.protrusion_size = initial(human.protrusion_size)
	human.abdomen_size = initial(human.abdomen_size)
	human.gonads_size = initial(human.gonads_size)
	human.contact_bodyplan_visibility = null
	human.contact_bodyplan_accessibility = null
	human.client?.prefs?.bodyplan_mammaries = null
	human.client?.prefs?.bodyplan_posterior = null
	human.client?.prefs?.bodyplan_protrusion = null
	human.client?.prefs?.bodyplan_protrusion_storage = null
	human.client?.prefs?.bodyplan_canal = null
	human.client?.prefs?.bodyplan_abdomen = null
	human.client?.prefs?.bodyplan_gonads = null
	human.client?.prefs?.bodyplan_mammaries_size = human.mammaries_size
	human.client?.prefs?.bodyplan_posterior_size = human.posterior_size
	human.client?.prefs?.bodyplan_protrusion_size = human.protrusion_size
	human.client?.prefs?.bodyplan_abdomen_size = human.abdomen_size
	human.client?.prefs?.bodyplan_gonads_size = human.gonads_size
	update_excitation_appearance()
	human.update_bodyplan()

/datum/contact_controller/Topic(href, href_list)
	if(usr != user)
		return
	switch(href_list["task"])
		if("action")
			var/action_path = text2path(href_list["action_type"])
			var/datum/contact_action/action = CONTACT_ACTION(action_path)
			if(!action)
				return
			try_start_action(action_path)
		if("stop")
			try_stop_current_action()
		if("speed_up")
			adjust_speed(1)
		if("speed_down")
			adjust_speed(-1)
		if("force_up")
			adjust_force(1)
		if("force_down")
			adjust_force(-1)
		if("drain_style_up")
			adjust_drain_style(1)
		if("drain_style_down")
			adjust_drain_style(-1)
		if("manual_excitation_up")
			adjust_excitation_manual(1)
		if("manual_excitation_down")
			adjust_excitation_manual(-1)
		if("toggle_finished")
			do_until_finished = !do_until_finished
	show_ui()

/mob/living/Topic(href, href_list)
	. = ..()
	if(.)
		return
	if(!client)
		return
	if(href_list["contact_prefs_toggle_on"])
		ENABLE_BITFIELD(client.prefs.contact_pref_flags, text2num(href_list["contact_prefs_toggle_on"]))
		. = TRUE
	if(href_list["contact_prefs_toggle_off"])
		DISABLE_BITFIELD(client.prefs.contact_pref_flags, text2num(href_list["contact_prefs_toggle_off"]))
		. = TRUE
	if(. && usr?.client)
		contact_prefs()

/datum/contact_controller/proc/try_stop_current_action()
	if(!current_action)
		return
	desire_stop = TRUE

/datum/contact_controller/proc/stop_current_action()
	if(!current_action)
		return
	var/datum/contact_action/action = CONTACT_ACTION(current_action)
	action.on_finish(user, target)
	desire_stop = FALSE
	current_action = null

/datum/contact_controller/proc/try_start_action(action_type)
	if(action_type == current_action)
		try_stop_current_action()
		return
	if(current_action != null)
		try_stop_current_action()
		return
	if(!action_type)
		return
	if(!can_perform_action(action_type))
		return
	// Set vars
	desire_stop = FALSE
	current_action = action_type
	var/datum/contact_action/action = CONTACT_ACTION(current_action)
	if(iscarbon(target) && iscarbon(user))
		log_combat(user, target, "Started contact action: [action.name]")
		SEND_SIGNAL(target, COMSIG_STARTED_CONTACT_UPON, user)
	INVOKE_ASYNC(src, PROC_REF(contact_action_loop))

/datum/contact_controller/proc/contact_action_loop()
	// Do action loop
	var/performed_action_type = current_action
	var/datum/contact_action/action = CONTACT_ACTION(current_action)
	action.on_start(user, target)
	while(TRUE)
		if(user.getStaminaLoss() > 150)
			break
		//loc check for proximity instead of move disruption.
		if(action.check_proximity && !(target in view(1, user)))
			if(current_action)
				stop_current_action()
			return
		if(!do_mob(user, target, (action.do_time / get_speed_multiplier()), null, null, ignore_flags = IGNORE_HAND|IGNORE_HELD_ITEM|IGNORE_LOC_CHANGE|IGNORE_USER_LOC_CHANGE|IGNORE_TARGET_LOC_CHANGE))
			break
		if(current_action == null || performed_action_type != current_action)
			break
		if(!can_perform_action(current_action))
			break
		if(action.is_finished(user, target))
			break
		if(desire_stop)
			break
		action.on_perform(user, target)
		// It could want to finish afterwards the performed action
		if(action.is_finished(user, target))
			break
		if(!action.continous)
			break
	stop_current_action()

/datum/contact_controller/proc/can_perform_action(action_type, check_proximity = TRUE)
	if(!action_type)
		return FALSE
	var/datum/contact_action/action = CONTACT_ACTION(action_type)
	if(!inherent_perform_check(action_type, check_proximity))
		return FALSE
	if(!action.can_perform(user, target))
		return FALSE
	if(!action.meets_anatomy_requirements(user, target))
		return FALSE
	return TRUE

/datum/contact_controller/proc/inherent_perform_check(action_type, check_proximity = TRUE)
	var/datum/contact_action/action = CONTACT_ACTION(action_type)
	if(!target)
		return FALSE
	if(user.stat != CONSCIOUS)
		return FALSE
	if(check_proximity && action.check_proximity && !user.Adjacent(target))
		return FALSE
	if(action.check_incapacitated && user.incapacitated())
		return FALSE
	var/mob/living/carbon/human/userino = user
	if(action.check_same_tile)
		var/same_tile = (get_turf(user) == get_turf(target))
		var/grab_bypass = (action.aggro_grab_instead_same_tile && userino.get_highest_grab_state_on(target) == GRAB_AGGRESSIVE)
		if(!same_tile && !grab_bypass)
			return FALSE
	if(action.require_grab && (!isxeno(target) || !ishuman(user))) //don't ask humans to grab xenos, because they can't
		var/grabstate = userino.get_highest_grab_state_on(target)
		if(grabstate == null || grabstate < action.required_grab_state)
			return FALSE
	return TRUE

/datum/contact_controller/proc/set_target(mob/living/new_target)
	if(target)
		UnregisterSignal(target, COMSIG_QDELETING)
	if(new_target)
		RegisterSignal(new_target, COMSIG_QDELETING, PROC_REF(on_target_destroy))
	target = new_target

/datum/contact_controller/proc/get_speed_multiplier()
	switch(speed)
		if(CONTACT_SPEED_LOW)
			. = 2
		if(CONTACT_SPEED_MID)
			. = 3
		if(CONTACT_SPEED_HIGH)
			. = 5
		if(CONTACT_SPEED_EXTREME)
			. = 7
	. /= user.do_after_coefficent()
	if(isxenorunner(user))
		. += 2 //speed

/datum/contact_controller/proc/get_stamina_cost_multiplier()
	switch(force)
		if(CONTACT_FORCE_LOW)
			return 0.5
		if(CONTACT_FORCE_MID)
			return 1
		if(CONTACT_FORCE_HIGH)
			return 1.25
		if(CONTACT_SPEED_EXTREME)
			return 1.5

/datum/contact_controller/proc/get_force_pleasure_multiplier(passed_force, giving)
	switch(passed_force)
		if(CONTACT_FORCE_LOW)
			if(giving)
				return 0.6
			else
				return 0.6
		if(CONTACT_FORCE_MID)
			if(giving)
				return 1.0
			else
				return 1.0
		if(CONTACT_FORCE_HIGH)
			if(giving)
				return 1.4
			else
				return 1.0
		if(CONTACT_FORCE_EXTREME)
			if(giving)
				return 1.6
			else
				return 0.6

/datum/contact_controller/proc/get_force_pain_multiplier(passed_force)
	switch(passed_force)
		if(CONTACT_FORCE_LOW)
			return 0.5
		if(CONTACT_FORCE_MID)
			return 1.0
		if(CONTACT_FORCE_HIGH)
			return 1.5
		if(CONTACT_FORCE_EXTREME)
			return 2.0

/datum/contact_controller/proc/get_speed_pain_multiplier(passed_speed)
	switch(passed_speed)
		if(CONTACT_SPEED_LOW)
			return 0.8
		if(CONTACT_SPEED_MID)
			return 1.0
		if(CONTACT_SPEED_HIGH)
			return 1.2
		if(CONTACT_SPEED_EXTREME)
			return 1.4

/datum/contact_controller/proc/get_force_string()
	switch(force)
		if(CONTACT_FORCE_LOW)
			return "<font color='#eac8de'>GENTLE</font>"
		if(CONTACT_FORCE_MID)
			return "<font color='#e9a8d1'>FIRM</font>"
		if(CONTACT_FORCE_HIGH)
			return "<font color='#f05ee1'>ROUGH</font>"
		if(CONTACT_FORCE_EXTREME)
			return "<font color='#d146f5'>BRUTAL</font>"

/datum/contact_controller/proc/get_force_plaintext()
	switch(force)
		if(CONTACT_FORCE_LOW)
			return "Gentle"
		if(CONTACT_FORCE_MID)
			return "Firm"
		if(CONTACT_FORCE_HIGH)
			return "Rough"
		if(CONTACT_FORCE_EXTREME)
			return "Brutal"

/datum/contact_controller/proc/get_speed_string()
	switch(speed)
		if(CONTACT_SPEED_LOW)
			return "<font color='#eac8de'>SLOW</font>"
		if(CONTACT_SPEED_MID)
			return "<font color='#e9a8d1'>STEADY</font>"
		if(CONTACT_SPEED_HIGH)
			return "<font color='#f05ee1'>QUICK</font>"
		if(CONTACT_SPEED_EXTREME)
			return "<font color='#d146f5'>UNRELENTING</font>"

/datum/contact_controller/proc/get_speed_plaintext()
	switch(speed)
		if(CONTACT_SPEED_LOW)
			return "Slow"
		if(CONTACT_SPEED_MID)
			return "Steady"
		if(CONTACT_SPEED_HIGH)
			return "Quick"
		if(CONTACT_SPEED_EXTREME)
			return "Unrelenting"

/datum/contact_controller/proc/get_drain_style_string()
	switch(drain_style)
		if(CONTACT_DRAIN_STYLE_HEAL_TARGET)
			return "<font color='#eac8de'>HEAL TARGET</font>"
		if(CONTACT_DRAIN_STYLE_DRAIN_STAMINA)
			return "<font color='#e9a8d1'>DRAIN STAMINA</font>"
		if(CONTACT_DRAIN_STYLE_DRAIN_BLOOD_FAST)
			return "<font color='#f05ee1'>DRAIN LIFE/BLOOD (fast)</font>"
		if(CONTACT_DRAIN_STYLE_DRAIN_BLOOD_SLOW)
			return "<font color='#d146f5'>DRAIN LIFE/BLOOD (slow)</font>"

/datum/contact_controller/proc/get_drain_style_plaintext()
	switch(drain_style)
		if(CONTACT_DRAIN_STYLE_HEAL_TARGET)
			return "Heal Target"
		if(CONTACT_DRAIN_STYLE_DRAIN_STAMINA)
			return "Drain Stamina"
		if(CONTACT_DRAIN_STYLE_DRAIN_BLOOD_FAST)
			return "Drain Life/Blood (Fast)"
		if(CONTACT_DRAIN_STYLE_DRAIN_BLOOD_SLOW)
			return "Drain Life/Blood (Slow)"

/datum/contact_controller/proc/get_manual_excitation_string()
	switch(manual_excitation)
		if(CONTACT_MANUAL_EXCITATION_DEFAULT)
			return "<font color='#eac8de'>NATURAL</font>"
		if(CONTACT_MANUAL_EXCITATION_UNAROUSED)
			return "<font color='#e9a8d1'>UNAROUSED</font>"
		if(CONTACT_MANUAL_EXCITATION_PARTIAL)
			return "<font color='#f05ee1'>FLACCID</font>"
		if(CONTACT_MANUAL_EXCITATION_FULL)
			return "<font color='#d146f5'>FULLY ERECT</font>"

/datum/contact_controller/proc/get_manual_excitation_plaintext()
	switch(manual_excitation)
		if(CONTACT_MANUAL_EXCITATION_DEFAULT)
			return "Natural"
		if(CONTACT_MANUAL_EXCITATION_UNAROUSED)
			return "Unaroused"
		if(CONTACT_MANUAL_EXCITATION_PARTIAL)
			return "Relaxed"
		if(CONTACT_MANUAL_EXCITATION_FULL)
			return "Fully Erect"

/datum/contact_controller/proc/get_generic_force_adjective()
	switch(force)
		if(CONTACT_FORCE_LOW)
			return pick(list("gently", "carefully", "tenderly", "gingerly", "delicately", "lazingly"))
		if(CONTACT_FORCE_MID)
			return pick(list("firmly", "vigorously", "eagerly", "steadily", "intently"))
		if(CONTACT_FORCE_HIGH)
			return pick(list("roughly", "carelessly", "forcefully", "fervently", "fiercely"))
		if(CONTACT_FORCE_EXTREME)
			return pick(list("brutally", "violently", "relentlessly", "savagely", "mercilessly"))

/datum/contact_controller/proc/spanify_force(string)
	switch(force)
		if(CONTACT_FORCE_LOW)
			return "<span class='love_low'>[string]</span>"
		if(CONTACT_FORCE_MID)
			return "<span class='love_mid'>[string]</span>"
		if(CONTACT_FORCE_HIGH)
			return "<span class='love_high'>[string]</span>"
		if(CONTACT_FORCE_EXTREME)
			return "<span class='love_extreme'>[string]</span>"