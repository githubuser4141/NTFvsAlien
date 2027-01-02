// Leech items for the NTF adult module.
//
// Reference:
//   .rivermist-ref/code/modules/fishing/leeches.dm
//   .rivermist-ref/modular_rmh/code/datums/sexcon/sexcon_reagents.dm
//
// NTF has no Vanderlin body storage / organ reagent reservoirs / oviposition
// framework, so this port keeps the reference item hierarchy, signals and
// behaviors but adapts them:
//   * attachment slots live on the human (leech_attachment.dm), one leech per
//     slot; the leech is moved inside the host and drawn with a vis_contents
//     overlay (leeches_overlay.dmi / velvet_leech.dmi).
//   * "draining attached fluids" siphons the relevant cum/milk reagent out of
//     the host's reagent holder (NTF stores cum/milk in mob.reagents).
//   * the milky leech has no lactation_inducer/breast reservoir to drain, so it
//     produces /datum/reagent/consumable/milk/human directly into its own
//     reagents at fluid_sucking per tick while allow_forced_lactation is on.
//   * the burrowing leech approximates body-storage depth with a two-stage
//     `depth` value and lays /obj/item/leech_egg with a timed hatch. Eggs whose
//     host allows /datum/erp_preference/boolean/allow_inside_hatching are kept
//     inside the host and hatch there; otherwise they are laid on the floor.
//   * the condom leech listens to COMSIG_CAME_INTO / COMSIG_CAME_ONTO (plus
//     the *_BY fallbacks). NTF's cum_into() adds the cum reagent right after
//     sending the signal, so the leech pulls it out of the receiver on a
//     0-delay timer. cum_onto() still spawns its cosmetic floor decal after the
//     signal; the leech absorbs the equivalent fluid into itself.
//
// Slot ids used in valid_leech_slots match the LEECH_SLOT_* constants in
// modular_ntf_nsfw/code/modules/mob/living/carbon/human/leech_attachment.dm.
//
// Blood/toxin behavior uses NTF's adjust_blood_volume()/get_blood_volume() and
// adjustToxLoss(); TRAIT_LEECHIMMUNE and bodypart incision bonuses from the
// reference do not exist on NTF humans and are intentionally omitted.

#define MAX_LEECH_EVILNESS 10
#define LEECH_BEHAVIOR_INTERVAL (10 SECONDS)
#define LEECH_FEEDBACK_COOLDOWN (45 SECONDS)
// Dosing must outpace metabolism over one 10s behavior interval while staying
// below the reagent's overdose threshold (10 for our aphrodisiac).
#define LEECH_APHRO_AMOUNT 0.6
#define LEECH_APHRO_CAP 4
#define LEECH_REAGENT_SAFETY_MARGIN 1
#define LEECH_EGG_INTERVAL (4 MINUTES)
#define LEECH_EGG_HATCH_TIME (3 MINUTES)
#define LEECH_MAX_HOST_EGGS 3
#define LEECH_SEX_DRAIN_AMOUNT 10
#define LEECH_FLUID_SUCKING 5
#define LEECH_BLOOD_STOP_THRESHOLD (BLOOD_VOLUME_NORMAL * 0.5)
#define LEECH_INTIMATE_PLACE_TIME_MAX (3 SECONDS)
#define LEECH_INTIMATE_PLACE_TIME_MIN (1 SECONDS)
#define LEECH_OVERLAY_ICON 'modular_ntf_nsfw/icons/obj/items/leeches_overlay.dmi'
#define LEECH_VELVET_OVERLAY_ICON 'modular_ntf_nsfw/icons/obj/items/velvet_leech.dmi'
#define LEECH_ICON 'modular_ntf_nsfw/icons/obj/items/leech.dmi'
#define LEECH_VELVET_ICON 'modular_ntf_nsfw/icons/obj/items/velvet_leech.dmi'

// ---------------------------------------------------------------------------
// Wild leech rolls (adapted from the reference roll/spawn helpers)
// ---------------------------------------------------------------------------

/// Picks a wild leech type. Erotic variants only roll for humans who enabled
/// /datum/erp_preference/boolean/allow_horny_leeches.
/proc/roll_wild_leech_type(atom/location)
	if(!ishuman(location))
		return /obj/item/natural/worms/leech
	var/mob/living/carbon/human/H = location
	if(!H.has_erp_pref(/datum/erp_preference/boolean/allow_horny_leeches))
		return /obj/item/natural/worms/leech
	return pickweight(list(
		/obj/item/natural/worms/leech/erotic/basic = 45,
		/obj/item/natural/worms/leech/erotic/aphrodisiac = 20,
		/obj/item/natural/worms/leech/erotic/milky = 15,
		/obj/item/natural/worms/leech/erotic/burrowing = 15,
		/obj/item/natural/worms/leech/erotic/condom = 5,
	))

/// Spawns a wild leech. When [location] is a human, rolls against their
/// preferences and lets the leech try to latch onto a free intimate slot
/// (erotic leeches only, matching the reference's crawl-to-slot migration);
/// otherwise it is placed on the turf. Returns the spawned leech.
/proc/spawn_wild_leech(atom/location)
	var/leech_type = roll_wild_leech_type(location)
	var/turf/spawn_turf = get_turf(location)
	var/obj/item/natural/worms/leech/leech = new leech_type(spawn_turf)
	if(ishuman(location))
		var/mob/living/carbon/human/H = location
		leech.prepare_source_attachment(H)
	return leech

// ---------------------------------------------------------------------------
// Base leech: bloodsucking medical parasite (also usable on intimate slots)
// ---------------------------------------------------------------------------

/obj/item/natural/worms/leech
	name = "leech"
	desc = "A disgusting, blood-sucking parasite."
	icon = LEECH_ICON
	icon_state = "leech"
	w_class = WEIGHT_CLASS_TINY
	force = 0
	throwforce = 0
	item_flags = NOBLUDGEON
	/// Consistent leeches skip randomized lore (base/parasite/epileptic variants).
	var/consistent = FALSE
	/// Are we giving or receiving blood?
	var/giving = FALSE
	/// How much blood we suck per behavior tick.
	var/blood_sucking = 2
	/// How much toxin damage we heal per behavior tick.
	var/toxin_healing = 1.5
	/// Amount of blood we have stored.
	var/blood_storage = 0
	/// Maximum amount of blood we can store.
	var/blood_maximum = BLOOD_VOLUME_SURVIVE
	/// Generic reagent capacity (erotic variants use a much larger capacity).
	var/max_storage = 50
	/// Erotic leeches require allow_horny_leeches; the plain medical leech does not.
	var/requires_leech_consent = FALSE
	/// Slots this leech may use. Null means every intimate slot.
	var/list/valid_leech_slots = null
	/// How often the attached tick runs.
	var/behavior_interval = LEECH_BEHAVIOR_INTERVAL
	/// World.time of the next behavior tick.
	var/next_behavior_time = 0
	/// World.time of the next non-important feedback message.
	var/next_feedback_time = 0
	/// Whether process() releases the leech when is_full() becomes true.
	var/auto_detach_when_full = FALSE
	/// Host we are currently latched onto.
	var/mob/living/carbon/human/attached_host = null
	/// Slot we are currently latched onto.
	var/attached_slot = null
	/// Overlay vis_obj owned by the host while attached.
	var/atom/movable/vis_obj/leech_overlay/attachment_overlay = null

