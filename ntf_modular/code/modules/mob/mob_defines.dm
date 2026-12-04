/mob
	var/list/ckey_history = list() // The ckey of the player that first started controlling this mob, used for finding ssd retake candidates.
	var/speaking_noise
	var/datum/contact_controller/contact
	var/inherent_accesses = list()
