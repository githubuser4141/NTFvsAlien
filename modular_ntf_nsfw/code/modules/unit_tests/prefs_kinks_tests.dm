// Focused unit tests for the ported ERP preference set and kink system.
//
// Like rivermist_port_tests.dm, these use manual Fail() checks because the
// module include list is processed after the base unit-test macros are
// undefined. They cover reference boolean preference defaults/categories,
// horny_mob_types family bitflags, kink metadata/defaults/roundtrip/
// sanitization, has_kink()/apply_character_kinks(), and the new mob helpers.

/datum/unit_test/ntf_erp_reference_boolean_preferences
	focus = FALSE

/datum/unit_test/ntf_erp_reference_boolean_preferences/Run()
	var/list/expected_preferences = list(
		// General.
		list(/datum/erp_preference/boolean/allow_gender_bender, FALSE, "General"),
		list(/datum/erp_preference/boolean/allow_horny_leeches, FALSE, "General"),
		list(/datum/erp_preference/boolean/allow_forced_lactation, TRUE, "General"),
		list(/datum/erp_preference/boolean/allow_fluid_potions, TRUE, "General"),
		list(/datum/erp_preference/boolean/allow_heat_cycles, TRUE, "General"),
		list(/datum/erp_preference/boolean/allow_belly_inflation, TRUE, "General"),
		list(/datum/erp_preference/boolean/always_show_nsfw_flavor, FALSE, "General"),
		list(/datum/erp_preference/boolean/allow_player_erp_when_disconnected, FALSE, "General"),
		list(/datum/erp_preference/boolean/allow_reach_under_armor, FALSE, "General"),
		list(/datum/erp_preference/boolean/panel_status_follows_examine, TRUE, "General"),
		list(/datum/erp_preference/boolean/auto_clench, FALSE, "General"),
		// Mobs.
		list(/datum/erp_preference/boolean/allow_mob_oviposition, TRUE, "Mobs"),
		list(/datum/erp_preference/boolean/allow_inside_hatching, TRUE, "Mobs"),
		list(/datum/erp_preference/boolean/allow_mob_breeding, FALSE, "Mobs"),
		list(/datum/erp_preference/boolean/nonmatching_horny_mobs_are_nonlethal, TRUE, "Mobs"),
		// Antagonists.
		list(/datum/erp_preference/boolean/lust_magic_targetable, TRUE, "Antagonists"),
		list(/datum/erp_preference/boolean/enthrallable, TRUE, "Antagonists"),
		list(/datum/erp_preference/boolean/antag_pregnancy, TRUE, "Antagonists"),
		list(/datum/erp_preference/boolean/fatal_drain_ok, FALSE, "Antagonists"),
		list(/datum/erp_preference/boolean/marked_by_gnolls, FALSE, "Antagonists"),
		list(/datum/erp_preference/boolean/marked_by_werewolves, FALSE, "Antagonists"),
		list(/datum/erp_preference/boolean/marked_by_succubi, FALSE, "Antagonists"),
	)

	var/list/known_types = get_erp_preference_types()
	for(var/list/expected in expected_preferences)
		var/pref_type = expected[1]
		var/expected_default = expected[2]
		var/expected_category = expected[3]
		if(!(pref_type in known_types))
			return Fail("[pref_type] was not discovered by get_erp_preference_types().")
		var/datum/erp_preference/boolean/pref = new pref_type()
		if(pref.get_default_value() != expected_default)
			return Fail("[pref_type] defaulted to [pref.get_default_value()] instead of [expected_default].")
		if(pref.category != expected_category)
			return Fail("[pref_type] was in category [pref.category] instead of [expected_category].")
		if(!length(pref.name) || !length(pref.description))
			return Fail("[pref_type] was missing its name or description.")

	if(!(/datum/erp_preference/bitflag/horny_mobs in known_types) || !(/datum/erp_preference/bitflag/horny_mob_types in known_types))
		return Fail("The horny mob bitflag preference types were not discovered.")

	var/datum/preferences/prefs = new
	var/list/ui_groups = prefs.get_erp_preferences_ui_data(null)
	if(length(ui_groups) < 3)
		return Fail("Expected at least General, Mobs and Antagonists ERP UI groups.")
	if(ui_groups[1]["category"] != "General" || ui_groups[2]["category"] != "Mobs" || ui_groups[3]["category"] != "Antagonists")
		return Fail("ERP UI groups were not ordered General, Mobs, Antagonists.")

	for(var/list/expected in expected_preferences)
		var/pref_type = expected[1]
		var/expected_category = expected[3]
		var/found = FALSE
		for(var/list/group in ui_groups)
			if(group["category"] != expected_category)
				continue
			for(var/list/entry in group["preferences"])
				if(entry["type"] != "[pref_type]")
					continue
				found = TRUE
				if(entry["category"] != expected_category)
					return Fail("[pref_type] UI entry had the wrong category.")
				break
			if(found)
				break
		if(!found)
			return Fail("[pref_type] was missing from the [expected_category] ERP UI group.")

