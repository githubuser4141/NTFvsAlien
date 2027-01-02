// Weariness / Undoing aftermath tracks, climax quality, rough marks, the
// Come Undone preference effects, and Public Risk kink stress.
//
// Reference paths:
//   J:\Gaming\SS13\rivermist-ref\modular_rmh\modular\aftermath\aftermath_tracks.dm
//   J:\Gaming\SS13\rivermist-ref\modular_rmh\modular\aftermath\aftermath_weariness.dm
//   J:\Gaming\SS13\rivermist-ref\modular_rmh\modular\aftermath\aftermath_undoing.dm
//   J:\Gaming\SS13\rivermist-ref\modular_rmh\modular\aftermath\aftermath_prefs.dm
//   J:\Gaming\SS13\rivermist-ref\code\datums\components\arousal.dm
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\kinks\public_risk.dm
//
// NTF has no reference /datum/component/arousal, so the two ladders live on a
// lazy /datum/nsfw_aftermath datum owned by the persistent /datum/sex_controller
// and are ticked from process_sexcon(). Status effects are namespaced
// /datum/status_effect/nsfw_*; they reuse the base game's screen_alert.dmi
// states (no new icons) and the base status-effect alert system.
//
// Deliberately not ported because NTF lacks the underlying systems:
//   * Roguetown attributes/actionspeed/effectedstats and HUD stressies.
//   * Nymphomania/lovefiend leeway and the breaking-point addiction quirk.
//   * Phobia rolls, cumbrained haze/slurring, and masochist/lovefiend quirks.
//     Rough Play (enabled) stands in for the "pain feels good" branch.
//   * Weak-kneed no-jump trait (NTF has no jump system); its running-buckle
//     effect is kept.

/datum/sex_controller
	/// Lazy aftermath state; created on the first climax.
	var/datum/nsfw_aftermath/aftermath
	/// Most recent pain received, used for rush/quality heuristics.
	var/last_received_pain_amt = 0
	/// World.time at which that pain was last received.
	var/last_received_pain_time = 0

/// Snapshot of the state around one climax, built before after_ejaculation()
/// resets arousal/edging. NTF's old action API has no performer argument on the
/// ejaculation hooks, so the instigator is the most recent incoming actor while
/// CLENCH_INCOMING_WINDOW is still open.
/datum/nsfw_aftermath_context
	var/datum/sex_action/action
	var/mob/living/instigator
	var/was_receiving = FALSE
	var/takes_pace = FALSE
	var/applied_force = SEX_FORCE_MID
	var/applied_speed = SEX_SPEED_MID
	var/pre_edging = 0
	var/pre_arousal = 0
	var/pain = 0
	var/partnered = FALSE
	var/pattern_active = FALSE
	var/pattern_focus = FALSE
	var/sources = NONE
	/// Climax quality event chosen by pick_climax_stress_event().
	var/quality_event

// ---- The aftermath holder ------------------------------------------------------

/datum/nsfw_aftermath
	var/mob/living/owner
	var/datum/sex_controller/controller
	var/datum/nsfw_aftermath_track/weariness/weariness
	var/datum/nsfw_aftermath_track/undoing/undoing
	/// TRUE once this body has climaxed under the aftermath system.
	var/has_climaxed = FALSE
	/// World.time of the last processed climax.
	var/last_climax_time = 0
	/// Whether the last climax was harsh (had any undoing source).
	var/last_climax_harsh = FALSE
	/// Bitfield of NSFW_UNDOING_SOURCE_* for the last climax.
	var/last_climax_sources = NONE
	/// World.time of the last aftercare hug.
	var/last_aftercare_time = 0
	/// World.time of the last edging-overstimulation application.
	var/last_overstimulation_time = 0
	/// Throttles repeat aftermath act-line messages.
	var/last_act_line_time = 0

/datum/nsfw_aftermath/New(mob/living/new_owner, datum/sex_controller/new_controller)
	owner = new_owner
	controller = new_controller
	if(owner)
		RegisterSignal(owner, COMSIG_LIVING_POST_FULLY_HEAL, PROC_REF(on_fully_healed))

/datum/nsfw_aftermath/Destroy(force)
	if(owner && !QDELETED(owner))
		UnregisterSignal(owner, COMSIG_LIVING_POST_FULLY_HEAL)
		clear_aftermath_state()
	else
		QDEL_NULL(weariness)
		QDEL_NULL(undoing)
	owner = null
	controller = null
	return ..()

/// Full healing clears both ladders and the standalone aftereffects, like the
/// reference on_fully_healed(HEAL_STATUS) path.
/datum/nsfw_aftermath/proc/on_fully_healed(datum/source, admin_revive)
	SIGNAL_HANDLER
	clear_aftermath_state()

/datum/nsfw_aftermath/proc/clear_aftermath_state()
	if(owner && !QDELETED(owner))
		owner.remove_status_effect(/datum/status_effect/nsfw_afterglow)
		owner.remove_status_effect(/datum/status_effect/nsfw_weariness_mark)
		owner.remove_status_effect(/datum/status_effect/nsfw_undoing_mark)
		owner.remove_status_effect(/datum/status_effect/nsfw_mob_fucked)
		owner.remove_status_effect(/datum/status_effect/nsfw_edging_overstimulation)
	QDEL_NULL(weariness)
	QDEL_NULL(undoing)
	last_climax_harsh = FALSE
	last_climax_sources = NONE

/datum/nsfw_aftermath/proc/get_or_create_weariness()
	if(!weariness || QDELETED(weariness))
		weariness = new /datum/nsfw_aftermath_track/weariness(src)
	return weariness

/datum/nsfw_aftermath/proc/get_or_create_undoing()
	if(!undoing || QDELETED(undoing))
		undoing = new /datum/nsfw_aftermath_track/undoing(src)
	return undoing

/// Bars for MobInteraction: one entry per non-empty ladder.
/datum/nsfw_aftermath/proc/get_ui_bars()
	var/list/bars = list()
	if(weariness && !QDELETED(weariness))
		var/list/bar = weariness.get_ui_data()
		if(bar)
			bars += list(bar)
	if(undoing && !QDELETED(undoing))
		var/list/bar = undoing.get_ui_data()
		if(bar)
			bars += list(bar)
	return bars

