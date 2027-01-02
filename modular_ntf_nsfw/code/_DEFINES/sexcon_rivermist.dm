// Rivermist-Hollow-Vanderlin sexcon mechanics adapted for NTF.
// Sources:
//   .rivermist-ref/code/datums/components/arousal.dm   (orgasm progress, edging, readiness)
//   .rivermist-ref/code/datums/sex/counterplay/*.dm    (clench / counterplay)
//   .rivermist-ref/code/__DEFINES/sex.dm               (calibration constants)
//
// These names are unique to the NTF port and deliberately do not redefine any
// existing sexcon.dm constant (MAX_AROUSAL, PASSIVE_EJAC_THRESHOLD,
// SEX_FORCE_*, SEXPREF_*, ...).

// ---- Orgasm progress -------------------------------------------------------

/// Hard ceiling for orgasm progress. Climax triggers at ORGASM_PROGRESS_CLIMAX,
/// so a single overshooting tick can briefly carry progress past the threshold.
#define ORGASM_PROGRESS_MAX 120
/// Orgasm progress needed to trigger a climax through the legacy ejaculation paths.
#define ORGASM_PROGRESS_CLIMAX 100
/// How long orgasm progress lingers after the last increase before it starts decaying.
#define ORGASM_PROGRESS_DECAY_DELAY (8 SECONDS)
/// Base orgasm-progress decay per second once cooling begins.
#define ORGASM_PROGRESS_DECAY_RATE (1 / (1 SECONDS))
/// Edging bands that slow orgasm-progress decay (a wound-up body cools slower).
#define ORGASM_PROGRESS_DECAY_EDGED_LOW 25
#define ORGASM_PROGRESS_DECAY_EDGED_HIGH 40
/// Decay-rate multipliers for the two edging bands above.
#define ORGASM_PROGRESS_DECAY_EDGED_LOW_MULT 0.5
#define ORGASM_PROGRESS_DECAY_EDGED_HIGH_MULT 0.3
/// Old actions that only pass arousal still build orgasm progress from it.
#define ORGASM_PROGRESS_AROUSAL_RATIO 1.0
/// Orgasm progress scales with current arousal: 0.3x cold up to 2x near the edge.
#define ORGASM_PROGRESS_AROUSAL_SCALE_DIVISOR 60
#define ORGASM_PROGRESS_AROUSAL_SCALE_MIN 0.3
#define ORGASM_PROGRESS_AROUSAL_SCALE_MAX 2
/// Passive build-up while recently stimulated and aroused.
#define ORGASM_PROGRESS_PASSIVE_THRESHOLD 50
#define ORGASM_PROGRESS_PASSIVE_AROUSAL 60
#define ORGASM_PROGRESS_PASSIVE_WINDOW (10 SECONDS)
#define ORGASM_PROGRESS_PASSIVE_AROUSAL_DIVISOR 120
#define ORGASM_PROGRESS_PASSIVE_RATE (0.5 / (1 SECONDS))

// ---- Edging ----------------------------------------------------------------

/// Maximum (and UI maximum) edging charge.
#define EDGING_MAX 90
/// Arousal above which receiving pleasure starts charging edging.
#define EDGING_AROUSAL_THRESHOLD 65
/// Portion of incoming pleasure that becomes edging charge.
#define EDGING_GAIN_DIVISOR 3
/// Passive edging decay per second once orgasm progress is cooling.
#define EDGING_DECAY_RATE (0.05 / (1 SECONDS))

// ---- Pain readiness --------------------------------------------------------
// An aroused receiver takes the same act better than a cold one.
// Source: .rivermist-ref/code/__DEFINES/sex.dm (SEX_PAIN_READINESS_*).

#define SEXCON_PAIN_READINESS_UNAROUSED 1.4
#define SEXCON_PAIN_READINESS_WARMING 1.0
#define SEXCON_PAIN_READINESS_READY 0.75
#define SEXCON_PAIN_READINESS_LOST 0.55
#define SEXCON_PAIN_READINESS_WARMING_THRESHOLD 20
#define SEXCON_PAIN_READINESS_READY_THRESHOLD 60
#define SEXCON_PAIN_READINESS_LOST_THRESHOLD 120

// ---- Clench / counterplay --------------------------------------------------
// Source: .rivermist-ref/code/datums/sex/counterplay/*.dm. NTF has no combat
// mode flag; a_intent == INTENT_HARM is NTF's combat-mode equivalent.

#define CLENCH_RESULT_NONE -1
#define CLENCH_RESULT_FAIL 0
#define CLENCH_RESULT_INTERRUPT 1
#define CLENCH_RESULT_STOP 2
/// Stamina loss paid per clench (NTF stamina loss is on a ~0-200 scale).
#define CLENCH_STAMINA_COST 20
/// At or above this much stamina loss a mob is too exhausted to clench.
#define CLENCH_STAMINA_MAX 150
/// Minimum gap between clenches.
#define CLENCH_COOLDOWN (2 SECONDS)
/// How long after receiving an act a manual resist counts as a clench attempt.
#define CLENCH_INCOMING_WINDOW (5 SECONDS)
/// How long a clench keeps mitigating incoming pleasure/pain/orgasm.
#define CLENCH_MITIGATION_DURATION (2 SECONDS)
/// Base percent chance for a clench to disrupt the attacker's rhythm.
#define CLENCH_BREAK_CHANCE 35
#define CLENCH_BREAK_CHANCE_MIN 5
#define CLENCH_BREAK_CHANCE_MAX 85
/// Fraction of a successful roll that becomes a full stop instead of an interrupt.
#define CLENCH_CRIT_FRACTION 0.25
/// Attacker force shifts the break chance (gentler acts are easier to throw off).
#define CLENCH_FORCE_BONUS_LOW 15
#define CLENCH_FORCE_BONUS_HIGH -10
#define CLENCH_FORCE_BONUS_EXTREME -20
/// Break-chance penalty per point of the clencher's stamina loss.
#define CLENCH_FATIGUE_PENALTY 0.1
/// Incoming multipliers while a clench is active.
#define CLENCH_PLEASURE_MULT 0.35
#define CLENCH_ORGASM_MULT 0.25
#define CLENCH_PAIN_MULT 0.6
/// Arousal the attacker gains when a clench actually throws them off.
#define CLENCH_AROUSAL_BONUS 3
