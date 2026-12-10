/*
 * Power armor.
 *
 * A powered frame you climb into. It takes the suit, head and back slots (the back slot becomes its
 * built-in backpack) and covers your shoes. Everything else works as with ordinary body armor:
 * uniform, pockets, suit storage, belt, gloves, headset.
 *
 * - Climb in: double-click the frame, or drag yourself onto it (POWER_ARMOR_SEAL_TIME). Your suit,
 *   head and back slots must be free and all four modules fitted.
 * - Climb out: the "Exit power armor" button. Someone else can crowbar out a wearer who is down.
 * - Power: a cell, fitted by clicking the suit with it (worn or not) and taken out with Alt-click
 *   (or from the attachment menu when holding the frame).
 *   Unpowered, the frame is a slow dead weight with no stability control or alarms.
 * - Maintenance (frame off and on the floor or in hand): screwdriver opens the alarm wiring panel,
 *   crowbar pulls a module out, nanopaste repairs a module in place.
 *
 * To turn existing clothing into power armor, subtype /obj/item/clothing/suit/power_armor and copy
 * that clothing's icon vars over (see power_armor_variants.dm).
 */
/obj/item/clothing/suit/power_armor
	name = "power armor frame"
	desc = "A servo-assisted armored frame. Double-click it, or drag yourself onto it, to climb in."
	icon = 'icons/obj/clothing/suits/marine_armor.dmi'
	icon_state = "xarmor"
	worn_icon_state = "armor"
	worn_icon_list = list(
		slot_wear_suit_str = 'icons/mob/clothing/suits/marine_armor.dmi',
		slot_l_hand_str = 'icons/mob/inhands/items/items_left.dmi',
		slot_r_hand_str = 'icons/mob/inhands/items/items_right.dmi',
	)
	w_class = WEIGHT_CLASS_HUGE
	atom_flags = CONDUCT
	armor_protection_flags = CHEST|GROIN|ARMS|LEGS|HANDS|FEET
	cold_protection_flags = CHEST|GROIN|ARMS|LEGS|HANDS|FEET
	heat_protection_flags = CHEST|GROIN|ARMS|LEGS|HANDS|FEET
	min_cold_protection_temperature = ARMOR_MIN_COLD_PROTECTION_TEMPERATURE
	max_heat_protection_temperature = ARMOR_MAX_HEAT_PROTECTION_TEMPERATURE
	inv_hide_flags = HIDESHOES
	blood_overlay_type = "armor"
	// The armor lives in the modules and goes straight onto the limbs they cover.
	soft_armor = list(MELEE = 0, BULLET = 0, LASER = 0, ENERGY = 0, BOMB = 0, BIO = 0, FIRE = 0, ACID = 0)
	siemens_coefficient = 0.6
	permeability_coefficient = 0.6
	slowdown = 0 // Done with a movespeed modifier instead, so it can change.
	item_flags = SYNTH_RESTRICTED|IMPEDE_JETPACK
	resistance_flags = UNACIDABLE
	actions_types = list(/datum/action/item_action/power_armor_exit, /datum/action/item_action/toggle/suit_toggle/light/power_armor)
	// Shoulder lamp. Needs power; see power_armor_modular.dm.
	light_range = 5
	// Jaeger-style attachments (power_armor_modular.dm). Plates add to the suit's own armor, which
	// covers every limb the suit does, on top of the power armor modules' per-limb armor.
	attachments_by_slot = list(
		ATTACHMENT_SLOT_CHESTPLATE,
		ATTACHMENT_SLOT_SHOULDER,
		ATTACHMENT_SLOT_KNEE,
		ATTACHMENT_SLOT_MODULE,
		ATTACHMENT_SLOT_STORAGE,
		ATTACHMENT_SLOT_BADGE,
	)
	attachments_allowed = list(
		/obj/item/armor_module/armor/chest/marine,
		/obj/item/armor_module/armor/legs/marine,
		/obj/item/armor_module/armor/arms/marine,
		/obj/item/armor_module/armor/chest/marine/skirmisher,
		/obj/item/armor_module/armor/legs/marine/skirmisher,
		/obj/item/armor_module/armor/arms/marine/skirmisher,
		/obj/item/armor_module/armor/chest/marine/skirmisher/scout,
		/obj/item/armor_module/armor/legs/marine/scout,
		/obj/item/armor_module/armor/arms/marine/scout,
		/obj/item/armor_module/armor/chest/marine/skirmisher/trooper,
		/obj/item/armor_module/armor/legs/marine/trooper,
		/obj/item/armor_module/armor/arms/marine/trooper,
		/obj/item/armor_module/armor/chest/marine/assault,
		/obj/item/armor_module/armor/legs/marine/assault,
		/obj/item/armor_module/armor/arms/marine/assault,
		/obj/item/armor_module/armor/chest/marine/eva,
		/obj/item/armor_module/armor/legs/marine/eva,
		/obj/item/armor_module/armor/arms/marine/eva,
		/obj/item/armor_module/armor/chest/marine/assault/eod,
		/obj/item/armor_module/armor/legs/marine/eod,
		/obj/item/armor_module/armor/arms/marine/eod,
		/obj/item/armor_module/armor/chest/marine/helljumper,
		/obj/item/armor_module/armor/legs/marine/helljumper,
		/obj/item/armor_module/armor/arms/marine/helljumper,
		/obj/item/armor_module/armor/chest/marine/ranger,
		/obj/item/armor_module/armor/legs/marine/ranger,
		/obj/item/armor_module/armor/arms/marine/ranger,
		/obj/item/armor_module/armor/chest/marine/kabuto,
		/obj/item/armor_module/armor/legs/marine/kabuto,
		/obj/item/armor_module/armor/arms/marine/kabuto,
		/obj/item/armor_module/armor/chest/marine/hotaru,
		/obj/item/armor_module/armor/legs/marine/hotaru,
		/obj/item/armor_module/armor/arms/marine/hotaru,
		/obj/item/armor_module/armor/chest/marine/dashe,
		/obj/item/armor_module/armor/arms/marine/dashe,
		/obj/item/armor_module/armor/legs/marine/dashe,
		/obj/item/armor_module/armor/chest/marine/mjolnir,
		/obj/item/armor_module/armor/legs/marine/mjolnir,
		/obj/item/armor_module/armor/arms/marine/mjolnir,
		/obj/item/armor_module/armor/chest/marine/invis,
		/obj/item/armor_module/armor/chest/marine/skirmisher/invis,
		/obj/item/armor_module/armor/chest/marine/assault/invis,

		/obj/item/armor_module/module/better_shoulder_lamp,
		/obj/item/armor_module/module/valkyrie_autodoc,
		/obj/item/armor_module/module/fire_proof,
		/obj/item/armor_module/module/tyr_extra_armor,
		/obj/item/armor_module/module/tyr_extra_armor/mark1,
		/obj/item/armor_module/module/mimir_environment_protection,
		/obj/item/armor_module/module/mimir_environment_protection/mark1,
		/obj/item/armor_module/module/hlin_explosive_armor,
		/obj/item/armor_module/module/ballistic_armor,
		/obj/item/armor_module/module/chemsystem,
		/obj/item/armor_module/module/knight,
		/obj/item/armor_module/module/eshield,
		/obj/item/armor_module/module/eshield/overclocked,
		/obj/item/armor_module/module/eshield/absorbant/energy,
		/obj/item/armor_module/module/eshield/absorbant/ballistic,
		/obj/item/armor_module/module/mirage,
		/obj/item/armor_module/module/armorlock,
		/obj/item/armor_module/module/eshield/som,
		/obj/item/armor_module/module/valkyrie_autodoc/som,
		/obj/item/armor_module/module/fire_proof/som,
		/obj/item/armor_module/module/tyr_extra_armor/som,
		/obj/item/armor_module/module/knight/som,
		/obj/item/armor_module/module/mimir_environment_protection/som,

		/obj/item/armor_module/storage/general,
		/obj/item/armor_module/storage/ammo_mag,
		/obj/item/armor_module/storage/engineering,
		/obj/item/armor_module/storage/medical,
		/obj/item/armor_module/storage/general/som,
		/obj/item/armor_module/storage/engineering/som,
		/obj/item/armor_module/storage/medical/som,
		/obj/item/armor_module/storage/injector,
		/obj/item/armor_module/storage/grenade,
		/obj/item/armor_module/storage/integrated,
		/obj/item/armor_module/armor/badge,
	)
	allowed = list(
		/obj/item/weapon/gun,
		/obj/item/instrument,
		/obj/item/storage/belt/sparepouch,
		/obj/item/storage/holster/blade,
		/obj/item/weapon/sword,
		/obj/item/storage/holster/belt,
		/obj/item/storage/belt/knifepouch,
		/obj/item/weapon/twohanded,
		/obj/item/tool/pickaxe/plasmacutter,
		/obj/item/flashlight,
		/obj/item/ammo_magazine,
		/obj/item/explosive/grenade,
	)

	/// Who is sealed inside.
	var/mob/living/carbon/human/wearer
	/// Set while we equip our own parts, so the slot checks let them through.
	var/sealing = FALSE
	var/obj/item/clothing/head/helmet/power_armor/helmet
	var/obj/item/storage/backpack/power_armor/backpack
	var/helmet_type = /obj/item/clothing/head/helmet/power_armor
	var/backpack_type = /obj/item/storage/backpack/power_armor
	var/obj/item/cell/cell
	/// Cell it spawns with. Null for none.
	var/starting_cell = /obj/item/cell/high
	/// Fitted modules, by slot.
	var/list/modules = list()
	/// Modules it spawns with, by slot.
	var/list/starting_modules = list()

	/// Slowdown while powered.
	var/powered_slowdown = SLOWDOWN_ARMOR_MEDIUM
	/// Extra slowdown with no power.
	var/unpowered_slowdown = 1.5
	/// Charge used per second while sealed, and per step.
	var/idle_drain = 3
	var/step_drain = 2
	/// Chance for a knockdown from the side / back to get through.
	var/side_knockdown_chance = 10
	var/back_knockdown_chance = 25
	/// Knockdowns that do get through last this much longer: it's slow to get up in one.
	var/getup_multiplier = 1.75

	/// Whether the alarm wiring panel (atom/var/wires) is open.
	var/panel_open = FALSE

	/// world.time an EMP's effects run out.
	var/emp_until = 0
	var/emp_timer
	var/was_powered = FALSE
	var/last_wearer_move = 0
	var/step_count = 0
	/// Re-entrancy guard for knockdowns we re-apply with a longer duration.
	var/reapplying_knockdown = FALSE
	/// What last hit the wearer, for working out where knockdowns come from.
	var/atom/hit_source
	var/hit_dir = 0
	var/hit_kind
	var/hit_time = -1
	/// Armor type of the projectile hitting right now, for the damage threshold.
	var/pending_armor_type
	/// Alarm key -> world.time it may sound again.
	var/list/alarm_cooldowns = list()
	/// The last alarm message, for tests and examine.
	var/last_alarm
	/// Integrity doll on the wearer's HUD.
	var/atom/movable/screen/power_armor_doll/hud_doll

