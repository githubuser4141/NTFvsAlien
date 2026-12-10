// Power armor unit tests. Only compiled into unit test builds.
#if defined(UNIT_TESTS)

#ifndef TEST_ASSERT
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]", __FILE__, __LINE__) }
#endif
#ifndef TEST_ASSERT_EQUAL
#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)
#endif

/// A human with a HUD, as a player's mob has.
/datum/unit_test/proc/allocate_power_armor_wearer(atom/location)
	var/mob/living/carbon/human/wearer = location ? allocate(/mob/living/carbon/human, location) : allocate(/mob/living/carbon/human)
	if(!wearer.hud_used)
		wearer.hud_used = new /datum/hud(wearer)
	wearer.equip_to_slot_or_del(new /obj/item/clothing/under/marine, SLOT_W_UNIFORM)
	return wearer

/// Every variant spawns complete and can be climbed into and out of.
/datum/unit_test/power_armor_seal

/datum/unit_test/power_armor_seal/Run()
	for(var/suit_type in list(/obj/item/clothing/suit/power_armor/light, /obj/item/clothing/suit/power_armor/medium, /obj/item/clothing/suit/power_armor/heavy))
		var/mob/living/carbon/human/wearer = allocate_power_armor_wearer()
		var/obj/item/clothing/suit/power_armor/suit = allocate(suit_type, get_turf(wearer))
		TEST_ASSERT(suit.cell, "[suit_type] spawned without a cell")
		for(var/slot in POWER_ARMOR_SLOTS)
			TEST_ASSERT(suit.modules[slot], "[suit_type] spawned without its [slot] module")
		TEST_ASSERT_EQUAL(suit.enter_blocker(wearer), null, "[suit_type] refused a bare wearer")
		// It can't be put on like ordinary armor.
		TEST_ASSERT(!wearer.equip_to_slot_if_possible(suit, SLOT_WEAR_SUIT, TRUE, FALSE, FALSE), "[suit_type] was equipped like a normal suit")

		var/datum/limb/chest = wearer.get_limb(BODY_ZONE_CHEST)
		var/bare_armor = chest.soft_armor.getRating(BULLET)
		TEST_ASSERT(suit.seal(wearer), "[suit_type] failed to seal")
		TEST_ASSERT_EQUAL(wearer.wear_suit, suit, "[suit_type] isn't in the suit slot")
		TEST_ASSERT_EQUAL(wearer.head, suit.helmet, "[suit_type] helmet isn't on the head")
		TEST_ASSERT_EQUAL(wearer.back, suit.backpack, "[suit_type] backpack isn't on the back")
		TEST_ASSERT(HAS_TRAIT(suit, TRAIT_NODROP) && HAS_TRAIT(suit.helmet, TRAIT_NODROP) && HAS_TRAIT(suit.backpack, TRAIT_NODROP), "[suit_type] parts can be taken off")
		TEST_ASSERT(chest.soft_armor.getRating(BULLET) > bare_armor, "[suit_type] gave the chest no armor")
		TEST_ASSERT_EQUAL(wearer.get_power_armor(), suit, "get_power_armor() doesn't find [suit_type]")
		TEST_ASSERT(suit.hud_doll, "[suit_type] gave the wearer no integrity doll")
		TEST_ASSERT(findtext(suit.hud_doll.maptext, "PWR"), "[suit_type] doll doesn't show power")
		var/list/doll_states = icon_states(suit.hud_doll.icon)
		TEST_ASSERT(("frame" in doll_states) && ("legs" in doll_states), "Doll icon states unreadable: [english_list(doll_states)]")
		TEST_ASSERT(!QDELETED(suit.hud_doll), "[suit_type] doll got deleted")
		TEST_ASSERT_EQUAL(suit.hud_doll.hud, wearer.hud_used, "[suit_type] doll isn't owned by the wearer's HUD")
		TEST_ASSERT(suit.hud_doll in wearer.hud_used.infodisplay, "[suit_type] doll isn't in the HUD's info display, so a HUD rebuild would drop it")
		var/atom/movable/screen/power_armor_doll/doll = suit.hud_doll
		var/obj/item/power_armor_module/legs = suit.modules[POWER_ARMOR_LEGS]
		legs.take_integrity_damage(legs.max_integrity_pa * 0.6)
		TEST_ASSERT_EQUAL(suit.hud_doll.integrity_color(legs.integrity_fraction()), "#ff8800", "[suit_type] doll shows 40% legs wrong")
		legs.repair(legs.max_integrity_pa)

		suit.unseal(wearer)
		TEST_ASSERT_EQUAL(wearer.wear_suit, null, "[suit_type] still worn after unsealing")
		TEST_ASSERT_EQUAL(wearer.head, null, "[suit_type] helmet still worn after unsealing")
		TEST_ASSERT_EQUAL(wearer.back, null, "[suit_type] backpack still worn after unsealing")
		TEST_ASSERT_EQUAL(suit.loc, get_turf(wearer), "[suit_type] didn't land on the floor")
		TEST_ASSERT_EQUAL(suit.helmet.loc, suit, "[suit_type] helmet didn't go back in the frame")
		TEST_ASSERT_EQUAL(suit.backpack.loc, suit, "[suit_type] backpack didn't go back in the frame")
		TEST_ASSERT(!HAS_TRAIT(suit, TRAIT_NODROP), "[suit_type] still locked after unsealing")
		TEST_ASSERT_EQUAL(suit.hud_doll, null, "[suit_type] left its doll behind")
		TEST_ASSERT(!(doll in wearer.hud_used.infodisplay), "[suit_type] left its doll in the HUD")
		TEST_ASSERT_EQUAL(chest.soft_armor.getRating(BULLET), bare_armor, "[suit_type] left its armor on the chest")

	// Occupied slots and missing modules block it.
	var/mob/living/carbon/human/packed = allocate_power_armor_wearer()
	var/obj/item/clothing/suit/power_armor/medium/suit = allocate(/obj/item/clothing/suit/power_armor/medium, get_turf(packed))
	var/obj/item/storage/backpack/marine/pack = allocate(/obj/item/storage/backpack/marine)
	packed.equip_to_slot_if_possible(pack, SLOT_BACK, TRUE, FALSE, FALSE)
	TEST_ASSERT(suit.enter_blocker(packed), "Climbed in over a backpack")
	packed.temporarilyRemoveItemFromInventory(pack)
	var/obj/item/power_armor_module/arms = suit.modules[POWER_ARMOR_ARMS]
	suit.modules -= POWER_ARMOR_ARMS
	TEST_ASSERT(suit.enter_blocker(packed), "Climbed in with no arm module")
	suit.modules[POWER_ARMOR_ARMS] = arms

