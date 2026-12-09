/*
 * Power armor modules: head, torso, arms and legs.
 *
 * Each module carries the armor for its part of the body and an integrity pool. Hits on that part
 * go through the module's armor as usual; what gets through is then soaked by the plating up to a
 * damage threshold, and the module loses integrity for it. As integrity drops, so do the armor and
 * the threshold, and the module starts misbehaving (see power_armor_effects.dm).
 *
 * Repair: take the suit off, then either pry the module out with a crowbar and weld it, or put
 * nanopaste on the suit to fix it in place.
 */
/obj/item/power_armor_module
	name = "power armor module"
	desc = "A plated, servo-driven section of a power armor frame."
	icon = 'icons/obj/clothing/suits/marine_armor.dmi'
	icon_state = "xarmor"
	w_class = WEIGHT_CLASS_BULKY
	atom_flags = CONDUCT
	/// Which frame slot this fits.
	var/slot = POWER_ARMOR_TORSO
	/// The limbs (body_part flags) this module protects.
	var/covered_parts = CHEST|GROIN
	/// Integrity, from 0 (broken) to max_integrity_pa.
	var/integrity = 200
	var/max_integrity_pa = 200
	/// Armor at full integrity, given straight to the covered limbs.
	var/list/soft_armor_pa = list(MELEE = 0, BULLET = 0, LASER = 0, ENERGY = 0, BOMB = 0, BIO = 0, FIRE = 0, ACID = 0)
	var/list/hard_armor_pa = list(MELEE = 0, BULLET = 0, LASER = 0, ENERGY = 0, BOMB = 0, BIO = 0, FIRE = 0, ACID = 0)
	/// Damage the plating soaks from each hit, after armor, at full integrity. By armor type.
	var/list/damage_threshold = list(MELEE = 0, BULLET = 0, LASER = 0, ENERGY = 0, BOMB = 0, FIRE = 0, ACID = 0)
	/// Integrity lost per point of (post-armor) damage that hits this module.
	var/wear_multiplier = 1
	/// The human whose limbs currently carry this module's armor.
	var/mob/living/carbon/human/armored_mob
	var/datum/armor/applied_soft
	var/datum/armor/applied_hard
	/// The integrity fraction (in tenths) the applied armor was worked out for.
	var/applied_step = -1

/obj/item/power_armor_module/Destroy()
	remove_armor()
	return ..()

/obj/item/power_armor_module/examine(mob/user)
	. = ..()
	. += span_notice("Integrity: [round(integrity)]/[max_integrity_pa] ([round(integrity_fraction() * 100)]%).")
	if(is_broken())
		. += span_warning("It's wrecked and gives almost no protection.")
	else if(is_damaged())
		. += span_warning("It's damaged.")
	. += span_notice("Weld it to repair it.")

/obj/item/power_armor_module/proc/integrity_fraction()
	return max_integrity_pa ? clamp(integrity / max_integrity_pa, 0, 1) : 0

/obj/item/power_armor_module/proc/is_broken()
	return integrity <= 0

/obj/item/power_armor_module/proc/is_damaged()
	return integrity_fraction() < POWER_ARMOR_MODULE_DAMAGED

/// How much of its full armor the module still gives: down to 40% when nearly broken, 15% broken.
/obj/item/power_armor_module/proc/armor_multiplier(step)
	if(step <= 0)
		return 0.15
	return 0.4 + 0.6 * step

/// Integrity, rounded down to tenths, so armor isn't rebuilt on every hit.
/obj/item/power_armor_module/proc/integrity_step()
	if(is_broken())
		return 0
	return max(0.1, FLOOR(integrity_fraction() * 10, 1) * 0.1)

/obj/item/power_armor_module/proc/get_threshold(armor_type)
	if(is_broken())
		return 0
	return (damage_threshold[armor_type] || 0) * integrity_fraction()

/obj/item/power_armor_module/proc/take_integrity_damage(amount)
	if(amount <= 0 || is_broken())
		return
	var/was_damaged = is_damaged()
	integrity = max(0, integrity - amount)
	refresh_armor()
	var/obj/item/clothing/suit/power_armor/suit = loc
	if(istype(suit))
		suit.on_module_damaged(src, was_damaged)

/obj/item/power_armor_module/proc/repair(amount)
	integrity = min(max_integrity_pa, integrity + amount)
	refresh_armor()
	var/obj/item/clothing/suit/power_armor/suit = loc
	if(istype(suit))
		suit.update_effects()

