/*
 * Light, medium and heavy power armor, on top of existing armor sprites.
 *
 * Making power armor out of any other clothing works the same way: subtype the frame, copy the
 * clothing's icon, worn_icon_list and icon_state, and do the same for a helmet subtype.
 */

// Light: TDF "Ace" hardsuit sprites. Quick, cheap on power, easiest to knock over.
/obj/item/clothing/suit/power_armor/light
	name = "\improper PA-1 light power armor"
	desc = "A light servo frame for scouts and pointmen. Stops pistol rounds cold and takes the edge off rifle fire. Double-click it, or drag yourself onto it, to climb in."
	icon = 'icons/mob/modular/tdf_armor.dmi'
	worn_icon_list = list(
		slot_wear_suit_str = 'icons/mob/modular/tdf_armor.dmi',
		slot_l_hand_str = 'icons/mob/inhands/clothing/suits_left.dmi',
		slot_r_hand_str = 'icons/mob/inhands/clothing/suits_right.dmi',
	)
	icon_state = "tdf_hardsuit"
	worn_icon_state = "tdf_hardsuit"
	helmet_type = /obj/item/clothing/head/helmet/power_armor/light
	backpack_type = /obj/item/storage/backpack/power_armor/light
	powered_slowdown = SLOWDOWN_ARMOR_LIGHT
	unpowered_slowdown = 1
	idle_drain = 2
	step_drain = 1
	side_knockdown_chance = 15
	back_knockdown_chance = 35
	getup_multiplier = 1.5
	trip_multiplier = 0.75
	starting_modules = list(
		POWER_ARMOR_HEAD = /obj/item/power_armor_module/head/light,
		POWER_ARMOR_TORSO = /obj/item/power_armor_module/torso/light,
		POWER_ARMOR_ARMS = /obj/item/power_armor_module/arms/light,
		POWER_ARMOR_LEGS = /obj/item/power_armor_module/legs/light,
	)

/obj/item/clothing/head/helmet/power_armor/light
	name = "\improper PA-1 helmet"
	icon = 'icons/mob/modular/tdf_helmets.dmi'
	worn_icon_list = list(
		slot_head_str = 'icons/mob/modular/tdf_helmets.dmi',
		slot_l_hand_str = 'icons/mob/inhands/clothing/hats_left.dmi',
		slot_r_hand_str = 'icons/mob/inhands/clothing/hats_right.dmi',
	)
	icon_state = "tdf_helmet_hardsuit"
	worn_icon_state = "tdf_helmet_hardsuit"

// Medium: B18 sprites. The all-rounder; rifle fire doesn't get through.
/obj/item/clothing/suit/power_armor/medium
	name = "\improper PA-2 power armor"
	desc = "A general-issue servo frame. Rifle rounds spend themselves on the plating instead of the wearer. Double-click it, or drag yourself onto it, to climb in."
	icon = 'icons/obj/clothing/suits/marine_armor.dmi'
	worn_icon_list = list(
		slot_wear_suit_str = 'icons/mob/clothing/suits/marine_armor.dmi',
		slot_l_hand_str = 'icons/mob/inhands/items/items_left.dmi',
		slot_r_hand_str = 'icons/mob/inhands/items/items_right.dmi',
	)
	icon_state = "xarmor"
	worn_icon_state = "armor"
	helmet_type = /obj/item/clothing/head/helmet/power_armor/medium
	backpack_type = /obj/item/storage/backpack/power_armor
	powered_slowdown = SLOWDOWN_ARMOR_MEDIUM
	starting_modules = list(
		POWER_ARMOR_HEAD = /obj/item/power_armor_module/head/medium,
		POWER_ARMOR_TORSO = /obj/item/power_armor_module/torso/medium,
		POWER_ARMOR_ARMS = /obj/item/power_armor_module/arms/medium,
		POWER_ARMOR_LEGS = /obj/item/power_armor_module/legs/medium,
	)