/// Rifle-grade hits are soaked by the plating and wear the module; big hits get through.
/datum/unit_test/power_armor_damage

/datum/unit_test/power_armor_damage/Run()
	var/mob/living/carbon/human/wearer = allocate_power_armor_wearer()
	var/obj/item/clothing/suit/power_armor/medium/suit = allocate(/obj/item/clothing/suit/power_armor/medium, get_turf(wearer))
	suit.seal(wearer)
	var/obj/item/power_armor_module/torso = suit.modules[POWER_ARMOR_TORSO]
	var/obj/item/power_armor_module/legs = suit.modules[POWER_ARMOR_LEGS]

	wearer.apply_damage(25, BRUTE, BODY_ZONE_CHEST, BULLET, penetration = 5)
	TEST_ASSERT_EQUAL(wearer.getBruteLoss(), 0, "A rifle-grade hit leaked through PA-2 plating")
	TEST_ASSERT(torso.integrity < torso.max_integrity_pa, "The soaked hit didn't wear the torso module")
	TEST_ASSERT_EQUAL(legs.integrity, legs.max_integrity_pa, "A chest hit wore the leg module")

	// Already-armored damage (as projectiles pass it) still meets the threshold.
	suit.pending_armor_type = BULLET
	wearer.apply_damage(8, BRUTE, BODY_ZONE_L_LEG)
	suit.pending_armor_type = null
	TEST_ASSERT_EQUAL(wearer.getBruteLoss(), 0, "A small pre-armored hit leaked through")
	TEST_ASSERT(legs.integrity < legs.max_integrity_pa, "The leg hit didn't wear the leg module")

	wearer.apply_damage(150, BRUTE, BODY_ZONE_CHEST, BULLET)
	TEST_ASSERT(wearer.getBruteLoss() > 0, "A huge hit didn't get through")

	// Wrecked modules protect far less, and the limb armor follows.
	torso.repair(torso.max_integrity_pa)
	var/datum/limb/chest = wearer.get_limb(BODY_ZONE_CHEST)
	var/armor_before = chest.soft_armor.getRating(BULLET)
	torso.take_integrity_damage(torso.max_integrity_pa)
	TEST_ASSERT(torso.is_broken(), "Torso module didn't break")
	TEST_ASSERT(chest.soft_armor.getRating(BULLET) < armor_before, "Breaking the torso module left the chest armor as it was")
	TEST_ASSERT_EQUAL(torso.get_threshold(BULLET), 0, "A wrecked module still soaks damage")

	// Repairs bring it back.
	torso.repair(torso.max_integrity_pa)
	TEST_ASSERT_EQUAL(chest.soft_armor.getRating(BULLET), armor_before, "Repaired torso didn't restore the chest armor")

	// Nanopaste and module targeting pick the damaged module.
	legs.take_integrity_damage(50)
	TEST_ASSERT_EQUAL(suit.module_for_zone(BODY_ZONE_HEAD), legs, "Nanopaste would go to an undamaged module")
	TEST_ASSERT_EQUAL(suit.module_for_zone(BODY_ZONE_R_LEG), legs, "Nanopaste missed the aimed module")

