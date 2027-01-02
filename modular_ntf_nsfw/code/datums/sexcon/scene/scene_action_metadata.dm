// Read-only scene role metadata for existing NTF /datum/sex_action singletons.
//
// Reference:
//   tmp/ref-rivermist/code/datums/sex/actions/_base_action.dm:82-89, 196-227
//   tmp/ref-rivermist/code/datums/sex/actions/sex/_base.dm
//   tmp/ref-rivermist/code/datums/sex/actions/{oral,other,npc}/...
//
// Per task-15, action files are intentionally not edited: every mapping below
// is a type block in this one file. NTF actions remain untouched singletons;
// the scene layer only reads these vars to derive /datum/sex_scene_role entries.
//
// Role convention (same as reference):
//   oral interaction        -> mouth is GIVER, penetrated part is RECEIVER
//   penetration interaction -> inserted part is GIVER, hole is RECEIVER
// Thus a focus that is being throat-fucked occupies the oral GIVER/mouth role
// (its mouth is occupied), while a focus doing the fucking occupies the
// penetration GIVER/penis role.

/datum/sex_action
	/// Scene-level interaction family exposed to multi-action pattern matching.
	var/scene_interaction
	/// Scene role and occupied body slot for the action user.
	var/scene_user_role
	var/scene_user_slot
	/// Scene role and occupied body slot for the action target.
	var/scene_target_role
	var/scene_target_slot
	/// UI zone masks for future interaction-menu filtering.
	var/scene_user_zone_mask = SEX_UI_ZONE_ANY
	var/scene_target_zone_mask = SEX_UI_ZONE_ANY

/datum/sex_action/proc/get_scene_interaction()
	return scene_interaction

/datum/sex_action/proc/get_scene_user_role()
	return scene_user_role

/datum/sex_action/proc/get_scene_user_slot()
	return scene_user_slot

/datum/sex_action/proc/get_scene_target_role()
	return scene_target_role

/datum/sex_action/proc/get_scene_target_slot()
	return scene_target_slot

/datum/sex_action/proc/build_scene_roles(datum/sex_scene_action/runtime_action)
	return build_scene_roles_for(runtime_action?.action_user, runtime_action?.action_target, runtime_action)

/datum/sex_action/proc/build_scene_roles_for(mob/living/user, mob/living/target, datum/sex_scene_action/runtime_action = null)
	var/list/roles = list()
	var/interaction = get_scene_interaction()
	if(!interaction || !user || !target || user == target)
		return roles

	var/user_role = get_scene_user_role()
	if(user_role)
		roles += new /datum/sex_scene_role(runtime_action, user, target, interaction, user_role, get_scene_user_slot())

	var/target_role = get_scene_target_role()
	if(target_role)
		roles += new /datum/sex_scene_role(runtime_action, target, user, interaction, target_role, get_scene_target_slot())
	return roles

// ---- Oral actions ----------------------------------------------------------

/datum/sex_action/blowjob
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_user_slot = SEX_SCENE_SLOT_MOUTH
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_PENIS
	scene_user_zone_mask = SEX_UI_ZONE_MOUTH
	scene_target_zone_mask = SEX_UI_ZONE_GENITALS

/datum/sex_action/cunnilingus
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_user_slot = SEX_SCENE_SLOT_MOUTH
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_VAGINA
	scene_user_zone_mask = SEX_UI_ZONE_MOUTH
	scene_target_zone_mask = SEX_UI_ZONE_GENITALS

/datum/sex_action/rimming
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_user_slot = SEX_SCENE_SLOT_MOUTH
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_ANUS
	scene_user_zone_mask = SEX_UI_ZONE_MOUTH
	scene_target_zone_mask = SEX_UI_ZONE_GENITALS

/datum/sex_action/suck_balls
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_user_slot = SEX_SCENE_SLOT_MOUTH
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_TESTICLES

/datum/sex_action/suck_nipples
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_user_slot = SEX_SCENE_SLOT_MOUTH
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_BREASTS

/datum/sex_action/throat_sex
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_PENIS
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_MOUTH

/datum/sex_action/force_blowjob
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_PENIS
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_MOUTH

/datum/sex_action/force_cunnilingus
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_VAGINA
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_MOUTH

/datum/sex_action/force_rimming
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_ANUS
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_MOUTH

/datum/sex_action/force_suck_balls
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_TESTICLES
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_MOUTH

/datum/sex_action/force_suck_nipples
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_BREASTS
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_MOUTH

/datum/sex_action/ported/penis_head_worship
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_user_slot = SEX_SCENE_SLOT_MOUTH
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_PENIS
	scene_user_zone_mask = SEX_UI_ZONE_MOUTH
	scene_target_zone_mask = SEX_UI_ZONE_GENITALS