/obj/item/clothing/head/helmet/power_armor/medium
	name = "\improper PA-2 helmet"

// Heavy: commando sprites. Slow and hungry, but very hard to put down or hurt.
/obj/item/clothing/suit/power_armor/heavy
	name = "\improper PA-3 heavy power armor"
	desc = "An assault servo frame with layered plating. Shrugs off rifle fire and most claws. Double-click it, or drag yourself onto it, to climb in."
	icon = 'icons/obj/clothing/suits/ert_suits.dmi'
	worn_icon_list = list(
		slot_wear_suit_str = 'icons/mob/clothing/suits/ert_suits.dmi',
		slot_l_hand_str = 'icons/mob/inhands/items/items_left.dmi',
		slot_r_hand_str = 'icons/mob/inhands/items/items_right.dmi',
	)
	icon_state = "commando_armor"
	worn_icon_state = "armor"
	helmet_type = /obj/item/clothing/head/helmet/power_armor/heavy
	backpack_type = /obj/item/storage/backpack/power_armor/heavy
	starting_cell = /obj/item/cell/super
	powered_slowdown = SLOWDOWN_ARMOR_HEAVY
	unpowered_slowdown = 2.5
	idle_drain = 5
	step_drain = 3
	side_knockdown_chance = 5
	back_knockdown_chance = 20
	getup_multiplier = 2
	trip_multiplier = 1.25
	light_range = 6
	starting_modules = list(
		POWER_ARMOR_HEAD = /obj/item/power_armor_module/head/heavy,
		POWER_ARMOR_TORSO = /obj/item/power_armor_module/torso/heavy,
		POWER_ARMOR_ARMS = /obj/item/power_armor_module/arms/heavy,
		POWER_ARMOR_LEGS = /obj/item/power_armor_module/legs/heavy,
	)

/obj/item/clothing/head/helmet/power_armor/heavy
	name = "\improper PA-3 helmet"
	icon = 'icons/obj/clothing/headwear/ert_headwear.dmi'
	worn_icon_list = list(
		slot_head_str = 'icons/mob/clothing/headwear/ert_headwear.dmi',
		slot_l_hand_str = 'icons/mob/inhands/items/items_left.dmi',
		slot_r_hand_str = 'icons/mob/inhands/items/items_right.dmi',
	)
	icon_state = "commando_helmet"
	inv_hide_flags = HIDEEARS|HIDEEYES|HIDEFACE|HIDEMASK|HIDEALLHAIR

// Requisitions.
/datum/supply_packs/armor/power_armor_light
	name = "PA-1 light power armor"
	notes = "One light power armor frame with a high-capacity cell."
	contains = list(/obj/item/clothing/suit/power_armor/light)
	cost = 300

/datum/supply_packs/armor/power_armor_medium
	name = "PA-2 power armor"
	notes = "One power armor frame with a high-capacity cell."
	contains = list(/obj/item/clothing/suit/power_armor/medium)
	cost = 450

/datum/supply_packs/armor/power_armor_heavy
	name = "PA-3 heavy power armor"
	notes = "One heavy power armor frame with a super-capacity cell."
	contains = list(/obj/item/clothing/suit/power_armor/heavy)
	cost = 650

/datum/supply_packs/armor/power_armor_modules
	name = "Power armor spare modules"
	notes = "A spare PA-2 module of each kind, for swapping out wrecked ones."
	contains = list(
		/obj/item/power_armor_module/head/medium,
		/obj/item/power_armor_module/torso/medium,
		/obj/item/power_armor_module/arms/medium,
		/obj/item/power_armor_module/legs/medium,
	)
	cost = 200

/datum/supply_packs/armor/power_armor_nanopaste
	name = "Power armor field repair kit"
	notes = "Nanopaste, for repairing power armor modules without taking them off the frame."
	contains = list(/obj/item/stack/nanopaste, /obj/item/stack/nanopaste)
	cost = 60