/obj/item/clothing/suit/power_armor/Initialize(mapload)
	. = ..()
	wires = new /datum/wires/power_armor(src)
	helmet = new helmet_type(src)
	helmet.frame = src
	backpack = new backpack_type(src)
	backpack.frame = src
	if(starting_cell)
		cell = new starting_cell(src)
	for(var/slot in starting_modules)
		var/module_type = starting_modules[slot]
		modules[slot] = new module_type(src)

/obj/item/clothing/suit/power_armor/Destroy()
	if(wearer)
		unseal(wearer, TRUE)
	QDEL_NULL(wires)
	QDEL_NULL(helmet)
	QDEL_NULL(backpack)
	QDEL_NULL(cell)
	QDEL_LIST_ASSOC_VAL(modules)
	deltimer(emp_timer)
	hit_source = null
	return ..()

/obj/item/clothing/suit/power_armor/examine(mob/user)
	. = ..()
	if(cell)
		. += span_notice("Power cell: [round(cell.percent())]%.")
	else
		. += span_warning("It has no power cell.")
	for(var/slot in POWER_ARMOR_SLOTS)
		var/obj/item/power_armor_module/module = modules[slot]
		if(!module)
			. += span_warning("The [slot] module is missing.")
		else if(module.is_broken())
			. += span_warning("The [slot] module is wrecked.")
		else
			. += span_notice("[capitalize(slot)] module: [round(module.integrity_fraction() * 100)]%.")
	if(panel_open)
		. += span_notice("Its alarm wiring panel is open.")
	if(!wearer)
		. += span_notice("Double-click it or drag yourself onto it to climb in. Screwdriver: wiring panel. Crowbar: pull a power armor module. Nanopaste: repair in place. Click it with a jaeger module to fit it to the frame or helmet. Alt-click while holding it: remove attachments or the cell. Alt-click on the floor: take out the cell.")

