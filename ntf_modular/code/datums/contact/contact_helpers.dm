/datum/looping_sound/femhornylite
	mid_sounds = list('ntf_modular/sound/vo/female/gen/se/excited1loop (1).ogg')
	mid_length = 470
	volume = 20
	range = 7

/datum/looping_sound/femhornylitealt
	mid_sounds = list('ntf_modular/sound/vo/female/gen/se/excited1loop (2).ogg')
	mid_length = 360
	volume = 20
	range = 7

/datum/looping_sound/femhornymed
	mid_sounds = list('ntf_modular/sound/vo/female/gen/se/excited2loop (1).ogg')
	mid_length = 420
	volume = 20
	range = 7

/datum/looping_sound/femhornymedalt
	mid_sounds = list('ntf_modular/sound/vo/female/gen/se/excited2loop (2).ogg')
	mid_length = 350
	volume = 20
	range = 7

/datum/looping_sound/femhornyhvy
	mid_sounds = list('ntf_modular/sound/vo/female/gen/se/excited3loop (1).ogg')
	mid_length = 440
	volume = 20
	range = 7

/datum/looping_sound/femhornyhvyalt
	mid_sounds = list('ntf_modular/sound/vo/female/gen/se/excited3loop (2).ogg')
	mid_length = 390
	volume = 20
	range = 7

/mob/living/verb/erp_panel()
	set category = "IC"
	set name = "ERP Panel"
	set desc = "Press 'em"
	set src in view()
	erptime(usr, src)

/mob/living/proc/erptime(mob/living/user, mob/living/target)
	if(!istype(target))
		return
	if(!istype(target.contact))
		to_chat(user, span_warning("Unsuitable target."))
		return
	var/datum/contact_controller/usercontact = user.contact
	if(!usercontact)
		to_chat(user, span_warning("Unsuitable user."))
		return
	usercontact.start(target)

/mob/living/click_ctrl_shift(mob/user)
	. = ..()
	if(!istype(user, /mob/living))
		return
	var/mob/living/living_user = user
	erptime(living_user, src)

/* obsolete now
/mob/living/verb/Climax()
	set name = "Climax"
	set category = "IC"
	if(stat != DEAD)
		var/channel = SSsounds.random_available_channel()
		if(length(usr.do_actions))
			return
		playsound(usr, "sound/effects/squelch2.ogg", 30, channel = channel)
		if(!do_after(usr, 10 SECONDS, TRUE, usr, BUSY_ICON_GENERIC))
			usr?.balloon_alert(usr, "Interrupted")
			usr.stop_sound_channel(channel)
			return
		if(!usr)
			usr.stop_sound_channel(channel)
			return
		usr.emote("sigh")
		usr.visible_message(span_warning("[user] makes contact with [target]."), span_warning("[user] makes contact with [target]."), span_warning("[user] makes contact with [target]."), 5)
		usr.balloon_alert(usr, "Surged.")
		if(!isrobot(usr))
			if(usr.gender == MALE)
				new /obj/effect/decal/cleanable/blood/splatter/fluid(usr.loc)
			else
				new /obj/effect/decal/cleanable/blood/splatter/bodyfluid(usr.loc)
		else
			new /obj/effect/decal/cleanable/blood/splatter/robotfluid(usr.loc)
		if(isxeno(usr))
			new /obj/effect/decal/cleanable/blood/splatter/xenofluid(usr.loc)
		playsound(usr.loc, "sound/effects/splat.ogg", 30)
		usr.reagents.remove_reagent(/datum/reagent/toxin/xeno_aphrotoxin, 4) // Remove aphrotoxin cause surge. Less than when you resist because takes shorter.
	else
		to_chat(usr, span_warning("You must be living to do that."))
		return
*/

/mob/living/proc/make_drawing_noise()
	if(gender == FEMALE)
		playsound(src, pick('ntf_modular/sound/misc/mat/girlmouth (1).ogg','ntf_modular/sound/misc/mat/girlmouth (2).ogg'), 25, TRUE, 7, ignore_walls = FALSE)
	else
		playsound(src, pick('ntf_modular/sound/misc/mat/guymouth (1).ogg','ntf_modular/sound/misc/mat/guymouth (2).ogg','ntf_modular/sound/misc/mat/guymouth (3).ogg','ntf_modular/sound/misc/mat/guymouth (4).ogg','ntf_modular/sound/misc/mat/guymouth (5).ogg'), 35, TRUE, 7, ignore_walls = FALSE)

/mob/living/proc/get_highest_grab_state_on(mob/living/victim)
	if(victim.pulledby == src)
		return TRUE
	return FALSE

/proc/add_fluid_floor(turfu)
	if(!turfu || !isturf(turfu))
		return
	new /obj/effect/decal/cleanable/blood/splatter/fluid(turfu)