// ---- One ladder track ----------------------------------------------------------

/datum/nsfw_aftermath_track
	var/name = "Aftermath"
	var/datum/nsfw_aftermath/aftermath
	/// Meter value, 0 to max_strain.
	var/strain = 0
	var/max_strain = 100
	var/decay_per_minute = 1
	var/last_decay = 0
	/// Current step of the ladder; 0 shows nothing.
	var/tier = 0
	/// Status effect of the current step.
	var/datum/status_effect/nsfw_aftermath/effect
	/// Steps of the ladder, mildest first, with the strain where each begins/ends.
	var/list/tier_effects
	var/list/tier_starts
	var/list/tier_ends
	/// Told to the owner when the last step fades.
	var/faded_text

/datum/nsfw_aftermath_track/New(datum/nsfw_aftermath/new_aftermath)
	aftermath = new_aftermath
	last_decay = world.time

/datum/nsfw_aftermath_track/Destroy(force)
	if(effect && !QDELETED(effect))
		qdel(effect)
	effect = null
	aftermath = null
	return ..()

/datum/nsfw_aftermath_track/proc/get_owner()
	return aftermath ? aftermath.owner : null

/// Adds strain from one climax. The ladder climbs at most one step at a time,
/// however much is added.
/datum/nsfw_aftermath_track/proc/add_strain(amount)
	if(!isnum(amount) || amount <= 0)
		return strain
	settle()
	strain = min(strain + amount, max_strain)
	if(tier + 2 <= length(tier_starts))
		strain = min(strain, get_threshold(tier_starts[tier + 2]) - 1)
	update_tier()
	return strain

/// Takes strain away at once (aftercare, admin, tests).
/datum/nsfw_aftermath_track/proc/ease(amount)
	if(!isnum(amount))
		return strain
	settle()
	strain = max(strain - amount, 0)
	update_tier()
	return strain

/// Takes off what has faded since the last call, scaled by rest.
/datum/nsfw_aftermath_track/proc/settle()
	var/minutes = (world.time - last_decay) / (1 MINUTES)
	last_decay = world.time
	if(strain <= 0)
		return strain
	if(minutes <= 0)
		return strain
	strain = max(strain - minutes * decay_per_minute * get_rest_multiplier(), 0)
	update_tier()
	return strain

/// Lying down and sleeping ease the ladders faster, unless an act is running.
/datum/nsfw_aftermath_track/proc/get_rest_multiplier()
	var/mob/living/owner = get_owner()
	if(!owner || QDELETED(owner))
		return 1
	if(owner.sex_scene && !QDELETED(owner.sex_scene) && length(owner.sex_scene.get_actions_involving(owner)))
		return 1
	if(owner.IsSleeping())
		return NSFW_AFTERMATH_SLEEP_MULT
	if(owner.lying_angle)
		return NSFW_AFTERMATH_LYING_MULT
	return 1

/// NTF has no nymphomania trait, so the reference leeway is zero.
/datum/nsfw_aftermath_track/proc/get_threshold(value)
	return value

/datum/nsfw_aftermath_track/proc/update_tier()
	// Something else removed the effect (admin, full heal): the strain goes too.
	if(tier && (!effect || QDELETED(effect)))
		strain = 0
	var/new_tier = tier
	while(new_tier < length(tier_starts) && strain >= get_threshold(tier_starts[new_tier + 1]))
		new_tier++
	while(new_tier > 0 && (strain <= 0 || strain <= get_threshold(tier_ends[new_tier])))
		new_tier--
	if(new_tier != tier)
		set_tier(new_tier)

/datum/nsfw_aftermath_track/proc/set_tier(new_tier)
	var/climbing = new_tier > tier
	tier = new_tier
	if(effect && !QDELETED(effect))
		qdel(effect)
	effect = null
	var/mob/living/owner = get_owner()
	if(!owner || QDELETED(owner))
		return
	if(!tier)
		if(length(faded_text))
			to_chat(owner, span_notice(faded_text))
		return
	var/effect_type = tier_effects[tier]
	if(!effect_type)
		return
	owner.remove_status_effect(effect_type)
	effect = owner.apply_status_effect(effect_type)
	if(climbing && effect?.onset_text)
		to_chat(owner, span_love(effect.onset_text))

/// Current step's status effect, or null.
/datum/nsfw_aftermath_track/proc/get_effect()
	if(!effect || QDELETED(effect))
		return null
	return effect

/// One bar for the UI, or null while empty.
/datum/nsfw_aftermath_track/proc/get_ui_data()
	if(strain <= 0)
		return null
	var/datum/status_effect/nsfw_aftermath/current = get_effect()
	var/obj/alert = current ? current.linked_alert : null
	return list(
		"name" = alert ? alert.name : name,
		"tip" = alert ? alert.desc : null,
		"pct" = clamp(strain / max_strain * 100, 0, 100),
		"harsh" = istype(src, /datum/nsfw_aftermath_track/undoing),
	)

/datum/nsfw_aftermath_track/weariness
	name = "Weariness"
	max_strain = NSFW_WEARINESS_MAX
	decay_per_minute = NSFW_WEARINESS_DECAY_PER_MINUTE
	tier_effects = list(
		/datum/status_effect/nsfw_aftermath/tender,
		/datum/status_effect/nsfw_aftermath/loinspent,
		/datum/status_effect/nsfw_aftermath/worn_out,
	)
	tier_starts = list(20, 45, 80)
	tier_ends = list(8, 28, 58)
	faded_text = "The last of the soreness fades. I feel rested again."

/datum/nsfw_aftermath_track/undoing
	name = "Undoing"
	max_strain = NSFW_UNDOING_MAX
	decay_per_minute = NSFW_UNDOING_DECAY_PER_MINUTE
	tier_effects = list(
		/datum/status_effect/nsfw_aftermath/reeling,
		/datum/status_effect/nsfw_aftermath/cumbrained,
		/datum/status_effect/nsfw_aftermath/cumbrained/orgasmbroken,
	)
	tier_starts = list(14, 40, 65)
	tier_ends = list(5, 24, 44)
	faded_text = "My head clears. I feel like myself again."