/// Knockdowns: never from the front, sometimes from behind, always with no power or after an EMP.
/datum/unit_test/power_armor_knockdown

/datum/unit_test/power_armor_knockdown/Run()
	var/mob/living/carbon/human/wearer = allocate_power_armor_wearer()
	var/obj/item/clothing/suit/power_armor/medium/suit = allocate(/obj/item/clothing/suit/power_armor/medium, get_turf(wearer))
	suit.seal(wearer)
	wearer.setDir(NORTH)

	suit.record_hit(null, "melee", NORTH)
	wearer.Knockdown(2 SECONDS)
	TEST_ASSERT(!wearer.IsKnockdown(), "Knocked down from the front")
	suit.record_hit(null, "melee", NORTH)
	wearer.Paralyze(2 SECONDS)
	TEST_ASSERT(!wearer.IsParalyzed(), "Paralyzed from the front")

	suit.back_knockdown_chance = 100
	suit.record_hit(null, "melee", SOUTH)
	wearer.Knockdown(2 SECONDS)
	TEST_ASSERT(wearer.IsKnockdown(), "A sure knockdown from behind didn't land")
	TEST_ASSERT(wearer.AmountKnockdown() > 2 SECONDS, "Knockdown in power armor wasn't longer than usual")
	wearer.SetKnockdown(0)

	suit.back_knockdown_chance = 0
	suit.record_hit(null, "melee", SOUTH)
	wearer.Knockdown(2 SECONDS)
	TEST_ASSERT(!wearer.IsKnockdown(), "A knockdown from behind landed at 0% chance")
	TEST_ASSERT_EQUAL(suit.facing_side(EAST), POWER_ARMOR_FROM_SIDE, "East isn't the side of a north-facing wearer")

	// EMP: stability control is gone, the wearer drops what they hold.
	var/obj/item/tool/wrench/held = allocate(/obj/item/tool/wrench)
	wearer.put_in_active_hand(held)
	suit.emp_act(EMP_HEAVY)
	TEST_ASSERT(suit.is_emped(), "EMP didn't affect the suit")
	TEST_ASSERT(held.loc != wearer, "EMP didn't make the wearer drop their item")
	TEST_ASSERT(suit.get_action_slowdown() > 0, "EMP didn't slow the wearer's actions")
	suit.record_hit(null, "melee", NORTH)
	wearer.Knockdown(2 SECONDS)
	TEST_ASSERT(wearer.IsKnockdown(), "Knockdown from the front was resisted during an EMP")
	wearer.SetKnockdown(0)
	suit.end_emp()
	suit.emp_until = 0

	// No power, no gyros.
	var/obj/item/cell/cell = suit.cell
	cell.charge = 0
	suit.check_power_state()
	suit.record_hit(null, "melee", NORTH)
	wearer.Knockdown(2 SECONDS)
	TEST_ASSERT(wearer.IsKnockdown(), "Knockdown from the front was resisted with no power")

