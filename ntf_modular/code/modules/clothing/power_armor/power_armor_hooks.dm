/*
 * Hooks into NTF's own mob procs, as overrides (no NTF file is edited). Each one does nothing
 * unless the mob is sealed in power armor.
 */

/// The power armor this human is sealed in, if any.
/mob/living/carbon/human/proc/get_power_armor()
	var/obj/item/clothing/suit/power_armor/suit = wear_suit
	if(istype(suit) && suit.wearer == src)
		return suit

/*
 * Damage: hits on a covered limb go through the limb's armor as usual (the module's armor is on the
 * limb), then the module's plating soaks up to its damage threshold and takes the wear.
 */
/mob/living/carbon/human/apply_damage(damage = 0, damagetype = BRUTE, def_zone, blocked = 0, sharp = FALSE, edge = FALSE, updating_health = FALSE, penetration, mob/living/attacker)
	var/obj/item/clothing/suit/power_armor/suit = get_power_armor()
	if(!suit || damage <= 0 || (status_flags & GODMODE) || (damagetype != BRUTE && damagetype != BURN))
		return ..()
	var/datum/limb/organ
	if(isorgan(def_zone))
		organ = def_zone
	else if(def_zone)
		organ = get_limb(check_zone(def_zone))
	if(!organ)
		return ..()
	var/obj/item/power_armor_module/module = suit.module_for_limb(organ)
	if(!module)
		return ..()

	if(attacker && suit.hit_time != world.time)
		suit.record_hit(attacker, "melee", 0)

	var/armor_type = blocked
	var/armored
	if(isnum(blocked))
		armored = damage - clamp(damage * (blocked - penetration) * 0.01, 0, damage)
		// Already through armor (projectiles, some melee): guess the type if we weren't told it.
		armor_type = suit.pending_armor_type || (damagetype == BURN ? FIRE : MELEE)
	else
		armored = modify_by_armor(damage, blocked, penetration, organ)
	var/leaked = module.absorb(armored, armor_type)
	if(leaked <= 0)
		return 0
	return ..(leaked, damagetype, organ, 0, sharp, edge, updating_health, 0, attacker)

/// Projectiles: remember where the shot came from (for knockdowns) and its armor type.
/mob/living/carbon/human/do_projectile_hit(atom/movable/projectile/proj)
	var/obj/item/clothing/suit/power_armor/suit = get_power_armor()
	if(!suit)
		return ..()
	var/turf/origin = proj.starting_turf || get_turf(proj.firer)
	var/direction = (origin && origin != get_turf(src)) ? get_dir(src, origin) : REVERSE_DIR(proj.dir)
	suit.record_hit(proj.firer, "projectile", direction)
	suit.pending_armor_type = proj.armor_type
	. = ..()
	if(!QDELETED(suit))
		suit.pending_armor_type = null

/mob/living/carbon/human/ex_act(severity)
	var/obj/item/clothing/suit/power_armor/suit = get_power_armor()
	suit?.record_hit(null, "explosion", 0)
	return ..()

/mob/living/carbon/human/attack_alien(mob/living/carbon/xenomorph/xeno_attacker, damage_amount, damage_type, armor_type, effects, armor_penetration, isrightclick)
	var/obj/item/clothing/suit/power_armor/suit = get_power_armor()
	suit?.record_hit(xeno_attacker, "melee", 0)
	return ..()

/*
 * Grabs: you can pull someone in power armor around (and they break a pull instantly, as anyone
 * does), but there's nothing to get an aggressive grip on.
 */
/mob/living/advance_grab_state()
	if(ishuman(pulling))
		var/mob/living/carbon/human/victim = pulling
		if(victim.get_power_armor())
			to_chat(src, span_warning("You can't get a grip on [victim]'s power armor!"))
			return
	return ..()

/mob/living/setGrabState(newstate)
	if(newstate > GRAB_PASSIVE && ishuman(pulling))
		var/mob/living/carbon/human/victim = pulling
		if(victim.get_power_armor())
			newstate = GRAB_PASSIVE
	return ..(newstate)