/obj/item/natural/worms/leech/Initialize(mapload, standard_lore = FALSE)
	. = ..()
	if(!standard_lore)
		apply_leech_lore()
	create_reagents(max_storage)

/obj/item/natural/worms/leech/Destroy()
	STOP_PROCESSING(SSobj, src)
	var/mob/living/carbon/human/H = attached_host
	attached_host = null
	attached_slot = null
	if(H && !QDELETED(H))
		H.on_leech_destroyed(src)
	if(attachment_overlay)
		var/atom/movable/vis_obj/leech_overlay/overlay = attachment_overlay
		attachment_overlay = null
		if(!QDELETED(overlay))
			qdel(overlay)
	return ..()

/obj/item/natural/worms/leech/examine(mob/user)
	. = ..()
	if(attached_host && attached_slot)
		var/label = lowertext(attached_host.get_leech_slot_label(attached_slot) || "body")
		. += span_notice("It is latched onto [attached_host]'s [label].")
		return
	if(istype(src, /obj/item/natural/worms/leech/erotic))
		var/fluid_ratio = reagents ? reagents.total_volume / max(1, reagents.maximum_volume) : 0
		switch(fluid_ratio)
			if(0.8 to INFINITY)
				. += span_love("[p_theyre(TRUE)] fat and engorged with fluids.")
			if(0.5 to 0.8)
				. += span_love("[p_theyre(TRUE)] well-fed.")
			if(0.1 to 0.5)
				. += span_love("[p_they(TRUE)] want[p_s()] a meal.")
			else
				. += span_love("[p_theyre(TRUE)] starved.")
		return
	if(reagents?.total_volume)
		var/fluid_ratio = reagents.total_volume / max(1, reagents.maximum_volume)
		switch(fluid_ratio)
			if(0.8 to INFINITY)
				. += span_love("[p_theyre(TRUE)] fat and engorged with fluids.")
			if(0.5 to 0.8)
				. += span_love("[p_theyre(TRUE)] well-fed.")
			if(0.1 to 0.5)
				. += span_love("[p_they(TRUE)] want[p_s()] a meal.")
			else
				. += span_love("[p_theyre(TRUE)] starved.")
		return
	switch(blood_storage / max(1, blood_maximum))
		if(0.8 to INFINITY)
			. += span_danger("[p_theyre(TRUE)] fat and engorged with blood.")
		if(0.5 to 0.8)
			. += span_danger("[p_theyre(TRUE)] well-fed.")
		if(0.1 to 0.5)
			. += span_warning("[p_they(TRUE)] want[p_s()] a meal.")
		else
			. += span_warning("[p_theyre(TRUE)] starved.")
	if(!giving)
		. += span_warning("[p_theyre(TRUE)] [pick("slurping", "sucking", "inhaling")].")
	else
		. += span_notice("[p_theyre(TRUE)] [pick("vomiting", "gorfing", "exhaling")].")

// ---- Item interaction -----------------------------------------------------

/obj/item/natural/worms/leech/preattack(atom/target, mob/user, params)
	if(istype(target, /obj/item/reagent_containers) && try_squeeze_into_container(target, user))
		return TRUE
	return FALSE

/obj/item/natural/worms/leech/attack(mob/living/M, mob/living/user)
	if(ishuman(M) && user)
		place_on_host(M, user)
		return TRUE
	return ..()

/obj/item/natural/worms/leech/proc/try_squeeze_into_container(atom/target, mob/user)
	if(!istype(target, /obj/item/reagent_containers))
		return FALSE
	var/obj/item/reagent_containers/container = target
	if(!container.reagents || !container.is_open_container())
		to_chat(user, span_warning("\The [container] needs to be open before I can squeeze anything into it."))
		return TRUE
	if(!reagents?.total_volume)
		to_chat(user, span_warning("\The [src] has no stored fluids to squeeze out."))
		return TRUE
	if(container.reagents.total_volume >= container.reagents.maximum_volume)
		to_chat(user, span_warning("\The [container] is full."))
		return TRUE
	var/transferred = reagents.trans_to(container.reagents, 5)
	if(!transferred)
		to_chat(user, span_warning("Nothing will fit into \the [container]."))
		return TRUE
	user.visible_message(span_notice("[user] squeezes some liquid out of [src] into [container]."), span_notice("I squeeze some liquid out of [src] into [container]."))
	return TRUE

/// Chest/groin click: shows the free exposed spots for the selected zone,
/// waits (Medicine skill shortens the wait), and latches onto the chosen spot.
/obj/item/natural/worms/leech/proc/place_on_host(mob/living/carbon/human/H, mob/living/user)
	if(!H || !user || QDELETED(H) || QDELETED(user))
		return FALSE
	if(H != user && !H.Adjacent(user))
		to_chat(user, span_warning("I need to be closer to [H]."))
		return FALSE
	var/zone = user.zone_selected
	if(!(zone in list(BODY_ZONE_CHEST, BODY_ZONE_PRECISE_GROIN)))
		to_chat(user, span_warning("[src] can only latch onto exposed skin on the chest or groin."))
		return FALSE
	if(!can_attach_to_host(H))
		to_chat(user, span_notice(get_refusal_message(H)))
		return FALSE
	var/list/spots = H.get_leech_spot_options(zone, valid_leech_slots)
	if(!length(spots))
		to_chat(user, span_notice("There is no free spot here for [src]."))
		return FALSE
	var/choice = tgui_input_list(user, "Where should [src] latch on?", "Leech", spots)
	if(!choice)
		return FALSE
	var/slot = H.get_leech_slot_from_label(choice)
	if(!slot)
		return FALSE
	return finish_placement(H, user, slot)

