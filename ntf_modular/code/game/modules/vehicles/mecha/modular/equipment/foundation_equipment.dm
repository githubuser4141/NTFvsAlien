/*
 * Equipment from Foundation's exosuits that never reached Daedalus: the gravitational catapult, the
 * mech machete, the fixed "Bulwark" ballistic shield and the rotary plasma cutter.
 * Modular exosuits only.
 */

/**
 * # Gravitational catapult
 *
 * Two modes, switched from its hardpoint button:
 * - Single target: click something loose to lock onto it, then click anywhere to fling it there.
 *   Click it again (or lose sight of it) to let go.
 * - Area: click a spot to throw everything loose around it outwards, away from that spot.
 */
/obj/item/mecha_parts/mecha_equipment/gravity_catapult
	name = "exosuit gravitational catapult"
	desc = "A hand-mounted gravitational catapult. Locks onto a single object and flings it, or shoves everything around a spot away at once."
	icon = 'ntf_modular/icons/mecha/modular/mech_equipment.dmi'
	icon_state = "mech_wholegen"
	mech_overlay_state = "mech_clamp"
	range = MECHA_MELEE | MECHA_RANGED
	equip_cooldown = 3 SECONDS
	energy_drain = 150
	required_software = MECH_SOFTWARE_UTILITY
	modular_hardpoints = list(HARDPOINT_LEFT_HAND, HARDPOINT_RIGHT_HAND)
	/// MECH_CATAPULT_SINGLE or MECH_CATAPULT_AREA.
	var/mode = MECH_CATAPULT_SINGLE
	/// What it's locked onto, in single-target mode.
	var/atom/movable/locked

/obj/item/mecha_parts/mecha_equipment/gravity_catapult/can_attach(obj/vehicle/sealed/mecha/M, attach_right = FALSE)
	return FALSE

/obj/item/mecha_parts/mecha_equipment/gravity_catapult/detach(atom/moveto)
	set_locked(null)
	return ..()

/obj/item/mecha_parts/mecha_equipment/gravity_catapult/Destroy()
	set_locked(null)
	return ..()

/obj/item/mecha_parts/mecha_equipment/gravity_catapult/proc/set_locked(atom/movable/new_locked)
	if(locked)
		UnregisterSignal(locked, COMSIG_QDELETING)
	locked = new_locked
	if(locked)
		RegisterSignal(locked, COMSIG_QDELETING, PROC_REF(on_locked_deleted))
	var/obj/vehicle/sealed/mecha/modular/mech = chassis
	if(istype(mech))
		mech.update_hud()

/obj/item/mecha_parts/mecha_equipment/gravity_catapult/proc/on_locked_deleted(datum/source)
	SIGNAL_HANDLER
	set_locked(null)

/// TRUE if the catapult can move `thing`: loose, on the floor, and not the exosuit itself or anyone in it.
/obj/item/mecha_parts/mecha_equipment/gravity_catapult/proc/can_throw(atom/movable/thing)
	if(!istype(thing) || thing.anchored || thing == chassis || !isturf(thing.loc) || thing.move_resist >= INFINITY)
		return FALSE
	if(iseffect(thing) || istype(thing, /atom/movable/projectile))
		return FALSE
	return TRUE

/obj/item/mecha_parts/mecha_equipment/gravity_catapult/action(mob/source, atom/target, list/modifiers)
	if(!action_checks(target))
		return FALSE
	switch(mode)
		if(MECH_CATAPULT_SINGLE)
			if(!locked)
				var/atom/movable/thing = target
				if(!can_throw(thing))
					to_chat(source, "[icon2html(chassis, source)][span_warning("Unable to lock onto [target].")]")
					return FALSE
				set_locked(thing)
				to_chat(source, "[icon2html(chassis, source)][span_notice("Locked onto [thing].")]")
				playsound(chassis, 'sound/effects/empulse.ogg', 30, TRUE)
				return TRUE
			if(target == locked || !(locked in view(7, chassis)) || !can_throw(locked))
				to_chat(source, "[icon2html(chassis, source)][span_notice("Lock on [locked] released.")]")
				set_locked(null)
				return TRUE
			var/atom/movable/thrown = locked
			set_locked(null)
			chassis.visible_message(span_danger("[chassis] flings [thrown] with its gravitational catapult!"))
			playsound(chassis, 'sound/weapons/emitter2.ogg', 50, TRUE)
			thrown.throw_at(target, 14, 1.5, source)
			log_combat(source, thrown, "threw", src, "at [AREACOORD(target)]")
			return ..()
		if(MECH_CATAPULT_AREA)
			var/turf/centre = get_turf(target)
			if(!centre)
				return FALSE
			chassis.visible_message(span_danger("[chassis] sends out a gravitational shockwave!"))
			playsound(centre, 'sound/effects/bamf.ogg', 50, TRUE)
			for(var/atom/movable/thing in range(3, centre))
				if(!can_throw(thing))
					continue
				var/push_dir = get_dir(centre, thing) || pick(GLOB.alldirs)
				var/push_range = 5 - get_dist(thing, centre)
				// Walk the landing spot out a tile at a time, stopping short of walls, space and the
				// edge of the map (NTF won't throw at those).
				var/turf/landing = get_turf(thing)
				for(var/i in 1 to push_range)
					var/turf/next = get_step(landing, push_dir)
					if(!next || next.density || isspaceturf(next))
						break
					landing = next
				if(landing != thing.loc)
					thing.throw_at(landing, push_range, 2, source)
			log_combat(source, centre, "used an area throw on", src)
			// Throwing everything costs a bit more.
			chassis.use_power(energy_drain)
			return ..()

