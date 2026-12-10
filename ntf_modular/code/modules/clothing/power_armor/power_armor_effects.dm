/*
 * What the suit does to its wearer: weight and servos, stability control against knockdowns, EMPs,
 * and the malfunctions of damaged modules.
 *
 * - Head module damaged: blurred visor, wrecked: heavily impaired vision.
 * - Torso damaged: leaks power (see process()).
 * - Arms damaged: slower hands, and held items slip out.
 * - Legs damaged: slower and louder steps.
 */

/obj/item/clothing/suit/power_armor/proc/get_module_fraction(slot)
	var/obj/item/power_armor_module/module = modules[slot]
	return module ? module.integrity_fraction() : 0

/// Recomputes the wearer's speed and visor overlays.
/obj/item/clothing/suit/power_armor/proc/update_effects()
	if(!wearer)
		return
	var/total = powered_slowdown
	var/legs = get_module_fraction(POWER_ARMOR_LEGS)
	if(legs <= 0)
		total += 1.5
	else if(legs < POWER_ARMOR_MODULE_DAMAGED)
		total += (1 - legs)
	if(!is_powered())
		total += unpowered_slowdown
	if(is_emped())
		total += 2
	wearer.add_movespeed_modifier(MOVESPEED_ID_POWER_ARMOR, TRUE, 0, NONE, TRUE, total)

	var/head = get_module_fraction(POWER_ARMOR_HEAD)
	if(head <= 0)
		wearer.overlay_fullscreen("power_armor_sensors", /atom/movable/screen/fullscreen/impaired, 2)
	else if(head < POWER_ARMOR_MODULE_DAMAGED)
		wearer.overlay_fullscreen("power_armor_sensors", /atom/movable/screen/fullscreen/impaired, 1)
	else
		wearer.clear_fullscreen("power_armor_sensors")
	hud_doll?.refresh()

/// do_after multiplier: EMPs, no power and damaged arms all make the wearer clumsy.
/obj/item/clothing/suit/power_armor/proc/get_action_slowdown()
	. = 0
	if(is_emped())
		. += 1
	if(!is_powered())
		. += 0.5
	var/arms = get_module_fraction(POWER_ARMOR_ARMS)
	if(arms < POWER_ARMOR_MODULE_DAMAGED)
		. += (1 - arms) * 0.75

/obj/item/clothing/suit/power_armor/proc/on_do_after_coefficient(datum/source, list/mod_list)
	SIGNAL_HANDLER
	var/slowdown = get_action_slowdown()
	if(slowdown)
		mod_list += slowdown

/obj/item/clothing/suit/power_armor/proc/process_module_effects(seconds_per_tick)
	if(!wearer || wearer.stat == DEAD)
		return
	var/arms = get_module_fraction(POWER_ARMOR_ARMS)
	if(arms < POWER_ARMOR_MODULE_DAMAGED)
		var/drop_chance = arms <= 0 ? 15 : (POWER_ARMOR_MODULE_DAMAGED - arms) * 20
		var/obj/item/held = wearer.get_active_held_item()
		if(held && !HAS_TRAIT(held, TRAIT_NODROP) && prob(drop_chance * seconds_per_tick * 0.5))
			wearer.dropItemToGround(held)
			wearer.visible_message(span_warning("[wearer]'s gauntlet spasms and drops [held]!"), span_danger("Your damaged gauntlet spasms and drops [held]!"))
			playsound(wearer, 'sound/mecha/hydraulic.ogg', 30, TRUE)

/// Servo noise on every other step: louder as the legs get worse, always loud with no power.
/obj/item/clothing/suit/power_armor/proc/step_noise()
	step_count++
	var/legs = get_module_fraction(POWER_ARMOR_LEGS)
	var/volume = 8 + (1 - legs) * 45
	if(!is_powered())
		volume += 15
	if(legs >= POWER_ARMOR_MODULE_DAMAGED && step_count % 2)
		return
	playsound(wearer, legs < POWER_ARMOR_MODULE_DAMAGED ? 'sound/mecha/mechstep.ogg' : 'sound/mecha/powerloader_step.ogg', volume, TRUE, round(volume / 6))

// Knockdowns.

/// Notes what hit the wearer this tick, so a knockdown that follows knows where it came from.
/obj/item/clothing/suit/power_armor/proc/record_hit(atom/source, kind, direction)
	hit_source = source
	hit_kind = kind
	hit_dir = direction
	hit_time = world.time