// ---- Controller-side climax handling -------------------------------------------

/datum/sex_controller/proc/get_or_create_aftermath()
	if(!aftermath || QDELETED(aftermath))
		aftermath = new /datum/nsfw_aftermath(user, src)
	return aftermath

/// TRUE when this body belongs to a player, including an SSD player body.
/mob/living/proc/nsfw_is_player_sex_partner()
	if(client || is_disconnected_player_erp_body())
		return TRUE
	if(islist(cached_erp_preferences) && length(cached_erp_preferences))
		return TRUE
	// NTF's ERP-involved AI are simple animals. Other carbon bodies (including
	// clientless SSD/test bodies) follow player rules instead of monster rules.
	if(istype(src, /mob/living/simple_animal))
		return FALSE
	return TRUE

/// AI bodies do not accumulate weariness (reference: AI mobs do not tire).
/mob/living/proc/nsfw_is_ai_body()
	if(client || is_disconnected_player_erp_body())
		return FALSE
	if(islist(cached_erp_preferences) && length(cached_erp_preferences))
		return FALSE
	return istype(src, /mob/living/simple_animal)

/// Sex driven by this instigator is hostile: AI bodies always, players only in
/// combat intent (NTF's combat-mode equivalent, per the clench port).
/mob/living/proc/nsfw_is_hostile_sex_instigator()
	if(!nsfw_is_player_sex_partner())
		return TRUE
	return a_intent == INTENT_HARM

/// TRUE when this body has the Come Undone ERP preference enabled. Uncached
/// bodies default to FALSE.
/mob/living/proc/get_cached_come_undone()
	return get_erp_pref_or_default(/datum/erp_preference/boolean/come_undone) == TRUE

/// Builds the pre-reset snapshot used by handle_climax_aftermath().
/datum/sex_controller/proc/build_climax_aftermath_context()
	var/datum/nsfw_aftermath_context/context = new
	context.pre_edging = edging_charge
	context.pre_arousal = arousal
	if(last_received_pain_time && last_received_pain_time + 30 SECONDS >= world.time)
		context.pain = last_received_pain_amt

	var/mob/living/instigator = null
	var/mob/living/possible_instigator = incoming_attacker
	if(possible_instigator && incoming_attack_until >= world.time && !QDELETED(possible_instigator) && possible_instigator != user && possible_instigator.sexcon)
		instigator = possible_instigator

	var/datum/sex_action/action = null
	var/applied_force = force
	var/applied_speed = speed
	if(instigator)
		action = resolve_action(instigator.sexcon.current_action)
		applied_force = instigator.sexcon.force
		applied_speed = instigator.sexcon.speed
	else
		action = resolve_action(current_action)

	context.action = action
	context.instigator = instigator
	context.was_receiving = (instigator != null)
	context.applied_force = applied_force
	context.applied_speed = applied_speed
	context.partnered = (instigator != null) || (target && target != user && !QDELETED(target))
	// The receiver takes the pace; a self-action also uses the actor's pace;
	// an actor working a partner drives the pace themselves.
	context.takes_pace = (action != null) && (instigator != null || target == user)
	context.sources = get_undoing_sources(action, instigator, context.takes_pace, applied_force, applied_speed)

	if(user.sex_scene && !QDELETED(user.sex_scene))
		var/list/pattern_matches = user.sex_scene.get_pattern_matches(null, user)
		context.pattern_active = length(pattern_matches) > 0
		for(var/datum/sex_scene_pattern_match/pattern_match as anything in pattern_matches)
			if(pattern_match.focus == user)
				context.pattern_focus = TRUE
				break
	return context

/// UNDOING_SOURCE_* flags for this body's climax. The range/actor itself does
/// not count unless the actor is hostile; a few reference helpers are replaced
/// by NTF equivalents (see nsfw_is_hostile_sex_instigator()).
/datum/sex_controller/proc/get_undoing_sources(datum/sex_action/action, mob/living/instigator, takes_pace, applied_force = SEX_FORCE_MID, applied_speed = SEX_SPEED_MID)
	. = NONE
	if(!user || QDELETED(user))
		return NONE
	if(instigator && instigator.nsfw_is_hostile_sex_instigator())
		. |= instigator.nsfw_is_player_sex_partner() ? NSFW_UNDOING_SOURCE_COMBAT : NSFW_UNDOING_SOURCE_MOB
	if(takes_pace)
		if(applied_force >= NSFW_UNDOING_FORCE_MIN)
			. |= NSFW_UNDOING_SOURCE_FORCE
		if(applied_speed >= NSFW_UNDOING_SPEED_MIN)
			. |= NSFW_UNDOING_SOURCE_SPEED
	if(user.get_cached_come_undone())
		. |= NSFW_UNDOING_SOURCE_CHOICE
	return .

/// Weariness gained by one climax, including rapid-repeat and exertion bonuses.
/datum/sex_controller/proc/get_weariness_gain(since_last, datum/sex_action/action, takes_pace, applied_force = SEX_FORCE_MID, applied_speed = SEX_SPEED_MID)
	. = NSFW_WEARINESS_PER_CLIMAX
	if(since_last <= NSFW_WEARINESS_QUICK_WINDOW)
		. += NSFW_WEARINESS_QUICK_GAIN
	else if(since_last <= NSFW_WEARINESS_RECENT_WINDOW)
		. += NSFW_WEARINESS_RECENT_GAIN
	if(action && !takes_pace && (applied_force >= NSFW_UNDOING_FORCE_MIN || applied_speed >= NSFW_UNDOING_SPEED_MIN))
		. += NSFW_WEARINESS_EXERTION_GAIN
	return .