/// Gives the covered limbs of `target` this module's armor at its current integrity.
/obj/item/power_armor_module/proc/apply_armor(mob/living/carbon/human/target)
	if(armored_mob)
		remove_armor()
	armored_mob = target
	applied_step = integrity_step()
	var/multiplier = armor_multiplier(applied_step)
	applied_soft = getArmor(arglist(soft_armor_pa)).scaleAllRatings(multiplier, 1)
	applied_hard = getArmor(arglist(hard_armor_pa)).scaleAllRatings(multiplier, 1)
	for(var/datum/limb/limb AS in target.limbs)
		if(!(limb.body_part & covered_parts))
			continue
		limb.add_limb_soft_armor(applied_soft)
		limb.add_limb_hard_armor(applied_hard)

/obj/item/power_armor_module/proc/remove_armor()
	if(!armored_mob)
		return
	for(var/datum/limb/limb AS in armored_mob.limbs)
		if(!(limb.body_part & covered_parts))
			continue
		limb.remove_limb_soft_armor(applied_soft)
		limb.remove_limb_hard_armor(applied_hard)
	armored_mob = null
	applied_soft = null
	applied_hard = null
	applied_step = -1

/obj/item/power_armor_module/proc/refresh_armor()
	if(!armored_mob || applied_step == integrity_step())
		return
	apply_armor(armored_mob)

/// Soaks a hit of `damage` (already through armor). Returns what's left to hurt the wearer.
/obj/item/power_armor_module/proc/absorb(damage, armor_type)
	if(damage <= 0)
		return 0
	var/soaked = min(damage, get_threshold(armor_type))
	take_integrity_damage(damage * wear_multiplier)
	return damage - soaked

/obj/item/power_armor_module/attackby(obj/item/I, mob/user, params)
	. = ..()
	if(.)
		return
	if(!iswelder(I))
		return
	var/obj/item/tool/weldingtool/welder = I
	if(integrity >= max_integrity_pa)
		balloon_alert(user, "not damaged")
		return TRUE
	if(!welder.isOn())
		balloon_alert(user, "turn it on")
		return TRUE
	if(istype(loc, /obj/item/clothing/suit/power_armor))
		balloon_alert(user, "take it out first")
		return TRUE
	user.visible_message(span_notice("[user] starts welding [src]."), span_notice("You start welding [src]."))
	while(integrity < max_integrity_pa)
		playsound(src, 'sound/items/welder2.ogg', 25, TRUE)
		if(!do_after(user, 3 SECONDS, NONE, src, BUSY_ICON_BUILD))
			break
		if(!welder.remove_fuel(2, user))
			break
		repair(max_integrity_pa * 0.35)
	if(integrity >= max_integrity_pa)
		user.visible_message(span_notice("[user] finishes welding [src]."), span_notice("You finish welding [src]."))
	return TRUE

// Slot types. Stats come from the tier subtypes below.
/obj/item/power_armor_module/head
	name = "power armor helmet module"
	slot = POWER_ARMOR_HEAD
	covered_parts = HEAD
	icon = 'icons/obj/clothing/headwear/marine_helmets.dmi'
	icon_state = "minigunner_helmet"

/obj/item/power_armor_module/torso
	name = "power armor torso module"
	slot = POWER_ARMOR_TORSO
	covered_parts = CHEST|GROIN

/obj/item/power_armor_module/arms
	name = "power armor arm modules"
	slot = POWER_ARMOR_ARMS
	covered_parts = ARMS|HANDS
	icon = 'icons/obj/clothing/gloves.dmi'
	icon_state = "gloves_marine"

/obj/item/power_armor_module/legs
	name = "power armor leg modules"
	slot = POWER_ARMOR_LEGS
	covered_parts = LEGS|FEET
	icon = 'icons/obj/clothing/shoes.dmi'
	icon_state = "marine"

// Light: rifle rounds still leak a little. Medium and heavy stop them.
#define PA_LIGHT_SOFT list(MELEE = 45, BULLET = 60, LASER = 60, ENERGY = 50, BOMB = 50, BIO = 40, FIRE = 50, ACID = 50)
#define PA_LIGHT_HARD list(MELEE = 0, BULLET = 5, LASER = 5, ENERGY = 0, BOMB = 0, BIO = 0, FIRE = 0, ACID = 0)
#define PA_LIGHT_THRESHOLD list(MELEE = 3, BULLET = 6, LASER = 5, ENERGY = 4, BOMB = 4, FIRE = 0, ACID = 0)
#define PA_MEDIUM_SOFT list(MELEE = 55, BULLET = 70, LASER = 70, ENERGY = 60, BOMB = 60, BIO = 50, FIRE = 60, ACID = 60)
#define PA_MEDIUM_HARD list(MELEE = 5, BULLET = 10, LASER = 10, ENERGY = 0, BOMB = 0, BIO = 0, FIRE = 0, ACID = 0)
#define PA_MEDIUM_THRESHOLD list(MELEE = 5, BULLET = 10, LASER = 8, ENERGY = 6, BOMB = 6, FIRE = 0, ACID = 0)
#define PA_HEAVY_SOFT list(MELEE = 65, BULLET = 80, LASER = 75, ENERGY = 65, BOMB = 75, BIO = 60, FIRE = 70, ACID = 65)
#define PA_HEAVY_HARD list(MELEE = 10, BULLET = 15, LASER = 12, ENERGY = 0, BOMB = 5, BIO = 0, FIRE = 0, ACID = 0)
#define PA_HEAVY_THRESHOLD list(MELEE = 8, BULLET = 14, LASER = 12, ENERGY = 8, BOMB = 10, FIRE = 0, ACID = 0)

