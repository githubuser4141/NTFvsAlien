// Lifecycle hooks for the adult interaction controller. These are normal
// override procs: the base has no knowledge of sexcon and this file is only
// compiled when NTF_NSFW is defined.

/mob/living/Initialize(mapload)
	. = ..()
	if(stat != DEAD)
		sexcon = new /datum/sex_controller(src)

/mob/living/Destroy()
	QDEL_NULL(sexcon)
	return ..()

/mob/living/carbon/Life(seconds_per_tick, times_fired)
	. = ..()
	if(stat != DEAD && !notransform && sexcon)
		sexcon.process_sexcon(1 SECONDS)

/mob/living/do_resist()
	. = ..()
	if(. && sexcon)
		// Resist doubles as a manual clench while an act is still incoming, and
		// still stops whatever action this mob is performing itself.
		sexcon.try_manual_clench()
		sexcon.try_stop_current_action()
	return .

/mob/Login()
	. = ..()
	update_sex_pref_role_hud_icon()
	update_sex_pref_freeuse_hud_icon()
	// Capture ERP prefs on the body so they can govern later SSD interactions.
	if(isliving(src) && client?.prefs)
		var/mob/living/living_src = src
		living_src.cache_erp_preferences_from_prefs(client.prefs)
	return .

/mob/Logout()
	// Cache before ..() clears the client, so the body keeps the player's ERP
	// preferences while SSD (disconnected consent, auto-clench, ...).
	if(isliving(src) && client?.prefs)
		var/mob/living/living_src = src
		living_src.cache_erp_preferences_from_prefs(client.prefs)
	. = ..()
	clear_sex_pref_role_hud_icon()
	clear_sex_pref_freeuse_hud_icon()
	return .