/// Undoing gained by one harsh climax.
/datum/sex_controller/proc/get_undoing_gain(since_last, pre_edging = 0, pre_arousal = 0)
	. = NSFW_UNDOING_PER_CLIMAX
	if(since_last <= NSFW_UNDOING_QUICK_WINDOW)
		. += NSFW_UNDOING_QUICK_GAIN
	else if(since_last <= NSFW_UNDOING_SOON_WINDOW)
		. += NSFW_UNDOING_SOON_GAIN
	else if(since_last <= NSFW_UNDOING_RECENT_WINDOW)
		. += NSFW_UNDOING_RECENT_GAIN
	if(pre_edging >= NSFW_UNDOING_PENT_UP_EDGING)
		. += NSFW_UNDOING_PENT_UP_GAIN
	if(pre_arousal >= NSFW_UNDOING_HIGH_AROUSAL)
		. += NSFW_UNDOING_HIGH_AROUSAL_GAIN
	return .

/// Climax quality event. NTF has no GOODLOVER trait or masochist quirk, so the
/// reference's unused quality events are selected from partner, pattern, edging,
/// arousal, rough/gentle kinks and recent pain. Every reference event is reachable.
/datum/sex_controller/proc/pick_climax_stress_event(datum/nsfw_aftermath_context/context)
	if(!user || QDELETED(user) || !context)
		return /datum/nsfw_stress_event/cumok
	var/rough_sources = context.sources & (NSFW_UNDOING_SOURCE_FORCE | NSFW_UNDOING_SOURCE_SPEED | NSFW_UNDOING_SOURCE_COMBAT | NSFW_UNDOING_SOURCE_MOB)
	if(user.has_kink(KINK_ROUGH) && (rough_sources || context.pain >= NSFW_PAIN_HIGH))
		return /datum/nsfw_stress_event/cumpaingood
	if(user.has_kink(KINK_GENTLE) && context.partnered && !rough_sources)
		return /datum/nsfw_stress_event/cumlove
	if(context.pattern_focus || context.pre_edging >= NSFW_CLIMAX_MAX_EDGING || context.pre_arousal >= NSFW_CLIMAX_MAX_AROUSAL)
		return /datum/nsfw_stress_event/cummax
	if(context.pattern_active || context.pre_edging >= NSFW_CLIMAX_GOOD_EDGING || context.pre_arousal >= NSFW_CLIMAX_GOOD_AROUSAL)
		return /datum/nsfw_stress_event/cumgood
	if(context.partnered)
		return /datum/nsfw_stress_event/cummid
	return /datum/nsfw_stress_event/cumok

/// Hook called at the top of after_ejaculation(), before arousal/edging reset.
/datum/sex_controller/proc/handle_climax_aftermath()
	if(!user || QDELETED(user) || user.stat == DEAD)
		return FALSE
	var/datum/nsfw_aftermath_context/context = build_climax_aftermath_context()
	// A climax always relieves edging overstimulation, harsh or not.
	user.remove_status_effect(/datum/status_effect/nsfw_edging_overstimulation)
	apply_climax_aftermath(context)
	var/quality_event = pick_climax_stress_event(context)
	context.quality_event = quality_event
	if(quality_event)
		user.nsfw_add_stress(quality_event)
	return TRUE

/// Applies weariness, the Undoing (when harsh), afterglow and rough marks.
/datum/sex_controller/proc/apply_climax_aftermath(datum/nsfw_aftermath_context/context)
	if(!user || QDELETED(user) || user.stat == DEAD || !context)
		return
	var/datum/nsfw_aftermath/after = get_or_create_aftermath()
	var/since_last = after.has_climaxed ? max(0, world.time - after.last_climax_time) : INFINITY
	after.last_climax_time = world.time
	after.has_climaxed = TRUE
	var/sources = context.sources
	after.last_climax_harsh = !!sources
	after.last_climax_sources = sources

	var/tires = !user.nsfw_is_ai_body()
	if(tires)
		var/datum/nsfw_aftermath_track/weariness/weariness = after.get_or_create_weariness()
		weariness.add_strain(get_weariness_gain(since_last, context.action, context.takes_pace, context.applied_force, context.applied_speed))

	if(sources)
		come_undone(sources, since_last, context)
		return

	if(!tires)
		return

	if(after.weariness && after.weariness.tier < NSFW_WEARINESS_TIER_WORN_OUT)
		user.apply_status_effect(/datum/status_effect/nsfw_afterglow)
	var/mark_type = get_rough_mark(context)
	if(mark_type)
		user.apply_status_effect(mark_type)

/// The harsh branch: raises the Undoing ladder, removes afterglow, and applies
/// the source's mark (weak-kneed/raw-nerves/cowed/ridden hard).
/datum/sex_controller/proc/come_undone(sources, since_last, datum/nsfw_aftermath_context/context)
	if(!user || QDELETED(user))
		return
	user.remove_status_effect(/datum/status_effect/nsfw_afterglow)
	var/datum/nsfw_aftermath/after = get_or_create_aftermath()
	var/datum/nsfw_aftermath_track/undoing/undoing = after.get_or_create_undoing()
	// The first harsh climax leaves no mark, so the effects do not all land at once.
	var/leaves_mark = undoing.tier > 0
	undoing.add_strain(get_undoing_gain(since_last, context ? context.pre_edging : 0, context ? context.pre_arousal : 0))
	if(sources & NSFW_UNDOING_SOURCE_MOB)
		user.nsfw_apply_ridden_hard()
	else if(leaves_mark)
		var/mark_type = pick_undoing_mark(sources)
		if(mark_type)
			user.apply_status_effect(mark_type)
	// Reference applies the lovefiend addiction quirk at NSFW_UNDOING_BREAKING_POINT;
	// NTF has no nymphomania/addiction system, so that step is intentionally absent.

/// The mark a harsh source leaves, or null. Combat takes priority like reference.
/datum/sex_controller/proc/pick_undoing_mark(sources)
	if(sources & NSFW_UNDOING_SOURCE_COMBAT)
		return /datum/status_effect/nsfw_undoing_mark/cowed
	var/list/marks = list()
	if(sources & NSFW_UNDOING_SOURCE_FORCE)
		marks += /datum/status_effect/nsfw_undoing_mark/weak_kneed
	if(sources & NSFW_UNDOING_SOURCE_SPEED)
		marks += /datum/status_effect/nsfw_undoing_mark/raw_nerves
	return length(marks) ? pick(marks) : null

