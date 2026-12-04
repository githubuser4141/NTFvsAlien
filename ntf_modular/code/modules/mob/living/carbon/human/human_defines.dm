/**
 * All variables *should* be treated as text variables,
 * Although only `var/mammaries` is as a text key to generate icons.
 * Why? It will be easier in the future if we decide to make more than one icon for posterior/protrusion overlays
 */

/// Defines whether we are using an posterior overlay
/mob/living/carbon/human
	var/posterior = null
	var/posterior_size = 2
	var/posterior_color = "#FFFFFF"
	var/list/posterior_emissive = list(FALSE, FALSE, FALSE)
/// Defines whether we are using mammary overlay
	var/mammaries = null
	var/mammaries_size = 3
	var/mammaries_color = "#FFFFFF"
	var/mammaries_color_secondary = "#d98fa3"
	var/list/mammaries_emissive = list(FALSE, FALSE, FALSE)
/// Defines whether we are using posterior overlay
	var/protrusion = null
	var/protrusion_size = 3
	var/protrusion_storage = null
	var/protrusion_state = PROTRUSION_STATE_FLACCID
	var/protrusion_color = "#FFFFFF"
	var/protrusion_color_secondary = "#d98fa3"
	var/list/protrusion_emissive = list(FALSE, FALSE, FALSE)
/// Defines whether we are using canal overlay
	var/canal = null
	var/canal_color = "#FFFFFF"
	var/list/canal_emissive = list(FALSE, FALSE, FALSE)
/// Defines whether we are using abdomen overlay
	var/abdomen = null
	var/abdomen_size = 0
	var/abdomen_color = "#FFFFFF"
	var/list/abdomen_emissive = list(FALSE, FALSE, FALSE)
/// Defines whether we are using gonads overlay
	var/gonads = null
	var/gonads_size = 2
	var/gonads_color = "#FFFFFF"
	var/gonads_color_secondary = "#d98fa3"
	var/list/gonads_emissive = list(FALSE, FALSE, FALSE)
/// Runtime bodyplan display/access overrides from the mob interaction panel.
	var/list/contact_bodyplan_visibility
	var/list/contact_bodyplan_accessibility
///For xeno healing bone repair
	var/xeno_heals = 0
	// Xenomorph that is hauling us if we are hauled
	var/mob/living/carbon/xenomorph/devouring_mob
	// Haul resist cooldown
	var/next_haul_resist
	var/last_directional_overlay_dir = NONE
	speaking_noise = 'ntf_modular/sound/voice/talk.ogg'
