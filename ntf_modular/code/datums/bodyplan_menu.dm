GLOBAL_LIST_INIT(possible_protrusion_sprites, list(
	"Default" = null,
	"Human" = "human",
	"Ridged" = "locked",
	"Flared" = "flared",
	"Barbed Ridge" = "barbedlock",
	"Tapered" = "tapered",
	"Tendril" = "tendril",
	"Short Taper" = "hemi",
	"Ridged Taper" = "hemilock",
	"Plain" = "plain",
))

GLOBAL_LIST_INIT(possible_protrusion_sprite_names, list(
	null = "Default",
	"human" = "Human",
	"locked" = "Ridged",
	"flared" = "Flared",
	"barbedlock" = "Barbed Ridge",
	"tapered" = "Tapered",
	"tendril" = "Tendril",
	"hemi" = "Short Taper",
	"hemilock" = "Ridged Taper",
	"plain" = "Plain",
))

/proc/protrusion_style_supports_storage(protrusion_style)
	return protrusion_style && protrusion_style != "human"

GLOBAL_LIST_INIT(possible_posterior_sprites, list(
	"None" = null,
	"Pair" = "pair",
))

GLOBAL_LIST_INIT(possible_posterior_sprite_names, list(
	null = "None",
	"pair" = "Pair",
))

GLOBAL_LIST_INIT(possible_mammary_sprites, list(
	"None" = null,
	"Pair" = "pair",
	"Quad" = "quad",
	"Sixfold" = "sixfold",
))

GLOBAL_LIST_INIT(possible_mammary_sprite_names, list(
	null = "None",
	"pair" = "Pair",
	"quad" = "Quad",
	"sixfold" = "Sixfold",
))

GLOBAL_LIST_INIT(possible_canal_sprites, list(
	"Default" = null,
	"Human" = "human",
	"Open" = "open",
	"Tendril" = "tendril",
	"Toothed" = "toothed",
	"Hairy" = "hairy",
	"Extra Fluffy" = "extrafluffy",
	"Fluffy" = "fluffy",
	"Spade" = "spade",
	"Vent" = "cloacalvent",
	"Centaur" = "centaur",
))

GLOBAL_LIST_INIT(possible_canal_sprite_names, list(
	null = "Default",
	"human" = "Human",
	"open" = "Open",
	"tendril" = "Tendril",
	"toothed" = "Toothed",
	"hairy" = "Hairy",
	"extrafluffy" = "Extra Fluffy",
	"fluffy" = "Fluffy",
	"spade" = "Spade",
	"cloacalvent" = "Vent",
	"centaur" = "Centaur",
))

GLOBAL_LIST_INIT(possible_abdomen_sprites, list(
	"None" = null,
	"Abdomen" = "pair",
))

GLOBAL_LIST_INIT(possible_abdomen_sprite_names, list(
	null = "None",
	"pair" = "Abdomen",
))

GLOBAL_LIST_INIT(possible_gonad_sprites, list(
	"None" = null,
	"Pair" = "pair",
	"Internal" = "internal",
	"Covered Pair" = "sheath",
))

GLOBAL_LIST_INIT(possible_gonad_sprite_names, list(
	null = "None",
	"pair" = "Pair",
	"internal" = "Internal",
	"sheath" = "Covered Pair",
))

GLOBAL_LIST_INIT(possible_protrusion_storage, list(
	"None" = null,
	"Cover" = PROTRUSION_STORAGE_COVER,
	"Slit" = PROTRUSION_STORAGE_SLIT,
))

GLOBAL_LIST_INIT(possible_protrusion_storage_names, list(
	null = "None",
	PROTRUSION_STORAGE_COVER = "Cover",
	PROTRUSION_STORAGE_SLIT = "Slit",
))

GLOBAL_LIST_INIT(possible_protrusion_states, list(
	"Stored" = PROTRUSION_STATE_STORED,
	"Relaxed" = PROTRUSION_STATE_FLACCID,
	"Raised" = PROTRUSION_STATE_ERECT,
))

GLOBAL_LIST_INIT(possible_protrusion_state_names, list(
	PROTRUSION_STATE_STORED = "Stored",
	PROTRUSION_STATE_FLACCID = "Relaxed",
	PROTRUSION_STATE_PARTIAL = "Partial",
	PROTRUSION_STATE_ERECT = "Raised",
))

GLOBAL_LIST_INIT(mammary_size_to_number, list(
	"Flat" = 0,
	"A" = 1,
	"B" = 2,
	"C" = 3,
	"D" = 4,
	"E" = 5,
	"F" = 6,
	"G" = 7,
	"H" = 8,
	"I" = 9,
	"J" = 10,
	"K" = 11,
	"L" = 12,
	"M" = 13,
	"N" = 14,
	"O" = 15,
	"P" = 16,
	"R" = 17,
	"S" = 18,
	"T" = 19,
))