/// Pulling works, aggressive grabs don't.
/datum/unit_test/power_armor_grab

/datum/unit_test/power_armor_grab/Run()
	var/mob/living/carbon/human/wearer = allocate_power_armor_wearer()
	var/mob/living/carbon/human/grabber = allocate_power_armor_wearer()
	var/obj/item/clothing/suit/power_armor/medium/suit = allocate(/obj/item/clothing/suit/power_armor/medium, get_turf(wearer))
	suit.seal(wearer)
	usr = grabber // start_pulling() wants a usr, as from a click.
	grabber.start_pulling(wearer)
	TEST_ASSERT_EQUAL(grabber.pulling, wearer, "Couldn't pull someone in power armor")
	grabber.setGrabState(GRAB_AGGRESSIVE)
	TEST_ASSERT_EQUAL(grabber.grab_state, GRAB_PASSIVE, "Got an aggressive grab on power armor")
	grabber.advance_grab_state()
	TEST_ASSERT_EQUAL(grabber.grab_state, GRAB_PASSIVE, "Tightened a grab on power armor")
	grabber.stop_pulling()

/// Alarms speak up about the backpack, and cutting a wire silences one.
/datum/unit_test/power_armor_alarms

/datum/unit_test/power_armor_alarms/Run()
	var/mob/living/carbon/human/wearer = allocate_power_armor_wearer()
	var/obj/item/clothing/suit/power_armor/medium/suit = allocate(/obj/item/clothing/suit/power_armor/medium, get_turf(wearer))
	suit.seal(wearer)

	suit.check_alarms()
	TEST_ASSERT(findtext(suit.last_alarm, "Storage rack empty"), "Empty backpack didn't sound the alarm (got [suit.last_alarm])")

	// Some ammo but no meds: the medical alarm.
	suit.alarm_cooldowns = list()
	suit.last_alarm = null
	for(var/i in 1 to 3)
		var/obj/item/ammo_magazine/magazine = allocate(/obj/item/ammo_magazine/rifle)
		magazine.forceMove(suit.backpack)
	var/list/stock = suit.count_backpack_stock()
	TEST_ASSERT_EQUAL(stock["ammo"], 3, "Backpack ammo miscounted")
	suit.check_alarms()
	TEST_ASSERT(findtext(suit.last_alarm, "medical"), "No medical alarm with no meds (got [suit.last_alarm])")

	// Cut the medical wire: silence.
	suit.wires.cut(WIRE_PA_MEDS)
	suit.alarm_cooldowns = list()
	suit.last_alarm = null
	suit.check_alarms()
	TEST_ASSERT_EQUAL(suit.last_alarm, null, "Alarm sounded with its wire cut")

	// Lying down.
	wearer.set_lying_angle(90)
	suit.alarm_cooldowns = list()
	suit.check_alarms()
	TEST_ASSERT(findtext(suit.last_alarm, "Wearer down"), "No alarm for a wearer lying down (got [suit.last_alarm])")
	wearer.set_lying_angle(0)

	// No power, no alarms.
	suit.cell.charge = 0
	suit.check_power_state()
	suit.alarm_cooldowns = list()
	suit.last_alarm = null
	suit.check_alarms()
	TEST_ASSERT_EQUAL(suit.last_alarm, null, "Unpowered suit sounded an alarm")