/datum/unit_test/ntf_horny_mob_type_families
	focus = FALSE

/datum/unit_test/ntf_horny_mob_type_families/Run()
	// Reference families plus NTF's existing Aquatic family. The NTF layout
	// preserves BEASTS=1<<0 and AQUATIC=1<<1, then appends the reference
	// families at 1<<2..1<<16 (HORNY_MOB_TYPE_ALL = 0x1FFFF).
	var/list/expected_families = list(
		list("Humanoids", HORNY_MOB_TYPE_HUMANOIDS, 1 << 2, "Humanlike horny NPCs such as orcs, goblins, bums, and other humanoid hostiles may target you."),
		list("Spiders", HORNY_MOB_TYPE_SPIDERS, 1 << 3, "Horny spiders and mire spiders may target you."),
		list("Bog Bugs", HORNY_MOB_TYPE_BOG_BUGS, 1 << 4, "Horny bog bugs may target you."),
		list("Trolls", HORNY_MOB_TYPE_TROLLS, 1 << 5, "Horny trolls and bog trolls may target you."),
		list("Wild beasts", HORNY_MOB_TYPE_BEASTS, 1 << 0, "Horny wild beasts such as wolves, bears, boars, sharks and giant rats may target you."),
		list("Aquatic", HORNY_MOB_TYPE_AQUATIC, 1 << 1, "Horny aquatic creatures such as carp may target you."),
		list("Lamias", HORNY_MOB_TYPE_LAMIAS, 1 << 6, "Horny lamias may target you."),
		list("Minotaurs", HORNY_MOB_TYPE_MINOTAURS, 1 << 7, "Horny minotaurs may target you."),
		list("Lycans", HORNY_MOB_TYPE_LYCANS, 1 << 8, "Horny lycans may target you."),
		list("Lizards", HORNY_MOB_TYPE_LIZARDS, 1 << 9, "Horny lizards like gators may target you."),
		list("Undead", HORNY_MOB_TYPE_UNDEAD, 1 << 10, "Horny undead, restless spirits and draggers may target you."),
		list("Tentacles", HORNY_MOB_TYPE_TENTACLES, 1 << 11, "Horny tentacle creatures and kraken arms may target you."),
		list("Maneaters", HORNY_MOB_TYPE_MANEATERS, 1 << 12, "Maneaters and the plant tendrils living inside them may target you."),
		list("Elementals", HORNY_MOB_TYPE_ELEMENTALS, 1 << 13, "Earthen elementals, from crawlers to the great colossi, may target you."),
		list("Infernals", HORNY_MOB_TYPE_INFERNALS, 1 << 14, "Fiends, imps and infernal watchers may target you."),
		list("Fae", HORNY_MOB_TYPE_FAE, 1 << 15, "Dryads, sylphs, sprites and glimmerwings may target you."),
		list("Abyssal", HORNY_MOB_TYPE_ABYSSAL, 1 << 16, "Deep ones, dream fiends and the Duke of the Deep may target you."),
	)

	if(HORNY_MOB_TYPE_BEASTS != (1 << 0))
		return Fail("HORNY_MOB_TYPE_BEASTS no longer uses the preserved NTF bit 0.")
	if(HORNY_MOB_TYPE_AQUATIC != (1 << 1))
		return Fail("HORNY_MOB_TYPE_AQUATIC no longer uses the preserved NTF bit 1.")

	var/combined = NONE
	var/list/expected_by_label = list()
	for(var/list/expected in expected_families)
		var/label = expected[1]
		var/bit = expected[2]
		if(bit != expected[3])
			return Fail("Family [label] used bit [bit] instead of [expected[3]].")
		if(combined & bit)
			return Fail("Family [label] reused an earlier family bit.")
		combined |= bit
		expected_by_label[label] = expected
	if(combined != HORNY_MOB_TYPE_ALL)
		return Fail("HORNY_MOB_TYPE_ALL did not equal the OR of every family bit.")
	if(HORNY_MOB_TYPE_ALL != 0x1FFFF)
		return Fail("HORNY_MOB_TYPE_ALL was not the expected 17-bit mask 0x1FFFF (got [HORNY_MOB_TYPE_ALL]).")

	var/datum/erp_preference/bitflag/horny_mob_types/types_pref = new
	if(types_pref.default_value != HORNY_MOB_TYPE_ALL)
		return Fail("horny_mob_types did not default to HORNY_MOB_TYPE_ALL.")
	if(length(types_pref.flags) != length(expected_families))
		return Fail("horny_mob_types listed [length(types_pref.flags)] flags instead of [length(expected_families)].")
	for(var/list/expected in expected_families)
		var/label = expected[1]
		if(!(label in types_pref.flags))
			return Fail("horny_mob_types was missing the [label] flag.")
		if(types_pref.flags[label] != expected[2])
			return Fail("horny_mob_types flag [label] used the wrong bit.")
		if(types_pref.flag_descriptions[label] != expected[4])
			return Fail("horny_mob_types flag [label] did not match the reference description.")
	for(var/label in types_pref.flags)
		if(!(label in expected_by_label))
			return Fail("horny_mob_types had an unexpected flag [label].")

	var/datum/preferences/prefs = new
	prefs.set_erp_pref(types_pref.type, HORNY_MOB_TYPE_ALL | (1 << 20))
	if(types_pref.get_value(prefs) != HORNY_MOB_TYPE_ALL)
		return Fail("horny_mob_types did not strip out-of-range bits down to HORNY_MOB_TYPE_ALL.")
	var/legacy_pair = HORNY_MOB_TYPE_BEASTS | HORNY_MOB_TYPE_AQUATIC
	prefs.set_erp_pref(types_pref.type, legacy_pair)
	if(types_pref.get_value(prefs) != legacy_pair)
		return Fail("horny_mob_types could not store the existing BEASTS/AQUATIC combination.")
	var/reference_family_mask = HORNY_MOB_TYPE_ALL & ~(HORNY_MOB_TYPE_BEASTS | HORNY_MOB_TYPE_AQUATIC)
	prefs.set_erp_pref(types_pref.type, reference_family_mask)
	if(types_pref.get_value(prefs) != reference_family_mask)
		return Fail("horny_mob_types did not accept the 16 reference family bits without the NTF Aquatic bit (got [types_pref.get_value(prefs)]).")
	if(types_pref.get_value(prefs) & HORNY_MOB_TYPE_AQUATIC)
		return Fail("The 16 reference family mask unexpectedly included the NTF Aquatic bit.")

	// UI payload exposes all 17 flag rows with labels, descriptions and bits.
	var/list/ui_groups = prefs.get_erp_preferences_ui_data(null)
	var/list/types_entry
	for(var/list/group in ui_groups)
		for(var/list/entry in group["preferences"])
			if(entry["type"] == "[types_pref.type]")
				types_entry = entry
				break
		if(types_entry)
			break
	if(!islist(types_entry))
		return Fail("horny_mob_types was missing from the ERP UI data.")
	var/list/ui_flags = types_entry["flags"]
	if(!islist(ui_flags) || length(ui_flags) != length(expected_families))
		return Fail("horny_mob_types UI data did not expose all [length(expected_families)] family flags.")
	for(var/list/flag in ui_flags)
		if(!length(flag["name"]) || !length(flag["description"]) || !isnum(flag["bit"]) || !isnum(flag["enabled"]))
			return Fail("A horny_mob_types UI flag entry was malformed.")

	if(HORNY_MOBS_TAG_MALES != (1 << 0) || HORNY_MOBS_TAG_FEMALES != (1 << 1))
		return Fail("The horny mob gender tag bits changed.")
	var/datum/erp_preference/bitflag/horny_mobs/mobs_pref = new
	if(mobs_pref.default_value != NONE)
		return Fail("horny_mobs default was not NONE.")