/obj/item/natural/worms/leech/proc/finish_placement(mob/living/carbon/human/H, mob/living/user, slot)
	if(QDELETED(H) || QDELETED(src) || QDELETED(user))
		return FALSE
	if(H != user && !H.Adjacent(user))
		to_chat(user, span_warning("I need to be closer to [H]."))
		return FALSE
	if(loc != user)
		to_chat(user, span_notice("I need to be holding [src] to place it."))
		return FALSE
	if(!can_attach_to_host(H) || !H.can_attach_leech_to_slot(slot))
		to_chat(user, span_notice("[src] cannot latch there."))
		return FALSE
	if(!do_after(user, get_placement_time(user), TRUE, H))
		return FALSE
	if(QDELETED(H) || QDELETED(src) || QDELETED(user))
		return FALSE
	if(H != user && !H.Adjacent(user))
		return FALSE
	if(loc != user)
		return FALSE
	if(!H.attach_leech(src, slot))
		to_chat(user, span_notice("There's already something in the desired location."))
		return FALSE
	var/label = lowertext(H.get_leech_slot_label(slot) || "body")
	if(H == user)
		user.visible_message(span_notice("[user] places [src] on [user.p_their()] [label]."), span_notice("I place [src] on my [label]."))
	else
		user.visible_message(span_notice("[user] places [src] on [H]'s [label]."), span_notice("I place [src] on [H]'s [label]."))
	return TRUE

/// 3 seconds untrained, down to 1 second with Medicine training.
/obj/item/natural/worms/leech/proc/get_placement_time(mob/living/user)
	var/skill = 0
	if(user?.skills)
		skill = user.skills.getPercent(SKILL_MEDICAL, SKILL_MEDICAL_MASTER)
	return clamp(LEECH_INTIMATE_PLACE_TIME_MAX - (LEECH_INTIMATE_PLACE_TIME_MAX - LEECH_INTIMATE_PLACE_TIME_MIN) * skill, LEECH_INTIMATE_PLACE_TIME_MIN, LEECH_INTIMATE_PLACE_TIME_MAX)

// ---- Attachment hooks -----------------------------------------------------

/// Preference / state gate. The plain leech only refuses the dead; erotic
/// leeches override this to require allow_horny_leeches and honor the
/// disconnected-player ERP preference.
/obj/item/natural/worms/leech/proc/can_attach_to_host(mob/living/carbon/human/H)
	if(!H || QDELETED(H) || H.stat == DEAD)
		return FALSE
	return TRUE

/obj/item/natural/worms/leech/proc/can_use_slot(mob/living/carbon/human/H, slot)
	if(valid_leech_slots && !(slot in valid_leech_slots))
		return FALSE
	return TRUE

/obj/item/natural/worms/leech/proc/get_refusal_message(mob/living/carbon/human/H)
	if(H && H.stat == DEAD)
		return "[src] cannot draw anything from the dead."
	return "[src] cannot find purchase."

/obj/item/natural/worms/leech/proc/get_lost_grip_message(label)
	return "[src] loses its grip and falls away from my [label]."

/obj/item/natural/worms/leech/proc/get_full_detach_message(label)
	return "The sated [src] falls off my [label]."

/// Wild spawn hook. Plain leeches stay on the turf; erotic leeches latch onto
/// a random free intimate slot if the host allows it.
/obj/item/natural/worms/leech/proc/prepare_source_attachment(mob/living/carbon/human/H)
	return FALSE

/obj/item/natural/worms/leech/proc/on_attached(mob/living/carbon/human/H, slot)
	attached_host = H
	attached_slot = slot
	next_behavior_time = world.time + behavior_interval
	forceMove(H)
	START_PROCESSING(SSobj, src)

/obj/item/natural/worms/leech/proc/on_detached(mob/living/carbon/human/H)
	clear_attachment_state()
	STOP_PROCESSING(SSobj, src)
	next_behavior_time = 0

/obj/item/natural/worms/leech/proc/on_host_deleted()
	clear_attachment_state()
	STOP_PROCESSING(SSobj, src)

/obj/item/natural/worms/leech/proc/clear_attachment_state()
	attached_host = null
	attached_slot = null

// ---- 10 second attachment tick --------------------------------------------

/obj/item/natural/worms/leech/process()
	if(!validate_attachment())
		return PROCESS_KILL
	if(world.time < next_behavior_time)
		return
	next_behavior_time = world.time + behavior_interval
	do_attachment_tick(attached_host, attached_slot)
	if(QDELETED(src) || !attached_host)
		return PROCESS_KILL
	if(auto_detach_when_full && is_full())
		var/mob/living/carbon/human/H = attached_host
		var/slot = attached_slot
		var/label = (H && slot) ? lowertext(H.get_leech_slot_label(slot) || "body") : "body"
		if(H && !QDELETED(H))
			H.detach_leech(src, null)
			if(H.stat != DEAD)
				to_chat(H, span_notice(get_full_detach_message(label)))
		return PROCESS_KILL
	return

/// Validates that our host, slot and consent are still valid. Detaches (dropping
/// the leech on the host's turf) when the host died, revoked consent, covered
/// the spot or lost the anatomy. Returns FALSE to stop processing.
/obj/item/natural/worms/leech/proc/validate_attachment()
	var/mob/living/carbon/human/H = attached_host
	if(!H || QDELETED(H) || loc != H || !attached_slot)
		if(H && !QDELETED(H))
			H.cleanup_leech_reference(src)
		clear_attachment_state()
		return FALSE
	if(!H.can_host_leech(src, attached_slot))
		var/slot = attached_slot
		var/label = lowertext(H.get_leech_slot_label(slot) || "body")
		var/was_dead = (H.stat == DEAD)
		H.detach_leech(src, null)
		if(!was_dead)
			to_chat(H, span_notice(get_lost_grip_message(label)))
		return FALSE
	return TRUE

