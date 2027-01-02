// Scene-facing controller vars and helpers for NTF's persistent
// /datum/sex_controller. The existing controller procs in sexcon.dm call these
// helpers at a few narrow hook points; without a scene every helper is a no-op
// and the old single-target flow behaves exactly as before.
//
// Reference:
//   tmp/ref-rivermist/code/datums/sex/sex_scene_controller.dm
//   tmp/ref-rivermist/code/datums/sex/sex_scene.dm:467-1111
//
// Unlike the reference, NTF controllers are not created per pair and are never
// qdelled by the scene layer: they belong to mob.sexcon for the mob lifetime.

/datum/sex_controller
	/// Shared multi-participant scene this actor currently controls.
	var/datum/sex_scene/scene
	/// Runtime wrapper for the action currently registered in the scene.
	var/datum/sex_scene_action/scene_action
	/// Participants this actor explicitly connected to while using the scene.
	var/list/mob/living/linked_participants = list()
	/// Participant currently selected in the scene-facing UI.
	var/mob/living/ui_selected_participant
	/// Throttles pattern climax presentation so one orgasm announces once.
	var/last_pattern_climax_time = -1

/// Joins or creates the shared scene for the current user/target pair.
/// Returns the scene, or null when the pair cannot share one (self play,
/// participant cap, ...). Callers treat null as "run the action without a
/// scene", preserving pre-port behaviour.
/datum/sex_controller/proc/ensure_scene_membership()
	if(!user || QDELETED(user) || !target || QDELETED(target) || target == user)
		return null

	if(scene && !QDELETED(scene) && (user in scene.participants) && (target in scene.participants))
		if(!(src in scene.controllers))
			// Drop links which no longer live in this scene before validation.
			var/list/valid_links = list()
			for(var/mob/living/linked as anything in linked_participants)
				if(linked && !QDELETED(linked) && (linked in scene.participants))
					valid_links += linked
			linked_participants = valid_links
			if(!scene.add_controller(src))
				return null
		if(target != user)
			linked_participants |= target
		ui_selected_participant = target
		return scene

	var/datum/sex_scene/shared_scene = get_or_create_sex_scene(user, target)
	if(!shared_scene || QDELETED(shared_scene))
		return null

	if(scene && scene != shared_scene && !QDELETED(scene))
		scene.remove_controller(src)

	// Only keep links that still live in the joined scene.
	var/list/valid_links = list()
	for(var/mob/living/linked as anything in linked_participants)
		if(linked && !QDELETED(linked) && (linked in shared_scene.participants))
			valid_links += linked
	linked_participants = valid_links
	if(target != user)
		linked_participants |= target

	if(!(src in shared_scene.controllers))
		if(!shared_scene.add_controller(src))
			if(scene && scene != shared_scene && QDELETED(scene))
				scene = null
			return null
	scene = shared_scene
	ui_selected_participant = target
	return scene

/// Detaches this actor's controller from its scene and clears scene links,
/// optionally stopping the active action first. Leaves target selection alone.
/datum/sex_controller/proc/leave_sex_scene(stop_action = TRUE)
	if(stop_action && current_action)
		stop_current_action()
	if(scene_action)
		stop_scene_action()
	if(scene && !QDELETED(scene))
		scene.remove_controller(src)
	scene = null
	linked_participants = list()
	ui_selected_participant = null

/// Registers the currently selected action as a runtime scene action.
/// Returns the runtime wrapper, or null if no scene is available.
/datum/sex_controller/proc/start_scene_action(datum/sex_action/action)
	if(!action || QDELETED(user) || !target || QDELETED(target) || target == user)
		return null
	if(scene_action)
		stop_scene_action()

	if(!scene || QDELETED(scene) || !(user in scene.participants) || !(target in scene.participants))
		ensure_scene_membership()
	if(!scene || QDELETED(scene))
		return null

	var/datum/sex_scene_action/runtime_action = new(src, action)
	if(!scene.add_action(runtime_action))
		qdel(runtime_action)
		return null
	scene_action = runtime_action
	ui_selected_participant = target
	return scene_action

/// Stops this controller's runtime scene action and prunes scene membership
/// that is no longer backed by any action or open interaction panel.
/datum/sex_controller/proc/stop_scene_action()
	if(!scene_action)
		return FALSE
	var/datum/sex_scene/scene_ref = scene_action.scene
	var/datum/sex_scene_action/stopped = scene_action
	scene_action = null
	if(scene_ref && !QDELETED(scene_ref))
		scene_ref.remove_action(stopped)
		if(!QDELETED(scene_ref))
			scene_ref.prune_idle_controllers()
	else
		stopped.scene = null
	return TRUE