/datum/unit_test/ntf_kink_metadata_and_ui
	focus = FALSE

/datum/unit_test/ntf_kink_metadata_and_ui/Run()
	if(!islist(GLOB.available_kinks))
		return Fail("GLOB.available_kinks was not initialized.")
	var/list/expected_kinks = list(
		list("Bondage", "Domination", 3),
		list("Domination", "Domination", 3),
		list("Gentle Touch", "General", 1),
		list("Onomatopoeia", "General", 3),
		list("Praise", "General", 1),
		list("Public Risk", "Fetish", 4),
		list("Roleplay", "Roleplay", 2),
		list("Rough Play", "Domination", 4),
		list("Sensory Play", "Fetish", 3),
		list("Submission", "Submission", 3),
		list("Teasing", "General", 2),
		list("Visual Effects", "General", 3),
	)
	if(length(GLOB.available_kinks) != length(expected_kinks))
		return Fail("GLOB.available_kinks had [length(GLOB.available_kinks)] entries instead of [length(expected_kinks)].")
	for(var/list/expected in expected_kinks)
		var/kink_name = expected[1]
		var/datum/kink/kink = GLOB.available_kinks[kink_name]
		if(!istype(kink))
			return Fail("Missing kink datum for [kink_name].")
		if(kink.category != expected[2])
			return Fail("Kink [kink_name] had category [kink.category] instead of [expected[2]].")
		if(kink.intensity != expected[3])
			return Fail("Kink [kink_name] had metadata intensity [kink.intensity] instead of [expected[3]].")
		if(!length(kink.description))
			return Fail("Kink [kink_name] had no description.")

	// Every reference KINK_* name constant resolves, including the four whose
	// spelling differs from the kink's display name.
	var/list/expected_constants = list(
		list(KINK_BONDAGE, "Bondage"),
		list(KINK_DOMINATION, "Domination"),
		list(KINK_GENTLE, "Gentle Touch"),
		list(KINK_ONOMATOPOEIA, "Onomatopoeia"),
		list(KINK_PRAISE, "Praise"),
		list(KINK_PUBLIC_RISK, "Public Risk"),
		list(KINK_ROLEPLAY, "Roleplay"),
		list(KINK_ROUGH, "Rough Play"),
		list(KINK_SENSUAL_PLAY, "Sensory Play"),
		list(KINK_SUBMISSIVE, "Submission"),
		list(KINK_TEASING, "Teasing"),
		list(KINK_VISUAL_EFFECTS, "Visual Effects"),
	)
	for(var/list/expected in expected_constants)
		var/resolved = resolve_kink_name(expected[1])
		if(resolved != expected[2])
			return Fail("Kink constant [expected[1]] resolved to [resolved] instead of [expected[2]].")
	if(!isnull(resolve_kink_name("Definitely Not A Kink")))
		return Fail("resolve_kink_name() accepted an unknown kink.")
	if(!isnull(resolve_kink_name(null)))
		return Fail("resolve_kink_name() accepted a null kink name.")

	var/datum/preferences/prefs = new
	var/list/default_data = prefs.get_default_kink_preference_data()
	if(default_data["enabled"] != FALSE || default_data["intensity"] != 1 || default_data["notes"] != "")
		return Fail("Default kink preference data was not disabled / intensity 1 / no notes.")
	var/list/kink_prefs = prefs.ensure_kink_preferences()
	if(!islist(kink_prefs) || length(kink_prefs) != length(expected_kinks))
		return Fail("ensure_kink_preferences() did not create all [length(expected_kinks)] kink entries.")
	for(var/list/expected in expected_kinks)
		var/list/kink_data = kink_prefs[expected[1]]
		if(!islist(kink_data))
			return Fail("ensure_kink_preferences() did not create an entry for [expected[1]].")
		if(kink_data["enabled"] != FALSE || kink_data["intensity"] != 1 || kink_data["notes"] != "")
			return Fail("Kink [expected[1]] did not start with default preference data.")

	var/list/kink_categories = prefs.get_kink_preferences_ui_data()
	var/list/expected_categories = list(
		list("General", 5),
		list("Domination", 3),
		list("Submission", 1),
		list("Roleplay", 1),
		list("Fetish", 2),
	)
	if(length(kink_categories) != length(expected_categories))
		return Fail("Kink UI data had [length(kink_categories)] categories instead of [length(expected_categories)].")
	for(var/index in 1 to length(expected_categories))
		var/list/expected = expected_categories[index]
		var/list/category = kink_categories[index]
		if(category["name"] != expected[1])
			return Fail("Kink UI category [index] had the wrong name.")
		var/list/kinks = category["kinks"]
		if(!islist(kinks) || length(kinks) != expected[2])
			return Fail("Kink UI category [expected[1]] had the wrong number of kinks.")
		for(var/list/kink_entry in kinks)
			if(!length(kink_entry["name"]) || !length(kink_entry["description"]) || kink_entry["enabled"] != FALSE || kink_entry["intensity"] != 1 || kink_entry["notes"] != "")
				return Fail("A kink UI entry in [expected[1]] was malformed.")

	var/list/sex_ui = prefs.sex_preferences_ui_data(null)
	if(!islist(sex_ui["kinkCategories"]))
		return Fail("sex_preferences_ui_data() did not expose kinkCategories.")
	if(!islist(sex_ui["erpGroups"]) || !length(sex_ui["erpGroups"]))
		return Fail("sex_preferences_ui_data() no longer exposes erpGroups.")