/// Base behavior: drain or infuse blood and heal toxin damage. Erotic leeches
/// override this.
/obj/item/natural/worms/leech/proc/do_attachment_tick(mob/living/carbon/human/H, slot)
	if(!H || QDELETED(H))
		return
	var/label = lowertext(H.get_leech_slot_label(slot) || "body")
	if(giving)
		var/blood_given = min(BLOOD_VOLUME_NORMAL - H.get_blood_volume(), blood_storage, blood_sucking)
		if(blood_given > 0)
			H.adjust_blood_volume(blood_given)
			blood_storage = max(blood_storage - blood_given, 0)
		if(blood_storage <= 0 || H.get_blood_volume() >= BLOOD_VOLUME_MAXIMUM)
			H.detach_leech(src, null)
			if(H.stat != DEAD)
				to_chat(H, span_notice("[src] has given all it can and falls away from my [label]."))
		return
	if(H.get_blood_volume() <= LEECH_BLOOD_STOP_THRESHOLD)
		H.detach_leech(src, null)
		if(H.stat != DEAD)
			to_chat(H, span_warning("[src] lets go, unable to draw more blood."))
		return
	if(toxin_healing)
		H.adjustToxLoss(-toxin_healing)
	var/blood_extracted = min(blood_maximum - blood_storage, H.get_blood_volume() - LEECH_BLOOD_STOP_THRESHOLD, blood_sucking)
	blood_extracted = max(blood_extracted, 0)
	if(blood_extracted > 0)
		H.adjust_blood_volume(-blood_extracted)
		blood_storage += blood_extracted
	if(blood_storage >= blood_maximum || H.get_blood_volume() <= LEECH_BLOOD_STOP_THRESHOLD)
		H.detach_leech(src, null)
		if(H.stat != DEAD)
			to_chat(H, span_notice("[src] is full and falls away from my [label]."))

/obj/item/natural/worms/leech/proc/is_full()
	return blood_storage >= blood_maximum

/obj/item/natural/worms/leech/proc/get_attachment_overlay_icon()
	return LEECH_OVERLAY_ICON

// ---- Leech lore (ported from the reference apply_leech_lore) ---------------

/// LEECH LORE... Collect em all!
/obj/item/natural/worms/leech/proc/apply_leech_lore()
	if(consistent)
		return FALSE
	var/static/list/all_colors = list(
		"#8471a7" = 8,
		"#94ad6a" = 4,
		"#af995e" = 2,
		"#83a7b3" = 2,
		"#b88383" = 1,
		"#bc69b1" = 1,
	)
	var/static/list/all_adjectives = list(
		"blood-sucking" = 20,
		"disgusting" = 10,
		"vile" = 8,
		"repugnant" = 4,
		"revolting" = 4,
		"grotesque" = 4,
		"hideous" = 4,
		"stupid" = 2,
		"dumb" = 2,
		"demonic" = 1,
	)
	var/static/list/all_descs = list(
		"What a disgusting creature." = 10,
		"Fucking gross." = 5,
		"Slippery..." = 3,
		"So yummy and full of blood." = 3,
		"I love this leech!" = 2,
		"It is so beautiful." = 2,
		"I wish I was a leech." = 1,
	)
	var/list/possible_adjectives = all_adjectives.Copy()
	var/list/possible_descs = all_descs.Copy()
	var/list/adjectives = list()
	var/list/descs = list()
	var/evilness_rating = rand(1, MAX_LEECH_EVILNESS)
	switch(evilness_rating)
		if(MAX_LEECH_EVILNESS to INFINITY)
			color = "#dc4b4b"
			adjectives += pick("evil", "malevolent", "misanthropic")
			descs += span_danger("This one is bursting with hatred!")
		if(5)
			if(prob(3))
				adjectives += pick("average", "ordinary", "boring")
				descs += "This one is extremely boring to look at."
		if(1 to 4)
			adjectives += pick("pitiful", "pathetic", "depressing")
			descs += span_warning("This one yearns for nothing but death.")
		else
			var/adjective_amount = 1
			if(prob(5))
				adjective_amount = 3
			else if(prob(30))
				adjective_amount = 2
			for(var/i in 1 to adjective_amount)
				var/picked_adjective = pickweight(possible_adjectives)
				possible_adjectives -= picked_adjective
				adjectives += picked_adjective
				var/picked_desc = pickweight(possible_descs)
				possible_descs -= picked_desc
				descs += picked_desc
	toxin_healing = min(round((MAX_LEECH_EVILNESS - evilness_rating) / MAX_LEECH_EVILNESS * 2 * initial(toxin_healing), 0.1), 1)
	blood_sucking = max(round(evilness_rating / MAX_LEECH_EVILNESS * 2 * initial(blood_sucking), 0.1), 1)
	if(evilness_rating < MAX_LEECH_EVILNESS)
		color = pickweight(all_colors)
	if(length(adjectives))
		name = "[english_list(adjectives)] [name]"
	if(length(descs))
		desc = "[desc] [jointext(descs, " ")]"
	return TRUE

// ---- Medical parasite ------------------------------------------------------

/obj/item/natural/worms/leech/parasite
	name = "the parasite"
	desc = "A foul, wriggling creature. Known to suck whole villages of their blood, these rare freaks have been domesticated for medical purposes."
	icon_state = "parasite"
	color = null
	consistent = TRUE
	blood_sucking = 5
	toxin_healing = 3
	blood_storage = BLOOD_VOLUME_SURVIVE
	blood_maximum = BLOOD_VOLUME_BAD

/obj/item/natural/worms/leech/parasite/attack_self(mob/user)
	giving = !giving
	if(giving)
		user.visible_message(span_notice("[user] squeezes [src]."), span_notice("I squeeze [src]. It will now infuse blood."))
	else
		user.visible_message(span_notice("[user] squeezes [src]."), span_notice("I squeeze [src]. It will now extract blood."))

/// Spawner subtype matching the reference's wild leech: rolls a leech for the
/// turf/human and immediately replaces itself.
/obj/item/natural/worms/leech/wild/Initialize(mapload, standard_lore = FALSE)
	. = ..()
	spawn_wild_leech(loc)
	return INITIALIZE_HINT_QDEL

/// Reference flavour leech: silent, drains nothing, but still counts as a
/// leech for collection/medical purposes.
/obj/item/natural/worms/leech/propaganda
	name = "accursed leech"
	desc = "A leech like none other."
	icon_state = "leech"
	consistent = TRUE
	blood_sucking = 0
	toxin_healing = 0

// ---------------------------------------------------------------------------
// Erotic leeches
// ---------------------------------------------------------------------------

/obj/item/natural/worms/leech/erotic
	name = "love leech"
	desc = "A slick little leech drawn to intimate warmth."
	icon_state = "leech_alt"
	color = "#b86f86"
	consistent = TRUE
	requires_leech_consent = TRUE
	toxin_healing = 0
	max_storage = 500
	valid_leech_slots = list("penis", "vagina", "anus", "nipple_l", "nipple_r")
	auto_detach_when_full = TRUE
	/// Amount of host fluid (cum/milk) or produced milk per tick.
	var/fluid_sucking = LEECH_FLUID_SUCKING