/// The mild mark of rough (but not harsh) penetration. Receivers get bow-legged;
/// a performer on a partner gets aching hips. The climaxer's role comes from the
/// scene metadata attached to the live action.
/datum/sex_controller/proc/get_rough_mark(datum/nsfw_aftermath_context/context)
	if(!context || !context.action)
		return null
	if(context.action.get_scene_interaction() != SEX_SCENE_INTERACTION_PENETRATION)
		return null
	if(context.applied_force < SEX_FORCE_HIGH && context.applied_speed < SEX_SPEED_HIGH)
		return null

	if(context.instigator)
		// We climaxed while another body acted on us.
		if(context.action.get_scene_target_role() == SEX_SCENE_ROLE_RECEIVER)
			return /datum/status_effect/nsfw_weariness_mark/bow_legged
		return null

	if(!context.partnered)
		return null
	var/role = context.action.get_scene_user_role()
	if(role == SEX_SCENE_ROLE_RECEIVER)
		return /datum/status_effect/nsfw_weariness_mark/bow_legged
	if(role == SEX_SCENE_ROLE_GIVER)
		return /datum/status_effect/nsfw_weariness_mark/aching_hips
	return null

/// Scales incoming pleasure/act lines by the current aftereffects. Tiredness
/// slows climax build-up; undoing and overstimulation can heighten pleasure.
/// Pass announce = FALSE for deterministic callers/tests.
/datum/sex_controller/proc/get_aftermath_multiplier(announce = TRUE)
	. = 1
	if(!user || QDELETED(user))
		return 1

	var/datum/nsfw_aftermath/after = (aftermath && !QDELETED(aftermath)) ? aftermath : null
	var/datum/status_effect/nsfw_aftermath/effect = null
	if(after)
		if(after.undoing)
			effect = after.undoing.get_effect()
		if(!effect && after.weariness)
			effect = after.weariness.get_effect()

	if(effect)
		. *= effect.arousal_multiplier
		if(effect.aches)
			user.nsfw_refresh_loinache()
		if(announce && after && length(effect.act_lines) && (!after.last_act_line_time || after.last_act_line_time + NSFW_AFTERMATH_ACT_LINE_COOLDOWN <= world.time) && prob(15))
			after.last_act_line_time = world.time
			to_chat(user, span_love(pick(effect.act_lines)))

	var/datum/status_effect/nsfw_undoing_mark/mark = user.has_status_effect(/datum/status_effect/nsfw_undoing_mark)
	if(mark)
		. *= mark.arousal_multiplier

	if(user.has_status_effect(/datum/status_effect/nsfw_edging_overstimulation))
		. *= 1.5
		if(announce && after && (!after.last_act_line_time || after.last_act_line_time + NSFW_AFTERMATH_ACT_LINE_COOLDOWN <= world.time) && prob(15))
			after.last_act_line_time = world.time
			to_chat(user, span_love(pick("I'm too sensitive!", "There's too much pleasure!")))
	return .

/// Decays both ladders, cools a spent body down, and starts edging
/// overstimulation when the controller is wound up past the threshold.
/datum/sex_controller/proc/handle_aftermath(dt)
	if(!user || QDELETED(user))
		return
	var/datum/nsfw_aftermath/after = (aftermath && !QDELETED(aftermath)) ? aftermath : null
	if(!after)
		return
	if(after.weariness)
		after.weariness.settle()
	if(after.undoing)
		after.undoing.settle()
	if(after.weariness && after.weariness.tier >= NSFW_WEARINESS_TIER_SPENT && arousal > 0 && arousal <= NSFW_WEARINESS_AROUSAL_DRAIN_LIMIT)
		set_arousal(arousal - NSFW_WEARINESS_AROUSAL_DRAIN * dt)
	if(edging_charge >= NSFW_UNRELIEVED_OVERSTIMULATED && !user.has_status_effect(/datum/status_effect/nsfw_edging_overstimulation))
		if(!after.last_overstimulation_time || after.last_overstimulation_time + NSFW_OVERSTIMULATION_COOLDOWN <= world.time)
			after.last_overstimulation_time = world.time
			user.apply_status_effect(/datum/status_effect/nsfw_edging_overstimulation)

/// One process_sexcon tick: expire stress timers, settle aftermath, run kink
/// stress hooks (Public Risk and other KINK_PROCESS kinks).
/datum/sex_controller/proc/handle_aftermath_cycle(dt)
	if(!user || QDELETED(user))
		return
	user.nsfw_update_stress()
	handle_aftermath(dt)
	process_kink_stress_hooks()

/// Bars for the Mob Interaction panel.
/datum/sex_controller/proc/get_aftermath_ui_data()
	if(!aftermath || QDELETED(aftermath))
		return list()
	return aftermath.get_ui_bars()

/// Compact panel toggle for the Come Undone preference. Saves through the normal
/// preferences path and rolls back on failure, mirroring other ERP UI actions.
/datum/sex_controller/proc/toggle_come_undone()
	if(!user || !user.client?.prefs)
		return FALSE
	var/datum/preferences/prefs = user.client.prefs
	var/datum/erp_preference/boolean/come_undone/pref = new
	var/old_value = user.get_cached_come_undone()
	if(!prefs.set_erp_pref(pref.type, !old_value))
		return FALSE
	if(!prefs.save_preferences())
		prefs.set_erp_pref(pref.type, old_value)
		user.invalidate_erp_preference_cache()
		return FALSE
	user.invalidate_erp_preference_cache()
	return TRUE

// ---- Aftercare and monster mark ------------------------------------------------