/datum/unit_test/ntf_kink_preferences_and_mob_helpers
	focus = FALSE

/datum/unit_test/ntf_kink_preferences_and_mob_helpers/Run()
	var/datum/preferences/prefs = new
	prefs.ensure_kink_preferences()
	if(!prefs.set_kink_preference(KINK_BONDAGE, TRUE, 4, "slowly"))
		return Fail("set_kink_preference() rejected Bondage.")
	var/list/kink_prefs = prefs.erp_preferences["kinks"]
	var/list/bondage = kink_prefs[KINK_BONDAGE]
	if(!islist(bondage) || bondage["enabled"] != TRUE || bondage["intensity"] != 4 || bondage["notes"] != "slowly")
		return Fail("set_kink_preference() did not roundtrip enabled/intensity/notes.")

	if(!prefs.set_kink_preference(KINK_BONDAGE, null, 2, null))
		return Fail("set_kink_preference() rejected an intensity-only update.")
	bondage = kink_prefs[KINK_BONDAGE]
	if(bondage["enabled"] != TRUE || bondage["intensity"] != 2 || bondage["notes"] != "slowly")
		return Fail("An intensity-only update did not keep the other kink fields.")

	if(!prefs.set_kink_preference(KINK_BONDAGE, null, "loud", null))
		return Fail("set_kink_preference() errored on an invalid intensity string.")
	bondage = kink_prefs[KINK_BONDAGE]
	if(bondage["intensity"] != 2)
		return Fail("An invalid intensity string changed the stored level.")

	prefs.set_kink_preference(KINK_BONDAGE, null, 99, null)
	if(kink_prefs[KINK_BONDAGE]["intensity"] != 5)
		return Fail("Intensity 99 did not clamp to 5.")
	prefs.set_kink_preference(KINK_BONDAGE, null, 0, null)
	if(kink_prefs[KINK_BONDAGE]["intensity"] != 1)
		return Fail("Intensity 0 did not clamp to 1.")

	if(!prefs.set_kink_preference(KINK_ROUGH, TRUE, 3, "alias note"))
		return Fail("set_kink_preference() rejected the KINK_ROUGH alias.")
	if(!islist(prefs.erp_preferences["kinks"]["Rough Play"]))
		return Fail("KINK_ROUGH did not store under the canonical 'Rough Play' kink.")
	if(prefs.erp_preferences["kinks"]["Rough"])
		return Fail("KINK_ROUGH left an alias key in kink storage.")
	var/list/rough_play = prefs.erp_preferences["kinks"]["Rough Play"]
	if(rough_play["enabled"] != TRUE || rough_play["intensity"] != 3 || rough_play["notes"] != "alias note")
		return Fail("The KINK_ROUGH alias update did not roundtrip.")

	if(prefs.set_kink_preference("Definitely Not A Kink", TRUE, 3, "x"))
		return Fail("set_kink_preference() accepted an unknown kink.")

	prefs.set_kink_preference(KINK_BONDAGE, null, null, "<b>slow</b>")
	var/current_notes = prefs.erp_preferences["kinks"][KINK_BONDAGE]["notes"]
	if(current_notes != "bslow/b")
		return Fail("Kink notes did not have angle brackets stripped (got '[current_notes]').")
	prefs.set_kink_preference(KINK_BONDAGE, null, null, "  padded  ")
	current_notes = prefs.erp_preferences["kinks"][KINK_BONDAGE]["notes"]
	if(current_notes != "padded")
		return Fail("Kink notes were not trimmed (got '[current_notes]').")
	var/long_notes = ""
	for(var/note_char in 1 to 300)
		long_notes += "a"
	prefs.set_kink_preference(KINK_BONDAGE, null, null, long_notes)
	current_notes = prefs.erp_preferences["kinks"][KINK_BONDAGE]["notes"]
	if(length(current_notes) > KINK_NOTES_MAX_LENGTH)
		return Fail("Kink notes were not limited to KINK_NOTES_MAX_LENGTH (got [length(current_notes)]).")
	if(length(current_notes) < 250)
		return Fail("Long kink notes were truncated too aggressively (got [length(current_notes)]).")

	// Malformed stored kinks must sanitize cleanly while scalar ERP prefs survive.
	var/datum/preferences/sanitize_prefs = new
	sanitize_prefs.erp_preferences = list("kinks" = list(
		"Bondage" = list("enabled" = "1", "intensity" = 99, "notes" = "<i>hi</i>"),
		"Rough" = list("enabled" = 1, "intensity" = 0, "notes" = "alias"),
		"Praise" = list("enabled" = list(1), "intensity" = "loud", "notes" = 42),
		"Not A Real Kink" = list("enabled" = TRUE, "intensity" = 5, "notes" = "junk"),
	))
	sanitize_prefs.set_erp_pref(/datum/erp_preference/boolean/allow_gender_bender, TRUE)
	if(!islist(sanitize_prefs.erp_preferences["kinks"]))
		return Fail("set_erp_pref() dropped kink storage.")
	sanitize_prefs.sanitize_erp_preferences()

	var/list/cleaned_kinks = sanitize_prefs.erp_preferences["kinks"]
	if(!islist(cleaned_kinks) || length(cleaned_kinks) != 12)
		return Fail("sanitize_erp_preferences() did not normalize all 12 kink entries.")
	var/list/cleaned_bondage = cleaned_kinks["Bondage"]
	if(!islist(cleaned_bondage) || cleaned_bondage["enabled"] != TRUE || cleaned_bondage["intensity"] != 5 || cleaned_bondage["notes"] != "ihi/i")
		return Fail("Malformed Bondage data did not sanitize correctly.")
	if(cleaned_kinks["Rough"])
		return Fail("Sanitization kept the 'Rough' alias key instead of migrating it.")
	var/list/cleaned_rough = cleaned_kinks["Rough Play"]
	if(!islist(cleaned_rough) || cleaned_rough["enabled"] != TRUE || cleaned_rough["intensity"] != 1 || cleaned_rough["notes"] != "alias")
		return Fail("Rough alias data did not migrate and sanitize to Rough Play.")
	if(cleaned_kinks["Not A Real Kink"])
		return Fail("Sanitization kept an unknown kink.")
	var/list/cleaned_praise = cleaned_kinks["Praise"]
	if(!islist(cleaned_praise) || cleaned_praise["enabled"] != FALSE || cleaned_praise["intensity"] != 1 || cleaned_praise["notes"] != "")
		return Fail("Malformed Praise data did not fall back to defaults.")
	if(sanitize_prefs.erp_preferences["/datum/erp_preference/boolean/allow_gender_bender"] != TRUE)
		return Fail("Sanitizing kinks disturbed stored scalar ERP preferences.")
	sanitize_prefs.ensure_erp_preferences()
	if(!islist(sanitize_prefs.erp_preferences["kinks"]))
		return Fail("ensure_erp_preferences() dropped kink storage.")

	// has_kink()/get_kink_* on a cached mob body.
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	if(human.has_kink(KINK_BONDAGE))
		return Fail("An uncached human reported a kink as enabled.")
	if(!human.allows_lust_magic())
		return Fail("An uncached human did not get the reference TRUE default for allows_lust_magic().")
	if(!human.cache_erp_preferences_from_prefs(sanitize_prefs))
		return Fail("cache_erp_preferences_from_prefs() refused preferences with kinks.")
	if(!human.has_kink(KINK_BONDAGE))
		return Fail("has_kink() did not see the cached Bondage kink.")
	if(!human.has_kink(KINK_ROUGH))
		return Fail("has_kink() did not resolve the KINK_ROUGH alias to Rough Play.")
	if(human.has_kink(KINK_TEASING))
		return Fail("has_kink() reported a disabled kink as enabled.")
	if(human.has_kink("Definitely Not A Kink"))
		return Fail("has_kink() accepted an unknown kink.")
	if(human.get_kink_intensity(KINK_BONDAGE) != 5)
		return Fail("get_kink_intensity() did not read the sanitized Bondage intensity.")
	if(human.get_kink_notes(KINK_ROUGH) != "alias")
		return Fail("get_kink_notes() did not read the sanitized Rough Play notes.")

	// apply_character_kinks() caches the prefs and exposes enabled kinks.
	var/datum/preferences/apply_prefs = new
	apply_prefs.set_kink_preference(KINK_PRAISE, TRUE, 4, "good")
	var/mob/living/carbon/human/applied = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	if(!apply_prefs.apply_character_kinks(applied))
		return Fail("apply_character_kinks() returned FALSE for a living human.")
	if(!applied.has_kink(KINK_PRAISE))
		return Fail("apply_character_kinks() did not expose the enabled Praise kink.")
	if(applied.get_kink_intensity(KINK_PRAISE) != 4 || applied.get_kink_notes(KINK_PRAISE) != "good")
		return Fail("apply_character_kinks() did not cache kink intensity/notes.")
	if(applied.has_kink(KINK_BONDAGE))
		return Fail("apply_character_kinks() exposed a kink that was not enabled.")

	// Reference-parity mob helpers: defaults without cache, then flipped values.
	var/mob/living/carbon/human/npc = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	if(npc.allows_gender_bender())
		return Fail("allows_gender_bender() defaulted TRUE without preferences.")
	if(!npc.allows_fluid_potions() || !npc.allows_heat_cycles())
		return Fail("allow_fluid_potions/allow_heat_cycles did not use their TRUE defaults.")
	if(npc.allows_belly_inflation())
		return Fail("allows_belly_inflation() should use the safe FALSE cached default when uncached.")
	if(npc.always_shows_nsfw_flavor())
		return Fail("always_shows_nsfw_flavor() defaulted TRUE.")
	if(!npc.panel_status_follows_examine())
		return Fail("panel_status_follows_examine() defaulted FALSE.")
	if(!npc.allows_lust_magic() || !npc.can_be_enthralled() || !npc.allows_antag_pregnancy())
		return Fail("lust magic / enthrall / antag pregnancy defaults were not TRUE.")
	if(npc.allows_fatal_drain())
		return Fail("allows_fatal_drain() defaulted TRUE.")
	if(npc.is_marked_by_gnolls() || npc.is_marked_by_werewolves() || npc.is_marked_by_succubi())
		return Fail("mark prefs defaulted TRUE.")

	var/datum/preferences/helper_prefs = new
	helper_prefs.set_erp_pref(/datum/erp_preference/boolean/allow_gender_bender, TRUE)
	helper_prefs.set_erp_pref(/datum/erp_preference/boolean/allow_fluid_potions, FALSE)
	helper_prefs.set_erp_pref(/datum/erp_preference/boolean/allow_heat_cycles, FALSE)
	helper_prefs.set_erp_pref(/datum/erp_preference/boolean/allow_belly_inflation, TRUE)
	helper_prefs.set_erp_pref(/datum/erp_preference/boolean/always_show_nsfw_flavor, TRUE)
	helper_prefs.set_erp_pref(/datum/erp_preference/boolean/panel_status_follows_examine, FALSE)
	helper_prefs.set_erp_pref(/datum/erp_preference/boolean/lust_magic_targetable, FALSE)
	helper_prefs.set_erp_pref(/datum/erp_preference/boolean/enthrallable, FALSE)
	helper_prefs.set_erp_pref(/datum/erp_preference/boolean/antag_pregnancy, FALSE)
	helper_prefs.set_erp_pref(/datum/erp_preference/boolean/fatal_drain_ok, TRUE)
	helper_prefs.set_erp_pref(/datum/erp_preference/boolean/marked_by_gnolls, TRUE)
	helper_prefs.set_erp_pref(/datum/erp_preference/boolean/marked_by_werewolves, TRUE)
	helper_prefs.set_erp_pref(/datum/erp_preference/boolean/marked_by_succubi, TRUE)
	var/mob/living/carbon/human/helper_human = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	helper_human.cache_erp_preferences_from_prefs(helper_prefs)
	if(!helper_human.allows_gender_bender())
		return Fail("allows_gender_bender() did not read the cached TRUE value.")
	if(helper_human.allows_fluid_potions() || helper_human.allows_heat_cycles())
		return Fail("fluid potions / heat cycles helpers did not read cached FALSE values.")
	if(!helper_human.allows_belly_inflation() || !helper_human.get_cached_allow_belly_inflation())
		return Fail("allows_belly_inflation() did not read the cached TRUE value.")
	if(!helper_human.always_shows_nsfw_flavor())
		return Fail("always_shows_nsfw_flavor() did not read the cached TRUE value.")
	if(helper_human.panel_status_follows_examine())
		return Fail("panel_status_follows_examine() did not read the cached FALSE value.")
	if(helper_human.allows_lust_magic() || helper_human.can_be_enthralled() || helper_human.allows_antag_pregnancy())
		return Fail("lust magic / enthrall / antag pregnancy helpers did not read cached FALSE values.")
	if(!helper_human.allows_fatal_drain())
		return Fail("allows_fatal_drain() did not read the cached TRUE value.")
	if(!helper_human.is_marked_by_gnolls() || !helper_human.is_marked_by_werewolves() || !helper_human.is_marked_by_succubi())
		return Fail("mark helpers did not read cached TRUE values.")
