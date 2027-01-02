// Cached ERP preference helpers for mobs, adapted from Rivermist-Hollow-Vanderlin.
// Reference paths:
//   .rivermist-ref/code/datums/sex/sex_procs.dm
//   .rivermist-ref/code/modules/unit_tests/preferences_erp.dm

/// Non-living mobs (ghosts, lobby players) have no cache; read their client's
/// prefs directly when one exists. Defined on /mob before /mob/living so the
/// living overrides below extend the parent proc instead of replacing it.
/mob/proc/get_erp_pref(pref_type)
	var/resolved = resolve_erp_preference_type(pref_type)
	if(!resolved || !client?.prefs)
		return FALSE
	var/datum/erp_preference/pref = new resolved()
	return pref.get_value(client.prefs)

/mob/proc/has_erp_pref(pref_type)
	return get_erp_pref(pref_type) == TRUE

/mob/living
	/// Cached copy of the player's ERP preference list, keyed by "[pref_type]".
	var/tmp/list/cached_erp_preferences
	/// Revision of erp_preferences that cached_erp_preferences came from.
	var/tmp/erp_preferences_revision_seen = -1
	/// Ckey that owned the cached preferences, so away bodies can keep refreshing.
	var/tmp/erp_preferences_owner_ckey = null
	/// Cached bitflag for the horny mob gender tags.
	var/tmp/cached_horny_mob_pref_flags = NONE
	/// Cached bitflag for the horny mob family flags.
	var/tmp/cached_horny_mob_family_flags = NONE
	/// Cached nonlethal handling preference; null until a cache is built.
	var/tmp/cached_nonmatching_horny_mobs_are_nonlethal = null

/// Finds the preferences datum that owns this mob's ERP consent. Uses the live
/// client first, then the current mind, then the owner recorded when the cache
/// was built, so SSD/ghosted player bodies keep their consent.
/mob/living/proc/get_erp_preference_source_prefs()
	if(client?.prefs)
		return client.prefs
	if(!islist(GLOB.preferences_datums))
		return null
	var/list/lookup_ckeys = list()
	if(mind?.key)
		lookup_ckeys += ckey(mind.key)
	if(erp_preferences_owner_ckey && !(erp_preferences_owner_ckey in lookup_ckeys))
		lookup_ckeys += erp_preferences_owner_ckey
	for(var/lookup_ckey in lookup_ckeys)
		var/datum/preferences/prefs = GLOB.preferences_datums[lookup_ckey]
		if(istype(prefs))
			return prefs
	return null

/// Rebuilds the cached bitflag / boolean shortcuts from cached_erp_preferences.
/mob/living/proc/rebuild_cached_erp_preference_shortcuts()
	cached_horny_mob_pref_flags = NONE
	cached_horny_mob_family_flags = NONE
	cached_nonmatching_horny_mobs_are_nonlethal = null
	if(!islist(cached_erp_preferences))
		return
	var/datum/erp_preference/bitflag/horny_mobs/mobs_pref = new
	cached_horny_mob_pref_flags = mobs_pref.get_value_from_list(cached_erp_preferences)
	var/datum/erp_preference/bitflag/horny_mob_types/types_pref = new
	cached_horny_mob_family_flags = types_pref.get_value_from_list(cached_erp_preferences)
	var/datum/erp_preference/boolean/nonmatching_horny_mobs_are_nonlethal/nonlethal_pref = new
	cached_nonmatching_horny_mobs_are_nonlethal = nonlethal_pref.get_value_from_list(cached_erp_preferences)

/// Replaces the cached ERP preferences and rebuilds the shortcut fields.
/mob/living/proc/set_cached_erp_preferences(list/preferences, revision = -1)
	cached_erp_preferences = islist(preferences) ? deepCopyList(preferences) : null
	erp_preferences_revision_seen = revision
	rebuild_cached_erp_preference_shortcuts()

