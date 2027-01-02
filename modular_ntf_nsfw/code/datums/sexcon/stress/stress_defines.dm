// Stress, kink-stress and aftermath constants adapted for NTF.
//
// Reference paths:
//   J:\Gaming\SS13\rivermist-ref\code\__DEFINES\roguetown.dm (STRESS_*)
//   J:\Gaming\SS13\rivermist-ref\code\__DEFINES\sex_aftermath.dm
//   J:\Gaming\SS13\rivermist-ref\code\__DEFINES\sex.dm (LOINHURT_GAIN_THRESHOLD)
//
// NTF has no Roguetown stress/attribute/actionspeed stack, so every constant
// here is namespaced with NSFW_ to avoid future base conflicts. The reference
// thresholds and track numbers are kept as-is (except the thresholds that
// depend on systems NTF does not have: nymphomania leeway, lustful stamina,
// Roguetown HUD/actionspeed/dicerolls).

#ifndef __NSFW_STRESS_DEFINES_DM__
#define __NSFW_STRESS_DEFINES_DM__

// ---- Stress value thresholds -------------------------------------------------
// Same scale as the reference: positive is bad, negative is good, the floor is
// NSFW_STRESS_VGOOD (-4). "Insane" is kept for reference parity even though the
// port stops at the four requested tiers.
#define NSFW_STRESS_INSANE 7
#define NSFW_STRESS_VBAD 5
#define NSFW_STRESS_BAD 3
#define NSFW_STRESS_NEUTRAL 2
#define NSFW_STRESS_GOOD 1
#define NSFW_STRESS_VGOOD -4

/// Tier keys shared by /mob/living/proc/nsfw_get_stress_ui_data() and the
/// status-effect ladder.
#define NSFW_STRESS_TIER_VGOOD "very_good"
#define NSFW_STRESS_TIER_GOOD "good"
#define NSFW_STRESS_TIER_BAD "bad"
#define NSFW_STRESS_TIER_VBAD "very_bad"

// ---- Kink stress -------------------------------------------------------------
/// How often the per-controller kink stress hook runs (the reference kink
/// processor ran on SSobj, roughly every two seconds).
#define NSFW_KINK_STRESS_INTERVAL (2 SECONDS)
/// Arousal added per Public Risk tick, per point of kink intensity. The
/// reference sends a flat 0.5 (its default intensity is 4); scaling keeps the
/// default identical while letting the stored 1-5 intensity matter.
#define NSFW_STRESS_PUBLIC_AROUSAL_PER_INTENSITY 0.125

// ---- Climax quality ----------------------------------------------------------
// The reference defines cumok/cummid/cumgood/cummax/cumlove/cumpaingood stress
// events but only ever applied cumok (and cummax for a GOODLOVER trait NTF does
// not have). These thresholds and the kink checks in
// /datum/sex_controller/proc/pick_climax_stress_event() give every ported
// quality a deterministic, reachable trigger.
#define NSFW_CLIMAX_GOOD_EDGING 30
#define NSFW_CLIMAX_MAX_EDGING 60
#define NSFW_CLIMAX_GOOD_AROUSAL 150
#define NSFW_CLIMAX_MAX_AROUSAL 200
/// Pain at or above the reference loin-hurt threshold counts as rough handling
/// for the "Pain makes it better" climax quality when Rough Play is enabled.
#define NSFW_PAIN_HIGH 30
/// Reference LOINHURT_GAIN_THRESHOLD: received pain at or above this refreshes
/// the loin-ache stress event.
#define NSFW_LOINHURT_GAIN_THRESHOLD 25

// ---- Aftermath ladder tiers --------------------------------------------------
#define NSFW_WEARINESS_TIER_TENDER 1
#define NSFW_WEARINESS_TIER_SPENT 2
#define NSFW_WEARINESS_TIER_WORN_OUT 3

#define NSFW_UNDOING_TIER_REELING 1
#define NSFW_UNDOING_TIER_CUM_BRAINED 2
#define NSFW_UNDOING_TIER_ORGASM_BROKEN 3

// ---- Why a climax counts as harsh ("undoing sources") ------------------------
#define NSFW_UNDOING_SOURCE_FORCE (1 << 0)
#define NSFW_UNDOING_SOURCE_SPEED (1 << 1)
#define NSFW_UNDOING_SOURCE_COMBAT (1 << 2)
#define NSFW_UNDOING_SOURCE_MOB (1 << 3)
#define NSFW_UNDOING_SOURCE_CHOICE (1 << 4)