// Keep number keys as text, matching SPLURT's translation tables. BYOND lists
// are 1-indexed internally, so a numeric 0 key can runtime during global init.
GLOBAL_LIST_INIT(mammary_number_to_size, list(
	"0" = "Flat",
	"1" = "A",
	"2" = "B",
	"3" = "C",
	"4" = "D",
	"5" = "E",
	"6" = "F",
	"7" = "G",
	"8" = "H",
	"9" = "I",
	"10" = "J",
	"11" = "K",
	"12" = "L",
	"13" = "M",
	"14" = "N",
	"15" = "O",
	"16" = "P",
	"17" = "R",
	"18" = "S",
	"19" = "T",
))

/datum/bodyplan_menu
	/// The human we are attached to
	var/mob/living/carbon/human/human

/datum/bodyplan_menu/New(mob/living/carbon/human/human)
	. = ..()
	src.human = human

/datum/bodyplan_menu/Destroy(force, ...)
	human = null
	return ..()

/datum/bodyplan_menu/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if (!ui)
		ui = new(user, src, "BodyplanMenu")
		ui.open()

/datum/bodyplan_menu/ui_state(mob/user)
	return GLOB.bodyplan_menu_state

/datum/bodyplan_menu/ui_data(mob/user)
	var/list/data = list(
		"protrusionState" = GLOB.possible_protrusion_sprite_names[human.protrusion],
		"protrusionStorage" = GLOB.possible_protrusion_storage_names[human.protrusion_storage],
		"protrusionDisplayState" = GLOB.possible_protrusion_state_names[human.protrusion_state == PROTRUSION_STATE_PARTIAL ? PROTRUSION_STATE_FLACCID : human.protrusion_state],
		"posteriorState" = GLOB.possible_posterior_sprite_names[human.posterior],
		"mammaryState" = GLOB.possible_mammary_sprite_names[human.mammaries],
		"canalState" = GLOB.possible_canal_sprite_names[human.canal],
		"abdomenState" = GLOB.possible_abdomen_sprite_names[human.abdomen],
		"gonadState" = GLOB.possible_gonad_sprite_names[human.gonads],
		"posteriorSize" = human.posterior_size,
		"mammarySize" = GLOB.mammary_number_to_size["[human.mammaries_size]"] || GLOB.mammary_number_to_size["3"],
		"protrusionSize" = human.protrusion_size,
		"abdomenSize" = human.abdomen_size,
		"gonadSize" = human.gonads_size,
	)
	data["possibleProtrusionStates"] = list()
	for(var/entry in GLOB.possible_protrusion_sprites)
		data["possibleProtrusionStates"] += entry

	data["possibleProtrusionStorage"] = list()
	for(var/entry in GLOB.possible_protrusion_storage)
		data["possibleProtrusionStorage"] += entry

	data["possibleProtrusionDisplayStates"] = list()
	for(var/entry in GLOB.possible_protrusion_states)
		data["possibleProtrusionDisplayStates"] += entry

	data["possiblePosteriorStates"] = list()
	for(var/entry in GLOB.possible_posterior_sprites)
		data["possiblePosteriorStates"] += entry

	data["possibleMammaryStates"] = list()
	for(var/entry in GLOB.possible_mammary_sprites)
		data["possibleMammaryStates"] += entry

	data["possibleCanalStates"] = list()
	for(var/entry in GLOB.possible_canal_sprites)
		data["possibleCanalStates"] += entry

	data["possibleAbdomenStates"] = list()
	for(var/entry in GLOB.possible_abdomen_sprites)
		data["possibleAbdomenStates"] += entry

	data["possibleGonadStates"] = list()
	for(var/entry in GLOB.possible_gonad_sprites)
		data["possibleGonadStates"] += entry

	data["possibleMammarySizes"] = list()
	for(var/entry in GLOB.mammary_size_to_number)
		data["possibleMammarySizes"] += entry

	return data