/obj/item/natural/worms/leech/erotic/can_attach_to_host(mob/living/carbon/human/H)
	if(!..())
		return FALSE
	if(!H.has_erp_pref(/datum/erp_preference/boolean/allow_horny_leeches))
		return FALSE
	if(!H.client && H.is_disconnected_player_erp_body() && !H.allows_player_erp_while_disconnected())
		return FALSE
	return TRUE

/obj/item/natural/worms/leech/erotic/get_refusal_message(mob/living/carbon/human/H)
	if(H && H.stat == DEAD)
		return ..()
	if(H && !H.has_erp_pref(/datum/erp_preference/boolean/allow_horny_leeches))
		return "[src] slips away without latching on."
	if(H && !H.client && H.is_disconnected_player_erp_body() && !H.allows_player_erp_while_disconnected())
		return "[H] is away and does not allow ERP while disconnected."
	return ..()

/obj/item/natural/worms/leech/erotic/prepare_source_attachment(mob/living/carbon/human/H)
	if(!H || QDELETED(H) || !can_attach_to_host(H))
		return FALSE
	var/list/free_slots = H.get_free_leech_slots(valid_leech_slots)
	if(!length(free_slots))
		return FALSE
	return H.attach_leech(src, pick(free_slots))

/obj/item/natural/worms/leech/erotic/is_full()
	return reagents && reagents.total_volume >= reagents.maximum_volume

/// Base erotic tick: stimulation + a light sip of whatever cum/milk is in the
/// host's reagent holder. Variants call ..() or replace this.
/obj/item/natural/worms/leech/erotic/do_attachment_tick(mob/living/carbon/human/H, slot)
	stimulate_owner(H)
	drain_host_fluids(H, slot)
	if(prob(25))
		var/label = lowertext(H.get_leech_slot_label(slot) || "body")
		feedback(H, span_warning(pick(
			"[src] pulses softly against my [label].",
			"I feel [src] drink from my [label].",
			"Something slick tugs gently at my [label].",
		)))

/// Adds arousal and (for the ported orgasm system) orgasm progress. Uses the
/// sexcon teammate's stimulate_from_leech() when present and falls back to
/// adjust_arousal() on the old controller.
/obj/item/natural/worms/leech/erotic/proc/stimulate_owner(mob/living/carbon/human/H)
	if(!H || QDELETED(H) || H.stat == DEAD || !H.sexcon)
		return FALSE
	var/amount = rand(2, 4)
	var/orgasm_amount = rand(1, 3)
	if(hascall(H.sexcon, "stimulate_from_leech"))
		return call(H.sexcon, "stimulate_from_leech")(amount, orgasm_amount)
	H.sexcon.adjust_arousal(amount)
	return TRUE

/// Pulls up to fluid_sucking units of the slot-relevant fluid out of the host's
/// reagent holder and into the leech. NTF stores post-sex fluids in mob.reagents.
/obj/item/natural/worms/leech/erotic/proc/drain_host_fluids(mob/living/carbon/human/H, slot)
	if(!H || QDELETED(H) || !H.reagents || !reagents)
		return 0
	var/remaining = fluid_sucking
	var/list/fluids
	switch(slot)
		if("penis")
			fluids = list(/datum/reagent/consumable/nutriment/cum, /datum/reagent/consumable/nutriment/cum/girl)
		if("vagina")
			fluids = list(/datum/reagent/consumable/nutriment/cum/girl, /datum/reagent/consumable/nutriment/cum)
		if("anus")
			fluids = list(/datum/reagent/consumable/nutriment/cum, /datum/reagent/consumable/nutriment/cum/girl)
		if("nipple_l", "nipple_r")
			fluids = list(/datum/reagent/consumable/milk/human)
		else
			return 0
	var/drained = 0
	for(var/reagent_type in fluids)
		if(remaining <= 0)
			break
		var/space = reagents.maximum_volume - reagents.total_volume
		if(space <= 0)
			break
		var/available = H.reagents.get_reagent_amount(reagent_type)
		var/to_take = min(space, available, remaining)
		if(to_take <= 0)
			continue
		H.reagents.remove_reagent(reagent_type, to_take)
		reagents.add_reagent(reagent_type, to_take)
		remaining -= to_take
		drained += to_take
	return drained

/// Tops the host up toward a leech cap that is always kept below the reagent's
/// addiction / overdose threshold. Reads the total level so other sources count.
/obj/item/natural/worms/leech/erotic/proc/get_safe_reagent_cap(reagent_type, leech_cap)
	var/datum/reagent/reagent = GLOB.chemical_reagents_list[reagent_type]
	if(!reagent)
		return 0
	var/safe_cap = leech_cap
	if(reagent.addiction_threshold > 0)
		safe_cap = min(safe_cap, reagent.addiction_threshold - LEECH_REAGENT_SAFETY_MARGIN)
	if(reagent.overdose_threshold > 0)
		safe_cap = min(safe_cap, reagent.overdose_threshold - LEECH_REAGENT_SAFETY_MARGIN)
	return max(0, safe_cap)

/obj/item/natural/worms/leech/erotic/proc/top_up_reagent(mob/living/carbon/human/H, reagent_type, amount, leech_cap)
	if(!H?.reagents)
		return FALSE
	var/safe_cap = get_safe_reagent_cap(reagent_type, leech_cap)
	if(safe_cap <= 0)
		return FALSE
	var/current_amount = H.reagents.get_reagent_amount(reagent_type)
	if(current_amount >= safe_cap)
		return FALSE
	return H.reagents.add_reagent(reagent_type, min(amount, safe_cap - current_amount))

/obj/item/natural/worms/leech/erotic/proc/feedback(mob/living/carbon/human/H, message, important = FALSE)
	if(!H || QDELETED(H) || !message)
		return FALSE
	if(!important && world.time < next_feedback_time)
		return FALSE
	if(!important)
		next_feedback_time = world.time + LEECH_FEEDBACK_COOLDOWN
	to_chat(H, message)
	return TRUE

// ---- Rose/basic variant ----------------------------------------------------

/obj/item/natural/worms/leech/erotic/basic
	name = "rose leech"
	desc = "A muted rose leech that latches onto intimate flesh and drinks what it can."

// ---- Velvet variant: harmless pleasure, never releases because of fullness --