/obj/item/clothing/suit/power_armor/mob_can_equip(mob/user, slot, warning = TRUE, override_nodrop = FALSE, bitslot = FALSE)
	var/real_slot = bitslot ? slotbit2slotdefine(slot) : slot
	if(real_slot == SLOT_WEAR_SUIT && !sealing)
		if(warning)
			to_chat(user, span_warning("You have to climb into [src]: double-click it or drag yourself onto it."))
		return FALSE
	return ..()

/obj/item/clothing/suit/power_armor/item_action_slot_check(mob/user, slot)
	return slot == SLOT_WEAR_SUIT

/obj/item/clothing/suit/power_armor/ui_action_click(mob/user, datum/action/item_action/action)
	if(istype(action, /datum/action/item_action/power_armor_exit))
		INVOKE_ASYNC(src, PROC_REF(try_exit), user)
		return TRUE
	if(istype(action, /datum/action/item_action/toggle/suit_toggle/light))
		toggle_light(user)
		return TRUE
	return ..()

/datum/action/item_action/power_armor_exit
	name = "Exit power armor"

// Climbing in.

/// Double-click the frame (on the floor or in hand) to climb in.
/obj/item/clothing/suit/power_armor/DblClick(location, control, params)
	var/list/modifiers = params2list(params)
	if(!wearer && ishuman(usr) && usr.Adjacent(src) && !modifiers["shift"] && !modifiers["ctrl"] && !modifiers["alt"] && !modifiers["middle"])
		INVOKE_ASYNC(src, PROC_REF(try_enter), usr)
		return
	return ..()