/obj/item/mecha_parts/mecha_equipment/gravity_catapult/can_hud_toggle()
	return TRUE

/obj/item/mecha_parts/mecha_equipment/gravity_catapult/get_hud_control_label()
	return "mode"

/obj/item/mecha_parts/mecha_equipment/gravity_catapult/hud_toggle(mob/user)
	mode = mode == MECH_CATAPULT_SINGLE ? MECH_CATAPULT_AREA : MECH_CATAPULT_SINGLE
	set_locked(null)
	if(user)
		chassis?.balloon_alert(user, "[mode == MECH_CATAPULT_SINGLE ? "single" : "area"] mode")

/obj/item/mecha_parts/mecha_equipment/gravity_catapult/get_hud_state_text()
	if(mode == MECH_CATAPULT_AREA)
		return "AREA"
	return locked ? "LOCKED" : "SINGLE"

/obj/item/mecha_parts/mecha_equipment/gravity_catapult/get_hud_status_value()
	return null

/**
 * # Mech machete
 *
 * A slab of sharpened steel for a hand. Click someone or something next to the exosuit to hack at
 * it; a blow knocks anyone smaller than the exosuit back a step. Its hardpoint button winds up a
 * spinning sweep that hits everyone around the exosuit.
 */
/obj/item/mecha_parts/mecha_equipment/mech_machete
	name = "exosuit machete"
	desc = "That thing was too big to be called a machete. Too big, too thick, too heavy, and too rough, it was more like a large hunk of iron."
	icon = 'ntf_modular/icons/mecha/modular/mech_equipment.dmi'
	icon_state = "mech_blade"
	mech_overlay_state = "mech_blade"
	range = MECHA_MELEE
	equip_cooldown = 1 SECONDS
	energy_drain = 10
	harmful = TRUE
	required_software = MECH_SOFTWARE_UTILITY
	modular_hardpoints = list(HARDPOINT_LEFT_HAND, HARDPOINT_RIGHT_HAND)
	/// Damage of each blow.
	var/blade_force = 35
	/// Armour penetration of each blow on people.
	var/blade_penetration = 20
	/// Winding up a sweep.
	var/sweeping = FALSE

/obj/item/mecha_parts/mecha_equipment/mech_machete/can_attach(obj/vehicle/sealed/mecha/M, attach_right = FALSE)
	return FALSE

/obj/item/mecha_parts/mecha_equipment/mech_machete/action(mob/source, atom/target, list/modifiers)
	if(!action_checks(target) || !chassis.Adjacent(target) || target == chassis)
		return FALSE
	hack(target, source)
	return ..()

/// One blow at `target`, with the exosuit's weight behind it.
/obj/item/mecha_parts/mecha_equipment/mech_machete/proc/hack(atom/target, mob/user)
	playsound(chassis, 'sound/mecha/mechmove03.ogg', 35, TRUE)
	if(!isliving(target))
		// Things: as a punch, with the blade's force.
		var/old_force = chassis.force
		chassis.force = blade_force
		target.mech_melee_attack(chassis, user)
		chassis.force = old_force
		return
	// People: NTF's mech melee doesn't touch mobs, so the blade cuts through their armour itself.
	var/mob/living/victim = target
	var/zone = user?.zone_selected || BODY_ZONE_CHEST
	chassis.do_attack_animation(victim, ATTACK_EFFECT_SMASH)
	playsound(victim, 'sound/weapons/bladeslice.ogg', 50, TRUE)
	victim.apply_damage(blade_force, BRUTE, zone, MELEE, TRUE, TRUE, TRUE, blade_penetration, user)
	chassis.visible_message(span_danger("[chassis] hacks at [victim] with [src]!"))
	log_combat(user, victim, "hacked", src)
	// Damaging blows bowl over anyone smaller.
	if(victim.mob_size < MOB_SIZE_BIG && victim.stat != DEAD)
		var/turf/knocked = get_step(victim, get_dir(chassis, victim))
		if(knocked && !knocked.density && !isspaceturf(knocked))
			victim.throw_at(knocked, 1, 2, user)