/// Damaged legs trip on stairs, clutter and water; face down in water, the wearer can't breathe.
/datum/unit_test/power_armor_terrain

/datum/unit_test/power_armor_terrain/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/east = get_step(start, EAST)
	var/turf/far_east = get_step(east, EAST)
	var/mob/living/carbon/human/wearer = allocate_power_armor_wearer(start)
	var/obj/item/clothing/suit/power_armor/medium/suit = allocate(/obj/item/clothing/suit/power_armor/medium, start)
	suit.seal(wearer)
	var/obj/item/power_armor_module/legs = suit.modules[POWER_ARMOR_LEGS]

	// Healthy legs never trip.
	TEST_ASSERT_EQUAL(suit.footing_risk(), 0, "Healthy legs have a trip risk")
	var/obj/structure/stairs/stairs = allocate(/obj/structure/stairs, east)
	wearer.Move(east, EAST)
	TEST_ASSERT(!wearer.IsKnockdown(), "Healthy legs tripped on the stairs")
	wearer.forceMove(start)

	// Wrecked legs and a huge multiplier: a sure trip on the stairs, even with stability control.
	legs.take_integrity_damage(legs.max_integrity_pa)
	TEST_ASSERT(suit.trip_chance("stairs") > suit.trip_chance("clutter"), "Stairs aren't the riskiest footing")
	suit.trip_multiplier = 100
	wearer.setDir(EAST)
	wearer.Move(east, EAST)
	TEST_ASSERT_EQUAL(suit.last_trip_cause, "stairs", "Wrecked legs didn't trip on the stairs")
	TEST_ASSERT(wearer.IsKnockdown(), "Tripping on the stairs didn't knock the wearer down")
	wearer.SetKnockdown(0)
	wearer.set_lying_angle(0)
	qdel(stairs)

	// Clutter: a medium item trips, a small one doesn't.
	wearer.forceMove(start)
	suit.last_trip_cause = null
	allocate(/obj/item/tool/screwdriver, east)
	wearer.Move(east, EAST)
	TEST_ASSERT_EQUAL(suit.last_trip_cause, null, "Tripped over a small item")
	wearer.forceMove(start)
	var/obj/item/clutter = allocate(/obj/item/storage/backpack/marine, east)
	wearer.Move(east, EAST)
	TEST_ASSERT_EQUAL(suit.last_trip_cause, "clutter", "Didn't trip over a backpack on the floor")
	wearer.SetKnockdown(0)
	wearer.set_lying_angle(0)
	qdel(clutter)

	// Water: trips, and face down in it there's no air.
	var/original_type = far_east.type
	var/original_baseturfs = islist(far_east.baseturfs) ? far_east.baseturfs.Copy() : far_east.baseturfs
	far_east.ChangeTurf(/turf/open/liquid/water)
	wearer.forceMove(east)
	wearer.losebreath = 0
	wearer.Move(far_east, EAST)
	TEST_ASSERT_EQUAL(suit.last_trip_cause, "water", "Didn't trip in the water")
	suit.check_drowning()
	TEST_ASSERT(suit.drowning, "Face down in water isn't drowning")
	TEST_ASSERT(wearer.losebreath > 0, "Face down in water can still breathe")
	wearer.SetKnockdown(0)
	wearer.set_lying_angle(0)
	suit.check_drowning()
	TEST_ASSERT(!suit.drowning, "Standing up in the water still counts as drowning")
	wearer.forceMove(start)
	far_east.ChangeTurf(original_type, original_baseturfs)