/obj/item/power_armor_module/head/light
	name = "light power armor helmet module"
	soft_armor_pa = PA_LIGHT_SOFT
	hard_armor_pa = PA_LIGHT_HARD
	damage_threshold = PA_LIGHT_THRESHOLD
	integrity = 100
	max_integrity_pa = 100

/obj/item/power_armor_module/torso/light
	name = "light power armor torso module"
	soft_armor_pa = PA_LIGHT_SOFT
	hard_armor_pa = PA_LIGHT_HARD
	damage_threshold = PA_LIGHT_THRESHOLD
	integrity = 180
	max_integrity_pa = 180

/obj/item/power_armor_module/arms/light
	name = "light power armor arm modules"
	soft_armor_pa = PA_LIGHT_SOFT
	hard_armor_pa = PA_LIGHT_HARD
	damage_threshold = PA_LIGHT_THRESHOLD
	integrity = 120
	max_integrity_pa = 120

/obj/item/power_armor_module/legs/light
	name = "light power armor leg modules"
	soft_armor_pa = PA_LIGHT_SOFT
	hard_armor_pa = PA_LIGHT_HARD
	damage_threshold = PA_LIGHT_THRESHOLD
	integrity = 120
	max_integrity_pa = 120

/obj/item/power_armor_module/head/medium
	name = "medium power armor helmet module"
	soft_armor_pa = PA_MEDIUM_SOFT
	hard_armor_pa = PA_MEDIUM_HARD
	damage_threshold = PA_MEDIUM_THRESHOLD
	integrity = 150
	max_integrity_pa = 150

/obj/item/power_armor_module/torso/medium
	name = "medium power armor torso module"
	soft_armor_pa = PA_MEDIUM_SOFT
	hard_armor_pa = PA_MEDIUM_HARD
	damage_threshold = PA_MEDIUM_THRESHOLD
	integrity = 260
	max_integrity_pa = 260

/obj/item/power_armor_module/arms/medium
	name = "medium power armor arm modules"
	soft_armor_pa = PA_MEDIUM_SOFT
	hard_armor_pa = PA_MEDIUM_HARD
	damage_threshold = PA_MEDIUM_THRESHOLD
	integrity = 180
	max_integrity_pa = 180

/obj/item/power_armor_module/legs/medium
	name = "medium power armor leg modules"
	soft_armor_pa = PA_MEDIUM_SOFT
	hard_armor_pa = PA_MEDIUM_HARD
	damage_threshold = PA_MEDIUM_THRESHOLD
	integrity = 180
	max_integrity_pa = 180

/obj/item/power_armor_module/head/heavy
	name = "heavy power armor helmet module"
	soft_armor_pa = PA_HEAVY_SOFT
	hard_armor_pa = PA_HEAVY_HARD
	damage_threshold = PA_HEAVY_THRESHOLD
	integrity = 200
	max_integrity_pa = 200

/obj/item/power_armor_module/torso/heavy
	name = "heavy power armor torso module"
	soft_armor_pa = PA_HEAVY_SOFT
	hard_armor_pa = PA_HEAVY_HARD
	damage_threshold = PA_HEAVY_THRESHOLD
	integrity = 350
	max_integrity_pa = 350

/obj/item/power_armor_module/arms/heavy
	name = "heavy power armor arm modules"
	soft_armor_pa = PA_HEAVY_SOFT
	hard_armor_pa = PA_HEAVY_HARD
	damage_threshold = PA_HEAVY_THRESHOLD
	integrity = 240
	max_integrity_pa = 240

/obj/item/power_armor_module/legs/heavy
	name = "heavy power armor leg modules"
	soft_armor_pa = PA_HEAVY_SOFT
	hard_armor_pa = PA_HEAVY_HARD
	damage_threshold = PA_HEAVY_THRESHOLD
	integrity = 240
	max_integrity_pa = 240

#undef PA_LIGHT_SOFT
#undef PA_LIGHT_HARD
#undef PA_LIGHT_THRESHOLD
#undef PA_MEDIUM_SOFT
#undef PA_MEDIUM_HARD
#undef PA_MEDIUM_THRESHOLD
#undef PA_HEAVY_SOFT
#undef PA_HEAVY_HARD
#undef PA_HEAVY_THRESHOLD