/// Selects another participant already sharing this actor's scene as the
/// current target. Stops any running action first so the NTF action loop can
/// never silently redirect its already-running cycle onto a new partner.
/datum/sex_controller/proc/select_scene_participant(mob/living/new_target)
	if(!new_target || QDELETED(new_target))
		return FALSE
	if(scene && !QDELETED(scene) && !(new_target in scene.participants))
		return FALSE
	if(new_target == target)
		ui_selected_participant = new_target
		return TRUE

	if(current_action)
		stop_current_action()
	else if(scene_action)
		stop_scene_action()

	set_target(new_target)
	if(!scene || QDELETED(scene) || !(new_target in scene.participants))
		ensure_scene_membership()
	if(scene && !QDELETED(scene) && new_target != user && (new_target in scene.participants))
		linked_participants |= new_target
	ui_selected_participant = new_target
	if(user?.client)
		SStgui.update_uis(src)
	return TRUE

/// Drops one linked participant; falls back to the controlling actor as target,
/// mirroring the reference participant-removal behaviour.
/datum/sex_controller/proc/unlink_participant(mob/living/participant)
	if(!participant || participant == user || !(participant in linked_participants))
		return FALSE
	linked_participants -= participant
	if(target == participant)
		set_target(user)
	if(scene && !QDELETED(scene))
		scene.reconcile_membership()
	return TRUE

/datum/sex_controller/proc/is_scene_ui_open()
	if(!user?.client)
		return FALSE
	return !!SStgui.get_open_ui(user, src)

/// Finds a scene participant by the REF string sent to TGUI.
/datum/sex_controller/proc/find_scene_participant(participant_ref)
	if(!participant_ref || !scene || QDELETED(scene))
		return null
	for(var/mob/living/participant as anything in scene.participants)
		if(participant && !QDELETED(participant) && REF(participant) == participant_ref)
			return participant
	return null

/datum/sex_controller/proc/get_scene_participants_ui_data()
	var/list/entries = list()
	if(!scene || QDELETED(scene))
		return entries
	for(var/mob/living/participant as anything in scene.participants)
		if(!participant || QDELETED(participant))
			continue
		entries += list(list(
			"ref" = REF(participant),
			"name" = participant.name,
			"isUser" = participant == user,
			"isTarget" = participant == target,
			"isSelected" = participant == (ui_selected_participant || target),
			"hasPattern" = length(scene.get_pattern_matches(null, participant)) > 0,
		))
	return entries

/datum/sex_controller/proc/get_scene_patterns_ui_data()
	var/list/entries = list()
	if(!scene || QDELETED(scene))
		return entries
	for(var/pattern_key in scene.active_patterns)
		var/datum/sex_scene_pattern_match/pattern_match = scene.active_patterns[pattern_key]
		if(!pattern_match || QDELETED(pattern_match))
			continue
		var/list/participant_names = list()
		for(var/mob/living/participant as anything in pattern_match.participants)
			if(participant && !QDELETED(participant))
				participant_names += participant.name
		var/list/counterpart_names = list()
		for(var/mob/living/counterpart as anything in pattern_match.counterparts)
			if(counterpart && !QDELETED(counterpart))
				counterpart_names += counterpart.name
		entries += list(list(
			"id" = pattern_match.pattern_id,
			"name" = pattern_match.display_name,
			"focusName" = pattern_match.focus?.name,
			"focusRef" = pattern_match.focus ? REF(pattern_match.focus) : null,
			"isFocus" = pattern_match.focus == user,
			"participants" = participant_names,
			"counterparts" = counterpart_names,
		))
	return entries

/datum/sex_controller/proc/get_scene_display_name()
	if(!scene || QDELETED(scene))
		return null
	return scene.display_name

/// Announces a climax through active patterns once and fans out the scene
/// climax signal. Called from after_ejaculation().
/datum/sex_controller/proc/handle_scene_climax()
	if(!scene || QDELETED(scene) || !user || QDELETED(user))
		return FALSE
	if(last_pattern_climax_time >= 0 && last_pattern_climax_time + 2 SECONDS >= world.time)
		return FALSE
	last_pattern_climax_time = world.time

	SEND_SIGNAL(scene, COMSIG_SEX_SCENE_CLIMAX, user, scene_action)
	for(var/mob/living/participant as anything in scene.participants)
		if(participant && !QDELETED(participant))
			SEND_SIGNAL(participant, COMSIG_SEX_SCENE_CLIMAX, user, scene_action)
	return scene.handle_pattern_climax(user, scene_action)