/datum/bodyplan_menu/ui_act(action, list/params)
	. = ..()
	if(.)
		return

	if(!human)
		return

	switch(action)
		if("changeProtrusion")
			var/new_protrusion = params["newState"]
			if(!(new_protrusion in GLOB.possible_protrusion_sprites))
				return TRUE

			human.protrusion = GLOB.possible_protrusion_sprites[new_protrusion]
			if(!protrusion_style_supports_storage(human.protrusion))
				human.protrusion_storage = null
				if(human.protrusion_state in list(PROTRUSION_STATE_STORED, PROTRUSION_STATE_PARTIAL))
					human.protrusion_state = PROTRUSION_STATE_FLACCID
			human.client?.prefs?.bodyplan_protrusion = human.protrusion
			human.client?.prefs?.bodyplan_protrusion_storage = human.protrusion_storage
			human.update_bodyplan()
			return TRUE

		if("changeProtrusionStorage")
			if(!protrusion_style_supports_storage(human.protrusion))
				return TRUE
			var/new_storage = params["newState"]
			if(!(new_storage in GLOB.possible_protrusion_storage))
				return TRUE

			human.protrusion_storage = GLOB.possible_protrusion_storage[new_storage]
			if(!human.protrusion_storage && (human.protrusion_state in list(PROTRUSION_STATE_STORED, PROTRUSION_STATE_PARTIAL)))
				human.protrusion_state = PROTRUSION_STATE_FLACCID
			human.client?.prefs?.bodyplan_protrusion_storage = human.protrusion_storage
			human.update_bodyplan()
			return TRUE

		if("changeProtrusionDisplayState")
			var/new_state = params["newState"]
			if(!(new_state in GLOB.possible_protrusion_states))
				return TRUE

			human.protrusion_state = GLOB.possible_protrusion_states[new_state]
			if((human.protrusion_state in list(PROTRUSION_STATE_STORED, PROTRUSION_STATE_PARTIAL)) && !human.protrusion_storage)
				human.protrusion_state = PROTRUSION_STATE_FLACCID
			human.update_bodyplan()
			return TRUE

		if("changePosterior")
			var/new_posterior = params["newState"]
			if(!(new_posterior in GLOB.possible_posterior_sprites))
				return TRUE

			human.posterior = GLOB.possible_posterior_sprites[new_posterior]
			human.client?.prefs?.bodyplan_posterior = human.posterior
			human.update_bodyplan()
			return TRUE

		if("changeMammaries")
			var/new_mammaries = params["newState"]
			if(!(new_mammaries in GLOB.possible_mammary_sprites))
				return TRUE

			human.mammaries = GLOB.possible_mammary_sprites[new_mammaries]
			human.client?.prefs?.bodyplan_mammaries = human.mammaries
			human.update_bodyplan()
			return TRUE

		if("changeCanal")
			var/new_canal = params["newState"]
			if(!(new_canal in GLOB.possible_canal_sprites))
				return TRUE

			human.canal = GLOB.possible_canal_sprites[new_canal]
			human.client?.prefs?.bodyplan_canal = human.canal
			human.update_bodyplan()
			return TRUE

		if("changeAbdomen")
			var/new_abdomen = params["newState"]
			if(!(new_abdomen in GLOB.possible_abdomen_sprites))
				return TRUE

			human.abdomen = GLOB.possible_abdomen_sprites[new_abdomen]
			human.client?.prefs?.bodyplan_abdomen = human.abdomen
			human.update_bodyplan()
			return TRUE

		if("changeGonads")
			var/new_gonads = params["newState"]
			if(!(new_gonads in GLOB.possible_gonad_sprites))
				return TRUE

			human.gonads = GLOB.possible_gonad_sprites[new_gonads]
			human.client?.prefs?.bodyplan_gonads = human.gonads
			human.update_bodyplan()
			return TRUE

		if("changeSize")
			var/size_field = params["field"]
			switch(size_field)
				if("posterior")
					human.posterior_size = sanitize_integer(params["newSize"], 1, 8, initial(human.posterior_size))
					human.client?.prefs?.bodyplan_posterior_size = human.posterior_size
				if("mammaries")
					var/new_mammary_size = params["newSize"]
					if(!(new_mammary_size in GLOB.mammary_size_to_number))
						return TRUE
					human.mammaries_size = GLOB.mammary_size_to_number[new_mammary_size]
					human.client?.prefs?.bodyplan_mammaries_size = human.mammaries_size
				if("protrusion")
					human.protrusion_size = sanitize_integer(params["newSize"], 1, 7, initial(human.protrusion_size))
					human.client?.prefs?.bodyplan_protrusion_size = human.protrusion_size
				if("abdomen")
					human.abdomen_size = sanitize_integer(params["newSize"], 0, 10, initial(human.abdomen_size))
					human.client?.prefs?.bodyplan_abdomen_size = human.abdomen_size
				if("gonads")
					human.gonads_size = sanitize_integer(params["newSize"], 0, 8, initial(human.gonads_size))
					human.client?.prefs?.bodyplan_gonads_size = human.gonads_size
				else
					return TRUE
			human.update_bodyplan()
			return TRUE

		if("reset")
			human.mammaries = null
			human.posterior = null
			human.protrusion = null
			human.protrusion_storage = null
			human.protrusion_state = initial(human.protrusion_state)
			human.canal = null
			human.abdomen = null
			human.gonads = null
			human.mammaries_size = initial(human.mammaries_size)
			human.posterior_size = initial(human.posterior_size)
			human.protrusion_size = initial(human.protrusion_size)
			human.abdomen_size = initial(human.abdomen_size)
			human.gonads_size = initial(human.gonads_size)
			human.client?.prefs?.bodyplan_mammaries = null
			human.client?.prefs?.bodyplan_posterior = null
			human.client?.prefs?.bodyplan_protrusion = null
			human.client?.prefs?.bodyplan_protrusion_storage = null
			human.client?.prefs?.bodyplan_canal = null
			human.client?.prefs?.bodyplan_abdomen = null
			human.client?.prefs?.bodyplan_gonads = null
			human.client?.prefs?.bodyplan_mammaries_size = human.mammaries_size
			human.client?.prefs?.bodyplan_posterior_size = human.posterior_size
			human.client?.prefs?.bodyplan_protrusion_size = human.protrusion_size
			human.client?.prefs?.bodyplan_abdomen_size = human.abdomen_size
			human.client?.prefs?.bodyplan_gonads_size = human.gonads_size
			human.update_bodyplan()
			return TRUE
