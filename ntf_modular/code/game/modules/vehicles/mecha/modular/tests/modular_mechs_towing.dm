// Only compiled into unit test builds.
#if defined(UNIT_TESTS)

/*
 * Towing winch: hooking on, winching a load in, hauling it in tow mode, being held back, the
 * exosuit being dragged instead, and the line snapping.
 */

/// A powered exosuit of `type` with a towing winch on its back, standing at `where` facing east.
/datum/unit_test/proc/allocate_towing_mech(type, turf/where)
	var/obj/vehicle/sealed/mecha/modular/mech = allocate(type, where)
	var/obj/item/mecha_parts/mecha_equipment/existing = mech.hardpoints[HARDPOINT_BACK]
	if(!istype(existing, /obj/item/mecha_parts/mecha_equipment/towing_winch))
		existing?.detach(where)
		qdel(existing)
		var/obj/item/mecha_parts/mecha_equipment/towing_winch/winch = new(where)
		mech.install_system(winch, HARDPOINT_BACK)
	mech.power = MECH_POWER_ON
	mech.setDir(EAST)
	return mech

/// Runs the winch's reel once, now, whatever its cooldown.
/proc/modular_mech_test_reel(obj/item/mecha_parts/mecha_equipment/towing_winch/winch)
	COOLDOWN_RESET(winch, reel_cooldown)
	winch.process(0.2)

/datum/unit_test/modular_mech_towing

/datum/unit_test/modular_mech_towing/Run()
	var/turf/corner = run_loc_floor_bottom_left
	var/obj/vehicle/sealed/mecha/modular/premade/combat/mech = allocate_towing_mech(/obj/vehicle/sealed/mecha/modular/premade/combat, corner)
	var/obj/item/mecha_parts/mecha_equipment/towing_winch/winch = mech.hardpoints[HARDPOINT_BACK]
	TEST_ASSERT(istype(winch), "The winch didn't mount on the back")

	// Things that can't be hooked.
	TEST_ASSERT_NULL(winch.get_hook_target(mech), "The exosuit can hook itself")
	var/obj/effect/landmark/marker = allocate(/obj/effect/landmark, corner)
	TEST_ASSERT_NULL(winch.get_hook_target(marker), "An effect can be hooked")

	// Hooking a crate three tiles away pays out three tiles of line, drawn as a chain.
	var/obj/structure/closet/crate/crate = allocate(/obj/structure/closet/crate, locate(corner.x + 3, corner.y, corner.z))
	TEST_ASSERT_EQUAL(winch.get_hook_target(crate), crate, "A crate can't be hooked")
	winch.hook(crate)
	TEST_ASSERT_EQUAL(winch.hooked, crate, "The hook didn't catch the crate")
	TEST_ASSERT_EQUAL(winch.line_length, 3, "The line isn't as long as the throw")
	TEST_ASSERT(winch.towline, "There's no towline drawn")

	// Tow mode: the line just holds. Nothing moves however long it's left.
	modular_mech_test_reel(winch)
	TEST_ASSERT_EQUAL(winch.line_length, 3, "The line shortened in tow mode")
	TEST_ASSERT_EQUAL(crate.x, corner.x + 3, "The crate moved in tow mode with a slack line")

	// Winch mode: each reel takes in a tile, and the crate (lighter than the exosuit) comes along.
	winch.set_mode(MECH_TOW_MODE_WINCH)
	modular_mech_test_reel(winch)
	TEST_ASSERT_EQUAL(winch.line_length, 2, "The winch didn't reel in")
	TEST_ASSERT_EQUAL(crate.x, corner.x + 2, "The winch didn't pull the crate in")
	TEST_ASSERT_EQUAL(mech.x, corner.x, "The exosuit moved instead of the crate")
	modular_mech_test_reel(winch)
	modular_mech_test_reel(winch)
	TEST_ASSERT_EQUAL(winch.line_length, 1, "The line went shorter than a tile")
	TEST_ASSERT_EQUAL(crate.x, corner.x + 1, "The crate wasn't reeled right up")
	TEST_ASSERT(winch.last_tension > 0, "The line never went taut")

	// Tow mode, walking away: the crate is hauled along behind.
	winch.set_mode(MECH_TOW_MODE_TOW)
	mech.forceMove(locate(corner.x + 2, corner.y + 1, corner.z))
	winch.release(silent = TRUE)
	crate.forceMove(locate(corner.x + 3, corner.y + 1, corner.z))
	winch.hook(crate)
	TEST_ASSERT_EQUAL(winch.line_length, 1, "Hooked from next to it, the line isn't one tile")
	var/turf/back = locate(corner.x + 1, corner.y + 1, corner.z)
	TEST_ASSERT(mech.Move(back, WEST), "The exosuit couldn't step away with the crate in tow")
	TEST_ASSERT_EQUAL(mech.loc, back, "The exosuit didn't step away")
	TEST_ASSERT_EQUAL(crate.x, corner.x + 2, "The crate wasn't hauled along behind")

	// Something bolted down: the exosuit can't haul it, and can't step away.
	crate.anchored = TRUE
	var/turf/further = locate(corner.x, corner.y + 1, corner.z)
	mech.Move(further, WEST)
	TEST_ASSERT_EQUAL(mech.loc, back, "The exosuit walked away from a bolted-down load on a short line")
	TEST_ASSERT_EQUAL(winch.hooked, crate, "Straining against a bolted-down load snapped the line")
	crate.anchored = FALSE

	// A hooked person can't just walk off: the line holds them back.
	winch.release(silent = TRUE)
	var/mob/living/carbon/human/victim = allocate_pilot(locate(corner.x + 2, corner.y + 1, corner.z))
	winch.hook(victim)
	var/turf/away = locate(corner.x + 3, corner.y + 1, corner.z)
	victim.Move(away, EAST)
	TEST_ASSERT_EQUAL(victim.x, corner.x + 2, "A hooked person walked off with the line")
	// Releasing leaves them free.
	winch.release(silent = TRUE)
	TEST_ASSERT_NULL(winch.hooked, "Releasing didn't let go")
	TEST_ASSERT_NULL(winch.towline, "The towline is still drawn after letting go")

	// A load that's deleted lets the line go.
	winch.hook(crate)
	qdel(crate)
	TEST_ASSERT_NULL(winch.hooked, "The hook stayed on a deleted crate")

