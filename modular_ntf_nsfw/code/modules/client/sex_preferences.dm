/datum/preferences/proc/sex_preferences_ui_data(mob/user = null)
	var/list/preferences = list()
	for(var/list/option as anything in get_sex_preferences_ui_options())
		preferences += list(list(
			"id" = option["id"],
			"label" = option["label"],
			"description" = option["description"],
			"category" = option["category"],
			"enabled" = !!(sex_pref_flags & option["flag"]),
		))
	var/list/custom_action_data = get_custom_actions_ui_data()
	return list(
		"preferences" = preferences,
		"RolehudIcon" = sex_pref_role_hud_icon ? sex_pref_role_hud_icon : "None",
		"FreeusehudIcon" = sex_pref_freeuse_hud_icon ? sex_pref_freeuse_hud_icon : "None",
		"RolehudIconOptions" = list("None", "bottom", "top", "switch"),
		"FreeusehudIconOptions" = list("None", "freeuse"),
		"erpGroups" = get_erp_preferences_ui_data(user),
		"kinkCategories" = get_kink_preferences_ui_data(),
		// "custom" is included as a reference-parity alias; SexPrefs.tsx reads
		// customActions. Both point at the same editor payload.
		"customActions" = custom_action_data,
		"custom" = custom_action_data,
	)

/datum/preferences/proc/get_sex_preferences_ui_options()
	return list(
		list("id" = "burst_screams", "label" = "Larva burst screams", "description" = "Play screams when a larva bursts.", "category" = "effects", "flag" = SEXPREF_BURSTSCREAMS),
		list("id" = "aphrodisiacs", "label" = "Aphrodisiacs", "description" = "Allow aphrodisiacs to affect you.", "category" = "effects", "flag" = SEXPREF_APHRO),
		list("id" = "facehugger_lewd", "label" = "Lewd facehuggers", "description" = "Allow lewd facehugger interactions. Disabling this re-enables chestbursters.", "category" = "effects", "flag" = SEXPREF_FACEHUGGER_LEWD),
		list("id" = "tentacle_nest", "label" = "Lewd tentacle nests", "description" = "Allow lewd tentacle nest interactions.", "category" = "effects", "flag" = SEXPREF_TENTACLE_NEST),
		list("id" = "rough_sex", "label" = "Harm from rough or forceful sex", "description" = "Allow harm from rough or forceful interactions.", "category" = "effects", "flag" = SEXPREF_ROUGH_SEX),
		list("id" = "choking", "label" = "Oxygen loss from rough oral", "description" = "Allow oxygen loss from rough oral interactions.", "category" = "effects", "flag" = SEXPREF_CHOKING),
		list("id" = "stamina_drain", "label" = "Stamina drain", "description" = "Allow stamina to be drained through sex.", "category" = "effects", "flag" = SEXPREF_STAMINA_DRAIN),
		list("id" = "blood_drain", "label" = "Blood and life drain", "description" = "Allow blood or life to be drained through sex.", "category" = "effects", "flag" = SEXPREF_BLOOD_DRAIN),
		list("id" = "quick_sex", "label" = "Initiate quick sex", "description" = "Allow yourself to initiate quick sex.", "category" = "quick_sex", "flag" = SEXPREF_QUICK_SEX),
		list("id" = "quick_sex_heal", "label" = "Healing from quick sex", "description" = "Allow quick sex to heal you.", "category" = "quick_sex", "flag" = SEXPREF_QUICK_SEX_HEAL),
	)

/datum/preferences/proc/handle_sex_preferences_ui_action(mob/user, action, list/params)
	if(!user || !parent || user.client != parent)
		return FALSE

	var/old_sex_pref_flags = sex_pref_flags
	var/old_role_hud_icon = sex_pref_role_hud_icon
	var/old_freeuse_hud_icon = sex_pref_freeuse_hud_icon
	var/list/old_erp_preferences = islist(erp_preferences) ? deepCopyList(erp_preferences) : null
	var/old_erp_preferences_revision = erp_preferences_revision
	var/erp_action = FALSE
	switch(action)
		if("togglePreference")
			var/selected_flag
			for(var/list/option as anything in get_sex_preferences_ui_options())
				if(option["id"] == params["preference"])
					selected_flag = option["flag"]
					break
			if(!selected_flag)
				return FALSE
			if(sex_pref_flags & selected_flag)
				DISABLE_BITFIELD(sex_pref_flags, selected_flag)
			else
				ENABLE_BITFIELD(sex_pref_flags, selected_flag)
		if("setRoleHudIcon")
			var/icon_state = params["icon"]
			if(!(icon_state in list("None", "bottom", "top", "switch")))
				return FALSE
			sex_pref_role_hud_icon = icon_state
			user.update_sex_pref_role_hud_icon()
		if("setFreeuseHudIcon")
			var/icon_state = params["icon"]
			if(!(icon_state in list("None", "freeuse")))
				return FALSE
			sex_pref_freeuse_hud_icon = icon_state
			user.update_sex_pref_freeuse_hud_icon()
		if(SEXPREF_ACTION_TOGGLE_ERP_PREFERENCE, SEXPREF_ACTION_TOGGLE_ERP_FLAG)
			erp_action = TRUE
			if(!handle_erp_preference_ui_action(user, action, params))
				return FALSE
		if(SEXPREF_ACTION_TOGGLE_KINK, SEXPREF_ACTION_SET_KINK_INTENSITY, SEXPREF_ACTION_SET_KINK_NOTES)
			erp_action = TRUE
			if(!handle_erp_kink_ui_action(user, action, params))
				return FALSE
		else
			// Custom-action editor actions are also stored in erp_preferences,
			// so they share the ERP snapshot/save/rollback path below. Unknown
			// actions are rejected by handle_custom_action_ui_action().
			erp_action = TRUE
			if(!handle_custom_action_ui_action(user, action, params))
				return FALSE

	if(!save_preferences())
		sex_pref_flags = old_sex_pref_flags
		sex_pref_role_hud_icon = old_role_hud_icon
		sex_pref_freeuse_hud_icon = old_freeuse_hud_icon
		user.update_sex_pref_role_hud_icon()
		user.update_sex_pref_freeuse_hud_icon()
		if(erp_action)
			erp_preferences = old_erp_preferences
			erp_preferences_revision = old_erp_preferences_revision
			if(isliving(user))
				var/mob/living/living_user = user
				living_user.invalidate_erp_preference_cache()
		to_chat(user, span_warning("Your sex preferences could not be saved."))
	return TRUE