/obj/item/natural/worms/leech/erotic/velvet
	name = "velvet leech"
	desc = "A soft pink leech bred for pleasure. It is harmless: it never drinks blood, only latches onto a nipple or the groin and teases it until someone pulls it off."
	icon = LEECH_VELVET_ICON
	icon_state = "velvet_leech"
	color = null
	fluid_sucking = LEECH_FLUID_SUCKING / 4
	// "Never auto-detaches" refers to being pulled off by hand: it still lets go
	// if the host dies, revokes consent, or the spot is no longer available.
	auto_detach_when_full = FALSE

/obj/item/natural/worms/leech/erotic/velvet/get_attachment_overlay_icon()
	return LEECH_VELVET_OVERLAY_ICON

/obj/item/natural/worms/leech/erotic/velvet/do_attachment_tick(mob/living/carbon/human/H, slot)
	stimulate_owner(H)
	drain_host_fluids(H, slot)
	var/label = lowertext(H.get_leech_slot_label(slot) || "body")
	feedback(H, span_love(pick(
		"[src] nuzzles warmly against my [label].",
		"[src] gives my [label] a slow, velvety squeeze.",
		"A soft little suckle from [src] sends a shiver through me.",
		"[src] ripples gently over my [label].",
	)))

// ---- Aphrodisiac variant ---------------------------------------------------

/obj/item/natural/worms/leech/erotic/aphrodisiac
	name = "aphrodisiac leech"
	desc = "A hot magenta leech with a faintly sweet chemical sheen."
	color = "#ff3fb4"

/obj/item/natural/worms/leech/erotic/aphrodisiac/do_attachment_tick(mob/living/carbon/human/H, slot)
	// Respect the legacy "Aphrodisiacs" toggle (SEXPREF_APHRO): the leech still
	// stimulates on its own, but it does not dose a host who opted out.
	if(leech_allows_aphrodisiac_effects(H))
		top_up_reagent(H, /datum/reagent/consumable/aphrodisiac, LEECH_APHRO_AMOUNT, LEECH_APHRO_CAP)
	return ..()

// ---- Milky variant ---------------------------------------------------------

/obj/item/natural/worms/leech/erotic/milky
	name = "milky leech"
	desc = "A cream-white leech that seeks nipples and coaxes milk to flow."
	color = "#fff0d5"
	valid_leech_slots = list("nipple_l", "nipple_r")

/obj/item/natural/worms/leech/erotic/milky/can_attach_to_host(mob/living/carbon/human/H)
	if(!..())
		return FALSE
	if(!H.has_erp_pref(/datum/erp_preference/boolean/allow_forced_lactation))
		return FALSE
	return H.sexcon_has_breasts(TRUE)

/obj/item/natural/worms/leech/erotic/milky/get_refusal_message(mob/living/carbon/human/H)
	if(H && H.has_erp_pref(/datum/erp_preference/boolean/allow_horny_leeches) && !H.has_erp_pref(/datum/erp_preference/boolean/allow_forced_lactation))
		return "[src] will not latch on; [H] does not allow forced lactation."
	return ..()

/// NTF has no lactation_inducer/breast milk reservoir to drain. The leech
/// "produces" the milk it draws: it fills its own reagents with milk/human at
/// fluid_sucking per tick while allow_forced_lactation is enabled.
/obj/item/natural/worms/leech/erotic/milky/proc/produce_milk(mob/living/carbon/human/H)
	if(!reagents)
		return 0
	var/space = reagents.maximum_volume - reagents.total_volume
	if(space <= 0)
		return 0
	var/amount = min(space, fluid_sucking)
	if(amount <= 0)
		return 0
	reagents.add_reagent(/datum/reagent/consumable/milk/human, amount)
	return amount

/obj/item/natural/worms/leech/erotic/milky/do_attachment_tick(mob/living/carbon/human/H, slot)
	var/label = lowertext(H.get_leech_slot_label(slot) || "body")
	if(!H.has_erp_pref(/datum/erp_preference/boolean/allow_forced_lactation) || !H.sexcon_has_breasts(TRUE))
		H.detach_leech(src, null)
		if(H.stat != DEAD)
			to_chat(H, span_notice("[src] slips off my [label], unable to draw milk."))
		return
	stimulate_owner(H)
	produce_milk(H)
	if(prob(25))
		feedback(H, span_love("[src] kneads softly at my [label], drawing milk into itself."))

/obj/item/natural/worms/leech/erotic/milky/get_full_detach_message(label)
	return "The milk-heavy [src] slips off my [label]."

// ---- Burrowing variant -----------------------------------------------------

/obj/item/natural/worms/leech/erotic/burrowing
	name = "burrowing leech"
	desc = "A dark violet leech that pushes deeper once it finds a soft opening."
	color = "#4b236c"
	valid_leech_slots = list("vagina", "anus")
	/// 0 = surface/outer, 1 = settled deeper (approximates body storage layers).
	var/depth = 0
	/// World.time of the next egg attempt once deep.
	var/next_egg_time = 0

/obj/item/natural/worms/leech/erotic/burrowing/on_detached(mob/living/carbon/human/H)
	. = ..()
	depth = 0
	next_egg_time = 0

/obj/item/natural/worms/leech/erotic/burrowing/do_attachment_tick(mob/living/carbon/human/H, slot)
	var/label = lowertext(H.get_leech_slot_label(slot) || "body")
	if(depth <= 0)
		if(prob(65))
			depth = 1
			feedback(H, span_love("[src] pushes itself deeper into my [label]."), TRUE)
		else
			feedback(H, span_love("[src] squirms insistently against my [label]."))
		return
	stimulate_owner(H)
	drain_host_fluids(H, slot)
	if(world.time >= next_egg_time)
		if(try_lay_leech_egg(H, slot))
			next_egg_time = world.time + LEECH_EGG_INTERVAL
		else
			next_egg_time = world.time + 30 SECONDS
	if(prob(25))
		feedback(H, span_warning("[src] pulses deep inside my [label]."))

/// Requires both oviposition and breeding consent, adapted from the reference
/// can_lay_leech_egg (which also checked organ pregnancy support).
/obj/item/natural/worms/leech/erotic/burrowing/proc/can_lay_leech_egg(mob/living/carbon/human/H, slot = null)
	if(!H || QDELETED(H) || H.stat == DEAD)
		return FALSE
	if(!slot)
		slot = attached_slot
	if(!(slot in list("vagina", "anus")))
		return FALSE
	if(!H.has_erp_pref(/datum/erp_preference/boolean/allow_mob_oviposition))
		return FALSE
	if(!H.has_erp_pref(/datum/erp_preference/boolean/allow_mob_breeding))
		return FALSE
	return TRUE

