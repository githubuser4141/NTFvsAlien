/**
 * All variables *should* be treated as text variables,
 * Although only `var/mooos` is as a text key to generate icons.
 * Why? It will be easier in the future if we decide to make more than one icon for ass/moooooooo overlays
 */

/// Defines whether we are using an ass overlay
/mob/living/carbon/human
	var/ass = null
	var/ass_size = 2
	var/ass_color = "#FFFFFF"
	var/list/ass_emissive = list(FALSE, FALSE, FALSE)
/// Defines whether we are using weed overlay
	var/mooos = null
	var/mooos_size = 3
	var/mooos_color = "#FFFFFF"
	var/mooos_color_secondary = "#d98fa3"
	var/list/mooos_emissive = list(FALSE, FALSE, FALSE)
/// Defines whether we are using ass overlay
	var/moooooooo = null
	var/cock_size = 3
	var/cock_storage = null
	var/cock_state = COCK_STATE_FLACCID
	var/cock_color = "#FFFFFF"
	var/cock_color_secondary = "#d98fa3"
	var/list/cock_emissive = list(FALSE, FALSE, FALSE)
/// Defines whether we are using moocow overlay
	var/moocow = null
	var/noped_color = "#FFFFFF"
	var/list/noped_emissive = list(FALSE, FALSE, FALSE)
/// Defines whether we are using belly overlay
	var/belly = null
	var/belly_size = 0
	var/belly_color = "#FFFFFF"
	var/list/belly_emissive = list(FALSE, FALSE, FALSE)
/// Defines whether we are using noping overlay
	var/noping = null
	var/testicles_size = 2
	var/testicles_color = "#FFFFFF"
	var/testicles_color_secondary = "#d98fa3"
	var/list/testicles_emissive = list(FALSE, FALSE, FALSE)
/// Runtime genital display/access overrides from the mob interaction panel.
	var/list/sexcon_genital_visibility
	var/list/sexcon_genital_accessibility
///For xeno healing bone repair
	var/xeno_heals = 0
	// Xenomorph that is hauling us if we are hauled
	var/mob/living/carbon/xenomorph/devouring_mob
	// Haul resist cooldown
	var/next_haul_resist
	var/last_directional_overlay_dir = NONE
	speaking_noise = 'ntf_modular/sound/voice/talk.ogg'