/obj/item/mecha_parts/mecha_equipment/mech_machete/can_hud_toggle()
	return TRUE

/obj/item/mecha_parts/mecha_equipment/mech_machete/get_hud_control_label()
	return "sweep"

/// The sweep: winds up, then hits everyone around the exosuit as it spins.
/obj/item/mecha_parts/mecha_equipment/mech_machete/hud_toggle(mob/user)
	var/obj/vehicle/sealed/mecha/modular/mech = chassis
	if(!istype(mech) || sweeping || !user)
		return
	if(TIMER_COOLDOWN_RUNNING(mech, COOLDOWN_MECHA_EQUIPMENT(cooldown_key)) || !mech.has_charge(energy_drain * 3))
		return
	sweeping = TRUE
	mech.visible_message(span_danger("[mech] swings [src] back, winding up a sweeping blow!"), blind_message = span_hear("You hear the loud hissing of hydraulics!"))
	playsound(mech, 'sound/mecha/mechmove03.ogg', 35, TRUE)
	var/ready = do_after(user, 1.2 SECONDS, NONE, mech, BUSY_ICON_DANGER)
	sweeping = FALSE
	if(!ready || QDELETED(mech) || chassis != mech || !(user in mech.occupants) || mech.power != MECH_POWER_ON || mech.flipped)
		return
	mech.use_power(energy_drain * 3)
	TIMER_COOLDOWN_START(mech, COOLDOWN_MECHA_EQUIPMENT(cooldown_key), 3 SECONDS)
	for(var/mob/living/victim in orange(1, mech))
		if(victim.stat == DEAD)
			continue
		hack(victim, user)
	mech.SpinAnimation(3, 1)
	playsound(mech, 'sound/mecha/mechturn.ogg', 40, TRUE)

/obj/item/mecha_parts/mecha_equipment/mech_machete/get_hud_status_value()
	return null

/**
 * # Bulwark ballistic shield
 *
 * A fixed slab of armour plate: always up, no power needed to hold it, but heavier than the folding
 * shield and slowing the exosuit down. Thicker and tougher too.
 */
/obj/item/mecha_parts/mecha_equipment/ballistic_shield/bulwark
	name = "exosuit bulwark shield"
	desc = "A huge fixed slab of armour plate held in front of the exosuit: no folding mechanism to fail, so it's always up, but it's heavy."
	mech_overlay_icon = 'ntf_modular/icons/mecha/modular/ballistic_shield_bulwark.dmi'
	mech_overlay_state = "mech_shield"
	// Two-piece sprite: the handle behind the exosuit, the plate in front.
	hides_behind_on_far_side = FALSE
	max_integrity = 600
	slowdown = 1
	plate_armor = list(MELEE = 80, BULLET = 55, LASER = 40, ENERGY = 35, BOMB = 60)
	raised = TRUE

// Nothing to fold: always up, power or not.
/obj/item/mecha_parts/mecha_equipment/ballistic_shield/bulwark/set_raised(new_raised, mob/user)
	return FALSE

/obj/item/mecha_parts/mecha_equipment/ballistic_shield/bulwark/can_hud_toggle()
	return FALSE

/obj/item/mecha_parts/mecha_equipment/ballistic_shield/bulwark/hud_instant_toggle()
	return FALSE

/obj/item/mecha_parts/mecha_equipment/ballistic_shield/bulwark/get_hud_state_text()
	return "UP"

/**
 * # Rotary plasma cutter
 *
 * A sequential-cascade plasma cutter: fires full auto, much faster than the mounted cutter, for more
 * power per shot. Hands only.
 */
/obj/item/mecha_parts/mecha_equipment/weapon/energy/mounted/plasma_cutter/rotary
	name = "rotary plasma cutter"
	desc = "A state of the art rotating, variable intensity, sequential-cascade plasma cutter. Resist the urge to aim this at your coworkers."
	icon_state = "mech_energy"
	mech_overlay_state = "mech_energy"
	fire_mode = GUN_FIREMODE_AUTOMATIC
	projectile_delay = 0.25 SECONDS
	energy_drain = 45
	variance = 8
	modular_hardpoints = list(HARDPOINT_LEFT_HAND, HARDPOINT_RIGHT_HAND)