/// NTF's force/speed scales top out at SEX_FORCE_EXTREME / SEX_SPEED_EXTREME
/// (the reference also had SEX_*_UNRELENTING, which NTF does not define), so
/// the harsh-pace threshold is the top NTF setting.
#define NSFW_UNDOING_FORCE_MIN SEX_FORCE_EXTREME
#define NSFW_UNDOING_SPEED_MIN SEX_SPEED_EXTREME

// ---- Weariness (bodily tiredness) --------------------------------------------
#define NSFW_WEARINESS_MAX 100
#define NSFW_WEARINESS_PER_CLIMAX 15
/// Extra for a climax that follows the last one within the window.
#define NSFW_WEARINESS_QUICK_WINDOW (2 MINUTES)
#define NSFW_WEARINESS_QUICK_GAIN 8
#define NSFW_WEARINESS_RECENT_WINDOW (5 MINUTES)
#define NSFW_WEARINESS_RECENT_GAIN 4
/// Extra for someone who sets a harsh pace on their partner.
#define NSFW_WEARINESS_EXERTION_GAIN 6
#define NSFW_WEARINESS_DECAY_PER_MINUTE 2
/// Arousal a spent body loses per second while it is no higher than the limit.
#define NSFW_WEARINESS_AROUSAL_DRAIN 0.25
#define NSFW_WEARINESS_AROUSAL_DRAIN_LIMIT 60

// ---- Undoing (loss of self from harsh handling) ------------------------------
#define NSFW_UNDOING_MAX 120
#define NSFW_UNDOING_PER_CLIMAX 14
#define NSFW_UNDOING_QUICK_WINDOW (45 SECONDS)
#define NSFW_UNDOING_QUICK_GAIN 10
#define NSFW_UNDOING_SOON_WINDOW (2 MINUTES)
#define NSFW_UNDOING_SOON_GAIN 7
#define NSFW_UNDOING_RECENT_WINDOW (4 MINUTES)
#define NSFW_UNDOING_RECENT_GAIN 4
/// Extra for a climax long held back, and for one at very high arousal.
#define NSFW_UNDOING_PENT_UP_EDGING 50
#define NSFW_UNDOING_PENT_UP_GAIN 4
#define NSFW_UNDOING_HIGH_AROUSAL 240
#define NSFW_UNDOING_HIGH_AROUSAL_GAIN 4
#define NSFW_UNDOING_DECAY_PER_MINUTE 8
/// Undoing at which the reference roots a craving (the lovefiend addiction
/// quirk). NTF has no addiction/nymphomania system, so the port records the
/// threshold for parity but does not apply a quirk there.
#define NSFW_UNDOING_BREAKING_POINT 110

// ---- Rest and aftercare ------------------------------------------------------
/// Both ladders fade this many times faster lying down and asleep, unless an
/// act is running.
#define NSFW_AFTERMATH_LYING_MULT 2
#define NSFW_AFTERMATH_SLEEP_MULT 5
/// Undoing one hug takes away, and the least time between two that count.
#define NSFW_AFTERCARE_EASE 15
#define NSFW_AFTERCARE_COOLDOWN (30 SECONDS)

// ---- Edging overstimulation --------------------------------------------------
/// Reference parity thresholds for unrelieved edging. NTF tracks the controller's
/// edging charge directly instead of the reference unrelieved_edging counter.
#define NSFW_UNRELIEVED_ACHE_START 35
#define NSFW_UNRELIEVED_ACHE_END 20
#define NSFW_UNRELIEVED_OVERSTIMULATED 75
#define NSFW_OVERSTIMULATION_COOLDOWN (5 MINUTES)
/// Minimum gap between repeat aftermath act-line flavor messages.
#define NSFW_AFTERMATH_ACT_LINE_COOLDOWN (10 SECONDS)

// ---- Rough marks -------------------------------------------------------------
#define NSFW_WEAK_KNEED_BUCKLE_CHANCE 6
#define NSFW_WEAK_KNEED_BUCKLE_KNOCKDOWN (1.5 SECONDS)
#define NSFW_WEAK_KNEED_BUCKLE_COOLDOWN (20 SECONDS)

// ---- Status effect misc ------------------------------------------------------
/// Reference tier/ladder status effects are permanent (removed by their track);
/// NTF's base status effect uses -1 for "no duration".
#define NSFW_STATUS_PERMANENT -1
/// Long tick interval for status effects that only exist to show an alert or
/// carry a mood. (The base process only calls tick() when this elapses.)
#define NSFW_STATUS_SLOW_TICK (10 SECONDS)

#endif