// ---- Penetration actions ---------------------------------------------------

/datum/sex_action/vaginal_sex
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_user_slot = SEX_SCENE_SLOT_PENIS
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_VAGINA
	scene_user_zone_mask = SEX_UI_ZONE_GENITALS
	scene_target_zone_mask = SEX_UI_ZONE_GENITALS

/datum/sex_action/anal_sex
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_user_slot = SEX_SCENE_SLOT_PENIS
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_ANUS
	scene_user_zone_mask = SEX_UI_ZONE_GENITALS
	scene_target_zone_mask = SEX_UI_ZONE_GENITALS

/datum/sex_action/vaginal_ride_sex
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_VAGINA
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_PENIS
	scene_user_zone_mask = SEX_UI_ZONE_GENITALS
	scene_target_zone_mask = SEX_UI_ZONE_GENITALS

/datum/sex_action/anal_ride_sex
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_ANUS
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_PENIS
	scene_user_zone_mask = SEX_UI_ZONE_GENITALS
	scene_target_zone_mask = SEX_UI_ZONE_GENITALS

/datum/sex_action/tailpegging_anal
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_user_slot = SEX_SCENE_SLOT_TAIL
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_ANUS

/datum/sex_action/tailpegging_vaginal
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_user_slot = SEX_SCENE_SLOT_TAIL
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_VAGINA

// ---- Face-sitting / mouth-occupying actions --------------------------------

/datum/sex_action/facesitting
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_ANUS
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_MOUTH

/datum/sex_action/facesittingtwo
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_VAGINA
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_MOUTH

// ---- NPC actions (hidden from the player menu, used by horny AI) -----------

/datum/sex_action/npc/npc_vaginal_sex
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_user_slot = SEX_SCENE_SLOT_PENIS
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_VAGINA

/datum/sex_action/npc/npc_anal_sex
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_user_slot = SEX_SCENE_SLOT_PENIS
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_ANUS

/datum/sex_action/npc/npc_vaginal_ride_sex
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_VAGINA
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_PENIS

/datum/sex_action/npc/npc_throat_sex
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_PENIS
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_MOUTH

/datum/sex_action/npc/npc_facesitting
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_VAGINA
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_MOUTH

/datum/sex_action/npc/npc_anal_ride_sex
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_ANUS
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_PENIS

// ---- Legacy simple_interaction penetration/mouth actions -------------------

/datum/sex_action/simple_interaction/mount_vagina
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_VAGINA
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_PENIS

/datum/sex_action/simple_interaction/mount_anus
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_ANUS
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_PENIS

/datum/sex_action/simple_interaction/mount_face
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_ANUS
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_MOUTH

/datum/sex_action/simple_interaction/facefuck_vagina
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_VAGINA
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_MOUTH

/datum/sex_action/simple_interaction/breast_smother
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_BREASTS
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_MOUTH

/datum/sex_action/simple_interaction/butt_smother
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_ANUS
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_MOUTH

/datum/sex_action/simple_interaction/ball_smother
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_TESTICLES
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_MOUTH

/datum/sex_action/simple_interaction/nuts_to_face
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_TESTICLES
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_MOUTH

/datum/sex_action/simple_interaction/knot_vagina
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_user_slot = SEX_SCENE_SLOT_PENIS
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_VAGINA

/datum/sex_action/simple_interaction/knot_anal
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_user_slot = SEX_SCENE_SLOT_PENIS
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_ANUS

/datum/sex_action/simple_interaction/knot_oral
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_PENIS
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_MOUTH

/datum/sex_action/simple_interaction/knotride_vagina
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_VAGINA
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_PENIS

/datum/sex_action/simple_interaction/knotride_anal
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_ANUS
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_PENIS

/datum/sex_action/simple_interaction/flare_vagina
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_user_slot = SEX_SCENE_SLOT_PENIS
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_VAGINA

/datum/sex_action/simple_interaction/flare_anal
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_user_slot = SEX_SCENE_SLOT_PENIS
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_ANUS

/datum/sex_action/simple_interaction/flare_oral
	scene_interaction = SEX_SCENE_INTERACTION_ORAL
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_PENIS
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_MOUTH

/datum/sex_action/simple_interaction/flareride_vagina
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_VAGINA
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_PENIS

/datum/sex_action/simple_interaction/flareride_anal
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_slot = SEX_SCENE_SLOT_ANUS
	scene_target_role = SEX_SCENE_ROLE_GIVER
	scene_target_slot = SEX_SCENE_SLOT_PENIS