/// Drag yourself onto the frame to climb in.
/obj/item/clothing/suit/power_armor/MouseDrop_T(atom/dropping, mob/user, params)
	. = ..()
	if(.)
		return
	if(dropping == user && !wearer && ishuman(user) && user.Adjacent(src))
		INVOKE_ASYNC(src, PROC_REF(try_enter), user)
		return TRUE

/// Why `user` can't climb in right now, or null if they can.
/obj/item/clothing/suit/power_armor/proc/enter_blocker(mob/living/carbon/human/user)
	if(!ishuman(user))
		return "only people fit in it"
	if(wearer)
		return "it's occupied"
	if(!user.w_uniform)
		return "you need a uniform on under it"
	if(user.wear_suit)
		return "take off your [user.wear_suit.name] first"
	if(user.head)
		return "take off your [user.head.name] first"
	if(user.back)
		return "take off your [user.back.name] first: the frame has its own backpack"
	for(var/slot in POWER_ARMOR_SLOTS)
		if(!modules[slot])
			return "its [slot] module is missing"
	if(panel_open)
		return "close its wiring panel first"
	return null

/obj/item/clothing/suit/power_armor/proc/try_enter(mob/living/carbon/human/user)
	var/blocker = enter_blocker(user)
	if(blocker)
		to_chat(user, span_warning("You can't get into [src]: [blocker]."))
		return FALSE
	if(user.do_actions)
		return FALSE
	user.visible_message(span_notice("[user] starts climbing into [src]."), span_notice("You start climbing into [src]."))
	playsound(src, 'sound/mecha/mechmove03.ogg', 30, TRUE)
	if(!do_after(user, POWER_ARMOR_SEAL_TIME, NONE, src, BUSY_ICON_GENERIC))
		return FALSE
	blocker = enter_blocker(user)
	if(blocker)
		to_chat(user, span_warning("You can't get into [src]: [blocker]."))
		return FALSE
	if(!seal(user))
		return FALSE
	user.visible_message(span_notice("[user] seals [src] shut around [user.p_them()]."), span_notice("[src] seals shut around you."))
	return TRUE

/// Puts `user` in the suit right away. No checks beyond the slots being free.
/obj/item/clothing/suit/power_armor/proc/seal(mob/living/carbon/human/user)
	if(ismob(loc))
		var/mob/holder = loc
		holder.temporarilyRemoveItemFromInventory(src)
	sealing = TRUE
	. = user.equip_to_slot_if_possible(src, SLOT_WEAR_SUIT, TRUE, FALSE, FALSE)
	if(.)
		. = user.equip_to_slot_if_possible(helmet, SLOT_HEAD, TRUE, FALSE, FALSE)
		if(.)
			. = user.equip_to_slot_if_possible(backpack, SLOT_BACK, TRUE, FALSE, FALSE)
	sealing = FALSE
	if(!.)
		// Undo whatever made it on.
		for(var/obj/item/part in list(backpack, helmet, src))
			if(user.get_equipped_slot(part))
				user.temporarilyRemoveItemFromInventory(part, TRUE)
		helmet.forceMove(src)
		backpack.forceMove(src)
		forceMove(user.drop_location())
		return FALSE
	attach(user)
	return TRUE

