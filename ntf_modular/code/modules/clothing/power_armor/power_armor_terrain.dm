/*
 * Bad footing. A power armor with damaged legs can trip:
 * - going up or down stairs (the decorative /obj/structure/stairs),
 * - stepping over loose items of medium size or bigger,
 * - wading through water.
 * The chance grows as the leg module wears down, and more with no power or during an EMP. Healthy
 * legs never trip.
 *
 * Anyone lying face down in water in a power armor can't breathe. The frame is too heavy to roll
 * over in, so the wearer suffocates until they get up (or someone pulls them out).
 */

/// Leg integrity below which the frame starts tripping.
#define POWER_ARMOR_TRIP_START 0.75
/// Trip chance per step at wrecked legs, before the suit's trip_multiplier, in percent.
#define POWER_ARMOR_TRIP_STAIRS 25
#define POWER_ARMOR_TRIP_CLUTTER 12
#define POWER_ARMOR_TRIP_WATER 10

/obj/item/clothing/suit/power_armor
	/// Scales every trip chance: heavier frames are clumsier.
	var/trip_multiplier = 1
	/// Set while the frame throws its own wearer over, so stability control doesn't stop it.
	var/falling = FALSE
	/// Whether the wearer is currently face down in water.
	var/drowning = FALSE
	/// What the wearer last tripped on: "stairs", "clutter" or "water". For tests and examine.
	var/last_trip_cause

/// 0 with healthy legs, up to 1 (or more without power or during an EMP) with wrecked ones.
/obj/item/clothing/suit/power_armor/proc/footing_risk()
	var/legs = get_module_fraction(POWER_ARMOR_LEGS)
	if(legs >= POWER_ARMOR_TRIP_START)
		return 0
	. = (POWER_ARMOR_TRIP_START - legs) / POWER_ARMOR_TRIP_START
	if(!is_powered())
		. *= 1.5
	if(is_emped())
		. *= 2

/// Percent chance to trip on `cause` this step.
/obj/item/clothing/suit/power_armor/proc/trip_chance(cause)
	var/base
	switch(cause)
		if("stairs")
			base = POWER_ARMOR_TRIP_STAIRS
		if("clutter")
			base = POWER_ARMOR_TRIP_CLUTTER
		if("water")
			base = POWER_ARMOR_TRIP_WATER
		else
			return 0
	return min(100, base * footing_risk() * trip_multiplier)

/// The first loose item of medium size or bigger on `place`, if any.
/obj/item/clothing/suit/power_armor/proc/find_clutter(turf/place)
	for(var/obj/item/thing in place)
		if(!thing.anchored && thing.w_class >= WEIGHT_CLASS_NORMAL && !(thing.item_flags & ITEM_ABSTRACT))
			return thing

/obj/item/clothing/suit/power_armor/proc/is_open_water(turf/place)
	if(!istype(place, /turf/open/liquid/water))
		return FALSE
	var/turf/open/liquid/water/water = place
	return !water.is_covered()

/// Called on each step the wearer takes. Rolls for a trip on whatever is underfoot.
/obj/item/clothing/suit/power_armor/proc/check_footing(turf/old_turf)
	if(!wearer || wearer.lying_angle || wearer.buckled || falling)
		return
	var/turf/new_turf = get_turf(wearer)
	if(!new_turf || footing_risk() <= 0)
		return
	var/cause
	var/obj/item/clutter
	if(locate(/obj/structure/stairs) in new_turf)
		cause = "stairs"
	else if(isturf(old_turf) && (locate(/obj/structure/stairs) in old_turf))
		cause = "stairs"
	else if(is_open_water(new_turf))
		cause = "water"
	else
		clutter = find_clutter(new_turf)
		if(clutter)
			cause = "clutter"
	if(cause && prob(trip_chance(cause)))
		INVOKE_ASYNC(src, PROC_REF(fall_over), cause, clutter)

/// Throws the wearer to the floor. Stability control can't help: it's the frame that lost its footing.
/obj/item/clothing/suit/power_armor/proc/fall_over(cause, obj/item/clutter)
	if(!wearer || wearer.lying_angle)
		return
	var/mob/living/carbon/human/victim = wearer
	last_trip_cause = cause
	falling = TRUE
	victim.Knockdown(3 SECONDS)
	falling = FALSE
	if(!victim.IsKnockdown())
		return // Something kept them up (stun immunity).
	var/obj/item/power_armor_module/legs = modules[POWER_ARMOR_LEGS]
	legs?.take_integrity_damage(3)
	switch(cause)
		if("stairs")
			victim.visible_message(span_danger("[victim]'s [name] loses its footing and crashes down the stairs!"), span_userdanger("Your damaged legs buckle and you crash down the stairs!"))
			playsound(victim, 'sound/effects/bang.ogg', 50, TRUE)
			victim.apply_damage(rand(8, 14), BRUTE, pick(BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_HEAD), MELEE, updating_health = TRUE)
			var/obj/item/power_armor_module/torso = modules[POWER_ARMOR_TORSO]
			torso?.take_integrity_damage(5)
		if("water")
			victim.visible_message(span_danger("[victim]'s [name] stumbles and falls face first into the water!"), span_userdanger("Your legs give out and you go face first into the water!"))
			playsound(victim, 'sound/effects/slosh.ogg', 60, TRUE)
			check_drowning()
		else
			victim.visible_message(span_danger("[victim]'s [name] trips over [clutter || "something"] and topples over!"), span_userdanger("You catch your foot on [clutter || "something"] and topple over!"))
			playsound(victim, 'sound/effects/thud.ogg', 50, TRUE)
			victim.apply_damage(rand(4, 8), BRUTE, pick(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG, BODY_ZONE_CHEST), MELEE, updating_health = TRUE)

/// Face down in open water: no air. Runs every process tick and whenever the wearer goes down.
/obj/item/clothing/suit/power_armor/proc/check_drowning()
	if(!wearer || wearer.stat == DEAD || !wearer.lying_angle || !is_open_water(get_turf(wearer)))
		if(drowning && wearer)
			to_chat(wearer, span_notice("You get your head out of the water."))
		drowning = FALSE
		return
	// Keeps the wearer's breath blocked; the game's own suffocation does the rest (gasping, oxygen loss).
	wearer.Losebreath(3)
	if(!drowning)
		drowning = TRUE
		to_chat(wearer, span_userdanger("You're face down in the water and the frame is too heavy to roll over! You can't breathe!"))
		playsound(wearer, 'sound/effects/bubbles.ogg', 40, TRUE)
	sound_alarm(WIRE_PA_POSTURE, "ALERT: Wearer face down in water. Airway blocked.")

#undef POWER_ARMOR_TRIP_START
#undef POWER_ARMOR_TRIP_STAIRS
#undef POWER_ARMOR_TRIP_CLUTTER
#undef POWER_ARMOR_TRIP_WATER
