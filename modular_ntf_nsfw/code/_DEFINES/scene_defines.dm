// Stage 1 of the Rivermist multi-participant scene port.
// Reference:
//   tmp/ref-rivermist/code/__DEFINES/sex.dm:54-101
//   tmp/ref-rivermist/code/datums/sex/sex_scene.dm
//
// Only scene/pattern constants live here. NTF keeps its existing sexcon
// constants (SEX_FORCE_*, SEX_SPEED_*, MAX_AROUSAL, ...) and the KINK_* set
// owned by the preference/kink port, so none of those are redefined.

/// Scene-level interaction families used by multi-action pattern matching.
#define SEX_SCENE_INTERACTION_ORAL "oral"
#define SEX_SCENE_INTERACTION_PENETRATION "penetration"

/// A participant's direction within one scene-level interaction.
/// For oral interaction the mouth is the giver and the penetrated part is the
/// receiver; for penetration the inserted part is the giver and the hole is
/// the receiver. This matches the reference role semantics.
#define SEX_SCENE_ROLE_GIVER "giver"
#define SEX_SCENE_ROLE_RECEIVER "receiver"

/// Stable identifiers for recognized multi-action configurations.
#define SEX_SCENE_PATTERN_AIRTIGHT "airtight"
#define SEX_SCENE_PATTERN_DOUBLE_PENETRATION "double_penetration"
#define SEX_SCENE_PATTERN_SPITROAST "spitroast"

/// Hard cap for one shared multi-participant scene.
#define SEX_SCENE_MAX_PARTICIPANTS 30
#define SEX_SCENE_AI_MAX_PARTICIPANTS 8

// NTF has no reference genital organ slots, so scene roles use their own slot
// tokens (the same strings as the reference ORGAN_SLOT_* values) and map them
// to NTF anatomy checks when needed.
#define SEX_SCENE_SLOT_PENIS "penis"
#define SEX_SCENE_SLOT_VAGINA "vagina"
#define SEX_SCENE_SLOT_ANUS "anus"
#define SEX_SCENE_SLOT_TESTICLES "testicles"
#define SEX_SCENE_SLOT_BREASTS "breasts"
#define SEX_SCENE_SLOT_TAIL "tail"
#define SEX_SCENE_SLOT_MOUTH BODY_ZONE_PRECISE_MOUTH

/// UI action-menu zone masks (paired with SEX_SCENE_SLOT_* for future filters).
#define SEX_UI_ZONE_ANY 0
#define SEX_UI_ZONE_MOUTH (1 << 0)
#define SEX_UI_ZONE_GENITALS (1 << 1)
#define SEX_UI_ZONE_ARMS (1 << 2)
#define SEX_UI_ZONE_LEGS (1 << 3)
#define SEX_UI_ZONE_BODY (1 << 4)
#define SEX_UI_ZONE_MISC (1 << 5)

/// Sent to the scene and every involved participant when a multi-action
/// pattern begins. Args: (pattern_match)
#define COMSIG_SEX_SCENE_PATTERN_STARTED "sex_scene_pattern_started"
/// Sent to the scene and every involved participant when a multi-action
/// pattern ends. Args: (pattern_match)
#define COMSIG_SEX_SCENE_PATTERN_ENDED "sex_scene_pattern_ended"
/// Sent to the scene and every involved participant when a participant
/// climaxes. Args: (climaxer, runtime_action)
#define COMSIG_SEX_SCENE_CLIMAX "sex_scene_climax"