/obj/item/clothing/suit/power_armor/proc/attach(mob/living/carbon/human/user)
	wearer = user
	for(var/obj/item/part in list(src, helmet, backpack))
		ADD_TRAIT(part, TRAIT_NODROP, POWER_ARMOR_TRAIT)
	for(var/slot in modules)
		var/obj/item/power_armor_module/module = modules[slot]
		module.apply_armor(user)
	RegisterSignal(user, COMSIG_LIVING_STATUS_KNOCKDOWN, PROC_REF(on_knockdown))
	RegisterSignal(user, COMSIG_LIVING_STATUS_PARALYZE, PROC_REF(on_paralyze))
	RegisterSignal(user, COMSIG_MOVABLE_MOVED, PROC_REF(on_wearer_moved))
	RegisterSignal(user, MOB_GET_DO_AFTER_COEFFICIENT, PROC_REF(on_do_after_coefficient))
	RegisterSignal(user, COMSIG_LIVING_SET_LYING_ANGLE, PROC_REF(on_lying_changed))
	RegisterSignal(user, COMSIG_ATOM_ATTACKBY, PROC_REF(on_wearer_attackby))
	RegisterSignal(user, COMSIG_MOB_LOGIN, PROC_REF(show_hud))
	last_wearer_move = world.time
	was_powered = is_powered()
	alarm_cooldowns = list()
	show_hud()
	update_effects()
	START_PROCESSING(SSobj, src)
	playsound(user, was_powered ? 'sound/mecha/nominal.ogg' : 'sound/mecha/lowpower.ogg', 30, FALSE)

/obj/item/clothing/suit/power_armor/proc/detach()
	if(!wearer)
		return
	var/mob/living/carbon/human/user = wearer
	STOP_PROCESSING(SSobj, src)
	UnregisterSignal(user, list(COMSIG_LIVING_STATUS_KNOCKDOWN, COMSIG_LIVING_STATUS_PARALYZE, COMSIG_MOVABLE_MOVED, MOB_GET_DO_AFTER_COEFFICIENT, COMSIG_LIVING_SET_LYING_ANGLE, COMSIG_ATOM_ATTACKBY, COMSIG_MOB_LOGIN))
	hide_hud(user)
	for(var/slot in modules)
		var/obj/item/power_armor_module/module = modules[slot]
		module.remove_armor()
	for(var/obj/item/part in list(src, helmet, backpack))
		REMOVE_TRAIT(part, TRAIT_NODROP, POWER_ARMOR_TRAIT)
	force_light_off()
	user.remove_movespeed_modifier(MOVESPEED_ID_POWER_ARMOR)
	user.clear_fullscreen("power_armor_emp", 0)
	user.clear_fullscreen("power_armor_sensors", 0)
	wearer = null
	hit_source = null
	drowning = FALSE

/obj/item/clothing/suit/power_armor/proc/try_exit(mob/living/carbon/human/user)
	if(user != wearer || user.do_actions)
		return FALSE
	to_chat(user, span_notice("You start unsealing [src]."))
	playsound(src, 'sound/mecha/mechmove03.ogg', 30, TRUE)
	if(!do_after(user, POWER_ARMOR_SEAL_TIME, NONE, user, BUSY_ICON_GENERIC))
		return FALSE
	if(user != wearer)
		return FALSE
	unseal(user)
	user.visible_message(span_notice("[user] climbs out of [src]."), span_notice("You climb out of [src]."))
	return TRUE

/// Takes the suit off `user` and leaves it on the floor, helmet and backpack inside.
/obj/item/clothing/suit/power_armor/proc/unseal(mob/living/carbon/human/user, deleting = FALSE)
	detach()
	if(QDELETED(user))
		return
	if(helmet && user.head == helmet)
		user.temporarilyRemoveItemFromInventory(helmet, TRUE)
	if(backpack && user.back == backpack)
		user.temporarilyRemoveItemFromInventory(backpack, TRUE)
	if(user.wear_suit == src)
		user.dropItemToGround(src, TRUE)
	if(!deleting)
		helmet?.forceMove(src)
		backpack?.forceMove(src)

/// Something took the suit off without going through unseal(): pull the parts back in.
/obj/item/clothing/suit/power_armor/dropped(mob/user)
	. = ..()
	if(wearer && wearer == user)
		var/mob/living/carbon/human/old_wearer = wearer
		detach()
		if(helmet && old_wearer.head == helmet)
			old_wearer.temporarilyRemoveItemFromInventory(helmet, TRUE)
		if(backpack && old_wearer.back == backpack)
			old_wearer.temporarilyRemoveItemFromInventory(backpack, TRUE)
		helmet?.forceMove(src)
		backpack?.forceMove(src)

/// Crowbarring a downed wearer out.
/obj/item/clothing/suit/power_armor/proc/on_wearer_attackby(datum/source, obj/item/I, mob/living/user, params)
	SIGNAL_HANDLER
	if(!iscrowbar(I) || user == wearer || user.a_intent != INTENT_HELP)
		return NONE
	INVOKE_ASYNC(src, PROC_REF(pry_open), user)
	return COMPONENT_NO_AFTERATTACK

