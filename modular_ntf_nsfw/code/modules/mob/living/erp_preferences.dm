// Cached ERP preference helpers for mobs, adapted from Rivermist-Hollow-Vanderlin.
// Reference paths:
//   .rivermist-ref/code/datums/sex/sex_procs.dm
//   .rivermist-ref/code/datums/sex/preferences/boolean/antag_interactions.dm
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
	/// Cached belly inflation preference; null until a cache is built.
	var/tmp/cached_allow_belly_inflation = null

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
	cached_allow_belly_inflation = null
	if(!islist(cached_erp_preferences))
		return
	var/datum/erp_preference/bitflag/horny_mobs/mobs_pref = new
	cached_horny_mob_pref_flags = mobs_pref.get_value_from_list(cached_erp_preferences)
	var/datum/erp_preference/bitflag/horny_mob_types/types_pref = new
	cached_horny_mob_family_flags = types_pref.get_value_from_list(cached_erp_preferences)
	var/datum/erp_preference/boolean/nonmatching_horny_mobs_are_nonlethal/nonlethal_pref = new
	cached_nonmatching_horny_mobs_are_nonlethal = nonlethal_pref.get_value_from_list(cached_erp_preferences)
	var/datum/erp_preference/boolean/allow_belly_inflation/belly_pref = new
	cached_allow_belly_inflation = belly_pref.get_value_from_list(cached_erp_preferences)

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

/// Reference-parity getter for /datum/erp_preference/boolean/allow_belly_inflation.
/// Without a cached preference list this is FALSE (safe default for NPCs).
/mob/living/proc/get_cached_allow_belly_inflation()
	refresh_erp_preference_cache()
	return cached_allow_belly_inflation == TRUE

/// Reads an ERP preference using the preference's default when this mob has no
/// cached preference list yet. Reference helpers such as allows_lust_magic()
/// use this so clientless NPCs and bodies without stored preferences get the
/// reference default; mapped player prefs always win once cached.
/mob/living/proc/get_erp_pref_or_default(pref_type)
	var/resolved = resolve_erp_preference_type(pref_type)
	if(!resolved)
		return FALSE
	refresh_erp_preference_cache()
	var/datum/erp_preference/pref = new resolved()
	return pref.get_value_from_list(cached_erp_preferences)

// Convenience getters for the ported ERP preferences, mirroring the reference
// helper style. They are safe to call from future aptitude/antagonist/magic
// code; the underlying preference mechanics are player-configurable now.

/// Whether someone else's magic may change this mob's sex.
/mob/living/proc/allows_gender_bender()
	return get_erp_pref_or_default(/datum/erp_preference/boolean/allow_gender_bender) == TRUE

/// Whether fluid potions may change the fluids this mob produces.
/mob/living/proc/allows_fluid_potions()
	return get_erp_pref_or_default(/datum/erp_preference/boolean/allow_fluid_potions) == TRUE

/// Whether species/curse heat or rut cycles may affect this mob.
/mob/living/proc/allows_heat_cycles()
	return get_erp_pref_or_default(/datum/erp_preference/boolean/allow_heat_cycles) == TRUE

/// Whether fluids may visibly inflate this mob's belly. Reference parity:
/// this uses the cached shortcut, so uncached NPCs default to FALSE.
/mob/living/proc/allows_belly_inflation()
	return get_cached_allow_belly_inflation()

/// Whether NSFW flavor text may be shown even while clothed.
/mob/living/proc/always_shows_nsfw_flavor()
	return get_erp_pref_or_default(/datum/erp_preference/boolean/always_show_nsfw_flavor) == TRUE

/// Whether the interaction panel status lines follow examine text.
/mob/living/proc/panel_status_follows_examine()
	return get_erp_pref_or_default(/datum/erp_preference/boolean/panel_status_follows_examine) == TRUE

/// Whether lust magic (succubus, Mage Hand, similar lewd antagonists) may
/// target this mob. Reference parity: default TRUE when nothing is stored.
/mob/living/proc/allows_lust_magic()
	return get_erp_pref_or_default(/datum/erp_preference/boolean/lust_magic_targetable) == TRUE

/// Whether lewd antagonists may bind this mob's will.
/mob/living/proc/can_be_enthralled()
	return get_erp_pref_or_default(/datum/erp_preference/boolean/enthrallable) == TRUE

/// Whether antagonist rites (e.g. a gnoll pack) may impregnate this mob.
/mob/living/proc/allows_antag_pregnancy()
	return get_erp_pref_or_default(/datum/erp_preference/boolean/antag_pregnancy) == TRUE

/// Whether lewd antagonist draining effects are allowed to be lethal.
/mob/living/proc/allows_fatal_drain()
	return get_erp_pref_or_default(/datum/erp_preference/boolean/fatal_drain_ok) == TRUE

/// Whether gnoll packs are allowed to seek this mob out.
/mob/living/proc/is_marked_by_gnolls()
	return get_erp_pref_or_default(/datum/erp_preference/boolean/marked_by_gnolls) == TRUE

/// Whether werewolves are allowed to seek this mob out.
/mob/living/proc/is_marked_by_werewolves()
	return get_erp_pref_or_default(/datum/erp_preference/boolean/marked_by_werewolves) == TRUE

/// Whether succubi are allowed to seek this mob out.
/mob/living/proc/is_marked_by_succubi()
	return get_erp_pref_or_default(/datum/erp_preference/boolean/marked_by_succubi) == TRUE

// Kink helpers. Kinks live in cached_erp_preferences["kinks"] as
// kink_name -> list("enabled", "intensity", "notes"). Reference:
// .rivermist-ref/code/datums/sex/sex_procs.dm (has_kink).

/// Returns the cached kink data list for a canonical kink name or KINK_* alias,
/// or null when the mob has no cached kinks or the kink is unknown.
/mob/living/proc/get_kink_data(kink_name)
	refresh_erp_preference_cache()
	if(!islist(cached_erp_preferences))
		return null
	var/list/kink_prefs = cached_erp_preferences["kinks"]
	if(!islist(kink_prefs))
		return null
	var/resolved_name = resolve_kink_name(kink_name)
	if(!resolved_name)
		return null
	var/list/kink_data = kink_prefs[resolved_name]
	if(!islist(kink_data))
		return null
	return kink_data

/// TRUE when this mob's owner has the kink enabled. Unknown kinks and mobs with
/// no cached preferences (NPCs) return FALSE, matching the reference has_kink().
/mob/living/proc/has_kink(kink_name)
	var/list/kink_data = get_kink_data(kink_name)
	if(!islist(kink_data))
		return FALSE
	return sanitize_kink_enabled(kink_data["enabled"]) == TRUE

/// Stored intensity for a kink (clamped 1-5), or the default intensity when the
/// mob has no cached data or the kink is unknown.
/mob/living/proc/get_kink_intensity(kink_name)
	var/list/kink_data = get_kink_data(kink_name)
	return sanitize_kink_intensity(islist(kink_data) ? kink_data["intensity"] : null)

/// Stored private notes for a kink, or "" when missing/unknown.
/mob/living/proc/get_kink_notes(kink_name)
	var/list/kink_data = get_kink_data(kink_name)
	return sanitize_kink_notes(islist(kink_data) ? kink_data["notes"] : null)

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