/// Front, side or back, for an attack coming from `direction` (from the wearer towards the attacker).
/obj/item/clothing/suit/power_armor/proc/facing_side(direction)
	if(!direction || !wearer)
		return POWER_ARMOR_FROM_FRONT
	var/difference = abs(dir2angle(wearer.dir) - dir2angle(direction))
	if(difference > 180)
		difference = 360 - difference
	if(difference <= 45)
		return POWER_ARMOR_FROM_FRONT
	if(difference >= 135)
		return POWER_ARMOR_FROM_BACK
	return POWER_ARMOR_FROM_SIDE

/// TRUE if a knockdown from `source` should land. Big xenos always knock over a power armor.
/obj/item/clothing/suit/power_armor/proc/knockdown_lands(atom/source, kind, direction)
	if(!is_powered() || is_emped())
		return TRUE
	if(kind != "projectile" && isxeno(source))
		var/mob/living/carbon/xenomorph/xeno = source
		if(xeno.mob_size >= MOB_SIZE_BIG)
			return TRUE
	if(!direction && isatom(source) && get_turf(source) != get_turf(wearer))
		direction = get_dir(wearer, source)
	if(kind == "explosion" && !direction)
		return prob(side_knockdown_chance)
	switch(facing_side(direction))
		if(POWER_ARMOR_FROM_FRONT)
			return FALSE
		if(POWER_ARMOR_FROM_SIDE)
			return prob(side_knockdown_chance)
		if(POWER_ARMOR_FROM_BACK)
			return prob(back_knockdown_chance)
	return TRUE

/obj/item/clothing/suit/power_armor/proc/on_knockdown(datum/source, amount, ignore_canstun)
	SIGNAL_HANDLER
	return handle_knockdown(amount, ignore_canstun, FALSE)

/obj/item/clothing/suit/power_armor/proc/on_paralyze(datum/source, amount, ignore_canstun)
	SIGNAL_HANDLER
	return handle_knockdown(amount, ignore_canstun, TRUE)

/obj/item/clothing/suit/power_armor/proc/handle_knockdown(amount, ignore_canstun, paralyze)
	if(reapplying_knockdown || amount <= 0 || ignore_canstun || !wearer)
		return NONE
	var/atom/attacker
	var/kind
	var/direction = 0
	if(hit_time == world.time)
		attacker = hit_source
		kind = hit_kind
		direction = hit_dir
	else if(ismob(usr) && usr != wearer && get_dist(usr, wearer) <= 8)
		attacker = usr
	// The frame tripping over its own feet isn't something stability control can catch.
	if(!falling && (attacker || kind || direction))
		if(!knockdown_lands(attacker, kind, direction))
			to_chat(wearer, span_notice("[src]'s gyros catch you and keep you upright."))
			playsound(wearer, 'sound/mecha/hydraulic.ogg', 20, TRUE)
			return COMPONENT_NO_STUN
	// It lands (or it came from inside, like pain or drugs): getting up in a power armor is slow.
	if(getup_multiplier == 1)
		return NONE
	reapplying_knockdown = TRUE
	if(paralyze)
		wearer.Paralyze(amount * getup_multiplier)
	else
		wearer.Knockdown(amount * getup_multiplier)
	reapplying_knockdown = FALSE
	return COMPONENT_NO_STUN

// EMPs.

/obj/item/clothing/suit/power_armor/emp_act(severity)
	. = ..()
	if(severity <= EMP_NONE)
		return
	use_power(cell ? cell.maxcharge * 0.15 / severity : 0)
	if(!wearer)
		return
	var/duration = (5 - severity) * 5 SECONDS
	emp_until = max(emp_until, world.time + duration)
	deltimer(emp_timer)
	emp_timer = addtimer(CALLBACK(src, PROC_REF(end_emp)), emp_until - world.time, TIMER_STOPPABLE)
	var/obj/item/power_armor_module/head = modules[POWER_ARMOR_HEAD]
	head?.take_integrity_damage(10 / severity)
	wearer.overlay_fullscreen("power_armor_emp", /atom/movable/screen/fullscreen/flash/noise)
	wearer.drop_all_held_items()
	force_light_off()
	wearer.visible_message(span_danger("[wearer]'s [name] sparks and seizes up!"), span_userdanger("The EMP scrambles [src]! The visor fills with static and your servos lock up."))
	playsound(wearer, 'sound/machines/warning-buzzer.ogg', 40, FALSE)
	update_effects()

/obj/item/clothing/suit/power_armor/proc/end_emp()
	emp_timer = null
	if(!wearer)
		return
	wearer.clear_fullscreen("power_armor_emp")
	to_chat(wearer, span_notice("[src]'s systems recover from the EMP."))
	update_effects()