/obj/item/clothing/suit/power_armor/proc/pry_open(mob/living/user)
	var/mob/living/carbon/human/target = wearer
	if(!target)
		return
	if(target.stat == CONSCIOUS && !target.restrained())
		to_chat(user, span_warning("[target] has to be down or restrained to pry [src] open."))
		return
	user.visible_message(span_warning("[user] starts prying [target] out of [src]."), span_notice("You start prying [target] out of [src]."))
	playsound(target, 'sound/items/crowbar.ogg', 40, TRUE)
	if(!do_after(user, POWER_ARMOR_PRY_TIME, NONE, target, BUSY_ICON_FRIENDLY))
		return
	if(wearer != target)
		return
	unseal(target)
	user.visible_message(span_warning("[user] pries [target] out of [src]."), span_notice("You pry [target] out of [src]."))

// Power.

/obj/item/clothing/suit/power_armor/proc/is_powered()
	return cell && cell.charge > 0

/obj/item/clothing/suit/power_armor/proc/is_emped()
	return world.time < emp_until

/obj/item/clothing/suit/power_armor/proc/use_power(amount)
	if(!cell || amount <= 0)
		return
	cell.use(min(amount, cell.charge))

/obj/item/clothing/suit/power_armor/process(seconds_per_tick)
	if(!wearer)
		return PROCESS_KILL
	var/obj/item/power_armor_module/torso = modules[POWER_ARMOR_TORSO]
	// A damaged torso leaks power.
	var/drain_mult = torso ? (2 - torso.integrity_fraction()) : 2
	use_power(idle_drain * drain_mult * seconds_per_tick)
	if(light_on)
		use_power(light_drain * seconds_per_tick)
	check_power_state()
	hud_doll?.refresh()
	process_module_effects(seconds_per_tick)
	check_drowning()
	check_alarms()

/obj/item/clothing/suit/power_armor/proc/check_power_state()
	var/powered = is_powered()
	if(powered == was_powered)
		return
	was_powered = powered
	if(wearer)
		if(powered)
			to_chat(wearer, span_notice("[src] hums back to life."))
			playsound(wearer, 'sound/mecha/powerup.ogg', 30, FALSE)
		else
			to_chat(wearer, span_danger("[src] loses power! The servos lock up and every step is a struggle."))
			playsound(wearer, 'sound/mecha/lowpower.ogg', 40, FALSE)
	if(!powered)
		force_light_off()
	update_effects()

/obj/item/clothing/suit/power_armor/proc/on_wearer_moved(datum/source, atom/old_loc, movement_dir, forced, list/old_locs)
	SIGNAL_HANDLER
	if(forced)
		return
	last_wearer_move = world.time
	use_power(step_drain)
	step_noise()
	check_footing(old_loc)

/obj/item/clothing/suit/power_armor/proc/on_lying_changed(datum/source, new_angle)
	SIGNAL_HANDLER
	if(new_angle)
		INVOKE_ASYNC(src, PROC_REF(check_drowning))
		INVOKE_ASYNC(src, PROC_REF(check_alarms))

// Maintenance.

/obj/item/clothing/suit/power_armor/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/cell))
		insert_cell(I, user)
		return TRUE
	if(wearer)
		return ..()
	if(isscrewdriver(I))
		panel_open = !panel_open
		playsound(src, 'sound/items/screwdriver.ogg', 25, TRUE)
		balloon_alert(user, panel_open ? "wiring panel opened" : "wiring panel closed")
		return TRUE
	if(panel_open && (iswirecutter(I) || ismultitool(I)))
		wires.interact(user)
		return TRUE
	if(iscrowbar(I))
		remove_module(user)
		return TRUE
	if(istype(I, /obj/item/power_armor_module))
		install_module(I, user)
		return TRUE
	if(istype(I, /obj/item/stack/nanopaste))
		nanopaste_repair(I, user)
		return TRUE
	if(istype(I, /obj/item/armor_module))
		INVOKE_ASYNC(src, PROC_REF(fit_attachment), I, user)
		return TRUE
	return ..()

/obj/item/clothing/suit/power_armor/attack_hand(mob/living/user)
	if(!wearer && panel_open && isturf(loc))
		wires.interact(user)
		return TRUE
	return ..()