/// A non-hostile hug eases the Undoing a little. NTF has no base hug emote hook,
/// so this is an API helper (and testable); rest/decay still eases both ladders.
/mob/living/proc/receive_aftercare(mob/living/carer)
	if(!istype(carer) || carer == src || carer.a_intent == INTENT_HARM)
		return FALSE
	var/datum/sex_controller/controller = sexcon
	if(!controller || QDELETED(controller))
		return FALSE
	var/datum/nsfw_aftermath/after = controller.aftermath
	if(!after || QDELETED(after) || !after.undoing || after.undoing.tier <= 0)
		return FALSE
	if(after.last_aftercare_time && after.last_aftercare_time + NSFW_AFTERCARE_COOLDOWN > world.time)
		return FALSE
	after.last_aftercare_time = world.time
	to_chat(src, span_notice("Held close, I come back to myself a little."))
	to_chat(carer, span_notice("[src] steadies a little in my arms."))
	after.undoing.ease(NSFW_AFTERCARE_EASE)
	return TRUE

/// Reference apply_ridden_hard(): the mark of a monster's use.
/mob/living/proc/nsfw_apply_ridden_hard()
	apply_status_effect(/datum/status_effect/nsfw_mob_fucked)

// ---- Public Risk kink ----------------------------------------------------------

/// Nonparticipant living mobs that can see this mob right now (reference: view(5)).
/mob/living/proc/nsfw_get_public_risk_viewers()
	var/list/participants = list()
	if(sex_scene && !QDELETED(sex_scene))
		participants = sex_scene.participants.Copy()
	if(!length(participants))
		participants |= src
		if(sexcon && sexcon.target && !QDELETED(sexcon.target))
			participants |= sexcon.target
	var/list/viewers = list()
	for(var/mob/living/viewer in view(5, src))
		if(viewer in participants)
			continue
		viewers += viewer
	return viewers

/// TRUE while this mob is in an active sex action or scene action.
/mob/living/proc/nsfw_has_active_sex_action()
	if(!sexcon)
		return FALSE
	if(sexcon.current_action)
		return TRUE
	if(sex_scene && !QDELETED(sex_scene) && length(sex_scene.get_actions_involving(src)))
		return TRUE
	return FALSE

/// Public Risk on_process: adds public_thrill when seen by a nonparticipant or
/// outdoors. NTF has no reference weatherproof turf flag, so being in an area
/// with `outside = TRUE` counts as outdoors. Enabled state is enforced; stored
/// intensity scales the reference's +0.5 arousal nudge (0.5 at default 4).
/proc/nsfw_process_public_risk_kink(mob/living/target)
	if(!istype(target) || QDELETED(target) || target.stat == DEAD)
		return FALSE
	if(!target.has_kink(KINK_PUBLIC_RISK))
		return FALSE
	if(!target.nsfw_has_active_sex_action())
		return FALSE

	var/outside = FALSE
	var/turf/target_turf = get_turf(target)
	if(target_turf)
		var/area/target_area = target_turf.loc
		if(target_area)
			outside = target_area.outside

	var/seen_by_people = length(target.nsfw_get_public_risk_viewers()) > 0
	if(!outside && !seen_by_people)
		return FALSE

	target.nsfw_add_stress(/datum/nsfw_stress_event/public_thrill)
	if(target.sexcon)
		var/intensity = clamp(target.get_kink_intensity(KINK_PUBLIC_RISK), KINK_INTENSITY_MIN, KINK_INTENSITY_MAX)
		target.sexcon.adjust_arousal(intensity * NSFW_STRESS_PUBLIC_AROUSAL_PER_INTENSITY)
	return TRUE

// ---- Ladder status effects -----------------------------------------------------

/datum/status_effect/nsfw_aftermath
	id = "nsfw_aftermath"
	duration = NSFW_STATUS_PERMANENT
	tick_interval = NSFW_STATUS_SLOW_TICK
	status_type = STATUS_EFFECT_UNIQUE
	alert_type = null
	/// Scales pleasure taken in while this lasts.
	var/arousal_multiplier = 1
	/// TRUE when more sex aches (refreshes loinache on incoming acts).
	var/aches = FALSE
	/// Stress event held while this lasts.
	var/mood_type
	/// Told to the owner when the ladder climbs to this step.
	var/onset_text
	/// Thoughts during sex.
	var/list/act_lines

/datum/status_effect/nsfw_aftermath/on_apply()
	. = ..()
	if(mood_type && owner)
		owner.nsfw_add_stress(mood_type)

/datum/status_effect/nsfw_aftermath/on_remove()
	if(mood_type && owner)
		owner.nsfw_remove_stress(mood_type)
	return ..()

/atom/movable/screen/alert/status_effect/nsfw_aftermath
	name = "Aftermath"
	desc = "The aftermath of what we did."
	icon_state = "default"

/atom/movable/screen/alert/status_effect/nsfw_aftermath/tender
	name = "Weariness: Tender"
	desc = "I'm pleasantly sore and a little slower to stir. It will pass, sooner if I lie down."

/datum/status_effect/nsfw_aftermath/tender
	id = "nsfw_aftermath_tender"
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_aftermath/tender
	arousal_multiplier = 0.9
	act_lines = list("I'm still a little tender there.", "It's starting to feel sore.", "Slower, I'm still tender.")
	onset_text = "A pleasant soreness settles into my loins."

/atom/movable/screen/alert/status_effect/nsfw_aftermath/loinspent
	name = "Weariness: Spent Loins"
	desc = "I'm hard to arouse and slow to finish, and more of the same aches. Rest will help, and sleep helps most."
	icon_state = "drugged"

/datum/status_effect/nsfw_aftermath/loinspent
	id = "nsfw_loinspent"
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_aftermath/loinspent
	arousal_multiplier = 0.7
	act_lines = list("My loins need a rest.", "It aches more than it pleases.", "I came too much too quickly!")
	aches = TRUE
	mood_type = /datum/nsfw_stress_event/loinspent
	onset_text = "I'm spent. My body wants to rest before it does this again."

/atom/movable/screen/alert/status_effect/nsfw_aftermath/worn_out
	name = "Weariness: Worn Out"
	desc = "I overdid it. My legs are heavy and my loins are numb, and I can hardly be aroused at all. I need to lie down, and sleep would help most."
	icon_state = "starving"