/// Lays a timed /obj/item/leech_egg. allow_inside_hatching decides whether the
/// egg is kept in the host and hatches there (otherwise it is laid on the floor
/// immediately and hatches outside). Host death/deletion also drops eggs.
/obj/item/natural/worms/leech/erotic/burrowing/proc/try_lay_leech_egg(mob/living/carbon/human/H, slot)
	if(!can_lay_leech_egg(H, slot))
		return FALSE
	var/label = lowertext(H.get_leech_slot_label(slot) || "body")
	if(H.has_erp_pref(/datum/erp_preference/boolean/allow_inside_hatching))
		if(LAZYLEN(H.leech_eggs) >= LEECH_MAX_HOST_EGGS)
			feedback(H, span_notice("[src] squirms restlessly; my [label] feels too full for another egg."))
			return FALSE
		var/obj/item/leech_egg/egg = new(H, H, TRUE)
		egg.egg_slot = slot
		H.add_leech_egg(egg)
		feedback(H, span_love("[src] leaves a small egg deep in my [label]."), TRUE)
		return TRUE
	var/turf/drop_turf = get_turf(H)
	if(!drop_turf)
		return FALSE
	var/obj/item/leech_egg/laid_egg = new(drop_turf)
	laid_egg.egg_slot = slot
	feedback(H, span_love("[src] lays a small egg; it slips out of my [label] and drops to the floor."), TRUE)
	return TRUE

/obj/item/natural/worms/leech/erotic/burrowing/get_full_detach_message(label)
	return "The engorged [src] oozes out of my [label], too full to stay."

// ---- Condom variant --------------------------------------------------------

/obj/item/natural/worms/leech/erotic/condom
	name = "condom leech"
	desc = "A glossy black-blue leech that sheathes a penis and drinks during sex."
	color = "#10182f"
	valid_leech_slots = list("penis")

/obj/item/natural/worms/leech/erotic/condom/on_attached(mob/living/carbon/human/H, slot)
	. = ..()
	if(H)
		RegisterSignal(H, COMSIG_CAME_INTO, PROC_REF(on_wearer_came_into))
		RegisterSignal(H, COMSIG_CAME_INTO_BY, PROC_REF(on_wearer_came_into_by))
		RegisterSignal(H, COMSIG_CAME_ONTO, PROC_REF(on_wearer_came_onto))
		RegisterSignal(H, COMSIG_CAME_ONTO_BY, PROC_REF(on_wearer_came_onto_by))

/obj/item/natural/worms/leech/erotic/condom/on_detached(mob/living/carbon/human/H)
	if(H && !QDELETED(H))
		UnregisterSignal(H, list(COMSIG_CAME_INTO, COMSIG_CAME_INTO_BY, COMSIG_CAME_ONTO, COMSIG_CAME_ONTO_BY))
	return ..()

/obj/item/natural/worms/leech/erotic/condom/on_host_deleted()
	if(attached_host && !QDELETED(attached_host))
		UnregisterSignal(attached_host, list(COMSIG_CAME_INTO, COMSIG_CAME_INTO_BY, COMSIG_CAME_ONTO, COMSIG_CAME_ONTO_BY))
	return ..()

/obj/item/natural/worms/leech/erotic/condom/Destroy()
	if(attached_host && !QDELETED(attached_host))
		UnregisterSignal(attached_host, list(COMSIG_CAME_INTO, COMSIG_CAME_INTO_BY, COMSIG_CAME_ONTO, COMSIG_CAME_ONTO_BY))
	return ..()

/// The condom drinks on climax, not on a timer (reference has no tick behavior).
/obj/item/natural/worms/leech/erotic/condom/do_attachment_tick(mob/living/carbon/human/H, slot)
	return

/obj/item/natural/worms/leech/erotic/condom/get_full_detach_message(label)
	return "The swollen [src] slips off, unable to hold any more."

/obj/item/natural/worms/leech/erotic/condom/proc/get_cum_reagent_type(mob/living/carbon/human/H)
	if(H?.sexcon && H.sexcon.can_use_testicles())
		return /datum/reagent/consumable/nutriment/cum
	return /datum/reagent/consumable/nutriment/cum/girl

/// COMSIG_CAME_INTO: cum_into() sends the signal right before adding the cum
/// reagent to [filled]. A 0-delay callback pulls that reagent out of the
/// receiver and into the leech, so the load is caught instead of spilling.
/obj/item/natural/worms/leech/erotic/condom/proc/on_wearer_came_into(datum/source, mob/living/filled)
	SIGNAL_HANDLER
	if(QDELETED(src) || !attached_host || attached_slot != "penis")
		return
	if(istype(filled) && !QDELETED(filled))
		addtimer(CALLBACK(src, PROC_REF(absorb_from_receiver), filled), 0, TIMER_UNIQUE)
	else
		absorb_cum_directly()

/obj/item/natural/worms/leech/erotic/condom/proc/on_wearer_came_into_by(datum/source, mob/living/target)
	SIGNAL_HANDLER
	if(QDELETED(src) || !attached_host || attached_slot != "penis")
		return
	absorb_cum_directly()

/// COMSIG_CAME_ONTO (and its _BY fallback): cum_onto() only creates a decal, so
/// the condom simply absorbs the equivalent fluid into itself. The cosmetic
/// decal is still created by sexcon; that is a base sexcon limitation.
/obj/item/natural/worms/leech/erotic/condom/proc/on_wearer_came_onto(datum/source, mob/living/blame_mob)
	SIGNAL_HANDLER
	if(QDELETED(src) || !attached_host || attached_slot != "penis")
		return
	absorb_cum_directly()

/obj/item/natural/worms/leech/erotic/condom/proc/on_wearer_came_onto_by(datum/source, mob/living/target)
	SIGNAL_HANDLER
	if(QDELETED(src) || !attached_host || attached_slot != "penis")
		return
	absorb_cum_directly()

/// Pulls the just-added cum reagent out of [filled] (deferred one tick because
/// cum_into adds it after sending the signal). Detaches when full.
/obj/item/natural/worms/leech/erotic/condom/proc/absorb_from_receiver(mob/living/filled)
	if(QDELETED(src) || QDELETED(filled) || !filled.reagents || !attached_host || attached_slot != "penis")
		return
	var/mob/living/carbon/human/H = attached_host
	if(QDELETED(H) || H.stat == DEAD || !reagents)
		return
	if(is_full())
		H.detach_leech(src, null)
		return
	var/cum_type = get_cum_reagent_type(H)
	var/space = reagents.maximum_volume - reagents.total_volume
	var/available = filled.reagents.get_reagent_amount(cum_type)
	var/to_take = min(space, available, LEECH_SEX_DRAIN_AMOUNT)
	if(to_take <= 0)
		return
	filled.reagents.remove_reagent(cum_type, to_take)
	reagents.add_reagent(cum_type, to_take)
	feedback(H, span_love("[src] tightens and drinks the climax before it can spill."), TRUE)
	if(is_full())
		H.detach_leech(src, null)

