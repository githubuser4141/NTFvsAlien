// NSFW body adapter defines.
//
// Module-private tokens for the Stage 2 body/organ adapter. The non-adult base
// must never need these; they only describe how the adapter maps onto NTF's
// existing human genital vars and exposure helpers.
//
// Reference semantics:
//   tmp/ref-rivermist/code/datums/sex/organs/*.dm
//   tmp/ref-rivermist/code/__DEFINES/sex.dm

// --- Organ slots -----------------------------------------------------------
// NTF has no per-nipple selection; left/right aliases resolve to the paired
// NSFW_SLOT_NIPPLES organ. NSFW_SLOT_BUTT mirrors human.ass (the visual butt),
// while NSFW_SLOT_ANUS mirrors the anal opening; use resolve_nsfw_hole(HOLE_ASS)
// when translating an NTF HOLE_* token.
#define NSFW_SLOT_PENIS "penis"
#define NSFW_SLOT_VAGINA "vagina"
#define NSFW_SLOT_ANUS "anus"
#define NSFW_SLOT_BREASTS "breasts"
#define NSFW_SLOT_NIPPLES "nipples"
#define NSFW_SLOT_NIPPLE_LEFT "nip_l"
#define NSFW_SLOT_NIPPLE_RIGHT "nip_r"
#define NSFW_SLOT_TESTICLES "testicles"
#define NSFW_SLOT_WOMB "womb"
#define NSFW_SLOT_BELLY "belly"
#define NSFW_SLOT_BUTT "butt"

// --- Zones -----------------------------------------------------------------
// GROIN/CHEST intentionally share the NTF BODY_ZONE_* values ("groin"/"chest").
#define NSFW_ZONE_GROIN "groin"
#define NSFW_ZONE_CHEST "chest"
#define NSFW_ZONE_REAR "rear"
#define NSFW_ZONE_BELLY "belly"

// --- Access bitflags returned by /datum/nsfw_body/get_slot_access() --------
#define NSFW_ACCESS_NONE 0
#define NSFW_ACCESS_PRESENT (1 << 0)
#define NSFW_ACCESS_EXPOSED (1 << 1)
#define NSFW_ACCESS_ACTOR_OK (1 << 2)
#define NSFW_ACCESS_ALL (NSFW_ACCESS_PRESENT | NSFW_ACCESS_EXPOSED | NSFW_ACCESS_ACTOR_OK)

// --- Reference-style state mirrors (NTF stores cock_state as strings) ------
#define NSFW_ERECT_NONE 0
#define NSFW_ERECT_PARTIAL 1
#define NSFW_ERECT_HARD 2

#define NSFW_PENIS_TYPE_PLAIN 1
#define NSFW_PENIS_TYPE_KNOTTED 2
#define NSFW_PENIS_TYPE_EQUINE 3
#define NSFW_PENIS_TYPE_TAPERED 4
#define NSFW_PENIS_TYPE_TAPERED_DOUBLE 5
#define NSFW_PENIS_TYPE_TAPERED_DOUBLE_KNOTTED 6
#define NSFW_PENIS_TYPE_BARBED 7
#define NSFW_PENIS_TYPE_BARBED_KNOTTED 8
#define NSFW_PENIS_TYPE_TENTACLE 9
#define NSFW_PENIS_TYPE_OVIPOSITOR 10

#define NSFW_SHEATH_NONE 0
#define NSFW_SHEATH_NORMAL 1
#define NSFW_SHEATH_SLIT 2

// --- Size limits mirrored from modular_ntf_nsfw/code/datums/genital_menu.dm -
#define NSFW_DEFAULT_ORGAN_SIZE 1
#define NSFW_PENIS_SIZE_MIN 1
#define NSFW_PENIS_SIZE_MAX 7
#define NSFW_PENIS_SIZE_DEFAULT 3
#define NSFW_TESTICLES_SIZE_MIN 0
#define NSFW_TESTICLES_SIZE_MAX 8
#define NSFW_TESTICLES_SIZE_DEFAULT 2
#define NSFW_BREASTS_SIZE_MIN 0
#define NSFW_BREASTS_SIZE_MAX 19
#define NSFW_BREASTS_SIZE_DEFAULT 3
#define NSFW_ASS_SIZE_MIN 1
#define NSFW_ASS_SIZE_MAX 8
#define NSFW_ASS_SIZE_DEFAULT 2
#define NSFW_BELLY_SIZE_MIN 0
#define NSFW_BELLY_SIZE_MAX 10
#define NSFW_BELLY_SIZE_DEFAULT 0

// --- Wetness / capacities / production ------------------------------------
// Wetness is a normalised 0..6 surface-wetness stat (reference vagina
// max_wetness = 6). NTF has no automatic wetness tick; actions/objects set it.
#define NSFW_WETNESS_MAX 6
/// Arousal from which vaginal wetness/production starts (reference VISIBLE_AROUSAL_THRESHOLD).
#define NSFW_WETNESS_AROUSAL_MIN 20

#define NSFW_VAGINA_CAPACITY 40
#define NSFW_ANUS_CAPACITY 30
#define NSFW_WOMB_CAPACITY 20
/// Reference storage_per_size + storage_per_size * organ_size.
#define NSFW_BREASTS_STORAGE_PER_SIZE 15
#define NSFW_TESTICLES_STORAGE_PER_SIZE 10

#define NSFW_TESTICLES_PRODUCTION_RATE 0.15
#define NSFW_BREASTS_PRODUCTION_RATE 0.03
#define NSFW_VAGINA_PRODUCTION_RATE 0.5

// --- Pregnancy / egg / belly bump fields ----------------------------------
#define NSFW_PREGNANCY_MAX_STAGE 2
#define NSFW_BELLY_BUMP_MAX 4
#define NSFW_WOMB_EGG_CAPACITY 6