/datum/status_effect/nsfw_aftermath/worn_out
	id = "nsfw_aftermath_worn_out"
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_aftermath/worn_out
	arousal_multiplier = 0.45
	act_lines = list("I can't, not again, not yet.", "I barely feel a thing.", "My body has had enough.")
	aches = TRUE
	mood_type = /datum/nsfw_stress_event/worn_out
	onset_text = "I'm worn out. My body refuses to go on like this."

/atom/movable/screen/alert/status_effect/nsfw_aftermath/reeling
	name = "Undoing: Reeling"
	desc = "That was too much at once. My head swims and the world sits a little crooked. It will settle soon if I'm left in peace."
	icon_state = "dread"

/datum/status_effect/nsfw_aftermath/reeling
	id = "nsfw_aftermath_reeling"
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_aftermath/reeling
	arousal_multiplier = 1.1
	act_lines = list("Too much, too fast!", "I can't keep up!", "My head is spinning!")
	onset_text = "Too much, too fast! My head is swimming."

/atom/movable/screen/alert/status_effect/nsfw_aftermath/cumbrained
	name = "Undoing: Cum Brained"
	desc = "It's hard to think of anything but sex, and I can't hold back at all. Rest, or someone's arms around me, will bring my wits back."
	icon_state = "high"

/datum/status_effect/nsfw_aftermath/cumbrained
	id = "nsfw_cumbrained"
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_aftermath/cumbrained
	arousal_multiplier = 1.15
	act_lines = list("My mind is going blank!", "I can't think!", "This is too much!")
	mood_type = /datum/nsfw_stress_event/cumbrained
	onset_text = "My thoughts scatter, and only the wanting stays."

/atom/movable/screen/alert/status_effect/nsfw_aftermath/orgasmbroken
	name = "Undoing: Orgasm Broken"
	desc = "My legs are shaking, but I need more. Rest, or someone's arms around me, will bring me back to myself."
	icon_state = "dread"

/datum/status_effect/nsfw_aftermath/cumbrained/orgasmbroken
	id = "nsfw_orgasmbroken"
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_aftermath/orgasmbroken
	arousal_multiplier = 1.25
	act_lines = list("This feels too good!", "I must never stop!", "I want MORE!", "I need this!")
	mood_type = /datum/nsfw_stress_event/orgasmbroken
	onset_text = "Something in me gives way, and I stop fighting it."

// ---- Afterglow -----------------------------------------------------------------

/atom/movable/screen/alert/status_effect/nsfw_aftermath/afterglow
	name = "Afterglow"
	desc = "I'm warm, loose and content."
	icon_state = "high"

/datum/status_effect/nsfw_afterglow
	id = "nsfw_afterglow"
	duration = 10 MINUTES
	tick_interval = NSFW_STATUS_SLOW_TICK
	status_type = STATUS_EFFECT_REFRESH
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_aftermath/afterglow

/datum/status_effect/nsfw_afterglow/on_apply()
	. = ..()
	if(owner)
		owner.nsfw_add_stress(/datum/nsfw_stress_event/afterglow)

/datum/status_effect/nsfw_afterglow/on_remove()
	if(owner)
		owner.nsfw_remove_stress(/datum/nsfw_stress_event/afterglow)
	return ..()

// ---- Rough marks (weariness ladder) --------------------------------------------

/atom/movable/screen/alert/status_effect/nsfw_aftermath/bow_legged
	name = "Weariness: Bow-Legged"
	desc = "I was taken roughly, and it shows in my walk. It will ease off."

/atom/movable/screen/alert/status_effect/nsfw_aftermath/aching_hips
	name = "Weariness: Aching Hips"
	desc = "All that thrusting has left my hips and back stiff, and it shows in my walk. It will ease off."

/// What rough, but not harsh, penetration leaves. Subtypes share the id, so one
/// shows at a time.
/datum/status_effect/nsfw_weariness_mark
	id = "nsfw_weariness_mark"
	duration = 10 MINUTES
	tick_interval = NSFW_STATUS_SLOW_TICK
	status_type = STATUS_EFFECT_REPLACE
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_aftermath/bow_legged
	/// Examine line suffix while the owner is up and about.
	var/gait_text

/datum/status_effect/nsfw_weariness_mark/on_apply()
	. = ..()
	if(owner)
		RegisterSignal(owner, COMSIG_ATOM_EXAMINE, PROC_REF(on_examine))

/datum/status_effect/nsfw_weariness_mark/on_remove()
	if(owner)
		UnregisterSignal(owner, COMSIG_ATOM_EXAMINE)
	return ..()

/datum/status_effect/nsfw_weariness_mark/proc/on_examine(datum/source, mob/user, list/examine_text)
	SIGNAL_HANDLER
	if(!owner || !length(examine_text))
		return
	var/line = get_examine_text(user)
	if(line)
		examine_text += line

/datum/status_effect/nsfw_weariness_mark/proc/get_examine_text(mob/user)
	if(!owner || owner.stat != CONSCIOUS || owner.lying_angle)
		return null
	return span_notice("[owner.p_they(TRUE)] [gait_text]")

/datum/status_effect/nsfw_weariness_mark/bow_legged
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_aftermath/bow_legged
	gait_text = "is walking a little bow-legged."

/datum/status_effect/nsfw_weariness_mark/aching_hips
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_aftermath/aching_hips
	gait_text = "is moving stiffly, as if from a sore back."

// ---- Undoing marks -------------------------------------------------------------

/atom/movable/screen/alert/status_effect/nsfw_aftermath/weak_kneed
	name = "Undoing: Weak-Kneed"
	desc = "Brutal handling has left my legs shaking. I can't jump, and if I run my knees may give way."
	icon_state = "stun"

/atom/movable/screen/alert/status_effect/nsfw_aftermath/raw_nerves
	name = "Undoing: Raw Nerves"
	desc = "Every touch is too much after a pace like that. Even my own clothes set me off."
	icon_state = "high"

/atom/movable/screen/alert/status_effect/nsfw_aftermath/cowed
	name = "Undoing: Cowed"
	desc = "They had their way with me, and the fight has gone out of my arms for a while."
	icon_state = "dread"