/obj/item/clothing/suit/power_armor/AltClick(mob/user)
	if(!ishuman(user) || !user.Adjacent(src))
		return ..()
	if(wearer && wearer != user)
		return ..()
	// Held frame: the attachment menu (which also offers the cell). Worn or on the floor: the cell.
	if(!wearer && loc == user)
		INVOKE_ASYNC(src, PROC_REF(strip_attachments), user)
		return TRUE
	eject_cell(user)
	return TRUE

/obj/item/clothing/suit/power_armor/proc/insert_cell(obj/item/cell/new_cell, mob/user)
	if(wearer && wearer != user)
		return FALSE
	if(cell)
		balloon_alert(user, "already has a cell")
		return FALSE
	if(!user.transferItemToLoc(new_cell, src))
		return FALSE
	cell = new_cell
	playsound(src, 'sound/machines/click.ogg', 25, TRUE)
	to_chat(user, span_notice("You slot [new_cell] into [src]."))
	check_power_state()
	return TRUE

/obj/item/clothing/suit/power_armor/proc/install_module(obj/item/power_armor_module/module, mob/user)
	if(modules[module.slot])
		balloon_alert(user, "[module.slot] slot taken")
		return FALSE
	if(!do_after(user, 2 SECONDS, NONE, src, BUSY_ICON_BUILD))
		return FALSE
	if(modules[module.slot] || !user.transferItemToLoc(module, src))
		return FALSE
	modules[module.slot] = module
	playsound(src, 'sound/items/ratchet.ogg', 25, TRUE)
	to_chat(user, span_notice("You fit [module] to [src]."))
	return TRUE

/obj/item/clothing/suit/power_armor/proc/remove_module(mob/user)
	var/list/choices = list()
	for(var/slot in POWER_ARMOR_SLOTS)
		if(modules[slot])
			choices += slot
	if(!length(choices))
		balloon_alert(user, "no modules")
		return
	var/slot = length(choices) == 1 ? choices[1] : tgui_input_list(user, "Pull out which module?", name, choices)
	if(!slot || wearer || !modules[slot] || !user.Adjacent(src))
		return
	if(!do_after(user, 3 SECONDS, NONE, src, BUSY_ICON_BUILD))
		return
	var/obj/item/power_armor_module/module = modules[slot]
	if(wearer || !module || module.loc != src)
		return
	modules -= slot
	playsound(src, 'sound/items/crowbar.ogg', 25, TRUE)
	user.put_in_hands(module)
	to_chat(user, span_notice("You pry [module] off [src]."))

/// Which fitted module covers the body zone the user is aiming at, or the most damaged one.
/obj/item/clothing/suit/power_armor/proc/module_for_zone(zone)
	var/slot
	switch(zone)
		if(BODY_ZONE_HEAD, BODY_ZONE_PRECISE_EYES, BODY_ZONE_PRECISE_MOUTH)
			slot = POWER_ARMOR_HEAD
		if(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_PRECISE_L_HAND, BODY_ZONE_PRECISE_R_HAND)
			slot = POWER_ARMOR_ARMS
		if(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG, BODY_ZONE_PRECISE_L_FOOT, BODY_ZONE_PRECISE_R_FOOT)
			slot = POWER_ARMOR_LEGS
		else
			slot = POWER_ARMOR_TORSO
	var/obj/item/power_armor_module/module = modules[slot]
	if(module && module.integrity < module.max_integrity_pa)
		return module
	var/obj/item/power_armor_module/worst
	for(var/other_slot in modules)
		var/obj/item/power_armor_module/other = modules[other_slot]
		if(other.integrity >= other.max_integrity_pa)
			continue
		if(!worst || other.integrity_fraction() < worst.integrity_fraction())
			worst = other
	return worst

/obj/item/clothing/suit/power_armor/proc/nanopaste_repair(obj/item/stack/nanopaste/paste, mob/user)
	var/obj/item/power_armor_module/module = module_for_zone(user.zone_selected)
	if(!module)
		balloon_alert(user, "nothing to repair")
		return FALSE
	if(!do_after(user, 2 SECONDS, NONE, src, BUSY_ICON_FRIENDLY))
		return FALSE
	if(wearer || module.loc != src || !paste.use(1))
		return FALSE
	module.repair(module.max_integrity_pa * 0.3)
	user.visible_message(span_notice("[user] works nanopaste into [src]'s [module.slot] module."), span_notice("You work nanopaste into the [module.slot] module. It's at [round(module.integrity_fraction() * 100)]%."))
	return TRUE

/// The module that covers `limb`.
/obj/item/clothing/suit/power_armor/proc/module_for_limb(datum/limb/limb)
	for(var/slot in modules)
		var/obj/item/power_armor_module/module = modules[slot]
		if(module.covered_parts & limb.body_part)
			return module