/// The shoulder lamp, and jaeger attachments fitted through the frame to the frame or the helmet.
/datum/unit_test/power_armor_modular

/datum/unit_test/power_armor_modular/Run()
	var/mob/living/carbon/human/wearer = allocate_power_armor_wearer()
	var/obj/item/clothing/suit/power_armor/medium/suit = allocate(/obj/item/clothing/suit/power_armor/medium, get_turf(wearer))
	TEST_ASSERT(suit.GetComponent(/datum/component/attachment_handler), "The frame has no attachment handler")
	TEST_ASSERT(suit.helmet.GetComponent(/datum/component/attachment_handler), "The helmet has no attachment handler")

	// Fitting: a suit module goes on the frame, a helmet module on the helmet, plates nowhere.
	var/obj/item/armor_module/module/valkyrie_autodoc/autodoc = allocate(/obj/item/armor_module/module/valkyrie_autodoc)
	wearer.put_in_active_hand(autodoc)
	TEST_ASSERT(suit.fit_attachment(autodoc, wearer), "Couldn't fit an autodoc to the frame")
	TEST_ASSERT_EQUAL(suit.attachments_by_slot[ATTACHMENT_SLOT_MODULE], autodoc, "The autodoc isn't in the frame's module slot")
	TEST_ASSERT(suit.GetComponent(/datum/component/suit_autodoc), "The fitted autodoc did nothing")
	var/obj/item/armor_module/module/night_vision/goggles = allocate(/obj/item/armor_module/module/night_vision)
	wearer.put_in_active_hand(goggles)
	TEST_ASSERT(suit.fit_attachment(goggles, wearer), "Couldn't fit night vision through the frame")
	TEST_ASSERT_EQUAL(suit.helmet.attachments_by_slot[ATTACHMENT_SLOT_HEAD_MODULE], goggles, "Night vision didn't go on the helmet")
	var/obj/item/armor_module/armor/chest/marine/plate = allocate(/obj/item/armor_module/armor/chest/marine)
	var/bullet_before = suit.soft_armor.getRating(BULLET)
	wearer.put_in_active_hand(plate)
	TEST_ASSERT(suit.fit_attachment(plate, wearer), "Couldn't fit a jaeger chest plate")
	TEST_ASSERT_EQUAL(suit.attachments_by_slot[ATTACHMENT_SLOT_CHESTPLATE], plate, "The plate isn't in the chest plate slot")
	TEST_ASSERT(suit.soft_armor.getRating(BULLET) > bullet_before, "The plate added no armor to the frame")
	var/obj/item/armor_module/armor/chest/marine/second_plate = allocate(/obj/item/armor_module/armor/chest/marine/assault)
	wearer.put_in_active_hand(second_plate)
	TEST_ASSERT(!suit.fit_attachment(second_plate, wearer), "A second chest plate went on over the first")
	TEST_ASSERT_EQUAL(second_plate.loc, wearer, "The refused plate left the user's hand")
	wearer.temporarilyRemoveItemFromInventory(second_plate)
	TEST_ASSERT_EQUAL(length(suit.get_removable_attachments()), 3, "The removal menu doesn't list the frame and helmet attachments")

	// Sealed: attachments ride along. Light toggles with power only.
	var/datum/limb/leg = wearer.get_limb(BODY_ZONE_L_LEG)
	var/leg_bullet_bare = leg.soft_armor.getRating(BULLET)
	suit.seal(wearer)
	TEST_ASSERT_EQUAL(wearer.head, suit.helmet, "Helmet with an attachment didn't seal")
	var/obj/item/power_armor_module/legs_module = suit.modules[POWER_ARMOR_LEGS]
	TEST_ASSERT(leg.soft_armor.getRating(BULLET) > leg_bullet_bare + legs_module.applied_soft.getRating(BULLET), "The chest plate's armor didn't reach the limbs (it covers the whole suit, as on jaeger armor)")
	TEST_ASSERT(!suit.light_on, "Lamp started on")
	var/datum/action/item_action/toggle/suit_toggle/light/power_armor/lamp_button = locate() in suit.actions
	TEST_ASSERT(lamp_button?.owner == wearer, "The wearer didn't get the lamp button")
	TEST_ASSERT_EQUAL(lamp_button.name, "Toggle shoulder lamp", "The lamp button has the wrong name")
	suit.toggle_light(wearer)
	TEST_ASSERT(suit.light_on, "Lamp didn't turn on")
	suit.force_light_off()
	TEST_ASSERT(!suit.light_on, "Lamp didn't turn off")
	suit.cell.charge = 0
	suit.check_power_state()
	suit.toggle_light(wearer)
	TEST_ASSERT(!suit.light_on, "Lamp turned on with no power")
	TEST_ASSERT_EQUAL(suit.turn_light(wearer, TRUE), NO_LIGHT_STATE_CHANGE, "turn_light() lit an unpowered lamp")
	suit.cell.charge = suit.cell.maxcharge
	suit.check_power_state()
	sleep(1.1 SECONDS) // turn_light() cooldown.
	suit.toggle_light(wearer)
	TEST_ASSERT(suit.light_on, "Lamp didn't come back on with power")
	suit.emp_act(EMP_LIGHT)
	TEST_ASSERT(!suit.light_on, "Lamp survived an EMP")
	suit.end_emp()
	suit.emp_until = 0

	// Taking it off: removal through the handler hands the attachment back.
	suit.unseal(wearer)
	TEST_ASSERT(!suit.light_on, "Lamp stayed on after unsealing")
	var/list/choices = suit.get_removable_attachments()
	for(var/key in choices)
		var/list/entry = choices[key]
		var/datum/component/attachment_handler/handler = entry[1]
		handler.finish_detach(entry[2], entry[3], wearer)
	TEST_ASSERT_EQUAL(suit.attachments_by_slot[ATTACHMENT_SLOT_MODULE], null, "The autodoc didn't come off")
	TEST_ASSERT_EQUAL(suit.soft_armor.getRating(BULLET), bullet_before, "Removing the plate left its armor on the frame")
	TEST_ASSERT_EQUAL(suit.helmet.attachments_by_slot[ATTACHMENT_SLOT_HEAD_MODULE], null, "Night vision didn't come off")
	TEST_ASSERT(!suit.GetComponent(/datum/component/suit_autodoc), "Removing the autodoc left its effect")