//adds larva to a host.
/mob/living/carbon/xenomorph/proc/impregify(mob/living/carbon/victim, opening_target = OPENING_CANAL, maxlarvas = MAX_LARVA_PREGNANCIES, damaging = TRUE, damagemult = 1, damageloc = BODY_ZONE_PRECISE_GROIN)
	if(!istype(victim))
		return
	victim.reagents.add_reagent(/datum/reagent/consumable/nutriment/fluid/xeno/strong, 10)
	if(damaging)
		new /obj/effect/decal/cleanable/blood/splatter/xenofluid(loc)
		var/aciddamagetodeal = 5
		var/impregdamagetodeal = (xeno_caste.melee_damage * xeno_melee_damage_modifier) / 6
		if(damagemult > 0)
			aciddamagetodeal *= damagemult
			impregdamagetodeal *= damagemult
		if(isxenohybrid(victim))
			aciddamagetodeal *= 0.5
			impregdamagetodeal *= 0.5
		victim.apply_damage(aciddamagetodeal, BURN, damageloc, updating_health = TRUE)
		victim.apply_damage(impregdamagetodeal, BRUTE, damageloc, updating_health = TRUE)
		if(ismonkey(victim) || HAS_TRAIT(victim, TRAIT_FRAIL_LARVABURSTS))
			victim.apply_damage(impregdamagetodeal, BRUTE, damageloc, updating_health = TRUE)
	if(!can_implant_embryo(victim))
		to_chat(src, span_warning("We came but this host is already full of young ones."))
		claim_hive_target_reward(victim)
		return
	if(victim.stat == DEAD)
		to_chat(src, span_warning("We inoculate \the [victim] with a dormant larva."))
	log_combat(src, victim, "got inoculated by", addition="with their inoculate ability")
	if(prob(5))
		to_chat(src, span_warning("We sense we inoculated \the [victim] with TWINS!."))
		implant_embryo(victim, opening_target, 2, source = src)
	else
		implant_embryo(victim, opening_target, source = src)
	claim_hive_target_reward(victim)

/mob/living/carbon/xenomorph/proc/xenoimpregify(mob/living/carbon/father)
	if(isxeno(father) && !(SSticker.mode.round_type_flags2 & MODE_2_CHILL_RULES))
		return FALSE
	if(ishuman(father) && !(SSticker.mode.round_type_flags2 & MODE_2_CHILL_RULES))
		if(father.getCloneLoss() >= 45 || HAS_TRAIT(father, TRAIT_PSY_DRAINED))
			if(!preggo)
				to_chat(src, "This one is too weak to inoculate us!")
			claim_hive_target_reward(father)
			return FALSE
		if(father.status_flags & XENO_HOST)
			if(!preggo)
				to_chat(src, "This one is already a host!")
			claim_hive_target_reward(father)
			return FALSE
		father.adjustCloneLoss(45)
		father.Shake(duration = 2 SECONDS)
	claim_hive_target_reward(father)
	if(!preggo && gender == FEMALE)
/*		if(!(SSticker.mode.round_type_flags2 & MODE_2_CHILL_RULES) && client?.prefs?.xenogender == 4) //mixed
			to_chat(src, span_alien("We can't bear larvas during war times, our mixed physiology makes it difficult."))
			return FALSE*/
		to_chat(src, span_alien("We feel a new larva forming within us."))
		addtimer(CALLBACK(src, PROC_REF(xenobirth)), 5 MINUTES)
		Shake(duration = 3 SECONDS)
		preggo = TRUE
		return TRUE
	return FALSE

/mob/living/carbon/xenomorph/proc/xenobirth()
	balloon_alert(src, "About to birth!!!")
	emote("needhelp")
	do_jitter_animation()
	sleep(10 SECONDS)
	preggo = FALSE
	GLOB.round_statistics.total_larva_burst++
	SSblackbox.record_feedback("tally", "round_statistics", 1, "total_larva_burst")
	playsound(src, pick('sound/voice/alien/chestburst.ogg','sound/voice/alien/chestburst2.ogg'), 10, FALSE, 7, ignore_walls = FALSE)
	visible_message(span_warning("[src] starts to shake and drop to the floor."), span_warning("We are unable to move as a larva is coming out of us!"), span_warning("You hear a thud."), 5)
	do_jitter_animation()
	AdjustParalyzed(10 SECONDS)
	sleep(10 SECONDS)
	visible_message(span_warning("[src] shudders as the process completes."), span_warning("The process completes."), span_warning("You hear a soft thud."), 5)
	var/datum/job/xeno_job = SSjob.GetJobType(GLOB.hivenumber_to_job_type[hivenumber])
	xeno_job.add_job_points(1) //can be made a var if need be.
	hive.update_tier_limits()

/proc/can_implant_embryo(mob/living/victim, limit = MAX_LARVA_PREGNANCIES)
	var/implanted_embryos = 0
	for(var/obj/item/alien_embryo/implanted in victim.contents)
		implanted_embryos++
	for(var/mob/living/carbon/xenomorph/larva/implanted in victim.contents)
		implanted_embryos++
	if(implanted_embryos < limit)
		return TRUE
	return FALSE

/proc/implant_embryo(mob/living/victim, target_opening, times = 1, mob/living/carbon/xenomorph/source, force_xenohive, override_limit = MAX_LARVA_PREGNANCIES)
	if(isxeno(victim) && !(SSticker.mode.round_type_flags2 & MODE_2_CHILL_RULES)) //no inf larva farm
		return
	if(!target_opening)
		target_opening = pick(OPENING_LIST)
	for(var/index in 1 to times)
		if(can_implant_embryo(victim, override_limit))
			var/obj/item/alien_embryo/embryo = new(victim)
			if(source)
				embryo.hivenumber = source.get_xeno_hivenumber()
			if(force_xenohive)
				embryo.hivenumber = force_xenohive
			embryo.target_opening = target_opening
			if(target_opening == OPENING_CANAL)
				if(victim.gender != FEMALE)
					embryo.target_opening = OPENING_POSTERIOR
			GLOB.round_statistics.now_pregnant++
			SSblackbox.record_feedback("tally", "round_statistics", 1, "now_pregnant")
	if(source?.client)
		var/datum/personal_statistics/personal_statistics = GLOB.personal_statistics_list[source.ckey]
		personal_statistics.inoculations++
		if(isxeno(source))
			source.claim_hive_target_reward(victim)