/// Called by a module when it takes damage.
/obj/item/clothing/suit/power_armor/proc/on_module_damaged(obj/item/power_armor_module/module, was_damaged)
	if(!wearer)
		return
	if(module.is_broken())
		to_chat(wearer, span_userdanger("Your [module.slot] module is wrecked!"))
		playsound(wearer, 'sound/mecha/critdestr.ogg', 40, FALSE)
		update_effects()
	else if(module.is_damaged() && !was_damaged)
		to_chat(wearer, span_danger("Your [module.slot] module is badly damaged."))
		playsound(wearer, 'sound/mecha/internaldmgalarm.ogg', 30, FALSE)
		update_effects()
	else
		update_effects()

// The built-in helmet and backpack.

/obj/item/clothing/head/helmet/power_armor
	name = "power armor helmet"
	desc = "The sealed helmet of a power armor frame."
	icon = 'icons/obj/clothing/headwear/marine_helmets.dmi'
	worn_icon_list = list(
		slot_head_str = 'icons/mob/clothing/headwear/marine_helmets.dmi',
		slot_l_hand_str = 'icons/mob/inhands/items/items_left.dmi',
		slot_r_hand_str = 'icons/mob/inhands/items/items_right.dmi',
	)
	icon_state = "minigunner_helmet"
	// The head module carries the armor.
	soft_armor = list(MELEE = 0, BULLET = 0, LASER = 0, ENERGY = 0, BOMB = 0, BIO = 0, FIRE = 0, ACID = 0)
	inventory_flags = BLOCKSHARPOBJ
	inv_hide_flags = HIDEALLHAIR|HIDEEARS
	resistance_flags = UNACIDABLE
	anti_hug = 1
	// Jaeger helmet attachments. Fitted through the frame, since the helmet lives inside it.
	attachments_by_slot = list(
		ATTACHMENT_SLOT_VISOR,
		ATTACHMENT_SLOT_STORAGE,
		ATTACHMENT_SLOT_HEAD_MODULE,
		ATTACHMENT_SLOT_BADGE,
	)
	attachments_allowed = list(
		/obj/item/armor_module/module/tyr_head,
		/obj/item/armor_module/module/fire_proof_helmet,
		/obj/item/armor_module/module/hod_head,
		/obj/item/armor_module/module/mimir_environment_protection/mimir_helmet,
		/obj/item/armor_module/module/mimir_environment_protection/mimir_helmet/mark1,
		/obj/item/armor_module/module/welding,
		/obj/item/armor_module/module/welding/superior,
		/obj/item/armor_module/module/binoculars,
		/obj/item/armor_module/module/binoculars/artemis_mark_two,
		/obj/item/armor_module/module/artemis,
		/obj/item/armor_module/module/antenna,
		/obj/item/armor_module/module/night_vision,
		/obj/item/armor_module/storage/helmet,
		/obj/item/armor_module/armor/badge,
	)
	var/obj/item/clothing/suit/power_armor/frame

/obj/item/clothing/head/helmet/power_armor/Destroy()
	frame = null
	return ..()

/obj/item/clothing/head/helmet/power_armor/mob_can_equip(mob/user, slot, warning = TRUE, override_nodrop = FALSE, bitslot = FALSE)
	if(!frame?.sealing)
		return FALSE
	return ..()

/obj/item/storage/backpack/power_armor
	name = "power armor storage rack"
	desc = "The built-in storage rack on the back of a power armor frame. The frame's alarms watch what's in it."
	icon_state = "marinepack"
	worn_icon_state = "marinepack"
	storage_type = /datum/storage/backpack/power_armor
	resistance_flags = UNACIDABLE
	var/obj/item/clothing/suit/power_armor/frame

/obj/item/storage/backpack/power_armor/Destroy()
	frame = null
	return ..()

/obj/item/storage/backpack/power_armor/mob_can_equip(mob/user, slot, warning = TRUE, override_nodrop = FALSE, bitslot = FALSE)
	if(!frame?.sealing)
		return FALSE
	return ..()

/datum/storage/backpack/power_armor
	max_storage_space = 28

/obj/item/storage/backpack/power_armor/light
	storage_type = /datum/storage/backpack/power_armor/light

/datum/storage/backpack/power_armor/light
	max_storage_space = 24

/obj/item/storage/backpack/power_armor/heavy
	storage_type = /datum/storage/backpack/power_armor/heavy

/datum/storage/backpack/power_armor/heavy
	max_storage_space = 32
	max_w_class = WEIGHT_CLASS_BULKY