/// Absorbs a climax that was sent as COMSIG_CAME_ONTO/_BY (no receiver reagent
/// exists in that path). Detaches when full.
/obj/item/natural/worms/leech/erotic/condom/proc/absorb_cum_directly()
	if(QDELETED(src) || !attached_host || attached_slot != "penis" || !reagents)
		return
	var/mob/living/carbon/human/H = attached_host
	if(QDELETED(H) || H.stat == DEAD)
		return
	if(is_full())
		H.detach_leech(src, null)
		return
	var/space = reagents.maximum_volume - reagents.total_volume
	var/to_add = min(space, LEECH_SEX_DRAIN_AMOUNT)
	if(to_add <= 0)
		return
	reagents.add_reagent(get_cum_reagent_type(H), to_add)
	feedback(H, span_love("[src] drinks the climax before it can spill."), TRUE)
	if(is_full())
		H.detach_leech(src, null)

// ---------------------------------------------------------------------------
// Leech egg (timed hatch approximation of the reference oviposition egg)
// ---------------------------------------------------------------------------

/obj/item/leech_egg
	name = "leech egg"
	desc = "A small, rubbery egg, warm to the touch. Something wet moves inside."
	icon = 'icons/obj/items/food/packaged.dmi'
	icon_state = "egg"
	color = "#e7a9c2"
	w_class = WEIGHT_CLASS_TINY
	force = 0
	throwforce = 0
	/// Host carrying this egg, or null when it is lying out in the world.
	var/mob/living/carbon/human/host = null
	/// Slot the parent burrowing leech was in when the egg was laid.
	var/egg_slot = null
	/// Whether this egg is allowed to hatch inside its host.
	var/hatch_inside = FALSE
	/// Timer id for the hatch callback.
	var/hatch_timer = null

/obj/item/leech_egg/Initialize(mapload, mob/living/carbon/human/new_host, inside = FALSE)
	. = ..()
	host = new_host
	hatch_inside = inside && host
	hatch_timer = addtimer(CALLBACK(src, PROC_REF(hatch)), LEECH_EGG_HATCH_TIME, TIMER_STOPPABLE)

/obj/item/leech_egg/examine(mob/user)
	. = ..()
	. += span_notice("It is warm and faintly twitching.")

/obj/item/leech_egg/Destroy()
	if(hatch_timer)
		deltimer(hatch_timer)
		hatch_timer = null
	if(host && !QDELETED(host))
		host.remove_leech_egg(src)
	host = null
	return ..()

/// Host died or dropped us: keep the timer running, but hatch outside from now on.
/obj/item/leech_egg/proc/on_host_gone()
	if(host && (src in host.leech_eggs))
		host.remove_leech_egg(src)
	host = null
	hatch_inside = FALSE

/// Host is being deleted: stop the timer and clear the host link. The egg itself
/// is deleted with the host's contents.
/obj/item/leech_egg/proc/on_host_deleted()
	if(hatch_timer)
		deltimer(hatch_timer)
		hatch_timer = null
	host = null
	hatch_inside = FALSE

/obj/item/leech_egg/proc/hatch()
	hatch_timer = null
	if(QDELETED(src))
		return
	var/mob/living/carbon/human/H = host
	var/inside = hatch_inside && H && !QDELETED(H) && loc == H && (src in H.leech_eggs) && H.stat != DEAD
	// allow_inside_hatching can be revoked between laying and hatching.
	if(inside && !H.has_erp_pref(/datum/erp_preference/boolean/allow_inside_hatching))
		inside = FALSE
	if(inside)
		var/slot = egg_slot
		H.remove_leech_egg(src)
		hatch_inside = FALSE
		var/turf/drop_turf = get_turf(H)
		var/obj/item/natural/worms/leech/erotic/burrowing/hatchling = new(H)
		var/attached = FALSE
		if(H.has_erp_pref(/datum/erp_preference/boolean/allow_horny_leeches))
			var/list/free_slots = H.get_free_leech_slots(list("vagina", "anus"))
			if(length(free_slots))
				var/chosen_slot = (slot in free_slots) ? slot : pick(free_slots)
				attached = H.attach_leech(hatchling, chosen_slot)
		if(attached)
			H.visible_message(span_love("A tiny leech hatches inside [H] and latches on!"), span_love("Something tiny and slick hatches inside me and latches on!"))
		else
			if(drop_turf)
				hatchling.forceMove(drop_turf)
			else
				hatchling.moveToNullspace()
			H.visible_message(span_love("A tiny leech wriggles out of [H] and drops to the floor!"), span_love("A tiny leech wriggles out of me and drops to the floor!"))
	else
		var/turf/drop_turf = get_turf(src)
		if(drop_turf)
			new /obj/item/natural/worms/leech/erotic/burrowing(drop_turf)
			if(H && !QDELETED(H) && loc == H)
				H.visible_message(span_love("A tiny leech wriggles out of [H] and drops to the floor!"), span_love("A tiny leech wriggles out of me and drops to the floor!"))
			else
				visible_message(span_notice("A tiny leech wriggles out of [src]!"))
	qdel(src)

#undef LEECH_VELVET_ICON
#undef LEECH_ICON
#undef LEECH_VELVET_OVERLAY_ICON
#undef LEECH_OVERLAY_ICON
#undef LEECH_INTIMATE_PLACE_TIME_MIN
#undef LEECH_INTIMATE_PLACE_TIME_MAX
#undef LEECH_BLOOD_STOP_THRESHOLD
#undef LEECH_FLUID_SUCKING
#undef LEECH_SEX_DRAIN_AMOUNT
#undef LEECH_MAX_HOST_EGGS
#undef LEECH_EGG_HATCH_TIME
#undef LEECH_EGG_INTERVAL
#undef LEECH_REAGENT_SAFETY_MARGIN
#undef LEECH_APHRO_CAP
#undef LEECH_APHRO_AMOUNT
#undef LEECH_FEEDBACK_COOLDOWN
#undef LEECH_BEHAVIOR_INTERVAL
#undef MAX_LEECH_EVILNESS