/**
 * Nothing in a power armor holds on to a reference after deletion: suits deleted unworn, deleted while
 * worn, and with their wearer deleted while sealed in. Slow (waits on the garbage collector), so it
 * only runs in a focused build; create_and_destroy covers the full run.
 */
/datum/unit_test/power_armor_gc

/datum/unit_test/power_armor_gc/Run()
	if(!POWER_ARMOR_FOCUS)
		return
	var/turf/spawn_at = run_loc_floor_bottom_left
	for(var/suit_type in list(/obj/item/clothing/suit/power_armor/light, /obj/item/clothing/suit/power_armor/medium, /obj/item/clothing/suit/power_armor/heavy))
		// Unworn.
		qdel(new suit_type(spawn_at))
		// Deleted while worn, after an EMP (so a timer is pending).
		var/mob/living/carbon/human/wearer = new(spawn_at)
		wearer.equip_to_slot_or_del(new /obj/item/clothing/under/marine, SLOT_W_UNIFORM)
		var/obj/item/clothing/suit/power_armor/suit = new suit_type(spawn_at)
		var/datum/component/attachment_handler/suit_handler = suit.GetComponent(/datum/component/attachment_handler)
		suit_handler.handle_attachment(new /obj/item/armor_module/module/valkyrie_autodoc(spawn_at), null, TRUE)
		suit_handler.handle_attachment(new /obj/item/armor_module/storage/medical(spawn_at), null, TRUE)
		var/datum/component/attachment_handler/helmet_handler = suit.helmet.GetComponent(/datum/component/attachment_handler)
		helmet_handler.handle_attachment(new /obj/item/armor_module/module/night_vision(spawn_at), null, TRUE)
		// Don't keep them in locals: this proc sleeps while waiting on the collector, and a sleeping
		// proc's locals count as references.
		suit_handler = null
		helmet_handler = null
		suit.seal(wearer)
		suit.toggle_light(wearer)
		suit.emp_act(EMP_HEAVY)
		qdel(suit)
		qdel(wearer)
		// Wearer deleted while sealed in, then the suit.
		wearer = new(spawn_at)
		wearer.equip_to_slot_or_del(new /obj/item/clothing/under/marine, SLOT_W_UNIFORM)
		suit = new suit_type(spawn_at)
		suit.seal(wearer)
		qdel(wearer)
		qdel(suit)
		// Sealed, unsealed, then deleted.
		wearer = new(spawn_at)
		wearer.equip_to_slot_or_del(new /obj/item/clothing/under/marine, SLOT_W_UNIFORM)
		suit = new suit_type(spawn_at)
		suit.seal(wearer)
		suit.unseal(wearer)
		qdel(suit)
		qdel(wearer)
		wearer = null
		suit = null

	// Wait for the garbage collector to get through everything deleted so far.
	SSgarbage.collection_timeout[GC_QUEUE_CHECK] = 10 SECONDS
	var/start_time = world.time
	sleep(2 SECONDS + SSgarbage.collection_timeout[GC_QUEUE_FILTER] + SSgarbage.collection_timeout[GC_QUEUE_CHECK])
	for(var/attempt in 1 to 30)
		var/oldest = INFINITY
		for(var/index in 1 to GC_QUEUE_HARDDELETE)
			var/list/queue = SSgarbage.queues[index]
			if(length(queue))
				var/list/packet = queue[1]
				oldest = min(oldest, packet[GC_QUEUE_ITEM_GCD_DESTROYED])
		if(oldest > start_time && !length(SSgarbage.queues[GC_QUEUE_HARDDELETE]))
			break
		SSgarbage.next_fire = 1
		sleep(5 SECONDS)

	var/checked = 0
	for(var/path in SSgarbage.items)
		if(!findtext("[path]", "power_armor"))
			continue
		var/datum/qdel_item/item = SSgarbage.items[path]
		checked += item.qdels
		if(item.failures)
			Fail("[item.name] hard deleted [item.failures] times out of [item.qdels]")
	TEST_ASSERT(checked >= 12, "Only [checked] power armor deletions were tracked")
	log_test("power_armor_gc: [checked] power armor objects deleted cleanly")