/// Copies a /datum/preferences ERP list onto this mob for clientless access.
/mob/living/proc/cache_erp_preferences_from_prefs(datum/preferences/prefs)
	if(!prefs)
		return FALSE
	var/list/stored_preferences = prefs.ensure_erp_preferences()
	if(!length(stored_preferences))
		return FALSE
	var/owner_ckey
	var/client/owner_client = prefs.parent
	if(owner_client && !QDELETED(owner_client))
		owner_ckey = owner_client.ckey
	if(!owner_ckey && mind?.key)
		owner_ckey = ckey(mind.key)
	if(owner_ckey)
		erp_preferences_owner_ckey = ckey(owner_ckey)
	set_cached_erp_preferences(stored_preferences, prefs.erp_preferences_revision)
	return TRUE

/// Refreshes the cache from client.prefs (or the disconnected owner's prefs)
/// when the preferences revision changed. Safe to call on clientless mobs.
/mob/living/proc/refresh_erp_preference_cache()
	var/datum/preferences/prefs = get_erp_preference_source_prefs()
	if(prefs)
		if(erp_preferences_revision_seen == prefs.erp_preferences_revision && islist(cached_erp_preferences))
			return
		cache_erp_preferences_from_prefs(prefs)
		return
	if(!islist(cached_erp_preferences))
		rebuild_cached_erp_preference_shortcuts()

/// Drops the cache and immediately refreshes it (used when the owning prefs change).
/mob/living/proc/invalidate_erp_preference_cache()
	erp_preferences_revision_seen = -1
	cached_erp_preferences = null
	refresh_erp_preference_cache()

/// Reads an ERP preference from the cache. Without any cached data this returns
/// FALSE (deny) so clientless mobs and NPCs are safe by default.
/mob/living/proc/get_cached_erp_pref(pref_type)
	var/resolved = resolve_erp_preference_type(pref_type)
	if(!resolved)
		return FALSE
	refresh_erp_preference_cache()
	if(!islist(cached_erp_preferences))
		return FALSE
	var/datum/erp_preference/pref = new resolved()
	return pref.get_value_from_list(cached_erp_preferences)

/mob/living/get_erp_pref(pref_type)
	return get_cached_erp_pref(pref_type)

/mob/living/has_erp_pref(pref_type)
	return get_erp_pref(pref_type) == TRUE

/mob/living/proc/get_cached_horny_mob_pref_flags()
	refresh_erp_preference_cache()
	return cached_horny_mob_pref_flags

/mob/living/proc/get_cached_horny_mob_family_flags()
	refresh_erp_preference_cache()
	return cached_horny_mob_family_flags

/mob/living/proc/get_cached_nonmatching_horny_mobs_are_nonlethal()
	refresh_erp_preference_cache()
	return cached_nonmatching_horny_mobs_are_nonlethal == TRUE

/// Whether this body belongs to a player who is currently away (SSD, logged
/// out, or ghosted while the body remains). Non-player mobs return FALSE.
/mob/living/proc/is_disconnected_player_erp_body()
	if(client)
		return FALSE
	if(erp_preferences_owner_ckey)
		return TRUE
	if(!mind)
		return FALSE
	return !!(mind.key || cached_erp_preferences)

/mob/living/proc/allows_player_erp_while_disconnected()
	if(!is_disconnected_player_erp_body())
		return TRUE
	return get_cached_erp_pref(/datum/erp_preference/boolean/allow_player_erp_when_disconnected) == TRUE

/// Whether a mob actor's ERP action should obey the target's mob-specific prefs.
/// Player actors are unrestricted by mob prefs; NPC actors are gated on targets
/// that are players, player-owned bodies, or carry cached/mind consent.
/proc/should_apply_mob_erp_target_pref(mob/living/actor, mob/living/target)
	if(!isliving(actor) || !isliving(target))
		return FALSE
	if(actor.client)
		return FALSE
	if(target.client || target.erp_preferences_owner_ckey || islist(target.cached_erp_preferences))
		return TRUE
	if(target.mind?.key)
		return TRUE
	return FALSE

/// Checks whether target's mob-specific ERP preference allows actor's action.
/// Unknown preference types default to allowed; otherwise the target's cached
/// preference (or its default when cached) decides.
/proc/target_allows_mob_erp_action(mob/living/actor, mob/living/target, pref_type)
	var/resolved = resolve_erp_preference_type(pref_type)
	if(!resolved)
		return TRUE
	if(!should_apply_mob_erp_target_pref(actor, target))
		return TRUE
	return target.get_cached_erp_pref(resolved)
