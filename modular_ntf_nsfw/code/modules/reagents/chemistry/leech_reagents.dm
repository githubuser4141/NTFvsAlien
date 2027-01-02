// Simplified aphrodisiac reagent for the erotic leech system.
//
// Reference: .rivermist-ref/modular_rmh/code/datums/sexcon/sexcon_reagents.dm
//
// NTF has no aphrodisiac reagent, lewd fullscreen haze or aphrodisiac status
// effect, so this is a deliberately small port: it keeps the reference's
// overdose threshold (10), slow custom metabolism and gentle arousal build-up
// using NTF's reagent callbacks (on_mob_add / on_mob_life / on_mob_delete).
// The aphrodisiac leech tops the host up to 4 units (LEECH_APHRO_CAP), held
// below the overdose threshold with the leech's safety margin.
//
// Both the reagent and the aphrodisiac leech also honor NTF's legacy
// SEXPREF_APHRO toggle ("Aphrodisiacs" in the old SexPrefs effects list):
// when the character has disabled aphrodisiacs, the reagent still metabolizes
// but does not raise arousal, and the leech does not top the host up.

/// Whether the legacy "Aphrodisiacs" (SEXPREF_APHRO) preference allows
/// aphrodisiac effects on [L]. Mirrors the existing aphrotoxin reagent: when no
/// preferences datum/flag is available (clientless NPCs), effects are allowed.
/proc/leech_allows_aphrodisiac_effects(mob/living/L)
	if(!istype(L))
		return TRUE
	var/flags = SEXPREF_ALL
	if(ishuman(L))
		var/mob/living/carbon/human/H = L
		var/datum/preferences/prefs = H.get_erp_preference_source_prefs()
		if(prefs)
			flags = prefs.sex_pref_flags
	else if(L.client?.prefs)
		flags = L.client.prefs.sex_pref_flags
	return (flags & SEXPREF_APHRO) ? TRUE : FALSE

/datum/reagent/consumable/aphrodisiac
	name = "Aphrodisiac"
	taste_description = "sweetness"
	description = "A powerful aphrodisiac that causes high sexual desire."
	reagent_state = LIQUID
	color = "#FF00B4"
	custom_metabolism = 0.02 * REAGENTS_METABOLISM
	overdose_threshold = 10
	scannable = TRUE
	reagent_ui_priority = REAGENT_UI_MUNDANE

/datum/reagent/consumable/aphrodisiac/on_mob_add(mob/living/L, metabolism)
	. = ..()
	if(!ishuman(L) || !leech_allows_aphrodisiac_effects(L))
		return
	var/mob/living/carbon/human/H = L
	if(H.sexcon)
		H.sexcon.adjust_arousal(5)
	to_chat(H, span_love("A warm flush spreads through me."))

/datum/reagent/consumable/aphrodisiac/on_mob_delete(mob/living/L, metabolism)
	. = ..()
	if(!ishuman(L) || !leech_allows_aphrodisiac_effects(L))
		return
	var/mob/living/carbon/human/H = L
	if(H.sexcon)
		H.sexcon.adjust_arousal(-5)

/datum/reagent/consumable/aphrodisiac/on_mob_life(mob/living/L, metabolism)
	. = ..()
	if(!ishuman(L) || !leech_allows_aphrodisiac_effects(L))
		return
	var/mob/living/carbon/human/H = L
	switch(current_cycle)
		if(1 to 19)
			return
		if(20)
			to_chat(H, span_love("Something warm unfurls within me."))
			return
		if(21 to 25)
			if(H.sexcon)
				H.sexcon.adjust_arousal(10)
			return
		if(26 to INFINITY)
			if(prob(8) && H.sexcon)
				H.sexcon.adjust_arousal(5)
				to_chat(H, span_love(pick(
					"A dull heat coils low in my abdomen.",
					"My skin feels strangely sensitive, like every brush lingers.",
					"My breath catches for no clear reason.",
					"A slow pulse beats somewhere it shouldn't.",
					"Warmth pools beneath my ribs, spreading lazily.",
					"A faint flush creeps across my skin.",
				)))
			return

/datum/reagent/consumable/aphrodisiac/overdose_process(mob/living/L, metabolism)
	if(!ishuman(L) || !leech_allows_aphrodisiac_effects(L))
		return
	var/mob/living/carbon/human/H = L
	if(prob(5) && H.sexcon)
		H.sexcon.adjust_arousal(10)
	if(prob(10))
		to_chat(H, span_warning(pick(
			"My skin feels too tight...",
			"My thoughts keep wandering...",
			"Everything feels hot and hazy...",
		)))