/// What harsh handling did to the body. Subtypes share the id, so the latest
/// replaces the last.
/datum/status_effect/nsfw_undoing_mark
	id = "nsfw_undoing_mark"
	duration = 4 MINUTES
	tick_interval = NSFW_STATUS_SLOW_TICK
	status_type = STATUS_EFFECT_REPLACE
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_aftermath/weak_kneed
	/// Scales pleasure taken in while this lasts.
	var/arousal_multiplier = 1

/datum/status_effect/nsfw_undoing_mark/on_apply()
	. = ..()
	if(owner)
		RegisterSignal(owner, COMSIG_ATOM_EXAMINE, PROC_REF(on_examine))

/datum/status_effect/nsfw_undoing_mark/on_remove()
	if(owner)
		UnregisterSignal(owner, COMSIG_ATOM_EXAMINE)
	return ..()

/datum/status_effect/nsfw_undoing_mark/proc/on_examine(datum/source, mob/user, list/examine_text)
	SIGNAL_HANDLER
	if(!owner || !length(examine_text))
		return
	var/line = get_examine_text(user)
	if(line)
		examine_text += line

/datum/status_effect/nsfw_undoing_mark/proc/get_examine_text(mob/user)
	return null

/// From brutal force: running may end on the floor. NTF has no jump system, so
/// the reference's no-jump trait is omitted.
/datum/status_effect/nsfw_undoing_mark/weak_kneed
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_aftermath/weak_kneed
	var/buckle_cooldown_until = 0

/datum/status_effect/nsfw_undoing_mark/weak_kneed/on_apply()
	. = ..()
	if(owner)
		RegisterSignal(owner, COMSIG_MOVABLE_MOVED, PROC_REF(on_moved))

/datum/status_effect/nsfw_undoing_mark/weak_kneed/on_remove()
	if(owner)
		UnregisterSignal(owner, COMSIG_MOVABLE_MOVED)
	return ..()

/datum/status_effect/nsfw_undoing_mark/weak_kneed/proc/on_moved(datum/source, atom/old_loc, movement_dir, forced, old_locs)
	SIGNAL_HANDLER
	if(!owner || forced || owner.m_intent != MOVE_INTENT_RUN || owner.lying_angle || !isturf(owner.loc))
		return
	if(buckle_cooldown_until > world.time || !prob(NSFW_WEAK_KNEED_BUCKLE_CHANCE))
		return
	buckle_cooldown_until = world.time + NSFW_WEAK_KNEED_BUCKLE_COOLDOWN
	owner.visible_message(span_warning("[owner]'s knees buckle!"), span_warning("My knees give way under me!"))
	owner.Knockdown(NSFW_WEAK_KNEED_BUCKLE_KNOCKDOWN)

/// From relentless speed: clothes over the groin arouse by rubbing.
/datum/status_effect/nsfw_undoing_mark/raw_nerves
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_aftermath/raw_nerves
	tick_interval = 20 SECONDS
	arousal_multiplier = 1.2

/datum/status_effect/nsfw_undoing_mark/raw_nerves/tick(delta_time)
	if(!ishuman(owner) || !prob(50))
		return
	var/mob/living/carbon/human/human_owner = owner
	var/obj/item/rubbing = null
	var/arousal_gain = rand(10, 20)
	if(human_owner.w_underwear)
		rubbing = human_owner.w_underwear
	else if(human_owner.w_uniform)
		var/covered = (human_owner.sexcon_has_penis() && !human_owner.sexcon_part_exposed("cock")) || (human_owner.sexcon_has_vagina() && !human_owner.sexcon_part_exposed("vagina"))
		if(!covered)
			return
		rubbing = human_owner.w_uniform
		arousal_gain = rand(5, 10)
	if(!rubbing)
		return
	to_chat(human_owner, span_love("I feel [rubbing] rub against me..."))
	if(human_owner.sexcon)
		human_owner.sexcon.adjust_arousal(arousal_gain)

/// From a partner in combat intent. No Roguetown strength stat on NTF.
/datum/status_effect/nsfw_undoing_mark/cowed
	duration = 5 MINUTES
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_aftermath/cowed

/datum/status_effect/nsfw_undoing_mark/cowed/get_examine_text(mob/user)
	if(!owner || owner.stat != CONSCIOUS)
		return null
	return span_notice("[owner.p_they(TRUE)] [owner.p_are()] keeping [owner.p_their()] eyes on the ground.")

// ---- Monster mark --------------------------------------------------------------

/atom/movable/screen/alert/status_effect/nsfw_aftermath/ridden_hard
	name = "Undoing: Ridden Hard"
	desc = "My legs are unsteady and my body remembers the weight on it. Fighting will come hard for a while."
	icon_state = "dread"

/// From monsters. The reference hunt reads this as "prey is not a threat"; NTF
/// has no hunt AI hook, so the port keeps the alert/status only.
/datum/status_effect/nsfw_mob_fucked
	id = "nsfw_mob_fucked"
	duration = 3 MINUTES
	tick_interval = NSFW_STATUS_SLOW_TICK
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_aftermath/ridden_hard

// ---- Edging overstimulation ----------------------------------------------------

/atom/movable/screen/alert/status_effect/nsfw_aftermath/overstimulated
	name = "Weariness: Overstimulated"
	desc = "I've been kept from release for too long, and every touch is almost too much. A climax will settle it."
	icon_state = "drugged"

/// Kept at the edge too long without release; a climax ends it.
/datum/status_effect/nsfw_edging_overstimulation
	id = "nsfw_edging_overstimulation"
	duration = 3 MINUTES
	tick_interval = NSFW_STATUS_SLOW_TICK
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_aftermath/overstimulated

/datum/status_effect/nsfw_edging_overstimulation/on_apply()
	. = ..()
	if(owner)
		owner.nsfw_add_stress(/datum/nsfw_stress_event/edging_overstimulation)

/datum/status_effect/nsfw_edging_overstimulation/on_remove()
	if(owner)
		owner.nsfw_remove_stress(/datum/nsfw_stress_event/edging_overstimulation)
	return ..()
