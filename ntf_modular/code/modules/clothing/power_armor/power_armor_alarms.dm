/*
 * Power armor alarms: spoken out loud by the suit, so everyone nearby hears them.
 *
 * They only look in the suit's own backpack. Each one has a wire in the suit's wiring panel:
 * cut it to silence that alarm, pulse it to test it. Unpowered suits are silent.
 */

/// Seconds between repeats of each alarm.
GLOBAL_LIST_INIT(power_armor_alarm_cooldowns, list(
	WIRE_PA_AMMO = 45 SECONDS,
	WIRE_PA_MEDS = 45 SECONDS,
	WIRE_PA_POWER = 30 SECONDS,
	WIRE_PA_HEALTH = 20 SECONDS,
	WIRE_PA_IDLE = 30 SECONDS,
	WIRE_PA_POSTURE = 15 SECONDS,
	WIRE_PA_DIAGNOSTICS = 25 SECONDS,
))

/obj/item/clothing/suit/power_armor/proc/alarm_enabled(alarm)
	return !wires.is_cut(alarm)

/// Sounds `alarm` with `message` unless it's cut, unpowered or on cooldown. Returns TRUE if it sounded.
/obj/item/clothing/suit/power_armor/proc/sound_alarm(alarm, message, force = FALSE)
	if(!alarm_enabled(alarm) || !is_powered())
		return FALSE
	if(!force && world.time < alarm_cooldowns[alarm])
		return FALSE
	alarm_cooldowns[alarm] = world.time + (GLOB.power_armor_alarm_cooldowns[alarm] || 30 SECONDS)
	last_alarm = message
	var/atom/speaker = wearer || src
	playsound(speaker, 'sound/machines/triple_beep.ogg', 40, FALSE, 3)
	if(is_emped())
		message = stars(message, 40)
	say(message)
	return TRUE

/obj/item/clothing/suit/power_armor/proc/check_alarms()
	if(!wearer || !is_powered())
		return
	var/list/stock = count_backpack_stock()
	if(stock["empty"])
		sound_alarm(WIRE_PA_AMMO, "WARNING: Storage rack empty. No ammunition or medical supplies carried.")
	else
		if(stock["ammo"] < POWER_ARMOR_LOW_AMMO)
			sound_alarm(WIRE_PA_AMMO, stock["ammo"] ? "WARNING: Ammunition reserves low." : "WARNING: Ammunition reserves depleted.")
		if(stock["meds"] < POWER_ARMOR_LOW_MEDS)
			sound_alarm(WIRE_PA_MEDS, stock["meds"] ? "WARNING: Medical supplies low." : "WARNING: No medical supplies carried.")
	if(cell && cell.charge < cell.maxcharge * POWER_ARMOR_LOW_POWER)
		sound_alarm(WIRE_PA_POWER, "WARNING: Power cell at [round(cell.percent())] percent.")
	if(wearer.stat == DEAD)
		sound_alarm(WIRE_PA_HEALTH, "ALERT: No life signs detected from wearer.")
	else if(wearer.health < wearer.maxHealth * 0.5)
		sound_alarm(WIRE_PA_HEALTH, wearer.stat == CONSCIOUS ? "WARNING: Wearer vitals critical." : "ALERT: Wearer unconscious. Medical attention required.")
	if(world.time - last_wearer_move > POWER_ARMOR_IDLE_TIME)
		sound_alarm(WIRE_PA_IDLE, "NOTICE: No wearer movement for [round((world.time - last_wearer_move) / (1 SECONDS))] seconds.")
	if(wearer.lying_angle && !drowning)
		sound_alarm(WIRE_PA_POSTURE, "WARNING: Frame horizontal. Wearer down.")
	var/list/damaged = list()
	for(var/slot in POWER_ARMOR_SLOTS)
		var/obj/item/power_armor_module/module = modules[slot]
		if(module?.is_broken())
			damaged += "[slot] module failure"
		else if(module?.is_damaged())
			damaged += "[slot] module integrity [round(module.integrity_fraction() * 100)] percent"
	if(length(damaged))
		sound_alarm(WIRE_PA_DIAGNOSTICS, "DIAGNOSTICS: [capitalize(english_list(damaged))].")

/// Counts loaded ammo and medical items in the backpack, one level of nested storage deep.
/obj/item/clothing/suit/power_armor/proc/count_backpack_stock()
	. = list("ammo" = 0, "meds" = 0, "empty" = TRUE)
	if(!backpack)
		return
	var/list/items = list()
	for(var/obj/item/thing in backpack)
		items += thing
		if(istype(thing, /obj/item/storage))
			for(var/obj/item/inner in thing)
				items += inner
	if(length(items))
		.["empty"] = FALSE
	for(var/obj/item/thing AS in items)
		if(istype(thing, /obj/item/ammo_magazine))
			var/obj/item/ammo_magazine/magazine = thing
			if(magazine.current_rounds > 0)
				.["ammo"]++
		else if(istype(thing, /obj/item/cell/lasgun))
			var/obj/item/cell/lasgun/lasgun_cell = thing
			if(lasgun_cell.charge > 0)
				.["ammo"]++
		else if(istype(thing, /obj/item/reagent_containers/hypospray) || istype(thing, /obj/item/reagent_containers/pill) || istype(thing, /obj/item/stack/medical))
			.["meds"]++

/datum/wires/power_armor
	holder_type = /obj/item/clothing/suit/power_armor
	proper_name = "Power armor alarms"

/datum/wires/power_armor/New(atom/holder)
	wires = list(
		WIRE_PA_AMMO,
		WIRE_PA_MEDS,
		WIRE_PA_POWER,
		WIRE_PA_HEALTH,
		WIRE_PA_IDLE,
		WIRE_PA_POSTURE,
		WIRE_PA_DIAGNOSTICS,
	)
	add_duds(2)
	return ..()

/datum/wires/power_armor/interactable(mob/user)
	var/obj/item/clothing/suit/power_armor/suit = holder
	return suit.panel_open && !suit.wearer

/datum/wires/power_armor/get_status()
	var/obj/item/clothing/suit/power_armor/suit = holder
	. = list()
	. += "The status display reads: [suit.is_powered() ? "POWERED" : "NO POWER"]."

/datum/wires/power_armor/on_pulse(wire, user)
	var/obj/item/clothing/suit/power_armor/suit = holder
	if(!suit.is_powered())
		return
	suit.last_alarm = "TEST: [wire]."
	playsound(suit, 'sound/machines/triple_beep.ogg', 40, FALSE, 3)
	suit.say("TEST: [wire].")