/**
 * Runs every power armor test. NTF's test runner runs only the first focused test it finds, so
 * building with -DPOWER_ARMOR_TEST_FOCUS focuses this one, which runs the rest.
 */
/datum/unit_test/power_armor_all
	priority = TEST_DEL_WORLD
#ifdef POWER_ARMOR_TEST_FOCUS
	focus = TRUE
#endif

/datum/unit_test/power_armor_all/Run()
	if(!focus)
		return
	var/passed = 0
	var/failed = 0
	for(var/test_type in subtypesof(/datum/unit_test) - type)
		if(!findtext("[test_type]", "/datum/unit_test/power_armor_"))
			continue
		var/datum/unit_test/test = new test_type
		GLOB.current_test = test
		test.Run()
		GLOB.current_test = src
		var/list/entry = list("[test.succeeded ? "PASS" : "FAIL"]: [test_type]")
		for(var/i in 1 to LAZYLEN(test.fail_reasons))
			entry += "\tREASON #[i]: [test.fail_reasons[i]]"
			Fail("[test_type]: [test.fail_reasons[i]]")
		log_test(entry.Join("\n"))
		if(test.succeeded)
			passed++
		else
			failed++
		qdel(test)
	log_test("POWER ARMOR TESTS: [passed] passed, [failed] failed.")

#endif
