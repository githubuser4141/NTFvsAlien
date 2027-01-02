// Kink-preference defines, ported from Rivermist-Hollow-Vanderlin:
//   .rivermist-ref/code/__DEFINES/sex.dm (KINK_* and KINK_NOTES_MAX_LENGTH)
//   .rivermist-ref/code/datums/sex/kinks/*.dm
//
// The reference KINK_* name constants do not all match the display names of
// the corresponding /datum/kink types ("Gentle" vs "Gentle Touch", "Rough" vs
// "Rough Play", "Sensual Play" vs "Sensory Play", "Submissive" vs
// "Submission"). Both spellings are accepted by /proc/resolve_kink_name() and
// /mob/living/proc/has_kink(), so callers can use either the constants or the
// canonical kink name.

/// Maximum stored length of a kink's private notes.
#define KINK_NOTES_MAX_LENGTH 256

/// Kink behaviour flags (reference parity; no NTF kink enables processing yet).
#define KINK_PROCESS (1 << 0)
#define KINK_SEX_ACT (1 << 1)
#define KINK_ATTACKED (1 << 2)

/// Stored kink intensity bounds (1 = very light, 5 = very intense).
#define KINK_INTENSITY_MIN 1
#define KINK_INTENSITY_MAX 5

/// Kink name constants, matching the reference defines.
#define KINK_BONDAGE "Bondage"
#define KINK_DOMINATION "Domination"
#define KINK_GENTLE "Gentle"
#define KINK_ONOMATOPOEIA "Onomatopoeia"
#define KINK_PRAISE "Praise"
#define KINK_PUBLIC_RISK "Public Risk"
#define KINK_ROLEPLAY "Roleplay"
#define KINK_ROUGH "Rough"
#define KINK_SENSUAL_PLAY "Sensual Play"
#define KINK_SUBMISSIVE "Submissive"
#define KINK_TEASING "Teasing"
#define KINK_VISUAL_EFFECTS "Visual Effects"
