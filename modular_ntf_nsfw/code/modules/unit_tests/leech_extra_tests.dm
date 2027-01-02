// Checks for the reference leech subtypes added with the deeper leech pass:
// wild spawner replacement and the silent accursed leech.

/datum/unit_test/ntf_leech_extra_subtypes
	focus = FALSE

/datum/unit_test/ntf_leech_extra_subtypes/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/obj/item/natural/worms/leech/propaganda/accursed = new(test_turf)
	if(accursed.name != "accursed leech")
		return Fail("Accursed leech did not keep its reference name (got '[accursed.name]').")
	if(accursed.blood_sucking != 0 || accursed.toxin_healing != 0)
		return Fail("Accursed leech should not suck blood or heal toxins.")

	// A wild spawner replaces itself with a rolled leech on the turf.
	var/turf/wild_turf = get_step(test_turf, NORTH)
	var/obj/item/natural/worms/leech/wild/spawner = new(wild_turf)
	var/obj/item/natural/worms/leech/spawned = locate() in wild_turf
	if(!spawned)
		return Fail("Wild leech spawner did not leave a leech behind.")
	if(spawned == spawner)
		return Fail("Wild leech spawner did not replace itself.")
	if(!istype(spawned, /obj/item/natural/worms/leech))
		return Fail("Wild leech spawner left an unexpected type behind.")