/// The other end won't give, so the winch drags the exosuit itself; braced legs keep it upright.
/// Heavy enough at both ends, the line snaps.
/datum/unit_test/modular_mech_towing_heavy

/datum/unit_test/modular_mech_towing_heavy/Run()
	var/turf/corner = run_loc_floor_bottom_left
	// Quadlegs: braced. Hooked onto something bolted down, the winch drags the exosuit over to it.
	var/obj/vehicle/sealed/mecha/modular/premade/pod/pod = allocate_towing_mech(/obj/vehicle/sealed/mecha/modular/premade/pod, corner)
	var/obj/item/mecha_parts/mecha_equipment/towing_winch/winch = pod.hardpoints[HARDPOINT_BACK]
	TEST_ASSERT(pod.is_braced_for_towing(), "Quadlegs aren't braced for towing")
	var/obj/structure/closet/crate/anchor = allocate(/obj/structure/closet/crate, locate(corner.x + 3, corner.y, corner.z))
	anchor.anchored = TRUE
	winch.hook(anchor)
	winch.set_mode(MECH_TOW_MODE_WINCH)
	modular_mech_test_reel(winch)
	TEST_ASSERT_EQUAL(pod.x, corner.x + 1, "The winch didn't drag the exosuit towards a bolted-down anchor")
	TEST_ASSERT_EQUAL(anchor.x, corner.x + 3, "A bolted-down anchor moved")
	TEST_ASSERT(!pod.flipped, "Braced quadlegs fell over being dragged")
	TEST_ASSERT_EQUAL(pod.dir, EAST, "Being dragged turned the exosuit round")
	winch.release(silent = TRUE)

	// Ordinary legs aren't braced.
	var/obj/vehicle/sealed/mecha/modular/premade/combat/walker = allocate(/obj/vehicle/sealed/mecha/modular/premade/combat)
	TEST_ASSERT(!walker.is_braced_for_towing(), "Ordinary legs count as braced for towing")

	// Tracks under a heavy chassis: more footing than the line can take. Hooked onto something
	// bolted down, the winch pulls until the line snaps.
	var/obj/vehicle/sealed/mecha/modular/premade/heavy_weapons/heavy = allocate_towing_mech(/obj/vehicle/sealed/mecha/modular/premade/heavy_weapons, locate(corner.x, corner.y + 2, corner.z))
	var/obj/item/mecha_parts/mecha_equipment/towing_winch/heavy_winch = heavy.hardpoints[HARDPOINT_BACK]
	TEST_ASSERT(heavy.get_tow_footing() > MECH_TOW_LINE_STRENGTH, "A tracked heavy exosuit's footing ([heavy.get_tow_footing()]) isn't past the line's strength")
	var/obj/structure/closet/crate/bolted = allocate(/obj/structure/closet/crate, locate(corner.x + 3, corner.y + 2, corner.z))
	bolted.anchored = TRUE
	heavy_winch.hook(bolted)
	heavy_winch.set_mode(MECH_TOW_MODE_WINCH)
	modular_mech_test_reel(heavy_winch)
	TEST_ASSERT_NULL(heavy_winch.hooked, "The line didn't snap between a heavy exosuit and something bolted down")
	TEST_ASSERT_NULL(heavy_winch.towline, "A snapped line is still drawn")
	TEST_ASSERT_EQUAL(heavy.x, corner.x, "The heavy exosuit was dragged instead of the line snapping")

	// Loads: small things are light, crates heavier, bolted-down things immovable.
	var/obj/item/tool/wrench/wrench = allocate(/obj/item/tool/wrench)
	var/obj/structure/closet/crate/loose = allocate(/obj/structure/closet/crate)
	TEST_ASSERT(get_tow_load(wrench) < get_tow_load(loose), "A wrench drags as hard as a crate")
	loose.anchored = TRUE
	TEST_ASSERT_EQUAL(get_tow_load(loose), INFINITY, "A bolted-down crate can be dragged")

#endif
